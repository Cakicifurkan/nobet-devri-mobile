# 06 – Kimlik Doğrulama ve Yetkilendirme

> Üreten prompt: `P-2.4` · Kaynak: `docs/prompts/02-tasarim.md`

Yetkilerin listesi `docs/02-functional-requirements.md` bölüm 5'teki matristir. Bu doküman, matrisin nasıl uygulandığını anlatır.

## 1. Akışlar

| Akış | Adımlar |
|---|---|
| Kayıt | Auth hesabı açılır → `users/{uid}` rolsüz ve `PENDING_APPROVAL` yazılır → "Onay bekliyor" ekranı |
| Onay | Admin rol ve ekip seçer → durum `ACTIVE` olur, denetim kaydı ve bildirim yazılır |
| Giriş | Auth doğrular → `users/{uid}` okunur → duruma göre Panel, Onay bekliyor ya da "Hesabın kapatıldı" |
| Çıkış | Oturum kapatılır → Firestore yerel önbelleği silinir (KG-08) |
| Pasifleştirme | Admin durumu `DISABLED` yapar → kişinin sonraki ilk isteği reddedilir → giriş ekranına döner (SD-21) |
| İlk admin | Firebase konsolundan `role: admin`, `status: ACTIVE` elle yazılır. Uygulama içinden admin olunamaz. |

Kayıt sırasında Auth hesabı açılıp kullanıcı belgesi yazılamazsa, uygulama sonraki girişte eksik belgeyi yeniden oluşturur.

## 2. Yetki üç yerde

| Yer | Görevi | Atlanabilir mi? |
|---|---|---|
| Arayüz | Yapamayacağı işi göstermemek | Evet, uygulamayı değiştiren atlar |
| Domain | Neden yapamadığını söylemek | Evet, uygulamayı değiştiren atlar |
| `firestore.rules` | İzin vermemek | Hayır |

Güvenlik yalnızca üçüncüye dayanır. İlk ikisi kullanıcı içindir.

## 3. Ortak koşullar

| Ad | Anlamı |
|---|---|
| `aktif` | Oturum var ve `users/{uid}.status == ACTIVE` (TH-09) |
| `ekibim(t)` | Kişinin `teamId` değeri `t` (IK-28) |
| `okur(t)` | `aktif` ve (admin ya da auditor ya da `ekibim(t)`) |
| `denetimli(işlem)` | Belgedeki `lastAuditId` değişmiş; o kimlikteki denetim kaydı aynı işlemde oluşmuş; `actorId` oturumdaki kişi, `action` beklenen işlem, `targetId` bu belge (IK-25) |
| `şimdi(alan)` | Alan, `request.time` değerine eşit (TH-06) |

## 4. Koleksiyon kuralları

Okuma, aksi yazmadıkça `okur(teamId)` koşuluna bağlıdır. `delete`, aksi yazmadıkça herkese kapalıdır.

### users
- **read:** Kişinin kendisi; `aktif` admin ve auditor; aynı ekipten `aktif` kullanıcı. Admin kayıtlarını her `aktif` kullanıcı okur: nöbetçi yöneticisini tanır ve ona bildirim gönderebilir.
- **create:** Kimlik `uid` ile aynı, rol ve ekip boş, durum `PENDING_APPROVAL`.
- **update (kendisi):** Yalnızca `displayName`, `themeMode`, `updatedAt` değişebilir (TH-01).
- **update (admin):** Hedef kendisi değil (IK-26). Yalnızca `role`, `teamId`, `status`, `updatedAt`, `lastAuditId` değişir. `ACTIVE` kullanıcının rolü dolu; analyst ve senior_analyst ise ekibi de dolu. `denetimli`.
- **delete:** Kapalı (IK-27).

### roles
- **read:** `aktif`. **create:** admin, yalnızca dört rol adı için, bir kez. **update, delete:** Kapalı.

### teams
- **create, update (ad, arşiv):** admin. Yürürlükte vardiya varken arşivlenemez.
- **update (`currentShiftId`):** Gösterilen vardiya aynı işlemde `ACTIVE` olmuş ve nöbetçisi oturumdaki kişi (IK-01, IK-15).

### shifts
- **create:** admin; durum `PLANNED`, `openIncidentIds` boş, süre 1-24 saat.
- **update (plan):** admin; durum `PLANNED` iken ve `PLANNED` kalarak. Süren devirde yalnızca `ownerId`, devrin `toUserId` değişikliğiyle birlikte (SD-04).
- **update (durum):** Bölüm 2.1'deki geçişler, ilgili nöbetçi tarafından.
- **update (`openIncidentIds`):** Bir yazmada en çok bir olay eklenir ya da çıkar; o olayın sorumlusu ya da durumu aynı işlemde buna uygun değişmiştir.
- **delete:** admin; yalnızca `PLANNED`.

### handovers
- **create:** Kişi, `ACTIVE` vardiyanın nöbetçisi; gelen nöbetçi başka biri (IK-06); `pendingItemIds`, vardiyanın açık olaylarıyla birebir aynı (IK-04).
- **update (taslak):** Giden nöbetçi; `generalNote`, gönderme ya da iptal.
- **update (`pendingItemIds`):** `SUBMITTED` iken tek kalem çıkar ve o kalem aynı işlemde `ACCEPTED` ya da `SETTLED` olmuştur (TH-08). Tek kalem eklenebilir; olayı aynı işlemde açılmıştır (SD-02).
- **update (`toUserId`):** admin; gerekçeli ve `denetimli` (SD-04).
- **update (tamamlama):** Gelen nöbetçi; `pendingItemIds` boş; `itemCount` sıfırsa `emptyConfirmed` doğru; iki vardiya ve ekip aynı işlemde güncellenmiş; `denetimli` (IK-14, IK-15).

