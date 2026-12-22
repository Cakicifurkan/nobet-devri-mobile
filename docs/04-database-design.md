# 04 – Veritabanı Tasarımı

> Üreten prompt: `P-2.2` · Kaynak: `docs/prompts/02-tasarim.md`

Cloud Firestore, 17 koleksiyon. Bütün koleksiyonlar kök düzeydedir; ekip sınırı her belgede bulunan `teamId` ile kurulur (IK-28).

## 1. İlişkiler

```mermaid
erDiagram
    roles ||--o{ users : tanimlar
    teams ||--o{ users : barindirir
    teams ||--o{ shifts : planlar
    users ||--o{ shifts : nobet_tutar
    shifts ||--o| handovers : devreder
    handovers ||--o{ handover_items : icerir
    incidents ||--o{ handover_items : devredilir
    users ||--o{ incidents : sorumlu
    incidents ||--o{ incident_events : cizelge
    incidents ||--o{ evidence : kanit
    incidents ||--o{ custody_events : zincir
    incidents ||--o{ assets : etkiler
    incidents ||--o{ indicators : gosterge
    incidents ||--o{ escalations : tasinir
    incidents ||--o{ playbook_runs : uygulanir
    playbooks ||--o{ playbook_runs : kopyalanir
    users ||--o{ notifications : alir
    users ||--o{ audit_logs : yapar
```

## 2. Ortak kurallar

- Zaman alanları sunucu zamanıdır (`request.time`).
- `lastAuditId`: kritik işlem gören belgede, aynı işlemde yazılan denetim kaydının kimliği (IK-25).
- Kimlikler Firestore tarafından üretilir. İstisnalar:
  - `users/{uid}`
  - `handover_items/{handoverId}_{incidentId}`: bir olay aynı devire iki kez giremez.
  - `escalations/{kalem}_{düzeltme sayısı}` (ret kaynaklıysa): kurallar eskalasyonu adresinden bulur.
  - `custody_events` içindeki devir ve geçersiz sayma halkaları, işlemin denetim kaydıyla aynı kimliği taşır: zincir ile denetim kaydı birbirinden ayrılamaz.
- "?" işareti alanın boş olabileceğini gösterir.

## 3. Koleksiyonlar

### 3.1 `users` – kimlik `uid`

| Alan | Tür | Açıklama |
|---|---|---|
| displayName | string | 2-60 karakter |
| email | string | Kayıt adresi |
| role | string? | admin, senior_analyst, analyst, auditor; onaydan önce boş |
| teamId | string? | admin ve auditor için boş |
| status | string | PENDING_APPROVAL, ACTIVE, DISABLED |
| themeMode | string | system, light, dark |
| createdAt, updatedAt | timestamp | |
| lastAuditId | string? | Rol, ekip ya da durum değiştiğinde |

### 3.2 `roles` – kimlik rol adı

| Alan | Tür | Açıklama |
|---|---|---|
| label | string | Türkçe ad |
| description | string | Görev tanımı |
| menu | list<string> | Rolün gördüğü menü öğeleri |

İlk admin girişinde uygulama bir kez yazar; sonra kimse değiştiremez ve silemez.

### 3.3 `teams`

| Alan | Tür | Açıklama |
|---|---|---|
| name | string | 2-40 karakter |
| archived | bool | |
| currentShiftId | string? | Yürürlükteki vardiya (IK-01) |
| createdAt | timestamp | |

### 3.4 `shifts`

| Alan | Tür | Açıklama |
|---|---|---|
| teamId | string | |
| name | string | 2-40 karakter |
| ownerId | string | Tek nöbetçi (IK-02) |
| startsAt, endsAt | timestamp | Planlanan zaman |
| status | string | PLANNED, ACTIVE, HANDING_OVER, CLOSED |
| openIncidentIds | list<string> | Nöbetçinin sorumluluğundaki açık olaylar, en çok 50 |
| handoverId | string? | Bu vardiyadan çıkan son devir |
| incomingHandoverId | string? | Bu vardiyaya yapılan devir; doluyken plan değişmez ve vardiya silinmez |
| activatedAt, closedAt | timestamp? | Gerçekleşen zaman |

### 3.5 `handovers`

