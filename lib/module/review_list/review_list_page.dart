import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/route/app_router.dart';
import '../../common/vm/base/base.dart';
import '../../common/widget/data_status/data_status_banner.dart';
import '../../common/widget/snack_bar/app_snack_bar.dart';
import 'vm/review_list_vm.dart';
import 'widget/customer_tile.dart';

class ReviewListPage extends StatelessWidget {
  const ReviewListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewListVm>();

    return VmEventListener<String>(
      event: vm.deleteErrorEvent,
      onEvent: (context, error) => AppSnackBar.show(
        context: context,
        tag: 'deleteDraftError',
        params: AppSnackBarParams(
          status: AppSnackBarStatus.error,
          body: context.tr(LocaleKeys.deleteDraftError, namedArgs: {'error': error}),
        ),
      ),
      child: VmEventListener<String>(
        event: vm.downloadErrorEvent,
        onEvent: (context, error) => AppSnackBar.show(
          context: context,
          tag: 'downloadError',
          params: AppSnackBarParams(
            status: AppSnackBarStatus.error,
            body: context.tr(LocaleKeys.downloadError, namedArgs: {'error': error}),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SignalBuilder(
              builder: (context) => DataStatusBanner(
                isLoading: vm.isLoading.value,
                export: vm.loaded.value?.export,
                freshness: vm.freshness.value,
                error: vm.loadError.value,
                onRetry: () => vm.load(refresh: true),
              ),
            ),
            const _Filters(),
            const Divider(height: 1),
            const Expanded(child: _CustomerList()),
          ],
        ),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewListVm>();

    return Padding(
      padding: const EdgeInsets.all(AppDimens.spaceM),
      child: SignalBuilder(
        builder: (context) {
          final managers = vm.accountManagers.value;
          return Wrap(
            spacing: AppDimens.spaceM,
            runSpacing: AppDimens.spaceS,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: vm.selectedAm.value,
                  decoration: InputDecoration(
                    labelText: context.tr(LocaleKeys.reviewsAccountManager),
                  ),
                  items: [
                    for (final am in managers) DropdownMenuItem(value: am, child: Text(am)),
                  ],
                  onChanged: (value) {
                    if (value != null) vm.selectAccountManager(value);
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: InputDecoration(
                    labelText: context.tr(LocaleKeys.reviewsSearch),
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: vm.setQuery,
                ),
              ),
              FilterChip(
                label: Text(context.tr(LocaleKeys.reviewsEnterpriseOnly)),
                selected: vm.enterpriseOnly.value,
                onSelected: (value) => vm.setEnterpriseOnly(value: value),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CustomerList extends StatelessWidget {
  const _CustomerList();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewListVm>();

    return SignalBuilder(
      builder: (context) {
        if (vm.isLoading.value || vm.loaded.value == null) return const SizedBox.shrink();
        if (vm.selectedAm.value == null) {
          return Center(child: Text(context.tr(LocaleKeys.reviewsSelectAccountManager)));
        }
        final rows = vm.rows.value;
        final reviewsError = vm.reviewsError.value;
        return Column(
          children: [
            if (reviewsError != null)
              Padding(
                padding: const EdgeInsets.all(AppDimens.spaceS),
                child: Text(
                  context.tr(
                    LocaleKeys.reviewsLoadReviewsError,
                    namedArgs: {'error': reviewsError},
                  ),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            Expanded(
              child: rows.isEmpty
                  ? Center(child: Text(context.tr(LocaleKeys.reviewsEmpty)))
                  : ListView.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        return CustomerTile(
                          row: row,
                          onOpen: () => context.push(Paths.review(row.customer.id)),
                          onDownloadPdf: vm.downloadPdf,
                          onDeleteDraft: vm.deleteDraft,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
