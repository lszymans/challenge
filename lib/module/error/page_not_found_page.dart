import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';

class PageNotFoundPage extends StatelessWidget {
  const PageNotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppDimens.sideSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.tr(LocaleKeys.errorPageNotFound),
              style: AppTypography.appBarTitle,
            ),
            const SizedBox(height: AppDimens.spaceM),
            ElevatedButton(
              onPressed: () => context.pop(),
              child: Text(context.tr(LocaleKeys.back)),
            ),
          ],
        ),
      ),
    );
  }
}
