import 'dart:async';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import 'package:treinae_core/models/training.dart';
import 'workouts_server.dart';
import 'workouts_coordinator.dart';

class WorkoutsViewModel extends ChangeNotifier {
  WorkoutsViewModel({required this.server, required this.coordinator}) {
    _dayTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_disposed) { notifyListeners(); }
    });
  }
  Timer? _dayTicker;
  final WorkoutsServer server;
  final WorkoutsCoordinator coordinator;
  bool _disposed = false;
  bool isLoading = false;
  String? errorMessage;
  bool expired = false;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _completed = [];
  Map<String, dynamic>? active;
  Workout? selected;
  String query = '';
  List<Map<String, dynamic>> get items => _items.where((item) =>
    '${item['name']} ${item['description'] ?? ''}'.toLowerCase().contains(query.toLowerCase())).toList();
  void search(String value) { query = value; notifyListeners(); }
  bool doneToday(String id) => _completed.any((s) => s['workoutId'] == id &&
    s['endedAt'] is String && sameTrainingDay(DateTime.parse(s['endedAt'] as String), DateTime.now()));
  void _error(AppError error) {
    errorMessage = error.message;
    expired = error.code == 'unauthorized' || error.code == 'token_expired';
  }
  Future<void> load() async {
    if (_disposed || isLoading) { return; }
    isLoading = true; errorMessage = null; expired = false; notifyListeners();
    try {
      final results = await Future.wait([
        server.list('/workouts'), server.list('/sessions?status=completed'),
        server.list('/sessions?status=in_progress'),
      ]);
      if (_disposed) { return; }
      for (final result in results) {
        if (result case Failure(error: final error)) { _error(error); return; }
      }
      _items = (results[0] as Ok<List<Map<String, dynamic>>>).value;
      _completed = (results[1] as Ok<List<Map<String, dynamic>>>).value;
      final inProgress = (results[2] as Ok<List<Map<String, dynamic>>>).value;
      active = inProgress.isEmpty ? null : inProgress.first;
      if (selected != null) {
        final result = await server.detail('/workouts/${Uri.encodeComponent(selected!.id)}');
        if (_disposed) { return; }
        switch (result) {
          case Ok(value: final data): selected = Workout.fromJson(data);
          case Failure(error: final error): selected = null; _error(error);
        }
      }
    } catch (_) { if (!_disposed) { errorMessage = 'Não foi possível carregar as fichas.'; } }
    finally { if (!_disposed) { isLoading = false; notifyListeners(); } }
  }
  Future<void> open(String id) async {
    if (_disposed || isLoading) { return; }
    isLoading = true; errorMessage = null; notifyListeners();
    try {
      final result = await server.detail('/workouts/${Uri.encodeComponent(id)}');
      if (_disposed) { return; }
      switch (result) {
        case Ok(value: final data): selected = Workout.fromJson(data);
        case Failure(error: final error): _error(error);
      }
    } catch (_) { if (!_disposed) { errorMessage = 'Não foi possível abrir a ficha.'; } }
    finally { if (!_disposed) { isLoading = false; notifyListeners(); } }
  }
  void closeDetail() { selected = null; errorMessage = null; notifyListeners(); }
  Future<void> edit(BuildContext context, {String? id}) async {
    await coordinator.edit(context, workoutId: id);
    if (!_disposed && context.mounted) { await load(); }
  }
  Future<void> start(BuildContext context, String id) async {
    await coordinator.start(context, id);
    if (!_disposed && context.mounted) { await load(); }
  }
  Future<void> remove(String id) async {
    if (_disposed || isLoading) { return; }
    isLoading = true; errorMessage = null; notifyListeners();
    final result = await server.remove(id);
    if (_disposed) { return; }
    isLoading = false;
    switch (result) {
      case Ok():
        if (selected?.id == id) { selected = null; }
        await load();
      case Failure(error: final error): _error(error); notifyListeners();
    }
  }
  @override
  void dispose() { _dayTicker?.cancel(); _disposed = true; server.dispose(); super.dispose(); }
}
