"""Generates the Pilgrim's Path icon + store artwork as SVG/HTML.

Run:  python design/make_art.py   (from the pilgrims_path folder)
It then renders them to PNG with headless Chrome (design/out/*.png).

The scene: a winding golden path rising over night hills toward a guiding star.
"""
import math
from pathlib import Path

OUT = Path(__file__).parent / "out"
OUT.mkdir(exist_ok=True)

GOLD = "#E9B949"
GOLD_LIGHT = "#F7E2A6"
NIGHT_TOP = "#14243A"
NIGHT_MID = "#22406A"
HILL_BACK = "#2B4C78"
HILL_FRONT = "#162A45"


def bezier(p0, p1, p2, p3, n):
    pts = []
    for i in range(n + 1):
        t = i / n
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        pts.append((x, y))
    return pts


def road_polygon(scale=1.0, dx=0.0, dy=0.0):
    """A tapering S-shaped road from the bottom edge up to the horizon."""
    center = bezier((560, 1110), (560, 940), (330, 820), (540, 640), 120)
    center += bezier((540, 640), (690, 560), (430, 480), (512, 418), 60)[1:]
    n = len(center)
    left, right = [], []
    for i, (x, y) in enumerate(center):
        t = i / (n - 1)
        w = 300 * (1 - t) ** 1.5 + 6  # wide near the viewer, thin at the horizon
        a = center[min(i + 1, n - 1)]
        b = center[max(i - 1, 0)]
        tx, ty = a[0] - b[0], a[1] - b[1]
        ln = math.hypot(tx, ty) or 1
        nx, ny = -ty / ln, tx / ln
        left.append((x + nx * w / 2, y + ny * w / 2))
        right.append((x - nx * w / 2, y - ny * w / 2))
    pts = left + right[::-1]
    return " ".join(f"{x * scale + dx:.1f},{y * scale + dy:.1f}" for x, y in pts)


def star_path(cx, cy, r_long, r_short):
    pts = []
    for k in range(8):
        ang = -math.pi / 2 + k * math.pi / 4
        r = r_long if k % 2 == 0 else r_short
        pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + " Z"


DEFS = f"""
<defs>
  <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{NIGHT_TOP}"/>
    <stop offset="0.62" stop-color="{NIGHT_MID}"/>
    <stop offset="1" stop-color="#3E5F8C"/>
  </linearGradient>
  <radialGradient id="dawn" cx="0.5" cy="0.6" r="0.55">
    <stop offset="0" stop-color="{GOLD}" stop-opacity="0.55"/>
    <stop offset="1" stop-color="{GOLD}" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
    <stop offset="0" stop-color="{GOLD_LIGHT}" stop-opacity="0.85"/>
    <stop offset="0.35" stop-color="{GOLD}" stop-opacity="0.35"/>
    <stop offset="1" stop-color="{GOLD}" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="road" x1="0" y1="1" x2="0" y2="0">
    <stop offset="0" stop-color="#F3CF6E"/>
    <stop offset="1" stop-color="#FFF3C9"/>
  </linearGradient>
</defs>"""


def background_layers():
    small_stars = "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFFFFF" opacity="{o}"/>'
        for x, y, r, o in [
            (190, 210, 5, 0.8), (300, 120, 3.5, 0.6), (790, 170, 4.5, 0.75), (860, 330, 3.5, 0.55),
            (150, 420, 3, 0.5), (700, 90, 3, 0.5), (420, 200, 2.5, 0.5), (640, 260, 2.5, 0.45),
        ]
    )
    return f"""
  <rect width="1024" height="1024" fill="url(#sky)"/>
  {small_stars}
  <ellipse cx="512" cy="600" rx="620" ry="360" fill="url(#dawn)"/>
  <path d="M0,640 C160,560 300,600 430,585 C560,570 700,520 1024,600 L1024,1024 L0,1024 Z" fill="{HILL_BACK}"/>
  <path d="M0,760 C200,690 360,720 520,700 C700,680 860,640 1024,700 L1024,1024 L0,1024 Z" fill="{HILL_FRONT}"/>"""


