class Song {
  final int? id;
  final String title;
  final String artist;
  final String album;
  final String filePath;
  final int duration; // en milisegundos
  final int playCount; // ✅ veces escuchada
  final int year; // ✅ NUEVO — año del álbum (0 = desconocido)
  final String dateAdded; // ✅ NUEVO — fecha/hora en que se agregó (ISO8601)

  Song({
    this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.filePath,
    required this.duration,
    this.playCount = 0,
    this.year = 0,
    this.dateAdded = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'file_path': filePath,
      'duration': duration,
      'play_count': playCount,
      'year': year, // ✅ NUEVO
      'date_added': dateAdded, // ✅ NUEVO
    };
  }

  factory Song.fromMap(Map<String, dynamic> map) {
    return Song(
      id: map['id'],
      title: map['title'],
      artist: map['artist'],
      album: map['album'],
      filePath: map['file_path'],
      duration: map['duration'],
      playCount: map['play_count'] ?? 0,
      year: map['year'] ?? 0, // ✅ NUEVO
      dateAdded: map['date_added'] ?? '', // ✅ NUEVO
    );
  }
}
