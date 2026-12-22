# 02 – Gereksinimler

> Üreten promptlar: `P-1.2` – `P-1.10` · Kaynak: `docs/prompts/01-gereksinimler.md`

Bu dosya projenin tek kural kaynağıdır. Kod ile bu dosya çelişirse önce burası düzeltilir, sonra kod.

**Öncelik:** Zorunlu, Olmalı, Olabilir (süre kalırsa).
**Doğrulama:** Birim (birim testi), Kural (Firestore kural testi), Widget (widget testi), Elle.

---

## 1. Fonksiyonel gereksinimler

### 1.1 Kimlik ve Rol

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-01 | Kayıt formu gönderildiğinde sistem, e-posta ve şifreyle `PENDING_APPROVAL` durumunda ve rolsüz bir hesap açar. | Kayıt olan herkes olay verisine erişmesin | Herkes | Zorunlu | Kural |
| FR-02 | Doğru e-posta ve şifre girildiğinde sistem, kullanıcıyı durumuna uygun ilk ekrana götürür. | Pasif ya da onaysız kullanıcı panele düşmesin | Herkes | Zorunlu | Widget |
| FR-03 | Eğer giriş bilgisi yanlış olursa sistem, e-postanın kayıtlı olup olmadığını belirtmeyen tek bir hata mesajı gösterir. | Kayıtlı hesaplar yoklanamasın (TH-11) | Herkes | Zorunlu | Widget |
| FR-04 | Şifre sıfırlama istendiğinde sistem, girilen adrese sıfırlama e-postası gönderir. | Şifresini unutan nöbetçi dışarıda kalmasın | Herkes | Zorunlu | Elle |
| FR-05 | Uygulama yeniden açıldığında sistem, geçerli oturumu şifre istemeden sürdürür. | Nöbette her açılışta giriş zaman kaybettirir | Herkes | Zorunlu | Elle |
| FR-06 | Çıkış seçildiğinde sistem, oturumu ve yerel önbelleği siler. | Ortak cihazda veri kalmasın (KG-08) | Herkes | Zorunlu | Elle |
| FR-07 | Hesap `PENDING_APPROVAL` olduğu sürece sistem, yalnızca "onay bekliyor" ekranını gösterir. | Rolsüz kullanıcı veri görmesin (SD-18) | Onaysız kullanıcı | Zorunlu | Widget |
| FR-08 | Admin bir başvuruyu onayladığında sistem, hesaba seçilen rolü ve ekibi verip durumunu `ACTIVE` yapar. | Yetki tek elden verilir | admin | Zorunlu | Kural |
| FR-09 | Admin bir başvuruyu reddettiğinde sistem, hesabı `DISABLED` yapar. | Reddedilen başvuru listede asılı kalmasın | admin | Zorunlu | Kural |
| FR-10 | Admin başka bir kullanıcının rolünü ya da ekibini değiştirdiğinde sistem, yeni yetkiyi sonraki ilk istekte uygular. | Görev değişikliği gecikmesin | admin | Zorunlu | Kural |
| FR-11 | Admin başka bir kullanıcıyı pasifleştirdiğinde ya da yeniden etkinleştirdiğinde sistem, hesabın durumunu değiştirir. | Ayrılan kişi erişemesin, kaydı da silinmesin (IK-27) | admin | Zorunlu | Kural |
| FR-12 | Sistem, menüyü ve ekranları kullanıcının rolüne göre gösterir. | Kullanamayacağı işlem kişiyi yanıltmasın | Herkes | Zorunlu | Widget |
| FR-13 | Eğer kullanıcı yetkisi olmayan bir ekrana ulaşırsa sistem, "yetkiniz yok" ekranını gösterir. | Boş ya da hatalı ekran görünmesin | Herkes | Zorunlu | Widget |
| FR-14 | Kullanıcı profilini kaydettiğinde sistem, yalnızca ad ve tema tercihini günceller. | Kişi kendi yetkisini değiştiremesin (IK-26) | Herkes | Zorunlu | Kural |

### 1.2 Ekip ve Vardiya

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-15 | Admin formu kaydettiğinde sistem, yeni bir ekip oluşturur. | Vardiya ve olay bir ekibe bağlıdır | admin | Zorunlu | Kural |
| FR-16 | Admin bir ekibin adını değiştirdiğinde sistem, yeni adı bütün ekranlarda gösterir. | Kurum yapısı değişir | admin | Olmalı | Elle |
| FR-17 | Admin yürürlükte vardiyası olmayan bir ekibi arşivlediğinde sistem, ekibi seçim listelerinden çıkarır. | Geçmişi silmeden kapatmak | admin | Olabilir | Kural |
| FR-18 | Admin ekip, nöbetçi, başlangıç ve bitiş girip kaydettiğinde sistem, `PLANNED` durumunda bir vardiya oluşturur. | Devir için adı belli bir ardıl nöbetçi gerekir (IK-02) | admin | Zorunlu | Kural |
| FR-19 | Vardiya `PLANNED` olduğu sürece sistem, adminin onu değiştirmesine ve silmesine izin verir. | Yürürlükteki ve geçmiş vardiya bozulmasın | admin | Zorunlu | Kural |
| FR-20 | Ekibin hiç yürürlükte vardiyası yokken nöbetçi başlattığında sistem, ilk vardiyayı devirsiz `ACTIVE` yapar. | İlk vardiyanın öncülü yoktur (SD-10) | Nöbetçi | Zorunlu | Birim |
| FR-21 | Sistem, vardiyaları ekip, tarih aralığı ve duruma göre süzülebilen bir listede gösterir; en yakın nöbet önce gelir, geçmiş ayrı açılır. | Plan ve geçmiş tek yerden, ekip sınırı içinde görülür (IK-28) | Herkes | Zorunlu | Widget |
| FR-22 | Vardiya seçildiğinde sistem, nöbetçisini, zamanlarını, durumunu ve bağlı devri gösterir. | Kimin ne zaman sorumlu olduğu bilinir | Herkes | Zorunlu | Widget |
| FR-23 | Sistem, panelde yürürlükteki vardiyayı, nöbetçisini ve kalan süreyi gösterir. | "Şu an kim nöbette?" sorusunun cevabı | Herkes | Zorunlu | Widget |
| FR-24 | Devir sürdüğü sürece sistem, adminin gelen nöbetçiyi gerekçeyle değiştirmesine izin verir. | Gelmeyen kişi ekibi kilitlemesin (SD-04) | admin | Zorunlu | Kural |
| FR-83 | Admin tekrar ve son gün seçtiğinde sistem, uygun her gün için aynı saatlerde ayrı bir `PLANNED` vardiya oluşturur. | Aynı nöbeti her gün tutan kişi için form tekrar tekrar doldurulmasın (öğrenci denemesi, 22.12.2026) | admin | Zorunlu | Birim |
| FR-84 | Admin "bu ve sonrakileri sil" seçip onayladığında sistem, aynı kişinin aynı adlı sonraki planlarını birlikte siler. | Düzen değişince ya da kişi ayrılınca plan kolayca kaldırılsın | admin | Olmalı | Birim |

