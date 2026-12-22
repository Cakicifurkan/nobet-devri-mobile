# Prompt Günlüğü

Hangi prompt ne üretti, incelemede ne bulundu, ne düzeltildi. En yeni kayıt en altta.

## 22.12.2026 – Küme 01, gereksinimler (1. sürüm)

- **Prompt:** P-1.1 – P-1.5 (ilk hâli)
- **Araç:** Claude Opus 5.6
- **Çıktı:** Yalnızca prompt taslağı; doküman üretilmedi.
- **İnceleme:** Öğrenci taslağı yüzeysel buldu ve geri çevirdi. Devir teslim ayrıntılıydı, diğer dokuz modül tek satırdı. Kalite gereksinimi, yetki matrisi ve tehdit analizi yoktu.
- **Sonuç:** Küme baştan yazıldı.

## 22.12.2026 – Küme 01, gereksinimler (2. sürüm)

- **Prompt:** P-1.1 – P-1.11
- **Araç:** Claude Opus 5.6
- **Çıktı:** `docs/01-project-overview.md`, `docs/02-functional-requirements.md`
- **İncelemede bulunanlar ve düzeltmeler:**
  1. Devir notunun vardiya sonunda yazılması isteniyordu. Kaynak makale, sona kalan notun aceleye geldiğini gösteriyor. Canlı devir notu eklendi.
  2. SD-05 devri admine tamamlatıyordu, IK-15 ise yalnızca gelen nöbetçiye izin veriyordu. SD-05 değiştirildi, IK-20 genişletildi.
  3. P-1.11 öz denetimi: IK-02, IK-06, IK-16, IK-24, IK-27 ve IK-28 hiçbir gereksinime bağlı değildi. İlgili FR satırlarına ve durum tablosuna bağlandı.
- **Onay:** Öğrenci, 22.12.2026.

## 22.12.2026 – Küme 02, tasarım

- **Prompt:** P-2.1 – P-2.4
- **Araç:** Claude Opus 5.6
- **Çıktı:** `docs/03` – `docs/06`
- **İncelemede bulunanlar:** Belge erişim bütçesi (06, bölüm 5) hesapla bulundu, emülatörde henüz sınanmadı.

## 22.12.2026 – Küme 03, devir teslim çekirdeği

- **Prompt:** P-3.1 – P-3.4
- **Araç:** Claude Opus 5.6
- **Çıktı:** `lib/domain/**`, `test/domain/handover_policy_test.dart`, `test/architecture_test.dart`
- **İncelemede bulunanlar ve düzeltmeler:**
  1. IK-12 açığı: gelen nöbetçi değiştirilince, kalemi reddeden eski nöbetçi taraf sayılmıyor ve kendi reddine karar verebiliyordu. Kaleme `rejectedBy` alanı eklendi; prompt, veri modeli ve yetki dokümanı güncellendi, testi yazıldı.
  2. İzlenebilirlik betiği IK-01 ihlalinin sınanmadığını gösterdi. Test eklendi.
- **Doğrulama:** `flutter test` 23/23 geçti (Flutter 3.47.5, Dart 3.13.4). `flutter analyze` önce klasör adındaki Türkçe karakter yüzünden çöktü; `tool/dogrula.bat` bunu aşacak şekilde düzeltildi. Sonraki çalıştırmada testte kullanılmayan bir içe aktarma bulundu ve silindi; denetim temiz.
