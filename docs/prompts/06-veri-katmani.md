# 06 – Veri Katmanı ve Kimlik Doğrulama

**Amaç:** Domain kurallarını Firestore işlemlerine bağlamak ve sonucu gerçek güvenlik kurallarına karşı uçtan uca denemek.

**Bağlam:** `docs/03-technical-architecture.md` (bölüm 2 – 6), `docs/04-database-design.md` (bölüm 3 – 5), `docs/06-authentication-authorization.md` (bölüm 1), P-4.x, P-5.1.

## Promptlar

### P-6.1 – Arayüzler ve hata türleri

```text
lib/domain/repositories altında veri kaynağı arayüzlerini yaz. Ekranların göreceği tek tür
domain modelidir; Firestore türü dışarı sızmaz. lib/core/failures.dart içinde docs/03 bölüm
6'daki hata türlerini yaz. Her hatadan kullanıcı metni üreten tek bir fonksiyon olsun.
```

### P-6.2 – Store, Tx ve dönüştürücüler

```text
- Store.run: birbirine bağlı okuma ve yazmaları tek transaction'da yapar, 10 saniyede zaman
  aşımına uğrar, Firebase hatasını bizim hata türüne çevirir. İçeride fırlatılan
  RuleViolation platform katmanında sarılsa bile çağırana aynen ulaşır.
- Tx: denetim kaydı, zaman çizelgesi, zincir halkası ve bildirim yazan yardımcılar.
- Zaman alanları yalnızca sunucu zamanıdır.
```

### P-6.3 – Oturum, kişiler ve ekipler

```text
- Oturum akışı: yükleniyor, çıkış yapılmış, onay bekliyor, giriş yapılmış. Hesap pasifse
  oturum kapatılır ve nedeni giriş ekranına taşınır (SD-21).
- Auth hesabı açılıp kullanıcı belgesi yazılamadıysa sonraki girişte belge tamamlanır.
- Giriş hataları tek mesajdır; şifre sıfırlama kayıtsız adreste de aynı sonucu verir (TH-11).
- Rol tanımları ilk admin girişinde bir kez yazılır.
```

### P-6.4 – Vardiya deposu

```text
Çakışma denetimi için nöbetçinin diğer vardiyalarını işlemden önce sorgula, planı işlem içinde
okunan güncel ekip ve kullanıcıyla doğrula.
```

### P-6.5 – Devir teslim deposu

```text
Her işlem docs/04 bölüm 5'teki belgeleri birlikte yazar. Kararı HandoverPolicy verir; depo
yalnızca okur ve yazar.
- Devir başlatılmadan önce, nöbetçinin vardiya listesinde olmayan açık olaylarını listeye bağla.
- Ardıl vardiya yoksa yöneticilere bildirim gönder, sonra SD-06 ihlalini fırlat.
- Reddi, karar verebilecek kıdemli analistlere bildir; yoksa yöneticilere (SD-07).
```

### P-6.6 – Olay, kanıt, eskalasyon, playbook ve kayıt depoları

```text
Aynı düzende yaz. Canlı not kaydedilince, olay devirdeyse taslak kalem de güncellenir. Olay
kapanınca vardiya listesi, devir kalemi ve ret eskalasyonu aynı işlemde sonuçlanır.
```

### P-6.7 – Bağımlılık kaydı

```text
lib/core/di.dart, data ile presentation katmanlarının buluştuğu tek yerdir.
```

### P-6.8 – Uçtan uca senaryo

```text
test/e2e altında, sahte nesne kullanmadan, Auth ve Firestore emülatörüne bağlanan bir senaryo
yaz. Aynı uygulama arka arkaya altı farklı kişi olarak giriş yapsın; kayıttan rapora kadar
bütün akış gerçek güvenlik kurallarından geçsin.
```

## Kabul Kriterleri

- **AC-6.1** Kayıt olan kişi onay bekler, onaylanınca oturumu kendiliğinden açılır (FR-01, FR-07).
- **AC-6.2** Yanlış şifre ile kayıtsız e-posta aynı mesajı verir (FR-03).
- **AC-6.3** Başlatma, gönderme, kabul, ret, üç karar ve tamamlama gerçek kurallardan geçer.
- **AC-6.4** Devir sürerken açılan, önemi değişen ve kapanan olay devri doğru günceller (SD-02, SD-03, SD-27).
- **AC-6.5** Nöbet dışında üstlenilen olay sonraki devirde yer alır (IK-04).
- **AC-6.6** Pasifleştirilen kişi giriş yapamaz ve nedenini görür (SD-21).
- **AC-6.7** Teknik hata kodu kullanıcıya gösterilmez (KG-12).
- **AC-6.8** Ekranlar Firebase'i ve veri katmanını içe aktarmaz; veri katmanı ekranları içe aktarmaz (KG-13).

## Sınır Durumlar

- Dinleyici önce önbellekteki eski değeri verebilir; yazma kararları işlem içindeki okumayla verilir.
- Sunucunun onaylamadığı kullanıcı belgesi oturum durumu sayılmaz.

## Kapsam Dışı

- Ekranlar: küme 07.
- Çıkışta diskteki önbelleğin silinmesi (KG-08) Android'e özgüdür; telefonda elle doğrulanır.

## Çıktılar

`lib/data/**`, `lib/domain/repositories/**`, `lib/core/**`, `test/e2e/**`, `test/core/failures_test.dart`