### 1.3 Devir Teslim

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-25 | Olay açık olduğu sürece sistem, olay sorumlusunun canlı devir notunu güncellemesine izin verir. | Yazma yükü vardiya sonuna yığılmasın | Olay sorumlusu | Zorunlu | Kural |
| FR-26 | Sistem, canlı devir notunun son güncellenme zamanını gösterir. | Notun tazeliği görülür | Herkes | Zorunlu | Widget |
| FR-27 | Eğer olayda nottan sonra bir hareket olursa sistem, notu "güncel değil" olarak işaretler. | Bayat notla devir yapılmasın | Herkes | Zorunlu | Birim |
| FR-28 | Nöbetçi devri başlattığında sistem, sorumluluğundaki her açık olay için canlı nottan dolu bir kalem oluşturur. | Hiçbir olay unutulmasın (IK-04) | Giden nöbetçi | Zorunlu | Birim |
| FR-29 | Devir `DRAFT` olduğu sürece sistem, giden nöbetçinin kalemleri ve genel vardiya notunu düzenlemesine izin verir. | Olay dışı bilgi de aktarılır | Giden nöbetçi | Zorunlu | Kural |
| FR-30 | Eğer bir kalemin zorunlu alanı boş olursa sistem, devri göndermez ve eksik kalemi gösterir. | Boş devir, devir değildir (IK-05) | Giden nöbetçi | Zorunlu | Birim |
| FR-31 | Giden nöbetçi devri gönderdiğinde sistem, kalemleri `PENDING` yapıp gelen nöbetçiye bildirim oluşturur. | Gelen kişi haberdar olur | Giden nöbetçi | Zorunlu | Birim |
| FR-32 | Giden nöbetçi taslağı iptal ettiğinde sistem, devri `CANCELLED`, vardiyayı `ACTIVE` yapar. | Yanlış başlatılan devir geri alınır | Giden nöbetçi | Zorunlu | Birim |
| FR-33 | Devir `DRAFT` olduğu sürece sistem, gelen nöbetçiye taslağı salt okunur gösterir. | Gelen kişi bağlamı erken görür | Gelen nöbetçi | Olmalı | Widget |
| FR-34 | Gelen nöbetçi bir kalemi kabul ettiğinde sistem, olayın sorumluluğunu ona geçirir. | Sorumluluk kabulle geçer (IK-13) | Gelen nöbetçi | Zorunlu | Birim |
| FR-35 | Eğer HIGH ya da CRITICAL kalem geri okuma yazılmadan kabul edilirse sistem, kabulü reddeder. | Anlaşıldığı doğrulanır (IK-08) | Gelen nöbetçi | Zorunlu | Birim |
| FR-36 | Gelen nöbetçi bir kalemi gerekçeyle reddettiğinde sistem, kalemi `REJECTED` yapıp eskalasyon açar. | Anlaşmazlık karar merciine gider (IK-09) | Gelen nöbetçi | Zorunlu | Birim |
| FR-37 | Yetkili kişi reddedilen kalemde karar verdiğinde sistem, seçilen sonucu uygular. | Kalem ortada kalmaz (IK-10) | senior_analyst, admin | Zorunlu | Birim |
| FR-38 | Bütün kalemler sonuçlandığında ve gelen nöbetçi onayladığında sistem, devri tamamlar. | Vardiya sahipsiz iş bırakmadan kapanır (IK-14) | Gelen nöbetçi | Zorunlu | Birim |
| FR-39 | Devirde hiç kalem yoksa sistem, tamamlamadan önce "açık olay yok" onayını ister. | Boş devir de bilinçli yapılır (SD-01) | Gelen nöbetçi | Zorunlu | Birim |
| FR-40 | Sistem, geçmiş devirleri kalemleri ve kararlarıyla birlikte gösterir. | "Ne devredildi?" sorusunun cevabı sonradan değişmez (IK-16) | Herkes | Zorunlu | Widget |
| FR-41 | Olay açıldığında sistem, o olayın devir sayısını ve kimden kime geçtiğini gösterir. | Uzun olayda bağlam kaybolmaz | Herkes | Olmalı | Widget |
| FR-42 | Sistem, olayda son devirden beri olan hareketleri ayrı bir başlık altında gösterir. | Eski notları baştan okumaya gerek kalmaz | Herkes | Olmalı | Birim |

### 1.4 Olay

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-43 | Yürürlükteki nöbetçi formu kaydettiğinde sistem, sorumlusu o kişi olan `OPEN` durumunda bir olay açar. | Olay sahipsiz doğmasın (IK-03) | Nöbetçi | Zorunlu | Kural |
| FR-44 | Olay sorumlusu kaydettiğinde sistem, olayın başlığını ve açıklamasını günceller. | Bilgi netleştikçe düzeltilir | Olay sorumlusu | Zorunlu | Kural |
| FR-45 | Olay sorumlusu durum değiştirdiğinde sistem, yalnızca durum tablosundaki geçişlere izin verir. | Atlanan adım fark edilsin | Olay sorumlusu | Zorunlu | Birim |
| FR-46 | Önem değiştirildiğinde sistem, gerekçeyi kaydeder ve IK-19'daki yetkiyi uygular. | Önem düşürerek kuraldan kaçılmasın | Olay sorumlusu, senior_analyst | Zorunlu | Birim |
| FR-47 | Yetkili kişi olayı kapattığında sistem, sonuç türü, kök neden ve çıkarılan dersi kaydeder. | Öğrenilen bilgi kaybolmasın (IK-17) | senior_analyst, admin | Zorunlu | Birim |
| FR-48 | Kıdemli analist kapalı bir olayı gerekçeyle yeniden açtığında sistem, olayı onun sorumluluğuna verir. | Yeniden açılan olay sahipsiz kalmasın (SD-23) | senior_analyst | Zorunlu | Birim |
| FR-49 | Kıdemli analist atama yaptığında sistem, olayın sorumlusunu gerekçeyle değiştirir. | Olay kimsede takılı kalmasın (IK-20) | senior_analyst | Zorunlu | Birim |
| FR-50 | Kullanıcı yorum eklediğinde sistem, yorumu zaman çizelgesine yazar. | Akıl yürütme kayda geçer | analyst, senior_analyst | Zorunlu | Kural |
| FR-51 | Sistem, olaydaki durum, önem, sorumlu ve kanıt hareketlerini zaman çizelgesinde yorumlarla birlikte gösterir. | Olayın hikâyesi tek yerden okunur ve silinemez (IK-24) | Herkes | Zorunlu | Widget |
| FR-52 | Kullanıcı arama yaptığında sistem, başlığı ya da numarası eşleşen olayları listeler. | Olay hızla bulunur | Herkes | Zorunlu | Birim |
| FR-53 | Kullanıcı süzgeç seçtiğinde sistem, listeyi durum, önem ve sorumluya göre daraltır. | Kalabalık listede öncelik görülür | Herkes | Zorunlu | Birim |

### 1.5 Kanıt Zinciri

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-54 | Olay sorumlusu kanıt kaydettiğinde sistem, adını, türünü, SHA-256 özetini, alındığı yeri ve anı saklar. | Kanıtın kimliği kesinleşir | Olay sorumlusu | Zorunlu | Kural |
| FR-55 | Kanıt kaydedildiğinde sistem, zincire "alındı" halkasını ekler. | Zincir ilk andan başlar | Olay sorumlusu | Zorunlu | Birim |
| FR-56 | Olayın sorumlusu değiştiğinde sistem, kanıtların zilyetliğini aynı işlemde geçirip zincire halka ekler. | Zincirde boşluk olmasın (IK-21) | Sistem | Zorunlu | Birim |
| FR-57 | Kullanıcı bir kanıtı açtığında sistem, zincirin bütün halkalarını kişi, zaman ve nedenle gösterir. | Denetçi zinciri izler | Herkes | Zorunlu | Widget |
| FR-58 | Zilyet yeniden hesapladığı özeti girdiğinde sistem, sonucu "eşleşti" ya da "eşleşmedi" olarak zincire ekler. | Bozulma fark edilir | Olay sorumlusu | Olmalı | Birim |
| FR-59 | Olay sorumlusu kanıtı gerekçeyle geçersiz saydığında sistem, kaydı silmeden işaretler. | Hata da tarihin parçasıdır (IK-22) | Olay sorumlusu | Zorunlu | Kural |