def foreground_layers():
    return f"""
  <polygon points="{road_polygon()}" fill="url(#road)"/>
  <circle cx="512" cy="300" r="190" fill="url(#halo)"/>
  <path d="{star_path(512, 300, 118, 26)}" fill="{GOLD_LIGHT}"/>
  <path d="{star_path(512, 300, 60, 14)}" fill="#FFFFFF" transform="rotate(45 512 300)" opacity="0.9"/>"""


def svg(body, w=1024, h=1024):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{DEFS}{body}</svg>'


def page(inner, w, h, transparent=False):
    bg = "transparent" if transparent else "#14243A"
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
html,body{{margin:0;padding:0;width:{w}px;height:{h}px;overflow:hidden;background:{bg}}}
svg{{display:block}}</style></head><body>{inner}</body></html>"""


# 1) Full icon (Play Store 512 + launcher source 1024).
full = svg(background_layers() + foreground_layers())
(OUT / "icon.html").write_text(page(full, 1024, 1024), encoding="utf-8")

# 2) Adaptive icon layers. Android crops to the centre 72/108 of the canvas,
#    so the foreground art is shrunk into that safe zone.
(OUT / "icon_bg.html").write_text(page(svg(background_layers()), 1024, 1024), encoding="utf-8")
fg = svg(f'<g transform="translate(512 512) scale(0.62) translate(-512 -540)">{foreground_layers()}</g>')
(OUT / "icon_fg.html").write_text(page(fg, 1024, 1024, transparent=True), encoding="utf-8")

# 3) Feature graphic 1024x500: title on the left, the scene on the right.
scene = (f'<clipPath id="sceneClip"><rect x="560" y="0" width="464" height="500"/></clipPath>'
         f'<g clip-path="url(#sceneClip)"><g transform="translate(560 -40) scale(0.56)">'
         f'{background_layers()}{foreground_layers()}</g></g>')
feature_svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="500" viewBox="0 0 1024 500">{DEFS}
  <defs>
    <linearGradient id="fade" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="{NIGHT_TOP}"/>
      <stop offset="1" stop-color="{NIGHT_TOP}" stop-opacity="0"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="500" fill="{NIGHT_TOP}"/>
  {scene}
  <rect x="545" width="240" height="500" fill="url(#fade)"/>
  <text x="64" y="205" font-family="Georgia, 'Times New Roman', serif" font-size="74" font-weight="700" fill="#FFFFFF">Pilgrim's Path</text>
  <text x="66" y="262" font-family="Georgia, serif" font-size="27" fill="{GOLD_LIGHT}">A daily Bible verse puzzle</text>
  <text x="66" y="300" font-family="Georgia, serif" font-size="27" fill="{GOLD_LIGHT}">&amp; a journey from Genesis to Revelation</text>
  <rect x="66" y="340" width="120" height="4" rx="2" fill="{GOLD}"/>
</svg>"""
(OUT / "feature.html").write_text(page(feature_svg, 1024, 500), encoding="utf-8")

print("Wrote", ", ".join(p.name for p in OUT.iterdir()))

# ---- Render to PNG with headless Chrome ------------------------------------
import shutil
import subprocess

CHROME = next(
    (p for p in [
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        shutil.which("chrome") or "", shutil.which("google-chrome") or "",
    ] if p and Path(p).exists()),
    None,
)


def render(name, w, h, transparent=False):
    src = (OUT / f"{name}.html").resolve().as_uri()
    dst = (OUT / f"{name}.png").resolve()
    args = [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--disable-lcd-text",
            f"--window-size={w},{h}", f"--screenshot={dst}", src]
    if transparent:
        args.insert(1, "--default-background-color=00000000")
    subprocess.run(args, check=True, capture_output=True, timeout=60)
    print("Rendered", dst.name)


if CHROME:
    render("icon", 1024, 1024)
    render("icon_bg", 1024, 1024)
    render("icon_fg", 1024, 1024, transparent=True)
    render("feature", 1024, 500)
else:
    print("Chrome/Edge not found: open the HTML files in design/out and screenshot them.")
