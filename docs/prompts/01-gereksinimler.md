# 01 – Gereksinimler

**Amaç:** NöbetDevri'nin ne yapacağını, hangi kurallara uyacağını, neye dayanacağını ve neyi yapmayacağını kod yazılmadan önce kesinleştirmek.

**Bağlam:** `00-ortak-baglam.md`, hocanın 4 Aralık 2026 tarihli proje duyurusu, proje listesine girilen açıklama ve aşağıdaki kaynaklar. Bu kümede kod üretilmez.

**Dayanaklar**

| Kaynak | Bu projede neyi belirledi |
|---|---|
| Kent, Tuptuk, Becker (2026), *Passing the Baton: Shift Handovers within Cybersecurity Incident Response Teams*, arXiv:2601.07788 | Canlı devir notu, notun kısa tutulması, gelen nöbetçinin ön izlemesi, olayın devir geçmişi |
| Starmer vd. (2014), I-PASS çalışması, NEJM 371:1803-1812 | Kalemin içeriği: önem, özet, yapılacak, beklenen risk, geri okuma |
| NIST CSRC sözlüğü, "chain of custody" | Zincirin her halkasında kişi, zaman ve amaç bulunması |
| ISO/IEC/IEEE 29148:2018 | Tek bir gereksinimin nitelikleri |
| EARS (Mavin vd., 2009) | Gereksinim cümlesinin kalıbı |
| Firebase resmî dokümanları | Uygulanabilirlik sınırları (P-1.10) |

## Promptlar

### P-1.1 – Projeye genel bakış

```text
docs/01-project-overview.md dosyasını yaz. En fazla üç sayfa.

1. Problem
   - Vardiya değişiminde bilgi sözlü ya da mesajla aktarılıyor.
   - Açık bir olayın o an kimin sorumluluğunda olduğu belirsiz kalıyor.
   - Kanıtın kimden kime, ne zaman ve neden geçtiği gösterilemiyor.
   - Not vardiya sonunda aceleyle yazılıyor; uzun olaylarda eski notlar okunmuyor.
2. Çözüm: Notun vardiya boyunca olayın üstünde yaşadığı, sorumluluğun ise kalem
   kalem ve açık kabulle geçtiği bir uygulama.
3. Paydaşlar ve beklentileri (tablo): giden nöbetçi, gelen nöbetçi, kıdemli analist,
   operasyon yöneticisi, denetçi.
4. Roller:
   - admin (Operasyon Yöneticisi): kullanıcı, rol, ekip ve vardiya planı; kıdemli
     analistin karar veremediği durumda yedek karar mercii. Olay üstlenmez.
   - senior_analyst (Kıdemli Analist): nöbet tutabilir; reddedilen kalemde ve
     eskalasyonda karar verir, olay kapatır.
   - analyst (Analist): nöbet tutar; olay, kanıt ve devir işlemlerini yapar.
   - auditor (Denetçi): bütün ekipleri okur, hiçbir iş kaydını değiştiremez.
   "Nöbetçi" bir rol değildir; vardiyaya atanmış analyst ya da senior_analyst'tir.
5. Modüller: Kimlik ve Rol, Ekip ve Vardiya, Devir Teslim (çekirdek), Olay,
   Kanıt Zinciri, Eskalasyon, Etkilenen Varlık ve IOC, Playbook, Bildirim,
   Denetim Kaydı ve Rapor.
6. Varsayımlar
   - Ekipler 7/24 çalışır; her vardiyanın bir ardılı vardır.
   - Bir kullanıcı tek ekibe bağlıdır. Bir vardiyanın tek nöbetçisi vardır.
   - İlk admin hesabı Firebase konsolundan elle tanımlanır.
7. Kısıtlar: 00-ortak-baglam.md içindeki teknoloji ve ücretsiz plan kısıtları.
8. Başarı ölçütleri
   - Tamamlanmış her devirde sorumlusu belirsiz olay sayısı: 0.
   - Beş açık olaylı bir devrin hazırlanması: en çok 5 dakika (KG-14).
   - Rol matrisindeki her hücrenin en az bir otomatik testi vardır.
9. Kapsam dışı: bu dosyadaki "Kapsam Dışı" listesini aynen aktar.
10. Sözlük: vardiya, nöbetçi, devir, kalem, canlı devir notu, geri okuma, eskalasyon,
    IOC, playbook, kanıt zinciri, zilyetlik, denetim kaydı. Her biri tek cümle.
11. Kaynaklar: yukarıdaki "Dayanaklar" tablosu.

Tanıtım dili kullanma. Kaynağın söylemediği bir şeyi kaynağa dayandırma.
```

### P-1.2 – Fonksiyonel gereksinimler