### handover_items
- **create:** Kimlik `{handoverId}_{incidentId}`; durum `DRAFT`; giden nöbetçi.
- **update (içerik):** Giden nöbetçi; durum `DRAFT`. `PENDING` olurken bölüm 4 sınırları (IK-05).
- **update (kabul):** Gelen nöbetçi; `PENDING` → `ACCEPTED`; HIGH ve CRITICAL'da geri okuma 10-300; olayın sorumlusu aynı işlemde bu kişi; `denetimli` (IK-08, IK-13).
- **update (ret):** Gelen nöbetçi; `PENDING` → `REJECTED`; gerekçe 20-500; eskalasyon aynı işlemde açılmış; `denetimli` (IK-09).
- **update (karar):** senior_analyst ya da admin; giden nöbetçi, gelen nöbetçi ve `rejectedBy` değil (IK-12); `TAKE_OVER` yalnızca senior_analyst; `SEND_BACK` yalnızca `correctionCount == 0` iken (IK-11); `denetimli`.
- Durum `ACCEPTED` ya da `SETTLED` ise her güncelleme kapalı (IK-16).

### incidents
- **create:** Kişi, ekibin yürürlükteki vardiyasının nöbetçisi; sorumlu kendisi; durum `OPEN`.
- **update (içerik, durum, not):** Olay sorumlusu; olay `CLOSED` değil; durum geçişi bölüm 2.4'e uygun.
- **update (önem):** Yükseltme sorumluya; düşürme senior_analyst'e, `denetimli` (IK-19).
- **update (kapatma):** senior_analyst ya da admin; `RESOLVED` → `CLOSED`; zorunlu alanlar dolu; CRITICAL ise sorumlusu değil; `denetimli` (IK-17, IK-18).
- **update (yeniden açma):** senior_analyst; yeni sorumlu kendisi; `denetimli`.
- **update (sorumlu):** Yalnızca kabul, karar ya da atama ile; aynı işlemde zincir halkası (IK-20, IK-21).

### incident_events, custody_events, audit_logs
- **create:** `actorId` oturumdaki kişi, `at` istek zamanı, `okur(teamId)` ve rol auditor değil.
- **update, delete:** Herkese kapalı (IK-24).
- `audit_logs` **read:** admin ve auditor.

### evidence
- **create:** Olay sorumlusu; olay açık; SHA-256 biçimi doğru; alınma anı istek zamanından sonra değil.
- **update:** Olay sorumlusu; yalnızca `voided`, `voidReason`, `voidedBy`, `lastAuditId`; `denetimli` (IK-22).

### assets, indicators
- **create, update, delete:** Olay sorumlusu; olay açık.

### escalations
- **create:** Olay sorumlusu (`MANUAL`) ya da kalemi reddeden gelen nöbetçi (`HANDOVER_REJECTION`).
- **update:** Karar senior_analyst ya da admin; geri çekme yalnızca açan kişi ve `MANUAL`.

### playbooks
- **create, update:** senior_analyst, admin. **delete:** admin; `runCount == 0`.
- `runCount` tek tek artırılabilir; olay sorumlusu, aynı işlemde açtığı çalıştırmayla.

### playbook_runs
- **create, update:** Olay sorumlusu; `RUNNING` dışındaki çalıştırma değişmez.

### notifications
- **read, update (`read`), delete:** Yalnızca alıcı.
- **create:** `actorId` oturumdaki kişi; auditor değil; başlık 1-120 karakter.

## 5. Belge erişim bütçesi

Kurallar tek yazmada en çok 10, bir transaction boyunca en çok 20 farklı belge okuyabilir. En yoğun işlem, reddedilen kalemi gelen nöbetçiye atama kararıdır: karar verenin kaydı, kalem, devir, olay, iki vardiya, zincir halkası, denetim kaydı ve eskalasyon.

Bu sınır emülatörde ölçüldü (22.12.2026): emülatör, 11 belge okuyan tek yazmayı ve 21 belge okuyan toplu yazmayı reddediyor. Aynı emülatörde bütün işlemler, 50 olaylı devir başlatma dahil, sınırın içinde kalıyor (AC-5.8).

50 olaylı devirde kural her kalem için yalnızca devir belgesine bakar. Bu yüzden kalemin önemi oluşturulurken değil, kabul edilirken olaydan yeniden okunur; önemi düşük yazılmış bir kalem geri okuma istemeden kabul edilemez.

## 6. Bilinen sınırlar

- **Bildirim:** Bir kullanıcı, kendi adıyla başka birine gereksiz bildirim yazabilir. Zararı, gönderenin adının görünmesiyle sınırlıdır.
- **Vardiya çakışması (IK-02):** Kurallar sorgu yapamadığı için yalnızca uygulamada denetlenir. Vardiyayı yalnızca admin planlar.
- **Geri okumanın anlamı (IK-08):** Kurallar uzunluğu görür, içeriğin doğruluğunu göremez.

## 7. Kural test planı

- Matristeki her izin için bir "geçer", her yasak için bir "reddedilir" testi (KG-07).
- TH-01 – TH-10 ve TH-12 için birer saldırı testi: istek uygulamadan değil, doğrudan gönderilir. TH-11 arayüz testiyle doğrulanır.
- Testler Firebase emülatöründe çalışır; gerçek projeye bağlanmaz.
