import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/util/formatters.dart';
import '../../common/vm/base/base.dart';
import '../../common/widget/data_status/data_status_banner.dart';
import '../../common/widget/snack_bar/app_snack_bar.dart';
import 'vm/data_import_vm.dart';
import 'widget/current_dataset_card.dart';
import 'widget/import_candidates_table.dart';

class DataImportPage extends StatelessWidget {
  const DataImportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DataImportVm>();

    return VmEventListener<DateTime>(
      event: vm.savedEvent,
      onEvent: (context, date) => AppSnackBar.show(
        context: context,
        tag: 'importSaved',
        params: AppSnackBarParams(
          status: AppSnackBarStatus.success,
          body: context.tr(LocaleKeys.importSaved, namedArgs: {'date': context.formatDate(date)}),
        ),
      ),
      child: VmEventListener<String>(
        event: vm.saveErrorEvent,
        onEvent: (context, error) => AppSnackBar.show(
          context: context,
          tag: 'importSaveError',
          params: AppSnackBarParams(
            status: AppSnackBarStatus.error,
            body: context.tr(LocaleKeys.importSaveError, namedArgs: {'error': error}),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SignalBuilder(
              builder: (context) => DataStatusBanner(
                isLoading: vm.isLoadingCurrent.value,
                export: vm.current.value?.export,
                freshness: vm.freshness.value,
                error: vm.loadError.value,
                onRetry: () => vm.loadCurrent(refresh: true),
              ),
            ),
            const Expanded(child: _ImportForm()),
          ],
        ),
      ),
    );
  }
}

class _ImportForm extends StatelessWidget {
  const _ImportForm();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DataImportVm>();
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimens.spaceL),
      child: SignalBuilder(
        builder: (context) {
          final candidates = vm.candidates.value;
          final missing = vm.missingSources.value;
          final exportDate = vm.exportDate.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (vm.current.value case final current?) ...[
                CurrentDatasetCard(loaded: current),
                const SizedBox(height: AppDimens.spaceL),
              ],
              Text(context.tr(LocaleKeys.importTitle), style: textTheme.headlineSmall),
              const SizedBox(height: AppDimens.spaceS),
              Text(context.tr(LocaleKeys.importDescription)),
              const SizedBox(height: AppDimens.spaceM),
              Wrap(
                spacing: AppDimens.spaceS,
                children: [
                  FilledButton.icon(
                    onPressed: vm.isSaving.value ? null : vm.pickFiles,
                    icon: const Icon(Icons.upload_file),
                    label: Text(context.tr(LocaleKeys.importPickFiles)),
                  ),
                  if (candidates.isNotEmpty)
                    TextButton(
                      onPressed: vm.isSaving.value ? null : vm.clearFiles,
                      child: Text(context.tr(LocaleKeys.importClear)),
                    ),
                ],
              ),
              if (candidates.isNotEmpty) ...[
                const SizedBox(height: AppDimens.spaceM),
                ImportCandidatesTable(candidates: candidates),
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: AppDimens.spaceS),
                  Text(
                    context.tr(
                      LocaleKeys.importMissingSources,
                      namedArgs: {'sources': missing.map((s) => s.fileName).join(', ')},
                    ),
                    style: const TextStyle(color: AppColors.secondary),
                  ),
                ],
                const SizedBox(height: AppDimens.spaceM),
                Wrap(
                  spacing: AppDimens.spaceM,
                  runSpacing: AppDimens.spaceM,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickDate(context, exportDate),
                      icon: const Icon(Icons.event),
                      label: Text(
                        exportDate == null
                            ? context.tr(LocaleKeys.importExportDate)
                            : context.tr(
                                LocaleKeys.importExportDateValue,
                                namedArgs: {'date': context.formatDate(exportDate)},
                              ),
                      ),
                    ),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: context.tr(LocaleKeys.importUploadedBy),
                        ),
                        onChanged: vm.setUploadedBy,
                      ),
                    ),
                    FilledButton(
                      onPressed: vm.canSave.value ? vm.save : null,
                      child: Text(
                        context.tr(
                          vm.isSaving.value ? LocaleKeys.importSaving : LocaleKeys.importSave,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, DateTime? current) async {
    final vm = context.read<DataImportVm>();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) vm.setExportDate(picked);
  }
}