### 1.6 Eskalasyon

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-60 | Olay sorumlusu gerekçe yazıp gönderdiğinde sistem, olay için bir eskalasyon açar. | Nöbetçi tek başına kalmasın | Olay sorumlusu | Zorunlu | Birim |
| FR-61 | Eskalasyonu açan kişi geri çektiğinde sistem, eskalasyonu `WITHDRAWN` yapar. | Gerek kalmayan istek bekletilmesin | Açan kişi | Olmalı | Birim |
| FR-62 | Sistem, bekleyen eskalasyonları önce öneme, sonra bekleme süresine göre sıralar. | Karar en acilden başlar | senior_analyst, admin | Zorunlu | Birim |
| FR-63 | Yetkili kişi karar verdiğinde sistem, eskalasyonu gerekçesiyle `DECIDED` yapar. | Kararın sahibi ve nedeni bellidir | senior_analyst, admin | Zorunlu | Birim |

### 1.7 Etkilenen Varlık ve IOC

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-64 | Olay sorumlusu kaydettiğinde sistem, olaya adı, türü ve kritikliğiyle bir varlık ekler. | Etki alanı görülür | Olay sorumlusu | Zorunlu | Kural |
| FR-65 | Olay sorumlusu kaydettiğinde sistem, IOC değerini türüne göre doğrulayıp olaya ekler. | Yanlış gösterge yanlış yöne götürür | Olay sorumlusu | Zorunlu | Birim |
| FR-66 | IOC "hxxp" ya da "[.]" biçiminde girildiğinde sistem, değeri asıl biçimine çevirir. | Aynı gösterge iki farklı kayıt olmasın | Olay sorumlusu | Olmalı | Birim |
| FR-67 | IOC açıldığında sistem, aynı değerin kendi ekibinde görüldüğü diğer olayları listeler. | Tekrarlayan saldırı fark edilir | Herkes | Olmalı | Birim |
| FR-68 | Olay açık olduğu sürece sistem, sorumlunun varlık ve IOC kaydını düzeltmesine ve silmesine izin verir. | Yanlış ekleme düzeltilir | Olay sorumlusu | Zorunlu | Kural |

### 1.8 Playbook

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-69 | Yetkili kişi kaydettiğinde sistem, adımlarıyla bir playbook şablonu oluşturur ya da günceller. | Müdahale kişiye göre değişmesin | senior_analyst, admin | Zorunlu | Kural |
| FR-70 | Admin hiç çalıştırılmamış bir şablonu sildiğinde sistem, onu kaldırır. | Deneme şablonları birikmesin | admin | Olabilir | Kural |
| FR-71 | Yetkili kişi şablonu arşivlediğinde sistem, onu yeni çalıştırmalarda göstermez. | Eskiyen yöntem kullanılmasın | senior_analyst, admin | Olmalı | Kural |
| FR-72 | Olay sorumlusu playbook başlattığında sistem, şablonun o anki adımlarını olaya kopyalar. | Geçmiş, şablon değişince bozulmasın (IK-23) | Olay sorumlusu | Zorunlu | Birim |
| FR-73 | Olay sorumlusu bir adımı tamamladığında ya da gerekçeyle atladığında sistem, kişiyi ve zamanı kaydeder. | Hangi adımın neden yapılmadığı bilinir | Olay sorumlusu | Zorunlu | Birim |
| FR-74 | Olay sorumlusu çalıştırmayı gerekçeyle iptal ettiğinde sistem, onu `ABORTED` yapar. | Yanlış seçilen playbook kapatılır | Olay sorumlusu | Olmalı | Birim |

### 1.9 Bildirim

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-75 | Devir gönderildiğinde, kalem reddedildiğinde, karar verildiğinde, eskalasyon açıldığında, olay ya da vardiya atandığında ve hesap onaylandığında sistem, ilgili kişiye bildirim oluşturur. | Kişi işin kendisine geldiğini bilir | Sistem | Zorunlu | Birim |
| FR-76 | Sistem, okunmamış bildirim sayısını menüde gösterir. | Yeni iş gözden kaçmaz | Herkes | Zorunlu | Widget |
| FR-77 | Kullanıcı bildirimi açtığında sistem, onu okundu yapar ve ilgili ekrana götürür. | Bildirimden işe tek adımda geçilir | Herkes | Zorunlu | Widget |
| FR-78 | Kullanıcı kendi bildirimini sildiğinde sistem, onu listeden kaldırır. | Liste sade kalır | Herkes | Olmalı | Kural |

### 1.10 Denetim Kaydı ve Rapor

| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
|---|---|---|---|---|---|
| FR-79 | Kritik bir işlem yapıldığında sistem, kişiyi, işlemi, hedefi, gerekçeyi ve sunucu zamanını aynı işlemde denetim kaydına yazar. | Kayıtsız kritik işlem olmaz (IK-25) | Sistem | Zorunlu | Kural |
| FR-80 | Admin ya da denetçi süzgeç seçtiğinde sistem, denetim kaydını kişi, işlem türü ve tarihe göre daraltır. | İnceleme yapılabilir | admin, auditor | Zorunlu | Widget |
| FR-81 | Tarih aralığı ve ekip seçildiğinde sistem, önem ve duruma göre olay sayılarını gösterir. | İş yükü görülür | admin, senior_analyst, auditor | Zorunlu | Birim |
| FR-82 | Tarih aralığı ve ekip seçildiğinde sistem, ortalama kapanma süresini, ret oranını ve ortalama devir süresini gösterir. | Devir kalitesi ölçülür | admin, senior_analyst, auditor | Olmalı | Birim |

FR-75 tek davranış anlatır (bildirim oluşturma); tetikleyiciler tek listede toplanmıştır ve her biri ayrı testle doğrulanır.

---

## 2. Durum makineleri

Tablolarda olmayan her geçiş yasaktır.

### 2.1 Vardiya

```mermaid
stateDiagram-v2
    [*] --> PLANNED
    PLANNED --> ACTIVE
    ACTIVE --> HANDING_OVER
    HANDING_OVER --> ACTIVE
    HANDING_OVER --> CLOSED
    CLOSED --> [*]
```

| Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
|---|---|---|---|---|---|
| PLANNED | İlk vardiyayı başlat | Ekibin yürürlükte vardiyası yok | Nöbetçi | ACTIVE | IK-01, SD-10 |
| PLANNED | Devri tamamla | Bu vardiyaya yapılan devir tamamlandı | Gelen nöbetçi | ACTIVE | IK-15 |
| ACTIVE | Devri başlat | Ardıl vardiya planlı ve nöbetçisi başka biri | Nöbetçi | HANDING_OVER | IK-04, IK-06, SD-06 |
| HANDING_OVER | Taslağı iptal et | Devir DRAFT | Giden nöbetçi | ACTIVE | FR-32 |
| HANDING_OVER | Devri tamamla | Bütün kalemler sonuçlandı | Gelen nöbetçi | CLOSED | IK-14, IK-15 |

