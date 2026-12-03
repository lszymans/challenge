import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/util/formatters.dart';
import '../../common/vm/base/base.dart';
import '../../common/widget/data_status/data_status_banner.dart';
import '../../common/widget/dialog/confirm_delete_draft.dart';
import '../../common/widget/layout/responsive_widget_builder.dart';
import '../../common/widget/review_downloads.dart';
import '../../common/widget/snack_bar/app_snack_bar.dart';
import '../../data/review/entity/business_review.dart';
import '../../data/review/entity/review_pack.dart';
import 'service/review_content.dart';
import 'vm/review_vm.dart';
import 'widget/ai_assist_card.dart';
import 'widget/review_item_tile.dart';
import 'widget/section_title.dart';
import 'widget/utilisation_chart.dart';

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();

    return VmEventListener<String>(
      event: vm.aiErrorEvent,
      onEvent: (context, error) => AppSnackBar.show(
        context: context,
        tag: 'aiError',
        params: AppSnackBarParams(
          status: AppSnackBarStatus.error,
          body: context.tr(LocaleKeys.aiError, namedArgs: {'error': error}),
        ),
      ),
      child: VmEventListener<String>(
        event: vm.saveErrorEvent,
        onEvent: (context, error) => AppSnackBar.show(
          context: context,
          tag: 'reviewSaveError',
          params: AppSnackBarParams(
            status: AppSnackBarStatus.error,
            body: context.tr(LocaleKeys.reviewSaveError, namedArgs: {'error': error}),
          ),
        ),
        child: VmEventListener<void>(
          event: vm.closedEvent,
          onEvent: (context, _) => context.canPop() ? context.pop() : context.go('/'),
          child: VmEventListener<Duration>(
            event: vm.approvedEvent,
            onEvent: (context, duration) => AppSnackBar.show(
              context: context,
              tag: 'reviewApproved',
              params: AppSnackBarParams(
                status: AppSnackBarStatus.success,
                body: context.tr(
                  LocaleKeys.reviewApprovedToast,
                  namedArgs: {'minutes': '${duration.inMinutes}'},
                ),
              ),
            ),
            child: Scaffold(
              appBar: AppBar(
                leading: BackButton(
                  onPressed: () => context.canPop() ? context.pop() : context.go('/'),
                ),
                title: SignalBuilder(builder: (context) => Text(vm.customer.value?.name ?? '')),
                actions: const [
                  _SaveStatus(),
                  SizedBox(width: AppDimens.spaceM),
                ],
              ),
              body: SignalBuilder(
                builder: (context) => switch (vm.phase.value) {
                  ReviewPhase.loading || ReviewPhase.generating => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        if (vm.phase.value == ReviewPhase.generating) ...[
                          const SizedBox(height: AppDimens.spaceM),
                          Text(context.tr(LocaleKeys.reviewGenerating)),
                        ],
                      ],
                    ),
                  ),
                  ReviewPhase.error => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.tr(
                            LocaleKeys.reviewError,
                            namedArgs: {'error': vm.error.value ?? ''},
                          ),
                        ),
                        const SizedBox(height: AppDimens.spaceM),
                        FilledButton(onPressed: vm.load, child: Text(context.tr(LocaleKeys.retry))),
                      ],
                    ),
                  ),
                  ReviewPhase.confirmStaleData => const _StaleDataPrompt(),
                  ReviewPhase.ready => const _ReviewBody(),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    return SignalBuilder(
      builder: (context) {
        if (vm.review.value == null || vm.isApproved.value) return const SizedBox.shrink();
        return Text(
          context.tr(vm.isSaving.value ? LocaleKeys.reviewSaving : LocaleKeys.reviewSaved),
          style: Theme.of(context).textTheme.bodySmall,
        );
      },
    );
  }
}

