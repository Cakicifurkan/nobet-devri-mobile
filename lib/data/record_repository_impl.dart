// P-6.6 – Bildirimler, denetim kaydı ve rapor
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/records.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/report_policy.dart';
import '../domain/repositories/record_repository.dart';
import '../domain/rule_violation.dart';
import 'mappers.dart';
import 'store.dart';

class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository(this._store);

  final Store _store;

  @override
  Stream<List<AppNotification>> watchMine(String uid, {required int limit}) =>
      _store.watchQuery(
          _store.db
              .collection(Col.notifications)
              .where('userId', isEqualTo: uid)
              .orderBy('createdAt', descending: true)
              .limit(limit),
          toNotification);

  @override
  Future<void> markRead(String id) => _store
      .run((tx) async => tx.update(Col.notifications, id, {'read': true}));

  @override
  Future<void> delete(String id) =>
      _store.run((tx) async => tx.delete(Col.notifications, id));
}

class FirestoreReportRepository implements ReportRepository {
  FirestoreReportRepository(this._store);

  final Store _store;

  /// Rapor tek seferde en çok bu kadar kayıt okur; günlük ücretsiz kota 50.000.
  static const maxRecords = 500;

  @override
  Stream<List<AuditLog>> watchAudit(AuditFilter filter, {required int limit}) {
    Query<Json> query = _store.db.collection(Col.audit);
    if (filter.actorId != null) {
      query = query.where('actorId', isEqualTo: filter.actorId);
    }
    if (filter.action != null) {
      query = query.where('action', isEqualTo: filter.action!.code);
    }
    query = _between(query, 'at', filter.from, filter.to);
    return _store.watchQuery(
        query.orderBy('at', descending: true).limit(limit), toAudit);
  }

  static Query<Json> _between(
      Query<Json> query, String field, DateTime? from, DateTime? to) {
    var result = query;
    if (from != null) {
      result = result.where(field,
          isGreaterThanOrEqualTo: Timestamp.fromDate(from));
    }
    if (to != null) {
      result = result.where(field, isLessThan: Timestamp.fromDate(to));
    }
    return result;
  }

  @override
  Future<ReportSummary> summarize(AppUser actor,
      {String? teamId, required DateTime from, required DateTime to}) async {
    if (actor.role == UserRole.analyst) {
      throw const RuleViolation('FR-81', 'Raporu görme yetkin yok.');
    }
    final scope = actor.isSenior ? actor.teamId : teamId;
    if (scope != null) AccessPolicy.requireTeam(actor, scope);
    Query<Json> of(String col, String field) {
      Query<Json> query = _store.db.collection(col);
      if (scope != null) query = query.where('teamId', isEqualTo: scope);
      return _between(query, field, from, to)
          .orderBy(field, descending: true)
          .limit(maxRecords);
    }

    final (incidents, handovers, items) = await (
      _store.fetch(of(Col.incidents, 'openedAt'), toIncident),
      _store.fetch(of(Col.handovers, 'createdAt'), toHandover),
      _store.fetch(of(Col.items, 'createdAt'), toItem),
    ).wait;
    return ReportPolicy.summarize(
        incidents: incidents, handovers: handovers, items: items);
  }
}
