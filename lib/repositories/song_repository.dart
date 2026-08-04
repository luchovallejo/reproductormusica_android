import '../database_helper.dart';
import '../models/song_model.dart';

class SongRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> addSong(Song song) async {
    await _dbHelper.insertSong(song);
  }

  Future<List<Song>> getAllSongs() async {
    return await _dbHelper.getAllSongs();
  }

  Future<List<Song>> searchSongs(String query) async {
    final db = await _dbHelper.database; // ✅ Acceso correcto vía getter
    final result = await db.query(
      'songs',
      where: 'title LIKE ? OR artist LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
    );
    return result.map((json) => Song.fromMap(json)).toList();
  }

  Future<Song?> getSongByPath(String filePath) async {
    return await _dbHelper.getSongByPath(filePath);
  }

  Future<void> deleteAllSongs() async {
    await _dbHelper.deleteAllSongs();
  }

  Future<void> deleteSong(int id) async {
    await _dbHelper.deleteSong(id);
  }

  Future<void> updateSongMetadata(
    String filePath, {
    required String title,
    required String artist,
    required String album,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'songs',
      {'title': title, 'artist': artist, 'album': album},
      where: 'file_path = ?',
      whereArgs: [filePath],
    );
  }

  Future<List<Song>> getMostPlayedSongs({int limit = 20}) async {
    return await _dbHelper.getMostPlayedSongs(limit);
  }

  Future<void> updateSongsOrder(List<int> orderedSongIds) async {
    await _dbHelper.updateSongsOrder(orderedSongIds);
  }

  Future<void> incrementPlayCount(String filePath) async {
    await _dbHelper.incrementPlayCount(filePath);
  }

  // ✅ NUEVO: guarda el año leído de los metadatos (backfill)
  Future<void> updateSongYear(String filePath, int year) async {
    final db = await _dbHelper.database;
    await db.update(
      'songs',
      {'year': year},
      where: 'file_path = ?',
      whereArgs: [filePath],
    );
  }

  Future<List<Song>> getTopPlayedSongs({int limit = 30}) async {
    return await _dbHelper.getTopPlayedSongs(limit: limit);
  }
}
