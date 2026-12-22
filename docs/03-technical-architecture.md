# 03 – Teknik Mimari

> Üreten prompt: `P-2.1` · Kaynak: `docs/prompts/02-tasarim.md`

## 1. Genel yapı

```mermaid
flowchart LR
    UI[presentation<br/>ekranlar ve Cubit] --> D[domain<br/>modeller, kurallar, arayüzler]
    DATA[data<br/>Firestore ve Auth] --> D
    DATA --> FB[(Firebase)]
    FB --- R{{firestore.rules}}
```

İki dış katman da domain'e bağlıdır, domain hiçbirine bağlı değildir. Bu sayede devir teslim kuralları internet, telefon ya da Firebase olmadan sınanabilir.

## 2. Klasörler

```text
lib/
  app.dart         uygulamanın kökü
  core/            tema, rota, bağımlılık kaydı, ortak hata türleri
  domain/
    models/        değişmez veri sınıfları ve durum listeleri
    policies/      iş kuralları (IK-xx); saf fonksiyonlar
    repositories/  veri kaynağı arayüzleri
  data/
    mappers/       Firestore belgesi <-> model
    repositories/  arayüzlerin Firestore karşılıkları
  presentation/
    <modül>/       ekran, Cubit ve modüle özel parçalar
    shared/        ortak görünümler (boş, hata, yükleniyor, önem etiketi)
test/              lib ile aynı düzende
firestore.rules    sunucu tarafındaki yetki ve bütünlük kuralları
docs/              gereksinimler, tasarım ve promptlar
tool/              denetim ve kurulum betikleri
```

## 3. İçe aktarma sınırları

| Katman | İçe aktarabilir | İçe aktaramaz |
|---|---|---|
| `domain` | Yalnızca `dart:` ve kendi içi | `flutter`, `firebase_*`, `cloud_firestore`, `data`, `presentation` |
| `data` | `domain`, `core`, Firebase paketleri | `presentation` |
| `presentation` | `domain`, `core`, Flutter | `data`, Firebase paketleri |

Bu sınırları `test/architecture_test.dart` denetler (KG-13). `data` ile `presentation` yalnızca `core/di.dart` içinde buluşur.

## 4. Kritik bir işlemin yolu: kalem kabulü

```mermaid
sequenceDiagram
    participant E as Ekran
    participant C as HandoverCubit
    participant R as HandoverRepository
    participant P as HandoverPolicy
    participant F as Firestore ve kurallar
    E->>C: kabul et (kalem, geri okuma)
    C->>R: accept(...)
    R->>F: transaction başlat, belgeleri oku
    F-->>R: güncel kalem, devir, olay, vardiyalar
    R->>P: accept(güncel durum, kişi, geri okuma)
    alt kural ihlali
        P-->>C: RuleViolation(IK-08, mesaj)
        C-->>E: mesajı göster
    else uygun
        P-->>R: yeni durum
        R->>F: sekiz belgeyi birlikte yaz
        F->>F: firestore.rules aynı koşulları yeniden denetler
        F-->>E: güncel durum
    end
```

Kural transaction **içinde** okunan güncel durumla çalışır. Ekrandaki veri birkaç saniye eski olsa bile karar güncel veriye göre verilir (SD-11).

Aynı kural iki kez yazılır: domain'de ve `firestore.rules` içinde. Bu bir tekrar değil, iki ayrı görevdir. Domain, kullanıcıya anlaşılır mesaj verir. Kurallar, uygulamayı atlayan birini durdurur.

## 5. İş kuralları nerede yaşar?

| Sınıf | Kurallar |
|---|---|
| `HandoverPolicy` | IK-04 – IK-16 |
| `ShiftPolicy` | IK-01, IK-02 |
| `IncidentPolicy` | IK-03, IK-17 – IK-20 |
| `EvidencePolicy` | IK-21, IK-22 |
| `PlaybookPolicy` | IK-23 |
| `AccessPolicy` | IK-26 – IK-28 |

IK-24 ve IK-25 veri yazma biçimiyle ilgilidir; `data` katmanında ve kurallarda uygulanır.

Policy sınıfları durum tutmaz: girdi olarak güncel durumu alır, yeni durumu döndürür ya da `RuleViolation` fırlatır. `RuleViolation`, kuralın kodunu ve kullanıcıya gösterilecek mesajı taşır.

## 6. Hatalar

| Tür | Ne zaman | Kullanıcının gördüğü |
|---|---|---|
| `RuleViolation` | İş kuralı bozuldu | Kuralın kendi mesajı |
| `ValidationFailure` | Alan sınırı aşıldı | Alanın altında, bölüm 4'teki mesaj |
| `PermissionFailure` | Kurallar isteği reddetti | "Bu işlem için yetkin yok ya da kayıt az önce değişti. Ekranı yenile." |
| `OfflineFailure` | Bağlantı yok | "Bu işlem için internet gerekli." |
| `TimeoutFailure` | 10 saniyede yanıt yok | "Yanıt gelmedi. Durumu kontrol edip yeniden dene." |
| `UnknownFailure` | Diğer | "Beklenmeyen bir sorun oldu. Yeniden dene." |

## 7. Paketler

| Paket | Neden |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Kimlik ve veri |
| `flutter_bloc` | Ekran durumunu iş kuralından ayırır, Cubit tek başına sınanır |
| `get_it` | Testte gerçek depo yerine sahtesini vermeyi sağlar |
| `go_router` | Role göre yönlendirme ve "yetkiniz yok" ekranı tek yerden yönetilir |
| `intl` | Türkçe tarih ve saat biçimi (KG-11) |
| `bloc_test`, `mocktail` (geliştirme) | Cubit testleri |
| `flutter_lints` (geliştirme) | Kod denetimi |

## 8. Mimari kararlar

| Karar | Seçilen | Reddedilen | Neden |
|---|---|---|---|
| Backend | Firestore ve kurallar | Kendi sunucumuz | Duyuru Firebase'i öneriyor; sunucu barındırma ve bakım yükü yok |
| Sunucu denetimi | `firestore.rules` | Cloud Functions | Ücretsiz planda yok |
| Durum yönetimi | Cubit | Bloc (olay sınıflarıyla) | Ekranlar basit komutlar gönderiyor; olay sınıfı ek dosya getirir, fayda getirmez |
| Olay numarası | Belge kimliğinden türetilen kısa kod | Artan sayaç | Sayaç, her olayda tek belgeye yazma demektir; aynı anda açılan olaylar birbirini bekler |
| Kanıt zinciri | Olay başına tek devir halkası | Kanıt başına halka | İşlem boyu kanıt sayısıyla büyümez, erişim sınırı aşılmaz |
| Model üretimi | Elle yazılan sınıflar | Kod üreten paketler | Hocaya gösterilecek kodun tamamı okunabilir kalır |
