import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treinae_core/treinae_core.dart';
import 'workout_session_server.dart';
import 'workout_session_coordinator.dart';

class TrainingSetInput {
  TrainingSetInput({required this.number, required String reps, String weight = '', this.done = false})
    : weight = TextEditingController(text: weight), reps = TextEditingController(text: reps);
  final int number;
  final TextEditingController weight;
  final TextEditingController reps;
  bool done;
  void dispose() { weight.dispose(); reps.dispose(); }
}
class WorkoutSessionViewModel extends ChangeNotifier {
  WorkoutSessionViewModel({required this.workoutId, required this.server, required this.coordinator});
  final String workoutId;
  final WorkoutSessionServer server;
  final WorkoutSessionCoordinator coordinator;
  final note = TextEditingController();
  Map<String, dynamic>? data;
  Map<String, dynamic>? previous;
  final Map<String, List<TrainingSetInput>> rows = {};
  bool loading = false;
  bool busy = false;
  bool dirty = false;
  bool details = false;
  bool expired = false;
  bool _disposed = false;
  String? errorMessage;
  String? draftWarning;
  String? _draftKey;
  DateTime? _restEnd;
  int _restDuration = 0;
  Timer? _ticker;
  Timer? _draftTimer;
  Future<void> _writes = Future<void>.value();
  bool get completed => data?['status'] == 'completed';
  String get id => data!['id'] as String;
  List<Map<String, dynamic>> get exercises => (data?['plannedExercises'] as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map)).toList();
  int get totalSets => exercises.fold(0, (sum, e) => sum + (e['plannedSets'] as int));
  int get checked => rows.values.expand((e) => e).where((s) => s.done).length;
  int get elapsed {
    if (data == null) { return 0; }
    if (completed) { return (data!['durationSeconds'] as num).toInt(); }
    final seconds = DateTime.now().toUtc().difference(DateTime.parse(data!['startedAt'] as String)).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }
  int get restLeft {
    if (_restEnd == null) { return 0; }
    final ms = _restEnd!.difference(DateTime.now().toUtc()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
  String? lastWeight(String exerciseId) {
    final performed = previous?['performedExercises'] as List? ?? [];
    for (final item in performed) {
      if ((item as Map)['workoutExerciseId'] == exerciseId) {
        final sets = item['sets'] as List;
        if (sets.isNotEmpty) { return '${(sets.last as Map)['weightKg']} kg'; }
      }
    }
    return null;
  }
  void _error(AppError e) {
    errorMessage = e.message; expired = e.code == 'unauthorized' || e.code == 'token_expired';
  }
  Future<void> load() async {
    if (_disposed || loading || data != null) { return; }
    loading = true; errorMessage = null; notifyListeners();
    try {
      final result = await server.open(workoutId);
      if (_disposed) { return; }
      switch (result) {
        case Failure(error: final e): _error(e);
        case Ok(value: final launch):
          data = launch.data; previous = launch.last;
          _draftKey = 'treinae_training_${launch.userId}_$id';
          _buildRows();
          await _restoreDraft();
          if (_disposed) { return; }
          _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
            if (!_disposed) { notifyListeners(); }
          });
      }
    } catch (_) { if (!_disposed) { errorMessage = 'Não foi possível carregar a execução. Tente novamente.'; } }
    finally { if (!_disposed) { loading = false; notifyListeners(); } }
  }
  void _buildRows() {
    for (final e in exercises) {
      final key = e['workoutExerciseId'] as String;
      rows[key] = List.generate(e['plannedSets'] as int, (index) =>
        TrainingSetInput(number: index + 1, reps: '${e['plannedReps']}'));
    }
    for (final item in data!['performedExercises'] as List) {
      final exercise = item as Map;
      for (final raw in exercise['sets'] as List) {
        final set = raw as Map; final list = rows[exercise['workoutExerciseId']];
        final index = (set['number'] as int) - 1;
        if (list != null && index >= 0 && index < list.length) {
          list[index].done = true; list[index].weight.text = '${set['weightKg']}'; list[index].reps.text = '${set['reps']}';
        }
      }
    }
    note.text = data!['note'] as String? ?? '';
  }
  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) { return; }
      final raw = prefs.getString(_draftKey!);
      if (raw == null) { return; }
      final draft = jsonDecode(raw) as Map<String, dynamic>;
      final savedRows = draft['rows'] as Map<String, dynamic>;
      for (final entry in rows.entries) {
        final saved = savedRows[entry.key] as List?;
        if (saved == null) { continue; }
        for (int i = 0; i < entry.value.length && i < saved.length; i++) {
          final value = saved[i] as Map;
          entry.value[i].weight.text = value['weight'] as String;
          entry.value[i].reps.text = value['reps'] as String;
          entry.value[i].done = value['done'] as bool;
        }
      }
      note.text = draft['note'] as String? ?? '';
      dirty = draft['dirty'] as bool? ?? false;
      _restEnd = DateTime.tryParse(draft['restEnd'] as String? ?? '');
      _restDuration = draft['restDuration'] as int? ?? 0;
    } catch (_) { if (!_disposed) { draftWarning = 'Não foi possível recuperar o rascunho local. Os registros salvos no servidor foram carregados.'; } }
  }
  Future<void> _persist() {
    if (_draftKey == null || data?['status'] != 'in_progress') { return Future<void>.value(); }
    final key = _draftKey!;
    final json = jsonEncode({'note': note.text, 'dirty': dirty,
      'restEnd': _restEnd?.toIso8601String(), 'restDuration': _restDuration,
      'rows': rows.map((key, value) => MapEntry(key, value.map((s) =>
        {'weight': s.weight.text, 'reps': s.reps.text, 'done': s.done}).toList()))});
    _writes = _writes.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(key, json)) { throw StateError('Rascunho não salvo'); }
      } catch (_) {
        if (!_disposed) { draftWarning = 'Não foi possível salvar o rascunho neste dispositivo. Salve o progresso antes de sair.'; notifyListeners(); }
      }
    });
    return _writes;
  }
  void changed(String value) {
    if (_disposed || busy || completed) { return; }
    dirty = true; _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 300), _persist);
  }
  String? _validate(TrainingSetInput set) {
    final text = set.weight.text.trim().replaceAll(',', '.');
    final weight = double.tryParse(text);
    final reps = int.tryParse(set.reps.text.trim());
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) || weight == null || weight < 0 || weight > 1000) {
      return 'Informe uma carga de 0 a 1000 kg, com até duas casas decimais.';
    }
    if (reps == null || reps < 1 || reps > 100) { return 'Informe de 1 a 100 repetições.'; }
    return null;
  }
  Map<String, dynamic>? _body() {
    if (note.text.trim().length > 1000) { errorMessage = 'A observação pode ter até 1000 caracteres.'; return null; }
    final performed = <Map<String, dynamic>>[];
    for (final entry in rows.entries) {
      final sets = <Map<String, dynamic>>[];
      for (final set in entry.value.where((s) => s.done)) {
        final error = _validate(set);
        if (error != null) { errorMessage = error; return null; }
        sets.add({'number': set.number, 'weightKg': double.parse(set.weight.text.trim().replaceAll(',', '.')),
          'reps': int.parse(set.reps.text.trim())});
      }
      if (sets.isNotEmpty) { performed.add({'workoutExerciseId': entry.key, 'sets': sets}); }
    }
    return {'performedExercises': performed, 'note': note.text.trim().isEmpty ? null : note.text.trim()};
  }
  Future<bool> _sync() async {
    final body = _body(); if (body == null) { return false; }
    await _persist();
    if (_disposed) { return false; }
    final result = await server.save(id, body);
    if (_disposed) { return false; }
    switch (result) {
      case Ok(value: final value): data = value; dirty = false; await _persist(); return true;
      case Failure(error: final e): _error(e); return false;
    }
  }
  Future<void> toggle(TrainingSetInput set, bool value, int rest) async {
    if (busy || _disposed || completed) { return; }
    errorMessage = null;
    if (value) { final error = _validate(set); if (error != null) { errorMessage = error; notifyListeners(); return; } }
    set.done = value; dirty = true;
    if (value && rest > 0) { _restDuration = rest; _restEnd = DateTime.now().toUtc().add(Duration(seconds: rest)); }
    busy = true; notifyListeners();
    try { await _sync(); } finally { if (!_disposed) { busy = false; notifyListeners(); } }
  }
  void restartRest() {
    if (busy || completed || _disposed) { return; }
    _restEnd = DateTime.now().toUtc().add(Duration(seconds: _restDuration)); _persist(); notifyListeners();
  }
  void skipRest() { _restEnd = null; _persist(); notifyListeners(); }
  Future<void> saveProgress() async {
    if (busy || _disposed || data == null || completed) { return; }
    busy = true; errorMessage = null; notifyListeners();
    try { await _sync(); } finally { if (!_disposed) { busy = false; notifyListeners(); } }
  }
  Future<void> _clearDraft() async {
    _draftTimer?.cancel(); await _writes;
    try { final prefs = await SharedPreferences.getInstance(); if (_draftKey != null) { await prefs.remove(_draftKey!); } }
    catch (_) { /* A sessão encerrada no servidor nunca é restaurada como ativa. */ }
  }
  Future<void> finish() async {
    if (busy || _disposed || completed || data == null) { return; }
    if (checked == 0) { errorMessage = 'Marque ao menos uma série feita antes de finalizar.'; notifyListeners(); return; }
    busy = true; errorMessage = null; notifyListeners();
    try {
      if (await _sync() && !_disposed) {
        final result = await server.complete(id);
        if (_disposed) { return; }
        switch (result) {
          case Ok(value: final value): data = value;
          case Failure(error: final e): _error(e);
        }
      }
      if (_disposed) { return; }
      // Confere o estado quando a resposta de conclusão se perde na conexão.
      if (!completed && errorMessage != null) {
        final current = await server.get(id);
        if (_disposed) { return; }
        if (current case Ok(value: final value)) {
          if (value['status'] == 'completed') { data = value; }
        }
      }
      if (completed) { errorMessage = null; _restEnd = null; dirty = false; _ticker?.cancel(); await _clearDraft(); }
    } finally { if (!_disposed) { busy = false; notifyListeners(); } }
  }
  Future<void> cancel(BuildContext context) async {
    if (busy || _disposed || completed || data == null) { return; }
    busy = true; errorMessage = null; notifyListeners();
    try {
      final result = await server.cancel(id);
      if (_disposed) { return; }
      switch (result) {
        case Ok():
          data!['status'] = 'cancelled'; _ticker?.cancel(); await _clearDraft();
          if (!_disposed && context.mounted) { coordinator.close(context); }
        case Failure(error: final e): _error(e);
      }
    } finally { if (!_disposed) { busy = false; notifyListeners(); } }
  }
  Future<void> leave(BuildContext context) async {
    if (busy || _disposed) { return; }
    await _persist();
    if (!_disposed && context.mounted) { coordinator.close(context); }
  }
  void showDetails(bool value) { details = value; notifyListeners(); }
  @override
  void dispose() {
    _draftTimer?.cancel(); _ticker?.cancel(); _persist(); _disposed = true;
    for (final list in rows.values) { for (final set in list) { set.dispose(); } }
    note.dispose(); server.dispose(); super.dispose();
  }
}
