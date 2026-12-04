import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';
import 'package:treinae_core/models/training.dart';
import 'workout_editor_view_model.dart';
import 'widgets/exercise_sheet.dart';
class WorkoutEditorView extends StatefulWidget {
  const WorkoutEditorView({required this.viewModel, super.key});
  final WorkoutEditorViewModel viewModel;
  @override
  State<WorkoutEditorView> createState() => _WorkoutEditorViewState();
}
class _WorkoutEditorViewState extends State<WorkoutEditorView> {
  WorkoutEditorViewModel get vm => widget.viewModel;
  bool _allowExit = false;
  @override
  void initState() { super.initState(); vm.load(); }
  @override
  void dispose() { vm.dispose(); super.dispose(); }
  Future<void> _back() async {
    if (vm.saving) { return; }
    bool leave = !vm.dirty;
    if (!leave) {
      leave = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: const Text('Descartar alterações?'), content: const Text('As alterações desta ficha ainda não foram salvas.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Continuar editando')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Descartar'))])) ?? false;
    }
    if (leave && mounted) { setState(() => _allowExit = true); WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) { vm.coordinator.close(context); }
    }); }
  }
  Future<void> _exercise({int? index}) async {
    if (vm.exercises.length >= 30 && index == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Limite de 30 exercícios por ficha.'))); return;
    }
    final result = await showModalBottomSheet<WorkoutExercise>(context: context,
      isScrollControlled: true, showDragHandle: true, useSafeArea: true,
      builder: (_) => ExerciseSheet(suggestions: vm.suggestions,
        exercise: index == null ? null : vm.exercises[index]));
    if (result != null && mounted) { vm.setExercise(result, index: index); }
  }
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListenableBuilder(listenable: vm, builder: (context, _) => PopScope(
      canPop: _allowExit || (!vm.dirty && !vm.saving),
      onPopInvokedWithResult: (didPop, result) { if (!didPop) { _back(); } },
      child: Scaffold(backgroundColor: c.background,
        appBar: AppBar(title: Text(vm.workoutId == null ? 'Novo treino' : 'Editar treino'),
          leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back))),
        body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            if (vm.loading) const Center(child: CircularProgressIndicator()),
            if (vm.errorMessage case final error?) ...[
              Text(error, style: TextStyle(color: c.danger)),
              if (vm.expired) TextButton(onPressed: () => vm.coordinator.login(context), child: const Text('Entrar novamente')),
              if (!vm.loaded) TextButton(onPressed: vm.load, child: const Text('Tentar novamente')),
              const SizedBox(height: 12),
            ],
            if (vm.loaded) ...[
              TextFieldFactory.standard(label: 'Nome do treino', hint: 'Ex.: Treino A — Peito e tríceps',
                controller: vm.name, enabled: !vm.saving, onChanged: vm.changed),
              const SizedBox(height: 16), TextFieldFactory.standard(label: 'Descrição (opcional)',
                hint: 'Objetivo ou lembrete sobre esta ficha', controller: vm.description,
                maxLines: 3, enabled: !vm.saving, onChanged: vm.changed),
              const SizedBox(height: 24), Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Exercícios', style: TextStyle(fontSize: 18)), Text('${vm.exercises.length} adicionados', style: TextStyle(color: c.muted, fontSize: 11)),
              ])), TextButton.icon(onPressed: vm.saving ? null : () => _exercise(), icon: const Icon(Icons.add), label: const Text('Adicionar'))]),
              for (int i = 0; i < vm.exercises.length; i++) ...[
                Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(vm.exercises[i].name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${vm.exercises[i].sets} × ${vm.exercises[i].reps} · ${vm.exercises[i].restSeconds} s', style: TextStyle(color: c.muted, fontSize: 12)),
                  Row(children: [Expanded(child: Text(muscleLabels[vm.exercises[i].muscleGroup] ?? 'Outros', style: TextStyle(color: c.primary, fontSize: 11))),
                    IconButton(tooltip: 'Mover para cima', onPressed: vm.saving || i == 0 ? null : () => vm.move(i, -1), icon: const Icon(Icons.arrow_upward, size: 18)),
                    IconButton(tooltip: 'Mover para baixo', onPressed: vm.saving || i == vm.exercises.length - 1 ? null : () => vm.move(i, 1), icon: const Icon(Icons.arrow_downward, size: 18)),
                    IconButton(tooltip: 'Editar exercício', onPressed: vm.saving ? null : () => _exercise(index: i), icon: const Icon(Icons.edit_outlined, size: 18)),
                    IconButton(tooltip: 'Remover exercício', onPressed: vm.saving ? null : () => vm.remove(i), icon: const Icon(Icons.delete_outline, size: 18)),
                  ]),
                ])), const Divider(height: 1),
              ],
            ],
          ]),
        ))),
        bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(16),
          child: ActionButtonFactory.primary(text: 'Salvar treino', isLoading: vm.saving,
            onPressed: vm.saving || !vm.loaded ? null : () => vm.save(context)))),
      ),
    ));
  }
}
