import 'package:injectable/injectable.dart';

import 'local_storage_data_source.dart';

const _keyCurrentTabIndex = 'current_tab_id';

abstract class ILocalStorageService {
  Future<int?> getCurrentTabIndex();

  Future<void> setCurrentTabIndex(int index);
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
}
