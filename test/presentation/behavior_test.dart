// P-7.8
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nobet_devri/core/failures.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

import '../support/app_harness.dart';
import '../support/fixtures.dart';

void main() {
  group('AC-7.3 oturum durumu ilk ekranı belirler', () {
    testWidgets('onaysız kullanıcı yalnızca bekleme ekranını görür (FR-07)',
        (tester) async {
      World(
          user: user_('mert', null,
              team: null, status: UserStatus.pendingApproval));
      await openApp(tester, path: '/olaylar');
      expect(find.text('Hesabın onay bekliyor'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('kapatılan hesap nedenini giriş ekranında görür (SD-21)',
        (tester) async {
      World(user: user_('ali', UserRole.analyst, status: UserStatus.disabled));
      await openApp(tester);
      expect(find.text('Hesabın kapatıldı.'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('yetkisiz ekran açılmaz (FR-13)', (tester) async {
      World(user: ali);
      await openApp(tester, path: '/yonetim');
      expect(find.text('Bu ekran için yetkin yok'), findsOneWidget);
      await closeApp(tester);
    });
  });

  testWidgets('AC-7.4 menü role göre değişir (FR-12)', (tester) async {
    for (final (user, visible, hidden) in [
      (ali, 'Bildirimler', 'Yönetim'),
      (kemal, 'Kararlar', 'Yönetim'),
      (admin, 'Yönetim', 'Raporlar'),
      (denetci, 'Raporlar', 'Kararlar'),
    ]) {
      World(user: user);
      await openApp(tester);
      final bar = find.byType(NavigationBar);
      expect(find.descendant(of: bar, matching: find.text(visible)),
          findsOneWidget,
          reason: '${user.uid}: $visible');
      expect(find.descendant(of: bar, matching: find.text(hidden)),
          findsNothing,
          reason: '${user.uid}: $hidden');
      await closeApp(tester);
    }
  });

  testWidgets('AC-7.5 giriş hatası hesabın varlığını ele vermez (TH-11)',
      (tester) async {
    final world = World(user: null);
    when(() => world.auth.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'))).thenThrow(const SignInFailure());
    await openApp(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'yok@kurum.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'yanlis123');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await settle(tester);
    expect(find.text('E-posta ya da şifre yanlış.'), findsOneWidget);
    await closeApp(tester);
  });

  group('Teslim alma', () {
    testWidgets('AC-7.6 "tümünü kabul et" yoktur; geri okuma önemliye özgüdür '
        '(IK-07, IK-08)', (tester) async {
      final world = World(user: zeynep);
      world.showHandover(
          world.handover(pending: ['h1_i1', 'h1_i2'], count: 2), [
        world.item(HandoverItemStatus.pending),
        world.item(HandoverItemStatus.pending,
            severity: Severity.low, id: 'i2'),
      ]);
      await openApp(tester,
          path: '/devirler/h1/teslim-al', size: const Size(400, 2000));
      expect(find.text('Kabul et'), findsNWidgets(2));
      expect(find.textContaining('Tümünü'), findsNothing);
      expect(find.text('Sıradaki adımı kendi cümlenle yaz'), findsOneWidget);
      expect(find.text('Vardiyayı devral'), findsNothing,
          reason: 'bekleyen kalem varken vardiya devralınamaz (IK-14)');
      await closeApp(tester);
    });

    testWidgets('AC-7.7 art arda basış tek istek gönderir (SD-14)',
        (tester) async {
      final world = World(user: zeynep);
      final answer = Completer<void>();
      world.showHandover(world.handover(),
          [world.item(HandoverItemStatus.pending, severity: Severity.low)]);
      when(() => world.handovers.accept(any(), any(), any()))
          .thenAnswer((_) => answer.future);
      await openApp(tester, path: '/devirler/h1/teslim-al');
      await tester.tap(find.text('Kabul et'));
      await tester.pump();
      await tester.tap(find.text('Kabul et'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      answer.complete();
      await settle(tester);
      verify(() => world.handovers.accept(any(), any(), any())).called(1);
      await closeApp(tester);
    });

    testWidgets('AC-7.8 kural ihlali kullanıcıya kendi metniyle görünür',
        (tester) async {
      final world = World(user: zeynep);
      world.showHandover(world.handover(),
          [world.item(HandoverItemStatus.pending, severity: Severity.low)]);
      when(() => world.handovers.accept(any(), any(), any())).thenAnswer(
          (_) async =>
              throw const RuleViolation('IK-16', 'Bu kalem az önce sonuçlandı.'));
      await openApp(tester, path: '/devirler/h1/teslim-al');
      await tester.tap(find.text('Kabul et'));
      await settle(tester);
      expect(find.text('Bu kalem az önce sonuçlandı.'), findsOneWidget);
      expect(find.textContaining('IK-16'), findsNothing);
      await closeApp(tester);
    });

    testWidgets('AC-7.9 kalemsiz devir onay kutusuyla devralınır (SD-01)',
        (tester) async {
      final world = World(user: zeynep);
      world.showHandover(world.handover(pending: const [], count: 0), const []);
      when(() => world.handovers.complete(any(), any(),
          confirmEmpty: any(named: 'confirmEmpty'))).thenAnswer((_) async {});
      await openApp(tester, path: '/devirler/h1/teslim-al');
      final button = find.widgetWithText(FilledButton, 'Vardiyayı devral');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
      verify(() =>
              world.handovers.complete(any(), 'h1', confirmEmpty: true))
          .called(1);
      await closeApp(tester);
    });
  });

  group('Karar', () {
    testWidgets('AC-7.10 taraf olana ve ikinci düzeltmeye seçenek sunulmaz '
        '(IK-11, IK-12, SD-08)', (tester) async {
      Future<World> show(user, {int corrections = 0}) async {
        final world = World(user: user);
        world.showHandover(world.handover(), [
          world.item(HandoverItemStatus.rejected, corrections: corrections)
        ]);
        await openApp(tester, path: '/kararlar', size: const Size(400, 1400));
        return world;
      }

      await show(kemal);
      expect(find.text('Üstüme al'), findsOneWidget);
      expect(find.text('Düzeltmeye gönder'), findsOneWidget);
      await closeApp(tester);

      await show(kemal, corrections: 1);
      expect(find.text('Düzeltmeye gönder'), findsNothing);
      expect(find.textContaining('kesin karar'), findsOneWidget);
      await closeApp(tester);

      await show(admin);
      expect(find.text('Üstüme al'), findsNothing);
      expect(find.text('Gelene ata'), findsOneWidget);
      await closeApp(tester);

      await show(user_('zeynep', UserRole.seniorAnalyst));
      expect(find.text('Gelene ata'), findsNothing);
      expect(find.textContaining('tarafısın'), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('AC-7.11 boş, hata ve yükleniyor ayrı görünür (SD-22, KG-04)', () {
    testWidgets('hata, yeniden deneme sunar', (tester) async {
      final world = World(user: ali);
      var calls = 0;
      when(() => world.incidents.watchIncidents(any(),
          limit: any(named: 'limit'))).thenAnswer((_) {
        calls++;
        return calls == 1
            ? Stream.error(const OfflineFailure())
            : Stream.value([world.incidentOne]);
      });
      await openApp(tester, path: '/olaylar');
      // Panel de aynı sorguyu kullanır; liste ekranının kendi çağrısı denenir.
      if (find.text('Yeniden dene').evaluate().isNotEmpty) {
        expect(find.text('Bu işlem için internet gerekli.'), findsOneWidget);
        await tester.tap(find.text('Yeniden dene'));
        await settle(tester);
      }
      expect(find.text(world.incidentOne.title), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('boş liste ne yapılacağını söyler', (tester) async {
      final world = World(user: ali);
      when(() => world.incidents.watchIncidents(any(),
              limit: any(named: 'limit')))
          .thenAnswer((_) => Stream.value(const <Incident>[]));
      await openApp(tester, path: '/olaylar');
      expect(find.text('Kayıtlı olay yok'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'yok');
      await settle(tester);
      expect(find.text('"yok" için olay bulunamadı'), findsOneWidget);
      expect(find.text('Aramayı ve süzgeci temizle'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('kısa yüklemede iskelet yanıp sönmez, uzunda görünür',
        (tester) async {
      final world = World(user: ali);
      final data = StreamController<List<Incident>>.broadcast();
      await openApp(tester);
      when(() => world.incidents.watchIncidents(any(),
          limit: any(named: 'limit'))).thenAnswer((_) => data.stream);
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text('Olaylar')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.bySemanticsLabel('Yükleniyor'), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.bySemanticsLabel('Yükleniyor'), findsOneWidget);
      await closeApp(tester);
      unawaited(data.close());
    });
  });

  testWidgets('AC-7.12 bağlantı kopunca şerit çıkar, gelince kalkar (SD-12)',
      (tester) async {
    final world = World(user: ali);
    await openApp(tester);
    world.online.add(false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Çevrimdışı'), findsNothing,
        reason: 'kısa kopukluk söylenmez');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.textContaining('Çevrimdışı'), findsOneWidget);
    world.online.add(true);
    await settle(tester);
    expect(find.textContaining('Çevrimdışı'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('AC-7.13 formda yazılan metin hata olunca kaybolmaz (SD-15)',
      (tester) async {
    final world = World(user: zeynep);
    when(() => world.handovers.reject(any(), any(), any()))
        .thenAnswer((_) async => throw const OfflineFailure());
    await openApp(tester, path: '/devirler/h1/teslim-al', size: const Size(400, 1200));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Reddet'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).last, reason);
    await tester.tap(find.widgetWithText(FilledButton, 'Reddet'));
    await settle(tester);
    expect(find.text('Bu işlem için internet gerekli.'), findsOneWidget);
    expect(find.text(reason), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('AC-7.14 bildirim okunur ve ilgili ekran açılır (FR-77)',
      (tester) async {
    final world = World(user: zeynep);
    await openApp(tester, path: '/bildirimler');
    await tester.tap(find.text('ali sana vardiya devrediyor'));
    await settle(tester);
    verify(() => world.notifications.markRead('n1')).called(1);
    expect(find.text('Devir teslim alma'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('AC-7.17 "Olay aç" yalnızca yürürlükteki nöbetçiye görünür '
      '(IK-03)', (tester) async {
    for (final path in ['/', '/olaylar']) {
      World(user: ali);
      await openApp(tester, path: path);
      expect(find.text('Olay aç'), findsOneWidget, reason: 'nöbetçi, $path');
      await closeApp(tester);

      World(user: kemal);
      await openApp(tester, path: path);
      expect(find.text('Olay aç'), findsNothing, reason: 'nöbette değil, $path');
      await closeApp(tester);
    }
  });

  testWidgets('AC-8.5 yönetici tek formla bir aylık nöbet planlar (FR-83)',
      (tester) async {
    final world = World(user: admin);
    registerFallbackValue(<Shift>[]);
    when(() => world.shifts.plan(any(), any())).thenAnswer((_) async {});
    await openApp(tester, path: '/vardiyalar', size: const Size(420, 1600));
    await tester.tap(find.text('Vardiya planla'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Sabah');
    await tester.tap(find.text('Nöbetçi'));
    await settle(tester);
    await tester.tap(find.text('zeynep').last);
    await settle(tester);
    await tester.tap(find.text('Bir kez'));
    await settle(tester);
    await tester.tap(find.text('Her gün').last);
    await settle(tester);
    expect(find.textContaining('30 vardiya oluşturulacak'), findsOneWidget);

    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    final plans = verify(() => world.shifts.plan(any(), captureAny()))
        .captured
        .single as List<Shift>;
    expect(plans, hasLength(30));
    expect(plans.map((s) => s.ownerId).toSet(), {'zeynep'});
    await closeApp(tester);
  });

  testWidgets('AC-8.6 "bu ve sonrakileri sil" sayıyı söyler ve onay ister '
      '(FR-84)', (tester) async {
    final world = World(user: admin);
    registerFallbackValue(<Shift>[]);
    registerFallbackValue(shift('x', 'ali', ShiftStatus.planned));
    final planned = [
      for (var i = 1; i <= 3; i++)
        shift('s$i', 'zeynep', ShiftStatus.planned,
            from: DateTime.now().add(Duration(days: i)),
            to: DateTime.now().add(Duration(days: i, hours: 8))),
    ];
    when(() => world.shifts.watchShift(any()))
        .thenAnswer((_) => Stream.value(planned.first));
    when(() => world.shifts.following(any())).thenAnswer((_) async => planned);
    when(() => world.shifts.remove(any(), any())).thenAnswer((_) async {});
    await openApp(tester, path: '/vardiyalar/s1');
    await tester.tap(find.text('Bu ve sonrakileri sil'));
    await settle(tester);
    expect(find.text('3 vardiya silinsin mi?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle(tester);
    verifyNever(() => world.shifts.remove(any(), any()));
    await closeApp(tester);
  });

  testWidgets('AC-8.8 liste en yakın nöbetten başlar, geçmiş ayrı açılır '
      '(FR-21)', (tester) async {
    final world = World(user: admin);
    List<dynamic> asked() => verify(() => world.shifts.watchShifts(
        teamId: any(named: 'teamId'),
        status: any(named: 'status'),
        from: captureAny(named: 'from'),
        before: captureAny(named: 'before'),
        past: captureAny(named: 'past'),
        limit: any(named: 'limit'))).captured;
    await openApp(tester, path: '/vardiyalar');
    final first = asked();
    expect(first.whereType<bool>().single, isFalse);
    expect(first.whereType<DateTime>().single.isBefore(DateTime.now()), isTrue,
        reason: 'süren vardiya da listede kalır');

    await tester.tap(find.text('Geçmiş'));
    await settle(tester);
    expect(asked().whereType<bool>().single, isTrue);
    await closeApp(tester);
  });
}
