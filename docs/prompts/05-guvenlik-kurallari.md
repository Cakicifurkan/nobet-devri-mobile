# 05 – Firestore Güvenlik Kuralları

**Amaç:** Yetki matrisini ve iş kurallarını, uygulamayı atlayan birinin de aşamayacağı biçimde sunucu tarafında uygulamak.

**Bağlam:** `docs/02-functional-requirements.md` (bölüm 3, 5, 8, 9.1), `docs/04-database-design.md`, `docs/06-authentication-authorization.md` (bölüm 3 – 7).

## Promptlar

### P-5.1 – firestore.rules ve dizinler

```text
docs/06 bölüm 4'teki koşulları firestore.rules dosyasına çevir.
- Koleksiyon başına bir match bloğu; her izinli işlem için adı ne yaptığını söyleyen bir
  fonksiyon (accepted, rejected, decided...). Hiçbir dala uymayan istek reddedilir.
- Tablodaki her iş kuralının kodu (IK-xx), onu uygulayan satırın üstünde yorum olarak geçer.
- Birlikte yazılması gereken belgeler getAfter ile karşılıklı denetlenir: kalem olayı,
  olay kalemi, devir iki vardiyayı arar. Biri eksikse hepsi reddedilir.
- Tek yazmada 10, transaction'da 20 belge erişimini aşma.
- docs/04 bölüm 6'daki sorgular için firestore.indexes.json yaz.
```

### P-5.2 – Kural testleri

```text
test/rules/ altında Firestore emülatörüyle çalışan testler yaz. İstekler uygulama kodundan
geçmez, doğrudan gönderilir.
- Her izin için "geçer", her yasak için "reddedilir" testi.
- TH-01 - TH-10 ve TH-12 için birer saldırı testi.
- Birlikte yazılan belgeleri tek tek eksiltip her seferinde reddedildiğini göster.
- Test adında kural ya da tehdit kodu geçer.
```

## Kabul Kriterleri

- **AC-5.1** Kayıt yalnızca rolsüz ve onay bekleyen hesap açar (FR-01).
- **AC-5.2** Vardiyayı yalnızca admin, 1-24 saat arasında planlar (FR-18).
- **AC-5.3** Nöbetçi devri bütün açık olaylarıyla başlatır (FR-28).
- **AC-5.4** Kabulde yazılan belgelerden biri eksikse hiçbiri yazılmaz (IK-13).
- **AC-5.5** Yorumu yalnızca ekip, kendi adına yazar (FR-50).
- **AC-5.6** Varlık ve IOC yalnızca açık olayın sorumlusuna açıktır (FR-68).
- **AC-5.7** Bildirimi yalnızca alıcısı okur ve siler (FR-77, FR-78).
- **AC-5.8** Elli olaylı devir, belge erişim sınırını aşmadan tek işlemde başlar.

## Sınır Durumlar

- Pasif ve onaysız hesap: açık oturumla bile hiçbir belge okunamaz (TH-09).
- Tanımlanmamış koleksiyon herkese kapalıdır.
- Kalemin önemi düşük yazılırsa kabul reddedilir (IK-08).

## Kapsam Dışı

- TH-11 (giriş mesajı): arayüz testi, küme 07.
- Vardiya çakışması ve geri okumanın anlamı: kurallarla denetlenemez, `docs/06` bölüm 6.

## Çıktılar

`firestore.rules`, `firestore.indexes.json`, `firebase.json`, `test/rules/**`
