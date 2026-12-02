import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/route/app_router.dart';
import '../../common/vm/base/base.dart';
import '../../common/widget/data_status/data_status_banner.dart';
import '../../common/widget/snack_bar/app_snack_bar.dart';
import 'entity/customer_row.dart';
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

  /// Wide enough for the longest label in any language.
  static const double _filterLabelWidth = 100;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewListVm>();

    return Padding(
      padding: const EdgeInsets.all(AppDimens.spaceM),
      child: SignalBuilder(
        builder: (context) {
          return Wrap(
            spacing: AppDimens.spaceM,
            runSpacing: AppDimens.spaceS,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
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
              SegmentedButton<ReviewFilter>(
                segments: [
                  for (final filter in ReviewFilter.values)
                    ButtonSegment(
                      value: filter,
                      // A fixed width: sized from the text, the first render measured the
                      // fallback font and wrapped the label once the web font arrived.
                      label: SizedBox(
                        width: _filterLabelWidth,
                        child: Text(
                          context.tr(switch (filter) {
                            ReviewFilter.noReview => LocaleKeys.reviewsFilterNone,
                            ReviewFilter.drafts => LocaleKeys.reviewsFilterDrafts,
                            ReviewFilter.approved => LocaleKeys.reviewStatusApprovedShort,
                            ReviewFilter.all => LocaleKeys.reviewsFilterAll,
                          }),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                ],
                selected: {vm.filter.value},
                // The orange fill marks the selection; a tick would also resize the segments.
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  foregroundColor: AppColors.neutral20,
                  selectedForegroundColor: AppColors.neutral0,
                  selectedBackgroundColor: AppColors.orange,
                  padding: const EdgeInsets.symmetric(horizontal: AppDimens.spaceXS),
                ),
                onSelectionChanged: (value) => vm.setFilter(value.first),
              ),
              if (vm.hasOwnAccounts.value)
                FilterChip(
                  label: Text(context.tr(LocaleKeys.reviewsAllAccounts)),
                  selected: vm.showAll.value,
                  onSelected: (value) => vm.setShowAll(value: value),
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
        final rows = vm.rows.value;
        final showOwner = vm.showAll.value;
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
                          showOwner: showOwner,
                          onOpen: () => context.go(Paths.review(row.customer.id)),
                          onDownload: vm.download,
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