```text
docs/02-functional-requirements.md dosyasının 1. bölümünü yaz.

YAZIM KURALI
Her gereksinim şu kalıplardan biriyle ve tek cümleyle yazılır:
- Genel:       "Sistem, <davranış>."
- Olay:        "<tetikleyici> olduğunda sistem, <davranış>."
- Durum:       "<durum> sürdüğü sürece sistem, <davranış>."
- İstenmeyen:  "Eğer <istenmeyen durum> olursa sistem, <tepki>."
Yasak ifadeler: "kolayca", "hızlı", "gerektiğinde", "vb.", "uygun şekilde",
"kullanıcı dostu", "yönetilebilir".

TABLO
| Kod | Gereksinim | Neden | Rol | Öncelik | Doğrulama |
- Kodlar FR-01'den başlar, atlanmaz.
- Neden: bu gereksinim kaldırılırsa ne bozulur?
- Öncelik: Zorunlu / Olmalı / Olabilir. "Olabilir" olanlar süre kalırsa yapılır.
- Doğrulama: Birim testi / Kural testi / Widget testi / Elle.

MODÜL KAPSAMLARI
Aşağıdaki her maddeyi en az bir FR satırına dönüştür. Maddeler dışında özellik ekleme.

Kimlik ve Rol
- E-posta ve şifreyle kayıt, giriş, çıkış; şifre sıfırlama e-postası.
- Uygulama yeniden açıldığında oturumun sürmesi.
- Onay bekleyen kullanıcı ekranı; admin onayı, rol ve ekip ataması.
- Rol değiştirme, pasifleştirme, yeniden etkinleştirme.
- Role göre menü ve ekran; yetkisiz adrese gidilirse "yetkiniz yok" ekranı.
- Kullanıcının kendi adını ve tema tercihini değiştirmesi.

Ekip ve Vardiya
- Ekip oluşturma, adını değiştirme, arşivleme.
- Vardiya planlama: ekip, nöbetçi, başlangıç, bitiş. Yalnızca PLANNED vardiya
  değiştirilebilir ya da silinebilir.
- Sürmekte olan devirde gelen nöbetçiyi değiştirme (admin, gerekçeyle).
- Ekibin ilk vardiyasını devirsiz başlatma.
- Vardiya listesi (ekip, tarih, durum süzgeci) ve detayı.
- Panelde yürürlükteki vardiya, nöbetçisi ve kalan süre.

Devir Teslim
- Canlı devir notu: her açık olayda durum özeti, sıradaki adım, beklenen risk ve
  koşul. Vardiya boyunca güncellenir; son güncelleme zamanı görünür.
- Bayat not uyarısı: olayda nottan sonra hareket olduysa not "güncel değil" görünür.
- Devir başlatma, taslağın canlı notlardan dolması, gönderme, taslağı iptal etme.
- Genel vardiya notu: servis durumu ve olay dışı bilgiler.
- Gelen nöbetçinin, devir gönderilmeden önce taslağı salt okunur ön izlemesi.
- Kalemi kabul, geri okumayla kabul, gerekçeyle ret.
- Reddedilen kalemde karar ekranı.
- Devri tamamlama; geçmiş devirler ve detayları.
- Bir olayın devir geçmişi: kaç kez, kimden kime ve son devirden beri ne değişti.

Olay
- Açma, güncelleme, önem değiştirme, durum değiştirme, kapatma, yeniden açma.
- Zaman çizelgesi: sistem hareketleri ve kullanıcı yorumları birlikte.
- Arama (başlık, olay numarası) ve süzgeç (durum, önem, sorumlu, ekip).
- Kapanışta sonuç türü, kök neden ve çıkarılan ders.

Kanıt Zinciri
- Kanıt kaydı: ad, tür, SHA-256, alındığı yer, alınma anı, açıklama.
- Kanıtın zincirini baştan sona görme.
- Gelen nöbetçinin özeti yeniden hesaplayıp "eşleşti / eşleşmedi" kaydetmesi.
- Hatalı kaydı gerekçeyle geçersiz sayma.

Eskalasyon
- Nöbetçinin olay için elle eskalasyon açması ve geri çekmesi.
- Ret sonucunda kendiliğinden açılması.
- Kıdemli analistin bekleyenleri önem ve bekleme süresine göre görmesi, karar vermesi.

Etkilenen Varlık ve IOC
- Olaya varlık (ad, tür, kritiklik) ve IOC (IP, alan adı, URL, dosya özeti) ekleme.
- IOC değerini türüne göre doğrulama ve normalleştirme.
- Bir IOC'nin daha önce hangi olaylarda görüldüğünü gösterme (kendi ekibinde).

Playbook
- Şablon oluşturma, güncelleme, arşivleme.
- Olayda çalıştırma; adımı tamamlama ya da gerekçeyle atlama; iptal.

Bildirim
- Uygulama içi liste, okunmamış sayısı, okundu işaretleme, kendi bildirimini silme.
- Bildirim doğuranlar: devir gönderildi, kalem reddedildi, karar verildi, eskalasyon
  açıldı, olay atandı, vardiyaya atandı, hesap onaylandı.

Denetim Kaydı ve Rapor
- Denetim kaydını kişi, işlem türü ve tarihe göre süzme (admin, auditor).
- Rapor: önem ve duruma göre olay sayısı, ortalama kapanma süresi, ret oranı,
  ortalama devir süresi. Tarih aralığı ve ekip seçilir.
```

