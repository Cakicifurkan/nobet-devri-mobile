# 01 – Projeye Genel Bakış

> Üreten prompt: `P-1.1` · Kaynak: `docs/prompts/01-gereksinimler.md`

## 1. Problem

BT ve güvenlik operasyon ekipleri günün her saatinde çalışır, insanlar çalışmaz. Bu yüzden açık bir güvenlik olayı günde birkaç kez el değiştirir. Uygulamada dört sorun görülür:

- Bilgi sözlü ya da mesajla aktarılır.
- Açık bir olayın o an kimin sorumluluğunda olduğu belirsiz kalır.
- Kanıtın kimden kime, ne zaman ve neden geçtiği gösterilemez.
- Not vardiya sonunda aceleyle yazılır; uzun süren olaylarda eski notlar okunmaz.

## 2. Çözüm

NöbetDevri'nde not, vardiya boyunca olayın üstünde yaşar. Vardiya değişirken sorumluluk kalem kalem devredilir. Bir olayın sorumluluğu, gelen nöbetçinin açık kabulü ya da kıdemli analistin gerekçeli kararı olmadan el değiştirmez.

## 3. Paydaşlar

| Paydaş | Beklentisi |
|---|---|
| Giden nöbetçi | Bildiklerini az emekle ve eksiksiz aktarmak, sorumluluğunun ne zaman bittiğini bilmek |
| Gelen nöbetçi | Neyi devraldığını başlamadan görmek, anlamadığı işi gerekçeyle reddedebilmek |
| Kıdemli analist | Anlaşmazlıkta hızlı karar vermek, kritik olayları gözden kaçırmamak |
| Operasyon yöneticisi | Her an kimin nöbette olduğunu ve hangi olayın kimde olduğunu bilmek |
| Denetçi | Geçmişte ne olduğunu, kaydın değiştirilmediğinden emin olarak görmek |

## 4. Roller

| Rol | Görev |
|---|---|
| `admin` (Operasyon Yöneticisi) | Kullanıcı, rol, ekip ve vardiya planı; kıdemli analistin karar veremediği durumda yedek karar mercii. Olay üstlenmez. |
| `senior_analyst` (Kıdemli Analist) | Nöbet tutabilir; reddedilen kalemde ve eskalasyonda karar verir, olay kapatır. |
| `analyst` (Analist) | Nöbet tutar; olay, kanıt ve devir işlemlerini yapar. |
| `auditor` (Denetçi) | Bütün ekipleri okur, hiçbir iş kaydını değiştiremez. |

"Nöbetçi" bir rol değildir. Vardiyaya atanmış `analyst` ya da `senior_analyst` kullanıcısına denir.

## 5. Modüller

1. Kimlik ve Rol
2. Ekip ve Vardiya
3. **Devir Teslim (çekirdek)**
4. Olay
5. Kanıt Zinciri
6. Eskalasyon
7. Etkilenen Varlık ve IOC
8. Playbook
9. Bildirim
10. Denetim Kaydı ve Rapor

## 6. Varsayımlar

- Ekipler 7/24 çalışır; her vardiyanın bir ardılı vardır.
- Bir kullanıcı tek ekibe bağlıdır. Bir vardiyanın tek nöbetçisi vardır.
- İlk admin hesabı Firebase konsolundan elle tanımlanır.

## 7. Kısıtlar

- Flutter ve Dart ile geliştirilir; hedef platform Android'dir.
- Backend, Firebase Authentication ve Cloud Firestore'dur.
- Firebase ücretsiz (Spark) planda kalınır. Bu planda Cloud Functions ve Cloud Storage bulunmaz. Sunucu tarafındaki bütün denetim `firestore.rules` ile yapılır.

## 8. Başarı ölçütleri

| Ölçüt | Hedef |
|---|---|
| Tamamlanmış devirde sorumlusu belirsiz olay | 0 |
| Beş açık olaylı devrin hazırlanması (KG-14) | En çok 5 dakika |
| Rol matrisindeki hücrelerin otomatik testi (KG-07) | Tamamı |

## 9. Kapsam dışı

- Dosya, fotoğraf ya da log yükleme. Kanıtın kendisi değil; adı, SHA-256 özeti, alındığı yer ve zinciri tutulur.
- Uygulama kapalıyken gelen anlık bildirim. Göndermek için sunucu tarafı gerekir.
- Cihaz zimmeti, envanter ve destek talebi. Varlık yalnızca olaya bağlı bilgi olarak tutulur.
- Planlı bakım takvimi.
- SIEM ya da log kaynaklarından otomatik olay çekme.
- Ekipler arası devir ve bir vardiyada birden fazla nöbetçi.
- Sesli ya da görüntülü görüşme. Uygulama sözlü devrin yerine geçmez, onu kayda bağlar.
- iOS yayını.

## 10. Sözlük

| Terim | Anlamı |
|---|---|
| Vardiya | Bir ekibin, başlangıcı ve bitişi belli nöbet dilimi |
| Nöbetçi | Vardiyanın tek sorumlusu olan kişi |
| Devir | Giden vardiyanın açık olaylarını gelen vardiyaya aktarma işlemi |
| Kalem | Devrin içinde tek bir olaya karşılık gelen satır |
| Canlı devir notu | Olayın üstünde duran ve vardiya boyunca güncellenen kısa not |
| Geri okuma | Gelen nöbetçinin, sıradaki adımı kendi cümlesiyle yazması |
| Eskalasyon | Kararın kıdemli analiste taşınması |
| IOC | Saldırıya işaret eden IP, alan adı, URL ya da dosya özeti |
| Playbook | Bir olay türü için önceden yazılmış müdahale adımları |
| Kanıt zinciri | Kanıtı kimin, ne zaman ve neden devraldığını gösteren kayıt dizisi |
| Zilyetlik | Kanıtın o anki sorumluluğunun kimde olduğu |
| Denetim kaydı | Kritik işlemlerin yalnızca eklenebilen kaydı |

## 11. Kaynaklar

| Kaynak | Bu projede neyi belirledi |
|---|---|
| Kent, Tuptuk, Becker (2026), *Passing the Baton: Shift Handovers within Cybersecurity Incident Response Teams*, [arXiv:2601.07788](https://arxiv.org/abs/2601.07788). Altı uygulayıcıyla görüşmeye dayanır. | Canlı devir notu, notun kısa tutulması, gelen nöbetçinin ön izlemesi, olayın devir geçmişi |
| Starmer vd. (2014), *Changes in Medical Errors after Implementation of a Handoff Program*, NEJM 371:1803-1812 (I-PASS) | Kalemin içeriği: önem, özet, yapılacak, beklenen risk, geri okuma |
| NIST CSRC sözlüğü, [chain of custody](https://csrc.nist.gov/glossary/term/chain_of_custody) | Zincirin her halkasında kişi, zaman ve amaç bulunması |
| ISO/IEC/IEEE 29148:2018 | Tek bir gereksinimin nitelikleri |
| EARS, Mavin vd. (2009) | Gereksinim cümlesinin kalıbı |
| [Firebase fiyatlandırma](https://firebase.google.com/pricing), [Firestore kuralları](https://firebase.google.com/docs/firestore/security/rules-conditions), [Firestore işlemleri](https://firebase.google.com/docs/firestore/manage-data/transactions) | Uygulanabilirlik sınırları |

I-PASS sağlık alanında sınanmıştır. Bu projede yapısı örnek alınmıştır; güvenlik ekiplerinde aynı sonucu vereceği iddia edilmez.
