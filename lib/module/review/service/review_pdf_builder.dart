import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../data/dataset/data_source.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';
import 'review_content.dart';

abstract class IReviewPdfBuilder {
  /// The internal brief for the AM. It is never meant for the customer.
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
    required String accountManager,
    required DateTime approvedAt,
  });
}

String briefSectionTitle(ReviewSectionKind kind) => switch (kind) {
  ReviewSectionKind.snapshot => 'Account',
  ReviewSectionKind.winsConcerns => 'Wins and churn signals',
  ReviewSectionKind.lastReview => 'Last review: goals and actions',
  ReviewSectionKind.valueDelivered => 'Value delivered',
  ReviewSectionKind.usageAdoption => 'Usage and adoption',
  ReviewSectionKind.support => 'Support',
  ReviewSectionKind.billing => 'Billing',
  ReviewSectionKind.nps => 'NPS',
  ReviewSectionKind.expansion => 'Expansion ideas',
  ReviewSectionKind.dataIssues => 'Data conflicts and caveats',
  ReviewSectionKind.agenda => 'Proposed agenda',
};

/// What the dates in each export file are, in the customer-neutral English of the brief.
String sourceDatesLabel(DataSource source) => switch (source) {
  DataSource.customers => 'Customers (sign-up and churn dates)',
  DataSource.contacts => 'Contacts',
  DataSource.contracts => 'Contracts (term starts)',
  DataSource.usage => 'Product usage (months)',
  DataSource.tickets => 'Support tickets (opened, first response, resolved)',
  DataSource.nps => 'NPS (responses)',
  DataSource.invoices => 'Invoices (issued, paid)',
  DataSource.payments => 'Payments (received, applied)',
  DataSource.arAging => 'AR aging (invoices issued)',
};

/// One line per source, e.g. "Product usage (months): May 2025 to Oct 2026".
List<String> sourceDateLines(ReviewPack pack) {
  final day = DateFormat('MMM d, yyyy', 'en_US');
  final month = DateFormat('MMM yyyy', 'en_US');
  final exportDay = DateTime(pack.exportDate.year, pack.exportDate.month, pack.exportDate.day);
  final present = {for (final s in pack.sourceDates) s.source};
  return [
    for (final s in pack.sourceDates)
      if (s.source case final source?)
        () {
          final format = source == DataSource.usage ? month : day;
          final from = s.from;
          final to = s.to;
          final range = switch ((from, to)) {
            (null, null) => 'no dates in the file',
            (null, final DateTime to) => 'latest ${format.format(to)}',
            (final DateTime from, final DateTime to) =>
              '${format.format(from)} to ${format.format(to)}',
            (final DateTime from, null) => 'from ${format.format(from)}',
          };
          final late = to != null && DateTime(to.year, to.month, to.day).isAfter(exportDay)
              ? ' (includes records dated after the export date)'
              : '';
          return '${sourceDatesLabel(source)}: $range$late';
        }(),
    for (final source in DataSource.values)
      if (pack.sourceDates.isNotEmpty && !present.contains(source))
        '${sourceDatesLabel(source)}: not in this export',
  ];
}

/// Evidence is printed where the AM must verify before saying anything.
const _sectionsWithEvidence = {ReviewSectionKind.billing, ReviewSectionKind.nps};

@Singleton(as: IReviewPdfBuilder)
class ReviewPdfBuilder implements IReviewPdfBuilder {
  pw.ThemeData? _theme;

  @override
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
    required String accountManager,
    required DateTime approvedAt,
  }) async {
    final date = DateFormat('MMMM d, yyyy', 'en_US');
    final content = briefContent(pack, decisions);
    final theme = await _loadTheme();
    // The built-in offline font has no arrow glyph.
    String printable(String text) => _theme == null ? text.replaceAll('→', '->') : text;
    final doc = pw.Document(title: 'Internal brief: ${pack.customerName}', author: accountManager)
      ..addPage(
        pw.MultiPage(
          theme: theme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (context) => context.pageNumber == 1
              ? pw.SizedBox()
              : pw.Text(
                  'Internal brief, do not forward: ${pack.customerName}',
                  style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
                ),
          footer: (context) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Internal, do not forward. Records as of ${date.format(pack.exportDate)}.',
                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
              ),
              pw.Text(
                '${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
              ),
            ],
          ),
          build: (context) => [
            pw.Text(
              'INTERNAL BRIEF - DO NOT FORWARD',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.red800),
            ),
            pw.Text(
              pack.customerName,
              style: const pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Prepared by $accountManager on ${date.format(approvedAt)}',
              style: const pw.TextStyle(color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              color: PdfColors.amber100,
              child: pw.Text(
                printable(pack.watchOut),
                style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),
            if (pack.aiWatchOut.isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                'AI draft (Claude, from anonymised data):',
                style: const pw.TextStyle(fontSize: 10),
              ),
              for (final risk in pack.aiWatchOut)
                pw.Bullet(text: printable(risk), style: const pw.TextStyle(fontSize: 10)),
            ],
            pw.SizedBox(height: 12),
            for (final section in content) ...[
              pw.Header(level: 1, text: briefSectionTitle(section.kind)),
              for (final line in section.lines) ...[
                pw.Bullet(text: printable(line.text), style: const pw.TextStyle(fontSize: 10)),
                if (_sectionsWithEvidence.contains(section.kind))
                  for (final e in line.item.evidence.take(6))
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 14, bottom: 2),
                      child: pw.Text(
                        printable('${e.recordId}: ${e.summary}'),
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                      ),
                    ),
              ],
              pw.SizedBox(height: 6),
            ],
            if (sourceDateLines(pack) case final lines when lines.isNotEmpty) ...[
              pw.Header(level: 1, text: 'Data sources'),
              pw.Text(
                printable(
                  'Built from the export of ${date.format(pack.exportDate)}. '
                  'Dates covered by each file:',
                ),
                style: const pw.TextStyle(fontSize: 10),
              ),
              for (final line in lines)
                pw.Bullet(text: printable(line), style: const pw.TextStyle(fontSize: 9)),
            ],
            if (amNotes.trim().isNotEmpty) ...[
              pw.Header(level: 1, text: 'AM notes'),
              pw.Paragraph(text: printable(amNotes.trim())),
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
