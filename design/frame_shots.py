"""Frames raw screenshots (design/out/raw) into captioned 1080x1920 Play Store images.

Run after design/screenshots.mjs:  python design/frame_shots.py
Output: store/screenshots/*.png
"""
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "design" / "out" / "raw"
WORK = ROOT / "design" / "out" / "framed"
DEST = ROOT / "store" / "screenshots"
WORK.mkdir(parents=True, exist_ok=True)
DEST.mkdir(parents=True, exist_ok=True)

SHOTS = [
    ("01_home", "A new verse every day", "Keep your streak alive"),
    ("02_daily", "Restore the missing words", "The Daily Verse puzzle"),
    ("03_result", "Share your result", "The same verse for everyone, every day"),
    ("04_journey", "Genesis to Revelation", "8 chapters · 32 levels to unlock"),
    ("05_whoami", "Who am I?", "Guess the Bible character from clues"),
    ("06_timeline", "Put history in order", "Timeline challenges"),
]

CHROME = next(p for p in [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
] if Path(p).exists())

TEMPLATE = """<!doctype html><html><head><meta charset="utf-8"><style>
html,body{{margin:0;width:1080px;height:1920px;overflow:hidden}}
body{{background:radial-gradient(ellipse 900px 520px at 50% 1500px,rgba(233,185,73,.28),transparent 70%),
  linear-gradient(#14243A,#22406A 70%,#3E5F8C);font-family:Georgia,'Times New Roman',serif;color:#fff;position:relative}}
.star{{position:absolute;border-radius:50%;background:#fff}}
h1{{margin:0;position:absolute;top:118px;width:100%;text-align:center;font-size:74px;font-weight:700;letter-spacing:.5px}}
p{{margin:0;position:absolute;top:222px;width:100%;text-align:center;font-size:40px;color:#F7E2A6}}
.bar{{position:absolute;top:300px;left:480px;width:120px;height:5px;border-radius:3px;background:#E9B949}}
.phone{{position:absolute;left:130px;top:380px;width:820px;height:1458px;border-radius:56px;background:#0d1828;
  padding:18px;box-sizing:border-box;box-shadow:0 30px 80px rgba(0,0,0,.45),0 0 0 2px rgba(247,226,166,.25)}}
.phone img{{width:100%;height:100%;border-radius:40px;display:block;object-fit:cover;object-position:top}}
</style></head><body>
<div class="star" style="left:120px;top:90px;width:8px;height:8px;opacity:.7"></div>
<div class="star" style="left:930px;top:150px;width:7px;height:7px;opacity:.6"></div>
<div class="star" style="left:60px;top:330px;width:5px;height:5px;opacity:.5"></div>
<div class="star" style="left:1010px;top:360px;width:5px;height:5px;opacity:.5"></div>
<h1>{title}</h1><p>{subtitle}</p><div class="bar"></div>
<div class="phone"><img src="{img}"></div>
</body></html>"""

for name, title, subtitle in SHOTS:
    html = WORK / f"{name}.html"
    html.write_text(TEMPLATE.format(title=title, subtitle=subtitle, img=(RAW / f"{name}.png").as_uri()), encoding="utf-8")
    out = DEST / f"{name}.png"
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--disable-lcd-text",
                    "--force-device-scale-factor=1", "--allow-file-access-from-files",
                    "--window-size=1080,1920", f"--screenshot={out}", html.as_uri()],
                   check=True, capture_output=True, timeout=60)
    print("framed", out.name)
