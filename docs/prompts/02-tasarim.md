# 02 – Tasarım

**Amaç:** Gereksinimleri mimari, veri modeli, ekranlar ve yetki kuralları olarak kesinleştirmek; kod yazarken karar bırakmamak.

**Bağlam:** `00-ortak-baglam.md`, `docs/01-project-overview.md`, `docs/02-functional-requirements.md`. Bu kümede kod üretilmez.

## Promptlar

### P-2.1 – Teknik mimari

```text
docs/03-technical-architecture.md dosyasını yaz.
- Klasör yapısı ve her klasörün tek cümlelik görevi.
- Bağımlılık yönü: presentation -> domain <- data. Yasak importları tablo olarak ver.
- Bir kritik işlemin (kalem kabulü) ekrandan Firestore'a kadar izlediği yol,
  sıra diyagramıyla.
- İş kuralının nerede yaşadığı: domain içindeki "policy" sınıfları. Kural ihlali,
  kural kodunu taşıyan RuleViolation ile bildirilir.
- Hata türleri ve kullanıcıya nasıl çevrildikleri.
- Paket listesi: her paket için neden gerektiği. Gerekçesi olmayan paket eklenmez.
- Mimari kararlar: seçilen, reddedilen seçenek ve neden.
```

### P-2.2 – Veritabanı

```text
docs/04-database-design.md dosyasını yaz.
- 17 koleksiyonun her alanı: ad, tür, zorunluluk, açıklama.
- İlişki diyagramı (Mermaid erDiagram).
- firestore.rules sorgu çalıştıramadığı için bilerek tekrarlanan alanları ayrı bir
  tabloda topla: alan, neden var, hangi işlem günceller.
- Her kritik işlem için aynı transaction içinde yazılan belgelerin listesi ve sayısı.
- Gereken bileşik dizinler.
- Belge kimliği kuralları. Kalem kimliği "{handoverId}_{incidentId}" olur; böylece
  aynı olay bir devire iki kez giremez.
```

### P-2.3 – Arayüz

```text
docs/05-ui-ux-guidelines.md dosyasını yaz.
- 20 ekran: ad, rota, erişen roller, içerik, boş/hata/yükleniyor görünümü, karşıladığı FR.
- Role göre alt menü.
- Gezinme haritası (Mermaid).
- Renk, yazı ve boşluk değerleri. Önem renklerinin karşıtlık oranını yaz (KG-05).
- Devir hazırlama ve devir teslim alma ekranlarını ayrıntılı anlat: uygulamanın kalbi
  bu ikisidir.
- Metin dili: kısa, "sen" diliyle, ne yapılacağını söyleyen.
```

### P-2.4 – Kimlik doğrulama ve yetkilendirme

```text
docs/06-authentication-authorization.md dosyasını yaz.
- Kayıt, onay, giriş, çıkış ve pasifleştirme akışları.
- Yetki kararının verildiği üç yer ve her birinin görevi: arayüz, domain, kurallar.
- Her koleksiyon için create, update, delete koşullarını cümleyle yaz; bunlar
  firestore.rules dosyasına birebir çevrilecek.
- Kritik işlemlerde aynı transaction'da aranan belgeler.
- Belge erişim bütçesi: kritik işlemde kuralların okuduğu belge sayısı. Sınır 20.
- Kural test planı: her matris hücresi için bir izin, bir ret testi.
```

## Kabul Kriterleri

- **AC-2.1** 17 koleksiyonun tamamının alanları yazılıdır.
- **AC-2.2** 20 ekranın her biri en az bir `FR` koduna bağlıdır.
- **AC-2.3** Her `FR` en az bir ekranda ya da veri işleminde karşılık bulur.
- **AC-2.4** Bölüm 9.1'de "✓" ya da "◐" işaretli her kuralın baktığı alan veri modelinde vardır.
- **AC-2.5** Kritik işlemlerin hiçbiri belge erişim sınırını aşmaz.
- **AC-2.6** Metin ve önem renklerinin karşıtlığı en az 4,5:1'dir.

## Sınır Durumlar

- Bir transaction'da değişen belge sayısı kanıt sayısıyla büyümemelidir: kanıt başına değil, olay başına tek zincir halkası yazılır (IK-21).
- `teams.currentShiftId` ile vardiyanın durumu çelişirse doğru kabul edilen, ekip belgesidir.

## Kapsam Dışı

- Kod, ekran görüntüsü ve kural dosyasının kendisi. Sonraki kümelerde üretilir.

## Çıktılar

`docs/03-technical-architecture.md`, `docs/04-database-design.md`, `docs/05-ui-ux-guidelines.md`, `docs/06-authentication-authorization.md`
