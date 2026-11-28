import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@singleton
class LocalStorageDataSource {
  LocalStorageDataSource(this._preferences);

  final SharedPreferences _preferences;

  int? getInt({required String key}) {
    return _preferences.getInt(key);
  }

  Future<void> setInt({required String key, required int value}) {
    return _preferences.setInt(key, value);
  }

  double? getDouble({required String key}) {
    return _preferences.getDouble(key);
  }

  Future<void> setDouble({required String key, required double value}) {
    return _preferences.setDouble(key, value);
  }

  String? getString({required String key}) {
    return _preferences.getString(key);
  }

  Future<void> setString({required String key, required String value}) {
    return _preferences.setString(key, value);
  }

  Future<bool> contains({required String key}) async {
    final value = _preferences.containsKey(key);
    return value;
  }

  Future<void> delete({required String key}) {
    return _preferences.remove(key);
  }

  Future<void> clearAll() {
    return _preferences.clear();
  }
}
