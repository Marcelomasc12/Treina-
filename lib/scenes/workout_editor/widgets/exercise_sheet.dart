import 'dart:async';
import 'package:flutter/material.dart';
import 'package:treinae_design_system/treinae_design_system.dart';
import 'package:treinae_core/models/training.dart';

class ExerciseSheet extends StatefulWidget {
  const ExerciseSheet({required this.suggestions, this.exercise, super.key});
  final WorkoutExercise? exercise;
  final Future<List<Map<String, dynamic>>> Function(String) suggestions;
  @override
  State<ExerciseSheet> createState() => _ExerciseSheetState();
}
class _ExerciseSheetState extends State<ExerciseSheet> {
  final name = TextEditingController();
  final sets = TextEditingController();
  final reps = TextEditingController();
  final rest = TextEditingController();
  final note = TextEditingController();
  String group = 'peito';
  String? error;
  String? catalogError;
  List<Map<String, dynamic>> suggestions = [];
  Timer? _debounce;
  int _request = 0;
  @override
  void initState() {
    super.initState(); final e = widget.exercise;
    name.text = e?.name ?? ''; sets.text = '${e?.sets ?? 3}';
    reps.text = '${e?.reps ?? 10}'; rest.text = '${e?.restSeconds ?? 60}';
    note.text = e?.note ?? ''; group = e?.muscleGroup ?? 'peito';
  }
  void _search(String value) {
    _debounce?.cancel(); final request = ++_request;
    if (value.trim().length < 2) { setState(() { suggestions = []; catalogError = null; }); return; }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final items = await widget.suggestions(value.trim());
        if (mounted && request == _request) { setState(() { suggestions = items.take(6).toList(); catalogError = null; }); }
      } catch (_) {
        if (mounted && request == _request) { setState(() { suggestions = []; catalogError = 'Sugestões indisponíveis. Você pode digitar o exercício.'; }); }
      }
    });
  }
  void _save() {
    final s = int.tryParse(sets.text); final r = int.tryParse(reps.text); final t = int.tryParse(rest.text);
    if (name.text.trim().length < 2 || name.text.trim().length > 100) { error = 'Nome: de 2 a 100 caracteres.'; }
    else if (s == null || s < 1 || s > 20) { error = 'Informe de 1 a 20 séries.'; }
    else if (r == null || r < 1 || r > 100) { error = 'Informe de 1 a 100 repetições.'; }
    else if (t == null || t < 0 || t > 600) { error = 'Descanso: de 0 a 600 segundos.'; }
    else if (note.text.trim().length > 500) { error = 'A observação pode ter até 500 caracteres.'; }
    else { error = null; }
    if (error != null) { setState(() {}); return; }
    Navigator.pop(context, WorkoutExercise(id: widget.exercise?.id, name: name.text.trim(),
      muscleGroup: group, sets: s!, reps: r!, restSeconds: t!,
      note: note.text.trim().isEmpty ? null : note.text.trim()));
  }
  @override
  void dispose() {
    _debounce?.cancel(); name.dispose(); sets.dispose(); reps.dispose(); rest.dispose(); note.dispose(); super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
              Expanded(child: Text(widget.exercise == null ? 'Adicionar exercício' : 'Editar exercício', textAlign: TextAlign.center)), const SizedBox(width: 48)]),
            const SizedBox(height: 16),
            TextFieldFactory.standard(label: 'Nome do exercício', hint: 'Digite ou escolha um exercício', controller: name, onChanged: _search),
            for (final suggestion in suggestions) ListTile(dense: true, title: Text(suggestion['name'] as String),
              onTap: () { _debounce?.cancel(); _request++; setState(() {
                name.text = suggestion['name'] as String; group = suggestion['muscleGroup'] as String; suggestions = []; }); }),
            if (catalogError != null) Text(catalogError!, style: TextStyle(color: c.muted, fontSize: 11)),
            const SizedBox(height: 18), const Text('Grupo muscular'), const SizedBox(height: 8),
            DropdownButtonFormField<String>(initialValue: group, key: ValueKey(group),
              items: muscleLabels.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
              onChanged: (value) { if (value != null) { setState(() => group = value); } }),
            const SizedBox(height: 18), Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: TextFieldFactory.standard(label: 'Séries', controller: sets, keyboardType: TextInputType.number)), const SizedBox(width: 10),
              Expanded(child: TextFieldFactory.standard(label: 'Repetições', controller: reps, keyboardType: TextInputType.number)), const SizedBox(width: 10),
              Expanded(child: TextFieldFactory.standard(label: 'Descanso (s)', controller: rest, keyboardType: TextInputType.number)),
            ]), const SizedBox(height: 18),
            TextFieldFactory.standard(label: 'Observações (opcional)', hint: 'Algum cuidado ou ajuste?', controller: note, maxLines: 3),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: c.danger))),
            const SizedBox(height: 20), ActionButtonFactory.primary(text: widget.exercise == null ? 'Adicionar exercício' : 'Salvar alterações', onPressed: _save),
          ])),
      ));
  }
}
