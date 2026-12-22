// P-6.8 – Uçtan uca senaryo: gerçek veri katmanı, gerçek kurallar, emülatör.
// Uygulama tarayıcıda açılır, arka arkaya farklı kişiler gibi giriş yapar.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:nobet_devri/core/di.dart';
import 'package:nobet_devri/core/failures.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/evidence.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/domain/models/handover_item.dart';
import 'package:nobet_devri/domain/models/handover_note.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/playbook.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/repositories/account_repository.dart';
import 'package:nobet_devri/domain/repositories/handover_repository.dart';
import 'package:nobet_devri/domain/repositories/incident_repository.dart';
import 'package:nobet_devri/domain/repositories/record_repository.dart';
import 'package:nobet_devri/domain/repositories/shift_repository.dart';
import 'package:nobet_devri/domain/policies/shift_policy.dart';
import 'package:nobet_devri/domain/role_catalog.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

const password = 'sifre1234';
const reason = 'Özet eksik, hangi sunucunun etkilendiği yazmıyor.';
const readBack = 'İlk iş yedekten geri dönüşü doğrulayacağım.';
const note = HandoverNote(
  summary: 'Şüpheli oturum açma denemeleri sürüyor.',
  nextStep: 'VPN kayıtlarını incele.',
  riskAndCondition: 'Deneme sayısı 100 olursa hesabı kilitle.',
);

void say(String line) => debugPrint('E2E $line');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: 'demo-nobet',
      authDomain: 'localhost',
    ),
  );
  await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  registerRepositories(FirebaseAuth.instance, FirebaseFirestore.instance);
  runApp(const SizedBox());

  final scenario = Scenario();
  try {
    await scenario.run();
    say('SONUC ${scenario.passed} adim gecti');
  } catch (error, stack) {
    say('HATA ${scenario.current}: $error');
    say(stack.toString().split('\n').take(12).join(' | '));
  }
  say('BITTI');
}

class Scenario {
  final auth = getIt<AuthRepository>();
  final directory = getIt<DirectoryRepository>();
  final shifts = getIt<ShiftRepository>();
  final handovers = getIt<HandoverRepository>();
  final incidents = getIt<IncidentRepository>();
  final evidence = getIt<EvidenceRepository>();
  final escalations = getIt<EscalationRepository>();
  final playbooks = getIt<PlaybookRepository>();
  final notifications = getIt<NotificationRepository>();
  final reports = getIt<ReportRepository>();

  int passed = 0;
  String current = '';
  late AppUser me;
  late final Stream<Session> _sessions = auth.watchSession().asBroadcastStream();
  Session _last = const SessionLoading();

  Future<void> step(String name, Future<void> Function() body) async {
    current = name;
    await body().timeout(const Duration(seconds: 30));
    passed++;
    say('OK $name');
  }

  void check(bool condition, String what) {
    if (!condition) throw StateError('beklenmeyen: $what');
  }

  Future<void> refused(String rule, Future<Object?> Function() body) async {
    try {
      await body();
    } on RuleViolation catch (e) {
      check(e.rule == rule, '$rule bekleniyordu, ${e.rule} geldi');
      return;
    }
    throw StateError('$rule bekleniyordu, işlem kabul edildi');
  }

  Future<Session> until(bool Function(Session) test) async {
    if (test(_last)) return _last;
    return _sessions.firstWhere(test).timeout(const Duration(seconds: 20));
  }

  Future<T> first<T>(Stream<T> stream, [bool Function(T)? test]) {
    T? last;
    return stream.firstWhere((value) {
      last = value;
      return test?.call(value) ?? true;
    }).timeout(const Duration(seconds: 15),
        onTimeout: () => throw StateError('beklenen veri gelmedi: $last'));
  }

  /// Dinleyici önce önbellekteki eski değeri verebilir; sunucununkini bekler.
  Future<T> latest<T>(Stream<T> stream) async {
    late T value;
    final sub = stream.listen((v) => value = v);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await sub.cancel();
    return value;
  }

  Future<void> leave() async {
    if (_last is SignedOut) return;
    await auth.signOut();
    await until((s) => s is SignedOut);
  }

  Future<void> become(String name) async {
    await leave();
    await auth.signIn(email: '$name@test.com', password: password);
    me = ((await until((s) => s is SignedIn && s.user.displayName == name))
            as SignedIn)
        .user;
  }

