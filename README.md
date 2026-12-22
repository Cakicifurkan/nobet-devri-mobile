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
| 03 | Devir teslim çekirdeği | Tamam, 23 test geçiyor |
| 04 | Olay, vardiya, kanıt ve playbook kuralları | Sırada |
| 05 | Firestore kuralları ve kural testleri | |
| 06 | Veri katmanı ve kimlik doğrulama | |
| 07 | Ekranlar | |
| 08 | Rapor, erişilebilirlik ve son denetim | |

## Doğrulama

Windows'ta `tool\dogrula.bat` dosyasına çift tıkla. Kod denetimini, testleri ve izlenebilirlik denetimini çalıştırır, sonucu `raporlar\dogrulama.txt` dosyasına yazar.
