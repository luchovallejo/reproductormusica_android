import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CoverArtHelper {
  static String? _coversDir;

  static Future<void> initialize() async {
    final appDir = await getApplicationDocumentsDirectory();
    _coversDir = p.join(appDir.path, 'AppMusica', 'covers');
    await Directory(_coversDir!).create(recursive: true);
  }

  static String coverPathFor(String songFilePath) {
    return p.join(
      _coversDir!,
      '${songFilePath.hashCode.abs().toRadixString(16)}.jpg',
    );
  }

  static File? getCoverFile(String songFilePath) {
    if (_coversDir == null) return null;
    final file = File(coverPathFor(songFilePath));
    return file.existsSync() ? file : null;
  }

  static Future<void> saveCover(String songFilePath, Uint8List data) async {
    if (_coversDir == null) return;
    final path = coverPathFor(songFilePath);
    await File(path).writeAsBytes(data);
  }
}
