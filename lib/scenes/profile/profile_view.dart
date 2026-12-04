import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'profile_view_model.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({
    required this.viewModel,
    super.key,
  });

  final ProfileViewModel viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  ProfileViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void didUpdateWidget(covariant ProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.viewModel != vm) {
      oldWidget.viewModel.dispose();
      vm.load();
    }
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  Future<void> _edit({bool password = false}) async {
    vm.clearActionError();

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ProfileFormDialog(
        viewModel: vm,
        password: password,
      ),
    );

    if (!mounted) {
      return;
    }

    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            password
                ? 'Senha alterada com sucesso.'
                : 'Perfil atualizado!',
          ),
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Você poderá entrar novamente com seu e-mail e senha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await vm.logout(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final user = vm.user;

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: 'Voltar',
              onPressed: () => vm.back(context),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (vm.isLoading && user == null)
                        const Padding(
                          padding: EdgeInsets.all(60),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      if (user != null) ...[
                        Container(
                          color: colors.sage,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 28,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 38,
                                  backgroundColor: colors.primary,
                                  child: ClipOval(
                                    child: user.avatarUrl == null
                                        ? Text(
                                      vm.initials,
                                      style: TextStyle(
                                        color: colors.onPrimary,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                        : Image.network(
                                      user.avatarUrl!,
                                      width: 76,
                                      height: 76,
                                      fit: BoxFit.cover,
                                      errorBuilder: (
                                          context,
                                          error,
                                          stackTrace,
                                          ) =>
                                          Center(
                                            child: Text(
                                              vm.initials,
                                              style: TextStyle(
                                                color: colors.onPrimary,
                                                fontSize: 24,
                                              ),
                                            ),
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                user.name,
                                textAlign: TextAlign.center,
                                style: text.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.email,
                                textAlign: TextAlign.center,
                                style: text.bodySmall?.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            28,
                            16,
                            20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'CONTA',
                                style: text.labelSmall?.copyWith(
                                  letterSpacing: 2,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: colors.border,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    _row(
                                      Icons.person_outline,
                                      'Editar perfil',
                                      'Nome, foto e meta mensal',
                                      onTap: vm.isSaving
                                          ? null
                                          : () => _edit(),
                                    ),
                                    Divider(
                                      height: 1,
                                      color: colors.border,
                                    ),
                                    _row(
                                      Icons.lock_outline,
                                      'Alterar senha',
                                      'Atualize sua senha de acesso',
                                      onTap: vm.isSaving
                                          ? null
                                          : () => _edit(password: true),
                                    ),
                                    Divider(
                                      height: 1,
                                      color: colors.border,
                                    ),
                                    _row(
                                      Icons.dark_mode_outlined,
                                      'Tema escuro',
                                      'Mais conforto em ambientes escuros',
                                      trailing: Switch(
                                        value: vm.isDark,
                                        onChanged: vm.isSaving
                                            ? null
                                            : (value) => vm.setDark(value),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Meta mensal',
                                            style: TextStyle(
                                              color: colors.onPrimary,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${user.monthlyGoal} treinos',
                                            style: TextStyle(
                                              color: colors.onPrimary,
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.fitness_center,
                                      color: colors.onPrimary,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.dangerBackground,
                                  foregroundColor: colors.danger,
                                  padding: const EdgeInsets.all(16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: vm.isSaving ? null : _logout,
                                icon: const Icon(
                                  Icons.logout,
                                  size: 18,
                                ),
                                label: const Text('Sair da conta'),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Treinaê · versão de demonstração',
                                textAlign: TextAlign.center,
                                style: text.labelSmall?.copyWith(
                                  color: colors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (vm.errorMessage case final message?)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Text(
                                message,
                                style: TextStyle(
                                  color: colors.danger,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: vm.sessionExpired
                                    ? () => vm.login(context)
                                    : () => vm.load(),
                                child: Text(
                                  vm.sessionExpired
                                      ? 'Entrar novamente'
                                      : 'Tentar novamente',
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (vm.isSaving)
                        const LinearProgressIndicator(),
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

  Widget _row(
      IconData icon,
      String title,
      String subtitle, {
        VoidCallback? onTap,
        Widget? trailing,
      }) {
    final colors = AppColors.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.sage,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 22,
          color: colors.primary,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: colors.muted,
          fontSize: 11,
        ),
      ),
      trailing: trailing ??
          const Icon(
            Icons.chevron_right,
            size: 20,
          ),
      onTap: onTap,
    );
  }
}

class _ProfileFormDialog extends StatefulWidget {
  const _ProfileFormDialog({
    required this.viewModel,
    required this.password,
  });

  final ProfileViewModel viewModel;
  final bool password;

  @override
  State<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<_ProfileFormDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  final _third = TextEditingController();

  ProfileViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();

    if (!widget.password) {
      _first.text = vm.user?.name ?? '';
      _second.text = vm.user?.avatarUrl ?? '';
      _third.text = '${vm.user?.monthlyGoal ?? 16}';
    }
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    _third.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    final success = widget.password
        ? await vm.changePassword(
      _first.text,
      _second.text,
      _third.text,
    )
        : await vm.saveProfile(
      name: _first.text,
      avatarUrl: _second.text,
      goal: _third.text,
    );

    if (mounted && success) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => PopScope(
        canPop: !vm.isSaving,
        child: AlertDialog(
          title: Text(
            widget.password ? 'Alterar senha' : 'Editar perfil',
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.password) ...[
                    PasswordFieldFactory.standard(
                      label: 'Senha atual',
                      controller: _first,
                      enabled: !vm.isSaving,
                    ),
                    const SizedBox(height: 16),
                    PasswordFieldFactory.standard(
                      label: 'Nova senha',
                      controller: _second,
                      enabled: !vm.isSaving,
                      autofillHints: const [
                        AutofillHints.newPassword,
                      ],
                    ),
                    const SizedBox(height: 16),
                    PasswordFieldFactory.standard(
                      label: 'Confirme a nova senha',
                      controller: _third,
                      enabled: !vm.isSaving,
                      autofillHints: const [
                        AutofillHints.newPassword,
                      ],
                      onSubmitted: (_) {
                        if (!vm.isSaving) {
                          _save();
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text('Use de 8 a 128 caracteres.'),
                  ] else ...[
                    TextFieldFactory.standard(
                      label: 'Nome',
                      controller: _first,
                      enabled: !vm.isSaving,
                    ),
                    const SizedBox(height: 16),
                    TextFieldFactory.standard(
                      label: 'URL da foto (opcional)',
                      hint: 'https://...',
                      controller: _second,
                      keyboardType: TextInputType.url,
                      enabled: !vm.isSaving,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Use o endereço HTTPS de uma imagem ou deixe vazio '
                          'para exibir suas iniciais.',
                    ),
                    const SizedBox(height: 16),
                    TextFieldFactory.standard(
                      label: 'Meta mensal de treinos',
                      controller: _third,
                      keyboardType: TextInputType.number,
                      enabled: !vm.isSaving,
                    ),
                  ],
                  if (vm.actionError case final error?) ...[
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: TextStyle(
                          color: AppColors.of(context).danger,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: vm.isSaving
                  ? null
                  : () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            if (vm.sessionExpired)
              TextButton(
                onPressed: vm.isSaving
                    ? null
                    : () => vm.login(context),
                child: const Text('Entrar novamente'),
              )
            else
              TextButton(
                onPressed: vm.isSaving ? null : _save,
                child: Text(
                  vm.isSaving ? 'Salvando...' : 'Salvar',
                ),
              ),
          ],
        ),
      ),
    );
  }
}