| Alan | Tür | Açıklama |
|---|---|---|
| teamId | string | |
| fromShiftId, toShiftId | string | |
| fromUserId, toUserId | string | Birbirinden farklı (IK-06) |
| status | string | DRAFT, SUBMITTED, COMPLETED, CANCELLED |
| generalNote | string | 0-1000 karakter |
| pendingItemIds | list<string> | Sonuçlanmamış kalemler (IK-14) |
| itemCount | int | Toplam kalem |
| emptyConfirmed | bool | Kalemsiz devirde açık onay (SD-01) |
| createdAt, submittedAt, completedAt | timestamp? | |
| lastAuditId | string? | |

### 3.6 `handover_items` – kimlik `{handoverId}_{incidentId}`

| Alan | Tür | Açıklama |
|---|---|---|
| handoverId, incidentId, teamId | string | |
| incidentTitle, severity | string | Devir anındaki değer |
| status | string | DRAFT, PENDING, ACCEPTED, REJECTED, SETTLED |
| summary, nextStep, riskAndCondition | string | Bölüm 4 sınırları (IK-05) |
| readBack | string? | HIGH ve CRITICAL'da (IK-08) |
| rejectReason | string? | (IK-09) |
| rejectedBy | string? | Reddeden kişi; gelen nöbetçi sonradan değişse de karar veremez (IK-12) |
| decision | string? | ASSIGN_TO_INCOMING, TAKE_OVER, SEND_BACK |
| decisionReason, decidedBy | string? | (IK-10) |
| settledBy | string? | DECISION ya da INCIDENT_CLOSED |
| correctionCount | int | 0 ya da 1 (IK-11) |
| createdAt, updatedAt | timestamp | |
| lastAuditId | string? | |

### 3.7 `incidents`

| Alan | Tür | Açıklama |
|---|---|---|
| code | string | Kimlikten türetilen kısa numara, ör. OLY-7KQ2MF |
| teamId | string | |
| title, description | string | |
| titleSearch | list<string> | Küçük harfli başlık parçaları (FR-52, KG-11) |
| severity | string | LOW, MEDIUM, HIGH, CRITICAL |
| severityRank | int | 1-4; sıralama ve IK-19 |
| status | string | OPEN, INVESTIGATING, CONTAINED, RESOLVED, CLOSED |
| ownerId | string | Tek sorumlu (IK-03) |
| ownerShiftId | string? | Olayı `openIncidentIds` içinde tutan vardiya |
| activeItemId | string? | Sonuçlanmamış devir kalemi (IK-20) |
| note | map | summary, nextStep, riskAndCondition |
| noteUpdatedAt | timestamp? | (FR-26) |
| lastActivityAt | timestamp | (FR-27) |
| handoverCount | int | (FR-41) |
| lastHandoverAt | timestamp? | (FR-42) |
| evidenceCount, indicatorCount, assetCount | int | Sayı sınırları |
| outcome, rootCause, lessons, duplicateOfId | string? | Kapanışta (IK-17) |
| openedAt, closedAt | timestamp | closedAt boş olabilir |
| openedBy, closedBy | string | closedBy boş olabilir |
| lastAuditId | string? | |

### 3.8 `incident_events` – yalnızca ekleme

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId | string | |
| type | string | COMMENT, OPENED, STATUS_CHANGED, SEVERITY_CHANGED, OWNER_CHANGED, EVIDENCE_ADDED, EVIDENCE_VOIDED, CLOSED, REOPENED |
| text | string | Yorum ya da gerekçe |
| fromValue, toValue | string? | Değişiklikte eski ve yeni değer |
| actorId | string | |
| at | timestamp | |

### 3.9 `evidence`

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId | string | |
| name, type, sourceLocation, description | string | type: FILE, DISK_IMAGE, LOG, SCREENSHOT, NETWORK_CAPTURE, OTHER |
| sha256 | string | 64 karakter, küçük harf |
| collectedAt | timestamp | Gelecekte olamaz |
| collectedBy | string | |
| voided | bool | |
| voidReason, voidedBy | string? | (IK-22) |
| createdAt | timestamp | |
| lastAuditId | string? | |

Kanıtın o anki zilyedi ayrıca tutulmaz; olayın `ownerId` değeridir. Geçmişi `custody_events` verir.