### 2.2 Devir

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> SUBMITTED
    DRAFT --> CANCELLED
    SUBMITTED --> COMPLETED
    CANCELLED --> [*]
    COMPLETED --> [*]
```

| Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
|---|---|---|---|---|---|
| DRAFT | Gönder | Bütün kalemlerin zorunlu alanları dolu | Giden nöbetçi | SUBMITTED | IK-05 |
| DRAFT | İptal et | — | Giden nöbetçi | CANCELLED | FR-32 |
| SUBMITTED | Tamamla | Bekleyen kalem yok; kalem hiç yoksa açık onay var | Gelen nöbetçi | COMPLETED | IK-14, IK-15, SD-01 |

### 2.3 Kalem

```mermaid
stateDiagram-v2
    [*] --> DRAFT
    DRAFT --> PENDING
    PENDING --> ACCEPTED
    PENDING --> REJECTED
    REJECTED --> SETTLED
    REJECTED --> DRAFT
    DRAFT --> SETTLED
    PENDING --> SETTLED
    ACCEPTED --> [*]
    SETTLED --> [*]
```

| Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
|---|---|---|---|---|---|
| DRAFT | Devri gönder | Zorunlu alanlar dolu | Giden nöbetçi | PENDING | IK-05 |
| DRAFT | Kalemi gönder | Devir SUBMITTED, zorunlu alanlar dolu | Giden nöbetçi | PENDING | IK-05, SD-02 |
| PENDING | Kabul et | HIGH/CRITICAL ise geri okuma var | Gelen nöbetçi | ACCEPTED | IK-07, IK-08, IK-13 |
| PENDING | Reddet | Gerekçe var | Gelen nöbetçi | REJECTED | IK-09 |
| REJECTED | Gelen nöbetçiye ata | Karar veren taraf değil, gerekçe var | senior_analyst, admin | SETTLED | IK-10, IK-12 |
| REJECTED | Kendi üstüne al | Karar veren taraf değil, gerekçe var | senior_analyst | SETTLED | IK-10, IK-12 |
| REJECTED | Düzeltmeye gönder | Daha önce gönderilmemiş, gerekçe var | senior_analyst, admin | DRAFT | IK-10, IK-11 |
| DRAFT, PENDING, REJECTED | Olay kapandı | — | Olayı kapatan | SETTLED | SD-03 |

### 2.4 Olay

```mermaid
stateDiagram-v2
    [*] --> OPEN
    OPEN --> INVESTIGATING
    INVESTIGATING --> CONTAINED
    CONTAINED --> RESOLVED
    OPEN --> RESOLVED
    INVESTIGATING --> RESOLVED
    RESOLVED --> INVESTIGATING
    RESOLVED --> CLOSED
    CLOSED --> INVESTIGATING
