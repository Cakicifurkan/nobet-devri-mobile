// P-7.2 – Oturum ve ekip rehberi
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/team.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/role_catalog.dart';

class SessionCubit extends Cubit<Session> {
  SessionCubit(this._auth) : super(const SessionLoading()) {
    _sub = _auth.watchSession().listen((session) {
      if (session is SignedIn) _user = session.user;
      emit(session);
    });
  }

  final AuthRepository _auth;
  late final StreamSubscription<Session> _sub;
  AppUser? _user;

  /// Çıkış sırasında ekranlar kapanana kadar son kullanıcı geçerli kalır.
  AppUser? get user => _user;

  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}

class Directory {
  const Directory({
    this.people = const {},
    this.teams = const [],
    this.roles = const {},
  });

  final Map<String, AppUser> people;
  final List<Team> teams;
  final Map<UserRole, RoleInfo> roles;

  String nameOf(String? uid) => uid == null
      ? '—'
      : people[uid]?.displayName ?? 'Ekipten ayrılmış kişi';

  String teamName(String? id) =>
      teams.where((t) => t.id == id).firstOrNull?.name ?? '—';

  RoleInfo role(UserRole role) => roles[role] ?? RoleCatalog.of(role);

  /// Ekipte nöbet tutabilecek etkin kişiler.
  List<AppUser> watchersOf(String? teamId) => [
        for (final p in people.values)
          if (p.isActive && p.standsWatch && p.teamId == teamId) p,
      ]..sort((a, b) => a.displayName.compareTo(b.displayName));
}

/// Kimliklerin ada çevrildiği rehber; oturum değişince yenilenir.
class DirectoryCubit extends Cubit<Directory> {
  DirectoryCubit(this._repository, SessionCubit session)
      : super(const Directory()) {
    _onSession(session.state);
    _sessionSub = session.stream.listen(_onSession);
  }

  final DirectoryRepository _repository;
  late final StreamSubscription<Session> _sessionSub;
  final _subs = <StreamSubscription<void>>[];
  (String, UserRole?, String?)? _key;

  void _onSession(Session session) {
    if (session is! SignedIn) {
      if (session is SignedOut) _reset();
      return;
    }
    final user = session.user;
    final key = (user.uid, user.role, user.teamId);
    if (key == _key) return;
    _reset();
    _key = key;
    // Rehber yüklenemezse ekranlar çalışmayı sürdürür, adlar "—" görünür.
    void ignore(Object _) {}
    _subs
      ..add(_repository.watchPeople(user).listen(
          (list) => _update(people: {for (final p in list) p.uid: p}),
          onError: ignore))
      ..add(_repository
          .watchTeams()
          .listen((teams) => _update(teams: teams), onError: ignore))
      ..add(_repository.watchRoles().listen(
          (list) => _update(roles: {for (final r in list) r.role: r}),
          onError: ignore));
    if (user.isAdmin) {
      _repository.ensureRoles(RoleCatalog.all).catchError(ignore);
    }
  }

  void _update({
    Map<String, AppUser>? people,
    List<Team>? teams,
    Map<UserRole, RoleInfo>? roles,
  }) =>
      emit(Directory(
        people: people ?? state.people,
        teams: teams ?? state.teams,
        roles: roles ?? state.roles,
      ));

  void _reset() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    _key = null;
    if (!isClosed) emit(const Directory());
  }

  @override
  Future<void> close() async {
    await _sessionSub.cancel();
    _reset();
    return super.close();
  }
}

extension SessionContext on BuildContext {
  AppUser get me => read<SessionCubit>().user!;
  Directory get directory => watch<DirectoryCubit>().state;
}
