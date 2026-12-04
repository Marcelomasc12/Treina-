import 'package:flutter/material.dart';
import 'widgets/history_session_details.dart';

abstract interface class HistoryCoordinator {
  Future<void> details(BuildContext context, Map<String, dynamic> session);
  void home(BuildContext context);
  void workouts(BuildContext context);
  void login(BuildContext context);
}

class DefaultHistoryCoordinator implements HistoryCoordinator {
  const DefaultHistoryCoordinator();

  @override
  Future<void> details(BuildContext context, Map<String, dynamic> session) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => HistorySessionDetails(session: session),
    ));
  }

  @override
  void home(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.settings.name == '/home' || route.isFirst);
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  @override
  void workouts(BuildContext context) {
    Navigator.of(context).pushReplacementNamed('/workouts');
  }

  @override
  void login(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }
}
