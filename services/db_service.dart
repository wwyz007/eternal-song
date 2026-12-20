import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/run_record.dart';

/// 本地数据库服务（V1：无需登录，数据存本地）
class DbService {
  static final DbService _instance = DbService._internal();
  factory DbService() => _instance;
  DbService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'eternal_song.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE songs(
            id TEXT PRIMARY KEY,
            title TEXT, artist TEXT, album TEXT, path TEXT,
            durationMs INTEGER, coverPath TEXT, coverUrl TEXT, source TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE playlists(
            id TEXT PRIMARY KEY,
            name TEXT, description TEXT, coverPath TEXT,
            songIds TEXT, isSystem INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE history(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            songId TEXT, playedAt TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE run_records(
            id TEXT PRIMARY KEY,
            startTime TEXT, endTime TEXT, durationMs INTEGER,
            distanceMeters REAL, avgPaceSecPerKm INTEGER,
            track TEXT, songId TEXT, songTitle TEXT, posterPath TEXT
          )
        ''');
        // 初始化系统歌单"我喜欢的音乐"
        await db.insert('playlists', Playlist(
          id: 'favorites',
          name: '我喜欢的音乐',
          songIds: const [],
          isSystem: true,
        ).toMap());
      },
    );
  }

  // ---------- 歌曲 ----------
  Future<void> upsertSong(Song song) async {
    final db = await database;
    await db.insert('songs', song.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Song>> allSongs() async {
    final db = await database;
    final rows = await db.query('songs');
    return rows.map((r) => Song.fromMap(r)).toList();
  }

  // ---------- 歌单 ----------
  Future<void> savePlaylist(Playlist playlist) async {
    final db = await database;
    await db.insert('playlists', playlist.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Playlist>> allPlaylists() async {
    final db = await database;
    final rows = await db.query('playlists');
    return rows.map((r) => Playlist.fromMap(r)).toList();
  }

  Future<Playlist?> getPlaylist(String id) async {
    final db = await database;
    final rows = await db.query('playlists', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Playlist.fromMap(rows.first);
  }

  Future<void> deletePlaylist(String id) async {
    final db = await database;
    await db.delete('playlists', where: 'id = ? AND isSystem = 0', whereArgs: [id]);
  }

  // ---------- 播放历史 ----------
  Future<void> addHistory(String songId) async {
    final db = await database;
    await db.insert('history', {
      'songId': songId,
      'playedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<String>> recentSongIds({int limit = 50}) async {
    final db = await database;
    final rows = await db.query('history',
        orderBy: 'playedAt DESC', limit: limit);
    // 去重保序
    final seen = <String>{};
    final result = <String>[];
    for (final r in rows) {
      final id = r['songId'] as String;
      if (!seen.contains(id)) {
        seen.add(id);
        result.add(id);
      }
    }
    return result;
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('history');
  }

  // ---------- 跑步记录 ----------
  Future<void> saveRun(RunRecord record) async {
    final db = await database;
    await db.insert('run_records', record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<RunRecord>> allRuns() async {
    final db = await database;
    final rows = await db.query('run_records', orderBy: 'startTime DESC');
    return rows.map((r) => RunRecord.fromMap(r)).toList();
  }
}