```

| Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
|---|---|---|---|---|---|
| OPEN | İncelemeye al | — | Olay sorumlusu | INVESTIGATING | FR-45 |
| INVESTIGATING | Kontrol altına al | — | Olay sorumlusu | CONTAINED | FR-45 |
| OPEN, INVESTIGATING, CONTAINED | Çözüldü | — | Olay sorumlusu | RESOLVED | FR-45 |
| RESOLVED | İncelemeye geri al | — | Olay sorumlusu | INVESTIGATING | FR-45 |
| RESOLVED | Kapat | Sonuç, kök neden ve ders dolu; CRITICAL ise kapatan sorumlusu değil | senior_analyst, admin | CLOSED | IK-17, IK-18 |
| CLOSED | Yeniden aç | Gerekçe var | senior_analyst | INVESTIGATING | FR-48, SD-23 |

"Açık olay", `CLOSED` dışındaki her durumdur.

### 2.5 Eskalasyon, playbook çalıştırması ve kullanıcı

| Nesne | Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
|---|---|---|---|---|---|---|
| Eskalasyon | OPEN | Karar ver | Gerekçe var | senior_analyst, admin | DECIDED | FR-63 |
| Eskalasyon | OPEN | Geri çek | Elle açılmış | Açan kişi | WITHDRAWN | FR-61 |
| Eskalasyon | OPEN | Olay kapandı | Ret eskalasyonu ve kalem SETTLED | Olayı kapatan | DECIDED | SD-03 |
| Playbook çalıştırması | RUNNING | Bitir | Her adım tamam ya da gerekçeyle atlanmış | Olay sorumlusu | COMPLETED | FR-73 |
| Playbook çalıştırması | RUNNING | İptal et | Gerekçe var | Olay sorumlusu | ABORTED | FR-74 |
| Kullanıcı | PENDING_APPROVAL | Onayla | Rol ve ekip seçili | admin | ACTIVE | FR-08 |
| Kullanıcı | PENDING_APPROVAL | Reddet | — | admin | DISABLED | FR-09 |
| Kullanıcı | ACTIVE | Pasifleştir | Vardiyası ve açık olayı yok | admin (kendisi hariç) | DISABLED | IK-26, SD-19 |
| Kullanıcı | DISABLED | Etkinleştir | Rol ve ekip dolu | admin | ACTIVE | FR-11 |

---

## 3. İş kuralları

### 3.1 Vardiya ve devir

| Kod | Kural | Neden |
|---|---|---|
| IK-01 | Bir ekibin aynı anda yalnızca bir ACTIVE ya da HANDING_OVER vardiyası olur. | İki yürürlükteki vardiya, iki sorumlu demektir; yani hiç sorumlu yok. |
| IK-02 | Her vardiyanın tek nöbetçisi vardır ve bir kişinin vardiya planları çakışamaz. | Sorumluluk ekibe değil, adı belli bir kişiye verilir. |
| IK-03 | Açık her olayın her an tam olarak bir sorumlusu vardır. | Uygulamanın verdiği temel söz budur; diğer kurallar bunu korur. |
| IK-04 | Devir başlatılınca giden nöbetçinin sorumluluğundaki her açık olay kendiliğinden kalem olur. Giden nöbetçi kalem çıkaramaz. | Unutulan ya da saklanan olay tam da çözmek istediğimiz problemdir. |
| IK-05 | Kalemde durum özeti ve sıradaki adım zorunludur. HIGH ve CRITICAL olayda "beklenen risk ve koşul" da zorunludur. Alanlar canlı nottan dolar. | Yazma yükü vardiyaya yayılır; ayrıntı yalnızca önemli olayda istenir. |
| IK-06 | Giden ve gelen nöbetçi aynı kişi olamaz. | Kendine devir, devrin sağladığı ikinci gözü ortadan kaldırır. |
| IK-07 | Gelen nöbetçi kalemleri tek tek sonuçlandırır; toplu kabul yoktur. | Tek dokunuşla kabul, okunmadan alınmış sorumluluktur. |
| IK-08 | HIGH ve CRITICAL kalemi kabul eden, sıradaki adımı kendi cümlesiyle yazar (geri okuma, en az 10 karakter). LOW ve MEDIUM'da istenmez. | "Okudum" ile "anladım" farklıdır. Yük, riskin olduğu yere konur. |
| IK-09 | Ret en az 20 karakterlik gerekçe ister ve aynı anda eskalasyon açar. | Gerekçesiz ret, sorumluluktan kaçmanın kolay yolu olur. |
| IK-10 | Reddedilen kalemde karar gerekçeyle verilir: a) gelen nöbetçiye ata, b) kendi üstüne al, c) düzeltmeye gönder. a ve b kalemi SETTLED yapar. c kalemi giden nöbetçiye DRAFT olarak döndürür. admin yalnızca a ve c'yi seçebilir, çünkü olay üstlenemez. | Anlaşmazlık iki nöbetçi arasında kilitlenmez, kararın sahibi belli olur. |
| IK-11 | Bir kalem en fazla bir kez düzeltmeye gönderilir. | Sonsuz ret-düzeltme döngüsü vardiyayı kilitler. |
| IK-12 | Kararı, kalemi reddeden kişi de giden nöbetçi de veremez. Uygun kıdemli analist yoksa kararı admin verir. | Taraf olan hakem olamaz. |
| IK-13 | Sorumluluk kalem bazında ve kabul ya da karar anında geçer. Sonuçlanmamış kalemlerin sorumlusu giden nöbetçidir. | Devir yarıda kalsa bile her olayın sahibi bellidir (IK-03). |
| IK-14 | Bütün kalemler ACCEPTED ya da SETTLED olmadan devir tamamlanamaz. | Vardiya, arkada sahipsiz iş bırakarak kapanamaz. |
| IK-15 | Devri gelen nöbetçi tamamlar. Devrin COMPLETED, giden vardiyanın CLOSED, gelen vardiyanın ACTIVE olması tek işlemde gerçekleşir; ya hepsi olur ya hiçbiri. | Yarım kalırsa ekip nöbetçisiz ya da çift nöbetçili kalır (IK-01). |
| IK-16 | Tamamlanan devir ve sonuçlanan kalem değiştirilemez. | Sonradan düzeltilebilen kayıt, kayıt değildir. |

### 3.2 Olay ve kanıt

| Kod | Kural | Neden |
|---|---|---|
| IK-17 | Olayı senior_analyst ya da admin kapatır; sonuç türü, kök neden ve çıkarılan ders zorunludur. | Kapatma ayrı bir kontroldür; ders yazılmazsa olay tekrar eder. |
| IK-18 | CRITICAL olayı kendi sorumlusu kapatamaz. | En yüksek riskte dört göz ilkesi uygulanır. |
| IK-19 | Olay sorumlusu önemi yükseltebilir; düşürmeyi yalnızca senior_analyst yapar. Her değişiklik gerekçe ister. | Önemi düşürerek IK-05, IK-08 ve IK-18'den kaçılamasın. |
| IK-20 | Kıdemli analist ekibindeki açık bir olayı, gerekçeyle, kendi üstüne alabilir ya da yürürlükteki nöbetçiye atayabilir. Sonuçlanmamış devir kalemi olan olayda bu yol kapalıdır; orada IK-10 geçerlidir. | Olay, izne çıkan ya da nöbeti biten birinin üstünde takılı kalmasın. |
| IK-21 | Olayın sorumlusu değiştiğinde olaydaki bütün geçerli kanıtların zilyetliği aynı işlemde geçer. Zincire kimden, kime, ne zaman ve neden bilgisini taşıyan bir halka eklenir; tek halka olayın bütün kanıtlarını kapsar. | Zincirde bir an bile boşluk olursa kanıtın değeri tartışılır. |
| IK-22 | Kanıt kaydı değiştirilemez ve silinemez; hatalıysa gerekçeyle geçersiz sayılır. | Hata da tarihin parçasıdır. |
| IK-23 | Playbook çalıştırması, şablonun o anki kopyasıyla yürür. | Şablon sonradan değişirse geçmişte ne yapıldığı bozulmasın. |

### 3.3 Kayıt ve hesap

| Kod | Kural | Neden |
|---|---|---|
| IK-24 | Zaman çizelgesi, kanıt zinciri ve denetim kaydına yalnızca ekleme yapılır; admin dahil hiçbir rol güncelleyemez ve silemez. | Yöneticinin silebildiği denetim kaydı yöneticiyi denetleyemez. |
| IK-25 | Kritik işlem, denetim kaydıyla aynı anda yazılır; kayıt yazılamazsa işlem de gerçekleşmez. Kritik işlemler: kabul, ret, karar, devir tamamlama, olay kapatma ve yeniden açma, önem düşürme, olay atama, gelen nöbetçiyi değiştirme, kanıt geçersiz sayma, rol, ekip ve hesap durumu değişikliği. | Sonradan ya da ayrıca yazılan kayıt atlanabilir. |
| IK-26 | Kimse kendi rolünü, ekibini ve hesap durumunu değiştiremez. | Yetki yükseltmenin en kısa yolu budur. |
| IK-27 | Kullanıcı silinmez, pasifleştirilir. | Geçmiş kayıtlardaki kişi bilgisi sahipsiz kalmasın. |
| IK-28 | analyst ve senior_analyst yalnızca kendi ekibinin verisini görür. admin ve auditor bütün ekipleri görür. | Güvenlik olayının ayrıntısı, bilmesi gerekenle sınırlıdır. |

---

## 4. Veri sözlüğü ve doğrulama

Baştaki ve sondaki boşluklar silinir; yalnızca boşluktan oluşan değer boş sayılır. Aynı sınırlar formda, domain katmanında ve `firestore.rules` içinde uygulanır.

| Nesne | Alan | Tür | Zorunlu | Sınır | Hata mesajı |
|---|---|---|---|---|---|
| Kullanıcı | Ad soyad | metin | Evet | 2-60 | Ad soyad 2 ile 60 karakter arasında olmalı. |
| Kullanıcı | E-posta | metin | Evet | E-posta biçimi | Geçerli bir e-posta adresi yaz. Örnek: ad@kurum.com |
| Kullanıcı | Şifre | metin | Evet | En az 8; en az bir harf ve bir rakam | Şifre en az 8 karakter olmalı, bir harf ve bir rakam içermeli. |
| Ekip | Ad | metin | Evet | 2-40 | Ekip adı 2 ile 40 karakter arasında olmalı. |
| Vardiya | Ad | metin | Evet | 2-40 | Vardiya adı 2 ile 40 karakter arasında olmalı. |
| Vardiya | Bitiş | zaman | Evet | Başlangıçtan sonra; süre 1-24 saat | Vardiya 1 ile 24 saat arasında sürmeli. Bitiş saatini kontrol et. |
| Olay | Başlık | metin | Evet | 5-120 | Başlık 5 ile 120 karakter arasında olmalı. |
| Olay | Açıklama | metin | Evet | 10-2000 | Açıklama 10 ile 2000 karakter arasında olmalı. |
| Olay | Önem | seçim | Evet | LOW, MEDIUM, HIGH, CRITICAL; varsayılan yok | Olayın önemini seç. |
| Olay | Sonuç türü | seçim | Kapanışta | TRUE_POSITIVE, FALSE_POSITIVE, DUPLICATE, BENIGN | Olayın sonucunu seç. |
| Olay | Asıl olay | bağlantı | DUPLICATE ise | Kendisi ya da başka bir tekrar olamaz | Asıl olayı seç. Tekrar olarak kapatılmış bir olay seçilemez. |
| Olay | Kök neden | metin | Kapanışta | 10-1000 | Kök neden 10 ile 1000 karakter arasında olmalı. |
| Olay | Çıkarılan ders | metin | Kapanışta | 10-1000 | Çıkarılan ders 10 ile 1000 karakter arasında olmalı. |
| Yorum | Metin | metin | Evet | 1-1000 | Yorum boş olamaz ve 1000 karakteri geçemez. |
| Kalem / canlı not | Durum özeti | metin | Evet | 10-500 | Durum özeti 10 ile 500 karakter arasında olmalı. |
| Kalem / canlı not | Sıradaki adım | metin | Evet | 5-300 | Sıradaki adım 5 ile 300 karakter arasında olmalı. |
| Kalem / canlı not | Beklenen risk ve koşul | metin | HIGH, CRITICAL | 10-300 | Yüksek ve kritik olayda beklenen riski yaz (10-300 karakter). |
| Kalem | Geri okuma | metin | HIGH, CRITICAL | 10-300 | Sıradaki adımı kendi cümlenle yaz (10-300 karakter). |
| Devir | Genel vardiya notu | metin | Hayır | 0-1000 | Genel not 1000 karakteri geçemez. |
| Ortak | Gerekçe | metin | İşleme göre | 20-500 | Gerekçe 20 ile 500 karakter arasında olmalı. |
| Kanıt | Ad | metin | Evet | 2-120 | Kanıt adı 2 ile 120 karakter arasında olmalı. |
| Kanıt | SHA-256 | metin | Evet | 64 onaltılık karakter; küçük harfe çevrilir | SHA-256 özeti 64 karakter olmalı ve yalnızca 0-9, a-f içermeli. |
| Kanıt | Alındığı yer | metin | Evet | 2-200 | Kanıtın alındığı yeri yaz. |
| Kanıt | Alınma anı | zaman | Evet | Gelecekte olamaz | Alınma anı gelecekte olamaz. |
| Varlık | Ad | metin | Evet | 2-80 | Varlık adı 2 ile 80 karakter arasında olmalı. |
| Varlık | Tür | seçim | Evet | SERVER, WORKSTATION, NETWORK, ACCOUNT, APPLICATION | Varlık türünü seç. |
| Varlık | Kritiklik | seçim | Evet | LOW, MEDIUM, HIGH | Varlığın kritikliğini seç. |
| IOC | Değer | metin | Evet | Türünün biçimine uyar: IPv4, IPv6, alan adı, URL, MD5, SHA-1, SHA-256 | Değer, seçtiğin türe uymuyor. Türü ya da değeri kontrol et. |
| Playbook | Ad | metin | Evet | 3-80 | Playbook adı 3 ile 80 karakter arasında olmalı. |
| Playbook | Adımlar | liste | Evet | 1-30 adım, adım 3-200 karakter | Playbook en az 1, en çok 30 adım içermeli. |

**Sayı sınırları:** tek seferde en çok 31 vardiya planlanır; olay başına en çok 50 kanıt, 100 IOC, 50 varlık. Nöbetçi başına en çok 50 açık olay. Sayaçlar kurallarda denetlenir; tek istekte birden çok kayıt ekleyip sayacı bir artıran istek bu sınırı aşabilir, zararı kendi olayıyla sınırlıdır.

---

## 5. Rol ve yetki matrisi

C oluşturma, R okuma, U güncelleme, D silme. "—" yetki yok demektir. analyst ve senior_analyst yalnızca kendi ekibinde, admin ve auditor bütün ekiplerde okur.

| Kaynak | admin | senior_analyst | analyst | auditor |
|---|---|---|---|---|
| Kullanıcı (başkası) | R U (rol, ekip, durum) | R (kendi ekibi ve yöneticiler) | R (kendi ekibi ve yöneticiler) | R |
| Kendi profili | R U (ad, tema) | R U (ad, tema) | R U (ad, tema) | R U (ad, tema) |
| Rol tanımı | C (kurulumda bir kez) R | R | R | R |
| Ekip (yalnızca adı) | C R U | R | R | R |
| Vardiya | C R U D (U, D yalnızca PLANNED) | R; kendi vardiyasında durum | R; kendi vardiyasında durum | R |
| Devir | R U (yalnızca gelen nöbetçiyi değiştirme) | R; giden ya da gelen nöbetçiyse C U | R; giden ya da gelen nöbetçiyse C U | R |
| Kalem | R U (karar: ata, düzeltmeye gönder) | R U (nöbetçiyse işlem, değilse karar) | R U (yalnızca nöbetçiyse) | R |
| Olay | R U (yalnızca kapatma) | C (nöbetçiyse) R U (sorumluysa; kapatma, yeniden açma, önem düşürme, atama) | C (nöbetçiyse) R U (sorumluysa) | R |
| Zaman çizelgesi ve yorum | R; kendi işleminin kaydı için C | C R | C R | R |
| Kanıt | R | C R U (sorumluysa; U yalnızca geçersiz sayma) | C R U (sorumluysa; U yalnızca geçersiz sayma) | R |
| Kanıt zinciri | R; kendi işleminin kaydı için C | C R | C R | R |
| Varlık ve IOC | R | C R U D (sorumluysa, olay açıksa) | C R U D (sorumluysa, olay açıksa) | R |
| Eskalasyon | R U (karar) | C R U (karar; kendi açtığını çekme) | C R U (yalnızca kendi açtığını çekme) | R |
| Playbook şablonu | C R U D (D yalnızca hiç çalıştırılmadıysa) | C R U | R | R |
| Playbook çalıştırması | R | C R U (sorumluysa) | C R U (sorumluysa) | R |
| Kendi bildirimi | R U D | R U D | R U D | R U D |
| Başkasına bildirim | C (kendi işleminin sonucu) | C (kendi işleminin sonucu) | C (kendi işleminin sonucu) | — |
| Denetim kaydı | R; kendi işleminin kaydı için C | C (kendi işlemi) | C (kendi işlemi) | R |
| Rapor | R | R (kendi ekibi) | — | R |

Onay bekleyen ve pasif kullanıcı yalnızca kendi kullanıcı kaydını okur; başka hiçbir yetkisi yoktur.

Bu tablo `firestore.rules` dosyasının ve kural testlerinin tek kaynağıdır. Tablo değişmeden kural değişmez.

---

## 6. Sınır ve hata durumları

| Kod | Durum | Beklenen davranış | Kullanıcının gördüğü | Kural |
|---|---|---|---|---|
| SD-01 | Devredilecek açık olay yok | Devir yine yapılır, açık onay istenir | "Devredilecek açık olay yok. Vardiyayı bu bilgiyle devralıyorum." onay kutusu | IK-14 |
| SD-02 | Devir gönderildikten sonra yeni olay açıldı | Sorumlusu giden nöbetçidir; DRAFT kalem eklenir, alanları dolunca PENDING olur | Giden: "Yeni olay için devir notu gerekli" | IK-04, IK-14 |
| SD-03 | Devir sürerken olay kapatıldı | Sonuçlanmamış kalem SETTLED, bağlı ret eskalasyonu DECIDED olur | Kalemde "Olay kapandı" etiketi | IK-14 |
| SD-04 | Gelen nöbetçi gelmedi | Vardiya HANDING_OVER kalır, sorumluluk giden nöbetçidedir; admin gelen nöbetçiyi değiştirebilir | Panelde "Devir bekliyor" ve bekleme süresi | IK-13 |
| SD-05 | Bazı kalemleri kabul eden gelen nöbetçi devam edemiyor | Admin gelen nöbetçiyi değiştirir; kabul edilmiş olaylar IK-20 ile atanana kadar önceki kişide kalır | Kıdemli analiste "nöbette olmayan kişide açık olay var" uyarısı | IK-13, IK-20 |
| SD-06 | Ardıl vardiya planlanmamış | Devir başlatılamaz, admine bildirim gider | "Sonraki vardiya planlanmamış. Yöneticiye haber verildi." | IK-15 |
| SD-07 | Kararı verebilecek kıdemli analist yok | Karar admine düşer | Admin karar listesinde kalemi görür | IK-12 |
| SD-08 | Kalem ikinci kez reddedildi | Düzeltmeye gönderme kapalıdır | Seçenek görünmez, nedeni yazar | IK-11 |
| SD-09 | Vardiyanın bitişi geçti, devir yok | Vardiya sürer, sorumluluk düşmez | Panelde "Süresi 40 dk geçti" uyarısı | IK-03 |
| SD-10 | Ekibin ilk vardiyası | Devirsiz başlar | "Vardiyayı başlat" düğmesi | IK-01 |
| SD-11 | İki cihaz aynı kalemi aynı anda sonuçlandırdı | İlk işlem geçerlidir | "Bu kalem az önce sonuçlandı." ve yenilenen ekran | IK-16 |
| SD-12 | İnternet yok | Önbellek okunur, kritik işlemler kapalıdır | "Çevrimdışı" etiketi; düğmede "Bu işlem için internet gerekli" | IK-25 |
| SD-13 | Kabul gönderildi, yanıt gelmeden bağlantı koptu | Gerçek durum sunucudan okunur, işlem yinelenmez | "Durum kontrol ediliyor" | IK-16 |
| SD-14 | Düğmeye art arda basıldı | Tek işlem gönderilir | Düğme kilitli, ilerleme göstergesi | IK-16 |
| SD-15 | Form doldurulurken kayıt değişti | Kaydetme durur, yazılan metin korunur | Güncel değer ile yazılan metin yan yana | — |
| SD-16 | Vardiya gece yarısını geçiyor | Süre, başlangıç ve bitiş anıyla hesaplanır | Doğru süre ve iki tarih | IK-02 |
| SD-17 | Cihaz saati yanlış | Kayıt zamanı sunucudan alınır | Etkilenmez | IK-24 |
| SD-18 | Rolü olmayan kullanıcı | Hiçbir veriye erişemez | "Hesabın onay bekliyor" | IK-28 |
| SD-19 | Vardiyası ya da açık olayı olan kullanıcının durumu, rolü ya da ekibi değiştiriliyor | İşlem yapılmaz | "Önce 2 açık olayını devretmesi gerekiyor." | IK-03 |
| SD-20 | Sistemde tek etkin admin var | Kendi durumunu değiştiremediği için sistem adminsiz kalamaz | Kendi satırında düzenleme düğmesi yok | IK-26 |
| SD-21 | Oturum açıkken hesap pasifleştirildi | Sonraki ilk istekte erişim kesilir | Giriş ekranı ve "Hesabın kapatıldı" | IK-27 |
| SD-22 | Liste boş, arama sonucu boş ya da yükleme hatası | Üç ayrı görünüm | Her birinde ne yapılabileceği | — |
| SD-23 | Kapalı olay yeniden açıldı | Sorumlusu, onu açan kıdemli analisttir | Zaman çizelgesinde gerekçe | IK-03 |
| SD-24 | DUPLICATE için asıl olay seçiliyor | Kendisi ve başka bir tekrar seçilemez | Bu olaylar listede çıkmaz | IK-17 |
| SD-25 | Nöbetçinin üstünde 50 açık olay var | Yeni olay açılamaz | "Üst sınıra ulaştın. Eskalasyon aç." | IK-03 |
| SD-26 | Ortalama hesaplanacak, kapanmış olay yok | Değer hesaplanmaz | "—" | — |
| SD-27 | Devir sürerken olayın önemi değişti | Kalemin önemi de aynı işlemde değişir; gönderilmiş kalemin risk alanı yeni öneme yetmiyorsa kalem DRAFT olur | Giden: "Olayın önemi yükseldi, kalemi tamamla" | IK-05, IK-08 |
| SD-28 | Yinelenen planın bir günü çakışıyor | Hiçbir vardiya kaydedilmez | "Bu kişinin 23.12.2026 günü aynı saatlerde başka bir vardiyası var. Hiçbir vardiya kaydedilmedi." | IK-02 |
| SD-29 | Planlanan vardiya hiç başlatılmadan süresi geçti | Sıradaki vardiya sayılmaz; devir, süresi geçmemiş ilk plana yapılır | Listede "Başlatılmadı" | IK-04, IK-06 |

---

## 7. Kalite gereksinimleri

| Kod | Gereksinim | Ölçüt | Nasıl ölçülür |
|---|---|---|---|
| KG-01 | Hız | 200 olaylı ekipte olay listesinin ilk sayfası en çok 2 sn | Gerçek cihaz, profile modu, 5 ölçümün ortancası |
| KG-02 | Sayfalama | Listeler 20'şer kayıt yükler | Birim testi |
| KG-03 | Kota | Bir ekranın açılışı en çok 60 belge okur | Her ekran için okuma sayımı |
| KG-04 | Geri bildirim | 300 ms'yi aşan işlemde gösterge; 10 sn'de zaman aşımı mesajı | Widget testi |
| KG-05 | Erişilebilirlik | Dokunma alanı en az 48x48 dp, karşıtlık en az 4,5:1, %200 yazıda taşma yok, anlam yalnızca renkle verilmez | Flutter erişilebilirlik testleri ve elle |
| KG-06 | Ekran uyumu | 360-840 dp arasında taşma yok; açık ve koyu tema | Widget testi (360, 600, 840 dp) |
| KG-07 | Yetki | Matristeki her izin ve her yasak için kural testi | Firestore emülatörü |
| KG-08 | Oturum | Çıkışta yerel önbellek temizlenir | Elle |
| KG-09 | Gizlilik | Repoda parola, özel anahtar ve gerçek kişi verisi yok; günlükte e-posta ve olay içeriği yok | Denetim betiği ve elle |
| KG-10 | Test | Domain katmanında satır kapsaması en az %90; her IK için en az bir olumlu ve bir olumsuz test | `flutter test --coverage`, izlenebilirlik betiği |
| KG-11 | Dil | Türkçe tarih biçimi; aramada I/ı ve İ/i doğru eşleşir | Birim testi |
| KG-12 | Hata mesajı | Ne olduğunu ve ne yapılacağını söyler; teknik kod göstermez | Widget testi ve elle |
| KG-13 | Sürdürülebilirlik | Domain katmanı Flutter ve Firebase import etmez | Mimari testi |
| KG-14 | Yük | Notları güncel beş olaylı devir en çok 5 dakikada gönderilir | Üç kişiyle deneme; sonuç olduğu gibi yazılır |

---

## 8. Tehdit analizi

Varsayım: saldırgan uygulamayı kullanmak zorunda değildir; geçerli bir hesapla Firestore'a doğrudan istek atabilir.

| Kod | Tehdit | Önlem | Nerede | Doğrulama |
|---|---|---|---|---|
| TH-01 | Kullanıcı kendi rolünü admin yapar | Rol, ekip ve durum alanları kişinin kendi güncellemesine kapalıdır (IK-26) | `users` kuralı | Kural |
| TH-02 | Başka ekibin olayını kimliğini tahmin ederek okur | Her okumada belgenin ekibi kişinin ekibiyle karşılaştırılır (IK-28) | Bütün ekip verisi | Kural |
| TH-03 | auditor yazma isteği gönderir | Matriste olmayan yazma reddedilir | Bütün koleksiyonlar | Kural |
| TH-04 | Denetim kaydı yazmadan kritik işlem yapar | Kural, aynı işlemde yazılan denetim kaydını arar (IK-25) | Kritik işlemler | Kural |
| TH-05 | İşlemi başkasının adına yapar | Kayıttaki kişi, oturumdaki kullanıcıya eşit olmalıdır | Kayıt koleksiyonları | Kural |
| TH-06 | Sahte zaman yazar | Zaman alanı istek zamanına eşit olmalıdır | Zaman alanı olan yazmalar | Kural |
| TH-07 | Kalemleri sonuçlandırmadan vardiyayı kapatır | Bekleyen kalem listesi boş değilse reddedilir (IK-14) | `handovers`, `shifts` | Kural |
| TH-08 | Bekleyen kalem listesini elle boşaltır | Listeden bir seferde tek kalem çıkar ve o kalemin aynı işlemde sonuçlanmış olması aranır | `handovers` | Kural |
| TH-09 | Pasifleştirilmiş hesabın açık oturumunu kullanır | Her istekte hesap durumu okunur | Bütün koleksiyonlar | Kural |
| TH-10 | Çok uzun metinle kotayı tüketir | Bölüm 4'teki sınırlar kurallarda da uygulanır | Metin alanları | Kural |
| TH-11 | Giriş ekranından kayıtlı e-postaları yoklar | Tek ve genel hata mesajı | Giriş ve şifre sıfırlama | Widget |
| TH-12 | "Ben kabul etmedim" der | Kişi, sunucu zamanı ve geri okuma metni birlikte saklanır | Kalem ve denetim kaydı | Kural |

**Kapatılamayan riskler**

- Firebase konsoluna erişen proje sahibi bütün veriyi değiştirebilir.
- SHA-256 değerini kullanıcı girer; uygulama dosyayı görmediği için özeti doğrulayamaz.
- Kullanıcı ekran görüntüsü alarak veriyi dışarı çıkarabilir.

---

## 9. Uygulanabilirlik ve izlenebilirlik

### 9.1 Kural nerede uygulanıyor?

✓ uygulanır, ◐ kısmen uygulanır, — uygulanmaz.

| Kural | Arayüz | Domain | firestore.rules | Kurallar neye bakacak? |
|---|---|---|---|---|
| IK-01 | ✓ | ✓ | ✓ | `teams.currentShiftId` |
| IK-02 | ✓ | ✓ | ◐ | Tek nöbetçi alanı denetlenir. Çakışma sorgu gerektirdiği için yalnızca istemcidedir; vardiyayı sadece admin planlar. |
| IK-03 | ✓ | ✓ | ✓ | Açık olayda `ownerId` boş olamaz |
| IK-04 | ✓ | ✓ | ✓ | `handovers.pendingItemIds`, `shifts.openIncidentIds` ile aynı olmalı. Nöbetçiye geçen olay bu listeye girmek zorundadır; nöbet dışında üstlenilen olayı uygulama devirden önce listeye bağlar. |
| IK-05 | ✓ | ✓ | ✓ | Kalem PENDING olurken alan uzunlukları |
| IK-06 | ✓ | ✓ | ✓ | `fromUserId != toUserId` |
| IK-07 | ✓ | ✓ | ✓ | Bir yazmada listeden tek kalem çıkabilir |
| IK-08 | ✓ | ✓ | ◐ | Geri okumanın uzunluğu denetlenir; anlamlı olup olmadığı denetlenemez |
| IK-09 | ✓ | ✓ | ✓ | Gerekçe uzunluğu ve aynı işlemde açılan eskalasyon |
| IK-10 | ✓ | ✓ | ✓ | Rol, karar değeri, gerekçe |
| IK-11 | ✓ | ✓ | ✓ | `correctionCount < 1` |
| IK-12 | ✓ | ✓ | ✓ | Karar veren, `fromUserId`, `toUserId` ve `rejectedBy` değil |
| IK-13 | ✓ | ✓ | ✓ | Aynı işlemde `incidents.ownerId` |
| IK-14 | ✓ | ✓ | ✓ | `pendingItemIds` boş |
| IK-15 | ✓ | ✓ | ✓ | Üç belgenin işlem sonrası durumu |
| IK-16 | ✓ | ✓ | ✓ | Son durumdaki belge güncellenemez |
| IK-17 | ✓ | ✓ | ✓ | Rol ve zorunlu alanlar |
| IK-18 | ✓ | ✓ | ✓ | `severity`, `ownerId` |
| IK-19 | ✓ | ✓ | ✓ | Önemin sıra değeri ve rol |
| IK-20 | ✓ | ✓ | ✓ | `activeItemId` boş, rol |
| IK-21 | ✓ | ✓ | ✓ | Sorumlu değişiminde aynı işlemde zincir halkası |
| IK-22 | ✓ | ✓ | ✓ | Yalnızca geçersiz sayma alanları değişebilir |
| IK-23 | ✓ | ✓ | ◐ | Adım sayısı denetlenir; kopyanın şablonla aynılığı istemcidedir |
| IK-24 | ✓ | ✓ | ✓ | `update` ve `delete` herkese kapalı |
| IK-25 | ✓ | ✓ | ✓ | `lastAuditId` ile aynı işlemdeki kayıt |
| IK-26 | ✓ | ✓ | ✓ | `uid` karşılaştırması |
| IK-27 | ✓ | ✓ | ✓ | `users` için `delete` kapalı |
| IK-28 | ✓ | ✓ | ✓ | `teamId` karşılaştırması |

### 9.2 Duyuru uyumu

| Duyuru şartı | Karşılayan | Doğrulanacağı yer |
|---|---|---|
| En az 15 tablo ya da koleksiyon | `docs/04-database-design.md`: 17 koleksiyon | Tasarım |
| En az 15 ekran | `docs/05-ui-ux-guidelines.md`: 20 ekran | Arayüz kümeleri |
| Online backend | FR-01 – FR-84, Firebase | Veri katmanı |
| CRUD işlemleri | Bölüm 5 matrisi | Kural testleri |
| Kayıt, giriş, çıkış, oturum | FR-01, FR-02, FR-05, FR-06 | Kimlik kümesi |
| Çoklu rol | Bölüm 5, dört rol | Kural testleri |
| Role göre ekran ve menü | FR-12, FR-13 | Widget testleri |
| İşlem bazında yetki | Bölüm 5 | Kural testleri |
| Yetkinin backend'de uygulanması | Bölüm 9.1, KG-07 | Kural testleri |
| Merkezi rol yönetimi | FR-08, FR-10, `roles` | Kural testleri |
| Loading, error, empty | KG-04, SD-22 | Widget testleri |
| Responsive tasarım | KG-06 | Widget testleri |
| Arama ve süzme | FR-21, FR-52, FR-53, FR-80 | Birim ve widget testleri |
| Bildirim | FR-75 – FR-78 | Bildirim kümesi |
| Raporlama | FR-81, FR-82 | Rapor kümesi |
| Android'de çalışma | KG-01 | Cihazda deneme |
| PDD dokümanları | `docs/` | Her küme |
| Prompt kaydı | `docs/prompts/GUNLUK.md` | Her küme |

### 9.3 Açık sorular

Yok. Karar verilen konular: ekiplerin 7/24 çalıştığı, bir kişinin tek ekibe bağlı olduğu ve bir vardiyanın tek nöbetçisi olduğu varsayılmıştır (`docs/01-project-overview.md`, bölüm 6).
