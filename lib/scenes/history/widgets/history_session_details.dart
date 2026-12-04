import 'package:flutter/material.dart';
import 'package:treinae_core/models/training.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

class HistorySessionDetails extends StatelessWidget {
  const HistorySessionDetails({required this.session, super.key});
  final Map<String, dynamic> session;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final planned = (session['plannedExercises'] as List).cast<Map>();
    final performed = (session['performedExercises'] as List).cast<Map>();
    final exercises = performed.where((item) => (item['sets'] as List).isNotEmpty).toList();
    final minutes = ((session['durationSeconds'] as num?)?.toInt() ?? 0) ~/ 60;
    final note = (session['note'] as String?)?.trim();
    final names = <Object?, String>{
      for (final item in planned) item['workoutExerciseId']: item['name'] as String,
    };
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(tooltip: 'Voltar', icon: const Icon(Icons.chevron_left),
          onPressed: () => Navigator.of(context).pop())),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(padding: const EdgeInsets.fromLTRB(22, 20, 22, 32), children: [
          Text('SESSÃO CONCLUÍDA', style: TextStyle(color: c.primary, fontSize: 10,
            letterSpacing: 1.6, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Text(session['workoutName'] as String, style: text.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800, color: c.text)),
          const SizedBox(height: 18),
          Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.sage, borderRadius: BorderRadius.circular(12)),
            child: Wrap(spacing: 14, runSpacing: 8, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.calendar_today_outlined, size: 15, color: c.muted),
                const SizedBox(width: 6),
                Text(trainingDateLabel(DateTime.parse(session['startedAt'] as String)),
                  style: TextStyle(color: c.muted, fontSize: 11)),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.schedule, size: 15, color: c.muted),
                const SizedBox(width: 6),
                Text('$minutes ${minutes == 1 ? 'minuto' : 'minutos'}',
                  style: TextStyle(color: c.muted, fontSize: 11)),
              ]),
            ])),
          const SizedBox(height: 24),
          for (int index = 0; index < exercises.length; index++) ...[
            _exercise(context, exercises[index], index,
              names[exercises[index]['workoutExerciseId']] ?? 'Exercício'),
            const SizedBox(height: 16),
          ],
          if (exercises.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('Nenhuma série registrada nesta sessão.')),
          if (note != null && note.isNotEmpty)
            Container(padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: c.sage, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('OBSERVAÇÕES', style: TextStyle(color: c.primary,
                  fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(note, style: TextStyle(color: c.text, fontSize: 13, height: 1.5)),
              ])),
        ]),
      ))),
    );
  }

  Widget _exercise(BuildContext context, Map item, int index, String name) {
    final c = AppColors.of(context);
    final sets = (item['sets'] as List).cast<Map>().toList()
      ..sort((a, b) => (a['number'] as num).compareTo(b['number'] as num));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.all(16), child: Row(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${index + 1}'.padLeft(2, '0'), style: TextStyle(color: c.primary,
              fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: TextStyle(color: c.text, fontSize: 14)),
              const SizedBox(height: 6),
              Text('${sets.length} ${sets.length == 1 ? 'série concluída' : 'séries concluídas'}',
                style: TextStyle(color: c.muted, fontSize: 11)),
            ])),
          ])),
        Container(color: c.background, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            for (int i = 0; i < sets.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.border),
              Padding(padding: const EdgeInsets.symmetric(vertical: 13), child: Row(children: [
                Expanded(child: Text('Série ${sets[i]['number']}',
                  style: TextStyle(color: c.muted, fontSize: 11))),
                Expanded(child: Text('${_weight(sets[i]['weightKg'])} kg',
                  style: TextStyle(color: c.text, fontSize: 12))),
                Expanded(child: Text('${sets[i]['reps']} repetições',
                  style: TextStyle(color: c.text, fontSize: 12))),
              ])),
            ],
          ])),
      ]),
    );
  }

  String _weight(Object? value) {
    if (value is! num) { return '—'; }
    return value == value.roundToDouble() ? value.toInt().toString() : value.toString();
  }
}
