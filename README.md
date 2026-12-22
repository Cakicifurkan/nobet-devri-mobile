# NöbetDevri

BT ve güvenlik operasyon (SOC) ekipleri için vardiya devir teslim uygulaması. Bir güvenlik olayının sorumluluğu, gelen nöbetçinin açık kabulü ya da kıdemli analistin gerekçeli kararı olmadan el değiştirmez.

İnönü Üniversitesi Yazılım Mühendisliği, Mobil Yazılım Geliştirme dersi dönem projesi.

## Yöntem

Proje, Prompt Driven Development (PDD) yaklaşımıyla geliştirilir. Sıra her özellikte aynıdır:

gereksinim → prompt → inceleme → kod ve test → günlük

- Yapay zekâya verilen bütün promptlar: [`docs/prompts/`](docs/prompts/)
- Ne üretildi, incelemede ne bulundu, ne düzeltildi: [`docs/prompts/GUNLUK.md`](docs/prompts/GUNLUK.md)
- Kodun ilk satırındaki `// P-3.3`, o dosyayı üreten promptu gösterir. Test adındaki `AC-3.6`, sınadığı kabul kriteridir.

## Dokümanlar

| Dosya | İçerik |
|---|---|
| [01](docs/01-project-overview.md) | Problem, roller, kapsam, kaynaklar |
| [02](docs/02-functional-requirements.md) | Gereksinimler, iş kuralları, yetki matrisi, sınır durumlar, tehditler |
| [03](docs/03-technical-architecture.md) | Katmanlar, mimari kararlar |
| [04](docs/04-database-design.md) | 17 koleksiyon, ilişkiler, dizinler |
| [05](docs/05-ui-ux-guidelines.md) | 20 ekran, gezinme, görsel değerler |
| [06](docs/06-authentication-authorization.md) | Akışlar ve Firestore kuralları |

## Durum

| Küme | İçerik | Durum |
|---|---|---|
| 01 | Gereksinimler | Tamam |
| 02 | Tasarım | Tamam |
| 03 | Devir teslim çekirdeği | Tamam |
| 04 | Olay, vardiya, kanıt ve playbook kuralları | Tamam |
| 05 | Firestore kuralları ve kural testleri | Tamam |
| 06 | Veri katmanı ve kimlik doğrulama | Tamam |
| 07 | Ekranlar | Tamam |
| 08 | Telefonda deneme ve son denetim | Sürüyor |

## Kurulum

Gerekenler: Flutter 3.47 ya da üstü, Android SDK, Node.js.

1. Firebase'de bir proje aç. **Authentication > Email/Password** yöntemini etkinleştir, **Firestore** veritabanını production kipinde oluştur.
2. Android uygulaması ekle (paket adı `com.furkancakici.nobet_devri`) ve inen `google-services.json` dosyasını `android/app/` klasörüne koy. Bu dosya repoda yoktur.
3. `tool\firebase_yukle.bat`: güvenlik kurallarını ve dizinleri Firebase'e yükler.
4. `tool\calistir.bat`: uygulamayı derler ve bağlı telefona kurar. Telefon yoksa bilgisayardaki emülatörü kendisi açar.
5. **İlk yönetici:** Uygulamadan kayıt ol. Firebase konsolunda `users` koleksiyonundaki belgeni aç; önce `role` alanını (türü string) `admin`, sonra `status` alanını `ACTIVE` yap. Uygulama içinden kimse yönetici olamaz (IK-26).

## Testler

| Ne | Nasıl | Sonuç (22.12.2026) |
|---|---|---|
| İş kuralları ve ekranlar | `flutter test` | 119 test geçiyor; domain kapsaması %96 |
| Güvenlik kuralları | `cd test/rules && npm install && npm test` | 65 test geçiyor |
| Uçtan uca senaryo | `test/e2e/senaryo.dart`, web derlemesi ve emülatörle | 18 adım geçiyor |
| Gereksinim izlenebilirliği | `python tool/izlenebilirlik.py` | Kopukluk yok |

Windows'ta `tool\dogrula.bat` kod denetimini, testleri ve izlenebilirlik denetimini birlikte çalıştırır.

## Elle doğrulanacaklar

Otomatik testle ölçülemeyen gereksinimler. Sonuçlar burada olduğu gibi yazılacak.

| Kod | Ne | Sonuç |
|---|---|---|
| FR-04 | Şifre sıfırlama e-postası geliyor mu? | Henüz denenmedi |
| FR-05 | Uygulama kapatılıp açılınca oturum sürüyor mu? | Henüz denenmedi |
| KG-01 | 200 olaylı listenin açılış süresi | Henüz ölçülmedi |
| KG-08 | Çıkıştan sonra çevrimdışı açılınca eski veri görünüyor mu? | Henüz denenmedi |
| KG-14 | Beş olaylı devir kaç dakikada gönderiliyor? (üç kişi) | Henüz ölçülmedi |
