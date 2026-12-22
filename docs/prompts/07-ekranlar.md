# 07 – Ekranlar

**Amaç:** docs/05'teki 20 ekranı, role göre yönlendirmeyi ve ortak görünümleri yazmak; her ekranı sahte depolarla ve gerçek kurallara karşı denemek.

**Bağlam:** `docs/05-ui-ux-guidelines.md`, `docs/02-functional-requirements.md` (bölüm 4, 6, 7), P-6.x.

## Promptlar

### P-7.1 – Tema ve ortak parçalar

```text
- core/theme.dart: docs/05 bölüm 8'deki renkler, açık ve koyu tema, boşluk ölçeği.
- shared/: durum adlarının Türkçesi ve tarih biçimi; yükleniyor, hata, boş görünümü; önem
  etiketi; işlem sürerken kilitlenen düğme; alttan açılan form.
- Akış dinleyen tek bir Cubit (StreamCubit) ve 20'şer büyüyen hâli (PagedCubit) yaz; ekranlar
  bunları kullanır, her liste için ayrı sınıf türetme.
- 300 ms'den kısa yüklemede hiçbir şey gösterme (KG-04).
- Formdaki hata formun içinde yazar ve yazılan metin kaybolmaz.
```

### P-7.2 – Oturum, yönlendirme ve ekran çerçevesi

```text
- redirectFor(oturum, yol): yükleniyor, çıkış, onay bekliyor ve role göre izin.
- Her ekran AppPage içinde açılır: başlık, bildirim zili, role göre menü, çevrimdışı şeridi.
- Menü, roles koleksiyonundan okunur; 600 dp ve üstünde yan menüye döner.
- E-01, E-02, E-03 ve "Yetkiniz yok" görünümü.
```

### P-7.3 – Panel (E-04)

```text
Panelin en üstünde tek iş durur: kullanıcının şimdi yapması gereken. Hangisi olduğunu saf Dart
bir fonksiyon (NextTask) belirlesin ve testi olsun. Altında yürürlükteki vardiya, kalan süre ve
üstündeki açık olaylar. Kıdemli analist, nöbette olmayan kişide kalan olayları da görür (SD-05).
Yönetici ve denetçi, ekiplerin durumunu görür.
```

### P-7.4 – Vardiya ve devir ekranları (E-05 – E-09)

```text
docs/05 bölüm 5 ve 6'ya birebir uy. "Tümünü kabul et" ve "kalemi çıkar" düğmesi yazma.
Kapalı bir düğmenin nedeni ekranda yazsın. Kalem kartı; hazırlama, teslim alma, karar ve geçmiş
ekranlarında aynı bileşendir.
```

### P-7.5 – Olay ekranları (E-10 – E-12)

```text
Arama yazarken 350 ms bekle. Olay detayında yalnızca kişinin yapabileceği işlemler görünsün.
Zaman çizelgesinde son devirden beri olanlar ayrı başlıkta dursun (FR-42).
```

### P-7.6 – Kanıt, karar ve playbook ekranları (E-13 – E-16)

```text
Kanıt ekranı dosya istemediğini açıkça söylesin. Karar ekranında taraf olan kişiye düğme yerine
neden yazılsın (IK-12). Playbook adımları satır satır yazılsın.
```

### P-7.7 – Bildirim, yönetim, rapor ve profil ekranları (E-17 – E-20)

```text
Yöneticinin kendi satırında düzenleme düğmesi olmasın (SD-20). Hesaplanamayan değer "—" görünsün.
```

### P-7.8 – Ekran testleri

```text
- Bütün ekranları 360, 600 ve 840 dp'de ve %200 yazıda aç; taşma olmamalı (KG-06).
- Bütün ekranlarda açık ve koyu temada dokunma alanı, düğme adı ve karşıtlık denetimi (KG-05).
- Kabul kriterlerindeki davranışların testi.
- test/e2e/uygulama.dart: uygulamayı emülatöre bağlar; ekranlar gerçek kurallarla denenir.
```

## Kabul Kriterleri

- **AC-7.1** 360, 600, 840 dp ve %200 yazıda hiçbir ekranda taşma yoktur (KG-06).
- **AC-7.2** Dokunma alanı en az 48 dp, her düğmenin adı var, karşıtlık yeterli; iki temada (KG-05).
- **AC-7.3** Onaysız, pasif ve yetkisiz kullanıcı doğru ekranı görür (FR-07, FR-13, SD-21).
- **AC-7.4** Menü role göre değişir (FR-12).
- **AC-7.5** Giriş hatası hesabın varlığını ele vermez (TH-11).
- **AC-7.6** Toplu kabul yoktur; geri okuma alanı yalnızca önemli kalemdedir (IK-07, IK-08).
- **AC-7.7** Art arda basış tek istek gönderir (SD-14).
- **AC-7.8** Kural ihlali, kuralın kendi metniyle ve kod gösterilmeden görünür (KG-12).
- **AC-7.9** Kalemsiz devir, onay kutusu işaretlenmeden devralınamaz (SD-01).
- **AC-7.10** Karar seçenekleri role, taraf olmaya ve düzeltme sayısına göre değişir (IK-10 – IK-12).
- **AC-7.11** Yükleniyor, boş, sonuçsuz arama ve hata ayrı görünür (SD-22).
- **AC-7.12** Bağlantı kopunca şerit çıkar, gelince kalkar (SD-12).
- **AC-7.13** Kaydetme başarısız olursa yazılan metin korunur (SD-15).
- **AC-7.14** Bildirim okunur ve ilgili ekranı açar (FR-77).
- **AC-7.15** Panel, her role kendi sıradaki işini gösterir.
- **AC-7.16** "Nöbette olmayan kişide açık olay" uyarısı, süren devirde gelen nöbetçinin kabul ettiği olay için çıkmaz (SD-05).
- **AC-7.17** "Olay aç" düğmesi yalnızca yürürlükteki nöbetçiye görünür (IK-03).

## Sınır Durumlar

- Çıkış sırasında ekranlar kapanana kadar son kullanıcı bilgisi geçerli kalır.
- Rehber yüklenemezse adlar "—" görünür, ekran çalışır.

## Kapsam Dışı

- Anlık bildirim (push): sunucu kodu gerektirir, ücretsiz planda yok.
- İngilizce arayüz.

## Çıktılar

`lib/app.dart`, `lib/main.dart`, `lib/core/{theme,router}.dart`, `lib/presentation/**`, `test/presentation/**`, `test/support/**`