### P-1.3 – Durum makineleri

```text
Aynı dosyanın 2. bölümünü yaz. Her nesne için bir Mermaid durum diyagramı ve tablo:
| Şu anki durum | İşlem | Koşul | Yapan | Yeni durum | Kural |
Tabloda olmayan her geçiş yasaktır; bunu açıkça yaz.

VARDİYA
  PLANNED -> ACTIVE (devir tamamlandı ya da ekibin ilk vardiyası)
  ACTIVE -> HANDING_OVER (devir başlatıldı)
  HANDING_OVER -> ACTIVE (taslak devir iptal edildi)
  HANDING_OVER -> CLOSED (devir tamamlandı)

DEVİR
  DRAFT -> SUBMITTED -> COMPLETED
  DRAFT -> CANCELLED

KALEM
  DRAFT -> PENDING      (zorunlu alanlar dolu ve devir gönderilmiş)
  PENDING -> ACCEPTED   (gelen nöbetçi)
  PENDING -> REJECTED   (gelen nöbetçi, gerekçeyle)
  REJECTED -> SETTLED   (karar: ata ya da üstüne al)
  REJECTED -> DRAFT     (karar: düzeltmeye gönder)
  DRAFT, PENDING ya da REJECTED -> SETTLED (olay bu sırada kapandı)

OLAY
  OPEN -> INVESTIGATING -> CONTAINED -> RESOLVED -> CLOSED
  OPEN ya da INVESTIGATING -> RESOLVED (yanlış alarm, tekrar kayıt)
  RESOLVED -> INVESTIGATING (sorun sürüyor)
  CLOSED -> INVESTIGATING (yeniden açma, gerekçeyle, yalnızca senior_analyst)
  "Açık olay" = CLOSED dışındaki her durum.

ESKALASYON
  OPEN -> DECIDED
  OPEN -> WITHDRAWN (yalnızca elle açılan, yalnızca açan kişi)

PLAYBOOK ÇALIŞTIRMASI
  RUNNING -> COMPLETED (bütün adımlar tamam ya da gerekçeyle atlanmış)
  RUNNING -> ABORTED (gerekçeyle)

KULLANICI
  PENDING_APPROVAL -> ACTIVE -> DISABLED -> ACTIVE
  PENDING_APPROVAL -> DISABLED (başvuru reddedildi)
```

### P-1.4 – İş kuralları