/// The COO asked that the AM, not only a manager, is told when the data is old or incomplete.
class _StaleDataPrompt extends StatelessWidget {
  const _StaleDataPrompt();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final freshness = vm.freshness.value;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.spaceL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr(LocaleKeys.reviewStaleDialogTitle),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppDimens.spaceM),
                DataStatusBanner(
                  isLoading: false,
                  export: vm.export.value,
                  freshness: freshness,
                  error: null,
                  onRetry: vm.load,
                ),
                const SizedBox(height: AppDimens.spaceM),
                Text(context.tr(LocaleKeys.reviewStaleDialogBody)),
                const SizedBox(height: AppDimens.spaceL),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppDimens.spaceS,
                  children: [
                    TextButton(
                      onPressed: () => context.canPop() ? context.pop() : context.go('/'),
                      child: Text(context.tr(LocaleKeys.cancel)),
                    ),
                    FilledButton(
                      onPressed: vm.continueWithStaleData,
                      child: Text(context.tr(LocaleKeys.reviewContinue)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody();

  @override
  Widget build(BuildContext context) {
    return ResponsiveWidgetBuilder(
      builder: (context, screenSize) => switch (screenSize) {
        ScreenSize.large => const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Sections()),
            VerticalDivider(width: 1),
            SizedBox(
              width: 360,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppDimens.spaceM),
                child: _ApprovalPanel(),
              ),
            ),
          ],
        ),
        _ => const _Sections(footer: _ApprovalPanel()),
      },
    );
  }
}

class _Sections extends StatefulWidget {
  const _Sections({this.footer});

  final Widget? footer;

  @override
  State<_Sections> createState() => _SectionsState();
}

