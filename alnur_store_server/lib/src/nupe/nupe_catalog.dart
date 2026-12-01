import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// The Nupe Songs catalog, stored in the `nupe_catalog_item` table.
///
/// A fresh copy is loaded for each request, so every server instance sees the
/// same data and nothing is lost on restart. Admin changes go through [edit].
class NupeCatalog {
  NupeCatalog.empty();

  final List<Map<String, dynamic>> songs = [];
  final List<Map<String, dynamic>> artists = [];
  final List<Map<String, dynamic>> albums = [];
  final List<Map<String, dynamic>> genres = [];
  final List<Map<String, dynamic>> playlists = [];
  final Map<String, int> streamCounts = {};
  final Map<String, int> downloadCounts = {};

  /// Rows as loaded, keyed "kind:id", to find what an edit changed.
  final Map<String, NupeCatalogItem> _rows = {};

  Map<String, List<Map<String, dynamic>>> get _lists => {
    'song': songs,
    'artist': artists,
    'album': albums,
    'genre': genres,
    'playlist': playlists,
  };

  static const _metaKind = 'meta';

  /// Serialises catalog edits (and the first seeding) across all instances.
  static const _lockId = 7266001;

  static bool _seeded = false;

  static Future<NupeCatalog> load(Session session) async {
    await _ensureSeeded(session);
    return _read(session);
  }

  /// Runs [action] on the catalog and saves whatever it changed. Edits run one
  /// at a time; if saving fails nothing is written and the request fails.
  static Future<T> edit<T>(
    Session session,
    Future<T> Function(NupeCatalog catalog) action,
  ) async {
    await _ensureSeeded(session);
    return session.db.transaction((tx) async {
      await _lock(session, tx);
      final catalog = await _read(session, tx);
      final result = await action(catalog);
      await catalog._save(session, tx);
      return result;
    });
  }

  /// Adds one to a song's `streams` or `downloads`; returns the new total.
  static Future<int> increment(
    Session session,
    int songId,
    String column,
  ) async {
    if (column != 'streams' && column != 'downloads') {
      throw ArgumentError.value(column, 'column');
    }
    final rows = await session.db.unsafeQuery(
      'UPDATE nupe_catalog_item SET "$column" = "$column" + 1 '
      'WHERE kind = \'song\' AND "itemId" = @id RETURNING "$column"',
      parameters: QueryParameters.named({'id': songId}),
    );
    return rows.isEmpty ? 0 : rows.first.first as int;
  }

  static Future<NupeCatalog> _read(Session session, [Transaction? tx]) async {
    final rows = await NupeCatalogItem.db.find(
      session,
      orderBy: (t) => t.itemId,
      transaction: tx,
    );
    final catalog = NupeCatalog.empty();
    for (final row in rows) {
      final list = catalog._lists[row.kind];
      if (list == null) continue;
      list.add(jsonDecode(row.data) as Map<String, dynamic>);
      catalog._rows['${row.kind}:${row.itemId}'] = row;
      if (row.kind == 'song') {
        catalog.streamCounts['${row.itemId}'] = row.streams;
        catalog.downloadCounts['${row.itemId}'] = row.downloads;
      }
    }
    return catalog;
  }

  Future<void> _save(Session session, Transaction tx) async {
    final now = DateTime.now().toUtc();
    final kept = <String>{};
    for (final MapEntry(key: kind, value: items) in _lists.entries) {
      for (final item in items) {
        final id = item['id'] as int;
        final key = '$kind:$id';
        kept.add(key);
        final data = jsonEncode(item);
        final row = _rows[key];
        if (row == null) {
          await NupeCatalogItem.db.insertRow(
            session,
            NupeCatalogItem(kind: kind, itemId: id, data: data, updatedAt: now),
            transaction: tx,
          );
        } else if (row.data != data) {
          // Only these columns: plays may be counted while an edit runs.
          await NupeCatalogItem.db.updateRow(
            session,
            row.copyWith(data: data, updatedAt: now),
            columns: (t) => [t.data, t.updatedAt],
            transaction: tx,
          );
        }
      }
    }
    for (final MapEntry(:key, value: row) in _rows.entries) {
      if (!kept.contains(key)) {
        await NupeCatalogItem.db.deleteRow(session, row, transaction: tx);
      }
    }
  }

