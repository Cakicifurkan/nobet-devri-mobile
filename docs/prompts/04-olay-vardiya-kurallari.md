# 04 – Olay, Vardiya, Kanıt ve Playbook Kuralları

**Amaç:** Devir dışındaki iş kurallarını (IK-01 – IK-03, IK-17 – IK-23, IK-26 – IK-28) saf Dart koduyla uygulamak.

**Bağlam:** `docs/02-functional-requirements.md` (bölüm 2.1, 2.4, 2.5, 3, 4, 6), `docs/03-technical-architecture.md` (bölüm 5), `docs/04-database-design.md` (3.4, 3.7 – 3.15), P-3.1 – P-3.4.

## Promptlar

### P-4.1 – Kalan modeller ve sınırlar

```text
- enums.dart dosyasına docs/04'teki kalan durum listelerini ekle. Bilinmeyen kod okunursa
  sessizce varsayılana düşme, hata ver.
- Incident modelini docs/04 bölüm 3.7'deki alanlarla tamamla. "Not güncel değil" bilgisini
  model hesaplar: not yoksa ya da nottan sonra hareket varsa doğrudur (FR-27).
- Team, IncidentEvent, Evidence, CustodyEvent, Asset, Indicator, Playbook, PlaybookRun,
  Escalation, AppNotification, AuditLog, RoleInfo sınıflarını yaz. Hepsi değişmezdir.
- limits.dart dosyasını docs/02 bölüm 4'teki bütün alanlarla tamamla.
```

### P-4.2 – ShiftPolicy ve AccessPolicy

```text
ShiftPolicy: plan, edit, remove, startFirst.
- plan ve edit yalnızca admin; süre 1-24 saat; nöbetçi aynı ekipten etkin analist ya da
  kıdemli analist; kişinin kapanmamış başka vardiyasıyla çakışamaz (IK-02). Bitişi
  başkasının başlangıcına eşit olan vardiya çakışma sayılmaz.
- edit ve remove yalnızca PLANNED ve bir devrin hedefi olmayan vardiyada.
- startFirst: ekibin yürürlükte vardiyası yokken, vardiyanın nöbetçisi (IK-01, SD-10).
AccessPolicy: canReadTeam (IK-28), approve, disable, enable, changeRole, role göre ekran izni.
- Kimse kendi rolünü, ekibini, durumunu değiştiremez (IK-26).
- Vardiyası ya da açık olayı olan kişinin rolü, ekibi, durumu değişemez (SD-19).
- Kullanıcı silme işlemi yazma; istenirse IK-27 ile reddet.
```

### P-4.3 – IncidentPolicy

```text
- open: ekibin yürürlükteki vardiyasının nöbetçisi; en çok 50 açık olay (IK-03, SD-25).
- changeStatus: docs/02 bölüm 2.4'teki tablo; tabloda olmayan geçiş reddedilir.
- changeSeverity: yükseltme sorumlu, düşürme kıdemli analist, her ikisi gerekçeli (IK-19).
- close: IK-17, IK-18, SD-24. reopen: SD-23. assign: IK-20.
- requireOwner: sorumlu olmayanın ve kapalı olayın yazma işlemlerini reddeder.
Devir sürerken önem değişirse kalemin önemi de değişir. Gönderilmiş kalemin risk alanı
yeni öneme yetmiyorsa kalem taslağa döner (SD-27).
```

### P-4.4 – EvidencePolicy, EscalationPolicy, PlaybookPolicy, IndicatorParser

```text
- Evidence: add (SHA-256, alınma anı, en çok 50), verify (eşleşti ya da eşleşmedi), void
  (gerekçe, bir kez; IK-22), transfer (sorumlu değişince tek halka; IK-21).
- Escalation: open, withdraw (yalnızca açan, yalnızca elle açılmış), decide, sıralama (FR-62).
- Playbook: validate, start (şablonun kopyası; IK-23), completeStep, skipStep, abort.
  Son adım sonuçlanınca çalıştırma kendiliğinden COMPLETED olur.
- IndicatorParser: "hxxp" ve "[.]" biçimini asıl biçime çevirir, türüne göre doğrular.
```

### P-4.5 – ReportPolicy ve arama metni

