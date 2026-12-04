import 'package:flutter/material.dart';
import 'package:treinae_core/models/training.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'workouts_view_model.dart';

class WorkoutsView extends StatefulWidget {
  const WorkoutsView({
    required this.viewModel,
    super.key,
  });

  final WorkoutsViewModel viewModel;

  @override
  State<WorkoutsView> createState() => _WorkoutsViewState();
}

class _WorkoutsViewState extends State<WorkoutsView> {
  WorkoutsViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  Future<void> _delete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir ficha?'),
        content: const Text(
          'A ficha será removida. Os treinos já realizados '
              'permanecem no histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await vm.remove(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final workout = vm.selected;

        return PopScope(
          canPop: workout == null,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && workout != null) {
              vm.closeDetail();
            }
          },
          child: Scaffold(
            backgroundColor: colors.background,
            appBar: workout == null
                ? null
                : AppBar(
              title: const Text('Detalhes da ficha'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: vm.closeDetail,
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
                      padding: const EdgeInsets.all(20),
                      children: [
                        if (workout == null) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SUAS FICHAS',
                                      style: TextStyle(
                                        color: colors.primary,
                                        fontSize: 10,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Meus treinos',
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: vm.isLoading
                                    ? null
                                    : () => vm.edit(context),
                                icon: const Icon(Icons.add),
                                label: const Text('Novo treino'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            decoration: const InputDecoration(
                              hintText: 'Buscar treino',
                              prefixIcon: Icon(Icons.search),
                            ),
                            onChanged: vm.search,
                          ),
                          const SizedBox(height: 18),
                          if (vm.active != null)
                            Card(
                              child: ListTile(
                                leading: const Icon(
                                  Icons.play_circle_outline,
                                ),
                                title: const Text(
                                  'Você tem um treino em andamento',
                                ),
                                subtitle: Text(
                                  vm.active!['workoutName'] as String,
                                ),
                                trailing: TextButton(
                                  onPressed: () {
                                    vm.start(
                                      context,
                                      vm.active!['workoutId'] as String,
                                    );
                                  },
                                  child: const Text('Retomar'),
                                ),
                              ),
                            ),
                        ] else ...[
                          Text(
                            'PLANEJAMENTO',
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 10,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            workout.name,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (workout.description != null)
                            Text(workout.description!),
                          const SizedBox(height: 24),
                        ],
                        if (vm.isLoading)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                        if (vm.errorMessage case final error?) ...[
                          Text(
                            error,
                            style: TextStyle(color: colors.danger),
                          ),
                          TextButton(
                            onPressed: () {
                              if (vm.expired) {
                                vm.coordinator.login(context);
                              } else {
                                vm.load();
                              }
                            },
                            child: Text(
                              vm.expired
                                  ? 'Entrar novamente'
                                  : 'Tentar novamente',
                            ),
                          ),
                        ],
                        if (!vm.isLoading &&
                            vm.errorMessage == null &&
                            workout == null) ...[
                          if (vm.items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 32,
                              ),
                              child: Text(
                                vm.query.isEmpty
                                    ? 'Você ainda não tem fichas. '
                                    'Toque em Novo treino para começar.'
                                    : 'Nenhum treino encontrado.',
                              ),
                            ),
                          for (final item in vm.items)
                            _workoutCard(item),
                        ],
                        if (workout != null) ...[
                          for (
                          int index = 0;
                          index < workout.exercises.length;
                          index++
                          ) ...[
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Text(
                                (index + 1).toString().padLeft(2, '0'),
                                style: TextStyle(
                                  color: colors.primary,
                                ),
                              ),
                              title: Text(
                                workout.exercises[index].name,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${workout.exercises[index].sets} séries de '
                                      '${workout.exercises[index].reps} repetições\n'
                                      '${workout.exercises[index].restSeconds} s '
                                      'de descanso · '
                                      '${muscleLabels[workout.exercises[index].muscleGroup]}'
                                      '${workout.exercises[index].note == null ? '' : '\n${workout.exercises[index].note}'}',
                                ),
                              ),
                            ),
                            const Divider(),
                          ],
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
                child: workout == null
                    ? NavigationBar(
                  selectedIndex: 1,
                  onDestinationSelected: (index) {
                    if (index == 0) {
                      vm.coordinator.home(context);
                    }

                    if (index == 2) {
                      vm.coordinator.history(context);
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
                )
                    : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: vm.isLoading
                                ? null
                                : () {
                              vm.edit(
                                context,
                                id: workout.id,
                              );
                            },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar treino'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: vm.isLoading
                                ? null
                                : () {
                              vm.start(context, workout.id);
                            },
                            icon: const Icon(
                              Icons.play_arrow_outlined,
                            ),
                            label: const Text('Iniciar treino'),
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

  Widget _workoutCard(Map<String, dynamic> item) {
    final colors = AppColors.of(context);
    final id = item['id'] as String;
    final done = vm.doneToday(id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: done ? colors.sage : colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: done ? colors.primary : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.sage,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  done
                      ? Icons.check_circle_outline
                      : Icons.fitness_center,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item['description'] != null)
                      Text(item['description'] as String),
                    Text(
                      '${item['exerciseCount']} exercícios',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.muted,
                      ),
                    ),
                    if (done)
                      Text(
                        '✓ Concluído hoje',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                enabled: !vm.isLoading,
                onSelected: (action) {
                  if (action == 'edit') {
                    vm.edit(context, id: id);
                  } else {
                    _delete(id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Editar'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Excluir'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: vm.isLoading ? null : () => vm.open(id),
                  child: const Text('Abrir ficha'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: vm.isLoading
                      ? null
                      : () => vm.start(context, id),
                  icon: const Icon(
                    Icons.play_arrow_outlined,
                    size: 18,
                  ),
                  label: const Text('Iniciar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}