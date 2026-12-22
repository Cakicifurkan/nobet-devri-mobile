# 08 – Deneme ve İyileştirme

**Amaç:** Uygulama gerçek Firebase projesinde kullanılırken çıkan eksikleri kapatmak.

**Bağlam:** `docs/prompts/GUNLUK.md` (emülatörde ilk deneme), `docs/02-functional-requirements.md` (bölüm 1.2, 6), P-4.2, P-7.4.

## Promptlar

### P-8.1 – Yinelenen vardiya planı

Öğrencinin isteği, kendi sözleriyle:

> "bence vardiya girme kısmı çok kullanışlı olmamış. mesela 2 çalışan var diyelim. demekki bu çalışanlar her gün nöbet tutacak. o zaman bunu otomatize edebilmeliyiz. yani zeynep hergün sabah 4 ile akşam 4 arasında nöbet tutacaksa bunu ben kolayca yazabilmeliyim"

```text
Vardiya planlama formuna tekrar ekle: bir kez, her gün, hafta içi her gün. Tekrar seçilince
son gün sorulsun ve kaç vardiya oluşacağı kaydetmeden önce yazsın.
- Her gün için ayrı bir PLANNED vardiya oluştur. Böylece tek bir günün nöbetçisi ya da saati
  sonradan değişebilir; izin ve değişim ayrı bir kural gerektirmez.
- Tek kayıtta en çok 31 vardiya. Hepsi tek işlemde yazılır; bir gün çakışırsa hiçbiri
  kaydedilmez ve çakışan tarih söylenir (SD-28).
- Saatler takvimle hesaplanır; gece yarısını geçen vardiyanın bitişi ertesi güne kalır.
- "Bu ve sonrakileri sil": aynı kişi, aynı ad, bu günden sonrası. Kaç vardiya silineceğini
  söyleyip onay iste (FR-84).
Vardiya listesi en yakın nöbetten başlasın, "Geçmiş" ayrı bir seçenek olsun. En yeni önce
sıralanırsa bir aylık plan girildiğinde bugünün nöbeti listenin dibine düşer.
Plan önceden dolacağı için "sıradaki vardiya" tanımını da düzelt (SD-29): süresi geçmiş plan ve
nöbetçinin kendi sonraki vardiyası sıradaki sayılmaz. Süresi geçmiş plan listede "Başlatılmadı"
diye görünür ve kişinin pasifleştirilmesini engellemez (SD-19).
```

## Kabul Kriterleri

- **AC-8.1** Her gün ve hafta içi seçenekleri doğru günleri üretir; gece vardiyası ertesi güne taşar (FR-83, SD-16).
- **AC-8.2** Seri en çok 31 vardiyadır; uygun gün yoksa neden söylenir.
- **AC-8.3** Çakışan gün tarihiyle söylenir (SD-28).
- **AC-8.4** Süresi geçmiş plan ve nöbetçinin kendi vardiyası sıradaki sayılmaz (SD-29, IK-06).
- **AC-8.5** Yönetici tek formla 30 vardiya planlar ve sayıyı kaydetmeden önce görür.
- **AC-8.6** Toplu silme, sayıyı söyler ve onay ister (FR-84).
- **AC-8.7** Bir aylık plan, güvenlik kurallarının belge sınırı içinde tek işlemde yazılır ve silinir.
- **AC-8.8** Liste en yakın nöbetten başlar, süren vardiya listede kalır, geçmiş ayrı açılır (FR-21).

## Sınır Durumlar

- Nöbetçinin üst üste iki vardiyası varsa devir, araya giren ilk başka kişiye yapılır.
- Seride yalnızca bir gün değiştirilirse diğer günler etkilenmez.

## Kapsam Dışı

- Üç ve daha çok kişinin dönüşümlü düzeni (ör. 2 gün çalış, 1 gün dinlen): her kişi için ayrı seri girilir.
- Seriyi topluca düzenleme: silinip yeniden planlanır.

## Çıktılar

`lib/domain/policies/shift_policy.dart`, `lib/data/shift_repository_impl.dart`, `lib/presentation/shifts/shift_screens.dart` ve testleri
