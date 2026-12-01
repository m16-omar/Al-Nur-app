import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

import '../../generated/protocol.dart';
import '../../util/cloudflare_r2_config.dart';

/// Song / artwork uploads for the Nupe Studio admin.
///
/// Files are sent in small chunks and each chunk is saved as its own database
/// row as it arrives, so a file is never held in memory and an upload survives
/// a server restart. (Serverpod's database storage puts the whole file, as
/// text, into one SQL statement and then logs that statement: a 10 MB song
/// took the server down.) When the last chunk is in, the real file type is
/// checked from its content — the file name and browser MIME type are not
/// trusted — and the file gets its public path.
///
/// With Cloudflare R2 configured the finished file is moved there. Either way
/// it is served by [NupeMediaRoute] at `/media/...` with HTTP Range support so
/// audio can seek and stream.
///
/// All upload calls require a Nupe Studio admin session (checked by the
/// caller, NupeSongsApiRoute).
class NupeUploads {
  NupeUploads._();

  static const chunkSize = 512 * 1024;
  static const maxAudioBytes = 30 * 1024 * 1024; // 30 MB
  static const maxImageBytes = 10 * 1024 * 1024; // 10 MB
  static const _maxConcurrent = 6;
  static const _maxPendingBytes = 120 * 1024 * 1024;

  /// Unfinished uploads older than this are deleted.
  static const _uploadTtl = Duration(minutes: 30);

  static final Random _random = Random.secure();

  static String _id() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  static Future<NupeMediaFile?> _find(Session session, String id) =>
      NupeMediaFile.db.findFirstRow(
        session,
        where: (t) => t.uploadId.equals(id),
      );

  /// `POST /api/studio/uploads` with `{kind: audio|image, filename, size}`.
  static Future<(int, Map<String, dynamic>)> start(
    Session session,
    Map<String, dynamic> data,
  ) async {
    final kind = '${data['kind'] ?? ''}';
    if (kind != 'audio' && kind != 'image') {
      return (400, {'error': 'kind must be "audio" or "image".'});
    }
    final size = data['size'] is int
        ? data['size'] as int
        : int.tryParse('${data['size']}') ?? 0;
    final max = kind == 'audio' ? maxAudioBytes : maxImageBytes;
    if (size <= 0) return (400, {'error': 'The file is empty.'});
    if (size > max) {
      return (
        413,
        {
          'error': kind == 'audio'
              ? 'Audio files can be up to ${maxAudioBytes ~/ (1024 * 1024)} MB.'
              : 'Images can be up to ${maxImageBytes ~/ (1024 * 1024)} MB.',
        },
      );
    }
    final now = DateTime.now().toUtc();
    await NupeMediaFile.db.deleteWhere(
      session,
      where: (t) =>
          t.path.equals(null) & (t.createdAt < now.subtract(_uploadTtl)),
    );
    final pending = await NupeMediaFile.db.find(
      session,
      where: (t) => t.path.equals(null),
    );
    final pendingBytes = pending.fold(0, (sum, f) => sum + f.size);
    if (pending.length >= _maxConcurrent ||
        pendingBytes + size > _maxPendingBytes) {
      return (
        429,
        {
          'error':
              'Too many uploads in progress. Wait for them to finish and try again.',
        },
      );
    }
    final file = await NupeMediaFile.db.insertRow(
      session,
      NupeMediaFile(
        uploadId: _id(),
        kind: kind,
        size: size,
        chunkSize: chunkSize,
        createdAt: now,
      ),
    );
    return (
      201,
      {
        'upload_id': file.uploadId,
        'chunk_size': chunkSize,
        'chunks': _chunkCount(file),
      },
    );
  }

  static int _chunkCount(NupeMediaFile f) =>
      (f.size + f.chunkSize - 1) ~/ f.chunkSize;

  /// `PUT /api/studio/uploads/{id}?index={n}` with the raw chunk bytes.
  /// Sending the same chunk again is fine (a retry after a lost response).
  static Future<(int, Map<String, dynamic>)> chunk(
    Session session,
    String id,
    Request request,
  ) async {
    final file = await _find(session, id);
    if (file == null || file.path != null) {
      return (404, {'error': 'Upload not found or expired. Start again.'});
    }
    final index = int.tryParse(request.url.queryParameters['index'] ?? '');
    if (index == null || index < 0 || index >= _chunkCount(file)) {
      return (400, {'error': 'Unexpected chunk.'});
    }
    final builder = BytesBuilder(copy: false);
    try {
      await for (final part in request.read(maxLength: file.chunkSize + 1024)) {
        builder.add(part);
      }
    } catch (_) {
      return (413, {'error': 'Chunk too large.'});
    }
    final bytes = builder.takeBytes();
    final expected = min(file.chunkSize, file.size - index * file.chunkSize);
    if (bytes.length != expected) {
      // 503 so the Studio sends the chunk again.
      return (
        503,
        {'error': 'Part of the file did not arrive. Please try again.'},
      );
    }
    // Bound parameter: the bytes never become part of the (logged) SQL text.
    await session.db.unsafeExecute(
      'INSERT INTO nupe_media_chunk ("fileId", "chunkIndex", "data") '
      'VALUES (@file:int8, @index:int8, @data:bytea) '
      'ON CONFLICT ("fileId", "chunkIndex") DO UPDATE SET "data" = EXCLUDED."data"',
      parameters: QueryParameters.named({
        'file': file.id,
        'index': index,
        'data': bytes,
      }),
    );
    return (200, {'index': index, 'size': file.size});
  }

