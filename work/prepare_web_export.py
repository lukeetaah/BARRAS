"""Give Godot's exported Web loader BARRAS's offline club identity."""

from __future__ import annotations

import re
import sys
from pathlib import Path


LOADER = '''\t\t<div id="status" aria-live="polite" aria-label="Llegada a Barracas">
\t\t\t<div class="arrival-scene" aria-hidden="true">
\t\t\t\t<div class="arrival-sky"></div><div class="arrival-blocks"></div>
\t\t\t\t<div class="arrival-street"></div><div class="arrival-lamp"></div>
\t\t\t\t<div class="arrival-windshield"></div><div class="arrival-dashboard"></div>
\t\t\t</div>
\t\t\t<div class="arrival-caption">
\t\t\t\t<p id="status-loading-label">Barracas, invierno<span>La radio se apaga. Queda el ruido del tren.</span></p>
\t\t\t\t<div class="arrival-progress"><progress id="status-progress" max="100" value="0"></progress><span id="loader-percent" aria-label="Progreso"> </span></div>
\t\t\t\t<div id="loader-detail">23:40　·　ESTACIÓN HIPÓLITO YRIGOYEN</div>
\t\t\t\t<div id="status-notice"></div>
\t\t\t</div>
\t\t</div>
'''

STYLE = '''
html,body,#canvas{width:100%;height:100%;margin:0;padding:0;background:#111411}
#status{position:fixed;inset:0;overflow:hidden;visibility:visible;background:#111411;color:#eee9dc;z-index:5;font-family:Georgia,'Times New Roman',serif}
.arrival-scene{position:absolute;inset:0;overflow:hidden;background:linear-gradient(180deg,#242d30 0%,#51524a 44%,#353b37 64%,#171d1b 100%)}
.arrival-sky{position:absolute;inset:0;background:radial-gradient(ellipse at 71% 35%,#d0b57a3d 0%,#b79c6920 12%,transparent 36%),linear-gradient(180deg,transparent 53%,#151b19 100%)}
.arrival-blocks{position:absolute;left:-4%;right:-4%;top:34%;height:34%;background:linear-gradient(90deg,#222827 0 9%,#565149 9% 14%,#302f2b 14% 25%,#4a4942 25% 33%,#252a27 33% 45%,#5b5549 45% 51%,#272b28 51% 67%,#504b40 67% 73%,#292d2a 73% 89%,#4e4b43 89%);clip-path:polygon(0 15%,7% 15%,7% 0,14% 0,14% 19%,21% 19%,21% 4%,30% 4%,30% 22%,38% 22%,38% 0,48% 0,48% 17%,60% 17%,60% 8%,69% 8%,69% 21%,80% 21%,80% 0,89% 0,89% 15%,100% 15%,100% 100%,0 100%);opacity:.85}
.arrival-blocks:after{content:"";position:absolute;inset:26% 0 10%;background:repeating-linear-gradient(90deg,transparent 0 5.8%,#b2a27c16 6% 6.5%,transparent 6.8% 11.5%);}
.arrival-street{position:absolute;left:-8%;right:-8%;bottom:-17%;height:50%;background:linear-gradient(174deg,#343934 0%,#242a27 44%,#171c1a 100%);clip-path:polygon(34% 0,66% 0,100% 100%,0 100%)}
.arrival-street:after{content:"";position:absolute;left:49.6%;top:0;bottom:0;width:1px;background:linear-gradient(180deg,#d1c49a44,transparent 76%);transform:perspective(300px) rotateX(35deg)}
.arrival-lamp{position:absolute;right:24%;top:18%;height:37%;width:2px;background:#252723;transform:rotate(-1deg);transform-origin:top}.arrival-lamp:before{content:"";position:absolute;left:-4px;top:-3px;width:10px;height:5px;background:#e2c78d;box-shadow:0 0 28px 13px #d3b47542}
.arrival-windshield{position:absolute;inset:-3%;border:clamp(16px,4vw,56px) solid #101513;border-bottom-width:clamp(48px,12vh,125px);border-radius:0 0 48% 48%/0 0 13% 13%;box-shadow:inset 0 0 24px #0b0d0c66,0 10px 42px #0005;pointer-events:none}
.arrival-dashboard{position:absolute;left:0;right:0;bottom:-12%;height:25%;background:linear-gradient(180deg,#171a18,#0c100e);clip-path:polygon(0 25%,38% 0,68% 0,100% 30%,100% 100%,0 100%)}
.arrival-caption{position:absolute;left:clamp(26px,7vw,96px);bottom:clamp(28px,8vh,88px);width:min(470px,78vw);text-shadow:0 2px 18px #000}
#status-loading-label{font-size:clamp(17px,2.1vw,24px);font-weight:400;letter-spacing:.02em;margin:0 0 14px}#status-loading-label span{display:block;margin-top:7px;color:#d0c9b8;font-family:Arial,sans-serif;font-size:clamp(11px,1.2vw,14px);font-weight:400;letter-spacing:.015em}
.arrival-progress{display:flex;align-items:center;gap:12px;max-width:340px}#status-progress{position:static;display:block;width:100%;height:2px;margin:0;border:0;background:#d6d0be30}#status-progress::-webkit-progress-bar{background:#d6d0be30}#status-progress::-webkit-progress-value{background:#c8b78e}#status-progress::-moz-progress-bar{background:#c8b78e}#loader-percent{min-width:20px;color:#c8b78e;font:10px Arial,sans-serif}
#loader-detail{margin-top:11px;color:#c0b9a8a8;font:9px Arial,sans-serif;letter-spacing:.13em}#status-notice{display:none;margin-top:14px;padding:12px;color:#f0d9cf;background:#342c29dd;border:1px solid #796055;border-radius:3px;white-space:pre-wrap;font:12px/1.45 Arial,sans-serif}
@media(max-width:600px){.arrival-blocks{top:32%;height:35%}.arrival-lamp{right:18%;top:14%}.arrival-caption{bottom:clamp(30px,9vh,74px);width:84vw}.arrival-windshield{border-bottom-width:clamp(54px,14vh,100px)}}
@media(prefers-reduced-motion:reduce){*{scroll-behavior:auto!important}}
'''