### 3.10 `custody_events` – yalnızca ekleme

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId | string | |
| type | string | COLLECTED, TRANSFERRED, HASH_VERIFIED, HASH_MISMATCH, VOIDED |
| evidenceId | string? | Boşsa halka, olayın bütün geçerli kanıtlarını kapsar (IK-21) |
| fromUserId, toUserId | string? | Devirde ikisi de dolu |
| reason | string | Neden: devir, karar, atama, kapanış |
| actorId | string | |
| at | timestamp | |

### 3.11 `assets`

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId, name, type, criticality | string | |
| addedBy | string | |
| createdAt | timestamp | |

### 3.12 `indicators`

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId | string | |
| type | string | IPV4, IPV6, DOMAIN, URL, MD5, SHA1, SHA256 |
| value | string | Normalleştirilmiş değer (FR-66) |
| addedBy | string | |
| createdAt | timestamp | |

### 3.13 `playbooks`

| Alan | Tür | Açıklama |
|---|---|---|
| name, description | string | |
| steps | list<string> | 1-30 adım |
| archived | bool | |
| runCount | int | Sıfırdan büyükse silinemez (FR-70) |
| lastRunId | string? | Son çalıştırma; sayacın gerçek bir çalıştırmayla arttığını gösterir |
| updatedBy | string | |
| updatedAt | timestamp | |

### 3.14 `playbook_runs`

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId, playbookId, playbookName | string | |
| steps | list<map> | text, state (TODO, DONE, SKIPPED), note, by, at (IK-23) |
| status | string | RUNNING, COMPLETED, ABORTED |
| abortReason | string? | |
| startedBy | string | |
| startedAt, finishedAt | timestamp | finishedAt boş olabilir |

### 3.15 `escalations`

| Alan | Tür | Açıklama |
|---|---|---|
| incidentId, teamId | string | |
| kind | string | MANUAL, HANDOVER_REJECTION |
| handoverItemId | string? | Ret kaynaklıysa |
| severityRank | int | Sıralama (FR-62) |
| status | string | OPEN, DECIDED, WITHDRAWN |
| reason, openedBy | string | |
| decision, decidedBy | string? | |
| openedAt, closedAt | timestamp | closedAt boş olabilir |

### 3.16 `notifications`

| Alan | Tür | Açıklama |
|---|---|---|
| userId | string | Alıcı |
| type | string | HANDOVER_SUBMITTED, ITEM_REJECTED, DECISION_MADE, ESCALATION_OPENED, INCIDENT_ASSIGNED, SHIFT_ASSIGNED, ACCOUNT_APPROVED, NEXT_SHIFT_MISSING |
| title, route | string | route: açılacak ekran |
| actorId | string | |
| read | bool | |
| createdAt | timestamp | |

### 3.17 `audit_logs` – yalnızca ekleme

| Alan | Tür | Açıklama |
|---|---|---|
| actorId | string | Oturumdaki kullanıcı (TH-05) |
| action | string | ITEM_ACCEPTED, ITEM_REJECTED, ITEM_DECIDED, HANDOVER_COMPLETED, INCOMING_CHANGED, INCIDENT_CLOSED, INCIDENT_REOPENED, SEVERITY_LOWERED, INCIDENT_ASSIGNED, EVIDENCE_VOIDED, ROLE_CHANGED, TEAM_CHANGED, STATUS_CHANGED |
| targetType, targetId | string | |
| teamId | string? | |
| reason | string | Boş olabilir (kabulde geri okuma yazılır) |
| at | timestamp | `request.time` |

Kişinin e-postası yazılmaz; yalnızca kimliği yazılır (KG-09).

## 4. Bilerek tekrarlanan alanlar

`firestore.rules` sorgu çalıştıramaz. "Bu ekibin başka yürürlükte vardiyası var mı?" sorusunu soramaz, yalnızca adresini bildiği belgeye bakabilir. Aşağıdaki alanlar bu yüzden vardır.