  /// `DELETE /api/studio/uploads/{id}` (unfinished uploads only).
  static Future<(int, Map<String, dynamic>)> cancel(
    Session session,
    String id,
  ) async {
    await NupeMediaFile.db.deleteWhere(
      session,
      where: (t) => t.uploadId.equals(id) & t.path.equals(null),
    );
    return (200, {'status': 'cancelled'});
  }

  /// `POST /api/studio/uploads/{id}/complete`. Safe to call again.
  static Future<(int, Map<String, dynamic>)> complete(
    Session session,
    Request request,
    String id,
  ) async {
    final file = await _find(session, id);
    if (file == null) {
      return (404, {'error': 'Upload not found or expired. Start again.'});
    }
    if (file.path != null) return (201, _done(request, file));

    final count =
        (await session.db.unsafeQuery(
              'SELECT count(*) FROM nupe_media_chunk WHERE "fileId" = @file:int8',
              parameters: QueryParameters.named({'file': file.id}),
            )).first.first
            as int;
    if (count != _chunkCount(file)) {
      return (
        400,
        {'error': 'Upload incomplete ($count of ${_chunkCount(file)} parts).'},
      );
    }
    final first =
        (await session.db.unsafeQuery(
              'SELECT substring("data" FROM 1 FOR 64) FROM nupe_media_chunk '
              'WHERE "fileId" = @file:int8 AND "chunkIndex" = 0',
              parameters: QueryParameters.named({'file': file.id}),
            )).first.first
            as Uint8List;
    final type = sniff(first);
    if (type == null || type.kind != file.kind) {
      await cancel(session, id);
      return (
        415,
        {
          'error': file.kind == 'audio'
              ? 'That file is not a supported audio file (MP3, M4A/AAC, WAV, OGG or FLAC).'
              : 'That file is not a supported image (JPG, PNG, WEBP, GIF or AVIF).',
        },
      );
    }
    final now = DateTime.now().toUtc();
    final path =
        'nupe/${file.kind}/${now.year}/${now.month.toString().padLeft(2, '0')}/${_id()}.${type.ext}';
    final saved = await NupeMediaFile.db.updateRow(
      session,
      file.copyWith(path: path),
      columns: (t) => [t.path],
    );
    final stored = CloudflareR2Setup.isConfigured
        ? await _moveToR2(session, saved)
        : saved;
    return (201, _done(request, stored));
  }

  static Map<String, dynamic> _done(Request request, NupeMediaFile file) => {
    // Always served through /media on this site: works the same whether
    // the bytes live in R2 or the database.
    'url': '${_origin(request)}/media/${file.path}',
    'path': file.path,
    'size': file.size,
    'content_type': NupeMediaRoute.mimeOf(file.path!),
    'storage': file.storage,
  };

  /// Copies the file to R2 and drops the database copy. If R2 fails the
  /// database copy stays and keeps being served.
  static Future<NupeMediaFile> _moveToR2(
    Session session,
    NupeMediaFile file,
  ) async {
    try {
      final bytes = BytesBuilder(copy: false);
      for (var i = 0; i < _chunkCount(file); i++) {
        bytes.add(await NupeMediaRoute.readChunk(session, file.id!, i));
      }
      await session.storage.storeFile(
        storageId: 'public',
        path: file.path!,
        byteData: ByteData.sublistView(bytes.takeBytes()),
      );
      final moved = await NupeMediaFile.db.updateRow(
        session,
        file.copyWith(storage: 'r2'),
        columns: (t) => [t.storage],
      );
      await NupeMediaChunk.db.deleteWhere(
        session,
        where: (t) => t.fileId.equals(file.id!),
      );
      return moved;
    } catch (e) {
      session.log(
        'Nupe upload: moving to R2 failed, kept in the database: $e',
        level: LogLevel.error,
      );
      return file;
    }
  }

