import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';
import '../workout_session_view_model.dart';
class SessionExerciseCard extends StatelessWidget {
  const SessionExerciseCard({required this.vm, required this.exercise, required this.index, super.key});
  final WorkoutSessionViewModel vm;
  final Map<String, dynamic> exercise;
  final int index;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final id = exercise['workoutExerciseId'] as String;
    final last = vm.lastWeight(id);
    return Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${(index + 1).toString().padLeft(2, '0')}  ${exercise['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6), Text('Planejado: ${exercise['plannedSets']} × ${exercise['plannedReps']} · ${exercise['restSeconds']} s',
          style: TextStyle(color: c.muted, fontSize: 11)),
        if (last != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Última execução: $last', style: TextStyle(color: c.primary, fontSize: 11))),
        if (exercise['note'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(exercise['note'] as String)),
        const Divider(height: 24),
        const Row(children: [SizedBox(width: 28, child: Text('Série', style: TextStyle(fontSize: 9))),
          Expanded(child: Text('Carga (kg)', textAlign: TextAlign.center, style: TextStyle(fontSize: 9))),
          Expanded(child: Text('Repetições', textAlign: TextAlign.center, style: TextStyle(fontSize: 9))),
          SizedBox(width: 48, child: Text('Feito', textAlign: TextAlign.center, style: TextStyle(fontSize: 9)))]),
        for (final set in vm.rows[id]!) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [
          SizedBox(width: 28, child: Text('${set.number}')),
          Expanded(child: TextField(key: ValueKey('${id}_${set.number}_weight'), controller: set.weight,
            enabled: !vm.busy, textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: vm.changed,
            decoration: InputDecoration(isDense: true, filled: set.done, fillColor: c.sage,
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
          const SizedBox(width: 8),
          Expanded(child: TextField(key: ValueKey('${id}_${set.number}_reps'), controller: set.reps,
            enabled: !vm.busy, textAlign: TextAlign.center, keyboardType: TextInputType.number, onChanged: vm.changed,
            decoration: InputDecoration(isDense: true, filled: set.done, fillColor: c.sage,
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
          SizedBox(width: 48, child: Checkbox(value: set.done, onChanged: vm.busy ? null : (value) =>
            vm.toggle(set, value ?? false, exercise['restSeconds'] as int))),
        ])),
      ]));
  }
}
