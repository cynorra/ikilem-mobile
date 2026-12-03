# scripts/seed_questions.py
"""questions_data.py içindeki çift dilli soruları Firestore'a yazar (merge).

Kullanım:  python scripts/seed_questions.py
Kimlik:    serviceAccountKey.json (depoya eklenmez) veya GOOGLE_APPLICATION_CREDENTIALS.
"""
import os

import firebase_admin
from firebase_admin import credentials, firestore

from questions_data import iter_questions

key = "serviceAccountKey.json"
cred = (
    credentials.Certificate(key)
    if os.path.exists(key)
    else credentials.ApplicationDefault()
)
firebase_admin.initialize_app(cred)
db = firestore.client()


def seed():
    batch = db.batch()
    for doc_id, payload in iter_questions():
        batch.set(
            db.collection("questions").document(doc_id),
            {**payload, "created_at": firestore.SERVER_TIMESTAMP},
            merge=True,
        )
        print(f"Hazırlandı: {doc_id} -> {payload['titles']['en']}")
    batch.commit()
    print("Tüm sorular Firestore'a başarıyla yüklendi!")


if __name__ == "__main__":
    seed()
