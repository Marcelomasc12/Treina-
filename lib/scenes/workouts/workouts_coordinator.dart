import 'package:flutter/material.dart';

import '../workout_editor/workout_editor_factory.dart';
import '../workout_session/workout_session_factory.dart';

abstract interface class WorkoutsCoordinator {
  Future<void> edit(BuildContext context, {String? workoutId});

  Future<void> start(BuildContext context, String workoutId);

  void home(BuildContext context);

  void history(BuildContext context);

  void login(BuildContext context);
}

class DefaultWorkoutsCoordinator implements WorkoutsCoordinator {
  const DefaultWorkoutsCoordinator();

  @override
  Future<void> edit(
      BuildContext context, {
        String? workoutId,
      }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutEditorFactory.make(
          workoutId: workoutId,
        ),
      ),
    );
  }

  @override
  Future<void> start(
      BuildContext context,
      String workoutId,
      ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionFactory.make(
          workoutId: workoutId,
        ),
      ),
    );
  }

  @override
  void home(BuildContext context) {
    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.popUntil(
            (route) => route.settings.name == '/home' || route.isFirst,
      );
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  @override
  void history(BuildContext context) {
    Navigator.of(context).pushReplacementNamed('/history');
  }

  @override
  void login(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/',
          (route) => false,
    );
  }
}