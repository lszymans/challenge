import 'package:injectable/injectable.dart';

import '../../../common/service/clock.dart';
import '../../../common/vm/base/base.dart';
import '../../../data/dataset/csv_table.dart';
import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/data_source.dart';
import '../../../data/dataset/dataset_parser.dart';
import '../../../data/dataset/export_repository.dart';
import '../../../data/file/file_service.dart';
import '../entity/import_candidate.dart';

@injectable
class DataImportVm extends ViewModel {
  DataImportVm(this._exportRepository, this._fileService, this._clock);

  final IExportRepository _exportRepository;
  final IFileService _fileService;
  final IClock _clock;

  late final _current = createSignal<LoadedExport?>(null, name: 'current');
  ReadonlySignal<LoadedExport?> get current => _current;

  late final _isLoadingCurrent = createSignal<bool>(true, name: 'isLoadingCurrent');
  ReadonlySignal<bool> get isLoadingCurrent => _isLoadingCurrent;

  late final _loadError = createSignal<String?>(null, name: 'loadError');
  ReadonlySignal<String?> get loadError => _loadError;

  late final _candidates = createSignal<List<ImportCandidate>>(const [], name: 'candidates');
  ReadonlySignal<List<ImportCandidate>> get candidates => _candidates;

  late final _exportDate = createSignal<DateTime?>(null, name: 'exportDate');
  ReadonlySignal<DateTime?> get exportDate => _exportDate;

  late final _uploadedBy = createSignal<String>('', name: 'uploadedBy');
  ReadonlySignal<String> get uploadedBy => _uploadedBy;

  late final _isSaving = createSignal<bool>(false, name: 'isSaving');
  ReadonlySignal<bool> get isSaving => _isSaving;

  late final savedEvent = createEvent<DateTime>();
  late final saveErrorEvent = createEvent<String>();

  late final ReadonlySignal<DataFreshness?> freshness = createComputed(() {
    final loaded = _current.value;
    return loaded == null ? null : DataFreshness.of(loaded.export, _clock.now());
  });

  /// Sources a save would be missing.
  late final ReadonlySignal<Set<DataSource>> missingSources = createComputed(() {
    final present = _candidates.value.where((c) => c.isUsable).map((c) => c.source).toSet();
    return DataSource.values.toSet().difference(present);
  });

  late final ReadonlySignal<bool> canSave = createComputed(
    () =>
        !_isSaving.value &&
        _exportDate.value != null &&
        _uploadedBy.value.trim().isNotEmpty &&
        _candidates.value.any((c) => c.isUsable),
  );

  @override
  void onCreate() => loadCurrent();

  void loadCurrent({bool refresh = false}) => launch(() async {
    _isLoadingCurrent.value = true;
    _loadError.value = null;
    try {
      _current.value = await _exportRepository.loadLatest(refresh: refresh);
    } catch (e) {
      _loadError.value = '$e';
    } finally {
      _isLoadingCurrent.value = false;
    }
  });

  void pickFiles() => launch(() async {
    final picked = await _fileService.pickCsvFiles();
    if (picked.isEmpty) return;
    addFiles(picked);
  });

  /// Recognises each file by its columns. A later file for the same source replaces the earlier.
  void addFiles(List<PickedTextFile> files) {
    final next = [..._candidates.value];
    for (final file in files) {
      final candidate = _recognise(file);
      final source = candidate.source;
      if (source != null && candidate.isUsable) {
        final index = next.indexWhere((c) => c.source == source && c.isUsable);
        if (index >= 0) {
          next[index] = candidate.copyWith(replacedEarlier: true);
          continue;
        }
      }
      next.add(candidate);
    }
    _candidates.value = next;
    _exportDate.value ??= _latestDate(next);
  }

  void clearFiles() {
    _candidates.value = const [];
    _exportDate.value = null;
  }

  void setExportDate(DateTime date) => _exportDate.value = dateOnly(date);

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setUploadedBy(String name) => _uploadedBy.value = name;

  void save() => launch(() async {
    if (!canSave.value) return;
    final date = _exportDate.value!;
    _isSaving.value = true;
    try {
      final files = [
        for (final c in _candidates.value.where((c) => c.isUsable))
          ExportFile(source: c.source!, text: c.text!, report: c.report!),
      ];
      await _exportRepository.upload(
        files: files,
        exportDate: date,
        uploadedBy: _uploadedBy.value.trim(),
      );
      clearFiles();
      savedEvent.emit(date);
      _current.value = await _exportRepository.loadLatest(refresh: true);
    } catch (e) {
      saveErrorEvent.emit('$e');
    } finally {
      _isSaving.value = false;
    }
  });

  ImportCandidate _recognise(PickedTextFile file) {
    final CsvTable table;
    try {
      table = CsvTable.parse(file.text);
    } on FormatException catch (e) {
      return ImportCandidate(fileName: file.name, readError: e.message);
    }
    final source = DataSource.detect(table.headers);
    if (source == null) {
      return ImportCandidate(fileName: file.name, closestMatch: DataSource.closest(table.headers));
    }
    final parsed = DatasetParser.parseTable(source, file.name, table);
    return ImportCandidate(
      fileName: file.name,
      source: source,
      text: file.text,
      report: parsed.report,
    );
  }

  /// Defaults the export date to the newest date found, so the as-of date is never in the
  /// future of the data. The person uploading confirms or corrects it.
  DateTime? _latestDate(List<ImportCandidate> candidates) {
    DateTime? latest;
    for (final c in candidates) {
      final date = c.report?.latestDate;
      if (date != null && (latest == null || date.isAfter(latest))) latest = date;
    }
    return latest == null ? null : dateOnly(latest);
  }
}
