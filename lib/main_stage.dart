import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'common/app/app.dart';
import 'common/app/flavors.dart';
import 'di/injection.dart';

Future<void> main() async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  await setupInjection(Flavor.stage, './env.env');

  runApp(const App());
}
