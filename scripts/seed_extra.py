# scripts/seed_extra.py
"""extra_questions_data.py kayıtlarını canlı Firestore `extra_questions` koleksiyonuna yazar.

Kullanım:  python scripts/seed_extra.py [--dry-run]
Mevcut dokümanlar ezilmez (yalnızca yoksa oluşturulur); gcloud oturumu kullanılır.
"""
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extra_questions_data import X  # noqa: E402

PROJECT = "ikilem-cynorra"
BASE = (
    f"https://firestore.googleapis.com/v1/projects/{PROJECT}"
    "/databases/(default)/documents/extra_questions"
)


def s(v):
    return {"stringValue": v}


def fields(rec):
    _id, tr_t, tr_a, tr_b, en_t, en_a, en_b, traits = rec
    return {
        "titles": {"mapValue": {"fields": {"tr": s(tr_t), "en": s(en_t)}}},
        "options": {
            "mapValue": {
                "fields": {
                    "tr": {"mapValue": {"fields": {"a": s(tr_a), "b": s(tr_b)}}},
                    "en": {"mapValue": {"fields": {"a": s(en_a), "b": s(en_b)}}},
                }
            }
        },
        "traits": {
            "mapValue": {
                "fields": {k: {"doubleValue": float(v)} for k, v in traits.items()}
            }
        },
        "is_active": {"booleanValue": True},
    }


def main():
    dry = "--dry-run" in sys.argv
    if dry:
        print(f"{len(X)} kayıt yazılacaktı (dry-run).")
        return
    token = subprocess.check_output(
        "gcloud auth print-access-token", shell=True, text=True
    ).strip()
    created = skipped = 0
    for rec in X:
        url = f"{BASE}?documentId={rec[0]}"
        req = urllib.request.Request(
            url,
            data=json.dumps({"fields": fields(rec)}).encode(),
            method="POST",
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/json",
                "x-goog-user-project": PROJECT,
            },
        )
        try:
            urllib.request.urlopen(req)
            created += 1
        except urllib.error.HTTPError as e:
            if e.code == 409:
                skipped += 1
            else:
                print(rec[0], e.code, e.read().decode()[:200])
                sys.exit(1)
    print(f"oluşturuldu={created} atlandı={skipped}")


if __name__ == "__main__":
    main()
