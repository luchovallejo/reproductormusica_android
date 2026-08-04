class PlaylistSong {
  final int playlistId;
  final int songId;

  PlaylistSong({required this.playlistId, required this.songId});

  Map<String, dynamic> toMap() {
    return {'playlist_id': playlistId, 'song_id': songId};
  }
}
