# 03 – Devir Teslim Çekirdeği

**Amaç:** IK-04 – IK-16 kurallarını, Flutter ve Firebase olmadan çalışan ve sınanabilen saf Dart koduyla uygulamak.

**Bağlam:** `docs/02-functional-requirements.md` (bölüm 2.2, 2.3, 3.1, 4), `docs/03-technical-architecture.md` (bölüm 3, 5), `docs/04-database-design.md` (3.4 – 3.7).

## Promptlar

### P-3.1 – Ortak yapı taşları

```text
lib/domain/ altında şunları yaz:
- models/enums.dart: UserRole, UserStatus, Severity, ShiftStatus, HandoverStatus,
  HandoverItemStatus, HandoverDecision, IncidentStatus. Her değer, veritabanında
  saklanan adı "code" alanında taşır. Severity ayrıca 1-4 arası "rank" taşır ve
  "needsReadBack" (HIGH, CRITICAL) bilgisini verir.
- rule_violation.dart: RuleViolation(rule, message). rule, "IK-08" gibi kural
  kodudur; message kullanıcıya gösterilecek Türkçe metindir.
- validation/limits.dart: docs/02 bölüm 4'teki sınırlardan bu kümede gerekenler.
  Uzunluk, baştaki ve sondaki boşluk atılarak ve karakter sayısıyla ölçülür.
```

### P-3.2 – Modeller

```text
lib/domain/models/ altında değişmez sınıflar yaz: AppUser, HandoverNote, Incident,
Shift, Handover, HandoverItem.
- Bütün alanlar final, listeler değiştirilemez.
- Incident bu kümede yalnızca devrin gerektirdiği alanları taşır; kalan alanlar olay
  kümesinde eklenir.
- HandoverItem kimliğini "{handoverId}_{incidentId}" olarak kendisi üretir.
```

### P-3.3 – HandoverPolicy

```text
lib/domain/policies/handover_policy.dart dosyasını yaz. Sınıf durum tutmaz; güncel
durumu alır, yeni durumu döndürür ya da RuleViolation fırlatır. Girdiyi değiştirmez.

- start: ACTIVE vardiyanın nöbetçisi başlatır. Ardıl vardiya PLANNED olmalı (SD-06) ve
  nöbetçisi başkası olmalı (IK-06). Verilen olaylar, vardiyanın openIncidentIds
  listesiyle birebir aynı olmalı (IK-04). Kalemler canlı nottan dolar.
- editItem: yalnızca giden nöbetçi, yalnızca DRAFT kalem.
- submit: bütün kalemlerin zorunlu alanları dolu olmalı (IK-05). Kalemler PENDING olur.
- submitItem: SUBMITTED devirdeki DRAFT kalemi PENDING yapar (SD-02, IK-10 c sonrası).
- cancel: yalnızca DRAFT devir.
- addIncident: devir sürerken açılan olayı DRAFT kalem olarak ekler (SD-02).
- accept: gelen nöbetçi; PENDING kalem; HIGH ve CRITICAL'da geri okuma (IK-08).
- reject: gelen nöbetçi; PENDING kalem; gerekçe 20-500 (IK-09).
- decide: REJECTED kalem; IK-10, IK-11, IK-12. Reddeden kişi kalemde saklanır; gelen
  nöbetçi sonradan değişse bile kendi reddine karar veremez.
- settleClosedIncident: olay kapanınca sonuçlanmamış kalemi SETTLED yapar (SD-03).
- changeIncoming: admin, gerekçeyle (SD-04).
- complete: IK-14, IK-15, SD-01.

Sorumluluğu değiştiren işlemler sonucu "newOwnerId" ile bildirir; böylece veri katmanı
olayı, vardiyaları ve kanıt zincirini aynı transaction içinde günceller (IK-13, IK-21).
Sonuçlanmış kalem ya da tamamlanmış devir üzerindeki her işlem IK-16 ile reddedilir.
```

### P-3.4 – Testler

```text
test/domain/handover_policy_test.dart dosyasını yaz.
- Test adı, kabul kriterinin koduyla başlar: "AC-3.4 ...".
- Her kural için en az bir olumlu, bir olumsuz test.
- Reddedilen işlemde yalnızca hata türünü değil, RuleViolation.rule değerini de sına.
test/architecture_test.dart: lib/domain altında "package:flutter", "firebase" ya da
"cloud_firestore" içe aktaran dosya varsa başarısız olur (KG-13).
```

## Kabul Kriterleri

- **AC-3.1** Başlatılan devirde her açık olay için bir kalem vardır ve kalem canlı nottan dolar (IK-04).
- **AC-3.2** Vardiyanın listesinden bir olay eksik ya da fazla verilirse devir başlamaz (IK-04).
- **AC-3.3** Ardıl vardiya yoksa ya da nöbetçisi aynı kişiyse devir başlamaz (IK-06, SD-06).
- **AC-3.4** Zorunlu alanı boş kalem varken devir gönderilemez; HIGH ve CRITICAL'da risk alanı da zorunludur (IK-05).
- **AC-3.5** Kabul, tek kalemi sonuçlandırır ve sorumluluğu yalnızca o olay için geçirir (IK-07, IK-13).
- **AC-3.6** HIGH ve CRITICAL kalem geri okumasız kabul edilemez; LOW ve MEDIUM edilir (IK-08).
- **AC-3.7** Gerekçesi 20 karakterden kısa ret geçersizdir; geçerli ret sorumluluğu değiştirmez (IK-09, IK-13).
- **AC-3.8** Üç karar da doğru sonucu verir; admin olay üstlenemez (IK-10).
- **AC-3.9** Kalem ikinci kez düzeltmeye gönderilemez (IK-11).
- **AC-3.10** Reddeden ve giden nöbetçi karar veremez, kıdemli analist olsalar bile (IK-12).
- **AC-3.11** Bekleyen kalem varken devir tamamlanamaz (IK-14).
- **AC-3.12** Tamamlama devri, iki vardiyayı ve ekibin yürürlükteki vardiyasını birlikte döndürür (IK-15).
- **AC-3.13** Sonuçlanmış kalem ve tamamlanmış devir değiştirilemez (IK-16).
- **AC-3.14** Kalemsiz devir yalnızca açık onayla tamamlanır (SD-01).
- **AC-3.15** Gönderilmiş devirde açılan olay taslak kalem olarak eklenir ve tamamlamayı bekletir (SD-02).
- **AC-3.16** Kapanan olayın kalemi SETTLED olur ve bekleyenlerden çıkar (SD-03).
- **AC-3.17** Gelen nöbetçiyi yalnızca admin, gerekçeyle değiştirebilir (SD-04).
- **AC-3.18** Domain katmanı Flutter ve Firebase içe aktarmaz (KG-13).

## Sınır Durumlar

- Yalnızca boşluktan oluşan metin boş sayılır.
- Pasif kullanıcı, nöbetçi olsa bile hiçbir işlem yapamaz.
- Girdi olarak verilen nesneler değişmez; hata durumunda yarım kalmış durum oluşmaz.

## Kapsam Dışı

- Firestore'a yazma, denetim kaydı ve bildirim: veri katmanı kümesi.
- Ekranlar.

## Çıktılar

`lib/domain/**`, `test/domain/handover_policy_test.dart`, `test/architecture_test.dart`