```text
Aynı dosyanın 3. bölümünü yaz. Aşağıdaki kuralları kodu ve nedeniyle aktar.
Anlamlarını değiştirme, yeni kural ekleme.

A. VARDİYA VE DEVİR

IK-01 Bir ekibin aynı anda yalnızca bir ACTIVE ya da HANDING_OVER vardiyası olur.
      Neden: İki yürürlükteki vardiya, iki sorumlu demektir; yani hiç sorumlu yok.
IK-02 Her vardiyanın tek nöbetçisi vardır ve bir kişinin vardiya planları çakışamaz.
      Neden: Sorumluluk ekibe değil, adı belli bir kişiye verilir.
IK-03 Açık her olayın her an tam olarak bir sorumlusu vardır.
      Neden: Uygulamanın verdiği temel söz budur; diğer kurallar bunu korur.
IK-04 Devir başlatılınca giden nöbetçinin sorumluluğundaki her açık olay kendiliğinden
      kalem olur. Giden nöbetçi kalem çıkaramaz.
      Neden: Unutulan ya da saklanan olay tam da çözmek istediğimiz problemdir.
IK-05 Kalemde durum özeti ve sıradaki adım zorunludur. HIGH ve CRITICAL olayda
      "beklenen risk ve koşul" da zorunludur. Alanlar canlı nottan dolar.
      Neden: Yazma yükü vardiyaya yayılır; ayrıntı yalnızca önemli olayda istenir.
IK-06 Giden ve gelen nöbetçi aynı kişi olamaz.
      Neden: Kendine devir, devrin sağladığı ikinci gözü ortadan kaldırır.
IK-07 Gelen nöbetçi kalemleri tek tek sonuçlandırır; toplu kabul yoktur.
      Neden: Tek dokunuşla kabul, okunmadan alınmış sorumluluktur.
IK-08 HIGH ve CRITICAL kalemi kabul eden, sıradaki adımı kendi cümlesiyle yazar
      (geri okuma, en az 10 karakter). LOW ve MEDIUM'da istenmez.
      Neden: "Okudum" ile "anladım" farklıdır. Yük, riskin olduğu yere konur.
IK-09 Ret en az 20 karakterlik gerekçe ister ve aynı anda eskalasyon açar.
      Neden: Gerekçesiz ret, sorumluluktan kaçmanın kolay yolu olur.
IK-10 Reddedilen kalemde karar gerekçeyle verilir:
      a) gelen nöbetçiye ata, b) kendi üstüne al, c) düzeltmeye gönder.
      a ve b kalemi SETTLED yapar. c kalemi giden nöbetçiye DRAFT olarak döndürür.
      admin yalnızca a ve c'yi seçebilir, çünkü olay üstlenemez.
      Neden: Anlaşmazlık iki nöbetçi arasında kilitlenmez, kararın sahibi belli olur.
IK-11 Bir kalem en fazla bir kez düzeltmeye gönderilir.
      Neden: Sonsuz ret-düzeltme döngüsü vardiyayı kilitler.
IK-12 Kararı, kalemi reddeden kişi de giden nöbetçi de veremez. Uygun kıdemli
      analist yoksa kararı admin verir.
      Neden: Taraf olan hakem olamaz.
IK-13 Sorumluluk kalem bazında ve kabul ya da karar anında geçer. Sonuçlanmamış
      kalemlerin sorumlusu giden nöbetçidir.
      Neden: Devir yarıda kalsa bile her olayın sahibi bellidir (IK-03).
IK-14 Bütün kalemler ACCEPTED ya da SETTLED olmadan devir tamamlanamaz.
      Neden: Vardiya, arkada sahipsiz iş bırakarak kapanamaz.
IK-15 Devri gelen nöbetçi tamamlar. Devrin COMPLETED, giden vardiyanın CLOSED, gelen
      vardiyanın ACTIVE olması tek işlemde gerçekleşir; ya hepsi olur ya hiçbiri.
      Neden: Yarım kalırsa ekip nöbetçisiz ya da çift nöbetçili kalır (IK-01).
IK-16 Tamamlanan devir ve sonuçlanan kalem değiştirilemez.
      Neden: Sonradan düzeltilebilen kayıt, kayıt değildir.

B. OLAY VE KANIT

IK-17 Olayı senior_analyst ya da admin kapatır; sonuç türü, kök neden ve çıkarılan
      ders zorunludur.
      Neden: Kapatma ayrı bir kontroldür; ders yazılmazsa olay tekrar eder.
IK-18 CRITICAL olayı kendi sorumlusu kapatamaz.
      Neden: En yüksek riskte dört göz ilkesi uygulanır.
IK-19 Olay sorumlusu önemi yükseltebilir; düşürmeyi yalnızca senior_analyst yapar.
      Her değişiklik gerekçe ister.
      Neden: Önemi düşürerek IK-05, IK-08 ve IK-18'den kaçılamasın.
IK-20 Kıdemli analist ekibindeki açık bir olayı, gerekçeyle, kendi üstüne alabilir ya
      da yürürlükteki nöbetçiye atayabilir. Sonuçlanmamış devir kalemi olan olayda bu
      yol kapalıdır; orada IK-10 geçerlidir.
      Neden: Olay, izne çıkan ya da nöbeti biten birinin üstünde takılı kalmasın.
IK-21 Olayın sorumlusu değiştiğinde olaydaki bütün geçerli kanıtların zilyetliği aynı
      işlemde geçer. Zincire kimden, kime, ne zaman ve neden bilgisini taşıyan bir
      halka eklenir; tek halka olayın bütün kanıtlarını kapsar.
      Neden: Zincirde bir an bile boşluk olursa kanıtın değeri tartışılır.
IK-22 Kanıt kaydı değiştirilemez ve silinemez; hatalıysa gerekçeyle geçersiz sayılır.
      Neden: Hata da tarihin parçasıdır.
IK-23 Playbook çalıştırması, şablonun o anki kopyasıyla yürür.
      Neden: Şablon sonradan değişirse geçmişte ne yapıldığı bozulmasın.

C. KAYIT VE HESAP

IK-24 Zaman çizelgesi, kanıt zinciri ve denetim kaydına yalnızca ekleme yapılır; admin
      dahil hiçbir rol güncelleyemez ve silemez.
      Neden: Yöneticinin silebildiği denetim kaydı yöneticiyi denetleyemez.
IK-25 Kritik işlem, denetim kaydıyla aynı anda yazılır; kayıt yazılamazsa işlem de
      gerçekleşmez. Kritik işlemler: kabul, ret, karar, devir tamamlama, olay kapatma
      ve yeniden açma, önem düşürme, olay atama, gelen nöbetçiyi değiştirme, kanıt
      geçersiz sayma, rol, ekip ve hesap durumu değişikliği.
      Neden: Sonradan ya da ayrıca yazılan kayıt atlanabilir.
IK-26 Kimse kendi rolünü, ekibini ve hesap durumunu değiştiremez.
      Neden: Yetki yükseltmenin en kısa yolu budur.
IK-27 Kullanıcı silinmez, pasifleştirilir.
      Neden: Geçmiş kayıtlardaki kişi bilgisi sahipsiz kalmasın.
IK-28 analyst ve senior_analyst yalnızca kendi ekibinin verisini görür. admin ve
      auditor bütün ekipleri görür.
      Neden: Güvenlik olayının ayrıntısı, bilmesi gerekenle sınırlıdır.
```

