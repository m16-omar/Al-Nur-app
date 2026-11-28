import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

import '../../util/cloudflare_r2_config.dart';

/// Song / artwork uploads for the Nupe Studio admin.
///
/// Files are sent in 1 MB chunks (so no proxy body-size limit can block a
/// 10 MB MP3), checked by their real content (magic bytes — the file name
/// and browser MIME type are not trusted), then stored with Serverpod cloud
/// storage `public`:
///
/// * Cloudflare R2 when its credentials are configured,
/// * otherwise the Serverpod database,
///
/// and always served by [NupeMediaRoute] at `/media/...` with HTTP Range
/// support so audio can seek and stream.
///
/// All upload calls require a Nupe Studio admin session (checked by the
/// caller, NupeSongsApiRoute).
class NupeUploads {
  NupeUploads._();

  static const chunkSize = 1024 * 1024; // 1 MB
  static const maxAudioBytes = 30 * 1024 * 1024; // 30 MB
  static const maxImageBytes = 10 * 1024 * 1024; // 10 MB
  static const _maxConcurrent = 6;
  static const _maxPendingBytes = 120 * 1024 * 1024;
  static const _sessionTtl = Duration(minutes: 30);

  static final Random _random = Random.secure();
  static final Map<String, _Upload> _uploads = {};

  static String _id() =>
      List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  static void _purge() {
    final now = DateTime.now();
    _uploads.removeWhere((_, u) => now.difference(u.lastActivity) > _sessionTtl);
  }

  static int get _pendingBytes => _uploads.values.fold(0, (a, u) => a + u.declaredSize);

  /// `POST /api/studio/uploads` with `{kind: audio|image, filename, size}`.
  static (int, Map<String, dynamic>) start(Map<String, dynamic> data) {
    _purge();
    final kind = '${data['kind'] ?? ''}';
    if (kind != 'audio' && kind != 'image') {
      return (400, {'error': 'kind must be "audio" or "image".'});
    }
    final size = data['size'] is int ? data['size'] as int : int.tryParse('${data['size']}') ?? 0;
    final max = kind == 'audio' ? maxAudioBytes : maxImageBytes;
    if (size <= 0) return (400, {'error': 'The file is empty.'});
    if (size > max) {
      return (413, {
        'error': kind == 'audio'
            ? 'Audio files can be up to ${maxAudioBytes ~/ (1024 * 1024)} MB.'
            : 'Images can be up to ${maxImageBytes ~/ (1024 * 1024)} MB.',
      });
    }
    if (_uploads.length >= _maxConcurrent || _pendingBytes + size > _maxPendingBytes) {
      return (429, {'error': 'Too many uploads in progress. Wait for them to finish and try again.'});
    }
    final id = _id();
    _uploads[id] = _Upload(kind: kind, declaredSize: size);
    return (201, {
      'upload_id': id,
      'chunk_size': chunkSize,
      'chunks': (size + chunkSize - 1) ~/ chunkSize,
    });
  }

  /// `PUT /api/studio/uploads/{id}?index={n}` with the raw chunk bytes.
  static Future<(int, Map<String, dynamic>)> chunk(String id, Request request) async {
    final u = _uploads[id];
    if (u == null) return (404, {'error': 'Upload not found or expired. Start again.'});
    final index = int.tryParse(request.url.queryParameters['index'] ?? '');
    if (index == null || index != u.nextIndex) {
      return (409, {'error': 'Unexpected chunk.', 'expected_index': u.nextIndex});
    }
    final builder = BytesBuilder(copy: false);
    try {
      await for (final part in request.read(maxLength: chunkSize + 1024)) {
        builder.add(part);
      }
    } catch (_) {
      return (413, {'error': 'Chunk too large.'});
    }
    final bytes = builder.takeBytes();
    if (bytes.isEmpty) return (400, {'error': 'Empty chunk.'});
    if (u.received + bytes.length > u.declaredSize) {
      _uploads.remove(id);
      return (400, {'error': 'File is larger than declared.'});
    }
    u.data.add(bytes);
    u.received += bytes.length;
    u.nextIndex++;
    u.lastActivity = DateTime.now();
    return (200, {'received': u.received, 'size': u.declaredSize});
  }

