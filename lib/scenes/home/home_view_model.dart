import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import 'home_coordinator.dart';
import 'home_server.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this.server,
    required this.coordinator,
  });

  final HomeServer server;
  final HomeCoordinator coordinator;

  HomeData? _data;
  HomeData? get data => _data;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _disposed = false;

  bool _sessionExpired = false;
  bool get sessionExpired => _sessionExpired;

  String? _error;
  String? get errorMessage => _error;

  DateTime selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  static const monthNames = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  String get monthLabel =>
      '${monthNames[selectedMonth.month - 1]} de ${selectedMonth.year}';

  String get monthKey =>
      '${selectedMonth.year}-'
          '${selectedMonth.month.toString().padLeft(2, '0')}';

  String get firstName {
    final name = _data?.user.name.trim();

    if (name == null || name.isEmpty) {
      return 'atleta';
    }

    return name.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final words = _data?.user.name.trim().split(RegExp(r'\s+')) ?? [];

    if (words.isEmpty || words.first.isEmpty) {
      return 'T';
    }

    final first = words.first.substring(0, 1);
    final last = words.length > 1 ? words.last.substring(0, 1) : '';

    return '$first$last'.toUpperCase();
  }

  int get completed =>
      (_data?.summary['completedWorkouts'] as num?)?.toInt() ?? 0;

  int get goal => (_data?.summary['monthlyGoal'] as num?)?.toInt() ?? 16;

  double get percent =>
      (_data?.summary['goalProgressPercent'] as num?)?.toDouble() ?? 0;

  double get progress => (percent / 100).clamp(0.0, 1.0).toDouble();

  String get timeLabel {
    final seconds =
        (_data?.summary['totalDurationSeconds'] as num?)?.toInt() ?? 0;

    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;

    if (hours == 0) {
      return '$minutes min';
    }

    if (minutes == 0) {
      return '$hours h';
    }

    return '$hours h $minutes min';
  }

  Map<String, dynamic>? get lastSession {
    final value = _data?.summary['lastSession'];

    return value is Map<String, dynamic> ? value : null;
  }

  String get lastSubtitle {
    final last = lastSession;

    if (last == null) {
      return '';
    }

    final date = DateTime.parse(last['startedAt'] as String)
        .toUtc()
        .subtract(const Duration(hours: 3));

    final duration = (last['durationSeconds'] as num).toInt() ~/ 60;

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year} · $duration min';
  }

  Future<void> load() async {
    if (_disposed || _isLoading) {
      return;
    }

    _isLoading = true;
    _error = null;
    _sessionExpired = false;
    notifyListeners();

    try {
      final result = await server.fetchHome(monthKey);

      if (_disposed) {
        return;
      }

      switch (result) {
        case Ok(value: final data):
          _data = data;

        case Failure(error: final error):
          _data = null;
          _error = error.message;
          _sessionExpired =
              error.code == 'unauthorized' || error.code == 'token_expired';
      }
    } catch (_) {
      if (!_disposed) {
        _data = null;
        _error = 'Não foi possível carregar os dados. Tente novamente.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> selectMonth(DateTime month) async {
    if (_isLoading || _disposed) {
      return;
    }

    selectedMonth = DateTime(month.year, month.month);
    _data = null;

    await load();
  }

  Future<void> openProfile(BuildContext context) async {
    await coordinator.navigateToProfile(context);

    if (!_disposed && context.mounted) {
      await load();
    }
  }

  Future<void> openWorkouts(BuildContext context) async {
    await coordinator.workouts(context);

    if (!_disposed && context.mounted) {
      await load();
    }
  }

  Future<void> openHistory(BuildContext context) async {
    await coordinator.history(context);

    if (!_disposed && context.mounted) {
      await load();
    }
  }

  Future<void> train(BuildContext context) async {
    final suggested = _data?.suggestedWorkout;

    if (suggested == null) {
      await coordinator.edit(context);
    } else {
      await coordinator.start(context, suggested['id'] as String);
    }

    if (!_disposed && context.mounted) {
      await load();
    }
  }

  void login(BuildContext context) {
    coordinator.navigateToLogin(context);
  }

  @override
  void dispose() {
    _disposed = true;
    server.dispose();
    super.dispose();
  }
}