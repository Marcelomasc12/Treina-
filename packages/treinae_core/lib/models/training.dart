/// Nomes dos grupos musculares exibidos nas telas.
const muscleLabels = <String, String>{
  'peito': 'Peito',
  'costas': 'Costas',
  'pernas': 'Pernas',
  'ombros': 'Ombros',
  'biceps': 'Bíceps',
  'triceps': 'Tríceps',
  'abdomen': 'Abdômen',
  'outros': 'Outros',
};

/// Converte a data para o horário de Brasília.
DateTime trainingDate(DateTime date) {
  return date.toUtc().subtract(const Duration(hours: 3));
}

/// Verifica se duas datas representam o mesmo dia em Brasília.
bool sameTrainingDay(DateTime first, DateTime second) {
  final a = trainingDate(first);
  final b = trainingDate(second);

  return a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;
}

/// Formata a data de uma sessão de treino.
String trainingDateLabel(DateTime value) {
  final date = trainingDate(value);

  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '$day/$month/${date.year} às $hour:$minute';
}

/// Formata uma duração em segundos como MM:SS ou HH:MM:SS.
String trainingClock(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;

  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final remainingSeconds = safe % 60;

  final minuteLabel = minutes.toString().padLeft(2, '0');
  final secondLabel = remainingSeconds.toString().padLeft(2, '0');

  final tail = '$minuteLabel:$secondLabel';

  if (hours > 0) {
    final hourLabel = hours.toString().padLeft(2, '0');
    return '$hourLabel:$tail';
  }

  return tail;
}

/// Exercício cadastrado em uma ficha de treino.
class WorkoutExercise {
  const WorkoutExercise({
    this.id,
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.note,
  });

  final String? id;
  final String name;
  final String muscleGroup;
  final int sets;
  final int reps;
  final int restSeconds;
  final String? note;

  factory WorkoutExercise.fromJson(Map<String, dynamic> json) {
    return WorkoutExercise(
      id: json['id'] as String?,
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String,
      sets: (json['sets'] as num).toInt(),
      reps: (json['reps'] as num).toInt(),
      restSeconds: (json['restSeconds'] as num).toInt(),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'muscleGroup': muscleGroup,
      'sets': sets,
      'reps': reps,
      'restSeconds': restSeconds,
      'note': note,
    };
  }
}

/// Ficha de treino com sua lista de exercícios.
class Workout {
  const Workout({
    required this.id,
    required this.name,
    this.description,
    required this.exercises,
  });

  final String id;
  final String name;
  final String? description;
  final List<WorkoutExercise> exercises;

  factory Workout.fromJson(Map<String, dynamic> json) {
    return Workout(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      exercises: (json['exercises'] as List)
          .map(
            (exercise) => WorkoutExercise.fromJson(
          Map<String, dynamic>.from(exercise as Map),
        ),
      )
          .toList(),
    );
  }
}