import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'home_view_model.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    required this.viewModel,
    super.key,
  });

  final HomeViewModel viewModel;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  HomeViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void didUpdateWidget(covariant HomeView oldWidget) {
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

  Future<void> _chooseMonth() async {
    final now = DateTime.now();
    int year = vm.selectedMonth.year;

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setLocalState) {
            return AlertDialog(
              title: const Text('Escolha o mês'),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Ano anterior',
                          icon: const Icon(Icons.chevron_left),
                          onPressed: year > 2000
                              ? () {
                            setLocalState(() {
                              year--;
                            });
                          }
                              : null,
                        ),
                        Text('$year'),
                        IconButton(
                          tooltip: 'Próximo ano',
                          icon: const Icon(Icons.chevron_right),
                          onPressed: year < now.year
                              ? () {
                            setLocalState(() {
                              year++;
                            });
                          }
                              : null,
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(12, (index) {
                        final month = DateTime(year, index + 1);
                        final future = month.isAfter(
                          DateTime(now.year, now.month),
                        );

                        return SizedBox(
                          width: 88,
                          child: TextButton(
                            onPressed: future
                                ? null
                                : () {
                              Navigator.pop(dialogContext, month);
                            },
                            child: Text(
                              HomeViewModel.monthNames[index].substring(0, 3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancelar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null && mounted) {
      await vm.selectMonth(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colors.background,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  vm.monthLabel.toUpperCase(),
                                  style: text.labelSmall?.copyWith(
                                    color: colors.primary,
                                    letterSpacing: 1.5,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Olá, ${vm.firstName}!',
                                  style: text.headlineSmall?.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Bora fazer mais um treino?',
                                  style: text.bodyMedium?.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Abrir perfil',
                            onPressed: () {
                              vm.openProfile(context);
                            },
                            icon: CircleAvatar(
                              backgroundColor: colors.primary,
                              child: ClipOval(
                                child: vm.data?.user.avatarUrl == null
                                    ? Text(
                                  vm.initials,
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                                    : Image.network(
                                  vm.data!.user.avatarUrl!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (
                                      context,
                                      error,
                                      stackTrace,
                                      ) {
                                    return Center(
                                      child: Text(
                                        vm.initials,
                                        style: TextStyle(
                                          color: colors.onPrimary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _card(
                        colors.surface,
                        colors.border,
                        child: InkWell(
                          onTap: vm.isLoading ? null : _chooseMonth,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  color: colors.primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(vm.monthLabel),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (vm.isLoading) ...[
                        const Padding(
                          padding: EdgeInsets.all(36),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      ] else if (vm.errorMessage case final message?) ...[
                        Text(
                          message,
                          style: TextStyle(color: colors.danger),
                        ),
                        const SizedBox(height: 12),
                        ActionButtonFactory.primary(
                          text: vm.sessionExpired
                              ? 'Entrar novamente'
                              : 'Tentar novamente',
                          onPressed: () {
                            if (vm.sessionExpired) {
                              vm.login(context);
                            } else {
                              vm.load();
                            }
                          },
                        ),
                      ] else if (vm.data != null) ...[
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${vm.completed}',
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.text,
                                ),
                              ),
                              TextSpan(
                                text: vm.completed == 1
                                    ? ' treino realizado'
                                    : ' treinos realizados',
                                style: text.bodySmall?.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _card(
                                colors.surface,
                                colors.border,
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Meta mensal',
                                              style: text.bodySmall?.copyWith(
                                                color: colors.muted,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${vm.percent.toStringAsFixed(0)}%',
                                            style: text.labelSmall?.copyWith(
                                              color: colors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        '${vm.completed} de ${vm.goal} treinos',
                                        style: text.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: LinearProgressIndicator(
                                          value: vm.progress,
                                          minHeight: 5,
                                          color: colors.primary,
                                          backgroundColor: colors.sage,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${vm.percent.toStringAsFixed(0)}% da meta',
                                        style: text.labelSmall?.copyWith(
                                          color: colors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _card(
                                colors.surface,
                                colors.border,
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: colors.sage,
                                          borderRadius:
                                          BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          Icons.schedule,
                                          color: colors.primary,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Tempo treinando',
                                        style: text.labelSmall?.copyWith(
                                          color: colors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        vm.timeLabel,
                                        style: text.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Pronto para treinar?',
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _workoutCard(context),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Último treino',
                                style: text.titleMedium,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                vm.openHistory(context);
                              },
                              child: const Text('Ver histórico'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _card(
                          colors.surface,
                          colors.border,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.fitness_center,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        vm.lastSession?['workoutName']
                                        as String? ??
                                            'Nenhum treino concluído',
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        vm.lastSession == null
                                            ? 'Seu histórico aparecerá aqui.'
                                            : vm.lastSubtitle,
                                        style: text.bodySmall?.copyWith(
                                          color: colors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: NavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (index) {
                  if (index == 1) {
                    vm.openWorkouts(context);
                  }

                  if (index == 2) {
                    vm.openHistory(context);
                  }
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Início',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.fitness_center),
                    label: 'Treinos',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history),
                    label: 'Histórico',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _workoutCard(BuildContext context) {
    final colors = AppColors.of(context);
    final workout = vm.data?.suggestedWorkout;

    final title = workout == null
        ? 'Seu primeiro treino começa aqui'
        : [workout['name'], workout['description']]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(' — ');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.onPrimary.withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fitness_center,
                  color: colors.onPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workout == null ? 'VAMOS COMEÇAR' : 'FICHA SUGERIDA',
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      workout == null
                          ? 'Você ainda não tem uma ficha cadastrada.'
                          : '${workout['exerciseCount']} exercícios · '
                          'sua ficha cadastrada',
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.primary,
            ),
            onPressed: () {
              vm.train(context);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  workout == null
                      ? 'Criar meu primeiro treino'
                      : 'Iniciar treino',
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.play_arrow_outlined,
                  size: 18,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
      Color surface,
      Color border, {
        required Widget child,
      }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}