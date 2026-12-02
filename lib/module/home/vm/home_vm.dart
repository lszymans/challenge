import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../common/vm/base/base.dart';
import '../../../data/local_storage/local_storage_service.dart';

@injectable
class HomeVm extends ViewModel {
  HomeVm(this._localStorageRepo) {
    unawaited(_reloadCurrentTabIndex());
  }

  static const reviewsTab = 0;
  static const dataImportTab = 1;
  static const statsTab = 2;
  static const tabCount = 3;

  final ILocalStorageService _localStorageRepo;

  late final _currentTabIndex = createSignal<int>(0, name: 'currentTabIndex');
  ReadonlySignal<int> get currentTabIndex => _currentTabIndex;

  Future<void> setCurrentTabIndex(int tabIndex) async {
    if (tabIndex < 0 || tabIndex >= tabCount) return;

    await _localStorageRepo.setCurrentTabIndex(tabIndex);
    _currentTabIndex.value = tabIndex;
  }

  Future<void> _reloadCurrentTabIndex() async {
    final index = await _localStorageRepo.getCurrentTabIndex();
    _currentTabIndex.value = index ?? 0;
  }
}
