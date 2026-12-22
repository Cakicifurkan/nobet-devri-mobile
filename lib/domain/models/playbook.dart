// P-4.1
import 'enums.dart';

class Playbook {
  Playbook({
    required this.id,
    required this.name,
    required this.description,
    required Iterable<String> steps,
    this.archived = false,
    this.runCount = 0,
  }) : steps = List.unmodifiable(steps);

  final String id;
  final String name;
  final String description;
  final List<String> steps;
  final bool archived;
  final int runCount;
}

class RunStep {
  const RunStep({
    required this.text,
    this.state = StepState.todo,
    this.note = '',
    this.by,
    this.at,
  });

  final String text;
  final StepState state;
  final String note;
  final String? by;
  final DateTime? at;
}

class PlaybookRun {
  PlaybookRun({
    required this.id,
    required this.incidentId,
    required this.playbookId,
    required this.playbookName,
    required Iterable<RunStep> steps,
    required this.status,
    this.abortReason,
    this.startedAt,
  }) : steps = List.unmodifiable(steps);

  final String id;
  final String incidentId;
  final String playbookId;
  final String playbookName;
  final List<RunStep> steps;
  final RunStatus status;
  final String? abortReason;
  final DateTime? startedAt;

  int get finishedSteps => steps.where((s) => s.state != StepState.todo).length;

  PlaybookRun copyWith({
    Iterable<RunStep>? steps,
    RunStatus? status,
    String? abortReason,
  }) =>
      PlaybookRun(
        id: id,
        incidentId: incidentId,
        playbookId: playbookId,
        playbookName: playbookName,
        steps: steps ?? this.steps,
        status: status ?? this.status,
        abortReason: abortReason ?? this.abortReason,
        startedAt: startedAt,
      );
}
