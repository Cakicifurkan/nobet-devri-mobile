// P-6.2 – Firestore'a tek kapı: işlem, zaman aşımı, hata çevirisi, ortak kayıtlar
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/failures.dart';
import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/evidence.dart';
import '../domain/rule_violation.dart';

typedef Json = Map<String, dynamic>;

abstract final class Col {
  static const users = 'users';
  static const roles = 'roles';
  static const teams = 'teams';
  static const shifts = 'shifts';
  static const handovers = 'handovers';
  static const items = 'handover_items';
  static const incidents = 'incidents';
  static const events = 'incident_events';
  static const evidence = 'evidence';
  static const custody = 'custody_events';
  static const assets = 'assets';
  static const indicators = 'indicators';
  static const playbooks = 'playbooks';
  static const runs = 'playbook_runs';
  static const escalations = 'escalations';
  static const notifications = 'notifications';
  static const audit = 'audit_logs';
}

/// Kayıt zamanı her zaman sunucudan alınır (SD-17).
final serverNow = FieldValue.serverTimestamp();

class Store {
  Store(this.db);

  final FirebaseFirestore db;
  static const timeout = Duration(seconds: 10);

  DocumentReference<Json> ref(String col, String id) =>
      db.collection(col).doc(id);
  String newId(String col) => db.collection(col).doc().id;

  /// Birbirine bağlı okuma ve yazmaları tek işlemde yapar. Kurallar, işlem
  /// içinde okunan güncel durumla denetlenir (SD-11).
  Future<T> run<T>(Future<T> Function(Tx tx) action) async {
    Object? violation;
    try {
      return await db.runTransaction((raw) async {
        try {
          violation = null;
          return await action(Tx(this, raw));
        } on RuleViolation catch (e) {
          violation = e;
          rethrow;
        } on Failure catch (e) {
          violation = e;
          rethrow;
        }
      }, timeout: timeout, maxAttempts: 3).timeout(
          timeout + const Duration(seconds: 2));
    } catch (error) {
      // Platform katmanı kendi hatamızı sarabilir; asıl hatayı geri ver.
      throw violation ?? translate(error);
    }
  }

  static Object translate(Object error) {
    if (error is RuleViolation || error is Failure) return error;
    if (error is TimeoutException) return const TimeoutFailure();
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => const PermissionFailure(),
        'unavailable' => const OfflineFailure(),
        'deadline-exceeded' => const TimeoutFailure(),
        'not-found' => const NotFoundFailure(),
        _ => const UnknownFailure(),
      };
    }
    return const UnknownFailure();
  }

  /// Dinlenen sorguların hatalarını da aynı dile çevirir.
  static Stream<T> guard<T>(Stream<T> source) => source.transform(
        StreamTransformer.fromHandlers(
          handleError: (error, stack, sink) =>
              sink.addError(translate(error), stack),
        ),
      );

  Stream<List<T>> watchQuery<T>(
          Query<Json> query, T Function(String id, Json data) map) =>
      guard(query.snapshots().map(
          (s) => [for (final d in s.docs) map(d.id, d.data())]));

  Stream<T?> watchDoc<T>(
          String col, String id, T Function(String id, Json data) map) =>
      guard(ref(col, id).snapshots().map((d) {
        final data = d.data();
        return data == null ? null : map(d.id, data);
      }));

  Future<List<T>> fetch<T>(
      Query<Json> query, T Function(String id, Json data) map) async {
    try {
      final result = await query.get().timeout(timeout);
      return [for (final d in result.docs) map(d.id, d.data())];
    } catch (error) {
      throw translate(error);
    }
  }
}

/// Tek bir Firestore işlemi. Önce bütün okumalar, sonra yazmalar yapılır.
class Tx {
  Tx(this._store, this._raw);

  final Store _store;
  final Transaction _raw;

  Future<T> read<T>(
      String col, String id, T Function(String id, Json data) map) async {
    final data = (await _raw.get(_store.ref(col, id))).data();
    if (data == null) throw const NotFoundFailure();
    return map(id, data);
  }

  void create(String col, String id, Json data) =>
      _raw.set(_store.ref(col, id), data);
  void update(String col, String id, Json data) =>
      _raw.update(_store.ref(col, id), data);
  void delete(String col, String id) => _raw.delete(_store.ref(col, id));

  /// IK-25: kaydın kimliği, değişen belgede `lastAuditId` olarak durur.
  String audit(
    AppUser actor,
    AuditAction action, {
    required String targetType,
    required String targetId,
    required String? teamId,
    String reason = '',
  }) {
    final id = _store.newId(Col.audit);
    create(Col.audit, id, {
      'actorId': actor.uid,
      'action': action.code,
      'targetType': targetType,
      'targetId': targetId,
      'teamId': teamId,
      'reason': reason.trim(),
      'at': serverNow,
    });
    return id;
  }

  void event(
    AppUser actor,
    IncidentEventType type, {
    required String incidentId,
    required String teamId,
    String text = '',
    String? from,
    String? to,
  }) {
    create(Col.events, _store.newId(Col.events), {
      'incidentId': incidentId,
      'teamId': teamId,
      'type': type.code,
      'text': text.trim(),
      'fromValue': from,
      'toValue': to,
      'actorId': actor.uid,
      'at': serverNow,
    });
  }

  /// [id] verilirse halka, işlemin denetim kaydıyla aynı kimliği taşır (IK-21).
  void custody(CustodyEvent link,
      {String? id, required String incidentId, required String teamId}) {
    create(Col.custody, id ?? _store.newId(Col.custody), {
      'incidentId': incidentId,
      'teamId': teamId,
      'type': link.type.code,
      'evidenceId': link.evidenceId,
      'fromUserId': link.fromUserId,
      'toUserId': link.toUserId,
      'reason': link.reason,
      'actorId': link.actorId,
      'at': serverNow,
    });
  }

  void notify(
    AppUser actor,
    Iterable<String> recipients,
    NotificationType type, {
    required String title,
    required String route,
  }) {
    for (final uid in recipients.toSet()..remove(actor.uid)) {
      create(Col.notifications, _store.newId(Col.notifications), {
        'userId': uid,
        'type': type.code,
        'title': title.length > 120 ? '${title.substring(0, 117)}...' : title,
        'route': route,
        'actorId': actor.uid,
        'read': false,
        'createdAt': serverNow,
      });
    }
  }
}
