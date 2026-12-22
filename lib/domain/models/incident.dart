// P-3.2 – Devrin gerektirdiği alanlar. Kalanlar olay kümesinde eklenecek.
import 'enums.dart';
import 'handover_note.dart';

class Incident {
  const Incident({
    required this.id,
    required this.teamId,
    required this.title,
    required this.severity,
    required this.status,
    required this.ownerId,
    this.note = HandoverNote.empty,
  });

  final String id;
  final String teamId;
  final String title;
  final Severity severity;
  final IncidentStatus status;

  /// IK-03: açık olayın her an tek sorumlusu vardır.
  final String ownerId;

  /// Canlı devir notu.
  final HandoverNote note;
}
