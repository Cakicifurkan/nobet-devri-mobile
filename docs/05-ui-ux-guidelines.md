# 05 – Arayüz ve Kullanıcı Deneyimi

> Üreten prompt: `P-2.3` · Kaynak: `docs/prompts/02-tasarim.md`

## 1. İlke

Nöbetçi yorgundur ve acelesi vardır. Her ekran tek soruya cevap verir ve bir sonraki işi gösterir. Uygulamanın kalbi iki ekrandır: **devir hazırlama** ve **devir teslim alma**. Diğer ekranlar onlara hizmet eder.

## 2. Ekranlar

Kısaltmalar: A admin, K senior_analyst, N analyst, D auditor.

| No | Ekran | Rota | Roller | İçerik | Karşıladığı FR |
|---|---|---|---|---|---|
| E-01 | Giriş | `/giris` | Herkes | E-posta, şifre, şifre sıfırlama | FR-02 – FR-05 |
| E-02 | Kayıt | `/kayit` | Herkes | Ad, e-posta, şifre | FR-01 |
| E-03 | Onay bekliyor | `/onay-bekliyor` | Onaysız | Durum bilgisi, çıkış | FR-07 |
| E-04 | Panel | `/` | A K N D | Yürürlükteki vardiya, kalan süre, role göre "sıradaki iş" | FR-12, FR-23 |
| E-05 | Vardiya listesi | `/vardiyalar` | A K N D | Süzgeçli liste; admin için planlama | FR-18, FR-19, FR-21, FR-83 |
| E-06 | Vardiya detayı | `/vardiyalar/:id` | A K N D | Nöbetçi, zamanlar, bağlı devir, başlatma | FR-20, FR-22, FR-24, FR-84 |
| E-07 | **Devir hazırlama** | `/devirler/:id/hazirla` | K N | Kalemler, genel not, gönderme | FR-28 – FR-33 |
| E-08 | **Devir teslim alma** | `/devirler/:id/teslim-al` | K N | Kalem kabul, geri okuma, ret, tamamlama | FR-34 – FR-36, FR-38, FR-39 |
| E-09 | Devir geçmişi | `/devirler` | A K N D | Geçmiş devirler ve detayı | FR-40 |
| E-10 | Olay listesi | `/olaylar` | A K N D | Arama, süzgeç, önem ve durum | FR-52, FR-53 |
| E-11 | Olay detayı | `/olaylar/:id` | A K N D | Canlı not, çizelge, devir geçmişi, varlık, IOC, işlemler | FR-25 – FR-27, FR-41, FR-42, FR-44 – FR-51, FR-64 – FR-68 |
| E-12 | Olay formu | `/olaylar/yeni` | K N | Başlık, önem, açıklama | FR-43 |
| E-13 | Kanıt ve zinciri | `/olaylar/:id/kanitlar` | A K N D | Kanıtlar, zincir halkaları, özet doğrulama | FR-54 – FR-59 |
| E-14 | Kararlar | `/kararlar` | A K N | Bekleyen eskalasyon ve reddedilen kalemler | FR-37, FR-60 – FR-63 |
| E-15 | Playbook listesi | `/playbooklar` | A K N D | Şablonlar ve adımları | FR-69 – FR-71 |
| E-16 | Playbook çalıştırma | `/olaylar/:id/playbook` | A K N D | Adım listesi, atlama gerekçesi | FR-72 – FR-74 |
| E-17 | Bildirimler | `/bildirimler` | A K N D | Okunmuş ve okunmamış bildirimler | FR-75 – FR-78 |
| E-18 | Yönetim | `/yonetim` | A | Başvurular, kullanıcılar, ekipler | FR-08 – FR-11, FR-15 – FR-17 |
| E-19 | Rapor ve denetim | `/raporlar` | A K D | Sayılar, süreler; admin ve denetçi için denetim kaydı | FR-79 – FR-82 |
| E-20 | Profil ve ayarlar | `/profil` | A K N D | Ad, tema, çıkış | FR-06, FR-14 |

Ek görünüm: "Yetkiniz yok" (FR-13). Ekran sayısına katılmamıştır.

## 3. Alt menü

| Rol | Öğeler |
|---|---|
| analyst | Panel, Olaylar, Devirler, Bildirimler, Profil |
| senior_analyst | Panel, Olaylar, Devirler, Kararlar, Profil |
| admin | Panel, Vardiyalar, Yönetim, Kararlar, Profil |
| auditor | Panel, Olaylar, Devirler, Raporlar, Profil |

Bildirim zili ve okunmamış sayısı her ekranın üst çubuğundadır (FR-76). Menüde olmayan ekranlara panelden ve ilgili kayıttan ulaşılır.

## 4. Gezinme

