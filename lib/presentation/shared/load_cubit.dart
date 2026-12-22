// P-7.1 – Yükleniyor / veri / hata durumlarının tek karşılığı (SD-22, KG-04)
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/failures.dart';

sealed class LoadState<T> {
  const LoadState();
  T? get valueOrNull => switch (this) {
        Loaded<T>(:final value) => value,
        _ => null,
      };
}

class Loading<T> extends LoadState<T> {
  const Loading();
}

class Loaded<T> extends LoadState<T> {
  const Loaded(this.value);
  final T value;
}

class LoadFailed<T> extends LoadState<T> {
  const LoadFailed(this.message);
  final String message;
}

/// Bir veri akışını ekrana taşır.
class StreamCubit<T> extends Cubit<LoadState<T>> {
  StreamCubit(this._source) : super(Loading<T>()) {
    _listen();
  }

  Stream<T> Function() _source;
  StreamSubscription<T>? _sub;

  void _listen() {
    _sub?.cancel();
    _sub = _source().listen(
      (value) => emit(Loaded(value)),
      onError: (Object e) => emit(LoadFailed(Failure.messageOf(e))),
    );
  }

  void retry() {
    emit(Loading<T>());
    _listen();
  }

  /// Süzgeç değişince yeni kaynağa geçer.
  void changeSource(Stream<T> Function() source, {bool keepValue = false}) {
    _source = source;
    if (!keepValue) emit(Loading<T>());
    _listen();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

/// KG-02: listeyi 20'şer kayıt büyütür.
class PagedCubit<T> extends StreamCubit<List<T>> {
  PagedCubit(Stream<List<T>> Function(int limit) source)
      : this._(source, _Page());

  PagedCubit._(this._paged, this._page) : super(() => _paged(_page.limit));

  static const pageSize = 20;
  Stream<List<T>> Function(int limit) _paged;
  final _Page _page;

  bool get hasMore =>
      (state.valueOrNull?.length ?? 0) >= _page.limit;

  void loadMore() {
    _page.limit += pageSize;
    changeSource(() => _paged(_page.limit), keepValue: true);
  }

  void changePaged(Stream<List<T>> Function(int limit) source) {
    _paged = source;
    _page.limit = pageSize;
    changeSource(() => _paged(_page.limit));
  }
}

class _Page {
  int limit = PagedCubit.pageSize;
}
