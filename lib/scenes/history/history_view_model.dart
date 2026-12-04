import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import 'package:treinae_core/models/training.dart';
import 'history_coordinator.dart';
import 'history_server.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({required this.server, required this.coordinator});
  final HistoryServer server;
  final HistoryCoordinator coordinator;
  bool _disposed = false;
  bool isLoading = false;
  bool sessionExpired = false;
  String? errorMessage;
  String? openingId;
  String? selectedWorkoutId;
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  List<Map<String, dynamic>> _sessions = [];
  Map<String, String> workoutOptions = {};

  static const monthNames = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio',
    'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];

  static String monthLabel(DateTime date) => '${monthNames[date.month - 1]} de ${date.year}';
  static String monthKey(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}';

  List<DateTime> get months {
    final now = DateTime.now();
    DateTime first = DateTime(now.year, now.month - 11);
    DateTime last = DateTime(now.year, now.month);
    for (final session in _sessions) {
      final date = trainingDate(DateTime.parse(session['startedAt'] as String));
      final month = DateTime(date.year, date.month);
      if (month.isBefore(first)) { first = month; }
      if (month.isAfter(last)) { last = month; }
    }
    return [for (var date = last; !date.isBefore(first); date = DateTime(date.year, date.month - 1)) date];
  }

  List<Map<String, dynamic>> get sessions {
    final filtered = _sessions.where((session) {
      final date = trainingDate(DateTime.parse(session['startedAt'] as String));
      return date.year == selectedMonth.year && date.month == selectedMonth.month &&
          (selectedWorkoutId == null || session['workoutId'] == selectedWorkoutId);
    }).toList();
    filtered.sort((a, b) => DateTime.parse(b['startedAt'] as String)
        .compareTo(DateTime.parse(a['startedAt'] as String)));
    return filtered;
  }

  String dayLabel(DateTime date) {
    if (sameTrainingDay(date, DateTime.now())) { return 'HOJE'; }
    const weekdays = ['SEGUNDA-FEIRA', 'TERÇA-FEIRA', 'QUARTA-FEIRA',
      'QUINTA-FEIRA', 'SEXTA-FEIRA', 'SÁBADO', 'DOMINGO'];
    return weekdays[trainingDate(date).weekday - 1];
  }

  String dateLabel(DateTime value) {
    final date = trainingDate(value);
    const shortMonths = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun',
      'jul', 'ago', 'set', 'out', 'nov', 'dez'];
    return '${date.day} de ${shortMonths[date.month - 1]} de ${date.year}';
  }

  String subtitle(Map<String, dynamic> session) {
    final date = trainingDate(DateTime.parse(session['startedAt'] as String));
    final time = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    final minutes = ((session['durationSeconds'] as num?)?.toInt() ?? 0) ~/ 60;
    final count = (session['performedExerciseCount'] as num?)?.toInt() ?? 0;
    return '$time · $minutes min · $count ${count == 1 ? 'exercício' : 'exercícios'}';
  }

  void selectMonth(String? key) {
    if (key == null) { return; }
    selectedMonth = DateTime.parse('$key-01');
    notifyListeners();
  }

  void selectWorkout(String? id) {
    selectedWorkoutId = id;
    notifyListeners();
  }

  Future<void> load() async {
    if (_disposed || isLoading) { return; }
    isLoading = true;
    errorMessage = null;
    sessionExpired = false;
    notifyListeners();
    try {
      final result = await server.load();
      if (_disposed) { return; }
      switch (result) {
        case Ok(value: final data):
          _sessions = data.sessions;
          workoutOptions = {
            for (final session in data.sessions)
              session['workoutId'] as String: session['workoutName'] as String,
            for (final workout in data.workouts)
              workout['id'] as String: workout['name'] as String,
          };
          if (!workoutOptions.containsKey(selectedWorkoutId)) { selectedWorkoutId = null; }
        case Failure(error: final error):
          errorMessage = error.message;
          sessionExpired = error.code == 'unauthorized' || error.code == 'token_expired';
      }
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<String?> open(BuildContext context, String id) async {
    if (_disposed || openingId != null) { return null; }
    openingId = id;
    notifyListeners();
    try {
      final result = await server.detail(id);
      if (_disposed || !context.mounted) { return null; }
      switch (result) {
        case Ok(value: final session):
          await coordinator.details(context, session);
          return null;
        case Failure(error: final error):
          if (error.code == 'unauthorized' || error.code == 'token_expired') {
            coordinator.login(context);
          }
          return error.message;
      }
    } finally {
      if (!_disposed) {
        openingId = null;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    server.dispose();
    super.dispose();
  }
}
