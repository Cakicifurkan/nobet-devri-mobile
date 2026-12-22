// P-4.5 – Rapor hesapları (FR-81, FR-82)
import '../models/enums.dart';
import '../models/handover.dart';
import '../models/handover_item.dart';
import '../models/incident.dart';

class ReportSummary {
  const ReportSummary({
    required this.bySeverity,
    required this.byStatus,
    required this.averageClosing,
    required this.rejectionRate,
    required this.averageHandover,
  });

  final Map<Severity, int> bySeverity;
  final Map<IncidentStatus, int> byStatus;

  /// SD-26: hesaplanacak kayıt yoksa null; ekranda "—" görünür.
  final Duration? averageClosing;

  /// Gelen nöbetçinin en az bir kez reddettiği kalemlerin oranı (0-1).
  final double? rejectionRate;

  /// Gönderme ile tamamlama arasındaki ortalama süre.
  final Duration? averageHandover;

  int get total => bySeverity.values.fold(0, (a, b) => a + b);
}

abstract final class ReportPolicy {
  static ReportSummary summarize({
    required Iterable<Incident> incidents,
    required Iterable<Handover> handovers,
    required Iterable<HandoverItem> items,
  }) {
    final answered = items.where((i) =>
        i.rejectedBy != null || i.status == HandoverItemStatus.accepted);
    final rejected = answered.where((i) => i.rejectedBy != null);
    return ReportSummary(
      bySeverity: {
        for (final s in Severity.values)
          s: incidents.where((i) => i.severity == s).length,
      },
      byStatus: {
        for (final s in IncidentStatus.values)
          s: incidents.where((i) => i.status == s).length,
      },
      averageClosing: _average([
        for (final i in incidents)
          if (i.status == IncidentStatus.closed &&
              i.openedAt != null &&
              i.closedAt != null)
            i.closedAt!.difference(i.openedAt!),
      ]),
      rejectionRate:
          answered.isEmpty ? null : rejected.length / answered.length,
      averageHandover: _average([
        for (final h in handovers)
          if (h.status == HandoverStatus.completed &&
              h.submittedAt != null &&
              h.completedAt != null)
            h.completedAt!.difference(h.submittedAt!),
      ]),
    );
  }

  static Duration? _average(List<Duration> values) {
    if (values.isEmpty) return null;
    final total = values.fold(Duration.zero, (a, b) => a + b);
    return total ~/ values.length;
  }
}
