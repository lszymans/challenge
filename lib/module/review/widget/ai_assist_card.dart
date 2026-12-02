import 'dart:async';
import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/vm/base/base.dart';
import '../service/ai_apply.dart';
import '../vm/review_vm.dart';

/// Optional help from Claude. The AM sees what will be sent before anything leaves, and takes
/// each suggestion separately.
class AiAssistCard extends StatelessWidget {
  const AiAssistCard({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ReviewVm>();
    final textTheme = Theme.of(context).textTheme;

    return SignalBuilder(
      builder: (context) {
        final review = vm.review.value;
        if (review == null) return const SizedBox.shrink();
        final suggestion = review.aiCalls.lastOrNull;
        final canAsk = vm.aiRequest() != null;
        if (!canAsk && suggestion == null) return const SizedBox.shrink();
        final asking = vm.isAsking.value;

        Widget part(AiPart part, String title, List<String> lines) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppDimens.spaceS),
            Text(title, style: textTheme.titleSmall),
            for (final line in lines) Text('• $line'),
            if (canAsk && lines.isNotEmpty)
              TextButton(
                onPressed: () => vm.useSuggestion(part),
                child: Text(context.tr(LocaleKeys.aiUse)),
              ),
          ],
        );

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.spaceM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(LocaleKeys.aiTitle), style: textTheme.titleMedium),
                Text(context.tr(LocaleKeys.aiLimits), style: textTheme.bodySmall),
                if (canAsk)
                  TextButton.icon(
                    onPressed: asking ? null : () => unawaited(_confirmAndAsk(context)),
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(context.tr(asking ? LocaleKeys.aiAsking : LocaleKeys.aiAsk)),
                  ),
                if (asking) const LinearProgressIndicator(),
                if (suggestion != null) ...[
                  part(
                    AiPart.watchOut,
                    context.tr(LocaleKeys.aiWatchOut),
                    [suggestion.watchOut],
                  ),
                  part(
                    AiPart.ticketThemes,
                    context.tr(LocaleKeys.aiThemes),
                    suggestion.ticketThemes,
                  ),
                  part(AiPart.agenda, context.tr(LocaleKeys.aiAgenda), suggestion.agenda),
                  const SizedBox(height: AppDimens.spaceS),
                  Text(
                    context.tr(
                      LocaleKeys.aiUsage,
                      namedArgs: {
                        'model': suggestion.model,
                        'input': '${suggestion.inputTokens}',
                        'output': '${suggestion.outputTokens}',
                        'cost': suggestion.costUsd == null
                            ? '?'
                            : '\$${suggestion.costUsd!.toStringAsFixed(4)}',
                      },
                    ),
                    style: textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmAndAsk(BuildContext context) async {
    final vm = context.read<ReviewVm>();
    final request = vm.aiRequest();
    if (request == null) return;
    final send = await showDialog<bool>(
      context: context,
      builder: (_) => _SendDialog(request: request),
    );
    if (send ?? false) vm.askClaude(request);
  }
}

class _SendDialog extends StatefulWidget {
  const _SendDialog({required this.request});

  final Map<String, dynamic> request;

  @override
  State<_SendDialog> createState() => _SendDialogState();
}

class _SendDialogState extends State<_SendDialog> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr(LocaleKeys.aiConfirmTitle)),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr(LocaleKeys.aiConfirmBody)),
            const SizedBox(height: AppDimens.spaceM),
            Flexible(
              child: Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                trackVisibility: true,
                // The web default adds a second, fading bar on top of this one.
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.only(right: AppDimens.spaceL),
                    child: SelectableText(
                      const JsonEncoder.withIndent('  ').convert(widget.request),
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(false), child: Text(context.tr(LocaleKeys.cancel))),
        TextButton(onPressed: () => context.pop(true), child: Text(context.tr(LocaleKeys.aiSend))),
      ],
    );
  }
}
