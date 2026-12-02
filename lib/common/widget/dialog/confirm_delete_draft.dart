import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../resource/resources.dart';

/// True when the user confirmed that the draft, its edits and notes may be deleted.
Future<bool> confirmDeleteDraft(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr(LocaleKeys.deleteDraftTitle)),
      content: Text(context.tr(LocaleKeys.deleteDraftBody)),
      actions: [
        TextButton(onPressed: () => context.pop(false), child: Text(context.tr(LocaleKeys.cancel))),
        TextButton(
          onPressed: () => context.pop(true),
          child: Text(context.tr(LocaleKeys.deleteDraft)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
