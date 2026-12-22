// P-3.2, P-4.1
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
    this.handoverId,
    this.incomingHandoverId,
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

  /// Bu vardiyadan çıkan son devir.
  final String? handoverId;

  /// Bu vardiyaya yapılmakta olan devir; doluyken plan değişmez.
  final String? incomingHandoverId;

  bool get isCurrent =>
      status == ShiftStatus.active || status == ShiftStatus.handingOver;

  /// Aynı planın başka bir güne taşınmış hâli.
  Shift onDates(DateTime from, DateTime to) => Shift(
        id: id,
        teamId: teamId,
        name: name,
        ownerId: ownerId,
        startsAt: from,
        endsAt: to,
        status: status,
      );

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
      handoverId: handoverId,
      incomingHandoverId: incomingHandoverId,
    );
  }
}