  Future<void> register(String name) async {
    say('kayıt: $name');
    await leave();
    await auth.register(
        displayName: name, email: '$name@test.com', password: password);
    await until((s) => s is WaitingApproval && s.user.displayName == name);
  }

  Future<void> run() async {
    _sessions.listen((s) => _last = s);
    await until((s) => s is SignedOut);

    late String teamId;
    late Shift night;
    late String i1, i2, handoverId;
    late AppUser zeynep, can;
    final people = <String, AppUser>{};

    await step('AC-6.1 kayit ve onay bekleme (FR-01, FR-07)', () async {
      for (final name in ['Ali', 'Zeynep', 'Can', 'Kemal', 'Deniz', 'Yonetici']) {
        await register(name);
      }
      final uid = ((_last as WaitingApproval).user).uid;
      say('ADMIN_YAP $uid');
      me = ((await until((s) => s is SignedIn)) as SignedIn).user;
      check(me.isAdmin, 'yönetici olmalı');
    });

    await step('AC-6.2 yanlis sifre tek mesaj verir (FR-03, TH-11)', () async {
      await leave();
      final messages = <String>{};
      for (final email in ['Ali@test.com', 'yok@test.com']) {
        try {
          await auth.signIn(email: email, password: 'yanlis123');
        } on Failure catch (e) {
          messages.add(e.message);
        }
      }
      check(messages.length == 1, 'mesajlar ayni olmali: $messages');
      await auth.sendPasswordReset('yok@test.com');
      await become('Yonetici');
    });

    await step('roller, ekip, onay (FR-08, FR-15)', () async {
      await directory.ensureRoles(RoleCatalog.all);
      await directory.ensureRoles(RoleCatalog.all);
      check((await first(directory.watchRoles())).length == 4, 'dört rol');
      await directory.createTeam(me, 'SOC');
      teamId = (await first(directory.watchTeams(), (t) => t.isNotEmpty)).first.id;
      final all = await first(directory.watchPeople(me), (l) => l.length == 6);
      const roles = {
        'Ali': UserRole.analyst,
        'Zeynep': UserRole.analyst,
        'Can': UserRole.analyst,
        'Kemal': UserRole.seniorAnalyst,
        'Deniz': UserRole.auditor,
      };
      for (final person in all) {
        final role = roles[person.displayName];
        if (role != null) await directory.approve(me, person, role, teamId);
      }
      for (final p in await latest(directory.watchPeople(me))) {
        people[p.displayName] = p;
      }
      zeynep = people['Zeynep']!;
      can = people['Can']!;
    });

    Shift plan(String name, AppUser owner, int from, int to) {
      final base = DateTime.now().subtract(const Duration(hours: 1));
      return Shift(
        id: '',
        teamId: teamId,
        name: name,
        ownerId: owner.uid,
        startsAt: base.add(Duration(hours: from)),
        endsAt: base.add(Duration(hours: to)),
        status: ShiftStatus.planned,
      );
    }

    await step('vardiya planlama ve cakisma (FR-18, IK-02)', () async {
      await shifts.plan(me, [plan('Gece', people['Ali']!, 0, 8)]);
      await refused(
          'IK-02', () => shifts.plan(me, [plan('Çakışan', people['Ali']!, 4, 9)]));
      night = (await latest(shifts.watchUpcoming(teamId))).first;
    });

    await step('ilk vardiya, olay ve arama (SD-10, FR-43, FR-52)', () async {
      await become('Zeynep');
      await refused('IK-02', () => shifts.startFirst(me, night));
      await become('Ali');
      await shifts.startFirst(me, night);
      i1 = await incidents.open(me,
          title: 'IŞIK sunucusunda şüpheli oturum',
          description: 'Gece 03.00 civarı art arda deneme.',
          severity: Severity.medium);
      i2 = await incidents.open(me,
          title: 'Fidye yazılımı uyarısı',
          description: 'Dosya sunucusunda toplu şifreleme izi var.',
          severity: Severity.critical);
      final found = await first(
          incidents.watchIncidents(IncidentFilter(teamId: teamId, query: 'ışık'),
              limit: 20),
          (l) => l.isNotEmpty);
      check(found.single.id == i1, 'arama tek olay bulmalı');
      check(found.single.isNoteStale, 'not yazılmadı');
    });

    await step('ardil vardiya yoksa devir baslamaz (SD-06)',
        () => refused('SD-06', () => handovers.start(me)));

    Future<Incident> incident(String id) async =>
        (await latest<Incident?>(incidents.watchIncident(id)))!;

    await step('kanit, varlik, IOC, playbook, eskalasyon', () async {
      await evidence.add(
          me,
          i1,
          Evidence(
              id: '',
              incidentId: i1,
              name: 'auth.log',
              type: EvidenceType.log,
              sha256: 'AB' * 32,
              sourceLocation: 'srv-web-01',
              collectedAt: DateTime.now().subtract(const Duration(minutes: 5)),
              collectedBy: me.uid));
      final target = await incident(i1);
      check(target.evidenceCount == 1, 'kanıt sayısı');
      final item = (await latest(evidence.watchEvidence(target))).single;
      check(await evidence.verify(me, item, 'ab' * 32), 'özet eşleşmeli');
      check(!await evidence.verify(me, item, 'cd' * 32), 'özet eşleşmemeli');

      await incidents.saveAsset(me, target,
          const Asset(id: '', name: 'srv-web-01', type: AssetType.server, criticality: Criticality.high));
      await incidents.addIndicator(
          me, target, IndicatorType.domain, 'Kotu[.]com');
      await refused('FR-66',
          () => incidents.addIndicator(me, target, IndicatorType.domain, 'kotu.com'));
      final second = await incident(i2);
      await incidents.addIndicator(me, second, IndicatorType.domain, 'kotu.com');
      final ioc = (await latest(incidents.watchIndicators(target))).single;
      check((await incidents.sightings(target, ioc)).single.id == i2,
          'aynı IOC diğer olayda görülmeli');

      await escalations.open(me, i1, reason);
      final open = (await latest(escalations.watchOpen(teamId: teamId))).single;
      await escalations.withdraw(me, open);
      await incidents.comment(me, target, 'IP adresi engellendi.');
      await incidents.changeStatus(me, i1, IncidentStatus.investigating);
    });

    await step('playbook sablonu ve calistirma (IK-23)', () async {
      await become('Kemal');
      await playbooks.save(
          me,
          Playbook(
              id: '',
              name: 'Oltalama',
              description: 'Şüpheli e-posta',
              steps: ['Göndereni engelle', 'Kullanıcıyı ara']));
      final template = (await first(playbooks.watchPlaybooks())).single;
      await become('Ali');
      await playbooks.start(me, i1, template);
      final target = await incident(i1);
      var run = (await latest(playbooks.watchRuns(target))).single;
      await playbooks.finishStep(me, run, 0);
      await playbooks.finishStep(me, run, 1, skipReason: reason);
      run = (await first(playbooks.watchRuns(target),
              (r) => r.single.status == RunStatus.completed))
          .single;
      check(run.finishedSteps == 2, 'iki adım bitmeli');
    });

    await step('AC-6.3 devir baslatma, eksik not, gonderme (IK-04, IK-05)', () async {
      await become('Yonetici');
      final missing = await latest(notifications.watchMine(me.uid, limit: 20));
      check(missing.any((n) => n.type == NotificationType.nextShiftMissing),
          'yöneticiye SD-06 bildirimi gitmeli');
      await shifts.plan(me, [plan('Sabah', zeynep, 8, 16)]);
      await become('Ali');
      handoverId = await handovers.start(me);
      await refused('IK-05', () => handovers.submit(me, handoverId, ''));
      await incidents.saveNote(me, i1, note);
      await incidents.saveNote(me, i2, note);
      await handovers.submit(me, handoverId, 'Yedekleme 04.00\'te bitti.');
    });

    Future<Handover> handover() async =>
        (await latest<Handover?>(handovers.watchHandover(handoverId)))!;
    Future<HandoverItem> itemOf(String incidentId) async =>
        (await latest(handovers.watchItems(await handover())))
            .firstWhere((i) => i.incidentId == incidentId);

    await step('AC-6.4 devir surerken yeni olay (SD-02) ve onem artisi (SD-27)',
        () async {
      final i3 = await incidents.open(me,
          title: 'Yeni olay',
          description: 'Devir sürerken gelen uyarı.',
          severity: Severity.low);
      var item = await itemOf(i3);
      check(item.status == HandoverItemStatus.draft, 'taslak olmalı');
      await incidents.saveNote(
          me,
          i3,
          const HandoverNote(
              summary: 'Tarama uyarısı geldi.', nextStep: 'Kaynağı bul.'));
      await handovers.submitItem(me, item);
      await incidents.changeSeverity(me, i3, Severity.high, reason);
      item = await itemOf(i3);
      check(item.status == HandoverItemStatus.draft, 'eksik kalem dönmeli');
      check(item.severity == Severity.high, 'önem eşlenmeli');
      await incidents.saveNote(me, i3, note);
      await handovers.submitItem(me, item);
      // Kıdemli analist çözülen olayı devir sürerken kapatır (SD-03).
      await incidents.changeStatus(me, i3, IncidentStatus.resolved);
      await become('Kemal');
      await incidents.close(me, i3,
          outcome: IncidentOutcome.falsePositive,
          rootCause: 'Planlı tarama çalışıyordu.',
          lessons: 'Tarama saatleri duyurulmalı.');
      check((await itemOf(i3)).status == HandoverItemStatus.settled,
          'kalem sonuçlanmalı');
    });

    await step('AC-6.3 geri okuma, ret, karar, duzeltme (IK-08 - IK-12)', () async {
      await become('Zeynep');
      await refused(
          'IK-08', () async => handovers.accept(me, await itemOf(i2), ''));
      await handovers.accept(me, await itemOf(i2), readBack);
      await handovers.reject(me, await itemOf(i1), reason);
      await refused('IK-14',
          () => handovers.complete(me, handoverId, confirmEmpty: false));

      await become('Kemal');
      await handovers.decide(
          me, await itemOf(i1), HandoverDecision.sendBack, reason);
      await become('Ali');
      await handovers.submitItem(me, await itemOf(i1));
      await become('Zeynep');
      await handovers.reject(me, await itemOf(i1), reason);
      await become('Kemal');
      await refused(
          'IK-11',
          () async => handovers.decide(
              me, await itemOf(i1), HandoverDecision.sendBack, reason));
      await handovers.decide(
          me, await itemOf(i1), HandoverDecision.takeOver, reason);
      final taken = await incident(i1);
      check(taken.ownerId == me.uid && taken.ownerShiftId == null,
          'kıdemli üstlenmeli');
      final chain = await latest(evidence.watchCustody(taken));
      check(chain.last.type == CustodyType.transferred &&
          chain.last.toUserId == me.uid, 'zincir devretmeli');
    });

    await step('gelen nobetci degisir (SD-04, SD-05)', () async {
      await become('Yonetici');
      await handovers.changeIncoming(me, handoverId, can, reason);
      await become('Can');
      await handovers.complete(me, handoverId, confirmEmpty: false);
      final now = (await latest(shifts.watchCurrent(teamId)))!;
      check(now.ownerId == me.uid, 'nöbet Can\'da olmalı');
      check((await handover()).status == HandoverStatus.completed, 'tamam');
      check((await incident(i2)).ownerId == zeynep.uid,
          'kabul edilen olay Zeynep\'te kalmalı');
    });

    await step('atama ve sonraki devir (IK-20, IK-04)', () async {
      await become('Kemal');
      await incidents.assign(me, i2, can.uid, reason);
      check((await incident(i2)).ownerId == can.uid, 'Can\'a geçmeli');
      await become('Yonetici');
      await shifts.plan(me, [plan('Akşam', people['Kemal']!, 16, 24)]);
      await become('Can');
      final id = await handovers.start(me);
      final h = (await latest(handovers.watchHandover(id)))!;
      check(h.itemCount == 1, 'atanan olay devire girmeli');
      await handovers.cancel(me, id);
      handoverId = await handovers.start(me);
      await handovers.submit(me, handoverId, '');
      await become('Kemal');
      await handovers.accept(me, await itemOf(i2), readBack);
      await handovers.complete(me, handoverId, confirmEmpty: false);
    });

    await step('AC-6.5 nobet disinda ustlenilen olay devire girer (IK-04)', () async {
      await become('Yonetici');
      await shifts.plan(me, [plan('Gece 2', people['Ali']!, 24, 32)]);
      await become('Kemal');
      final id = await handovers.start(me);
      final h = (await latest(handovers.watchHandover(id)))!;
      check(h.itemCount == 2, 'i1 de listeye bağlanmalı, ${h.itemCount}');
      await handovers.cancel(me, id);
    });

    await step('kapatma, dort goz, yeniden acma (IK-17, IK-18, SD-23)',
        () async {
      await incidents.changeStatus(me, i2, IncidentStatus.resolved);
      await refused(
          'IK-18',
          () => incidents.close(me, i2,
              outcome: IncidentOutcome.truePositive,
              rootCause: 'Zayıf parola kullanılmış.',
              lessons: 'Çok adımlı doğrulama zorunlu.'));
      await become('Yonetici');
      await incidents.close(me, i2,
          outcome: IncidentOutcome.truePositive,
          rootCause: 'Zayıf parola kullanılmış.',
          lessons: 'Çok adımlı doğrulama zorunlu.');
      await become('Kemal');
      await incidents.reopen(me, i2, reason);
      check((await incident(i2)).status == IncidentStatus.investigating,
          'yeniden açılmalı');
      await incidents.changeSeverity(me, i2, Severity.low, reason);
    });

    await step('rapor ve denetim kaydi (FR-80 - FR-82)', () async {
      final now = DateTime.now();
      final summary = await reports.summarize(me,
          from: now.subtract(const Duration(days: 1)),
          to: now.add(const Duration(days: 1)));
      check(summary.total == 3, 'üç olay, ${summary.total}');
      check(summary.rejectionRate != null, 'ret oranı hesaplanmalı');
      await become('Deniz');
      final logs = await latest(
          reports.watchAudit(const AuditFilter(), limit: 100));
      check(logs.length > 10, 'denetim kaydı dolu olmalı');
      final only = await latest(reports.watchAudit(
          AuditFilter(actorId: zeynep.uid, action: AuditAction.itemRejected),
          limit: 20));
      check(only.length == 2, 'Zeynep iki ret yaptı');
      try {
        await directory.createTeam(me, 'Olmaz');
        throw StateError('denetçi yazabildi');
      } on PermissionFailure {
        // beklenen
      }
    });

    await step('AC-6.6 ustunde is olan degistirilemez, pasif hesap duser (SD-19, SD-21)',
        () async {
      await become('Yonetici');
      await refused('SD-19',
          () => directory.changeStatus(me, people['Kemal']!, UserStatus.disabled));
      await directory.changeStatus(me, zeynep, UserStatus.disabled);
      await leave();
      await auth.signIn(email: 'Zeynep@test.com', password: password);
      final out = await until((s) => s is SignedOut && s.notice != null);
      check((out as SignedOut).notice!.contains('kapatıldı'), 'mesaj');
    });

    await step('AC-8.7 yinelenen plan ve toplu silme (FR-83, FR-84)', () async {
      await become('Yonetici');
      final far = plan('Aylık', can, 24 * 40, 24 * 40 + 8);
      final series = ShiftPolicy.expand(far, ShiftRepeat.daily,
          far.startsAt.add(const Duration(days: 30)));
      check(series.length == 31, 'bir aylık seri, ${series.length}');
      await shifts.plan(me, series);
      await refused('IK-02', () => shifts.plan(me, [far]));
      final saved = (await latest(
              shifts.watchShifts(teamId: teamId, limit: 60)))
          .where((s) => s.name == 'Aylık')
          .toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
      final near = await latest(shifts.watchShifts(
          teamId: teamId, from: saved.first.startsAt, limit: 5));
      check(near.length == 5 && near.first.startsAt == saved.first.startsAt,
          'liste en yakından başlamalı');
      final rest = await shifts.following(saved[10]);
      check(rest.length == 21, 'sonrakiler, ${rest.length}');
      await shifts.remove(me, rest);
      check((await shifts.following(saved.first)).length == 10, 'ilk 10 kalmalı');
    });

    await step('profil ve bildirim (FR-14, FR-77)', () async {
      await become('Ali');
      await directory.updateProfile(me, 'Ali Veli', ThemePreference.dark);
      final mine = await latest(notifications.watchMine(me.uid, limit: 20));
      check(mine.isNotEmpty, 'bildirim olmalı');
      await notifications.markRead(mine.first.id);
      await notifications.delete(mine.first.id);
    });
  }
}