  /// `DELETE /api/studio/uploads/{id}`
  static (int, Map<String, dynamic>) cancel(String id) {
    _uploads.remove(id);
    return (200, {'status': 'cancelled'});
  }

  /// `POST /api/studio/uploads/{id}/complete`
  static Future<(int, Map<String, dynamic>)> complete(
      Session session, Request request, String id) async {
    final u = _uploads.remove(id);
    if (u == null) return (404, {'error': 'Upload not found or expired. Start again.'});
    if (u.received != u.declaredSize) {
      return (400, {'error': 'Upload incomplete (${u.received} of ${u.declaredSize} bytes).'});
    }
    final bytes = u.data.takeBytes();
    final type = sniff(bytes);
    if (type == null || type.kind != u.kind) {
      return (415, {
        'error': u.kind == 'audio'
            ? 'That file is not a supported audio file (MP3, M4A/AAC, WAV, OGG or FLAC).'
            : 'That file is not a supported image (JPG, PNG, WEBP, GIF or AVIF).',
      });
    }
    final now = DateTime.now().toUtc();
    final path =
        'nupe/${u.kind}/${now.year}/${now.month.toString().padLeft(2, '0')}/${_id()}.${type.ext}';
    try {
      await session.storage.storeFile(
        storageId: 'public',
        path: path,
        byteData: ByteData.sublistView(bytes),
      );
    } catch (e) {
      session.log('Nupe upload store failed: $e', level: LogLevel.error);
      return (500, {'error': 'Could not store the file. Please try again.'});
    }

    // Always served through /media on this site: works the same whether the
    // bytes live in R2 or the database, and doesn't depend on an R2 public
    // bucket/domain being set up.
    final url = '${_origin(request)}/media/$path';
    return (201, {
      'url': url,
      'path': path,
      'size': bytes.length,
      'content_type': type.mime,
      'storage': CloudflareR2Setup.isConfigured ? 'r2' : 'database',
    });
  }

