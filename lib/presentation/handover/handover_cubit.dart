// P-7.4 – Tek devir ve kalemleri
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/failures.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/repositories/handover_repository.dart';
import '../shared/load_cubit.dart';

class HandoverView {
  const HandoverView(this.handover, this.items);

  final Handover handover;
  final List<HandoverItem> items;

  List<HandoverItem> get open =>
      items.where((i) => !i.status.isFinal).toList();
  List<HandoverItem> get finished =>
      items.where((i) => i.status.isFinal).toList();
  List<HandoverItem> get incomplete => items
      .where((i) => i.status == HandoverItemStatus.draft && !i.isComplete)
      .toList();
}

class HandoverCubit extends Cubit<LoadState<HandoverView?>> {
  HandoverCubit(this._repository, this._id) : super(const Loading()) {
    start();
  }

  final HandoverRepository _repository;
  final String _id;
  StreamSubscription<Handover?>? _handoverSub;
  StreamSubscription<List<HandoverItem>>? _itemsSub;
  Handover? _handover;
  List<HandoverItem>? _items;

  void _fail(Object e) => emit(LoadFailed(Failure.messageOf(e)));

  void _publish() {
    final handover = _handover, items = _items;
    if (handover != null && items != null) {
      emit(Loaded(HandoverView(handover, items)));
    }
  }

  void start() {
    _handoverSub = _repository.watchHandover(_id).listen((handover) {
      if (handover == null) {
        emit(const Loaded(null));
        return;
      }
      _handover = handover;
      _itemsSub ??= _repository.watchItems(handover).listen((items) {
        _items = items;
        _publish();
      }, onError: _fail);
      _publish();
    }, onError: _fail);
  }

  Future<void> retry() async {
    emit(const Loading());
    await _stop();
    start();
  }

  Future<void> _stop() async {
    await _handoverSub?.cancel();
    await _itemsSub?.cancel();
    _itemsSub = null;
  }

  @override
  Future<void> close() async {
    await _stop();
    return super.close();
  }
}