### P-1.5 – Veri sözlüğü ve doğrulama

```text
Aynı dosyanın 4. bölümünü yaz:
| Nesne | Alan | Tür | Zorunlu | Sınır | Hata mesajı |
Hata mesajı Türkçedir; neyin yanlış olduğunu ve nasıl düzeleceğini söyler.

Sınırlar:
- Ad soyad 2-60, ekip adı 2-40, vardiya adı 2-40 karakter.
- Şifre en az 8 karakter; en az bir harf ve bir rakam.
- Vardiya süresi 1-24 saat; bitiş, başlangıçtan sonra.
- Olay başlığı 5-120, açıklama 10-2000, yorum 1-1000 karakter.
- Önem: LOW, MEDIUM, HIGH, CRITICAL. Varsayılan yoktur; kullanıcı seçer.
- Sonuç türü: TRUE_POSITIVE, FALSE_POSITIVE, DUPLICATE, BENIGN.
  DUPLICATE seçilirse asıl olay da seçilir.
- Durum özeti 10-500, sıradaki adım 5-300, beklenen risk ve koşul 10-300,
  genel vardiya notu 0-1000, geri okuma 10-300 karakter.
- Bütün gerekçeler 20-500, kök neden ve çıkarılan ders 10-1000 karakter.
- SHA-256: tam 64 onaltılık karakter; küçük harfe çevrilerek saklanır.
- Kanıtın alınma anı gelecekte olamaz.
- IOC: IP (v4, v6), alan adı, URL, MD5/SHA-1/SHA-256 biçimine uymalıdır.
  "hxxp" ve "[.]" ile yazılmış değerler kabul edilir ve asıl biçimine çevrilir.
- Playbook: 1-30 adım, adım metni 3-200 karakter.
- Olay başına en çok 50 kanıt, 100 IOC, 50 varlık.
- Nöbetçi başına en çok 50 açık olay.

Baştaki ve sondaki boşluklar silinir; yalnızca boşluktan oluşan değer boş sayılır.
Aynı sınırlar formda, domain katmanında ve firestore.rules içinde uygulanır.
```

### P-1.6 – Rol ve yetki matrisi

```text
Aynı dosyanın 5. bölümünü yaz. Satırlar kaynak, sütunlar rol olsun. Her hücrede
C, R, U, D harfleri ve varsa koşulu yaz. Boş hücre bırakma; yetki yoksa "—" yaz.

admin
- Kullanıcı: R, U (rol, ekip, durum; kendisi hariç). Ekip: C R U. Vardiya: C R U;
  D yalnızca PLANNED iken.
- Olay: R, kapatma. Reddedilen kalem ve eskalasyon: R, karar (IK-10, IK-12).
- Playbook şablonu: C R U; D yalnızca hiç çalıştırılmadıysa.
- Denetim kaydı ve rapor: R (bütün ekipler).
senior_analyst (kendi ekibi)
- analyst yetkilerinin tamamı.
- Kalem ve eskalasyonda karar, olay kapatma, yeniden açma, önem düşürme, atama.
- Playbook şablonu: C R U. Rapor: R.
analyst (kendi ekibi)
- Vardiya: R. Devir: kendi vardiyasında C, U (gönderilene kadar).
- Kalem: gelen nöbetçiyse kabul ve ret.
- Olay: C (yürürlükteki nöbetçiyse), R, U (olay sorumlusuysa). Yorum: C, R.
- Kanıt: C, geçersiz sayma (olay sorumlusuysa), R.
- Varlık ve IOC: C, U, D (olay sorumlusuysa ve olay kapanmadıysa), R.
- Playbook: R, çalıştırma (olay sorumlusuysa). Eskalasyon: C, R, kendi açtığını çekme.
auditor
- Bütün iş kayıtlarını ve raporları okur. Hiçbir iş kaydında C, U, D yoktur.
Herkes
- Kendi profili: R, U (yalnızca ad ve tema). Kendi bildirimi: R, U (okundu), D.
Onay bekleyen ve pasif kullanıcı
- Yalnızca kendi kullanıcı kaydını okur.

Matrisin altına şunu yaz: "Bu tablo firestore.rules dosyasının ve kural testlerinin
tek kaynağıdır. Tablo değişmeden kural değişmez."
```

### P-1.7 – Sınır ve hata durumları

