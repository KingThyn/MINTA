import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Pintu ke dunia luar aplikasi (berbagi dan memilih berkas). Dipisah supaya
/// tes tidak menyentuh plugin.
abstract class FileIo {
  Future<void> shareText({
    required String fileName,
    required String content,
    required String mimeType,
    String? subject,
  });

  /// Isi berkas teks yang dipilih pengguna, atau null bila dibatalkan.
  Future<String?> pickText();
}

class PluginFileIo implements FileIo {
  static const _batasUkuran = 20 * 1024 * 1024;

  @override
  Future<void> shareText({
    required String fileName,
    required String content,
    required String mimeType,
    String? subject,
  }) async {
    final dir = await getTemporaryDirectory();
    await _bersihkanLama(dir);
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: subject ?? fileName,
      ),
    );
  }

  /// Berkas ekspor berisi data keuangan; jangan biarkan menumpuk di cache.
  Future<void> _bersihkanLama(Directory dir) async {
    try {
      await for (final e in dir.list()) {
        if (e is File && e.uri.pathSegments.last.startsWith('minta-')) {
          await e.delete();
        }
      }
    } on FileSystemException {
      // cache akan dibersihkan sistem; tidak perlu menggagalkan ekspor
    }
  }

  @override
  Future<String?> pickText() async {
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null) return null;
    final bytes = await f.readAsBytes();
    if (bytes.length > _batasUkuran) {
      throw const FormatException('Berkas terlalu besar untuk cadangan MINTA.');
    }
    return utf8.decode(bytes, allowMalformed: true);
  }
}
