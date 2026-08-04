import 'package:sqflite/sqflite.dart';
import '../database_helper.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class PlaylistRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Playlist>> getAllPlaylists() async {
    final db = await _dbHelper.database;
    final result = await db.query('playlists', orderBy: 'created_at DESC');
    return result.map((json) => Playlist.fromMap(json)).toList();
  }

  Future<int> createPlaylist(String name) async {
    final db = await _dbHelper.database;
    return await db.insert('playlists', {
      'name': name,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> deletePlaylist(int playlistId) async {
    final db = await _dbHelper.database;
    await db.delete('playlist_songs',
        where: 'playlist_id = ?', whereArgs: [playlistId]);
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  // ✅ Nueva canción entra al FINAL de la playlist (MAX(position) + 1)
  Future<void> addSongToPlaylist(int playlistId, int songId) async {
    final db = await _dbHelper.database;
    final maxResult = await db.rawQuery(
      'SELECT COALESCE(MAX(position), -1) + 1 AS next '
      'FROM playlist_songs WHERE playlist_id = ?',
      [playlistId],
    );
    final next = (maxResult.first['next'] as int?) ?? 0;

    await db.insert(
      'playlist_songs',
      {'playlist_id': playlistId, 'song_id': songId, 'position': next},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeSongFromPlaylist(int playlistId, int songId) async {
    final db = await _dbHelper.database;
    await db.delete(
      'playlist_songs',
      where: 'playlist_id = ? AND song_id = ?',
      whereArgs: [playlistId, songId],
    );
  }

  // ✅ Las canciones salen ORDENADAS por position
  // (rowid como desempate para filas migradas de la v1, todas con position 0)
  Future<List<Song>> getSongsFromPlaylist(int playlistId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT s.* FROM songs s
      INNER JOIN playlist_songs ps ON ps.song_id = s.id
      WHERE ps.playlist_id = ?
      ORDER BY ps.position ASC, ps.rowid ASC
    ''', [playlistId]);
    return result.map((json) => Song.fromMap(json)).toList();
  }

  // ✅ NUEVO: primera canción de la playlist (para la carátula de la tarjeta)
  Future<Song?> getFirstSongFromPlaylist(int playlistId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT s.* FROM songs s
      INNER JOIN playlist_songs ps ON ps.song_id = s.id
      WHERE ps.playlist_id = ?
      ORDER BY ps.position ASC, ps.rowid ASC
      LIMIT 1
    ''', [playlistId]);
    if (result.isEmpty) return null;
    return Song.fromMap(result.first);
  }

  // ✅ NUEVO: vaciar la playlist (las canciones siguen en la librería)
  Future<void> clearPlaylist(int playlistId) async {
    final db = await _dbHelper.database;
    await db.delete(
      'playlist_songs',
      where: 'playlist_id = ?',
      whereArgs: [playlistId],
    );
  }

  // ✅ NUEVO: guarda el nuevo orden completo tras arrastrar
  Future<void> updateSongsOrder(
      int playlistId, List<int> orderedSongIds) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    for (int i = 0; i < orderedSongIds.length; i++) {
      batch.update(
        'playlist_songs',
        {'position': i},
        where: 'playlist_id = ? AND song_id = ?',
        whereArgs: [playlistId, orderedSongIds[i]],
      );
    }
    await batch.commit(noResult: true); // una sola transacción, eficiente
  }
}
