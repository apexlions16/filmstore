#!/usr/bin/env python3
from __future__ import annotations

import json
from pathlib import Path

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[1]
catalog_path = ROOT / "catalog" / "catalog.json"
schema_path = ROOT / "catalog" / "schema" / "catalog.schema.json"

catalog = json.loads(catalog_path.read_text(encoding="utf-8"))
schema = json.loads(schema_path.read_text(encoding="utf-8"))

errors = sorted(Draft202012Validator(schema).iter_errors(catalog), key=lambda e: list(e.path))
if errors:
    for error in errors:
        path = ".".join(map(str, error.absolute_path)) or "<root>"
        print(f"{path}: {error.message}")
    raise SystemExit(1)

ids = [item["id"] for item in catalog["items"]]
if len(ids) != len(set(ids)):
    raise SystemExit("Duplicate catalog item ids found.")

for item in catalog["items"]:
    if item["type"] == "movie" and "media" not in item:
        raise SystemExit(f"Movie {item['id']} has no media object.")
    if item["type"] == "series" and "seasons" not in item:
        raise SystemExit(f"Series {item['id']} has no seasons.")

print(f"Catalog is valid: {len(catalog['items'])} item(s).")
