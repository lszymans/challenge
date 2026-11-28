import 'dart:async';

import 'package:challenge/common/vm/base/base.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _TestVm extends ViewModel {
  final List<String> log = [];
  late final counter = createSignal(0);

  final Completer<void> gate = Completer<void>();

  void loadLater() => launch(() async {
    await gate.future;
    counter.value = 42;
  });

  @override
  void onCreate() => log.add('create');
  @override
  void onReady() => log.add('ready');
  @override
  void onDispose() => log.add('dispose');
  @override
  void onVisible() => log.add('visible');
  @override
  void onInvisible() => log.add('invisible');
  @override
  void onRouteVisible() => log.add('routeVisible');
  @override
  void onRouteHidden() => log.add('routeHidden');
  @override
  void onAppForeground() => log.add('foreground');
  @override
  void onAppBackground() => log.add('background');
}

void main() {
  late _TestVm vm;
  late VmRouteObserver routeObserver;
  final navigatorKey = GlobalKey<NavigatorState>();

  Future<void> pumpApp(WidgetTester tester) async {
    vm = _TestVm();
    routeObserver = VmRouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [routeObserver],
        home: VmProvider<_TestVm>(
          create: () => vm,
          routeObserver: routeObserver,
          child: Builder(
            builder: (context) => SignalBuilder(
              builder: (context) => Text('${context.read<_TestVm>().counter.value}'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('create -> visible -> ready, and signals rebuild the UI', (tester) async {
    await pumpApp(tester);
    expect(vm.log, ['create', 'routeVisible', 'visible', 'ready']);

    vm.counter.value = 5;
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('app minimized and restored', (tester) async {
    await pumpApp(tester);
    vm.log.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(vm.log, ['background', 'invisible']);
    expect(vm.isVisible.value, isFalse);

    vm.log.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(vm.log, ['foreground', 'visible']);
  });

  testWidgets('covered by another page and back', (tester) async {
    await pumpApp(tester);
    vm.log.clear();

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('other')),
    );
    await tester.pumpAndSettle();
    expect(vm.log, ['routeHidden', 'invisible']);

    vm.log.clear();
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(vm.log, ['routeVisible', 'visible']);
  });

  testWidgets('dispose releases the VM and launch after dispose does not throw', (tester) async {
    await pumpApp(tester);
    vm.loadLater();
    vm.log.clear();

    await tester.pumpWidget(const SizedBox());
    expect(vm.log, ['invisible', 'dispose']);
    expect(vm.isDisposed, isTrue);

    vm.gate.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
