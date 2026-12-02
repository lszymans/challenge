import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

class PickedTextFile {
  const PickedTextFile({required this.name, required this.text});

  final String name;
  final String text;
}

abstract class IFileService {
  /// Lets the user pick CSV files. Empty when cancelled.
  Future<List<PickedTextFile>> pickCsvFiles();

  /// Hands a file to the browser as a download.
  Future<void> download(Uint8List bytes, String fileName);
}

@Singleton(as: IFileService)
class FileService implements IFileService {
  @override
  Future<List<PickedTextFile>> pickCsvFiles() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
    final picked = <PickedTextFile>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      picked.add(PickedTextFile(name: file.name, text: utf8.decode(bytes, allowMalformed: true)));
    }
    return picked;
  }

  static const _mimeTypes = {
    'pdf': 'application/pdf',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  };

  @override
  Future<void> download(Uint8List bytes, String fileName) async {
    await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: _mimeTypes[fileName.split('.').last] ?? 'application/octet-stream',
    );
  }
}