CONTEXT_MENU_GUARD = '''
		<script>
			document.addEventListener('contextmenu', (event) => event.preventDefault(), { capture: true });
		</script>
'''


def prepare(path: Path) -> None:
    html = path.read_text(encoding="utf-8")
    html = html.replace('<html lang="en">', '<html lang="es-AR">', 1)
    html = html.replace("<title>BARRAS</title>", "<title>Barracas, invierno</title>", 1)
    already_prepared = 'id="status" aria-live="polite" aria-label="Llegada a Barracas"' in html
    if not already_prepared:
        html, count = re.subn(r"\s*<div id=\"status\">.*?</div>\s*(?=\n\t\t<script src=\"index\.js\">)", "\n" + LOADER, html, count=1, flags=re.S)
        if count != 1:
            raise RuntimeError("Godot export did not contain its expected status loader")
    if "arrival-scene" not in html:
        html = html.replace("\t\t</style>", STYLE + "\n\t\t</style>", 1)
    if "addEventListener('contextmenu'" not in html:
        html = html.replace('\t\t<script src="index.js"></script>', CONTEXT_MENU_GUARD + '\t\t<script src="index.js"></script>', 1)
    if "const loaderPercent" not in html:
        html = html.replace("const statusNotice = document.getElementById('status-notice');", "const statusNotice = document.getElementById('status-notice');\n\tconst loaderPercent = document.getElementById('loader-percent');\n\tconst loaderDetail = document.getElementById('loader-detail');", 1)
    html = html.replace("statusProgress.value = current / total * 100;\n\t\t\t\t\tstatusProgress.max = 100;\n\t\t\t\t\tloaderPercent.textContent = Math.floor(current / total * 100) + '%';\n\t\t\t\t\tloaderDetail.textContent = 'DESCARGA LOCAL　·　PREPARANDO EL PARTIDO';", "const downloadRatio = Math.min(current / total, 1);\n\t\t\t\t\tconst downloadProgress = Math.floor(downloadRatio * 96);\n\t\t\t\t\tstatusProgress.value = downloadProgress;\n\t\t\t\t\tstatusProgress.max = 100;\n\t\t\t\t\tloaderPercent.textContent = downloadProgress + '%';\n\t\t\t\t\tloaderDetail.textContent = downloadRatio >= 1 ? 'DESCARGA COMPLETA　·　INICIANDO EL MOTOR' : 'DESCARGA LOCAL　·　PREPARANDO EL PARTIDO';", 1)
    if "loaderPercent.textContent = '…'" not in html:
        html = html.replace("statusProgress.removeAttribute('value');\n\t\t\t\t\tstatusProgress.removeAttribute('max');", "statusProgress.removeAttribute('value');\n\t\t\t\t\tstatusProgress.removeAttribute('max');\n\t\t\t\t\tloaderPercent.textContent = '…';\n\t\t\t\t\tloaderDetail.textContent = 'INICIANDO EL MOTOR DEL PARTIDO';", 1)
    if "loaderPercent.textContent" not in html or "index.wasm" not in html:
        raise RuntimeError("Custom loader progress wiring is missing")
    if "arrival-windshield" not in html or "loader-ball" in html or "loader-field" in html:
        raise RuntimeError("The Web opening should suggest arrival, not a football loading screen")
    if "addEventListener('contextmenu'" not in html or "event.preventDefault()" not in html:
        raise RuntimeError("Web canvas context-menu suppression is missing")
    path.write_text(html, encoding="utf-8", newline="")


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("outputs/web/index.html")
    prepare(target)
    print(f"BARRAS web loader prepared: {target}")