class _SectionsState extends State<_Sections> {
  ReviewOutput _output = ReviewOutput.brief;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final footer = widget.footer;
    return SignalBuilder(
      builder: (context) {
        final pack = vm.pack.value;
        if (pack == null) return const SizedBox.shrink();
        return ListView(
          padding: const EdgeInsets.all(AppDimens.spaceM),
          children: [
            Text(
              context.tr(
                LocaleKeys.reviewDataAsOf,
                namedArgs: {'date': context.formatDate(pack.exportDate)},
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (pack.isOutdated)
              Text(
                context.tr(LocaleKeys.reviewOutdated),
                style: const TextStyle(color: AppColors.secondary),
              ),
            if (pack.watchOut.isNotEmpty)
              Card(
                color: AppColors.inputFill,
                child: ListTile(
                  leading: const Icon(Icons.visibility, color: AppColors.orange),
                  title: Text(pack.watchOut),
                  subtitle: pack.aiWatchOut.isEmpty
                      ? null
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppDimens.spaceS),
                            Text(context.tr(LocaleKeys.aiWatchOut)),
                            for (final risk in pack.aiWatchOut) Text('• $risk'),
                          ],
                        ),
                ),
              ),
            const AiAssistCard(),
            const SizedBox(height: AppDimens.spaceS),
            SegmentedButton<ReviewOutput>(
              segments: [
                ButtonSegment(
                  value: ReviewOutput.brief,
                  label: Text(context.tr(LocaleKeys.outputBrief)),
                ),
                ButtonSegment(
                  value: ReviewOutput.deck,
                  label: Text(context.tr(LocaleKeys.outputDeck)),
                ),
              ],
              selected: {_output},
              style: SegmentedButton.styleFrom(
                foregroundColor: AppColors.neutral20,
                selectedForegroundColor: AppColors.neutral0,
                selectedBackgroundColor: AppColors.orange,
              ),
              onSelectionChanged: (value) => setState(() => _output = value.first),
            ),
            for (final section in pack.sections)
              if (_visibleItems(section).isNotEmpty)
                _SectionCard(
                  key: ValueKey('${_output.name}.${section.kind.name}'),
                  section: section,
                  items: _visibleItems(section),
                  output: _output,
                  usage: pack.usageSeries,
                ),
            ?footer,
          ],
        );
      },
    );
  }

  /// Internal items do not exist in the deck view, so they cannot be switched into it.
  List<ReviewItem> _visibleItems(ReviewSection section) {
    if (_output == ReviewOutput.brief) return section.items;
    if (!deckSections.containsKey(section.kind)) return const [];
    return section.items.where((i) => i.audience != Audience.internalOnly).toList();
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    super.key,
    required this.section,
    required this.items,
    required this.output,
    required this.usage,
  });

  final ReviewSection section;
  final List<ReviewItem> items;
  final ReviewOutput output;
  final List<UsagePoint> usage;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(top: AppDimens.spaceM),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.spaceM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(sectionTitle(context, section.kind), style: textTheme.titleMedium),
                ),
                SignalBuilder(
                  builder: (context) => Tooltip(
                    message: context.tr(LocaleKeys.reviewSectionIncluded),
                    child: Switch(
                      value: vm.isSectionOn(output, section.kind),
                      onChanged: vm.isApproved.value
                          ? null
                          : (value) => vm.setSectionIncluded(output, section.kind, included: value),
                    ),
                  ),
                ),
                if (section.isStale)
                  Chip(
                    backgroundColor: AppColors.error2,
                    label: Text(
                      context.tr(LocaleKeys.reviewStale),
                      style: const TextStyle(color: AppColors.black),
                    ),
                  ),
              ],
            ),
            if (section.unavailableSources.isNotEmpty)
              Text(
                context.tr(
                  LocaleKeys.reviewUnavailable,
                  namedArgs: {
                    'sources': section.unavailableSources.map((s) => s.fileName).join(', '),
                  },
                ),
                style: const TextStyle(color: AppColors.secondary),
              ),
            if (section.kind == ReviewSectionKind.usageAdoption) ...[
              const SizedBox(height: AppDimens.spaceS),
              UtilisationChart(points: usage),
            ],
            const SizedBox(height: AppDimens.spaceS),
            SignalBuilder(
              builder: (context) {
                final readOnly = vm.isApproved.value;
                // Read so the tiles rebuild when a decision changes.
                vm.decisions.value;
                return Column(
                  children: [
                    for (final item in items)
                      ReviewItemTile(
                        output: output,
                        item: item,
                        decision: vm.decisionFor(item),
                        readOnly: readOnly,
                        onIncludedChanged: (value) => vm.setIncluded(item, included: value),
                        onAcknowledgedChanged: (value) =>
                            vm.setAcknowledged(item, acknowledged: value),
                        onEdit: () => unawaited(_edit(context, item)),
                      ),
                  ],
                );
              },
            ),
            if (section.notes.isNotEmpty)
              ExpansionTile(
                dense: true,
                tilePadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(context.tr(LocaleKeys.reviewNotesTitle), style: textTheme.bodySmall),
                children: [
                  for (final note in section.notes) Text(note, style: textTheme.bodySmall),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, ReviewItem item) async {
    final vm = context.read<ReviewVm>();
    final edited = await showDialog<String>(
      context: context,
      builder: (_) => _EditDialog(initial: vm.decisionFor(item).editedText ?? item.text),
    );
    if (edited == null) return;
    vm.setEditedText(item, edited.trim() == item.text ? '' : edited);
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.initial});

  final String initial;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr(LocaleKeys.reviewEditTitle)),
      content: SizedBox(
        width: 520,
        child: TextField(controller: _controller, maxLines: null, autofocus: true),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(''),
          child: Text(context.tr(LocaleKeys.reviewResetText)),
        ),
        TextButton(onPressed: () => context.pop(), child: Text(context.tr(LocaleKeys.cancel))),
        FilledButton(
          onPressed: () => context.pop(_controller.text),
          child: Text(context.tr(LocaleKeys.save)),
        ),
      ],
    );
  }
}

class _ApprovalPanel extends StatelessWidget {
  const _ApprovalPanel();

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final textTheme = Theme.of(context).textTheme;

