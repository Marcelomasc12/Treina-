import 'package:flutter/material.dart';
import 'package:treinae_core/models/training.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'history_view_model.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({
    required this.viewModel,
    super.key,
  });

  final HistoryViewModel viewModel;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  HistoryViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void didUpdateWidget(covariant HistoryView oldWidget) {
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

  Future<void> _open(String id) async {
    final error = await vm.open(context, id);

    if (!mounted || error == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final sessions = vm.sessions;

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
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 32),
                    children: [
                      Text(
                        'SUA EVOLUÇÃO',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 10,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Histórico',
                        style: text.headlineSmall?.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mês',
                                  style: TextStyle(fontSize: 11),
                                ),
                                const SizedBox(height: 8),
                                _dropdown<String>(
                                  value: HistoryViewModel.monthKey(
                                    vm.selectedMonth,
                                  ),
                                  items: vm.months.map((month) {
                                    return DropdownMenuItem<String>(
                                      value: HistoryViewModel.monthKey(month),
                                      child: Text(
                                        HistoryViewModel.monthLabel(month),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),
                                  onChanged:
                                  vm.isLoading ? null : vm.selectMonth,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ficha',
                                  style: TextStyle(fontSize: 11),
                                ),
                                const SizedBox(height: 8),
                                _dropdown<String>(
                                  value: vm.selectedWorkoutId ?? '',
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: '',
                                      child: Text('Todas as fichas'),
                                    ),
                                    ...vm.workoutOptions.entries.map((entry) {
                                      return DropdownMenuItem<String>(
                                        value: entry.key,
                                        child: Text(
                                          entry.value,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }),
                                  ],
                                  onChanged: vm.isLoading
                                      ? null
                                      : (value) {
                                    vm.selectWorkout(
                                      value == '' ? null : value,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      if (vm.isLoading)
                        const Padding(
                          padding: EdgeInsets.all(36),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (vm.errorMessage case final message?) ...[
                        Text(
                          message,
                          style: TextStyle(color: colors.danger),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {
                            if (vm.sessionExpired) {
                              vm.coordinator.login(context);
                            } else {
                              vm.load();
                            }
                          },
                          child: Text(
                            vm.sessionExpired
                                ? 'Entrar novamente'
                                : 'Tentar novamente',
                          ),
                        ),
                      ] else if (sessions.isEmpty) ...[
                        const SizedBox(height: 42),
                        Icon(
                          Icons.history,
                          size: 42,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Nenhum treino neste período',
                          textAlign: TextAlign.center,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Os treinos concluídos aparecerão aqui. '
                              'Você também pode escolher outro mês ou ficha.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.muted),
                        ),
                      ] else
                        for (
                        int index = 0;
                        index < sessions.length;
                        index++
                        ) ...[
                          if (index == 0 ||
                              !sameTrainingDay(
                                DateTime.parse(
                                  sessions[index - 1]['startedAt'] as String,
                                ),
                                DateTime.parse(
                                  sessions[index]['startedAt'] as String,
                                ),
                              )) ...[
                            if (index > 0)
                              const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  vm.dayLabel(
                                    DateTime.parse(
                                      sessions[index]['startedAt'] as String,
                                    ),
                                  ),
                                  style: TextStyle(
                                    color: colors.primary,
                                    fontSize: 10,
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  vm.dateLabel(
                                    DateTime.parse(
                                      sessions[index]['startedAt'] as String,
                                    ),
                                  ),
                                  style: TextStyle(
                                    color: colors.muted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                          _sessionCard(sessions[index]),
                          const SizedBox(height: 12),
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
                selectedIndex: 2,
                onDestinationSelected: (index) {
                  if (index == 0) {
                    vm.coordinator.home(context);
                  }

                  if (index == 1) {
                    vm.coordinator.workouts(context);
                  }
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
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

  Widget _dropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
  }) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: colors.surface,
          borderRadius: BorderRadius.circular(14),
          style: TextStyle(
            color: colors.text,
            fontSize: 12,
          ),
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: colors.muted,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _sessionCard(Map<String, dynamic> session) {
    final colors = AppColors.of(context);
    final id = session['id'] as String;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: InkWell(
        onTap: vm.openingId == null ? () => _open(id) : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.sage,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fitness_center,
                  size: 20,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session['workoutName'] as String,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      vm.subtitle(session),
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (vm.openingId == id)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: colors.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}