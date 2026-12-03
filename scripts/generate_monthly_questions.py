# scripts/generate_monthly_questions.py
import os
import json
import datetime
import google.generativeai as genai
import firebase_admin
from firebase_admin import credentials, firestore

# 1. Firebase & Gemini Yapılandırması
service_account_info = json.loads(os.environ["FIREBASE_SERVICE_ACCOUNT"])
cred = credentials.Certificate(service_account_info)
if not firebase_admin._apps:
    firebase_admin.initialize_app(cred)
db = firestore.client()

genai.configure(api_key=os.environ["GEMINI_API_KEY"])
model = genai.GenerativeModel("gemini-2.5-flash")

PROMPT = """
Sen bir mobil sosyal anket uygulaması için içerik üreticisisin.
Gelecek 30 gün için günlük 1 adet olmak üzere toplam 30 adet "İkilem" sorusu üret.
Her soru toplumu ortalama %45-%55 oranında ikiye bölecek nitelikte olmalı.
Siyaset, din veya nefret söylemi içermemeli; etik, sosyal hayat, absürt tercihler ve kariyer odaklı olmalı.

Her soru HEM Türkçe HEM İngilizce olmalı (anlamca birebir, doğal çeviri).
Sadece geçerli bir JSON listesi döndür:
[
  {
    "title_tr": "Soru metni (Türkçe)",
    "title_en": "Question text (English)",
    "option_a_tr": "Kısa A seçeneği (maksimum 8 kelime)",
    "option_a_en": "Short option A (max 8 words)",
    "option_b_tr": "Kısa B seçeneği (maksimum 8 kelime)",
    "option_b_en": "Short option B (max 8 words)",
    "traits": {
      "pragmatism": 0.4,
      "risk": -0.2,
      "individualism": 0.5
    }
  }
]
"""


def generate_and_seed():
    response = model.generate_content(
        PROMPT,
        generation_config={"response_mime_type": "application/json"},
    )
    questions = json.loads(response.text)

    # Yarından itibaren 30 günü doldur
    # Uygulama günü Türkiye saatine (UTC+3) göre belirler.
    today = (
        datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=3)
    ).date()
    batch = db.batch()

    for idx, q in enumerate(questions):
        target_date = today + datetime.timedelta(days=idx + 1)
        doc_id = target_date.strftime("%Y-%m-%d")
        doc_ref = db.collection("questions").doc(doc_id)

        batch.set(
            doc_ref,
            {
                "titles": {"tr": q["title_tr"], "en": q["title_en"]},
                "options": {
                    "tr": {"a": q["option_a_tr"], "b": q["option_b_tr"]},
                    "en": {"a": q["option_a_en"], "b": q["option_b_en"]},
                },
                # Geriye dönük uyumluluk (eski istemciler)
                "title": q["title_tr"],
                "option_a": q["option_a_tr"],
                "option_b": q["option_b_tr"],
                "traits": q.get(
                    "traits",
                    {"pragmatism": 0.0, "risk": 0.0, "individualism": 0.0},
                ),
                "is_active": True,
                "created_at": firestore.SERVER_TIMESTAMP,
            },
            merge=True,
        )

    batch.commit()
    print("30 günlük soru başarıyla Firestore'a eklendi!")


if __name__ == "__main__":
    generate_and_seed()
