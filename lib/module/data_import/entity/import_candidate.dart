import '../../../data/dataset/data_source.dart';
import '../../../data/dataset/entity/source_report.dart';

/// A picked file and what the app recognised in it.
class ImportCandidate {
  const ImportCandidate({
    required this.fileName,
    this.source,
    this.text,
    this.report,
    this.closestMatch,
    this.readError,
    this.replacedEarlier = false,
  });

  final String fileName;
  final DataSource? source;
  final String? text;
  final SourceReport? report;

  /// Set when no source matched, to explain which columns are missing.
  final ({DataSource source, Set<String> missing})? closestMatch;
  final String? readError;
  final bool replacedEarlier;

  bool get isUsable => source != null && text != null && report != null;

  ImportCandidate copyWith({bool? replacedEarlier}) => ImportCandidate(
    fileName: fileName,
    source: source,
    text: text,
    report: report,
    closestMatch: closestMatch,
    readError: readError,
    replacedEarlier: replacedEarlier ?? this.replacedEarlier,
  );
}