  static Future<void> _lock(Session session, Transaction tx) => session.db
      .unsafeQuery('SELECT pg_advisory_xact_lock($_lockId)', transaction: tx);

  static Future<bool> _hasSeedMarker(
    Session session, [
    Transaction? tx,
  ]) async =>
      await NupeCatalogItem.db.count(
        session,
        where: (t) => t.kind.equals(_metaKind),
        transaction: tx,
      ) >
      0;

  /// Fills an empty table with the starting catalog, once ever: a marker row
  /// keeps deleted items from coming back.
  static Future<void> _ensureSeeded(Session session) async {
    if (_seeded) return;
    if (!await _hasSeedMarker(session)) {
      await session.db.transaction((tx) async {
        await _lock(session, tx);
        if (await _hasSeedMarker(session, tx)) return;
        final now = DateTime.now().toUtc();
        NupeCatalogItem row(String kind, Map<String, dynamic> item) {
          final id = item['id'] as int;
          return NupeCatalogItem(
            kind: kind,
            itemId: id,
            data: jsonEncode(item),
            streams: kind == 'song' ? _seedStreams['$id'] ?? 0 : 0,
            downloads: kind == 'song' ? _seedDownloads['$id'] ?? 0 : 0,
            updatedAt: now,
          );
        }

        await NupeCatalogItem.db.insert(
          session,
          [
            for (final s in _seedSongs) row('song', s),
            for (final a in _seedArtists) row('artist', a),
            for (final a in _seedAlbums) row('album', a),
            for (final g in _seedGenres) row('genre', g),
            NupeCatalogItem(
              kind: _metaKind,
              itemId: 0,
              data: '{"seeded":true}',
              updatedAt: now,
            ),
          ],
          transaction: tx,
        );
      });
    }
    _seeded = true;
  }

  // ---------------------------------------------------------------------------
  // Starting catalog
  // ---------------------------------------------------------------------------

  static const Map<String, int> _seedStreams = {
    '1': 142,
    '2': 98,
    '3': 215,
  };

  static const Map<String, int> _seedDownloads = {
    '1': 45,
    '2': 31,
    '3': 80,
  };

  static const List<Map<String, dynamic>> _seedGenres = [
    {
      'id': 1,
      'name': 'Traditional / Folk',
      'description': 'Roots & cultural folk songs',
    },
    {'id': 2, 'name': 'Afrobeats', 'description': 'Modern afro-fusion & pop'},
    {
      'id': 3,
      'name': 'Love & Romance',
      'description': 'Ballads & acoustic rhythms',
    },
    {
      'id': 4,
      'name': 'Praise & Heritage',
      'description': 'Tribute to Nupe kingdom and elders',
    },
    {
      'id': 5,
      'name': 'Remixes & DJ Mixes',
      'description': 'Club & party tracks',
    },
  ];

  static const List<Map<String, dynamic>> _seedArtists = [
    {
      'id': 1,
      'name': 'Mahmud Mokwa',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Mahmud_Mokwa.png',
      'bio': 'Legendary Nupe folk and traditional recording artist from Mokwa.',
    },
    {
      'id': 2,
      'name': 'Prince Ahmad Chado',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Prince_Ahmad_Chado.png',
      'bio': 'Renowned modern Nupe singer and performer.',
    },
    {
      'id': 3,
      'name': 'Bala MJ',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Bala_MJ.png',
      'bio':
          'Dynamic vocalist blending traditional Nupe rhythm with Afrobeats.',
    },
    {
      'id': 4,
      'name': 'Sadisu Mohammed',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Sadisu_Mohammed.png',
      'bio': 'Nupe cultural musician and community voice.',
    },
    {
      'id': 7,
      'name': 'Salihu Unity',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Salihu_Unity.png',
      'bio': 'Pioneer of unity-themed Nupe peace melodies.',
    },
    {
      'id': 8,
      'name': 'Prince MK',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/Prince_Mk.png',
      'bio': 'Contemporary Nupe Afro-pop rising sensation.',
    },
    {
      'id': 9,
      'name': 'DJ Zubis',
      'image':
          'https://res.cloudinary.com/dnexiputv/image/upload/artists/DJ_Zubis.png',
      'bio': 'Leading DJ and remix producer for Nupe hits.',
    },
  ];

