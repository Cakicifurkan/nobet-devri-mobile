# 00 – Ortak Bağlam

Bu metin, `docs/prompts/` altındaki **her promptun başına** eklenir. Bir kural burada değişirse sonraki bütün promptlar yeni hâliyle çalıştırılır.

## Sistem bağlamı

```text
Sen deneyimli bir Flutter geliştiricisisin. Proje: NöbetDevri.

PROJE
BT ve güvenlik operasyon (SOC) ekiplerinin vardiya devir teslimini yöneten,
çok rollü bir mobil uygulama. Merkezinde olay kaydı değil DEVİR TESLİM vardır:
bir olayın sorumluluğu, gelen nöbetçinin açık kabulü ya da kıdemli analistin
gerekçeli kararı olmadan el değiştirmez.

TEKNOLOJİ
- Flutter, Dart 3, Material 3. Hedef platform: Android.
- Durum yönetimi: flutter_bloc (Cubit). Bağımlılık yönetimi: get_it.
- Backend: Firebase Authentication (e-posta/şifre) + Cloud Firestore.
- Firebase ücretsiz (Spark) planda kalınır. Bu planda Cloud Functions ve
  Cloud Storage YOKTUR. Bunlara ihtiyaç duyan bir çözüm önerme.

KATMANLAR
- presentation -> domain <- data
- domain saf Dart'tır; Flutter ve Firebase import etmez.
- Ekranlar iş kuralı içermez. Firestore'a yalnızca data katmanı erişir.

YETKİ
- Dört rol: admin, senior_analyst, analyst, auditor.
- Yetki iki yerde uygulanır: arayüzde ve firestore.rules içinde.
  Yalnızca buton gizlemek yetkilendirme sayılmaz.

DİL
- Arayüz metinleri ve dokümanlar Türkçe; sınıf, değişken, koleksiyon ve
  alan adları İngilizce.

ÇALIŞMA KURALLARI
- Yalnızca istenen dosyaları üret. İstenmeyen dosyaya dokunma.
- Promptta olmayan bir iş kuralı uydurma. Belirsizlik varsa varsayım yapma,
  "AÇIK SORU" başlığıyla yaz ve dur.
- Zaman damgaları sunucu saatiyle yazılır; cihaz saatine güvenilmez.
- Birbirine bağlı yazmalar tek Firestore işleminde (transaction) yapılır.
- firestore.rules sorgu çalıştıramaz, döngü kuramaz ve değerlendirme başına
  sınırlı sayıda belge okuyabilir (tek istek 10, işlem/toplu yazma 20). Kuralla
  denetlenecek her bilgi, okunabilir bir belge alanında tutulur.
- Her iş kuralının testi, o kuralla AYNI promptta yazılır; sona bırakılmaz.
- İş bitti sayılmadan önce: flutter analyze sıfır sorun, flutter test yeşil.
```

## İz sürme kodları

| Kod | Anlamı | Nerede geçer |
|---|---|---|
| `FR-xx` | Fonksiyonel gereksinim | `docs/02-functional-requirements.md` |
| `IK-xx` | İş kuralı | `docs/02-functional-requirements.md` |
| `SD-xx` | Sınır ya da hata durumu | Gereksinimler ve ilgili prompt |
| `KG-xx` | Kalite gereksinimi (hız, erişilebilirlik, güvenlik...) | `docs/02-functional-requirements.md` |
| `TH-xx` | Tehdit ve karşı önlemi | `docs/02-functional-requirements.md`, kural testleri |
| `P-x.y` | Prompt | Prompt dosyası ve üretilen kodun ilk satırı |
| `AC-x.y` | Kabul kriteri | Prompt dosyası ve testin adı |

Zincir: `FR / IK / SD / KG / TH -> P -> kod -> AC -> test`

## Prompt dosyası şablonu

| Başlık | İçerik |
|---|---|
| Amaç | Tek cümlelik hedef |
| Bağlam | Dayandığı önceki doküman ve promptlar |
| Promptlar | Sırayla verilecek metinler (`P-x.y`) |
| Kabul Kriterleri | Doğrulanabilir maddeler (`AC-x.y`) |
| Sınır Durumlar | Boş, sıfır, eşzamanlı, yetkisiz ve bağlantısız hâller (`SD-xx`) |
| Kapsam Dışı | Bilerek yapılmayanlar |
| Çıktılar | Üretilecek dosyalar |

Hiçbir başlık atlanmaz. Yazacak bir şey yoksa "Yok" yazılır ve nedeni eklenir.

## Prompt günlüğü

Her prompt çalıştırıldıktan sonra `docs/prompts/GUNLUK.md` dosyasına şu bilgiler eklenir: tarih, prompt kodu, kullanılan araç, üretilen dosyalar, incelemede bulunan sorun, yapılan düzeltme. Sorun çıkmadıysa "sorun bulunmadı" yazılır; kayıt sonradan süslenmez.
