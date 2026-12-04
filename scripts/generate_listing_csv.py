"""Play Console çeviri CSV'si üretir -> store/listing.csv
Biçim: Language,Title,Short description,Full description; UTF-8 BOM'suz, CRLF; sınırlar Title<=30, Short<=80, Full<=4000.
en-US metni docs/PLAY_STORE_ASO.md içindeki ilk ``` bloğundan okunur."""
import os, re, csv, io
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
md = open(f'{ROOT}/docs/PLAY_STORE_ASO.md', encoding='utf-8').read()
EN_FULL = re.search(r'```\n(.*?)\n```', md, re.S).group(1)

TR_FULL = '''İkilem, her gün tek bir soru ve iki seçenek sunan günlük bir anket ve tahmin oyunudur. Her gün 12:00'de yeni bir ikilem gelir: A mı, B mi? Tarafını seç, kitlenin nasıl oy vereceğini tahmin et ve ne kadar yaklaştığını gör.

İKİLEM NEDİR?
İkilem, "sen olsan hangisini seçerdin" tarzında günlük bir mikro anket ve sosyal tahmin oyunudur. Her soru fikirleri ikiye böler: günlük hayat, ilişkiler, para, etik ve eğlenceli ikilemler. Günde bir soru, oynaması yaklaşık 30 saniye.

NASIL OYNANIR?
1. Bugünün ikileminde A veya B'yi seç.
2. İnsanların yüzde kaçının seninle aynı tarafı seçtiğini tahmin et.
3. Kararını kilitle, gerçek kitle oranını ve tahmin puanını gör.
4. Her gün oynayarak serini büyüt.

ARKADAŞLARINLA OYNA
Özel bir lobi oluştur, 6 karakterlik kodu paylaş; herkes aynı günlük ikilemi cevaplasın. Kimin çoğunluktan, kimin aykırı taraftan olduğunu gör ve seçimini hikâye görseli olarak paylaş.

ÖZELLİKLER
- Her gün 12:00'de yeni ikilem, Türkçe ve İngilizce.
- Kitle tahmin puanı: tahminin ne kadar yakınsa puanın o kadar yüksek.
- Günlük seri takibi; kaçırılan seriyi isteğe bağlı ödüllü reklamla kurtarma.
- Canlı sonuçlu ve dürtme özellikli özel arkadaş lobileri.
- Oy verdikçe netleşen kişilik profili (örneğin idealist ve pragmatist).
- Geçmiş kararların ve puanların arşivi.
- Açık, koyu tema ve tablet/geniş ekran düzenleri.

SIK SORULAN SORULAR
İkilem nasıl bir uygulama? Doğru ya da yanlış cevabı olmayan günlük bir anket ve tahmin oyunudur.
İkilem bir quiz ya da bilgi yarışması mı? Hayır. Doğru veya yanlış cevap yoktur; günlük soru ve görüş anketine daha yakındır.
İkilem ücretsiz mi? Evet. Uygulama ücretsizdir ve reklam içerir. Ödüllü video reklam isteğe bağlıdır, yalnızca seri kurtarmada kullanılır.
Hesap gerekir mi? Kayıt gerekmez, anonim profille oynarsın; istersen Google hesabını bağlayıp serini yeni telefonda koruyabilirsin. Hesabını ve verilerini uygulama içinden istediğin zaman silebilirsin.
Günde kaç soru var? Tam bir tane.
Çevrimdışı oynanır mı? Günün sorusunu ve kitle sonuçlarını yüklemek için internet gerekir.

GİZLİLİK
Anonim oyun, kayıt gerekmez; Google hesabı bağlamak isteğe bağlıdır (e-postan yalnızca oturum açmak için kullanılır). Oylar, seri ve lobi verileri oyunu sunmak için saklanır ve Profil ekranından silinebilir. Gizlilik politikası: https://cynorra.github.io/ikilem/privacy-policy.html

Arkadaşların hangi tarafta, toplum ne düşünüyor? Bugünün ikilemi seni bekliyor.'''

ROWS = [
    ('en-US', 'Dilemma: Would You Rather',
     'Daily would-you-rather & this-or-that poll. Vote, guess the crowd, beat friends.', EN_FULL),
    ('tr-TR', 'İkilem: Günün Sosyal Anketi',
     'Günde 1 ikilem, 2 seçenek. Kararını ver, toplumu tahmin et, lobinle yarış.', TR_FULL),
]
for lang, t, s, f in ROWS:
    assert len(t) <= 30 and len(s) <= 80 and len(f) <= 4000, (lang, len(t), len(s), len(f))
buf = io.StringIO(newline='')
w = csv.writer(buf, lineterminator='\r\n', quoting=csv.QUOTE_MINIMAL)
w.writerow(['Language', 'Title', 'Short description', 'Full description'])
for lang, t, s, f in ROWS:
    w.writerow([lang, t, s, f.replace('\r\n', '\n')])
data = buf.getvalue().encode('utf-8')  # BOM yok
os.makedirs(f'{ROOT}/store', exist_ok=True)
open(f'{ROOT}/store/listing.csv', 'wb').write(data)
for lang, t, s, f in ROWS: print(lang, len(t), len(s), len(f))
print('bytes', len(data), 'BOM', data[:3] == b'\xef\xbb\xbf')