```text
Aynı dosyanın 6. bölümünü yaz:
| Kod | Durum | Beklenen davranış | Kullanıcının gördüğü | Kural |

Devir
SD-01 Devredilecek açık olay yok: devir yine yapılır; gelen nöbetçi "açık olay yok"
      bilgisini açıkça onaylar, vardiya kendiliğinden kapanmaz.
SD-02 Devir gönderildikten sonra yeni olay açıldı: sorumlusu giden nöbetçidir ve DRAFT
      kalem olarak eklenir. Zorunlu alanlar yazılınca PENDING olur; IK-14 onu da bekler.
SD-03 Devir sürerken olay kapatıldı: sonuçlanmamış kalemi SETTLED olur.
SD-04 Gelen nöbetçi gelmedi: vardiya HANDING_OVER kalır, sorumluluk giden nöbetçidedir.
      Admin, devir tamamlanana kadar gelen nöbetçiyi gerekçeyle değiştirebilir.
SD-05 Bazı kalemleri kabul eden gelen nöbetçi devam edemiyor: admin gelen nöbetçiyi
      değiştirir, kalan kalemleri ve devri yeni kişi tamamlar. Önceki kişinin kabul
      ettiği olaylar, kıdemli analist IK-20 ile yeniden atayana kadar onda kalır.
SD-06 Ardıl vardiya planlanmamış: devir başlatılamaz, admine bildirim gider.
SD-07 Kararı verebilecek kıdemli analist yok: karar admine düşer (IK-12).
SD-08 Kalem ikinci kez reddedildi: "düzeltmeye gönder" seçeneği görünmez (IK-11).
SD-09 Vardiyanın bitiş saati geçti, devir yapılmadı: vardiya sürer, panelde "süresi
      geçti" uyarısı çıkar. Sorumluluk kendiliğinden düşmez.
SD-10 Ekibin ilk vardiyası: önceki vardiya yoksa devirsiz başlar.

Eşzamanlılık ve bağlantı
SD-11 İki cihaz aynı kalemi aynı anda sonuçlandırdı: ilk işlem geçerlidir, ikincisi
      "bu kalem az önce sonuçlandı" mesajını görür ve ekranı yenilenir.
SD-12 İnternet yok: önbellekteki kayıtlar "çevrimdışı" etiketiyle okunur. Kritik işlem
      düğmeleri kapalıdır ve nedeni yazar.
SD-13 Kabul gönderildi, yanıt gelmeden bağlantı koptu: açılışta kalemin gerçek durumu
      sunucudan okunur; işlem ikinci kez uygulanmaz.
SD-14 Kullanıcı düğmeye art arda bastı: tek işlem gönderilir.
SD-15 Form doldurulurken kayıt başkası tarafından değişti: kaydetme durur, güncel
      değer gösterilir, kullanıcının yazdığı metin kaybolmaz.

Zaman
SD-16 Vardiya gece yarısını geçiyor: süre, tarihle değil başlangıç ve bitiş anıyla
      hesaplanır.
SD-17 Cihaz saati yanlış: kayıt zamanları sunucudan alındığı için etkilenmez.

Hesap ve yetki
SD-18 Rolü olmayan kullanıcı: "onay bekliyor" ekranı dışında hiçbir veriye erişemez.
SD-19 Vardiyası ya da üzerinde açık olayı olan kullanıcı pasifleştiriliyor, rolü ya da
      ekibi değiştiriliyor: önce devretmesi istenir, işlem yapılmaz.
SD-20 Sistemde tek etkin admin var: kendi durumunu zaten değiştiremez (IK-26), başka
      admin de olmadığı için sistem adminsiz kalamaz.
SD-21 Oturum açıkken hesap pasifleştirildi: sonraki ilk istekte erişim kesilir ve
      kullanıcı giriş ekranına yönlendirilir.

Veri
SD-22 Liste boş, arama sonucu boş ve yükleme hatası üç ayrı görünümdür; her biri
      kullanıcıya ne yapabileceğini söyler.
SD-23 Yeniden açılan olay: sorumlusu, onu açan kıdemli analisttir (IK-03).
SD-24 DUPLICATE seçilen olayın asıl kaydı kendisi olamaz ya da başka bir tekrar olamaz.
SD-25 Nöbetçinin üstünde 50 açık olay var: yeni olay açılamaz, eskalasyon önerilir.
SD-26 Ortalama kapanma süresi hesaplanırken hiç kapanmış olay yok: "—" gösterilir,
      sıfır gösterilmez.
```

### P-1.8 – Kalite gereksinimleri