```text
- ReportPolicy: önem ve duruma göre sayılar, ortalama kapanma süresi, ret oranı, ortalama
  devir süresi (FR-81, FR-82). Hesaplanacak kayıt yoksa sonuç null'dır (SD-26).
- SearchText: başlığı Türkçe kurallarla küçük harfe çevirip kelime başlarına ayırır.
  I/ı ve İ/i aynı aramada eşleşir (KG-11).
```

### P-4.6 – Testler

```text
Her policy için test/domain altında bir dosya. Kurallar P-3.4 ile aynı: ad kabul kriteriyle
başlar, reddedilen işlemde RuleViolation.rule değeri sınanır.
```

## Kabul Kriterleri

- **AC-4.1** Çakışan vardiya planlanamaz, uç uca vardiya planlanır (IK-02).
- **AC-4.2** Yürürlükte vardiya varken ikinci vardiya başlatılamaz (IK-01).
- **AC-4.3** Bir devrin hedefi olan ya da başlamış vardiya düzenlenemez, silinemez.
- **AC-4.4** Nöbetçi olmayan olay açamaz; 50 açık olayda yenisi açılamaz (IK-03, SD-25).
- **AC-4.5** Durum tablosundaki her geçiş çalışır, tabloda olmayan her geçiş reddedilir (FR-45).
- **AC-4.6** Sorumlu önemi yükseltir ama düşüremez; kıdemli analist düşürür (IK-19).
- **AC-4.7** Kapatma zorunlu alanları ister; analist kapatamaz (IK-17).
- **AC-4.8** CRITICAL olayı kendi sorumlusu kapatamaz (IK-18).
- **AC-4.9** Tekrar olarak kapatılan olay, kendisini ya da başka bir tekrarı gösteremez (SD-24).
- **AC-4.10** Yeniden açılan olay, açan kıdemli analistin olur (SD-23).
- **AC-4.11** Atama yalnızca kendine ya da yürürlükteki nöbetçiye yapılır; devirdeki olay atanamaz (IK-20).
- **AC-4.12** Sorumlu değişince zincire kimden, kime ve neden bilgisi olan tek halka eklenir (IK-21).
- **AC-4.13** Kanıt bir kez, gerekçeyle geçersiz sayılır; başka değişiklik yoktur (IK-22).
- **AC-4.14** SHA-256 doğrulaması büyük harfi kabul eder, eşleşmeyen özeti "eşleşmedi" olarak kaydeder.
- **AC-4.15** Çalıştırma, şablon sonradan değişse de aynı kalır (IK-23).
- **AC-4.16** Son adım sonuçlanınca çalıştırma tamamlanır; atlama gerekçe ister.
- **AC-4.17** Kimse kendi yetkisini değiştiremez; üstünde iş olan kişi değiştirilemez; kullanıcı silinemez (IK-26, IK-27, SD-19).
- **AC-4.18** Analist başka ekibin verisini okuyamaz, admin ve denetçi okur (IK-28).
- **AC-4.19** Zararsızlaştırılmış IOC asıl biçimine döner; türüne uymayan değer reddedilir (FR-65, FR-66).
- **AC-4.20** Eskalasyonlar önce öneme, sonra bekleme süresine göre sıralanır (FR-62).
- **AC-4.21** Kapanmış olay yoksa ortalama hesaplanmaz (SD-26).
- **AC-4.22** Arama, "IŞIK" ile "ışık", "İstanbul" ile "istanbul" kelimelerini eşleştirir (KG-11).
- **AC-4.23** Devir sürerken önemi yükselen olayın eksik kalemi taslağa döner (SD-27).
- **AC-4.24** Nottan sonra hareket olursa not "güncel değil" sayılır (FR-27).

## Sınır Durumlar

- Gece yarısını geçen vardiya, başlangıç ve bitiş anıyla hesaplanır (SD-16).
- Eskalasyonun önemi eşitse uzun bekleyen önce gelir.
- Metin alanlarında yalnızca boşluk, boş sayılır.

## Kapsam Dışı

- IK-24 ve IK-25: veri yazma biçimiyle ilgilidir; P-5.x ve P-6.x.
- Firestore ve ekranlar.

## Çıktılar

`lib/domain/models/**`, `lib/domain/policies/**`, `lib/domain/validation/**`, `test/domain/**`
