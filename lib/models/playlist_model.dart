class Playlist {
  final int? id;
  final String name;
  final String createdAt;

  Playlist({this.id, required this.name, required this.createdAt});

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'created_at': createdAt};
  }

  factory Playlist.fromMap(Map<String, dynamic> map) {
    return Playlist(
      id: map['id'],
      name: map['name'],
      createdAt: map['created_at'] ?? '',
    );
  }
}
