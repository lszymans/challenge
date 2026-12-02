import 'package:injectable/injectable.dart';

import 'local_storage_data_source.dart';

const _keyCurrentTabIndex = 'current_tab_id';
const _keySelectedAccountManager = 'selected_account_manager';

abstract class ILocalStorageService {
  Future<int?> getCurrentTabIndex();

  Future<void> setCurrentTabIndex(int index);

  /// The AM name picked in the review list. A UI preference only; reviews live in Supabase.
  Future<String?> getSelectedAccountManager();

  Future<void> setSelectedAccountManager(String name);
}

@Singleton(as: ILocalStorageService)
class LocalStorageService implements ILocalStorageService {
  LocalStorageService(this._localStorageDataSource);

  final LocalStorageDataSource _localStorageDataSource;

  @override
  Future<int?> getCurrentTabIndex() async {
    return _localStorageDataSource.getInt(key: _keyCurrentTabIndex);
  }

  @override
  Future<void> setCurrentTabIndex(int index) =>
      _localStorageDataSource.setInt(key: _keyCurrentTabIndex, value: index);

  @override
  Future<String?> getSelectedAccountManager() async =>
      _localStorageDataSource.getString(key: _keySelectedAccountManager);

  @override
  Future<void> setSelectedAccountManager(String name) =>
      _localStorageDataSource.setString(key: _keySelectedAccountManager, value: name);
}
