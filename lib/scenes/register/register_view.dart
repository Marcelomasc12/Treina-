import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'register_view_model.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({required this.viewModel, super.key});

  final RegisterViewModel viewModel;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  @override
  void didUpdateWidget(covariant RegisterView oldWidget) {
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
    widget.viewModel.submit(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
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
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BrandFactory.standard(),
                        const SizedBox(height: 36),
                        Text(
                          'Sua evolução começa aqui',
                          style: textTheme.headlineSmall?.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Crie sua conta e acompanhe cada conquista.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        TextFieldFactory.standard(
                          label: 'Nome',
                          hint: 'Como você quer ser chamado?',
                          controller: vm.nameController,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                        ),
                        const SizedBox(height: 18),
                        TextFieldFactory.standard(
                          label: 'E-mail',
                          hint: 'Digite seu e-mail',
                          controller: vm.emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                        ),
                        const SizedBox(height: 18),
                        PasswordFieldFactory.standard(
                          label: 'Senha',
                          controller: vm.passwordController,
                          autofillHints: const [AutofillHints.newPassword],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                        ),
                        const SizedBox(height: 18),
                        PasswordFieldFactory.standard(
                          label: 'Confirme sua senha',
                          controller: vm.confirmPasswordController,
                          autofillHints: const [AutofillHints.newPassword],
                          enabled: !vm.isLoading,
                          onChanged: vm.onFieldChanged,
                          onSubmitted: (_) => _submit(),
                        ),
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
                          text: 'Criar minha conta',
                          icon: Icons.chevron_right,
                          isLoading: vm.isLoading,
                          onPressed: vm.isLoading ? null : _submit,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: vm.isLoading
                              ? null
                              : () => vm.navigateToLogin(context),
                          child: const Text('Já tem uma conta? Entrar'),
                        ),
                        const SizedBox(height: 32),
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
          ),
        );
      },
    );
  }
}
