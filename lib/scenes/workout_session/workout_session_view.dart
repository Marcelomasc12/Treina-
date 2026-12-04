import 'package:flutter/material.dart';
import 'package:treinae_core/models/training.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'widgets/session_exercise_card.dart';
import 'widgets/session_result.dart';
import 'workout_session_view_model.dart';

class WorkoutSessionView extends StatefulWidget {
  const WorkoutSessionView({
    required this.viewModel,
    super.key,
  });

  final WorkoutSessionViewModel viewModel;

  @override
  State<WorkoutSessionView> createState() => _WorkoutSessionViewState();
}

class _WorkoutSessionViewState extends State<WorkoutSessionView> {
  WorkoutSessionViewModel get vm => widget.viewModel;

  bool _allowExit = false;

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

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar este treino?'),
        content: const Text(
          'Esta execução não será salva como treino concluído '
              'e não contará para sua meta.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Continuar treinando'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Sim, cancelar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _allowExit = true;
      });

      await vm.cancel(context);

      if (mounted) {
        setState(() {
          _allowExit = false;
        });
      }
    }
  }

  Future<void> _back() async {
    if (vm.busy) {
      return;
    }

    if (vm.completed && vm.details) {
      vm.showDetails(false);
      return;
    }

    if (vm.completed || vm.data == null) {
      setState(() {
        _allowExit = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          vm.coordinator.close(context);
        }
      });

      return;
    }

    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sair e retomar depois?'),
        content: const Text(
          'O treino continuará em andamento. '
              'Seu rascunho fica neste dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Continuar treinando'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Retomar depois'),
          ),
        ],
      ),
    );

    if (leave == true && mounted) {
      setState(() {
        _allowExit = true;
      });

      await vm.leave(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return PopScope(
          canPop: _allowExit ||
              (vm.completed && !vm.details) ||
              vm.data == null,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              _back();
            }
          },
          child: ColoredBox(
            color: colors.background,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Scaffold(
                  backgroundColor: colors.background,
                  appBar: AppBar(
                    backgroundColor: colors.background,
                    surfaceTintColor: Colors.transparent,
                    title: Text(
                      vm.completed
                          ? vm.details
                          ? 'Detalhes da sessão'
                          : 'Treino concluído'
                          : 'Treino em andamento',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    leading: IconButton(
                      tooltip: 'Voltar',
                      onPressed: vm.busy ? null : _back,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    actions: [
                      if (vm.data != null && !vm.completed) ...[
                        IconButton(
                          tooltip: 'Salvar progresso',
                          onPressed: vm.busy ? null : vm.saveProgress,
                          icon: const Icon(Icons.save_outlined),
                        ),
                        TextButton(
                          onPressed: vm.busy ? null : _cancel,
                          child: Text(
                            'Cancelar',
                            style: TextStyle(color: colors.danger),
                          ),
                        ),
                      ],
                    ],
                  ),
                  body: SafeArea(
                    child: vm.completed
                        ? SessionResult(vm: vm)
                        : ListView(
                      padding: const EdgeInsets.only(bottom: 16),
                      children: [
                        if (vm.loading)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                        if (vm.errorMessage case final message?)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    message,
                                    style: TextStyle(
                                      color: colors.danger,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: vm.expired
                                      ? () {
                                    vm.coordinator.login(context);
                                  }
                                      : vm.busy
                                      ? null
                                      : vm.data == null
                                      ? vm.load
                                      : vm.saveProgress,
                                  child: Text(
                                    vm.expired
                                        ? 'Entrar novamente'
                                        : vm.data == null
                                        ? 'Tentar novamente'
                                        : 'Tentar salvar progresso',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (vm.draftWarning != null)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(vm.draftWarning!),
                          ),
                        if (vm.data != null) ...[
                          Container(
                            color: colors.primary,
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'EM EXECUÇÃO',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 10,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  vm.data!['workoutName'] as String,
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 20,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  trainingClock(vm.elapsed),
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                LinearProgressIndicator(
                                  value: vm.totalSets == 0
                                      ? 0
                                      : vm.checked / vm.totalSets,
                                  color: colors.onPrimary,
                                  backgroundColor:
                                  colors.onPrimary.withAlpha(40),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${vm.checked} de ${vm.totalSets} '
                                      'séries concluídas',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  vm.busy
                                      ? 'Salvando...'
                                      : vm.dirty
                                      ? 'Há alterações pendentes '
                                      'de salvar'
                                      : 'Progresso salvo',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                for (
                                int index = 0;
                                index < vm.exercises.length;
                                index++
                                )
                                  SessionExerciseCard(
                                    vm: vm,
                                    exercise: vm.exercises[index],
                                    index: index,
                                  ),
                                TextFieldFactory.standard(
                                  label:
                                  'Observação da sessão (opcional)',
                                  hint: 'Como foi o treino de hoje?',
                                  controller: vm.note,
                                  maxLines: 3,
                                  enabled: !vm.busy,
                                  onChanged: vm.changed,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  bottomNavigationBar: vm.data == null || vm.completed
                      ? null
                      : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (vm.restLeft > 0)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colors.text,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'DESCANSO  ${vm.restLeft}s',
                                      style: TextStyle(
                                        color: colors.background,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed:
                                    vm.busy ? null : vm.restartRest,
                                    child: Text(
                                      'Reiniciar',
                                      style: TextStyle(
                                        color: colors.background,
                                      ),
                                    ),
                                  ),
                                  FilledButton(
                                    onPressed: vm.skipRest,
                                    child: const Text('Pular'),
                                  ),
                                ],
                              ),
                            ),
                          ActionButtonFactory.primary(
                            text: 'Finalizar treino',
                            isLoading: vm.busy,
                            onPressed: vm.busy
                                ? null
                                : () {
                              FocusScope.of(context).unfocus();
                              vm.finish();
                            },
                          ),
                        ],
                      ),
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