  /// Public origin of this web server as seen by the browser.
  static String _origin(Request request) {
    String? h(String name) {
      final v = request.headers[name];
      return (v == null || v.isEmpty) ? null : v.first.split(',').first.trim();
    }

    final host = h('x-forwarded-host') ?? h('host') ?? request.url.host;
    final isLocal =
        host.startsWith('localhost') || host.startsWith('127.0.0.1');
    final scheme = h('x-forwarded-proto') ?? (isLocal ? 'http' : 'https');
    return '$scheme://$host';
  }

  /// Detects the real file type from its first bytes.
  static ({String kind, String ext, String mime})? sniff(Uint8List b) {
    bool at(int offset, List<int> sig) {
      if (b.length < offset + sig.length) return false;
      for (var i = 0; i < sig.length; i++) {
        if (b[offset + i] != sig[i]) return false;
      }
      return true;
    }

    const ascii = _ascii;
    // Images
    if (at(0, [0xFF, 0xD8, 0xFF])) {
      return (kind: 'image', ext: 'jpg', mime: 'image/jpeg');
    }
    if (at(0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return (kind: 'image', ext: 'png', mime: 'image/png');
    }
    if (at(0, ascii('GIF87a')) || at(0, ascii('GIF89a'))) {
      return (kind: 'image', ext: 'gif', mime: 'image/gif');
    }
    if (at(0, ascii('RIFF')) && at(8, ascii('WEBP'))) {
      return (kind: 'image', ext: 'webp', mime: 'image/webp');
    }
    if (at(4, ascii('ftyp')) &&
        (at(8, ascii('avif')) || at(8, ascii('avis')))) {
      return (kind: 'image', ext: 'avif', mime: 'image/avif');
    }
    // Audio
    if (at(0, ascii('ID3'))) {
      return (kind: 'audio', ext: 'mp3', mime: 'audio/mpeg');
    }
    if (at(0, ascii('RIFF')) && at(8, ascii('WAVE'))) {
      return (kind: 'audio', ext: 'wav', mime: 'audio/wav');
    }
    if (at(0, ascii('OggS'))) {
      return (kind: 'audio', ext: 'ogg', mime: 'audio/ogg');
    }
    if (at(0, ascii('fLaC'))) {
      return (kind: 'audio', ext: 'flac', mime: 'audio/flac');
    }
    if (at(4, ascii('ftyp'))) {
      // MP4 container: M4A / AAC audio (ignore video brands).
      final brand = b.length >= 12
          ? String.fromCharCodes(b.sublist(8, 12))
          : '';
      if (const {
        'M4A ',
        'M4B ',
        'mp42',
        'isom',
        'dash',
        'mp41',
        'iso2',
        'M4P ',
      }.contains(brand)) {
        return (kind: 'audio', ext: 'm4a', mime: 'audio/mp4');
      }
    }
    if (b.length > 2 && b[0] == 0xFF && (b[1] & 0xE0) == 0xE0) {
      // MPEG audio frame sync (MP3 without ID3) or ADTS AAC.
      final layer = (b[1] >> 1) & 0x03;
      if (layer == 0) return (kind: 'audio', ext: 'aac', mime: 'audio/aac');
      return (kind: 'audio', ext: 'mp3', mime: 'audio/mpeg');
    }
    return null;
  }

  static List<int> _ascii(String s) => s.codeUnits;
}

/// Serves uploaded files at `/media/...`, with Range requests (audio seeking /
/// iOS streaming) and long-lived caching (file names are random and never
/// reused). Database files are streamed one chunk at a time, with a small
/// in-memory cache so popular songs aren't re-read from the database.
class NupeMediaRoute extends Route {
  NupeMediaRoute() : super(methods: {Method.get, Method.head});

  static const _maxCacheBytes = 24 * 1024 * 1024;
  static final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();
  static int _cacheBytes = 0;

  /// Finished files never change, so their details are kept once read.
  static final Map<String, NupeMediaFile> _files = {};

  static final RegExp _safePath = RegExp(
    r'^nupe/(audio|image)/\d{4}/\d{2}/[a-f0-9]{32}\.(mp3|m4a|aac|wav|ogg|flac|jpg|png|gif|webp|avif)$',
  );

  static const _mime = {
    'mp3': 'audio/mpeg',
    'm4a': 'audio/mp4',
    'aac': 'audio/aac',
    'wav': 'audio/wav',
    'ogg': 'audio/ogg',
    'flac': 'audio/flac',
    'jpg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'avif': 'image/avif',
  };

  static String mimeOf(String path) =>
      _mime[path.split('.').last] ?? 'application/octet-stream';

