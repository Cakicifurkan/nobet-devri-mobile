// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../policies/report_policy.dart';

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watchMine(String uid, {required int limit});
  Future<void> markRead(String id);
  Future<void> delete(String id);
}

class AuditFilter {
  const AuditFilter({this.actorId, this.action, this.from, this.to});

  final String? actorId;
  final AuditAction? action;
  final DateTime? from;
  final DateTime? to;
}

abstract interface class ReportRepository {
  Stream<List<AuditLog>> watchAudit(AuditFilter filter, {required int limit});

  /// FR-81, FR-82. [teamId] boşsa bütün ekipler.
  Future<ReportSummary> summarize(AppUser actor,
      {String? teamId, required DateTime from, required DateTime to});
}
