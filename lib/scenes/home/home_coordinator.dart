import 'package:flutter/material.dart';

import '../workout_editor/workout_editor_factory.dart';
import '../workout_session/workout_session_factory.dart';

abstract interface class HomeCoordinator {
  Future<void> navigateToProfile(BuildContext context);

  Future<void> workouts(BuildContext context);

  Future<void> history(BuildContext context);

  Future<void> edit(BuildContext context);

  Future<void> start(BuildContext context, String id);

  void navigateToLogin(BuildContext context);
}

class DefaultHomeCoordinator implements HomeCoordinator {
  const DefaultHomeCoordinator();

  @override
  Future<void> navigateToProfile(BuildContext context) async {
    await Navigator.of(context).pushNamed('/profile');
  }

  @override
  Future<void> workouts(BuildContext context) async {
    await Navigator.of(context).pushNamed('/workouts');
  }

  @override
  Future<void> history(BuildContext context) async {
    await Navigator.of(context).pushNamed('/history');
  }

  @override
  Future<void> edit(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutEditorFactory.make(),
      ),
    );
  }

  @override
  Future<void> start(BuildContext context, String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionFactory.make(
          workoutId: id,
        ),
      ),
    );
  }

  @override
  void navigateToLogin(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/',
          (route) => false,
    );
  }
}