  static Future<NupeMediaFile?> _file(Session session, String path) async {
    final known = _files[path];
    if (known != null) return known;
    final file = await NupeMediaFile.db.findFirstRow(
      session,
      where: (t) => t.path.equals(path),
    );
    if (file != null &&
        file.storage == 'database' &&
        CloudflareR2Setup.isConfigured) {
      return file; // may still be on its way to R2
    }
    if (file != null) {
      if (_files.length > 2000) _files.clear();
      _files[path] = file;
    }
    return file;
  }

  static Future<Uint8List> readChunk(
    Session session,
    int fileId,
    int index,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT "data" FROM nupe_media_chunk WHERE "fileId" = @file:int8 AND "chunkIndex" = @index:int8',
      parameters: QueryParameters.named({'file': fileId, 'index': index}),
    );
    return rows.first.first as Uint8List;
  }

  static Future<Uint8List> _cachedChunk(
    Session session,
    int fileId,
    int index,
  ) async {
    final key = '$fileId:$index';
    final hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // move to most-recently-used
      return hit;
    }
    final bytes = await readChunk(session, fileId, index);
    // Two requests may have read it at the same time.
    final other = _cache.remove(key);
    if (other != null) _cacheBytes -= other.length;
    _cache[key] = bytes;
    _cacheBytes += bytes.length;
    while (_cacheBytes > _maxCacheBytes && _cache.length > 1) {
      _cacheBytes -= _cache.remove(_cache.keys.first)!.length;
    }
    return bytes;
  }

  /// Bytes [start]..[end] (inclusive), read from the database as the client
  /// consumes them. The request's session is closed by then, so it opens its own.
  static Stream<Uint8List> _stream(
    NupeMediaFile file,
    int start,
    int end,
  ) async* {
    final session = await Serverpod.instance.createSession(
      enableLogging: false,
    );
    try {
      for (var i = start ~/ file.chunkSize; i <= end ~/ file.chunkSize; i++) {
        final chunk = await _cachedChunk(session, file.id!, i);
        final offset = i * file.chunkSize;
        yield Uint8List.sublistView(
          chunk,
          max(0, start - offset),
          min(chunk.length, end - offset + 1),
        );
      }
    } finally {
      await session.close();
    }
  }

  /// Files saved by Serverpod storage: Cloudflare R2, and uploads made before
  /// chunks were stored in `nupe_media_chunk`.
  static Future<Uint8List?> _stored(Session session, String path) async {
    final data = await session.storage.retrieveFile(
      storageId: 'public',
      path: path,
    );
    return data?.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Headers _headers(String path, {String? range}) => Headers.fromMap({
    'Content-Type': [mimeOf(path)],
    'Accept-Ranges': ['bytes'],
    'Cache-Control': ['public, max-age=31536000, immutable'],
    'ETag': ['"${path.split('/').last}"'],
    'Access-Control-Allow-Origin': ['*'],
    'Cross-Origin-Resource-Policy': ['cross-origin'],
    if (range != null) 'Content-Range': [range],
  });

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final path = Uri.decodeComponent(
      request.url.path,
    ).replaceFirst(RegExp(r'^/media/'), '');
    if (!_safePath.hasMatch(path)) return Response.notFound();
    final file = await _file(session, path);
    final inDatabase = file != null && file.storage == 'database';
    final stored = !inDatabase ? await _stored(session, path) : null;
    if (!inDatabase && stored == null) return Response.notFound();
    final total = inDatabase ? file.size : stored!.length;
    final mime = MimeType.parse(mimeOf(path));
    Body body(int start, int end) => inDatabase
        ? Body.fromDataStream(
            _stream(file, start, end),
            mimeType: mime,
            contentLength: end - start + 1,
          )
        : Body.fromData(
            Uint8List.sublistView(stored!, start, end + 1),
            mimeType: mime,
          );
    final isHead = request.method == Method.head;

    final rangeHeader = request.headers['range']?.first;
    final m = rangeHeader == null
        ? null
        : RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(rangeHeader.trim());
    if (m != null && (m.group(1)!.isNotEmpty || m.group(2)!.isNotEmpty)) {
      int start, end;
      if (m.group(1)!.isEmpty) {
        final suffix = int.parse(m.group(2)!);
        start = max(0, total - suffix);
        end = total - 1;
      } else {
        start = int.parse(m.group(1)!);
        end = m.group(2)!.isEmpty
            ? total - 1
            : min(int.parse(m.group(2)!), total - 1);
      }
      if (start >= total || start > end) {
        return Response(
          416,
          headers: Headers.fromMap({
            'Content-Range': ['bytes */$total'],
          }),
        );
      }
      return Response(
        206,
        headers: _headers(path, range: 'bytes $start-$end/$total'),
        body: isHead ? Body.empty() : body(start, end),
      );
    }
    return Response(
      200,
      headers: _headers(path),
      body: isHead ? Body.empty() : body(0, total - 1),
    );
  }
}
