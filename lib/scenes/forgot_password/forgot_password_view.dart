import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'forgot_password_view_model.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({required this.viewModel, super.key});

  final ForgotPasswordViewModel viewModel;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  @override
  void didUpdateWidget(covariant ForgotPasswordView oldWidget) {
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

  void _submit() {
    FocusScope.of(context).unfocus();
    final vm = widget.viewModel;
    switch (vm.step) {
      case ForgotPasswordStep.email:
        vm.requestRecovery();
      case ForgotPasswordStep.reset:
        vm.resetPassword();
      case ForgotPasswordStep.success:
        vm.navigateToLogin(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final isEmail = vm.step == ForgotPasswordStep.email;
        final isSuccess = vm.step == ForgotPasswordStep.success;
        final title = switch (vm.step) {
          ForgotPasswordStep.email => 'Esqueceu sua senha?',
          ForgotPasswordStep.reset => 'Crie uma nova senha',
          ForgotPasswordStep.success => 'Senha atualizada!',
        };
        final description = switch (vm.step) {
          ForgotPasswordStep.email =>
            'Informe seu e-mail para iniciar a recuperação de acesso.',
          ForgotPasswordStep.reset =>
            'Se houver uma conta com esse e-mail, a recuperação foi '
                'solicitada. Informe o código e escolha sua nova senha.',
          ForgotPasswordStep.success =>
            'Tudo pronto! Entre novamente com sua nova senha '
                'e continue acompanhando sua evolução.',
        };

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: 'Voltar para o login',
              icon: const Icon(Icons.arrow_back),
              onPressed: vm.isLoading
                  ? null
                  : () => vm.navigateToLogin(context),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(28, 12, 28, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BrandFactory.standard(),
                      const SizedBox(height: 40),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.sage,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            isSuccess
                                ? Icons.check_circle_outline
                                : Icons.lock_reset,
                            size: 32,
                            color: colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        title,
                        style: textTheme.headlineSmall?.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        description,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.muted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (isEmail)
                        TextFieldFactory.standard(
                          label: 'E-mail',
                          hint: 'Digite seu e-mail',
                          controller: vm.emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.email],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                          onSubmitted: (_) => _submit(),
                        ),
                      if (!isEmail && !isSuccess) ...[
                        TextFieldFactory.standard(
                          label: 'Código de recuperação',
                          hint: 'Cole o código recebido',
                          controller: vm.tokenController,
                          textInputAction: TextInputAction.next,
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                        ),
                        const SizedBox(height: 20),
                        PasswordFieldFactory.standard(
                          label: 'Nova senha',
                          controller: vm.passwordController,
                          autofillHints: const [AutofillHints.newPassword],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                        ),
                        const SizedBox(height: 20),
                        PasswordFieldFactory.standard(
                          label: 'Confirme a nova senha',
                          controller: vm.confirmPasswordController,
                          autofillHints: const [AutofillHints.newPassword],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                          onSubmitted: (_) => _submit(),
                        ),
                      ],
                      if (vm.errorMessage case final message?) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.danger,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      ActionButtonFactory.primary(
                        text: isSuccess
                            ? 'Voltar para o login'
                            : isEmail
                                ? 'Recuperar senha'
                                : 'Salvar nova senha',
                        icon: isSuccess
                            ? Icons.arrow_back
                            : Icons.chevron_right,
                        isLoading: vm.isLoading,
                        onPressed: vm.isLoading ? null : _submit,
                      ),
                      if (!isEmail && !isSuccess)
                        TextButton(
                          onPressed: vm.isLoading ? null : vm.restart,
                          child: const Text('Solicitar outro código'),
                        ),
                      if (!isSuccess)
                        TextButton(
                          onPressed: vm.isLoading
                              ? null
                              : () => vm.navigateToLogin(context),
                          child: const Text('Voltar para o login'),
                        ),
                      const SizedBox(height: 40),
                      Text(
                        'Um treino de cada vez.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.muted,
                          fontSize: 10,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