  /// Public origin of this web server as seen by the browser.
  static String _origin(Request request) {
    String? h(String name) {
      final v = request.headers[name];
      return (v == null || v.isEmpty) ? null : v.first.split(',').first.trim();
    }

    final host = h('x-forwarded-host') ?? h('host') ?? request.url.host;
    final isLocal = host.startsWith('localhost') || host.startsWith('127.0.0.1');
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
    if (at(0, [0xFF, 0xD8, 0xFF])) return (kind: 'image', ext: 'jpg', mime: 'image/jpeg');
    if (at(0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) return (kind: 'image', ext: 'png', mime: 'image/png');
    if (at(0, ascii('GIF87a')) || at(0, ascii('GIF89a'))) return (kind: 'image', ext: 'gif', mime: 'image/gif');
    if (at(0, ascii('RIFF')) && at(8, ascii('WEBP'))) return (kind: 'image', ext: 'webp', mime: 'image/webp');
    if (at(4, ascii('ftyp')) && (at(8, ascii('avif')) || at(8, ascii('avis')))) {
      return (kind: 'image', ext: 'avif', mime: 'image/avif');
    }
    // Audio
    if (at(0, ascii('ID3'))) return (kind: 'audio', ext: 'mp3', mime: 'audio/mpeg');
    if (at(0, ascii('RIFF')) && at(8, ascii('WAVE'))) return (kind: 'audio', ext: 'wav', mime: 'audio/wav');
    if (at(0, ascii('OggS'))) return (kind: 'audio', ext: 'ogg', mime: 'audio/ogg');
    if (at(0, ascii('fLaC'))) return (kind: 'audio', ext: 'flac', mime: 'audio/flac');
    if (at(4, ascii('ftyp'))) {
      // MP4 container: M4A / AAC audio (ignore video brands).
      final brand = b.length >= 12 ? String.fromCharCodes(b.sublist(8, 12)) : '';
      if (const {'M4A ', 'M4B ', 'mp42', 'isom', 'dash', 'mp41', 'iso2', 'M4P '}.contains(brand)) {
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

class _Upload {
  _Upload({required this.kind, required this.declaredSize});
  final String kind;
  final int declaredSize;
  final BytesBuilder data = BytesBuilder(copy: false);
  int received = 0;
  int nextIndex = 0;
  DateTime lastActivity = DateTime.now();
}

/// Serves uploaded files stored in the Serverpod database storage at
/// `/media/...`, with Range requests (audio seeking / iOS streaming),
/// long-lived caching (file names are random and never reused) and a small
/// in-memory cache so popular songs aren't re-read from the database.
class NupeMediaRoute extends Route {
  NupeMediaRoute() : super(methods: {Method.get, Method.head});

  static const _maxCacheBytes = 64 * 1024 * 1024;
  static final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();
  static int _cacheBytes = 0;

  static final RegExp _safePath =
      RegExp(r'^nupe/(audio|image)/\d{4}/\d{2}/[a-f0-9]{32}\.(mp3|m4a|aac|wav|ogg|flac|jpg|png|gif|webp|avif)$');

  static const _mime = {
    'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'aac': 'audio/aac', 'wav': 'audio/wav',
    'ogg': 'audio/ogg', 'flac': 'audio/flac', 'jpg': 'image/jpeg', 'png': 'image/png',
    'gif': 'image/gif', 'webp': 'image/webp', 'avif': 'image/avif',
  };

  static Future<Uint8List?> _load(Session session, String path) async {
    final hit = _cache.remove(path);
    if (hit != null) {
      _cache[path] = hit; // move to most-recently-used
      return hit;
    }
    final data = await session.storage.retrieveFile(storageId: 'public', path: path);
    if (data == null) return null;
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (bytes.length <= _maxCacheBytes ~/ 4) {
      _cache[path] = bytes;
      _cacheBytes += bytes.length;
      while (_cacheBytes > _maxCacheBytes && _cache.isNotEmpty) {
        final oldest = _cache.keys.first;
        _cacheBytes -= _cache.remove(oldest)!.length;
      }
    }
    return bytes;
  }

  Headers _headers(String path, int length, {String? range}) => Headers.fromMap({
        'Content-Type': [_mime[path.split('.').last] ?? 'application/octet-stream'],
        'Accept-Ranges': ['bytes'],
        'Cache-Control': ['public, max-age=31536000, immutable'],
        'ETag': ['"${path.split('/').last}"'],
        'Access-Control-Allow-Origin': ['*'],
        'Cross-Origin-Resource-Policy': ['cross-origin'],
        if (range != null) 'Content-Range': [range],
      });

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final path = Uri.decodeComponent(request.url.path).replaceFirst(RegExp(r'^/media/'), '');
    if (!_safePath.hasMatch(path)) return Response.notFound();
    final bytes = await _load(session, path);
    if (bytes == null) return Response.notFound();
    final total = bytes.length;
    final isHead = request.method == Method.head;

    final rangeHeader = request.headers['range']?.first;
    final m = rangeHeader == null ? null : RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(rangeHeader.trim());
    if (m != null && (m.group(1)!.isNotEmpty || m.group(2)!.isNotEmpty)) {
      int start, end;
      if (m.group(1)!.isEmpty) {
        final suffix = int.parse(m.group(2)!);
        start = max(0, total - suffix);
        end = total - 1;
      } else {
        start = int.parse(m.group(1)!);
        end = m.group(2)!.isEmpty ? total - 1 : min(int.parse(m.group(2)!), total - 1);
      }
      if (start >= total || start > end) {
        return Response(416, headers: Headers.fromMap({'Content-Range': ['bytes */$total']}));
      }
      final slice = Uint8List.sublistView(bytes, start, end + 1);
      return Response(
        206,
        headers: _headers(path, slice.length, range: 'bytes $start-$end/$total'),
        body: isHead ? Body.empty() : Body.fromData(slice, mimeType: MimeType.parse(_mime[path.split('.').last]!)),
      );
    }
    return Response(
      200,
      headers: _headers(path, total),
      body: isHead ? Body.empty() : Body.fromData(bytes, mimeType: MimeType.parse(_mime[path.split('.').last]!)),
    );
  }
}