  static const List<Map<String, dynamic>> _seedAlbums = [
    {
      'id': 6,
      'name': 'Emigun',
      'artist': {
        'id': 1,
        'name': 'Mahmud Mokwa',
      },
      'artwork':
          'https://res.cloudinary.com/dnexiputv/image/upload/albums/Emigun_Cover.png',
      'release_year': 2005,
      'songs': [
        {'id': 1},
        {'id': 2},
        {'id': 3},
      ],
    },
  ];

  static const List<Map<String, dynamic>> _seedSongs = [
    {
      'id': 1,
      'title': 'Dabe Dabe',
      'artist': {
        'id': 1,
        'name': 'Mahmud Mokwa',
      },
      'album': {
        'id': 6,
        'name': 'Emigun',
      },
      'genre': {
        'id': 7,
        'name': 'Love',
      },
      'audio_file':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Dabe_Dabe_SNz37Wi.mp3',
      'stream_url':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Dabe_Dabe_SNz37Wi.mp3',
      'artwork':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Dabe_Dabe_Cover_Album.png',
      'artwork_url':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Dabe_Dabe_Cover_Album.png',
      'duration_ms': 240000,
      'lyrics':
          '[00:00.00] (Intro Music)\r\n[00:04.00] Dabe Dabe, egi Nupe\r\n[00:08.00] Gbakako wo, ezhi be kpokpo\r\n[00:12.00] Dabe Dabe, egi Nupe\r\n[00:16.00] Wo yi nupe, de wun na a\r\n[00:20.00] (Melodious Instrumental)\r\n[00:24.00] Gently, gently, child of Nupe\r\n[00:28.00] Walk with pride, the land is bright\r\n[00:32.00] Gently, gently, child of Nupe\r\n[00:36.00] You are Nupe, never forget your roots\r\n[00:40.00] (Instrumental Bridge)\r\n[00:44.00] Ezhingi gwa, de emi gwa\r\n[00:48.00] Soko be kpe, na wo ba lo\r\n[00:52.00] Ka ji awo, Ka ji awo\r\n[00:56.00] Nupe ye bo, yi de laka\r\n[01:00.00] (English Translation)\r\n[01:04.00] Hold my hand, hold my home\r\n[01:08.00] Only God knows where you will go\r\n[01:12.00] Do your best, do your best\r\n[01:16.00] Nupe is loved, we have pride\r\n[01:20.00] (Melodious Instrumental Solo)\r\n[01:30.00] Dabe Dabe, egi Nupe\r\n[01:34.00] Gbakako wo, ezhi be kpokpo\r\n[01:38.00] Dabe Dabe, egi Nupe\r\n[01:42.00] Wo yi nupe, de wun na a\r\n[01:46.00] (English Chorus Repeat)\r\n[01:50.00] Gently, gently, child of Nupe\r\n[01:54.00] Walk with pride, the land is bright\r\n[01:58.00] Gently, gently, child of Nupe\r\n[02:02.00] You are Nupe, never forget your roots\r\n[02:06.00] (Bridge Repeat)\r\n[02:10.00] Ezhingi gwa, de emi gwa\r\n[02:14.00] Soko be kpe, na wo ba lo\r\n[02:18.00] Ka ji awo, Ka ji awo\r\n[02:22.00] Nupe ye bo, yi de laka\r\n[02:26.00] (Outro Music to end)\r\n[02:35.00] (Song completed)\r\n',
      'is_favorited': false,
    },
    {
      'id': 2,
      'title': 'Eganzuma',
      'artist': {
        'id': 1,
        'name': 'Mahmud Mokwa',
      },
      'album': {
        'id': 6,
        'name': 'Emigun',
      },
      'genre': {
        'id': 7,
        'name': 'Love',
      },
      'audio_file':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Eganzuma.mp3',
      'stream_url':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Eganzuma.mp3',
      'artwork':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Eganzuma.jpeg',
      'artwork_url':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Eganzuma.jpeg',
      'duration_ms': 419000,
      'lyrics':
          '[00:00.00] (Intro Beat)\n[00:08.00] Eganzuma, eganzuma\n[00:13.00] Egan na wo ba na, de gbari a\n[00:18.00] Eganzuma, eganzuma\n[00:23.00] Wo da a kpa, egan nda ye\n[00:28.00] (Drum Roll Instrumental)\n[00:33.00] Words of wisdom, words of wisdom\n[00:38.00] The words you speak have weight\n[00:43.00] Words of wisdom, words of wisdom\n[00:48.00] Remember the sayings of the elders\n[00:53.00] (Instrumental Interlude)\n[00:58.00] Soko da, wun yi gaba\n[01:03.00] Enchi le yi, wun la wo gwa\n[01:08.00] Gbako na wo ji, wun ge be\n[01:13.00] Nupe ye bo, ezhi ge!\n[01:18.00] (Traditional Flutes Solo)\n[01:30.00] Walk high, speak true, child of Nupe\n[01:35.00] For the ancestors stand with you\n[01:40.00] Soko be ya wo, de nna ya\n[01:45.00] Eganzuma, Nupe heritage!\n[01:50.00] (Extended Rhythm Interlude)\n[02:10.00] Eganzuma, eganzuma\n[02:15.00] Egan na wo ba na, de gbari a\n[02:20.00] Eganzuma, eganzuma\n[02:25.00] Wo da a kpa, egan nda ye\n[02:30.00] (Drum and Flutes Chorus)\n[02:40.00] Words of wisdom, words of wisdom\n[02:45.00] The words you speak have weight\n[02:50.00] Words of wisdom, words of wisdom\n[02:55.00] Remember the sayings of the elders\n[03:00.00] (Acoustic Guitar Bridge)\n[03:20.00] Soko da, wun yi gaba\n[03:25.00] Enchi le yi, wun la wo gwa\n[03:30.00] Gbako na wo ji, wun ge be\n[03:35.00] Nupe ye bo, ezhi ge!\n[03:40.00] (Melodic Flutes Solo)\n[04:00.00] Walk high, speak true, child of Nupe\n[04:05.00] For the ancestors stand with you\n[04:10.00] Soko be ya wo, de nna ya\n[04:15.00] Eganzuma, Nupe heritage!\n[04:20.00] (Traditional Beat & Chants)\n[04:40.00] Eganzuma, eganzuma\n[04:45.00] Egan na wo ba na, de gbari a\n[04:50.00] Eganzuma, eganzuma\n[04:55.00] Wo da a kpa, egan nda ye\n[05:00.00] (English Verse Repeat)\n[05:05.00] Words of wisdom, words of wisdom\n[05:10.00] The words you speak have weight\n[05:15.00] Words of wisdom, words of wisdom\n[05:20.00] Remember the sayings of the elders\n[05:25.00] (Percussion and Flutes Solo)\n[05:45.00] Soko da, wun yi gaba\n[05:50.00] Enchi le yi, wun la wo gwa\n[05:55.00] Gbako na wo ji, wun ge be\n[06:00.00] Nupe ye bo, ezhi ge!\n[06:05.00] (Traditional Flutes Outro)\n[06:20.00] Eganzuma, Nupe heritage!\n[06:30.00] (Outro Drums Fade)\n[06:40.00] (Song completed)',
      'is_favorited': false,
    },
    {
      'id': 3,
      'title': 'Mokwaci',
      'artist': {
        'id': 3,
        'name': 'Bala MJ',
      },
      'album': {
        'id': 6,
        'name': 'Emigun',
      },
      'genre': {
        'id': 3,
        'name': 'Afrobeats',
      },
      'audio_file':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Mokwa.mp3',
      'stream_url':
          'https://res.cloudinary.com/dnexiputv/video/upload/songs/Mokwa.mp3',
      'artwork':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Sanwo.png',
      'artwork_url':
          'https://res.cloudinary.com/dnexiputv/image/upload/songs/artwork/Sanwo.png',
      'duration_ms': 200000,
      'lyrics':
          '[00:00.00] (Highlife Beat Intro)\n[00:05.00] Mokwa, ezhi gege\n[00:10.00] Mokwa, ezhi nupe\n[00:15.00] Mokwa, na yi da na\n[00:20.00] Ezhi ge, na wo kpa na\n[02:45.00] (Outro Horns to end)\n[02:59.00] (Song completed)',
      'is_favorited': false,
    },
  ];
}
