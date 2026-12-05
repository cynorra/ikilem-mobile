# scripts/seed_live.py
"""questions_data.py sorularını canlı Firestore'a REST ile yazar (gcloud oturumu ile).

Kullanım:  python scripts/seed_live.py
 - 2026-12-15 ve öncesi (mevcut dokümanlar): yalnızca `titles` + `options` eklenir.
 - Sonrası (yeni dokümanlar): yalnızca yoksa oluşturulur; var olan asla ezilmez.
"""
import datetime
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from questions_data import iter_questions  # noqa: E402

PROJECT = "ikilem-cynorra"
BASE = (
    f"https://firestore.googleapis.com/v1/projects/{PROJECT}"
    "/databases/(default)/documents/questions"
)
EXISTING_UNTIL = "2026-12-15"

token = subprocess.check_output(
    "gcloud auth print-access-token", shell=True, text=True
).strip()


def s(v):
    return {"stringValue": v}


def ml_fields(p):
    return {
        "titles": {"mapValue": {"fields": {k: s(v) for k, v in p["titles"].items()}}},
        "options": {
            "mapValue": {
                "fields": {
                    lang: {"mapValue": {"fields": {k: s(v) for k, v in o.items()}}}
                    for lang, o in p["options"].items()
                }
            }
        },
    }


def patch(url, fields):
    req = urllib.request.Request(
        url,
        data=json.dumps({"fields": fields}).encode(),
        method="PATCH",
        headers={
            "Authorization": f"Bearer {token}",
            "x-goog-user-project": PROJECT,
            "Content-Type": "application/json",
        },
    )
    try:
        return urllib.request.urlopen(req).status
    except urllib.error.HTTPError as e:
        return f"{e.code} {e.read()[:150]!r}"


ok = 0
skipped = 0
for doc_id, p in iter_questions():
    if doc_id <= EXISTING_UNTIL:
        url = (
            f"{BASE}/{doc_id}?updateMask.fieldPaths=titles"
            "&updateMask.fieldPaths=options&currentDocument.exists=true"
        )
        fields = ml_fields(p)
    else:
        fields = ml_fields(p)
        fields.update(
            {
                "title": s(p["title"]),
                "option_a": s(p["option_a"]),
                "option_b": s(p["option_b"]),
                "is_active": {"booleanValue": True},
                "traits": {
                    "mapValue": {
                        "fields": {
                            k: {"doubleValue": v} for k, v in p["traits"].items()
                        }
                    }
                },
                "created_at": {
                    "timestampValue": datetime.datetime.now(
                        datetime.timezone.utc
                    ).strftime("%Y-%m-%dT%H:%M:%SZ")
                },
            }
        )
        url = f"{BASE}/{doc_id}?currentDocument.exists=false"
    r = patch(url, fields)
    if r == 200:
        ok += 1
    elif isinstance(r, str) and (r.startswith("409") or "ALREADY_EXISTS" in r
                                 or "FAILED_PRECONDITION" in r):
        skipped += 1  # zaten var, ezilmedi
    else:
        print(doc_id, r)
print(f"yazildi: {ok}, zaten vardi (atlandi): {skipped}")
