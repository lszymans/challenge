import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@module
abstract class LocalStorageModule {
  @preResolve
  Future<SharedPreferences> provideSharedPref() async {
    final shardPref = await SharedPreferences.getInstance();
    return shardPref;
  }
}
