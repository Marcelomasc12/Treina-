import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'login_view_model.dart';

class LoginView extends StatefulWidget {
  const LoginView({
    required this.viewModel,
    super.key,
  });

  final LoginViewModel viewModel;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  void _submit() {
    FocusScope.of(context).unfocus();
    widget.viewModel.submit(context);
  }

  @override
  void didUpdateWidget(covariant LoginView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.dispose();
    }
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight > 48
                          ? constraints.maxHeight - 48
                          : 0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BrandFactory.standard(),
                            const SizedBox(height: 64),
                            Text(
                              'Bom te ver por aqui!',
                              style: textTheme.headlineSmall?.copyWith(
                                color: colors.text,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Entre para acompanhar seus treinos.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            const SizedBox(height: 32),
                            AutofillGroup(
                              child: ListenableBuilder(
                                listenable: widget.viewModel,
                                builder: (context, _) {
                                  final viewModel = widget.viewModel;

                                  return Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                    children: [
                                      TextFieldFactory.standard(
                                        label: 'E-mail',
                                        hint: 'Digite seu e-mail',
                                        controller:
                                        viewModel.emailController,
                                        keyboardType:
                                        TextInputType.emailAddress,
                                        textInputAction:
                                        TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.username,
                                        ],
                                        enabled: !viewModel.isLoading,
                                        onChanged:
                                        viewModel.onEmailChanged,
                                      ),
                                      const SizedBox(height: 20),
                                      PasswordFieldFactory.standard(
                                        label: 'Senha',
                                        controller:
                                        viewModel.passwordController,
                                        enabled: !viewModel.isLoading,
                                        autofillHints: const [
                                          AutofillHints.password,
                                        ],
                                        onChanged:
                                        viewModel.onPasswordChanged,
                                        onSubmitted: (_) => _submit(),
                                      ),
                                      const SizedBox(height: 4),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: viewModel.isLoading
                                              ? null
                                              : () => viewModel
                                              .navigateToForgotPassword(
                                            context,
                                          ),
                                          child: Text(
                                            'Esqueci minha senha',
                                            style: TextStyle(
                                              color: colors.primary,
                                              decoration:
                                              TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (viewModel.errorMessage
                                      case final message?) ...[
                                        const SizedBox(height: 8),
                                        Semantics(
                                          liveRegion: true,
                                          child: Text(
                                            message,
                                            textAlign: TextAlign.center,
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                              color: colors.danger,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      const SizedBox(height: 8),
                                      ActionButtonFactory.primary(
                                        text: 'Entrar',
                                        icon: Icons.chevron_right,
                                        isLoading: viewModel.isLoading,
                                        onPressed: viewModel.isLoading
                                            ? null
                                            : _submit,
                                      ),
                                      const SizedBox(height: 16),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            'Ainda não tem uma conta?',
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                              color: colors.muted,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: viewModel.isLoading
                                                ? null
                                                : () => viewModel
                                                .navigateToRegister(
                                              context,
                                            ),
                                            child: Text(
                                              'Cadastre-se',
                                              style: TextStyle(
                                                color: colors.primary,
                                                decoration:
                                                TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 48),
                          child: Text(
                            'Um treino de cada vez.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.muted,
                              fontSize: 10,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}