// P-6.4 – Vardiyalar
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/shift.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/shift_policy.dart';
import '../domain/repositories/shift_repository.dart';
import 'mappers.dart';
import 'store.dart';

class FirestoreShiftRepository implements ShiftRepository {
  FirestoreShiftRepository(this._store);

  final Store _store;
  CollectionReference<Json> get _shifts => _store.db.collection(Col.shifts);

  @override
  Stream<List<Shift>> watchShifts(
      {String? teamId,
      ShiftStatus? status,
      DateTime? from,
      DateTime? before,
      bool past = false,
      required int limit}) {
    Query<Json> query = _shifts;
    if (teamId != null) query = query.where('teamId', isEqualTo: teamId);
    if (status != null) {
      query = query.where('status', isEqualTo: status.code);
    }
    if (from != null) {
      query = query.where('startsAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(from));
    }
    if (before != null) {
      query = query.where('startsAt', isLessThan: Timestamp.fromDate(before));
    }
    return _store.watchQuery(
        query.orderBy('startsAt', descending: past).limit(limit), toShift);
  }

  @override
  Stream<Shift?> watchShift(String id) =>
      _store.watchDoc(Col.shifts, id, toShift);

  @override
  Stream<Shift?> watchCurrent(String teamId) => _store
      .watchQuery(
          _shifts.where('teamId', isEqualTo: teamId).where('status', whereIn: [
            ShiftStatus.active.code,
            ShiftStatus.handingOver.code,
          ]),
          toShift)
      .map((list) => list.firstOrNull);

  @override
  Stream<List<Shift>> watchUpcoming(String teamId) =>
      _store.watchQuery(upcoming(_store, teamId), toShift);

  /// Vardiya en çok 24 saat sürer; daha önce başlamış planın süresi geçmiştir.
  static Query<Json> upcoming(Store store, String teamId) =>
      _plannedFrom(store, teamId,
              DateTime.now().subtract(ShiftPolicy.maxDuration))
          .limit(10);

  static Query<Json> _plannedFrom(Store store, String teamId, DateTime from) =>
      store.db
          .collection(Col.shifts)
          .where('teamId', isEqualTo: teamId)
          .where('status', isEqualTo: ShiftStatus.planned.code)
          .where('startsAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .orderBy('startsAt');

  @override
  Future<List<Shift>> following(Shift shift) async {
    final planned = await _store.fetch(
        _plannedFrom(_store, shift.teamId, shift.startsAt), toShift);
    return [
      for (final s in planned)
        if (s.ownerId == shift.ownerId &&
            s.name == shift.name &&
            s.incomingHandoverId == null)
          s,
    ];
  }

  @override
  Future<void> plan(AppUser actor, List<Shift> plans) =>
      _savePlan(actor, plans, (tx) {
        for (final plan in plans) {
          tx.create(Col.shifts, _store.newId(Col.shifts), {
            'teamId': plan.teamId,
            ..._planFields(plan),
            'status': ShiftStatus.planned.code,
            'openIncidentIds': <String>[],
            'handoverId': null,
            'incomingHandoverId': null,
            'activatedAt': null,
            'closedAt': null,
          });
        }
        final name = plans.first.name.trim();
        tx.notify(
            actor, [plans.first.ownerId], NotificationType.shiftAssigned,
            title: plans.length == 1
                ? 'Vardiyan planlandı: $name'
                : '${plans.length} vardiyan planlandı: $name',
            route: Screens.shifts);
      });

  @override
  Future<void> edit(AppUser actor, Shift plan) =>
      _savePlan(actor, [plan], (tx) {
        tx
          ..update(Col.shifts, plan.id, _planFields(plan))
          ..notify(actor, [plan.ownerId], NotificationType.shiftAssigned,
              title: 'Vardiyan planlandı: ${plan.name.trim()}',
              route: Screens.shift(plan.id));
      }, editing: true);

  /// Seride ekip ve nöbetçi aynıdır; yalnızca günler değişir.
  Future<void> _savePlan(
      AppUser actor, List<Shift> plans, void Function(Tx) write,
      {bool editing = false}) async {
    final plan = plans.first;
    // Çakışma denetimi sorgu gerektirir; kurallar bunu yapamaz (docs/06, 6).
    final others = await _store.fetch(
        _shifts.where('ownerId', isEqualTo: plan.ownerId), toShift);
    await _store.run((tx) async {
      final team = await tx.read(Col.teams, plan.teamId, toTeam);
      final owner = await tx.read(Col.users, plan.ownerId, toUser);
      if (editing) {
        final current = await tx.read(Col.shifts, plan.id, toShift);
        ShiftPolicy.checkEditable(actor: actor, shift: current);
      }
      for (final each in plans) {
        ShiftPolicy.checkPlan(
          actor: actor,
          team: team,
          plan: each,
          owner: owner,
          othersOfOwner: others,
        );
      }
      write(tx);
    });
  }

  static Json _planFields(Shift plan) => {
        'name': plan.name.trim(),
        'ownerId': plan.ownerId,
        'startsAt': Timestamp.fromDate(plan.startsAt),
        'endsAt': Timestamp.fromDate(plan.endsAt),
      };

  @override
  Future<void> remove(AppUser actor, List<Shift> shifts) =>
      _store.run((tx) async {
        for (final shift in shifts) {
          final current = await tx.read(Col.shifts, shift.id, toShift);
          ShiftPolicy.checkEditable(actor: actor, shift: current);
        }
        for (final shift in shifts) {
          tx.delete(Col.shifts, shift.id);
        }
      });

  @override
  Future<void> startFirst(AppUser actor, Shift shift) =>
      _store.run((tx) async {
        final team = await tx.read(Col.teams, shift.teamId, toTeam);
        final current = await tx.read(Col.shifts, shift.id, toShift);
        final started =
            ShiftPolicy.startFirst(actor: actor, team: team, shift: current);
        tx
          ..update(Col.shifts, shift.id, {
            'status': started.status.code,
            'activatedAt': serverNow,
          })
          ..update(Col.teams, team.id, {'currentShiftId': shift.id});
      });
}