    return SignalBuilder(
      builder: (context) {
        final review = vm.review.value;
        if (review == null) return const SizedBox.shrink();
        final pending = vm.pendingChecks.value;
        final approved = vm.isApproved.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppDimens.spaceM),
            if (approved)
              Text(
                context.tr(
                  LocaleKeys.reviewApprovedInfo,
                  namedArgs: {
                    'name': review.approvedBy ?? '',
                    'date': context.formatDate(review.approvedAt ?? review.createdAt),
                    'minutes': '${review.reviewDuration?.inMinutes ?? 0}',
                  },
                ),
              ),
            if (approved) ...[
              const SizedBox(height: AppDimens.spaceM),
              Text(context.tr(LocaleKeys.reviewNotes), style: textTheme.titleSmall),
              const SizedBox(height: AppDimens.spaceXS),
              SelectableText(
                review.amNotes.isEmpty ? context.tr(LocaleKeys.reviewNoNotes) : review.amNotes,
              ),
            ] else ...[
              Text(
                pending.isEmpty
                    ? context.tr(LocaleKeys.reviewAllChecked)
                    : context.tr(
                        LocaleKeys.reviewPendingChecks,
                        namedArgs: {'count': '${pending.length}'},
                      ),
                style: TextStyle(color: pending.isEmpty ? AppColors.success : AppColors.error),
              ),
              const SizedBox(height: AppDimens.spaceM),
              _NotesField(
                key: ValueKey(review.id),
                initial: vm.amNotes.peek(),
                onChanged: vm.setAmNotes,
              ),
              const SizedBox(height: AppDimens.spaceM),
              FilledButton.icon(
                onPressed: vm.canApprove.value ? vm.approve : null,
                icon: const Icon(Icons.verified),
                label: Text(
                  context.tr(
                    vm.isApproving.value ? LocaleKeys.reviewApproving : LocaleKeys.reviewApprove,
                  ),
                ),
              ),
            ],
            if (approved) ...[
              const SizedBox(height: AppDimens.spaceS),
              ReviewDownloads(review: review, onDownload: vm.download),
            ],
            const SizedBox(height: AppDimens.spaceS),
            TextButton.icon(
              onPressed: vm.regenerate,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr(LocaleKeys.reviewRegenerate)),
            ),
            const Divider(height: AppDimens.spaceL),
            Text(context.tr(LocaleKeys.reviewHistory), style: textTheme.titleSmall),
            for (final r in vm.history.value) _HistoryTile(review: r, isCurrent: r.id == review.id),
          ],
        );
      },
    );
  }
}

class _NotesField extends StatefulWidget {
  const _NotesField({super.key, required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<_NotesField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      minLines: 3,
      maxLines: 8,
      decoration: InputDecoration(
        labelText: context.tr(LocaleKeys.reviewNotes),
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.onChanged,
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.review, required this.isCurrent});

  final BusinessReview review;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final status = context.tr(switch (review.status) {
      ReviewStatus.draft => LocaleKeys.reviewStatusDraftShort,
      ReviewStatus.approved => LocaleKeys.reviewStatusApprovedShort,
    });
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(isCurrent ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text(
        context.tr(
          LocaleKeys.reviewHistoryItem,
          namedArgs: {'status': status, 'date': context.formatDate(review.openedAt)},
        ),
      ),
      subtitle: Text(
        context.tr(
          LocaleKeys.reviewDataAsOf,
          namedArgs: {'date': context.formatDate(review.pack.exportDate)},
        ),
      ),
      onTap: isCurrent ? null : () => vm.open(review),
      trailing: review.status == ReviewStatus.draft
          ? IconButton(
              tooltip: context.tr(LocaleKeys.deleteDraft),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDeleteDraft(context)) vm.deleteDraft(review);
              },
            )
          : ReviewDownloads(review: review, onDownload: vm.download),
    );
  }
}
