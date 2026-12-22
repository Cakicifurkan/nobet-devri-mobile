// P-7.2 – Bütün ekranların kullandığı durumlar: bağlantı ve bildirimler
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/records.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/repositories/record_repository.dart';
import '../shared/load_cubit.dart';
import 'session_cubit.dart';

/// Sunucuyla bağlantı var mı? Veri önbellekten geliyorsa yoktur. İlk veri her
/// zaman önbellekten gelebildiği için kopukluk üç saniye sürmeden söylenmez.
class OnlineCubit extends Cubit<bool> {
  OnlineCubit(AuthRepository auth) : super(true) {
    _sub = auth.watchOnline().listen((online) {
      _timer?.cancel();
      if (online) {
        emit(true);
      } else {
        _timer = Timer(patience, () => emit(false));
      }
    });
  }

  static const patience = Duration(seconds: 3);
  late final StreamSubscription<bool> _sub;
  Timer? _timer;

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _sub.cancel();
    return super.close();
  }
}

class NotificationsCubit extends PagedCubit<AppNotification> {
  NotificationsCubit(this._repository, SessionCubit session)
      : super((_) => const Stream.empty()) {
    _follow(session.state);
    _sessionSub = session.stream.listen(_follow);
  }

  final NotificationRepository _repository;
  late final StreamSubscription<Session> _sessionSub;
  String? _uid;

  void _follow(Session session) {
    final uid = session is SignedIn ? session.user.uid : null;
    if (uid == _uid) return;
    _uid = uid;
    changePaged((limit) => uid == null
        ? const Stream.empty()
        : _repository.watchMine(uid, limit: limit));
  }

  @override
  Future<void> close() async {
    await _sessionSub.cancel();
    return super.close();
  }
}
