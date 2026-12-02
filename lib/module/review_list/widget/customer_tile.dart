import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/util/formatters.dart';
import '../../../common/widget/dialog/confirm_delete_draft.dart';
import '../../../data/review/entity/business_review.dart';
import '../entity/customer_row.dart';

class CustomerTile extends StatelessWidget {
  const CustomerTile({
    super.key,
    required this.row,
    required this.showOwner,
    required this.onOpen,
    required this.onDownloadPdf,
    required this.onDeleteDraft,
  });

  final CustomerRow row;
  final bool showOwner;
  final VoidCallback onOpen;
  final void Function(BusinessReview review) onDownloadPdf;
  final void Function(BusinessReview review) onDeleteDraft;

  @override
  Widget build(BuildContext context) {
    final customer = row.customer;
    final review = row.latestReview;

    return ListTile(
      onTap: onOpen,
      title: Text('${customer.name} · ${customer.planLabel}'),
      subtitle: Wrap(
        spacing: AppDimens.spaceM,
        children: [
          if (showOwner)
            Text(
              '${context.tr(LocaleKeys.reviewsAccountManager)}: ${customer.accountManager}',
            ),
          Text(
            context.tr(
              LocaleKeys.reviewsArr,
              namedArgs: {'amount': context.formatUsd(customer.currentArr)},
            ),
          ),
          Text(
            context.tr(LocaleKeys.reviewsSeats, namedArgs: {'count': '${customer.currentSeats}'}),
          ),
          Text(_renewal(context)),
          if (row.pastDueInvoices > 0)
            Text(
              context.tr(LocaleKeys.reviewsPastDue, namedArgs: {'count': '${row.pastDueInvoices}'}),
              style: const TextStyle(color: AppColors.secondary),
            ),
        ],
      ),
      trailing: Wrap(
        spacing: AppDimens.spaceS,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Chip(label: Text(_status(context, review))),
          if (review != null && review.status == ReviewStatus.draft)
            IconButton(
              tooltip: context.tr(LocaleKeys.deleteDraft),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDeleteDraft(context)) onDeleteDraft(review);
              },
            ),
          if (review?.pdfPath != null)
            IconButton(
              tooltip: context.tr(LocaleKeys.downloadPdf),
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () => onDownloadPdf(review!),
            ),
        ],
      ),
    );
  }

  String _renewal(BuildContext context) {
    final date = row.customer.renewalDate;
    final days = row.daysToRenewal;
    if (date == null || days == null) return context.tr(LocaleKeys.reviewsRenewalUnknown);
    if (days < 0) {
      return context.tr(
        LocaleKeys.reviewsRenewalPassed,
        namedArgs: {'date': context.formatDate(date)},
      );
    }
    return context.tr(
      LocaleKeys.reviewsRenewal,
      namedArgs: {'date': context.formatDate(date), 'days': '$days'},
    );
  }

  String _status(BuildContext context, BusinessReview? review) {
    if (review == null) return context.tr(LocaleKeys.reviewStatusNone);
    return switch (review.status) {
      ReviewStatus.draft => context.tr(
        LocaleKeys.reviewStatusDraft,
        namedArgs: {'date': context.formatDate(review.createdAt)},
      ),
      ReviewStatus.approved => context.tr(
        LocaleKeys.reviewStatusApproved,
        namedArgs: {'date': context.formatDate(review.approvedAt ?? review.createdAt)},
      ),
    };
  }
}
