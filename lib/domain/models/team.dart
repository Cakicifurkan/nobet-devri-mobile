// P-4.1
class Team {
  const Team({
    required this.id,
    required this.name,
    this.archived = false,
    this.currentShiftId,
  });

  final String id;
  final String name;
  final bool archived;

  /// IK-01: yürürlükteki tek vardiya.
  final String? currentShiftId;
}
