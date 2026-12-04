import 'package:flutter/material.dart';
abstract interface class WorkoutSessionCoordinator {
  void close(BuildContext context);
  void home(BuildContext context);
  void login(BuildContext context);
}
class DefaultWorkoutSessionCoordinator implements WorkoutSessionCoordinator {
  const DefaultWorkoutSessionCoordinator();
  @override
  void close(BuildContext context) => Navigator.of(context).pop();
  @override
  void home(BuildContext context) => Navigator.of(context).popUntil((r) => r.settings.name == '/home' || r.isFirst);
  @override
  void login(BuildContext context) => Navigator.of(context).pushNamedAndRemoveUntil('/', (r) => false);
}
