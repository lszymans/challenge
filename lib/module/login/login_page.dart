import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/vm/base/base.dart';
import 'vm/login_vm.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<LoginVm>().signIn(email: _email.text, password: _password.text);

  @override
  Widget build(BuildContext context) {
    final vm = context.read<LoginVm>();

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimens.spaceL),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AutofillGroup(
              child: SignalBuilder(
                builder: (context) {
                  final error = vm.error.value;
                  final obscure = vm.obscurePassword.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.tr(LocaleKeys.loginTitle),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppDimens.spaceL),
                      TextField(
                        controller: _email,
                        autofocus: true,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: context.tr(LocaleKeys.loginEmail)),
                      ),
                      const SizedBox(height: AppDimens.spaceM),
                      TextField(
                        controller: _password,
                        obscureText: obscure,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: context.tr(LocaleKeys.loginPassword),
                          suffixIcon: IconButton(
                            tooltip: context.tr(
                              obscure ? LocaleKeys.loginShowPassword : LocaleKeys.loginHidePassword,
                            ),
                            icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                            onPressed: vm.togglePasswordVisibility,
                          ),
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: AppDimens.spaceM),
                        Text(
                          context.tr(switch (error) {
                            LoginError.invalidCredentials => LocaleKeys.loginInvalid,
                            LoginError.unavailable => LocaleKeys.loginUnavailable,
                          }),
                          style: const TextStyle(color: AppColors.secondary),
                        ),
                      ],
                      const SizedBox(height: AppDimens.spaceL),
                      ElevatedButton(
                        onPressed: vm.isSubmitting.value ? null : _submit,
                        child: Text(
                          context.tr(
                            vm.isSubmitting.value
                                ? LocaleKeys.loginSigningIn
                                : LocaleKeys.loginSignIn,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