```text
Aynı dosyanın 7. bölümünü yaz:
| Kod | Gereksinim | Ölçüt | Nasıl ölçülür |

KG-01 Hız: 200 olaylı ekipte olay listesinin ilk sayfası en çok 2 saniyede görünür.
      Profile modda, gerçek cihazda, 5 ölçümün ortancası.
KG-02 Sayfalama: listeler 20'şer kayıt yükler.
KG-03 Kota: herhangi bir ekranın açılışı en çok 60 belge okur.
KG-04 Geri bildirim: 300 ms'yi aşan her işlemde ilerleme göstergesi çıkar; 10 saniyede
      yanıt yoksa zaman aşımı mesajı ve yeniden deneme verilir.
KG-05 Erişilebilirlik: dokunma alanı en az 48x48 dp, metin karşıtlığı en az 4,5:1,
      sistem yazı boyutu %200 iken taşma yok. Önem ve durum yalnızca renkle
      anlatılmaz; metin ya da simge de bulunur.
KG-06 Ekran: 360 dp ile 840 dp genişlik arasında taşma yok; açık ve koyu tema.
KG-07 Yetki: matristeki her izin için bir "geçer", her yasak için bir "reddedilir"
      kural testi vardır.
KG-08 Oturum: çıkışta yerel önbellek temizlenir.
KG-09 Gizlilik: repoda parola, özel anahtar ya da gerçek kişi verisi bulunmaz. Uygulama
      günlüğüne e-posta ve olay içeriği yazılmaz.
KG-10 Test: domain katmanında satır kapsaması en az %90. Her IK için en az bir olumlu
      ve bir olumsuz test.
KG-11 Dil: tarih ve saat Türkçe biçimde; arama I/ı ve İ/i harflerini doğru eşler.
KG-12 Hata mesajı: ne olduğunu ve ne yapılacağını söyler; teknik hata kodu gösterilmez.
KG-13 Sürdürülebilirlik: domain katmanı Flutter ve Firebase import etmez; bunu bir
      test denetler.
KG-14 Yük: canlı notları güncel beş olaylı devir en çok 5 dakikada gönderilir. Üç
      kişiyle denenir; sonuç hedefi tutmasa da olduğu gibi yazılır.
```

### P-1.9 – Tehdit analizi

```text
Aynı dosyanın 8. bölümünü yaz. Varsayım: saldırgan uygulamayı kullanmak zorunda değildir;
geçerli bir hesapla Firestore'a doğrudan istek atabilir.
| Kod | Tehdit | Önlem | Nerede | Doğrulama |

TH-01 Kullanıcı kendi rolünü admin yapar: IK-26, kurallarda alan bazında engel.
TH-02 Başka ekibin olayını kimliğini tahmin ederek okur: IK-28, her okumada ekip denetimi.
TH-03 auditor yazma isteği gönderir: matris dışı yazma reddedilir.
TH-04 Denetim kaydı yazmadan kabul eder: IK-25, kural aynı işlemde kaydın varlığını arar.
TH-05 İşlemi başkasının adına yapar: kayıttaki kişi, oturumdaki kullanıcı olmalıdır.
TH-06 Sahte zaman yazar: zaman alanı sunucu zamanına eşit olmalıdır.
TH-07 Kalemleri sonuçlandırmadan vardiyayı kapatır: IK-14, bekleyen kalem listesi boş
      değilse reddedilir.
TH-08 Bekleyen kalem listesini elle boşaltır: listeden çıkarılan her kalemin aynı
      işlemde sonuçlanmış olması aranır.
TH-09 Pasifleştirilmiş hesabın açık oturumunu kullanır: her istekte hesap durumu okunur.
TH-10 Çok uzun metinle kotayı tüketir: P-1.5 sınırları kurallarda da uygulanır.
TH-11 Giriş ekranından kayıtlı e-postaları yoklar: hata mesajı e-postanın kayıtlı olup
      olmadığını söylemez.
TH-12 "Ben kabul etmedim" der: kişi, sunucu zamanı ve geri okuma metni birlikte saklanır.

Kapatılamayan riskler (dürüstçe yazılacak):
- Firebase konsoluna erişen proje sahibi bütün veriyi değiştirebilir.
- SHA-256 değerini kullanıcı girer; uygulama dosyayı görmediği için özeti doğrulayamaz.
- Kullanıcı ekran görüntüsü alarak veriyi dışarı çıkarabilir.
```

### P-1.10 – Uygulanabilirlik ve izlenebilirlik

```text
Aynı dosyanın 9. bölümünü yaz.

1) UYGULANABİLİRLİK: her IK için bir satır.
| Kural | Arayüz | Domain | firestore.rules | Kurallar neye bakacak? |

Bilinen sınırlar:
- Kurallar sorgu çalıştıramaz, döngü kuramaz. Tek istekte 10, işlem ve toplu yazmada
  20 belge erişimi sınırı vardır.
- Bu yüzden "bekleyen kalemler" devir belgesinde, "yürürlükteki vardiya" ekip
  belgesinde, "nöbetçinin açık olayları" vardiya belgesinde alan olarak tutulur.
- İşlemler (transaction) çevrimdışı çalışmaz; SD-12 buna dayanır.
Sunucu tarafında uygulanamayan bir kural bulursan gizleme; "yalnızca istemcide" yaz ve
nedenini açıkla.

2) DUYURU UYUMU
| Duyuru şartı | Karşılayan FR / IK / KG | Doğrulanacağı küme |
Şartlar: en az 15 koleksiyon, en az 15 ekran, online backend, CRUD, kayıt/giriş/çıkış/
oturum, çoklu rol, role göre ekran ve menü, işlem bazında yetki, yetkinin backend'de
uygulanması, merkezi rol yönetimi, loading/error/empty, responsive tasarım, arama ve
süzme, bildirim, raporlama, Android'de çalışma, PDD dokümanları, prompt kaydı.
Karşılığı yoksa "EKSİK" yaz.

Koleksiyon adayları (17): users, roles, teams, shifts, handovers, handover_items,
incidents, incident_events, evidence, custody_events, assets, indicators, playbooks,
playbook_runs, escalations, notifications, audit_logs. Kesin model 04 dokümanındadır.

Ekran adayları (20): giriş, kayıt, onay bekliyor, panel, vardiya listesi, vardiya
detayı, devir hazırlama, devir teslim alma, devir geçmişi, olay listesi, olay detayı,
olay formu, kanıt ve zinciri, eskalasyon ve karar, playbook listesi, playbook
çalıştırma, bildirimler, kullanıcı ve ekip yönetimi, rapor ve denetim kaydı, profil ve
ayarlar.

3) AÇIK SORULAR: yazarken karşılaştığın ve bu promptlarda cevabı olmayan her konu.
```

