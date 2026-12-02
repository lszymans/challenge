import 'package:challenge/data/auth/auth_repository.dart';
import 'package:challenge/module/login/vm/login_vm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends Mock implements IAuthRepository {}

void main() {
  late _MockAuth auth;
  late LoginVm vm;

  Future<void> signIn() => auth.signIn(email: 'a@x', password: 'secret');

  setUp(() {
    auth = _MockAuth();
    vm = LoginVm(auth);
  });

  Future<void> submit({String email = ' a@x ', String password = 'secret'}) async {
    vm.signIn(email: email, password: password);
    await pumpEventQueue();
  }

  test('signs in with the trimmed email', () async {
    when(signIn).thenAnswer((_) async {});

    await submit();

    verify(signIn).called(1);
    expect(vm.error.value, isNull);
    expect(vm.isSubmitting.value, isFalse);
  });

  test('wrong credentials and an unreachable service are told apart', () async {
    when(signIn).thenThrow(const InvalidCredentialsException());
    await submit();
    expect(vm.error.value, LoginError.invalidCredentials);

    when(signIn).thenThrow(Exception('offline'));
    await submit();
    expect(vm.error.value, LoginError.unavailable);
  });

  test('empty fields are not sent', () async {
    await submit(password: '');

    expect(vm.error.value, LoginError.invalidCredentials);
    verifyNever(signIn);
  });

  test('only accounts with a staff role in app_metadata are users', () {
    AppUser? from(Map<String, dynamic> metadata) =>
        AppUser.fromMetadata(id: 'i', email: 'e', appMetadata: metadata);

    expect(from({'role': 'account_manager', 'full_name': 'Nadia Upton'}), isNotNull);
    expect(from({'role': 'head_of_cs', 'full_name': 'Daniel Banerjee'}), isNotNull);
    expect(from({'role': 'intern', 'full_name': 'X'}), isNull);
    expect(from({'full_name': 'X'}), isNull);
  });
}
