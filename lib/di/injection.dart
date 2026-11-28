import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_flavor/flutter_flavor.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

import '../common/app/flavors.dart';
import 'injection.config.dart';

@injectableInit
Future<void> setupInjection(Flavor flavor, String dotenvFileName) async {
  await dotenv.load(fileName: dotenvFileName);

  FlavorConfig(
    name: flavor.banner,
    color: const Color(0xA0B71C1C),
    location: BannerLocation.topStart,
  );

  final getIt = GetIt.instance;
  await getIt.init(environment: flavor.name);
}
