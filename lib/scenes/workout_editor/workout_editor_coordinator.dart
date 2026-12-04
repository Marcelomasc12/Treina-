import 'package:flutter/material.dart';
abstract interface class WorkoutEditorCoordinator {
  void close(BuildContext context);
  void login(BuildContext context);
}
class DefaultWorkoutEditorCoordinator implements WorkoutEditorCoordinator {
  const DefaultWorkoutEditorCoordinator();
  @override
  void close(BuildContext context) => Navigator.of(context).pop();
  @override
  void login(BuildContext context) => Navigator.of(context).pushNamedAndRemoveUntil('/', (r) => false);
}
