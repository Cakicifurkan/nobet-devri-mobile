// P-7.3 – Panelin izlediği kayıtlar
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/failures.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/models/incident.dart';
import '../../domain/models/records.dart';
import '../../domain/models/shift.dart';
import '../../domain/policies/next_task.dart';
import '../../domain/policies/shift_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/repositories/shift_repository.dart';

class DashboardState {
  const DashboardState({
    this.ready = false,
    this.error,
    this.current,
    this.upcoming = const [],
    this.handover,
    this.items = const [],
    this.mine = const [],
    this.team = const [],
    this.escalations = const [],
  });

  final bool ready;
  final String? error;
  final Shift? current;
  final List<Shift> upcoming;
  final Handover? handover;
  final List<HandoverItem> items;
  final List<Incident> mine;
  final List<Incident> team;
  final List<Escalation> escalations;

  Shift? get next => ShiftPolicy.nextFor(
      current: current, upcoming: upcoming, now: DateTime.now());

  int get draftItems =>
      items.where((i) => i.status == HandoverItemStatus.draft).length;

  NextTask taskFor(AppUser user) => NextTask.of(
        user: user,
        current: current,
        next: next,
        handover: handover,
        waitingDecisions: escalations.length,
        draftItems: draftItems,
      );

  /// SD-05: nöbette olmayan analistin üstünde kalmış, devirde de olmayan olaylar.
  /// Devir sürerken gelen nöbetçinin kabul ettiği olaylar sahipsiz sayılmaz.
  List<Incident> strandedFor(AppUser user, bool Function(String) isSenior) {
    if (!user.isSenior) return const [];
    final handingOver = current?.status == ShiftStatus.handingOver;
    if (handingOver && handover == null) return const [];
    final onDuty = {current?.ownerId, if (handingOver) handover!.toUserId};
    return [
      for (final i in team)
        if (i.status.isOpen &&
            i.activeItemId == null &&
            !onDuty.contains(i.ownerId) &&
            !isSenior(i.ownerId))
          i,
    ];
  }

  DashboardState copyWith({
    bool? ready,
    String? error,
    Shift? Function()? current,
    List<Shift>? upcoming,
    Handover? Function()? handover,
    List<HandoverItem>? items,
    List<Incident>? mine,
    List<Incident>? team,
    List<Escalation>? escalations,
  }) =>
      DashboardState(
        ready: ready ?? this.ready,
        error: error,
        current: current == null ? this.current : current(),
        upcoming: upcoming ?? this.upcoming,
        handover: handover == null ? this.handover : handover(),
        items: items ?? this.items,
        mine: mine ?? this.mine,
        team: team ?? this.team,
        escalations: escalations ?? this.escalations,
      );
}

/// Nöbet tutan rollerin paneli. KG-03: açılışta en çok 60 belge okunur.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._user, this._shifts, this._handovers, this._incidents,
      this._escalations)
      : super(const DashboardState()) {
    start();
  }

  final AppUser _user;
  final ShiftRepository _shifts;
  final HandoverRepository _handovers;
  final IncidentRepository _incidents;
  final EscalationRepository _escalations;

  final _subs = <StreamSubscription<void>>[];
  StreamSubscription<void>? _handoverSub;
  StreamSubscription<void>? _itemsSub;
  String? _handoverId;

  void _fail(Object error) =>
      emit(state.copyWith(error: Failure.messageOf(error)));

  void start() {
    final teamId = _user.teamId!;
    _subs
      ..add(_shifts.watchCurrent(teamId).listen((shift) {
        emit(state.copyWith(current: () => shift, ready: true));
        _followHandover(shift?.status == ShiftStatus.handingOver
            ? shift!.handoverId
            : null);
      }, onError: _fail))
      ..add(_shifts.watchUpcoming(teamId).listen(
          (list) => emit(state.copyWith(upcoming: list)),
          onError: _fail))
      ..add(_incidents
          .watchIncidents(
              IncidentFilter(teamId: teamId, ownerId: _user.uid),
              limit: 15)
          .listen(
              (list) => emit(state.copyWith(
                  mine: list.where((i) => i.status.isOpen).toList())),
              onError: _fail));
    if (_user.isSenior) {
      _subs
        ..add(_escalations.watchOpen(teamId: teamId).listen(
            (list) => emit(state.copyWith(escalations: list)),
            onError: _fail))
        ..add(_incidents
            .watchIncidents(IncidentFilter(teamId: teamId), limit: 15)
            .listen((list) => emit(state.copyWith(team: list)),
                onError: _fail));
    }
  }

  void _followHandover(String? id) {
    if (id == _handoverId) return;
    _handoverId = id;
    _handoverSub?.cancel();
    _itemsSub?.cancel();
    _itemsSub = null;
    if (id == null) {
      emit(state.copyWith(handover: () => null, items: const []));
      return;
    }
    _handoverSub = _handovers.watchHandover(id).listen((handover) {
      emit(state.copyWith(handover: () => handover));
      if (handover != null && _itemsSub == null) {
        _itemsSub = _handovers.watchItems(handover).listen(
            (items) => emit(state.copyWith(items: items)),
            onError: _fail);
      }
    }, onError: _fail);
  }

  Future<void> _cancelAll() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
    await _handoverSub?.cancel();
    await _itemsSub?.cancel();
    _itemsSub = null;
    _handoverId = null;
  }

  Future<void> retry() async {
    await _cancelAll();
    emit(const DashboardState());
    start();
  }

  @override
  Future<void> close() async {
    await _cancelAll();
    return super.close();
  }
}
