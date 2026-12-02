import 'package:challenge/common/route/router_middleware.dart';
import 'package:challenge/data/auth/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends Mock implements IAuthRepository {}

void main() {
  late _MockAuth auth;
  late RouterMiddleware middleware;

  setUp(() {
    auth = _MockAuth();
    middleware = RouterMiddleware(auth);
  });

  String? redirect(String location) => middleware.redirectFor(Uri.parse(location));

  test('signed out: everything goes to login and remembers the page', () {
    when(() => auth.currentUser).thenReturn(null);

    expect(redirect('/'), '/login');
    expect(redirect('/review/C1273'), '/login?from=%2Freview%2FC1273');
    expect(redirect('/login'), isNull);
  });

  test('signed in: login goes back to the remembered page, never to another site', () {
    when(() => auth.currentUser).thenReturn(
      const AppUser(id: 'u', email: 'e', fullName: 'N', role: 'account_manager'),
    );

    expect(redirect('/'), isNull);
    expect(redirect('/login'), '/');
    expect(redirect('/login?from=%2Freview%2FC1273'), '/review/C1273');
    expect(redirect('/login?from=https%3A%2F%2Fevil.example'), '/');
    expect(redirect('/login?from=%2F%2Fevil.example'), '/');
  });
}