| Alan | Hangi soruyu cevaplar | Güncelleyen işlem |
|---|---|---|
| `teams.currentShiftId` | Yürürlükte vardiya var mı? (IK-01) | İlk vardiya, devri tamamlama |
| `shifts.openIncidentIds` | Devire hangi olaylar girmeli? (IK-04) | Olay açma, kapatma, kabul, karar, atama |
| `handovers.pendingItemIds` | Sonuçlanmamış kalem kaldı mı? (IK-14) | Kabul, karar, olay kapatma, devir sürerken olay açma |
| `incidents.activeItemId` | Olay şu an bir devrin içinde mi? (IK-20) | Devir başlatma, kabul, karar, iptal |
| `incidents.*Count` | Sayı sınırı aşıldı mı? | Kanıt, varlık, IOC ekleme ve silme |
| `handover_items.severity` | Geri okuma gerekir mi? (IK-08) | Devir başlatma, önem değişikliği |

## 5. Kritik işlemlerde birlikte yazılan belgeler

| İşlem | Yazılanlar | Belge |
|---|---|---|
| Kalem kabulü | kalem, devir, olay, giden vardiya, gelen vardiya, zincir halkası, olay hareketi, denetim kaydı | 8 |
| Kalem reddi | kalem, eskalasyon, denetim kaydı, bildirim | 4 |
| Karar: gelene ata | kabuldeki 8 belge, eskalasyon, bildirim | 10 |
| Karar: üstüne al | kalem, devir, olay, giden vardiya, zincir halkası, olay hareketi, denetim kaydı, eskalasyon, bildirim | 9 |
| Karar: düzeltmeye gönder | kalem, eskalasyon, denetim kaydı, bildirim | 4 |
| Devri tamamla | devir, giden vardiya, gelen vardiya, ekip, denetim kaydı | 5 |
| Olay kapatma | olay, vardiya, olay hareketi, denetim kaydı; devirdeyse kalem, devir, eskalasyon | 4-7 |
| Olay atama | olay, eski vardiya, yeni vardiya, zincir halkası, olay hareketi, denetim kaydı, bildirim | 5-7 |

Devir başlatma kalem sayısı kadar belge yazar. Kalemler tek işlemde oluşturulur; en çok 50 kalem vardır. Bu işlemde kurallar her kalem için yalnızca devir belgesine bakar; aynı belge yeniden okunduğunda erişim sayılmaz.

Kanıt sayısı bu tabloların hiçbirini büyütmez (IK-21).

## 6. Bileşik dizinler

Tam liste `firestore.indexes.json` dosyasındadır. Olay listesinde bütün süzgeçler aynı sıralamayı (`lastActivityAt` ↓) kullanır. Firestore, eşitlik süzgeçlerini tek alanlı küçük dizinleri birleştirerek çözer; durum, önem ve sorumlunun her bileşimi için ayrı dizin gerekmez.

| Koleksiyon | Alanlar | Kullanan ekran |
|---|---|---|
| incidents | teamId, status, severity ya da ownerId ↑ + lastActivityAt ↓ (dört dizin) | Olay listesi, panel |
| incidents | titleSearch (dizi) + lastActivityAt ↓; ayrıca teamId ile | Olay arama |
| incidents | teamId ↑, openedAt ↓ | Rapor |
| shifts | teamId ya da status ↑ + startsAt ↑ | Vardiya listesi, yaklaşanlar |
| shifts | teamId ya da status ↑ + startsAt ↓ | Vardiya listesi, geçmiş |
| shifts | teamId ↑, status ↑, startsAt ↑ | Ardıl vardiya |
| handovers | teamId ya da status ↑ + createdAt ↓ | Devir geçmişi, rapor |
| handover_items | teamId ↑, incidentId ↑, createdAt ↓ | Olayın devir geçmişi |
| incident_events | teamId ↑, incidentId ↑, at ↓ | Zaman çizelgesi |
| custody_events | teamId ↑, incidentId ↑, at ↑ | Kanıt zinciri |
| evidence, playbook_runs | teamId ↑, incidentId ↑, zaman | Kanıtlar, playbook |
| notifications | userId ↑, createdAt ↓ | Bildirimler |
| audit_logs | actorId ya da action ↑ + at ↓ | Denetim kaydı |

## 7. Sorgu kuralı

Firestore kuralları sonuçları süzmez. Sorgu, izin verilmeyen tek bir belge bile döndürebilecekse bütünüyle reddedilir. Bu yüzden `analyst` ve `senior_analyst` için çalışan her sorgu `where('teamId', isEqualTo: kendiEkibi)` koşulunu taşır.
