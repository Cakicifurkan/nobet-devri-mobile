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
      {String? teamId, ShiftStatus? status, required int limit}) {
    Query<Json> query = _shifts;
    if (teamId != null) query = query.where('teamId', isEqualTo: teamId);
    if (status != null) {
      query = query.where('status', isEqualTo: status.code);
    }
    return _store.watchQuery(
        query.orderBy('startsAt', descending: true).limit(limit), toShift);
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
  Stream<Shift?> watchNext(String teamId) => _store
      .watchQuery(nextShift(_store, teamId), toShift)
      .map((list) => list.firstOrNull);

  static Query<Json> nextShift(Store store, String teamId) => store.db
      .collection(Col.shifts)
      .where('teamId', isEqualTo: teamId)
      .where('status', isEqualTo: ShiftStatus.planned.code)
      .orderBy('startsAt')
      .limit(1);

  @override
  Future<void> plan(AppUser actor, Shift plan) async {
    final id = _store.newId(Col.shifts);
    await _savePlan(actor, plan, (tx) {
      tx.create(Col.shifts, id, {
        'teamId': plan.teamId,
        ..._planFields(plan),
        'status': ShiftStatus.planned.code,
        'openIncidentIds': <String>[],
        'handoverId': null,
        'incomingHandoverId': null,
        'activatedAt': null,
        'closedAt': null,
      });
      _notifyOwner(tx, actor, plan, id);
    });
  }

  @override
  Future<void> edit(AppUser actor, Shift plan) =>
      _savePlan(actor, plan, (tx) {
        tx.update(Col.shifts, plan.id, _planFields(plan));
        _notifyOwner(tx, actor, plan, plan.id);
      }, editing: true);

  Future<void> _savePlan(AppUser actor, Shift plan, void Function(Tx) write,
      {bool editing = false}) async {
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
      ShiftPolicy.checkPlan(
        actor: actor,
        team: team,
        plan: plan,
        owner: owner,
        othersOfOwner: others,
      );
      write(tx);
    });
  }

  static Json _planFields(Shift plan) => {
        'name': plan.name.trim(),
        'ownerId': plan.ownerId,
        'startsAt': Timestamp.fromDate(plan.startsAt),
        'endsAt': Timestamp.fromDate(plan.endsAt),
      };

  static void _notifyOwner(Tx tx, AppUser actor, Shift plan, String id) =>
      tx.notify(actor, [plan.ownerId], NotificationType.shiftAssigned,
          title: 'Vardiyan planlandı: ${plan.name.trim()}',
          route: Screens.shift(id));

  @override
  Future<void> remove(AppUser actor, Shift shift) => _store.run((tx) async {
        final current = await tx.read(Col.shifts, shift.id, toShift);
        ShiftPolicy.checkEditable(actor: actor, shift: current);
        tx.delete(Col.shifts, shift.id);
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
