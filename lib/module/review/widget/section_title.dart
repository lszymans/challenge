import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../data/review/entity/review_pack.dart';

String sectionTitle(BuildContext context, ReviewSectionKind kind) => context.tr(switch (kind) {
  ReviewSectionKind.snapshot => LocaleKeys.sectionSnapshot,
  ReviewSectionKind.winsConcerns => LocaleKeys.sectionWinsConcerns,
  ReviewSectionKind.lastReview => LocaleKeys.sectionLastReview,
  ReviewSectionKind.valueDelivered => LocaleKeys.sectionValueDelivered,
  ReviewSectionKind.usageAdoption => LocaleKeys.sectionUsageAdoption,
  ReviewSectionKind.support => LocaleKeys.sectionSupport,
  ReviewSectionKind.billing => LocaleKeys.sectionBilling,
  ReviewSectionKind.nps => LocaleKeys.sectionNps,
  ReviewSectionKind.expansion => LocaleKeys.sectionExpansion,
  ReviewSectionKind.dataIssues => LocaleKeys.sectionDataIssues,
  ReviewSectionKind.agenda => LocaleKeys.sectionAgenda,
});