### P-1.11 – Öz denetim

```text
Dokümanları yeniden oku ve bir denetçi gibi kusur ara. Düzeltmeden önce listele:
- Birbiriyle çelişen iki kural
- Çıkışı olmayan durum (içine girilip çıkılamayan)
- Sorumlusuz olay kalabilen herhangi bir an (IK-03)
- Test edilemeyen ya da birden fazla davranış anlatan cümle
- Matriste izin verilip iş kuralında yasaklanan işlem, ya da tersi
- Hiçbir FR'nin kullanmadığı IK
Bulguları docs/prompts/GUNLUK.md dosyasına yaz, sonra düzelt.
```

## Kabul Kriterleri

- **AC-1.1** Her `FR` tek cümle ve tek davranıştır; kodlar tekrarsız ve atlamasızdır.
- **AC-1.2** Yasak ifadelerden hiçbiri gereksinimlerde geçmez.
- **AC-1.3** 28 iş kuralı, 26 sınır durumu, 14 kalite gereksinimi ve 12 tehdit dokümandadır.
- **AC-1.4** Durum tablolarındaki her geçiş bir `IK`, `SD` ya da `FR` koduna dayanır.
- **AC-1.5** Son durumlar dışında çıkışı olmayan durum yoktur.
- **AC-1.6** Matriste boş hücre yoktur; `auditor` hiçbir iş kaydında C, U ya da D almaz.
- **AC-1.7** Her `IK` uygulanabilirlik tablosunda vardır.
- **AC-1.8** Uyum tablosunda "EKSİK" satırı yoktur.
- **AC-1.9** Kapsam dışındaki hiçbir konu gereksinimlerde yer almaz.
- **AC-1.10** Açık sorular bölümü boşsa "Yok" yazar; soru varsa onay alınmadan sonraki kümeye geçilmez.

## Sınır Durumlar

`P-1.7` içinde tanımlandı.

## Kapsam Dışı

- Dosya, fotoğraf ya da log yükleme. Cloud Storage ücretsiz planda yok. Kanıtın kendisi değil; adı, SHA-256 özeti, alındığı yer ve zinciri tutulur.
- Uygulama kapalıyken gelen anlık bildirim. Göndermek için sunucu tarafı gerekir.
- Cihaz zimmeti, envanter ve destek talebi. Varlık yalnızca olaya bağlı bilgi olarak tutulur.
- Planlı bakım takvimi.
- SIEM ya da log kaynaklarından otomatik olay çekme.
- Ekipler arası devir ve bir vardiyada birden fazla nöbetçi.
- Sesli ya da görüntülü görüşme. Uygulama sözlü devrin yerine geçmez, onu kayda bağlar.
- iOS yayını.

## Çıktılar

`docs/01-project-overview.md`, `docs/02-functional-requirements.md`, `docs/prompts/GUNLUK.md` (ilk kayıt)

## Onaylanacak Kararlar

| Kod | Karar | Seçilen | Diğer yol |
|---|---|---|---|
| K-1 | Reddedilen kalem | Kıdemli analist karar verir, vardiya açık kalır | Kalem giden nöbetçide kalır, vardiya kapanır |
| K-2 | Kabul biçimi | Tek tek; HIGH ve CRITICAL'da geri okuma | Hepsinde geri okuma ya da hiç |
| K-3 | Kanıt dosyası | Yüklenmez, SHA-256 özeti tutulur | Blaze plana geçilir, ödeme yöntemi tanımlanır |
| K-4 | Yeni kullanıcı | Admin onaylayana kadar rolsüz | Herkes `analyst` başlar |
| K-5 | Görünürlük | Analist yalnızca kendi ekibini görür | Herkes her olayı görür |
| K-6 | CRITICAL kapanış | Sorumlusu kapatamaz | Kıdemli analist kendi olayını da kapatır |
