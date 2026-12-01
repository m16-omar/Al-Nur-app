import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../../generated/protocol.dart';
import '../../nupe/nupe_catalog.dart';
import '../../nupe/nupe_listener_service.dart';
import '../../security/input_sanitizer.dart';
import '../../security/rate_limiter.dart';
import 'nupe_media.dart';

/// Dedicated Nupe Songs Studio admin account.
///
/// Completely separate from Al-Nur Store admin accounts. Credentials are read
/// from `config/passwords.yaml` (`nupeStudioAdminEmail`,
/// `nupeStudioAdminPassword`, optional `nupeStudioAdminName`). Outside of
/// production, a development default is used when they are not configured.
class _StudioAdminAuth {
  static const _devEmail = 'admin@nupesongs.com';
  static const _devPassword = 'nupe2026admin';
  static const _sessionTtl = Duration(hours: 12);
  static const _rememberTtl = Duration(days: 30);

  static final Random _random = Random.secure();

  /// token -> session info
  static final Map<String, _StudioSession> _sessions = {};

  static ({String email, String password, String name})? credentials(
    Session session,
  ) {
    final email = session.passwords['nupeStudioAdminEmail']?.trim();
    final password = session.passwords['nupeStudioAdminPassword'];
    final name =
        session.passwords['nupeStudioAdminName']?.trim() ?? 'Nupe Studio Admin';

    if (email != null &&
        email.isNotEmpty &&
        password != null &&
        password.isNotEmpty) {
      return (email: email.toLowerCase(), password: password, name: name);
    }
    if (session.serverpod.runMode == ServerpodRunMode.production) {
      return null; // Never fall back to default credentials in production.
    }
    return (email: _devEmail, password: _devPassword, name: name);
  }

  /// Constant-time string comparison to avoid timing leaks.
  static bool _secureEquals(String a, String b) {
    final aa = utf8.encode(a);
    final bb = utf8.encode(b);
    var diff = aa.length ^ bb.length;
    for (var i = 0; i < aa.length; i++) {
      diff |= aa[i] ^ (i < bb.length ? bb[i] : 0);
    }
    return diff == 0;
  }

  static _StudioSession? login(
    Session session,
    String email,
    String password, {
    bool remember = false,
  }) {
    final creds = credentials(session);
    if (creds == null) return null;

    final emailOk = _secureEquals(email.trim().toLowerCase(), creds.email);
    final passwordOk = _secureEquals(password, creds.password);
    if (!emailOk || !passwordOk) return null;

    _purgeExpired();
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    final token = base64Url.encode(bytes).replaceAll('=', '');
    final studioSession = _StudioSession(
      token: token,
      email: creds.email,
      name: creds.name,
      expiresAt: DateTime.now().add(remember ? _rememberTtl : _sessionTtl),
    );
    _sessions[token] = studioSession;
    return studioSession;
  }

  static _StudioSession? validate(Request request) {
    String? token;
    try {
      final header = request.headers.authorization;
      if (header is BearerAuthorizationHeader) token = header.token;
    } catch (_) {
      return null;
    }
    if (token == null) return null;

    final studioSession = _sessions[token];
    if (studioSession == null) return null;
    if (studioSession.expiresAt.isBefore(DateTime.now())) {
      _sessions.remove(token);
      return null;
    }
    return studioSession;
  }

  static void logout(Request request) {
    final studioSession = validate(request);
    if (studioSession != null) _sessions.remove(studioSession.token);
  }

  static void _purgeExpired() {
    final now = DateTime.now();
    _sessions.removeWhere((_, s) => s.expiresAt.isBefore(now));
  }
}

class _StudioSession {
  _StudioSession({
    required this.token,
    required this.email,
    required this.name,
    required this.expiresAt,
  });

  final String token;
  final String email;
  final String name;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => {
    'email': email,
    'name': name,
    'role': 'nupe_studio_admin',
    'expires_at': expiresAt.toUtc().toIso8601String(),
  };
}

class NupeSongsApiRoute extends Route {
  NupeSongsApiRoute()
    : super(
        methods: {
          Method.get,
          Method.post,
          Method.put,
          Method.delete,
          Method.options,
        },
      );

  static final _catalogPath = RegExp(
    r'^/api/(songs|albums|artists|genres|playlists|reports|analytics|studio/(overview|charts|reports|users))(/|$)',
  );
  static final _adminWritePath = RegExp(
    r'^/api/((songs|albums|artists|genres|playlists)(/\d+)?|studio/reports/\d+)/?$',
  );

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final path = request.url.path;
    if (request.method == Method.options || !_catalogPath.hasMatch(path)) {
      return _NupeApiCall(NupeCatalog.empty()).handle(session, request);
    }
    final isAdminWrite =
        request.method != Method.get &&
        _adminWritePath.hasMatch(path) &&
        _StudioAdminAuth.validate(request) != null;
    if (!isAdminWrite) {
      return _NupeApiCall(
        await NupeCatalog.load(session),
      ).handle(session, request);
    }
    return NupeCatalog.edit(
      session,
      (catalog) async => _NupeApiCall(catalog).handle(session, request),
    );
  }
}

/// Handles one API request against the catalog loaded for it.
class _NupeApiCall {
  _NupeApiCall(this._catalog);

  final NupeCatalog _catalog;

  List<Map<String, dynamic>> get _songs => _catalog.songs;
  List<Map<String, dynamic>> get _artists => _catalog.artists;
  List<Map<String, dynamic>> get _albums => _catalog.albums;
  List<Map<String, dynamic>> get _genres => _catalog.genres;
  List<Map<String, dynamic>> get _playlists => _catalog.playlists;
  Map<String, int> get _streamCounts => _catalog.streamCounts;
  Map<String, int> get _downloadCounts => _catalog.downloadCounts;

  /// Default colour / icon for genres that don't have one yet.
  static const _genrePalette = [
    '#8B7CF6',
    '#F59E0B',
    '#EC4899',
    '#10B981',
    '#06B6D4',
    '#F97316',
    '#6366F1',
    '#84CC16',
  ];
  static const _genreIcons = [
    'music',
    'drum',
    'heart',
    'crown',
    'disc-3',
    'guitar',
    'mic-2',
    'radio',
  ];

