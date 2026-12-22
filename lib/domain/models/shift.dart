// P-3.2
import 'enums.dart';

class Shift {
  Shift({
    required this.id,
    required this.teamId,
    required this.name,
    required this.ownerId,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    Iterable<String> openIncidentIds = const [],
  }) : openIncidentIds = List.unmodifiable(openIncidentIds);

  final String id;
  final String teamId;
  final String name;

  /// IK-02: vardiyanın tek nöbetçisi.
  final String ownerId;
  final DateTime startsAt;
  final DateTime endsAt;
  final ShiftStatus status;
  final List<String> openIncidentIds;

  Shift copyWith({
    String? ownerId,
    ShiftStatus? status,
    Iterable<String>? openIncidentIds,
  }) {
    return Shift(
      id: id,
      teamId: teamId,
      name: name,
      ownerId: ownerId ?? this.ownerId,
      startsAt: startsAt,
      endsAt: endsAt,
      status: status ?? this.status,
      openIncidentIds: openIncidentIds ?? this.openIncidentIds,
    );
  }
}
