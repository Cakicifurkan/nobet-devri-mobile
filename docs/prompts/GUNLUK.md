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

## 22.12.2026 – Küme 04, olay, vardiya, kanıt ve playbook kuralları

- **Prompt:** P-4.1 – P-4.6
- **Araç:** Claude Opus 5.6
- **Çıktı:** `lib/domain/models/**`, `lib/domain/policies/**`, `lib/domain/validation/**`, `test/domain/**`
- **İncelemede bulunanlar ve düzeltmeler:**
  1. Devir sürerken olayın önemi yükselirse ne olacağı yazılmamıştı. Kalem eski önemde kalsa geri okuma istenmezdi. SD-27 eklendi.
  2. Gelen nöbetçi değişince (SD-05) önceki kişinin kabul ettiği olaylar yeni nöbetçinin vardiya listesinde kalıyordu; sonraki devir IK-04'e takılırdı. Liste boşaltılıyor.
  3. Süren bir devrin hedefi olan vardiya silinebiliyordu. `incomingHandoverId` alanı eklendi.
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 62/62.

## 22.12.2026 – Küme 05, güvenlik kuralları

- **Prompt:** P-5.1, P-5.2
- **Araç:** Claude Opus 5.6
- **Çıktı:** `firestore.rules`, `firestore.indexes.json`, `test/rules/**`
- **İncelemede bulunanlar ve düzeltmeler:**
  1. Kurallar 50 kalemin önemini oluşturma anında olayla karşılaştıramıyor (belge sınırı). Saldırgan kritik kalemi LOW yazıp geri okumadan kaçabilirdi. Önem, kabul anında olaydan yeniden okunuyor.
  2. Kıdemli analistin nöbet dışında üstlendiği olay, sonraki nöbetinde devir listesine girmiyordu. Listeye bağlama işlemi eklendi.
  3. Belge erişim bütçesi hesaptan ölçüme döndü: sınır emülatörde ayrıca denendi, bütün işlemler içinde kalıyor.
  4. İlk çalıştırmada 64 testten 1'i kaldı. Hata testteydi: adminin rolünü yine "admin" yapmaya çalışıyordu, yani hiçbir şey değişmiyordu. Test düzeltildi.
- **Doğrulama:** Firestore emülatörü 1.19.8, 64/64.

## 22.12.2026 – Küme 06, veri katmanı ve kimlik doğrulama

- **Prompt:** P-6.1 – P-6.8
- **Araç:** Claude Opus 5.6
- **Çıktı:** `lib/data/**`, `lib/domain/repositories/**`, `lib/core/**`, `test/e2e/**`
- **Uçtan uca senaryonun bulduğu hatalar ve düzeltmeler:**
  1. Kayıttan hemen sonra çıkış yapan kişinin kullanıcı belgesi sunucuya hiç ulaşmıyordu; uygulama yerel kopyayı görüp "kayıt tamam" sayıyordu. Artık sunucunun onayladığı belge bekleniyor.
  2. Gelen nöbetçi değiştikten sonra (SD-05), önceki kişide kalan olay yeni nöbetçiye atanamıyordu. Güvenlik kuralı eski ve yeni listenin aynı vardiya olabileceğini hesaba katmıyordu. Kural düzeltildi, testi eklendi.
  3. Senaryonun kendisi önbellekteki eski değeri okuyup yanlış yere hata verdi; bekleme eklendi.
- **Doğrulama:** Senaryo 18/18 adım, kural testleri 65/65.

## 22.12.2026 – Küme 07, ekranlar

- **Prompt:** P-7.1 – P-7.8
- **Araç:** Claude Opus 5.6
- **Çıktı:** `lib/presentation/**`, `lib/core/{theme,router}.dart`, `test/presentation/**`
- **İncelemede bulunanlar ve düzeltmeler:**
  1. Ekran okuyucu, seçilebilir metinleri yazı alanı sanıyordu ve bunlar 48 dp'den küçüktü. Erişilebilirlik testi yakaladı; düz metne çevrildi, özet değerlerinin yanına kopyalama düğmesi kondu.
  2. %200 yazıda giriş ekranının başlığı taşıyordu. Düzeltildi.
  3. Devir hazırlama ekranında aşağı kayınca kaç kalemin hazır olduğu görünmüyordu. İlerleme, gönder düğmesinin üstüne taşındı.
  4. İki bölmeli görünüm, yan menünün genişliği hesaba katılmadığı için 840 dp'de açılmıyordu. Düzeltildi.
  5. Koyu temada düğme yazısının karşıtlığı artırıldı.
- **Doğrulama:** 116 test geçiyor. Uygulamanın kendisi emülatöre bağlanıp ekrandan 20 adımla denendi: giriş, devir hazırlama, eksik kalemle gönderme denemesi, geri okuma, ret, karar, devralma, olay açma, arama, başvuru onayı, denetim kaydı, çıkış.

## 22.12.2026 – Emülatörde ilk deneme (gerçek Firebase projesi)

- **Deneyen:** Öğrenci. Android emülatörü, dört hesap: yönetici, Ali, Zeynep, Kemal.
- **Bulunanlar ve düzeltmeler:**
  1. Öğrencinin Kemal hesabından aldığı ekran görüntüsünde, Zeynep'in az önce kabul ettiği olay "Nöbette olmayan kişide açık olay var" başlığı altında çıkıyordu. Zeynep devri alan kişi olduğu için uyarı yanlıştı ve kıdemli analisti olayı elinden almaya yönlendiriyordu. Panel artık süren devrin gelen nöbetçisini de nöbette sayıyor. AC-7.16 eklendi.
  2. İlk yönetici konsoldan elle tanımlanırken `status` alanı `role` alanından önce değişirse uygulama rolsüz ama etkin bir hesapla karşılaşıyordu. Böyle bir hesap artık bekleme ekranında kalıyor.
  3. Nöbette olmayan Kemal de "Olay aç" düğmesini görüyordu; formu doldurup sonunda ret alacaktı. Düğme artık yalnızca yürürlükteki nöbetçiye görünüyor. AC-7.17 eklendi.
  4. Öğrenci vardiya planlamayı kullanışsız buldu: iki kişinin bir aylık nöbeti için form 60 kez doldurulacaktı. P-8.1 ile yinelenen plan (FR-83) ve toplu silme (FR-84) eklendi.
  5. Dördüncü madde yapılırken fark edildi: plan önceden dolunca, başlatılmadan geçmişte kalan vardiyalar "sıradaki" sanılacak ve devir eski güne yapılacaktı. SD-29 eklendi.
  6. Ekran görüntüsünde fark edildi: liste en ileri tarihten başlıyordu, bir aylık planda bugünün nöbeti dibe düşerdi. Liste en yakından başlatıldı, "Geçmiş" ayrıldı (AC-8.8); iki yeni dizin gerekti.
- **Neden testler yakalamadı:** Ekran testlerinde Kemal'in panelinde devir sürerken kabul edilmiş bir olay yoktu; taşma ve erişilebilirlik sınanıyordu, uyarının doğruluğu sınanmıyordu.
