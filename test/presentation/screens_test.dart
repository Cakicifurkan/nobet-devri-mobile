// P-7.8
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';

import '../support/app_harness.dart';
import '../support/fixtures.dart';

/// docs/05 bölüm 2'deki oturum gerektiren 17 ekran.
final screens = <String, (String, AppUser)>{
  'E-04 panel': ('/', zeynep),
  'E-05 vardiya listesi': ('/vardiyalar', admin),
  'E-06 vardiya detayı': ('/vardiyalar/gece', admin),
  'E-07 devir hazırlama': ('/devirler/h1/hazirla', ali),
  'E-08 devir teslim alma': ('/devirler/h1/teslim-al', zeynep),
  'E-09 devir geçmişi': ('/devirler', denetci),
  'E-10 olay listesi': ('/olaylar', ali),
  'E-11 olay detayı': ('/olaylar/i1', ali),
  'E-12 olay formu': ('/olaylar/yeni', ali),
  'E-13 kanıt ve zinciri': ('/olaylar/i1/kanitlar', ali),
  'E-14 kararlar': ('/kararlar', kemal),
  'E-15 playbook listesi': ('/playbooklar', kemal),
  'E-16 playbook çalıştırma': ('/olaylar/i1/playbook', ali),
  'E-17 bildirimler': ('/bildirimler', ali),
  'E-18 yönetim': ('/yonetim', admin),
  'E-19 rapor ve denetim': ('/raporlar', admin),
  'E-20 profil': ('/profil', ali),
};

void main() {
  group('AC-7.1 hiçbir ekranda taşma yok (KG-06)', () {
    for (final MapEntry(key: name, value: (path, user)) in screens.entries) {
      testWidgets(name, (tester) async {
        for (final (size, scale) in const [
          (Size(360, 800), 1.0),
          (Size(600, 960), 1.0),
          (Size(840, 1200), 1.0),
          (Size(360, 800), 2.0), // KG-05: %200 yazı
        ]) {
          World(user: user);
          await openApp(tester, path: path, size: size, textScale: scale);
          expect(tester.takeException(), isNull,
              reason: '$name, ${size.width.toInt()} dp, yazı x$scale');
          await closeApp(tester);
        }
      });
    }

    for (final (name, path) in const [
      ('E-01 giriş', '/giris'),
      ('E-02 kayıt', '/kayit'),
    ]) {
      testWidgets(name, (tester) async {
        for (final scale in [1.0, 2.0]) {
          World(user: null);
          await openApp(tester, path: path, textScale: scale);
          expect(tester.takeException(), isNull);
          await closeApp(tester);
        }
      });
    }
  });

  group('AC-7.2 erişilebilirlik: dokunma alanı, karşıtlık, ad (KG-05)', () {
    for (final MapEntry(key: name, value: (path, user)) in screens.entries) {
      testWidgets(name, (tester) async {
        final handle = tester.ensureSemantics();
        for (final brightness in Brightness.values) {
          World(user: user);
          await openApp(tester, path: path, brightness: brightness);
          await expectLater(
              tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await closeApp(tester);
        }
        handle.dispose();
      });
    }
  });
}
