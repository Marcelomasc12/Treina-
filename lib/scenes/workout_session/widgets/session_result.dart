import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';
import 'package:treinae_core/models/training.dart';
import '../workout_session_view_model.dart';
class SessionResult extends StatelessWidget {
  const SessionResult({required this.vm, super.key});
  final WorkoutSessionViewModel vm;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context); final data = vm.data!;
    final planned = (data['plannedExercises'] as List).cast<Map>();
    return ListView(padding: const EdgeInsets.all(22), children: [
      if (!vm.details) ...[
        const SizedBox(height: 32), CircleAvatar(radius: 42, backgroundColor: c.sage,
          child: CircleAvatar(radius: 34, backgroundColor: c.primary, child: Icon(Icons.check, color: c.onPrimary, size: 36))),
        const SizedBox(height: 24), Text('MISSÃO CUMPRIDA', textAlign: TextAlign.center,
          style: TextStyle(color: c.primary, letterSpacing: 2, fontSize: 10)),
        const SizedBox(height: 16), const Text('Treino concluído!', textAlign: TextAlign.center, style: TextStyle(fontSize: 28)),
        const SizedBox(height: 8), Text('Mais um passo na sua evolução.', textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
        const SizedBox(height: 28),
      ] else ...[
        Text('SESSÃO CONCLUÍDA', style: TextStyle(color: c.primary, letterSpacing: 2, fontSize: 10)),
        const SizedBox(height: 12),
      ],
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: c.surface,
        borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['workoutName'] as String, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8), Text(trainingDateLabel(DateTime.parse(data['endedAt'] as String)), style: TextStyle(color: c.muted, fontSize: 12)),
          const Divider(height: 28), Row(children: [
            _stat(trainingClock(vm.elapsed), 'duração'), _stat('${data['performedExerciseCount']}', 'exercícios'),
            _stat('${data['completedSets']}', 'séries'),
          ]),
        ])),
      if (vm.details) ...[
        for (final item in data['performedExercises'] as List) ...[
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: c.surface,
            border: Border.all(color: c.border), borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((planned.firstWhere((p) => p['workoutExerciseId'] == (item as Map)['workoutExerciseId']))['name'] as String,
                style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8), Text('${(item['sets'] as List).length} séries concluídas', style: TextStyle(color: c.muted, fontSize: 12)),
              const Divider(height: 24),
              for (final set in item['sets'] as List) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
                Expanded(child: Text('Série ${(set as Map)['number']}')),
                Expanded(child: Text('${set['weightKg']} kg')),
                Expanded(child: Text('${set['reps']} repetições')),
              ])),
            ])),
        ],
        if (data['note'] != null) Padding(padding: const EdgeInsets.only(top: 20), child: Text('Observação da sessão\n${data['note']}')),
      ],
      const SizedBox(height: 28),
      if (!vm.details) ActionButtonFactory.primary(text: 'Ver detalhes', onPressed: () => vm.showDetails(true)),
      const SizedBox(height: 10), OutlinedButton(onPressed: () => vm.coordinator.home(context), child: const Text('Voltar ao início')),
    ]);
  }
  Widget _stat(String value, String label) => Expanded(child: Column(children: [
    Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
    const SizedBox(height: 6), Text(label, style: const TextStyle(fontSize: 11)),
  ]));
}