```mermaid
flowchart TD
    G[Giriş] --> P[Panel]
    G --> K[Kayıt] --> O[Onay bekliyor]
    P --> DH[Devir hazırlama]
    P --> DT[Devir teslim alma]
    P --> OL[Olay listesi]
    P --> KR[Kararlar]
    OL --> OD[Olay detayı]
    OL --> OF[Olay formu]
    OD --> KN[Kanıt ve zinciri]
    OD --> PB[Playbook çalıştırma]
    DH --> OD
    DT --> OD
    KR --> OD
    P --> VL[Vardiya listesi] --> VD[Vardiya detayı] --> DH
```

## 5. Devir hazırlama (E-07)

Yukarıdan aşağıya:

1. **Başlık:** Kimden kime. Örnek: "Ali → Zeynep".
2. **İlerleme:** "Hazır: 4 / 5 kalem", gönder düğmesinin hemen üstünde sabit durur; sayfa kaysa da görünür.
3. **Kalemler:** Önce CRITICAL. Her kartta önem etiketi, başlık, canlı nottan dolmuş alanlar. Eksik alan kartın üstünde yazar.
4. **Genel vardiya notu:** Servis durumu ve olay dışı bilgi.
5. **Alt çubuk:** "Devri gönder". Eksik varsa düğme etkin kalır; basınca ilk eksik kaleme götürür ve nedenini söyler.

Kalem çıkarma düğmesi yoktur. Neden aranırsa: IK-04.

## 6. Devir teslim alma (E-08)

1. **Başlık:** "3 kalem kaldı". Tamamlananlar altta, katlanmış durur.
2. **Kalem kartı:** Önem, başlık, durum özeti, sıradaki adım, beklenen risk. "Olayı aç" bağlantısı.
3. **HIGH ve CRITICAL:** Kabul düğmesinin üstünde "Sıradaki adımı kendi cümlenle yaz" alanı bulunur (IK-08).
4. **Düğmeler:** "Kabul et" ve "Reddet". Reddet, gerekçe alanını açar.
5. **Bekleyen karar:** Reddedilen kalem "Kıdemli analist kararı bekleniyor" etiketiyle görünür.
6. **Bitiş:** Kalem kalmayınca "Vardiyayı devral" düğmesi çıkar. Kalemsiz devirde önce onay kutusu işaretlenir (SD-01).

"Tümünü kabul et" düğmesi yoktur (IK-07).

## 7. Ortak görünümler

| Görünüm | Kural |
|---|---|
| Yükleniyor | 300 ms'den sonra iskelet görünüm; ekran zıplamaz (KG-04) |
| Boş | Ne olmadığını ve ne yapılacağını söyler: "Açık olay yok. Yeni bir olay fark edersen buradan ekle." |
| Arama sonucu boş | Aranan metni ve "Aramayı temizle" düğmesini gösterir |
| Hata | Ne olduğunu söyler, "Yeniden dene" düğmesi verir |
| Çevrimdışı | Üstte sabit şerit; kritik düğmeler kapalı ve nedeni yazılı (SD-12) |

## 8. Görsel değerler

| Ad | Açık tema | Karşıtlık (#FAFBFC) | Koyu tema | Karşıtlık (#101518) |
|---|---|---|---|---|
| Ana renk | #0B5563 | 8,13 | #7FD0E0 | 10,5 |
| LOW | #2E6B4F | 6,08 | #8FD3B0 | 10,6 |
| MEDIUM | #7A5B00 | 6,1 | #E6C35C | 10,79 |
| HIGH | #A8430A | 5,84 | #F5A470 | 9,13 |
| CRITICAL | #A3142B | 7,53 | #FF9AA5 | 9,12 |
| İkincil metin | #52606D | 6,23 | #A9B4BE | 8,72 |

Hepsi 4,5:1 sınırının üstündedir (KG-05). Önem yalnızca renkle verilmez; her etikette simge ve yazı bulunur:

| Önem | Simge | Yazı |
|---|---|---|
| LOW | aşağı ok | Düşük |
| MEDIUM | eşittir | Orta |
| HIGH | yukarı ok | Yüksek |
| CRITICAL | ünlem üçgeni | Kritik |

- Boşluk ölçeği: 4, 8, 12, 16, 24, 32.
- Köşe yarıçapı: 12 (kart), 8 (alan ve düğme).
- Dokunma alanı: en az 48x48 dp.
- Genişlik 600 dp ve üstündeyken alt menü yan menüye döner. 840 dp ve üstündeyken olay listesi ile detayı yan yana görünür (KG-06).

## 9. Metin dili

- Kısa cümle, "sen" dili. "İşleminiz gerçekleştirilemedi" yerine "Kaydedilemedi. Bağlantını kontrol edip yeniden dene."
- Düğme, yapılacak işi söyler: "Tamam" yerine "Devri gönder".
- Durum adları Türkçe gösterilir: PENDING "Bekliyor", ACCEPTED "Kabul edildi", REJECTED "Reddedildi", SETTLED "Sonuçlandı", HANDING_OVER "Devrediliyor".
- Ünlem ve emoji kullanılmaz.