  static String _slug(String? name) => (name ?? '')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '')
      .padRight(1, 'x');

  static Map<String, dynamic> _genreOut(Map<String, dynamic> g) {
    final i = ((g['id'] as int? ?? 1) - 1).abs();
    return {
      ...g,
      'color': g['color'] ?? _genrePalette[i % _genrePalette.length],
      'icon': g['icon'] ?? _genreIcons[i % _genreIcons.length],
    };
  }

  static Map<String, dynamic> _artistOut(Map<String, dynamic> a) => {
    ...a,
    'username': a['username'] ?? _slug(a['name'] as String?),
    'created_at': a['created_at'],
  };

  Map<String, dynamic> _songOut(Map<String, dynamic> s) {
    final idStr = s['id'].toString();
    return {
      ...s,
      'status': s['status'] ?? 'published',
      'lyrics_translation': s['lyrics_translation'] ?? '',
      'uploaded_at': s['uploaded_at'],
      'stream_count': _streamCounts[idStr] ?? 0,
      'download_count': _downloadCounts[idStr] ?? 0,
    };
  }

  Map<String, dynamic> _playlistOut(Map<String, dynamic> p) {
    final ids = (p['song_ids'] as List).cast<int>();
    final items = ids
        .map((id) => _songs.where((s) => s['id'] == id).firstOrNull)
        .whereType<Map<String, dynamic>>()
        .map(
          (s) => {
            'id': s['id'],
            'title': s['title'],
            'artist': s['artist'],
            'artwork': s['artwork'],
            'stream_url': s['stream_url'],
            'duration_ms': s['duration_ms'],
          },
        )
        .toList();
    return {...p, 'songs_count': items.length, 'songs': items};
  }

  Headers _corsHeaders() {
    return Headers.fromMap({
      'Access-Control-Allow-Origin': ['*'],
      'Access-Control-Allow-Methods': ['GET, POST, PUT, DELETE, OPTIONS'],
      'Access-Control-Allow-Headers': ['Content-Type, Authorization'],
      'Content-Type': ['application/json; charset=utf-8'],
    });
  }

  Response _jsonResponse(dynamic data, {int statusCode = 200}) {
    return Response(
      statusCode,
      headers: _corsHeaders(),
      body: Body.fromString(jsonEncode(data)),
    );
  }

  Response _tooMany(String key) => Response(
    429,
    headers: _corsHeaders().transform((mh) {
      mh['Retry-After'] = ['${RateLimiter.retryAfterSeconds(key)}'];
    }),
    body: Body.fromString(
      jsonEncode({
        'error': 'Too many requests. Please wait a moment and try again.',
        'detail': 'Too many requests. Please wait a moment and try again.',
      }),
    ),
  );

  /// Lyrics (original and English translation) are plain text / LRC:
  /// normalise line endings, drop control characters, cap the size.
  static String _cleanLyrics(dynamic value) {
    if (value is! String) return '';
    var v = value.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    v = v.replaceAll(
      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'),
      '',
    );
    return v.length > 50000 ? v.substring(0, 50000) : v;
  }

  /// Keeps only http(s) URLs in catalog media fields (blocks javascript:).
  static void _cleanUrls(Map<String, dynamic> data) {
    for (final k in const [
      'audio_file',
      'stream_url',
      'artwork',
      'artwork_url',
      'image',
      'cover',
      'image_url',
    ]) {
      if (data.containsKey(k) && data[k] != null) {
        final v = data[k];
        final clean = v is String ? InputSanitizer.url(v) : null;
        if (clean == null) {
          data.remove(k);
        } else {
          data[k] = clean;
        }
      }
    }
  }

  Response _authError(String message, int statusCode) => _jsonResponse({
    'detail': message,
    'error': message,
  }, statusCode: statusCode);

  Future<Result> handle(Session session, Request request) async {
    // Handle CORS pre-flight
    if (request.method == Method.options) {
      return Response.ok(headers: _corsHeaders());
    }

    final path = request.url.path;

    // Normalize path by trimming trailing slash for matching
    final normalizedPath = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;

    // ---- Nupe Studio admin authentication (separate from Al-Nur Store) ----

    // POST /api/studio/auth/login
    if (normalizedPath == '/api/studio/auth/login' &&
        request.method == Method.post) {
      String email = '';
      String password = '';
      bool remember = false;
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        email = (data['email'] as String?) ?? '';
        password = (data['password'] as String?) ?? '';
        remember = data['remember'] == true;
      } catch (_) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }

      final ip = clientIpOf(request);
      final ipKey = 'studio-login-ip|$ip';
      final emailKey = 'studio-login-email|${email.trim().toLowerCase()}';
      if (RateLimiter.isBlocked(ipKey, max: 10) ||
          RateLimiter.isBlocked(emailKey, max: 5)) {
        return _tooMany(ipKey);
      }

      if (_StudioAdminAuth.credentials(session) == null) {
        return _jsonResponse(
          {
            'error':
                'Nupe Studio admin account is not configured on this server.',
          },
          statusCode: 503,
        );
      }

      final studioSession = _StudioAdminAuth.login(
        session,
        email,
        password,
        remember: remember,
      );
      if (studioSession != null) RateLimiter.reset(emailKey);
      if (studioSession == null) {
        RateLimiter.hit(
          ipKey,
          max: 1 << 30,
          window: const Duration(minutes: 15),
        );
        RateLimiter.hit(
          emailKey,
          max: 1 << 30,
          window: const Duration(minutes: 15),
        );
        session.log(
          'Failed Nupe Studio login attempt from $ip',
          level: LogLevel.warning,
        );
        return _jsonResponse(
          {'error': 'Invalid studio email or password.'},
          statusCode: 401,
        );
      }
      return _jsonResponse({
        'token': studioSession.token,
        'user': studioSession.toJson(),
      });
    }

    // GET /api/studio/auth/me
    if (normalizedPath == '/api/studio/auth/me' &&
        request.method == Method.get) {
      final studioSession = _StudioAdminAuth.validate(request);
      if (studioSession == null) {
        return _jsonResponse({'error': 'Unauthorized'}, statusCode: 401);
      }
      return _jsonResponse({'user': studioSession.toJson()});
    }

    // POST /api/studio/auth/logout
    if (normalizedPath == '/api/studio/auth/logout' &&
        request.method == Method.post) {
      _StudioAdminAuth.logout(request);
      return _jsonResponse({'status': 'ok'});
    }

    // ---- Nupe Studio: listener (user) management — admin only ----

    // GET /api/studio/users
    if (normalizedPath == '/api/studio/users' && request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final now = DateTime.now().toUtc();
      final listeners = await NupeListener.db.find(
        session,
        orderBy: (t) => t.createdAt,
        orderDescending: true,
      );
      // Most recently active first; never-seen accounts last (newest first).
      listeners.sort((a, b) {
        final sa = a.lastSeenAt, sb = b.lastSeenAt;
        if (sa == null && sb == null) return b.createdAt.compareTo(a.createdAt);
        if (sa == null) return 1;
        if (sb == null) return -1;
        return sb.compareTo(sa);
      });
      final streamsByListener = await _streamsPerListener(session);
      final rows = listeners
          .map(
            (l) => {
              ...NupeListenerService.toAdminJson(l, now),
              'total_streams': streamsByListener[l.id] ?? 0,
            },
          )
          .toList();
      final weekAgo = now.subtract(const Duration(days: 7));
      return _jsonResponse({
        'users': rows,
        'total': rows.length,
        'online': rows.where((r) => r['is_online'] == true).length,
        'new_7d': listeners.where((l) => l.createdAt.isAfter(weekAgo)).length,
        'online_window_minutes': NupeListenerService.onlineWindow.inMinutes,
        'server_time': now.toIso8601String(),
      });
    }

    // PUT / DELETE /api/studio/users/<id>
    final studioUserMatch = RegExp(
      r'^/api/studio/users/(\d+)$',
    ).firstMatch(normalizedPath);
    if (studioUserMatch != null &&
        (request.method == Method.put || request.method == Method.delete)) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final id = int.parse(studioUserMatch.group(1)!);
      final listener = await NupeListener.db.findById(session, id);
      if (listener == null) {
        return _jsonResponse({'error': 'User not found.'}, statusCode: 404);
      }
      if (request.method == Method.delete) {
        await NupeListener.db.deleteRow(session, listener);
        return _jsonResponse({'status': 'deleted', 'id': id});
      }
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        if (data['is_disabled'] is bool) {
          listener.isDisabled = data['is_disabled'] as bool;
        }
      } catch (_) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
      await NupeListener.db.updateRow(
        session,
        listener,
        columns: (t) => [t.isDisabled],
      );
      return _jsonResponse(
        NupeListenerService.toAdminJson(listener, DateTime.now().toUtc()),
      );
    }

    // GET /api/studio/users/<id>  — profile, listening history, devices
    if (studioUserMatch != null && request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final id = int.parse(studioUserMatch.group(1)!);
      final listener = await NupeListener.db.findById(session, id);
      if (listener == null) {
        return _jsonResponse({'error': 'User not found.'}, statusCode: 404);
      }
      return _jsonResponse(await _listenerDetail(session, listener));
    }

    // POST /api/studio/users/<id>/reset-password — returns a one-time temporary password
    final resetMatch = RegExp(
      r'^/api/studio/users/(\d+)/reset-password$',
    ).firstMatch(normalizedPath);
    if (resetMatch != null && request.method == Method.post) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final listener = await NupeListener.db.findById(
        session,
        int.parse(resetMatch.group(1)!),
      );
      if (listener == null) {
        return _jsonResponse({'error': 'User not found.'}, statusCode: 404);
      }
      final temp = _temporaryPassword();
      listener.passwordHash = await NupeListenerService.hashPassword(temp);
      await NupeListener.db.updateRow(
        session,
        listener,
        columns: (t) => [t.passwordHash],
      );
      return _jsonResponse({'id': listener.id, 'temporary_password': temp});
    }

    // GET /api/studio/overview?tz=<minutes>  — dashboard numbers, charts and activity
    if (normalizedPath == '/api/studio/overview' &&
        request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      return _jsonResponse(await _overview(session, request));
    }

    // GET /api/studio/charts?range=today|week|month&tz=<minutes>
    if (normalizedPath == '/api/studio/charts' &&
        request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      return _jsonResponse(await _charts(session, request));
    }

    // GET /api/studio/reports
    if (normalizedPath == '/api/studio/reports' &&
        request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final reports = await NupeReport.db.find(
        session,
        orderBy: (t) => t.createdAt,
        orderDescending: true,
        limit: 1000,
      );
      final ids = {
        ...reports.map((r) => r.reporterId),
        ...reports.map((r) => r.targetListenerId),
      }.whereType<int>().toSet();
      final people = ids.isEmpty
          ? <NupeListener>[]
          : await NupeListener.db.find(session, where: (t) => t.id.inSet(ids));
      final byId = {for (final l in people) l.id!: l};
      return _jsonResponse({
        'reports': reports.map((r) => _reportJson(r, byId)).toList(),
        'pending': reports.where((r) => r.status == 'pending').length,
      });
    }

    // PUT /api/studio/reports/<id>  {action: approve|remove|ban|dismiss|reopen}
    final reportMatch = RegExp(
      r'^/api/studio/reports/(\d+)$',
    ).firstMatch(normalizedPath);
    if (reportMatch != null && request.method == Method.put) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final report = await NupeReport.db.findById(
        session,
        int.parse(reportMatch.group(1)!),
      );
      if (report == null) {
        return _jsonResponse({'error': 'Report not found.'}, statusCode: 404);
      }
      String action = '';
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        action = data['action'] as String? ?? '';
      } catch (_) {}
      const statusFor = {
        'approve': 'approved',
        'remove': 'removed',
        'ban': 'banned',
        'dismiss': 'dismissed',
        'reopen': 'pending',
      };
      final newStatus = statusFor[action];
      if (newStatus == null) {
        return _jsonResponse({
          'error': 'Unknown action "$action".',
        }, statusCode: 400);
      }
      if (action == 'ban') {
        final target = report.targetListenerId == null
            ? null
            : await NupeListener.db.findById(session, report.targetListenerId!);
        if (target == null) {
          return _jsonResponse({
            'error':
                'This report isn’t linked to a listener account, so there is no one to ban.',
          }, statusCode: 400);
        }
        target.isDisabled = true;
        await NupeListener.db.updateRow(
          session,
          target,
          columns: (t) => [t.isDisabled],
        );
      }
      if (action == 'remove') _hideReportedItem(report);
      report.status = newStatus;
      report.resolvedAt = newStatus == 'pending'
          ? null
          : DateTime.now().toUtc();
      await NupeReport.db.updateRow(
        session,
        report,
        columns: (t) => [t.status, t.resolvedAt],
      );
      final people = await NupeListener.db.find(
        session,
        where: (t) => t.id.inSet(
          {
            report.reporterId,
            report.targetListenerId,
          }.whereType<int>().toSet().union({-1}),
        ),
      );
      return _jsonResponse(
        _reportJson(report, {for (final l in people) l.id!: l}),
      );
    }

    // GET /api/studio/song-requests
    if (normalizedPath == '/api/studio/song-requests' &&
        request.method == Method.get) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final requests = await NupeSongRequest.db.find(
        session,
        orderBy: (t) => t.createdAt,
        orderDescending: true,
        limit: 1000,
      );
      final ids = requests.map((r) => r.listenerId).toSet();
      final people = ids.isEmpty
          ? <NupeListener>[]
          : await NupeListener.db.find(session, where: (t) => t.id.inSet(ids));
      final byId = {for (final l in people) l.id!: l};
      return _jsonResponse({
        'requests': requests.map((r) => _songRequestJson(r, byId)).toList(),
      });
    }

    // PUT /api/studio/song-requests/<id>  {status: pending|added|declined}
    final songRequestMatch = RegExp(
      r'^/api/studio/song-requests/(\d+)$',
    ).firstMatch(normalizedPath);
    if (songRequestMatch != null && request.method == Method.put) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final songRequest = await NupeSongRequest.db.findById(
        session,
        int.parse(songRequestMatch.group(1)!),
      );
      if (songRequest == null) {
        return _jsonResponse({'error': 'Request not found.'}, statusCode: 404);
      }
      Object? status;
      try {
        status = (jsonDecode(await request.readAsString()) as Map)['status'];
      } catch (_) {}
      if (status is! String ||
          !const {'pending', 'added', 'declined'}.contains(status)) {
        return _jsonResponse({
          'error': 'status must be pending, added or declined.',
        }, statusCode: 400);
      }
      songRequest.status = status;
      songRequest.resolvedAt = status == 'pending'
          ? null
          : DateTime.now().toUtc();
      await NupeSongRequest.db.updateRow(
        session,
        songRequest,
        columns: (t) => [t.status, t.resolvedAt],
      );
      final listener = await NupeListener.db.findById(
        session,
        songRequest.listenerId,
      );
      return _jsonResponse(
        _songRequestJson(songRequest, {songRequest.listenerId: ?listener}),
      );
    }

    // ---- Nupe Studio: file uploads (songs, artwork, images) — admin only ----
    if (normalizedPath == '/api/studio/uploads' ||
        normalizedPath.startsWith('/api/studio/uploads/')) {
      if (_StudioAdminAuth.validate(request) == null) {
        return _jsonResponse({
          'error': 'Nupe Studio admin sign-in required.',
        }, statusCode: 401);
      }
      final m = RegExp(
        r'^/api/studio/uploads(?:/([a-f0-9]{32})(/complete)?)?$',
      ).firstMatch(normalizedPath);
      if (m == null) {
        return _jsonResponse({'error': 'Not found'}, statusCode: 404);
      }
      final id = m.group(1);
      final complete = m.group(2) != null;
      (int, Map<String, dynamic>) r;
      if (id == null && request.method == Method.post) {
        Map<String, dynamic> data;
        try {
          data =
              jsonDecode(await request.readAsString(maxLength: 4096))
                  as Map<String, dynamic>;
        } catch (_) {
          return _jsonResponse({
            'error': 'Invalid request body.',
          }, statusCode: 400);
        }
        r = await NupeUploads.start(session, data);
      } else if (id != null && !complete && request.method == Method.put) {
        r = await NupeUploads.chunk(session, id, request);
      } else if (id != null && complete && request.method == Method.post) {
        r = await NupeUploads.complete(session, request, id);
      } else if (id != null && !complete && request.method == Method.delete) {
        r = await NupeUploads.cancel(session, id);
      } else {
        return _jsonResponse({'error': 'Method not allowed'}, statusCode: 405);
      }
      return _jsonResponse(r.$2, statusCode: r.$1);
    }

    // ---- Listener presence: any request carrying a valid listener token ----
    final listenerId = NupeListenerService.listenerIdFromRequest(
      session,
      request,
    );
    final playOrDownload = RegExp(
      r'^/api/songs/(\d+)/(play|download)$',
    ).firstMatch(normalizedPath);
    if (playOrDownload != null &&
        request.method == Method.post &&
        !RateLimiter.hit(
          'play|${clientIpOf(request)}',
          max: 120,
          window: const Duration(minutes: 10),
        )) {
      return _tooMany('play|${clientIpOf(request)}');
    }
    if (listenerId != null) {
      String? activity;
      if (playOrDownload != null && request.method == Method.post) {
        final song = _songs
            .where((s) => s['id'].toString() == playOrDownload.group(1))
            .firstOrNull;
        if (song != null) {
          activity = playOrDownload.group(2) == 'play'
              ? 'Listening to ${song['title']}'
              : 'Downloaded ${song['title']}';
        }
      }
      await NupeListenerService.touch(session, listenerId, activity: activity);
    }

    // POST /api/reports  {item_type, item_id, reason, details?, target_user_id?}
    // Sent by the Nupe Songs app; requires a signed-in listener.
    if (normalizedPath == '/api/reports' && request.method == Method.post) {
      if (listenerId == null) {
        return _authError('Sign in to report content.', 401);
      }
      final reporter = await NupeListener.db.findById(session, listenerId);
      if (reporter == null || reporter.isDisabled) {
        return _authError('This account has been disabled.', 403);
      }
      if (!RateLimiter.hit(
        'report|$listenerId',
        max: 20,
        window: const Duration(hours: 1),
      )) {
        return _tooMany('report|$listenerId');
      }
      Map<String, dynamic> data;
      try {
        data = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      } catch (_) {
        return _authError('Invalid request body.', 400);
      }
      const types = {'song', 'comment', 'playlist', 'artist', 'album'};
      final type = '${data['item_type'] ?? ''}'.trim().toLowerCase();
      final itemId = '${data['item_id'] ?? ''}'.trim();
      final reason = '${data['reason'] ?? ''}'.trim();
      if (!types.contains(type) || itemId.isEmpty || reason.isEmpty) {
        return _authError(
          'item_type (song, comment, playlist, artist, album), item_id and reason are required.',
          400,
        );
      }
      final details = '${data['details'] ?? ''}'.trim();
      final report = await NupeReport.db.insertRow(
        session,
        NupeReport(
          itemType: type,
          itemId: itemId.length > 64 ? itemId.substring(0, 64) : itemId,
          itemLabel:
              _itemLabel(type, itemId) ??
              ((data['item_label'] is String)
                  ? _clip(data['item_label'] as String, 120)
                  : null),
          reason: _clip(reason, 120),
          details: details.isEmpty ? null : _clip(details, 1000),
          reporterId: listenerId,
          targetListenerId: data['target_user_id'] is int
              ? data['target_user_id'] as int
              : null,
          status: 'pending',
          createdAt: DateTime.now().toUtc(),
        ),
      );
      return _jsonResponse({
        'id': report.id,
        'status': report.status,
      }, statusCode: 201);
    }

    // POST /api/song-requests  {title, artist?, note?}
    // Sent by the web player and the app; requires a signed-in listener.
    if (normalizedPath == '/api/song-requests' &&
        request.method == Method.post) {
      if (listenerId == null) {
        return _authError('Sign in to request a song.', 401);
      }
      final listener = await NupeListener.db.findById(session, listenerId);
      if (listener == null || listener.isDisabled) {
        return _authError('This account has been disabled.', 403);
      }
      String title, artist, note;
      try {
        final data =
            jsonDecode(await request.readAsString(maxLength: 16384)) as Map;
        String field(String name) =>
            data[name] is String ? (data[name] as String) : '';
        title = _clip(field('title'), 120);
        artist = _clip(field('artist'), 120);
        note = _clip(field('note'), 500);
      } catch (_) {
        return _authError('Invalid request body.', 400);
      }
      if (title.isEmpty) return _authError('Enter the song title.', 400);

      // The same song asked for again while it is still waiting isn't stored twice.
      final waiting = await NupeSongRequest.db.find(
        session,
        where: (t) =>
            t.listenerId.equals(listenerId) & t.status.equals('pending'),
      );
      String key(String title, String? artist) =>
          '${title.toLowerCase()}|${(artist ?? '').toLowerCase()}';
      final same = waiting
          .where((r) => key(r.title, r.artist) == key(title, artist))
          .firstOrNull;
      if (same != null) {
        return _jsonResponse({
          'id': same.id,
          'status': same.status,
          'already_requested': true,
        });
      }
      if (!RateLimiter.hit(
        'song-request|$listenerId',
        max: 10,
        window: const Duration(hours: 1),
      )) {
        return _tooMany('song-request|$listenerId');
      }
      final saved = await NupeSongRequest.db.insertRow(
        session,
        NupeSongRequest(
          title: title,
          artist: artist.isEmpty ? null : artist,
          note: note.isEmpty ? null : note,
          listenerId: listenerId,
          createdAt: DateTime.now().toUtc(),
        ),
      );
      return _jsonResponse({
        'id': saved.id,
        'status': saved.status,
      }, statusCode: 201);
    }

    // Catalog writes (create/update/delete songs, albums, artists, genres)
    // require a Nupe Studio admin session. Public listener actions
    // (play/download counters) remain open.
    final isCatalogPath = RegExp(
      r'^/api/(songs|albums|artists|genres|playlists)(/\d+)?$',
    ).hasMatch(normalizedPath);
    final isWrite =
        request.method == Method.post ||
        request.method == Method.put ||
        request.method == Method.delete;
    if (isCatalogPath &&
        isWrite &&
        _StudioAdminAuth.validate(request) == null) {
      return _jsonResponse(
        {'error': 'Nupe Studio admin sign-in required.'},
        statusCode: 401,
      );
    }

    // 1. GET /api/songs
    if (normalizedPath == '/api/songs' && request.method == Method.get) {
      // Drafts are only visible to the Nupe Studio admin.
      final studio = _StudioAdminAuth.validate(request) != null;
      final enrichedSongs = _songs
          .map(_songOut)
          .where((s) => studio || s['status'] == 'published')
          .toList();
      return _jsonResponse(enrichedSongs);
    }

    // POST /api/songs (Create Song)
    if (normalizedPath == '/api/songs' && request.method == Method.post) {
      try {
        final bodyText = await request.readAsString();
        final data = jsonDecode(bodyText) as Map<String, dynamic>;
        _cleanUrls(data);
        final nextId =
            (_songs
                .map((s) => s['id'] as int)
                .fold(0, (a, b) => a > b ? a : b)) +
            1;

        final newSong = {
          'id': nextId,
          'title': data['title'] ?? 'Untitled Track',
          'artist': {
            'id': data['artist_id'] ?? 1,
            'name': data['artist_name'] ?? 'Unknown Artist',
          },
          'album': {
            'id': data['album_id'] ?? 6,
            'name': data['album_name'] ?? 'Singles',
          },
          'genre': {
            'id': data['genre_id'] ?? 1,
            'name': data['genre_name'] ?? 'Afrobeats',
          },
          'audio_file': data['audio_file'] ?? data['stream_url'] ?? '',
          'stream_url': data['audio_file'] ?? data['stream_url'] ?? '',
          'artwork':
              data['artwork'] ??
              data['artwork_url'] ??
              'https://res.cloudinary.com/dnexiputv/image/upload/albums/Emigun_Cover.png',
          'artwork_url':
              data['artwork'] ??
              data['artwork_url'] ??
              'https://res.cloudinary.com/dnexiputv/image/upload/albums/Emigun_Cover.png',
          'duration_ms': data['duration_ms'] ?? 210000,
          'lyrics': _cleanLyrics(data['lyrics']),
          'lyrics_translation': _cleanLyrics(data['lyrics_translation']),
          'is_favorited': false,
          'status': data['status'] == 'draft' ? 'draft' : 'published',
          'uploaded_at': DateTime.now().toUtc().toIso8601String(),
        };
        _songs.add(newSong);
        return _jsonResponse(_songOut(newSong), statusCode: 201);
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }

    // PUT /api/songs/<id>
    final songPutMatch = RegExp(
      r'^/api/songs/(\d+)$',
    ).firstMatch(normalizedPath);
    if (songPutMatch != null && request.method == Method.put) {
      final id = int.tryParse(songPutMatch.group(1)!);
      final index = _songs.indexWhere((s) => s['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Song not found'}, statusCode: 404);
      }

      try {
        final bodyText = await request.readAsString();
        final data = jsonDecode(bodyText) as Map<String, dynamic>;
        _cleanUrls(data);
        final existing = _songs[index];

        final updated = {
          ...existing,
          if (data.containsKey('title')) 'title': data['title'],
          if (data.containsKey('artist_name'))
            'artist': {
              'id': existing['artist']['id'] ?? 1,
              'name': data['artist_name'],
            },
          if (data.containsKey('album_name'))
            'album': {
              'id': existing['album']['id'] ?? 6,
              'name': data['album_name'],
            },
          if (data.containsKey('genre_name'))
            'genre': {
              'id': existing['genre']['id'] ?? 1,
              'name': data['genre_name'],
            },
          if (data.containsKey('audio_file')) ...{
            'audio_file': data['audio_file'],
            'stream_url': data['audio_file'],
          },
          if (data.containsKey('artwork')) ...{
            'artwork': data['artwork'],
            'artwork_url': data['artwork'],
          },
          if (data.containsKey('duration_ms'))
            'duration_ms': data['duration_ms'],
          if (data.containsKey('lyrics'))
            'lyrics': _cleanLyrics(data['lyrics']),
          if (data.containsKey('lyrics_translation'))
            'lyrics_translation': _cleanLyrics(data['lyrics_translation']),
          if (data['status'] == 'published' || data['status'] == 'draft')
            'status': data['status'],
        };
        _songs[index] = updated;
        return _jsonResponse(_songOut(updated));
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }

    // DELETE /api/songs/<id>
    if (songPutMatch != null && request.method == Method.delete) {
      final id = int.tryParse(songPutMatch.group(1)!);
      final index = _songs.indexWhere((s) => s['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Song not found'}, statusCode: 404);
      }
      _songs.removeAt(index);
      return _jsonResponse({'status': 'deleted', 'id': id});
    }

    // 2. POST /api/songs/<id>/play
    final playMatch = RegExp(
      r'^/api/songs/(\d+)/play$',
    ).firstMatch(normalizedPath);
    if (playMatch != null && request.method == Method.post) {
      final songId = playMatch.group(1)!;
      final total = await NupeCatalog.increment(
        session,
        int.parse(songId),
        'streams',
      );
      await _recordPlayEvent(
        session,
        request,
        int.parse(songId),
        'play',
        listenerId,
      );
      return _jsonResponse({
        'status': 'ok',
        'song_id': songId,
        'stream_count': total,
      });
    }

    // 3. POST /api/songs/<id>/download
    final downloadMatch = RegExp(
      r'^/api/songs/(\d+)/download$',
    ).firstMatch(normalizedPath);
    if (downloadMatch != null && request.method == Method.post) {
      final songId = downloadMatch.group(1)!;
      final total = await NupeCatalog.increment(
        session,
        int.parse(songId),
        'downloads',
      );
      await _recordPlayEvent(
        session,
        request,
        int.parse(songId),
        'download',
        listenerId,
      );
      return _jsonResponse({
        'status': 'ok',
        'song_id': songId,
        'download_count': total,
      });
    }

    // 4. GET & POST /api/albums
    if (normalizedPath == '/api/albums') {
      if (request.method == Method.get) {
        return _jsonResponse(_albums);
      } else if (request.method == Method.post) {
        try {
          final bodyText = await request.readAsString();
          final data = jsonDecode(bodyText) as Map<String, dynamic>;
          _cleanUrls(data);
          final nextId =
              (_albums
                  .map((a) => a['id'] as int)
                  .fold(0, (a, b) => a > b ? a : b)) +
              1;
          final newAlbum = {
            'id': nextId,
            'name': data['name'] ?? 'Untitled Album',
            'artist': {
              'id': data['artist_id'] ?? 1,
              'name': data['artist_name'] ?? 'Mahmud Mokwa',
            },
            'artwork':
                data['artwork'] ??
                'https://res.cloudinary.com/dnexiputv/image/upload/albums/Emigun_Cover.png',
            'release_year': data['release_year'] ?? DateTime.now().year,
            'songs': [],
          };
          _albums.add(newAlbum);
          return _jsonResponse(newAlbum, statusCode: 201);
        } catch (e) {
          return _jsonResponse({
            'error': 'Invalid request body.',
          }, statusCode: 400);
        }
      }
    }

    // DELETE /api/albums/<id>
    final albumIdMatch = RegExp(
      r'^/api/albums/(\d+)$',
    ).firstMatch(normalizedPath);
    // PUT /api/albums/<id>  {name?, artist_name?, release_year?, artwork?}
    if (albumIdMatch != null && request.method == Method.put) {
      final id = int.tryParse(albumIdMatch.group(1)!);
      final index = _albums.indexWhere((a) => a['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Album not found'}, statusCode: 404);
      }
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        _cleanUrls(data);
        final existing = _albums[index];
        final oldName = existing['name'];
        final newName = (data['name'] as String?)?.trim();
        if (data.containsKey('name') && (newName == null || newName.isEmpty)) {
          return _jsonResponse({
            'error': 'Album title is required.',
          }, statusCode: 400);
        }
        final artistName = (data['artist_name'] as String?)?.trim();
        final matchedArtist = artistName == null
            ? null
            : _artists.where((a) => a['name'] == artistName).firstOrNull;
        final updated = {
          ...existing,
          'name': ?newName,
          if (artistName != null && artistName.isNotEmpty)
            'artist': {
              'id': matchedArtist?['id'] ?? existing['artist']?['id'] ?? 1,
              'name': artistName,
            },
          if (data.containsKey('release_year'))
            'release_year': data['release_year'] is int
                ? data['release_year']
                : int.tryParse('${data['release_year']}') ??
                      existing['release_year'],
          if (data.containsKey('artwork') &&
              '${data['artwork']}'.trim().isNotEmpty)
            'artwork': data['artwork'],
        };
        _albums[index] = updated;
        // Keep tracks that reference this album in sync with a rename.
        if (newName != null && newName != oldName) {
          for (var i = 0; i < _songs.length; i++) {
            final album = _songs[i]['album'];
            if (album is Map &&
                (album['id'] == id || album['name'] == oldName)) {
              _songs[i] = {
                ..._songs[i],
                'album': {'id': id, 'name': newName},
              };
            }
          }
        }
        return _jsonResponse(updated);
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }

    if (albumIdMatch != null && request.method == Method.delete) {
      final id = int.tryParse(albumIdMatch.group(1)!);
      _albums.removeWhere((a) => a['id'] == id);
      return _jsonResponse({'status': 'deleted', 'id': id});
    }

    // 5. GET & POST /api/artists
    if (normalizedPath == '/api/artists') {
      if (request.method == Method.get) {
        return _jsonResponse(_artists.map(_artistOut).toList());
      } else if (request.method == Method.post) {
        try {
          final bodyText = await request.readAsString();
          final data = jsonDecode(bodyText) as Map<String, dynamic>;
          _cleanUrls(data);
          final nextId =
              (_artists
                  .map((a) => a['id'] as int)
                  .fold(0, (a, b) => a > b ? a : b)) +
              1;
          final newArtist = {
            'id': nextId,
            'name': data['name'] ?? 'New Artist',
            'image':
                data['image'] ??
                'https://res.cloudinary.com/dnexiputv/image/upload/artists/Mahmud_Mokwa.png',
            'bio': data['bio'] ?? 'Nupe recording artist.',
            if ('${data['username'] ?? ''}'.trim().isNotEmpty)
              'username': _slug('${data['username']}'),
            'created_at': DateTime.now().toUtc().toIso8601String(),
          };
          _artists.add(newArtist);
          return _jsonResponse(_artistOut(newArtist), statusCode: 201);
        } catch (e) {
          return _jsonResponse({
            'error': 'Invalid request body.',
          }, statusCode: 400);
        }
      }
    }

    // DELETE /api/artists/<id>
    final artistIdMatch = RegExp(
      r'^/api/artists/(\d+)$',
    ).firstMatch(normalizedPath);
    // PUT /api/artists/<id>  {name?, image?, bio?}
    if (artistIdMatch != null && request.method == Method.put) {
      final id = int.tryParse(artistIdMatch.group(1)!);
      final index = _artists.indexWhere((a) => a['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Artist not found'}, statusCode: 404);
      }
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        _cleanUrls(data);
        final existing = _artists[index];
        final oldName = existing['name'];
        final newName = (data['name'] as String?)?.trim();
        if (data.containsKey('name') && (newName == null || newName.isEmpty)) {
          return _jsonResponse({
            'error': 'Artist name is required.',
          }, statusCode: 400);
        }
        final updated = {
          ...existing,
          'name': ?newName,
          if (data.containsKey('image') && '${data['image']}'.trim().isNotEmpty)
            'image': data['image'],
          if (data.containsKey('bio')) 'bio': data['bio'],
          if ('${data['username'] ?? ''}'.trim().isNotEmpty)
            'username': _slug('${data['username']}'),
        };
        _artists[index] = updated;
        // Keep tracks and albums credited to this artist in sync with a rename.
        if (newName != null && newName != oldName) {
          bool matches(dynamic a) =>
              a is Map && (a['id'] == id || a['name'] == oldName);
          for (var i = 0; i < _songs.length; i++) {
            if (matches(_songs[i]['artist'])) {
              _songs[i] = {
                ..._songs[i],
                'artist': {'id': id, 'name': newName},
              };
            }
          }
          for (var i = 0; i < _albums.length; i++) {
            if (matches(_albums[i]['artist'])) {
              _albums[i] = {
                ..._albums[i],
                'artist': {'id': id, 'name': newName},
              };
            }
          }
        }
        return _jsonResponse(_artistOut(updated));
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }

    if (artistIdMatch != null && request.method == Method.delete) {
      final id = int.tryParse(artistIdMatch.group(1)!);
      _artists.removeWhere((a) => a['id'] == id);
      return _jsonResponse({'status': 'deleted', 'id': id});
    }

    // 6. GET & POST /api/genres
    if (normalizedPath == '/api/genres') {
      if (request.method == Method.get) {
        return _jsonResponse(_genres.map(_genreOut).toList());
      } else if (request.method == Method.post) {
        try {
          final bodyText = await request.readAsString();
          final data = jsonDecode(bodyText) as Map<String, dynamic>;
          _cleanUrls(data);
          final nextId =
              (_genres
                  .map((g) => g['id'] as int)
                  .fold(0, (a, b) => a > b ? a : b)) +
              1;
          final newGenre = {
            'id': nextId,
            'name': data['name'] ?? 'New Genre',
            'description': data['description'] ?? '',
            if (data['color'] is String) 'color': data['color'],
            if (data['icon'] is String) 'icon': data['icon'],
          };
          _genres.add(newGenre);
          return _jsonResponse(_genreOut(newGenre), statusCode: 201);
        } catch (e) {
          return _jsonResponse({
            'error': 'Invalid request body.',
          }, statusCode: 400);
        }
      }
    }

    // PUT / DELETE /api/genres/<id>  {name?, description?, color?, icon?}
    final genreIdMatch = RegExp(
      r'^/api/genres/(\d+)$',
    ).firstMatch(normalizedPath);
    if (genreIdMatch != null && request.method == Method.put) {
      final id = int.parse(genreIdMatch.group(1)!);
      final index = _genres.indexWhere((g) => g['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Genre not found'}, statusCode: 404);
      }
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        _cleanUrls(data);
        final existing = _genres[index];
        final oldName = existing['name'];
        final newName = (data['name'] as String?)?.trim();
        if (data.containsKey('name') && (newName == null || newName.isEmpty)) {
          return _jsonResponse({
            'error': 'Genre name is required.',
          }, statusCode: 400);
        }
        final updated = {
          ...existing,
          'name': ?newName,
          if (data.containsKey('description'))
            'description': data['description'] ?? '',
          if (data['color'] is String) 'color': data['color'],
          if (data['icon'] is String) 'icon': data['icon'],
        };
        _genres[index] = updated;
        if (newName != null && newName != oldName) {
          for (var i = 0; i < _songs.length; i++) {
            final g = _songs[i]['genre'];
            if (g is Map && g['name'] == oldName) {
              _songs[i] = {
                ..._songs[i],
                'genre': {'id': g['id'], 'name': newName},
              };
            }
          }
        }
        return _jsonResponse(_genreOut(updated));
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }
    if (genreIdMatch != null && request.method == Method.delete) {
      final id = int.parse(genreIdMatch.group(1)!);
      _genres.removeWhere((g) => g['id'] == id);
      return _jsonResponse({'status': 'deleted', 'id': id});
    }

    // GET & POST /api/playlists  (public GET shows published playlists only)
    if (normalizedPath == '/api/playlists') {
      if (request.method == Method.get) {
        final studio = _StudioAdminAuth.validate(request) != null;
        final list =
            _playlists
                .where((p) => studio || p['status'] == 'published')
                .map(_playlistOut)
                .toList()
              ..sort(
                (a, b) =>
                    (b['is_featured'] == true ? 1 : 0) -
                    (a['is_featured'] == true ? 1 : 0),
              );
        return _jsonResponse(list);
      }
      if (request.method == Method.post) {
        try {
          final data =
              jsonDecode(await request.readAsString()) as Map<String, dynamic>;
          _cleanUrls(data);
          final name = (data['name'] as String?)?.trim() ?? '';
          if (name.isEmpty) {
            return _jsonResponse({
              'error': 'Playlist name is required.',
            }, statusCode: 400);
          }
          final nextId =
              _playlists
                  .map((p) => p['id'] as int)
                  .fold(0, (a, b) => a > b ? a : b) +
              1;
          final now = DateTime.now().toUtc().toIso8601String();
          final playlist = <String, dynamic>{
            'id': nextId,
            'name': name,
            'description': data['description'] ?? '',
            'cover': data['cover'] ?? '',
            'song_ids': _intList(data['song_ids']),
            'is_featured': data['is_featured'] == true,
            'status': data['status'] == 'draft' ? 'draft' : 'published',
            'creator': 'Nupe Studio',
            'created_at': now,
            'updated_at': now,
          };
          _playlists.add(playlist);
          return _jsonResponse(_playlistOut(playlist), statusCode: 201);
        } catch (e) {
          return _jsonResponse({
            'error': 'Invalid request body.',
          }, statusCode: 400);
        }
      }
    }

    // PUT / DELETE /api/playlists/<id>
    final playlistIdMatch = RegExp(
      r'^/api/playlists/(\d+)$',
    ).firstMatch(normalizedPath);
    if (playlistIdMatch != null && request.method == Method.put) {
      final id = int.parse(playlistIdMatch.group(1)!);
      final index = _playlists.indexWhere((p) => p['id'] == id);
      if (index == -1) {
        return _jsonResponse({'error': 'Playlist not found'}, statusCode: 404);
      }
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        _cleanUrls(data);
        final name = (data['name'] as String?)?.trim();
        if (data.containsKey('name') && (name == null || name.isEmpty)) {
          return _jsonResponse({
            'error': 'Playlist name is required.',
          }, statusCode: 400);
        }
        final updated = {
          ..._playlists[index],
          'name': ?name,
          if (data.containsKey('description'))
            'description': data['description'] ?? '',
          if (data.containsKey('cover')) 'cover': data['cover'] ?? '',
          if (data.containsKey('song_ids'))
            'song_ids': _intList(data['song_ids']),
          if (data['is_featured'] is bool) 'is_featured': data['is_featured'],
          if (data['status'] == 'published' || data['status'] == 'draft')
            'status': data['status'],
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        _playlists[index] = updated;
        return _jsonResponse(_playlistOut(updated));
      } catch (e) {
        return _jsonResponse({
          'error': 'Invalid request body.',
        }, statusCode: 400);
      }
    }
    if (playlistIdMatch != null && request.method == Method.delete) {
      final id = int.parse(playlistIdMatch.group(1)!);
      _playlists.removeWhere((p) => p['id'] == id);
      return _jsonResponse({'status': 'deleted', 'id': id});
    }

    // 7. GET /api/analytics
    if (normalizedPath == '/api/analytics' && request.method == Method.get) {
      final totalStreams = _streamCounts.values.fold(0, (a, b) => a + b);
      final totalDownloads = _downloadCounts.values.fold(0, (a, b) => a + b);

      return _jsonResponse({
        'total_songs': _songs.length,
        'total_artists': _artists.length,
        'total_albums': _albums.length,
        'total_genres': _genres.length,
        'total_streams': totalStreams,
        'total_downloads': totalDownloads,
        'active_listeners': await NupeListenerService.countOnline(session),
        'total_listeners': await NupeListener.db.count(session),
      });
    }

    // ---- Listener accounts (Nupe Songs app) ----

    // 8. POST /api/auth/login  {username | email, password}
    if (normalizedPath == '/api/auth/login' && request.method == Method.post) {
      Map<String, dynamic> data;
      try {
        data = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      } catch (_) {
        return _authError('Invalid request body.', 400);
      }
      final identifier = ((data['username'] ?? data['email']) as String? ?? '')
          .trim()
          .toLowerCase();
      final password = data['password'] as String? ?? '';
      if (identifier.isEmpty || password.isEmpty) {
        return _authError('Username and password are required.', 400);
      }
      final loginIpKey = 'listener-login-ip|${clientIpOf(request)}';
      final loginIdKey = 'listener-login-id|$identifier';
      if (RateLimiter.isBlocked(loginIpKey, max: 30) ||
          RateLimiter.isBlocked(loginIdKey, max: 10)) {
        return _tooMany(loginIdKey);
      }
      final listener = await NupeListener.db.findFirstRow(
        session,
        where: (t) => identifier.contains('@')
            ? t.email.equals(identifier)
            : t.username.equals(identifier),
      );
      var passwordOk = false;
      if (listener == null) {
        await NupeListenerService.dummyVerify(password);
      } else {
        passwordOk = await NupeListenerService.verifyPassword(
          password,
          listener.passwordHash,
        );
      }
      if (listener == null || !passwordOk) {
        RateLimiter.hit(
          loginIpKey,
          max: 1 << 30,
          window: const Duration(minutes: 15),
        );
        RateLimiter.hit(
          loginIdKey,
          max: 1 << 30,
          window: const Duration(minutes: 15),
        );
        return _authError(
          'No active account found with the given credentials.',
          401,
        );
      }
      RateLimiter.reset(loginIdKey);
      if (NupeListenerService.needsRehash(listener.passwordHash)) {
        listener.passwordHash = await NupeListenerService.hashPassword(
          password,
        );
        await NupeListener.db.updateRow(
          session,
          listener,
          columns: (t) => [t.passwordHash],
        );
      }
      if (listener.isDisabled) {
        return _authError('This account has been disabled.', 403);
      }
      final tokens = NupeListenerService.issueTokens(session, listener.id!);
      await NupeListenerService.touch(
        session,
        listener.id!,
        activity: 'Signed in',
        platform: data['platform'] as String?,
      );
      return _jsonResponse({
        'access': tokens.access,
        'refresh': tokens.refresh,
        'username': listener.username,
        'email': listener.email,
        'user': NupeListenerService.toProfileJson(listener),
      });
    }

    // 9. POST /api/auth/register  {username, email, password, first_name?, last_name?}
    if (normalizedPath == '/api/auth/register' &&
        request.method == Method.post) {
      final regKey = 'listener-register|${clientIpOf(request)}';
      if (!RateLimiter.hit(regKey, max: 10, window: const Duration(hours: 1))) {
        return _tooMany(regKey);
      }
      Map<String, dynamic> data;
      try {
        data = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      } catch (_) {
        return _authError('Invalid request body.', 400);
      }
      final username = NupeListenerService.normalizeUsername(
        data['username'] as String? ?? '',
      );
      final email = NupeListenerService.normalizeEmail(
        data['email'] as String? ?? '',
      );
      final password = data['password'] as String? ?? '';
      var firstName = (data['first_name'] as String?)?.trim();
      var lastName = (data['last_name'] as String?)?.trim();
      final fullName = (data['full_name'] as String?)?.trim();
      if ((firstName == null || firstName.isEmpty) &&
          fullName != null &&
          fullName.isNotEmpty) {
        final parts = fullName.split(RegExp(r'\s+'));
        firstName = parts.first;
        lastName = parts.length > 1 ? parts.sublist(1).join(' ') : lastName;
      }

      final errors = NupeListenerService.validateRegistration(
        username: username,
        email: email,
        password: password,
      );
      if (errors.isEmpty) {
        if (await NupeListener.db.count(
              session,
              where: (t) => t.username.equals(username),
            ) >
            0) {
          errors['username'] = ['A user with that username already exists.'];
        }
        if (await NupeListener.db.count(
              session,
              where: (t) => t.email.equals(email),
            ) >
            0) {
          errors['email'] = ['A user with that email already exists.'];
        }
      }
      if (errors.isNotEmpty) {
        return _jsonResponse({
          ...errors,
          'detail': errors.values.first.first,
          'error': errors.values.first.first,
        }, statusCode: 400);
      }

      final now = DateTime.now().toUtc();
      final NupeListener listener;
      try {
        listener = await NupeListener.db.insertRow(
          session,
          NupeListener(
            username: username,
            email: email,
            firstName: InputSanitizer.optionalText(firstName, maxLength: 60),
            lastName: InputSanitizer.optionalText(lastName, maxLength: 60),
            passwordHash: await NupeListenerService.hashPassword(password),
            createdAt: now,
            lastSeenAt: now,
            lastActivity: 'Created account',
            platform: data['platform'] as String?,
          ),
        );
      } catch (e) {
        // Unique index race: someone took the username/email meanwhile.
        return _authError(
          'A user with that username or email already exists.',
          400,
        );
      }
      final tokens = NupeListenerService.issueTokens(session, listener.id!);
      return _jsonResponse({
        'access': tokens.access,
        'refresh': tokens.refresh,
        'username': listener.username,
        'email': listener.email,
        'user': NupeListenerService.toProfileJson(listener),
      }, statusCode: 201);
    }

    // 10. GET /api/auth/me
    if (normalizedPath == '/api/auth/me' && request.method == Method.get) {
      if (listenerId == null) {
        return _authError(
          'Authentication credentials were not provided or are invalid.',
          401,
        );
      }
      final listener = await NupeListener.db.findById(session, listenerId);
      if (listener == null || listener.isDisabled) {
        return _authError('User not found or disabled.', 401);
      }
      return _jsonResponse(NupeListenerService.toProfileJson(listener));
    }

    // 11. POST /api/auth/token/refresh  {refresh}
    if (normalizedPath == '/api/auth/token/refresh' &&
        request.method == Method.post) {
      final refreshKey = 'listener-refresh|${clientIpOf(request)}';
      if (!RateLimiter.hit(
        refreshKey,
        max: 60,
        window: const Duration(minutes: 10),
      )) {
        return _tooMany(refreshKey);
      }
      String refresh = '';
      try {
        final data =
            jsonDecode(await request.readAsString()) as Map<String, dynamic>;
        refresh = data['refresh'] as String? ?? '';
      } catch (_) {}
      final id = NupeListenerService.verifyToken(
        session,
        refresh,
        type: 'refresh',
      );
      final listener = id == null
          ? null
          : await NupeListener.db.findById(session, id);
      if (listener == null || listener.isDisabled) {
        return _authError('Token is invalid or expired.', 401);
      }
      final tokens = NupeListenerService.issueTokens(session, listener.id!);
      await NupeListenerService.touch(session, listener.id!);
      return _jsonResponse({
        'access': tokens.access,
        'refresh': tokens.refresh,
      });
    }

    // 12. POST /api/auth/heartbeat  {activity?, platform?} — keeps "online" status fresh
    if (normalizedPath == '/api/auth/heartbeat' &&
        request.method == Method.post) {
      if (listenerId == null) {
        return _authError(
          'Authentication credentials were not provided or are invalid.',
          401,
        );
      }
      String? activity;
      String? platform;
      try {
        final body = await request.readAsString();
        if (body.isNotEmpty) {
          final data = jsonDecode(body) as Map<String, dynamic>;
          activity = data['activity'] as String?;
          platform = data['platform'] as String?;
        }
      } catch (_) {}
      await NupeListenerService.touch(
        session,
        listenerId,
        activity: activity,
        platform: platform,
      );
      return _jsonResponse({'status': 'ok'});
    }

    // 13. POST /api/auth/logout
    if (normalizedPath == '/api/auth/logout' && request.method == Method.post) {
      if (listenerId != null) {
        await NupeListenerService.touch(
          session,
          listenerId,
          activity: NupeListenerService.signedOutActivity,
        );
      }
      return _jsonResponse({'status': 'ok'});
    }

    // Fallback 404 for unmatched /api routes
    return _jsonResponse(
      {'error': 'Not Found', 'path': path},
      statusCode: 404,
    );
  }

  // ---------------------------------------------------------------------------
  // Studio helpers: events, stats, reports
  // ---------------------------------------------------------------------------

  static String _clip(String value, int max) {
    final v = value.trim();
    return v.length <= max ? v : v.substring(0, max);
  }

  static List<int> _intList(dynamic value) => value is List
      ? value
            .map((v) => v is int ? v : int.tryParse('$v'))
            .whereType<int>()
            .toList()
      : <int>[];

  static String _temporaryPassword() {
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(10, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<void> _recordPlayEvent(
    Session session,
    Request request,
    int songId,
    String kind,
    int? listenerId,
  ) async {
    try {
      String? platform;
      if (listenerId != null) {
        platform = (await NupeListener.db.findById(
          session,
          listenerId,
        ))?.platform;
      }
      await NupePlayEvent.db.insertRow(
        session,
        NupePlayEvent(
          songId: songId,
          listenerId: listenerId,
          kind: kind,
          platform: platform,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    } catch (e) {
      session.log('Nupe play event not recorded: $e', level: LogLevel.warning);
    }
  }

  static Future<Map<int, int>> _streamsPerListener(Session session) async {
    final out = <int, int>{};
    try {
      final result = await session.db.unsafeQuery(
        'SELECT "listenerId", COUNT(*) FROM nupe_play_event '
        'WHERE kind = \'play\' AND "listenerId" IS NOT NULL GROUP BY "listenerId"',
      );
      for (final row in result) {
        out[row[0] as int] = (row[1] as num).toInt();
      }
    } catch (e) {
      session.log('Stream totals unavailable: $e', level: LogLevel.warning);
    }
    return out;
  }

  /// Client timezone: `tz` uses JavaScript's getTimezoneOffset() convention
  /// (minutes to add to local time to get UTC). Returns local = utc + offset.
  static Duration _tzOffset(Request request) {
    final tz = int.tryParse(request.url.queryParameters['tz'] ?? '') ?? 0;
    return Duration(minutes: -tz.clamp(-840, 840));
  }

  /// UTC instant of local midnight [daysAgo] days before today.
  static DateTime _localMidnight(DateTime nowUtc, Duration off, int daysAgo) {
    final l = nowUtc.add(off);
    return DateTime.utc(l.year, l.month, l.day - daysAgo).subtract(off);
  }

  static String _dayKey(DateTime utc, Duration off) {
    final l = utc.add(off);
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic>? _songById(int id) =>
      _songs.where((s) => s['id'] == id).firstOrNull;

  Map<String, dynamic> _songRef(int id) {
    final s = _songById(id);
    return {
      'id': id,
      'title': s?['title'] ?? 'Deleted track #$id',
      'artist': (s?['artist'] as Map?)?['name'] ?? '',
      'artwork': s?['artwork'] ?? '',
      'genre': (s?['genre'] as Map?)?['name'] ?? '',
    };
  }

  static List<Map<String, dynamic>> _rank(
    Map<String, int> counts,
    int limit,
    Map<String, dynamic> Function(String key, int count) build,
  ) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).map((e) => build(e.key, e.value)).toList();
  }

  Future<Map<String, dynamic>> _overview(
    Session session,
    Request request,
  ) async {
    final now = DateTime.now().toUtc();
    final off = _tzOffset(request);
    final today = _localMidnight(now, off, 0);
    final yesterday = _localMidnight(now, off, 1);
    final start = _localMidnight(now, off, 13);
    final week = _localMidnight(now, off, 6);
    final prevWeek = _localMidnight(now, off, 13);

    final events = await NupePlayEvent.db.find(
      session,
      where: (t) => t.createdAt >= start,
    );
    final listeners = await NupeListener.db.find(session);
    final online = await NupeListenerService.countOnline(session);

    final days = [
      for (var i = 13; i >= 0; i--) _dayKey(_localMidnight(now, off, i), off),
    ];
    final streamsPerDay = {for (final d in days) d: 0};
    final downloadsPerDay = {for (final d in days) d: 0};
    final newPerDay = {for (final d in days) d: 0};
    final songCounts = <String, int>{};
    final artistCounts = <String, int>{};
    var streamsToday = 0,
        streamsYesterday = 0,
        downloadsToday = 0,
        streams7 = 0,
        streamsPrev7 = 0;

    for (final e in events) {
      final key = _dayKey(e.createdAt, off);
      if (e.kind == 'download') {
        if (downloadsPerDay.containsKey(key)) {
          downloadsPerDay[key] = downloadsPerDay[key]! + 1;
        }
        if (!e.createdAt.isBefore(today)) downloadsToday++;
        continue;
      }
      if (streamsPerDay.containsKey(key)) {
        streamsPerDay[key] = streamsPerDay[key]! + 1;
      }
      if (!e.createdAt.isBefore(today)) {
        streamsToday++;
      } else if (!e.createdAt.isBefore(yesterday)) {
        streamsYesterday++;
      }
      if (!e.createdAt.isBefore(week)) {
        streams7++;
        songCounts['${e.songId}'] = (songCounts['${e.songId}'] ?? 0) + 1;
        final artist = _songRef(e.songId)['artist'] as String;
        if (artist.isNotEmpty) {
          artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
        }
      } else if (!e.createdAt.isBefore(prevWeek)) {
        streamsPrev7++;
      }
    }

    var newToday = 0, newYesterday = 0, new7 = 0, newPrev7 = 0;
    for (final l in listeners) {
      final key = _dayKey(l.createdAt, off);
      if (newPerDay.containsKey(key)) newPerDay[key] = newPerDay[key]! + 1;
      if (!l.createdAt.isBefore(today)) {
        newToday++;
      } else if (!l.createdAt.isBefore(yesterday)) {
        newYesterday++;
      }
      if (!l.createdAt.isBefore(week)) {
        new7++;
      } else if (!l.createdAt.isBefore(prevWeek)) {
        newPrev7++;
      }
    }

    // Recent activity: new listeners, uploads, reports
    final activity = <Map<String, dynamic>>[];
    final recentListeners = [...listeners]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final l in recentListeners.take(10)) {
      activity.add({
        'type': 'listener',
        'title': NupeListenerService.fullName(l),
        'subtitle': '@${l.username} joined',
        'id': l.id,
        'at': l.createdAt.toIso8601String(),
      });
    }
    for (final s in _songs.where((s) => s['uploaded_at'] != null)) {
      activity.add({
        'type': 'upload',
        'title': s['title'],
        'subtitle': 'Uploaded · ${(s['artist'] as Map?)?['name'] ?? ''}',
        'id': s['id'],
        'at': s['uploaded_at'],
      });
    }
    final reports = await NupeReport.db.find(
      session,
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 10,
    );
    for (final r in reports) {
      activity.add({
        'type': 'report',
        'title': r.itemLabel ?? '${r.itemType} #${r.itemId}',
        'subtitle': 'Reported · ${r.reason}',
        'id': r.id,
        'at': r.createdAt.toIso8601String(),
      });
    }
    activity.sort((a, b) => '${b['at']}'.compareTo('${a['at']}'));

    return {
      'kpis': {
        'listeners_total': listeners.length,
        'online': online,
        'new_today': newToday,
        'new_yesterday': newYesterday,
        'new_7d': new7,
        'new_prev_7d': newPrev7,
        'streams_today': streamsToday,
        'streams_yesterday': streamsYesterday,
        'downloads_today': downloadsToday,
        'streams_7d': streams7,
        'streams_prev_7d': streamsPrev7,
      },
      'streams_per_day': [
        for (final d in days)
          {
            'date': d,
            'streams': streamsPerDay[d],
            'downloads': downloadsPerDay[d],
          },
      ],
      'new_listeners_per_day': [
        for (final d in days) {'date': d, 'count': newPerDay[d]},
      ],
      'top_songs': _rank(
        songCounts,
        5,
        (k, c) => {..._songRef(int.parse(k)), 'count': c},
      ),
      'top_artists': _rank(artistCounts, 5, (k, c) {
        final a = _artists.where((x) => x['name'] == k).firstOrNull;
        return {'name': k, 'image': a?['image'], 'count': c};
      }),
      'activity': activity.take(15).toList(),
      'pending_reports': await NupeReport.db.count(
        session,
        where: (t) => t.status.equals('pending'),
      ),
      'server_time': now.toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> _charts(Session session, Request request) async {
    final now = DateTime.now().toUtc();
    final off = _tzOffset(request);
    final range = request.url.queryParameters['range'] ?? 'week';
    final daysBack = switch (range) {
      'today' => 0,
      'month' => 29,
      _ => 6,
    };
    final from = _localMidnight(now, off, daysBack);
    final events = await NupePlayEvent.db.find(
      session,
      where: (t) => (t.createdAt >= from) & t.kind.equals('play'),
    );

    final songCounts = <String, int>{};
    final artistCounts = <String, int>{};
    final genreCounts = <String, int>{};
    final listenerCounts = <String, int>{};
    for (final e in events) {
      final ref = _songRef(e.songId);
      songCounts['${e.songId}'] = (songCounts['${e.songId}'] ?? 0) + 1;
      final artist = ref['artist'] as String;
      if (artist.isNotEmpty) {
        artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
      }
      final genre = ref['genre'] as String;
      if (genre.isNotEmpty) genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
      if (e.listenerId != null) {
        listenerCounts['${e.listenerId}'] =
            (listenerCounts['${e.listenerId}'] ?? 0) + 1;
      }
    }
    final topListenerIds = _rank(
      listenerCounts,
      10,
      (k, c) => {'id': int.parse(k), 'count': c},
    );
    final ids = topListenerIds.map((r) => r['id'] as int).toSet();
    final people = ids.isEmpty
        ? <NupeListener>[]
        : await NupeListener.db.find(session, where: (t) => t.id.inSet(ids));
    final byId = {for (final l in people) l.id!: l};

    return {
      'range': range,
      'from': from.toIso8601String(),
      'total_streams': events.length,
      'unique_listeners': listenerCounts.length,
      'anonymous_streams': events.where((e) => e.listenerId == null).length,
      'top_songs': _rank(
        songCounts,
        10,
        (k, c) => {..._songRef(int.parse(k)), 'count': c},
      ),
      'top_artists': _rank(artistCounts, 10, (k, c) {
        final a = _artists.where((x) => x['name'] == k).firstOrNull;
        return {'name': k, 'image': a?['image'], 'count': c};
      }),
      'top_genres': _rank(genreCounts, 10, (k, c) {
        final g = _genres.where((x) => x['name'] == k).firstOrNull;
        return {
          'name': k,
          'color': g == null ? null : _genreOut(g)['color'],
          'count': c,
        };
      }),
      'top_listeners': topListenerIds.map((r) {
        final l = byId[r['id']];
        return {
          'id': r['id'],
          'full_name': l == null
              ? 'Deleted listener'
              : NupeListenerService.fullName(l),
          'username': l?.username ?? '',
          'email': l?.email ?? '',
          'count': r['count'],
        };
      }).toList(),
    };
  }

  Future<Map<String, dynamic>> _listenerDetail(
    Session session,
    NupeListener l,
  ) async {
    final now = DateTime.now().toUtc();
    final events = await NupePlayEvent.db.find(
      session,
      where: (t) => t.listenerId.equals(l.id),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 2000,
    );
    final devices = <String, Map<String, dynamic>>{};
    void seeDevice(String? platform, DateTime at, {bool counted = true}) {
      final key = (platform == null || platform.trim().isEmpty)
          ? 'unknown'
          : platform.trim().toLowerCase();
      final d = devices.putIfAbsent(
        key,
        () => {'platform': key, 'last_used': at.toIso8601String(), 'plays': 0},
      );
      if (counted) d['plays'] = (d['plays'] as int) + 1;
      if (at.toIso8601String().compareTo(d['last_used'] as String) > 0) {
        d['last_used'] = at.toIso8601String();
      }
    }

    for (final e in events) {
      if (e.kind == 'play') seeDevice(e.platform, e.createdAt);
    }
    if (l.platform != null && l.lastSeenAt != null) {
      seeDevice(l.platform, l.lastSeenAt!, counted: false);
    }
    final songCounts = <String, int>{};
    for (final e in events.where((e) => e.kind == 'play')) {
      songCounts['${e.songId}'] = (songCounts['${e.songId}'] ?? 0) + 1;
    }
    return {
      ...NupeListenerService.toAdminJson(l, now),
      'first_name': l.firstName ?? '',
      'last_name': l.lastName ?? '',
      'total_streams': events.where((e) => e.kind == 'play').length,
      'total_downloads': events.where((e) => e.kind == 'download').length,
      'devices': devices.values.toList()
        ..sort((a, b) => '${b['last_used']}'.compareTo('${a['last_used']}')),
      'top_songs': _rank(
        songCounts,
        5,
        (k, c) => {..._songRef(int.parse(k)), 'count': c},
      ),
      'history': events
          .take(50)
          .map(
            (e) => {
              ..._songRef(e.songId),
              'kind': e.kind,
              'platform': e.platform,
              'at': e.createdAt.toIso8601String(),
            },
          )
          .toList(),
    };
  }

  String? _itemLabel(String type, String id) {
    final n = int.tryParse(id);
    Map<String, dynamic>? found;
    switch (type) {
      case 'song':
        found = _songs.where((s) => s['id'] == n).firstOrNull;
        return found?['title'] as String?;
      case 'artist':
        found = _artists.where((a) => a['id'] == n).firstOrNull;
      case 'album':
        found = _albums.where((a) => a['id'] == n).firstOrNull;
      case 'playlist':
        found = _playlists.where((p) => p['id'] == n).firstOrNull;
    }
    return found?['name'] as String?;
  }

  /// "Remove" on a report unpublishes the item where the studio can (songs, playlists).
  void _hideReportedItem(NupeReport report) {
    final n = int.tryParse(report.itemId);
    if (report.itemType == 'song') {
      final i = _songs.indexWhere((s) => s['id'] == n);
      if (i != -1) _songs[i] = {..._songs[i], 'status': 'draft'};
    } else if (report.itemType == 'playlist') {
      final i = _playlists.indexWhere((p) => p['id'] == n);
      if (i != -1) _playlists[i] = {..._playlists[i], 'status': 'draft'};
    }
  }

  Map<String, dynamic> _songRequestJson(
    NupeSongRequest r,
    Map<int, NupeListener> people,
  ) {
    final l = people[r.listenerId];
    return {
      'id': r.id,
      'title': r.title,
      'artist': r.artist,
      'note': r.note,
      'listener': {
        'id': r.listenerId,
        'full_name': l == null
            ? 'Deleted listener'
            : NupeListenerService.fullName(l),
        'email': l?.email ?? '',
      },
      'status': r.status,
      'created_at': r.createdAt.toIso8601String(),
      'resolved_at': r.resolvedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> _reportJson(
    NupeReport r,
    Map<int, NupeListener> people,
  ) {
    Map<String, dynamic>? person(int? id) {
      if (id == null) return null;
      final l = people[id];
      return {
        'id': id,
        'full_name': l == null
            ? 'Deleted listener'
            : NupeListenerService.fullName(l),
        'username': l?.username ?? '',
        'email': l?.email ?? '',
        'is_disabled': l?.isDisabled ?? false,
      };
    }

    return {
      'id': r.id,
      'item_type': r.itemType,
      'item_id': r.itemId,
      'item_label': r.itemLabel ?? _itemLabel(r.itemType, r.itemId),
      'reason': r.reason,
      'details': r.details,
      'reporter': person(r.reporterId),
      'target': person(r.targetListenerId),
      'status': r.status,
      'created_at': r.createdAt.toIso8601String(),
      'resolved_at': r.resolvedAt?.toIso8601String(),
    };
  }
}
