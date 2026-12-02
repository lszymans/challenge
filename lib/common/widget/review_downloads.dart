import 'package:material_ui/material_ui.dart';

import '../../data/review/entity/business_review.dart';
import '../resource/resources.dart';

/// Download buttons for whatever files an approved review has.
class ReviewDownloads extends StatelessWidget {
  const ReviewDownloads({super.key, required this.review, required this.onDownload});

  final BusinessReview review;
  final void Function(ReviewFile file) onDownload;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (review.brief case final brief?)
          IconButton(
            tooltip: context.tr(LocaleKeys.downloadBrief),
            icon: const Icon(Icons.assignment_outlined),
            onPressed: () => onDownload(brief),
          ),
        if (review.deck case final deck?)
          IconButton(
            tooltip: context.tr(LocaleKeys.downloadDeck),
            icon: const Icon(Icons.slideshow),
            onPressed: () => onDownload(deck),
          ),
        if (review.legacyPdf case final pdf?)
          IconButton(
            tooltip: context.tr(LocaleKeys.downloadPdf),
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () => onDownload(pdf),
          ),
      ],
    );
  }
}
