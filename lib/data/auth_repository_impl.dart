// P-6.3 – Kimlik doğrulama ve oturum
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../core/failures.dart';
import '../domain/models/enums.dart';
import '../domain/repositories/account_repository.dart';
import 'mappers.dart';
import 'store.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._store);

  final FirebaseAuth _auth;
  final Store _store;

  /// Kayıt sırasında girilen ad; kullanıcı belgesi yazılırken kullanılır.
  String? _pendingName;

  final _online = StreamController<bool>.broadcast();

  @override
  Stream<bool> watchOnline() => _online.stream.distinct();

  @override
  Stream<Session> watchSession() {
    late final StreamController<Session> out;
    StreamSubscription<User?>? authSub;
    StreamSubscription<DocumentSnapshot<Json>>? userSub;
    String? notice;

    Future<void> onAuth(User? user) async {
      await userSub?.cancel();
      userSub = null;
      if (user == null) {
        out.add(SignedOut(notice));
        notice = null;
        return;
      }
      out.add(const SessionLoading());
      userSub = _store
          .ref(Col.users, user.uid)
          .snapshots(includeMetadataChanges: true)
          .listen(
        (doc) async {
          // Bağlantı kopunca Firestore aynı belgeyi önbellekten verir.
          if (doc.exists) _online.add(!doc.metadata.isFromCache);
          // Sunucunun henüz onaylamadığı yazma, oturum durumu sayılmaz.
          if (doc.metadata.hasPendingWrites) return;
          final data = doc.data();
          if (data == null) {
            // Önbellek boş dönebilir; belgenin yokluğuna sunucu karar verir.
            if (!doc.metadata.isFromCache) await _createProfile(user);
            return;
          }
          final profile = toUser(doc.id, data);
          switch (profile.status) {
            case UserStatus.pendingApproval:
              out.add(WaitingApproval(profile));
            case UserStatus.active:
              // Konsoldan elle düzenlenen kayıtta rol unutulmuş olabilir.
              out.add(profile.role == null
                  ? WaitingApproval(profile)
                  : SignedIn(profile));
            case UserStatus.disabled:
              notice = 'Hesabın kapatıldı. Yöneticine başvur.';
              await signOut();
          }
        },
        onError: (Object _) {
          notice = 'Oturum açılamadı. Yeniden giriş yap.';
          unawaited(signOut());
        },
      );
    }

    out = StreamController<Session>(
      onListen: () {
        out.add(const SessionLoading());
        authSub = _auth.authStateChanges().listen(onAuth);
      },
      onCancel: () async {
        await userSub?.cancel();
        await authSub?.cancel();
      },
    );
    return out.stream;
  }

  /// Auth hesabı açılıp belge yazılamadıysa sonraki girişte burası tamamlar.
  Future<void> _createProfile(User user) async {
    final email = user.email ?? '';
    final name = _pendingName ?? user.displayName ?? email.split('@').first;
    try {
      await _store.ref(Col.users, user.uid).set({
        'displayName': name.trim().length < 2 ? 'Yeni kullanıcı' : name.trim(),
        'email': email,
        'role': null,
        'teamId': null,
        'status': UserStatus.pendingApproval.code,
        'themeMode': ThemePreference.system.code,
        'createdAt': serverNow,
        'updatedAt': serverNow,
        'lastAuditId': null,
      });
    } on FirebaseException {
      // Belge bu arada başka cihazda oluştuysa dinleyici onu zaten görür.
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(const SignInFailure(), () async {
        await _auth.signInWithEmailAndPassword(
            email: email.trim(), password: password);
      });

  @override
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) =>
      _guard(const SignInFailure.register(), () async {
        _pendingName = displayName;
        final result = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
        await result.user?.updateDisplayName(displayName.trim());
      });

  /// TH-11: adres kayıtlı değilse de aynı sonuç döner.
  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(null, () => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    // Tarayıcıda veriler diske yazılmaz; silinecek önbellek yoktur.
    if (kIsWeb) return;
    try {
      await _store.db.terminate();
      await _store.db.clearPersistence();
    } catch (_) {
      // Önbellek o an silinemese de oturum kapanmıştır.
    }
  }

  static const _credentialErrors = {
    'invalid-credential',
    'user-not-found',
    'wrong-password',
    'invalid-email',
    'user-disabled',
    'email-already-in-use',
    'weak-password',
    'INVALID_LOGIN_CREDENTIALS',
  };

  /// [credential] boşsa kimlik hataları kullanıcıya hiç bildirilmez.
  Future<void> _guard(Failure? credential, Future<void> Function() run) async {
    try {
      await run().timeout(Store.timeout);
    } on FirebaseAuthException catch (e) {
      if (_credentialErrors.contains(e.code)) {
        if (credential != null) throw credential;
        return;
      }
      throw switch (e.code) {
        'network-request-failed' => const OfflineFailure(),
        'too-many-requests' => const SignInFailure.tooMany(),
        _ => const UnknownFailure(),
      };
    } on TimeoutException {
      throw const TimeoutFailure();
    }
  }
}
