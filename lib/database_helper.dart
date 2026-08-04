import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import 'models/song_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('music_player.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    // ✅ Android: sqflite nativo, sin FFI ni Platform checks
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, fileName);
    return await openDatabase(
      path,
      version: 4, // ✅ v4: year + date_added para ordenamientos
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';

    // ✅ Instalaciones nuevas nacen con play_count
    await db.execute('''
    CREATE TABLE songs (
      id $idType,
      title $textType,
      artist $textType,
      album $textType,
      file_path $textType UNIQUE,
      duration $integerType,
      play_count INTEGER NOT NULL DEFAULT 0,
      year INTEGER NOT NULL DEFAULT 0,
      date_added TEXT NOT NULL DEFAULT ''
    )
    ''');

    await db.execute('''
    CREATE TABLE playlists (
      id $idType,
      name $textType,
      created_at $textType
    )
    ''');

    await db.execute('''
    CREATE TABLE playlist_songs (
      playlist_id INTEGER,
      song_id INTEGER,
      position INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
      FOREIGN KEY (song_id) REFERENCES songs (id) ON DELETE CASCADE,
      PRIMARY KEY (playlist_id, song_id)
    )
    ''');
  }

  // ✅ Migraciones acumulativas: cada if corre solo si hace falta.
  // ⚠️ CADA ALTER va en try/catch: las BD que migraron con versiones
  // anteriores del app pueden YA tener la columna (ej. una BD v2 ya
  // tiene play_count). Si el ALTER falla, openDatabase falla completo
  // y ninguna pantalla puede cargar — ese era el bug del spinner infinito.
  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    Future<void> tryExec(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {
        // La columna ya existía — seguimos
      }
    }

    if (oldVersion < 2) {
      await tryExec(
        'ALTER TABLE playlist_songs ADD COLUMN position INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 3) {
      await tryExec(
        'ALTER TABLE songs ADD COLUMN play_count INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 4) {
      await tryExec(
        'ALTER TABLE songs ADD COLUMN year INTEGER NOT NULL DEFAULT 0',
      );
      await tryExec(
        "ALTER TABLE songs ADD COLUMN date_added TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<int> insertSong(Song song) async {
    final db = await instance.database;
    return await db.insert(
      'songs',
      song.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Song>> getAllSongs() async {
    final db = await instance.database;
    final result = await db.query('songs');
    return result.map((json) => Song.fromMap(json)).toList();
  }

  // ✅ NUEVO: suma 1 reproducción
  Future<void> incrementPlayCount(String filePath) async {
    final db = await instance.database;
    await db.rawUpdate(
      'UPDATE songs SET play_count = play_count + 1 WHERE file_path = ?',
      [filePath],
    );
  }

  // ✅ NUEVO: top de más escuchadas
  Future<List<Song>> getTopPlayedSongs({int limit = 30}) async {
    final db = await instance.database;
    final result = await db.query(
      'songs',
      where: 'play_count > 0',
      orderBy: 'play_count DESC, title ASC',
      limit: limit,
    );
    return result.map((json) => Song.fromMap(json)).toList();
  }

  Future<int> deleteSong(int id) async {
    final db = await instance.database;
    return await db.delete('songs', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAllSongs() async {
    final db = await instance.database;
    return await db.delete('songs');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }

  Future<Song?> getSongByPath(String filePath) async {
    final db = await instance.database;
    final result = await db.query(
      'songs',
      where: 'file_path = ?',
      whereArgs: [filePath],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Song.fromMap(result.first);
  }

  Future<List<Song>> getMostPlayedSongs(int limit) async {
    final db = await instance.database;
    final result = await db.query(
      'songs',
      where: 'play_count > 0',
      orderBy: 'play_count DESC',
      limit: limit,
    );
    return result.map((json) => Song.fromMap(json)).toList();
  }

  // La tabla songs no tiene columna de orden manual; el orden manual
  // solo existe dentro de playlists (playlist_songs.position).
  Future<void> updateSongsOrder(List<int> orderedSongIds) async {}
}
