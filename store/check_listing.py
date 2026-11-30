"""Checks Play Console character limits for the texts in store/listing.md.

Run: python store/check_listing.py
"""
import re
from pathlib import Path

LIMITS = {
    "App name": 30,
    "Short description": 80,
    "Full description": 4000,
    "Release notes": 500,
}

text = Path(__file__).with_name("listing.md").read_text(encoding="utf-8")
ok = True
for heading, limit in LIMITS.items():
    m = re.search(rf"### {re.escape(heading)}[^\n]*\n```\n(.*?)\n```", text, re.S)
    if not m:
        print(f"?? {heading}: block not found")
        ok = False
        continue
    body = m.group(1)
    if heading == "Release notes":  # the limit applies to the text inside the language tags
        body = re.sub(r"</?en-US>\n?", "", body).strip()
    n = len(body)
    status = "OK " if n <= limit else "TOO LONG"
    ok &= n <= limit
    print(f"{status} {heading}: {n}/{limit}")
raise SystemExit(0 if ok else 1)
