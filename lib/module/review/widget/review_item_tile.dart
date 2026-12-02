import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';

class ReviewItemTile extends StatelessWidget {
  const ReviewItemTile({
    super.key,
    required this.item,
    required this.decision,
    required this.readOnly,
    required this.output,
    required this.onIncludedChanged,
    required this.onAcknowledgedChanged,
    required this.onEdit,
  });

  final ReviewItem item;
  final ItemDecision decision;
  final bool readOnly;

  /// The deck view offers "include"; the brief view offers the evidence check.
  final ReviewOutput output;
  final ValueChanged<bool> onIncludedChanged;
  final ValueChanged<bool> onAcknowledgedChanged;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final edited = decision.editedText?.trim() ?? '';
    final needsCheck = item.requiresExplicitApproval && !decision.acknowledged;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: _toneColor(item.tone), width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.spaceS,
          AppDimens.spaceXS,
          0,
          AppDimens.spaceXS,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: AppDimens.spaceS),
                  child: Icon(_toneIcon(item.tone), size: 18, color: _toneColor(item.tone)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(edited.isEmpty ? item.text : edited, style: textTheme.bodyMedium),
                      if (edited.isNotEmpty)
                        Text(
                          item.text,
                          style: textTheme.bodySmall?.copyWith(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!readOnly)
                  IconButton(
                    tooltip: context.tr(LocaleKeys.reviewEdit),
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: onEdit,
                  ),
              ],
            ),
            Wrap(
              spacing: AppDimens.spaceM,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (output == ReviewOutput.deck)
                  _LabeledSwitch(
                    label: context.tr(LocaleKeys.reviewIncluded),
                    value: decision.included,
                    onChanged: readOnly ? null : onIncludedChanged,
                  ),
                if (output == ReviewOutput.brief && item.requiresExplicitApproval)
                  Tooltip(
                    message: context.tr(LocaleKeys.reviewCheckTooltip),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: decision.acknowledged,
                          isError: needsCheck,
                          onChanged: readOnly
                              ? null
                              : (value) => onAcknowledgedChanged(value ?? false),
                        ),
                        Text(context.tr(LocaleKeys.reviewAcknowledge)),
                      ],
                    ),
                  ),
              ],
            ),
            if (item.evidence.isNotEmpty) _Evidence(evidence: item.evidence),
          ],
        ),
      ),
    );
  }

  static IconData _toneIcon(ItemTone tone) => switch (tone) {
    ItemTone.win => Icons.trending_up,
    ItemTone.neutral => Icons.info_outline,
    ItemTone.concern => Icons.warning_amber,
    ItemTone.caution => Icons.report_outlined,
  };

  static Color _toneColor(ItemTone tone) => switch (tone) {
    ItemTone.win => AppColors.success,
    ItemTone.neutral => AppColors.neutral80,
    ItemTone.concern => AppColors.orange,
    ItemTone.caution => AppColors.error,
  };
}

class _LabeledSwitch extends StatelessWidget {
  const _LabeledSwitch({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.scale(
          scale: 0.8,
          child: Switch(value: value, onChanged: onChanged),
        ),
        Text(label),
      ],
    );
  }
}

class _Evidence extends StatelessWidget {
  const _Evidence({required this.evidence});

  final List<EvidenceRef> evidence;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return ExpansionTile(
      dense: true,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: AppDimens.spaceS),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(
        context.tr(LocaleKeys.reviewEvidence, namedArgs: {'count': '${evidence.length}'}),
        style: style,
      ),
      children: [
        for (final e in evidence)
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimens.spaceXS),
            child: SelectableText(
              '${e.source?.fileName ?? '-'} · ${e.recordId}: ${e.summary}',
              style: style,
            ),
          ),
      ],
    );
  }
}
