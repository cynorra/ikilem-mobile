# scripts/seed_questions.py
import datetime
import firebase_admin
from firebase_admin import credentials, firestore

# Firebase Admin Başlatma
cred = credentials.Certificate("serviceAccountKey.json")
firebase_admin.initialize_app(cred)
db = firestore.client()

QUESTIONS_POOL = [
    {
        "title": "Geleceğe dair kesin bir bilgi hakkın olsa:",
        "option_a": "Kendi ölüm tarihini ve nasıl öleceğini tam bilmek",
        "option_b": "Dünyanın sonunun ne zaman ve nasıl geleceğini bilmek",
        "traits": {"risk": 0.6, "pragmatism": -0.2},
    },
    {
        "title": "İş ve finans dengesinde hangisini seçerdin?",
        "option_a": "Ömür boyu çalışmadan asgari ücretin 3 katı sabit gelir",
        "option_b": "Kendi işini kurup haftada 60 saat çalışmak (limitsiz kazanç potansiyeli)",
        "traits": {"risk": 0.9, "pragmatism": 0.7},
    },
    {
        "title": "Sosyal bir ikilem:",
        "option_a": "Düşündüğün her şeyin alnında yazı olarak görünmesi",
        "option_b": "Karşılaştığın herkesin senin hakkındaki anlık düşüncesini duymak",
        "traits": {"risk": -0.5, "individualism": 0.8},
    },
    {
        "title": "İlişkilerde şeffaflık kuralı:",
        "option_a": "Yakın arkadaşının aldatıldığını gördüğünde anında ona söylemek",
        "option_b": "Arkadaşın kendisi fark edene kadar araya girmemek",
        "traits": {"pragmatism": -0.4, "individualism": -0.6},
    },
    {
        "title": "Süper güç tercihi:",
        "option_a": "Zamanı 10 saniye geriye sarabilme yeteneği (sınırsız kullanım)",
        "option_b": "İnsanların zihnini sadece 'evet/hayır' düzeyinde okuyabilme",
        "traits": {"pragmatism": 0.8, "risk": 0.3},
    },
]


def seed():
    # 2026-12-01 tarihinden itibaren gün gün ekler
    start_date = datetime.date(2026, 12, 1)

    batch = db.batch()

    for i, q in enumerate(QUESTIONS_POOL):
        current_date = start_date + datetime.timedelta(days=i)
        doc_id = current_date.strftime("%Y-%m-%d")

        doc_ref = db.collection("questions").doc(doc_id)
        batch.set(
            doc_ref,
            {
                "title": q["title"],
                "option_a": q["option_a"],
                "option_b": q["option_b"],
                "traits": q["traits"],
                "is_active": True,
                "created_at": firestore.SERVER_TIMESTAMP,
            },
        )
        print(f"Hazırlandı: {doc_id} -> {q['title'][:30]}...")

    batch.commit()
    print("Tüm sorular Firestore'a başarıyla yüklendi!")


if __name__ == "__main__":
    seed()
