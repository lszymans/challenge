import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:printing/printing.dart';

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

  @override
  Future<void> download(Uint8List bytes, String fileName) =>
      Printing.sharePdf(bytes: bytes, filename: fileName);
}
