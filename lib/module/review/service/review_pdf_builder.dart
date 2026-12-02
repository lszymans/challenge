import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';

abstract class IReviewPdfBuilder {
  /// The customer-facing PDF: only items the AM kept, with their edits.
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String accountManager,
    required DateTime approvedAt,
  });
}

/// Section titles as the customer reads them (the PDF is in English, like the pack text).
String customerSectionTitle(ReviewSectionKind kind) => switch (kind) {
  ReviewSectionKind.snapshot => 'Your account',
  ReviewSectionKind.winsConcerns => 'Highlights',
  ReviewSectionKind.valueDelivered => 'Value delivered',
  ReviewSectionKind.usageAdoption => 'Usage and adoption',
  ReviewSectionKind.support => 'Support',
  ReviewSectionKind.billing => 'Billing',
  ReviewSectionKind.nps => 'Your feedback',
  ReviewSectionKind.expansion => 'Opportunities',
  ReviewSectionKind.dataIssues => 'Notes',
  ReviewSectionKind.agenda => 'Proposed agenda',
};

/// The included items per section, in pack order, with the AM's edits applied.
List<({ReviewSectionKind kind, List<String> lines})> customerFacingContent(
  ReviewPack pack,
  Map<String, ItemDecision> decisions,
) {
  return [
    for (final section in pack.sections)
      if (_lines(section, decisions) case final lines when lines.isNotEmpty)
        (kind: section.kind, lines: lines),
  ];
}

List<String> _lines(ReviewSection section, Map<String, ItemDecision> decisions) => [
  for (final item in section.items)
    if (decisions[item.id] ?? ItemDecision.initial(item) case final d when d.included)
      _textOf(item, d),
];

String _textOf(ReviewItem item, ItemDecision decision) {
  final edited = decision.editedText?.trim() ?? '';
  return edited.isEmpty ? item.text : edited;
}

@Singleton(as: IReviewPdfBuilder)
class ReviewPdfBuilder implements IReviewPdfBuilder {
  pw.ThemeData? _theme;

  @override
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String accountManager,
    required DateTime approvedAt,
  }) async {
    final date = DateFormat('MMMM d, yyyy', 'en_US');
    final content = customerFacingContent(pack, decisions);
    final theme = await _loadTheme();
    // The built-in offline font has no arrow glyph.
    String printable(String text) => _theme == null ? text.replaceAll('→', '->') : text;
    final doc = pw.Document(title: 'Business review: ${pack.customerName}', author: accountManager)
      ..addPage(
        pw.MultiPage(
          theme: theme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (context) => context.pageNumber == 1
              ? pw.SizedBox()
              : pw.Text(
                  'Business review: ${pack.customerName}',
                  style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
                ),
          footer: (context) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Figures from Ledgerline records as of ${date.format(pack.exportDate)}.',
                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
              ),
              pw.Text(
                '${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
              ),
            ],
          ),
          build: (context) => [
            pw.Text('Business review', style: const pw.TextStyle(fontSize: 12)),
            pw.Text(
              pack.customerName,
              style: const pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Prepared by $accountManager, Ledgerline, on ${date.format(approvedAt)}',
              style: const pw.TextStyle(color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 16),
            for (final section in content) ...[
              pw.Header(level: 1, text: customerSectionTitle(section.kind)),
              for (final line in section.lines)
                pw.Bullet(text: printable(line), style: const pw.TextStyle(fontSize: 11)),
              pw.SizedBox(height: 8),
            ],
          ],
        ),
      );
    return doc.save();
  }

  /// Unicode fonts so names and symbols render; falls back to the built-in font offline.
  Future<pw.ThemeData> _loadTheme() async {
    final cached = _theme;
    if (cached != null) return cached;
    try {
      final theme = pw.ThemeData.withFont(
        base: await PdfGoogleFonts.notoSansRegular(),
        bold: await PdfGoogleFonts.notoSansBold(),
        italic: await PdfGoogleFonts.notoSansItalic(),
        boldItalic: await PdfGoogleFonts.notoSansBoldItalic(),
        // Noto Sans has no arrows (used in contract history); the math font does.
        fontFallback: [await PdfGoogleFonts.notoSansMathRegular()],
      );
      return _theme = theme;
    } catch (_) {
      return pw.ThemeData.base();
    }
  }
}
