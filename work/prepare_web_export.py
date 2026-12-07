"""Give Godot's exported Web loader BARRAS's offline club identity."""

from __future__ import annotations

import re
import sys
from pathlib import Path


LOADER = '''\t\t<div id="status" aria-live="polite" aria-label="Carga de BARRAS">
\t\t\t<div class="loader-scene" aria-hidden="true">
\t\t\t\t<div class="loader-sky"></div><div class="loader-stands"></div>
\t\t\t\t<div class="loader-field"><i></i><b></b></div>
\t\t\t\t<div class="loader-lights">●　●　●　●　●　●</div>
\t\t\t\t<div class="loader-ball"></div>
\t\t\t</div>
\t\t\t<div class="loader-card">
\t\t\t\t<div class="loader-kicker">CLUB SOCIAL　·　BUENOS AIRES</div>
\t\t\t\t<div class="loader-mark">B<span>/</span></div>
\t\t\t\t<h1>EL CLUB<br>SE JUEGA ACÁ</h1>
\t\t\t\t<p id="status-loading-label">Armando la cancha<span>Preparando el partido para vos</span></p>
\t\t\t\t<div class="loader-progress"><progress id="status-progress" max="100" value="0"></progress><strong id="loader-percent">—</strong></div>
\t\t\t\t<div id="loader-detail">CANCHA　·　PLANTELES　·　PELOTA　·　SAQUE</div>
\t\t\t\t<div id="status-notice"></div>
\t\t\t</div>
\t\t</div>
'''

STYLE = '''
html,body,#canvas{width:100%;height:100%;margin:0;padding:0;background:#09131b}
#status{position:fixed;inset:0;display:grid;place-items:center;overflow:hidden;visibility:visible;background:#09131b;color:#f3eddf;z-index:5;font-family:Arial,Helvetica,sans-serif}
.loader-scene{position:absolute;inset:0;overflow:hidden;background:linear-gradient(180deg,#101e2a 0%,#263c43 48%,#101c20 72%,#080e12 100%)}
.loader-sky{position:absolute;width:55vw;height:55vw;max-height:80vh;max-width:80vh;right:9%;top:-18%;border-radius:50%;background:radial-gradient(circle,#f2c77c20 0,#d6aa5c12 36%,transparent 70%)}
.loader-stands{position:absolute;left:-8%;right:-8%;top:37%;height:34%;transform:perspective(500px) rotateX(-12deg);background:repeating-linear-gradient(180deg,#31403d 0 18px,#8b765533 19px 21px,#263631 22px 39px);clip-path:polygon(0 0,100% 0,100% 100%,0 100%)}
.loader-field{position:absolute;left:19%;right:19%;top:54%;bottom:-30%;transform:perspective(420px) rotateX(37deg);transform-origin:top center;background:repeating-linear-gradient(90deg,#28523e 0 12.5%,#315c44 12.5% 25%);border:2px solid #e8dfc3aa;box-shadow:0 -28px 75px #8bd09d18}
.loader-field:before{content:"";position:absolute;inset:0 0 50%;border-bottom:2px solid #e8dfc355}.loader-field i{position:absolute;width:18%;aspect-ratio:1;border:2px solid #e8dfc355;border-radius:50%;left:41%;top:39%}.loader-field b{position:absolute;width:2px;left:50%;top:0;bottom:0;background:#e8dfc355}
.loader-lights{position:absolute;right:12%;top:16%;color:#f6dba1;font-size:clamp(13px,2vw,26px);letter-spacing:.5vw;text-shadow:0 0 24px #f2d797}
.loader-ball{position:absolute;left:67%;top:62%;width:clamp(18px,2vw,30px);aspect-ratio:1;border-radius:50%;background:radial-gradient(circle at 35% 30%,#fff 0 20%,#ddd4bd 21% 56%,#252827 57% 62%,#e8e3d7 63%);box-shadow:0 22px 20px #050a0b88;animation:ball-bob 1.8s ease-in-out infinite}
@keyframes ball-bob{50%{transform:translateY(-9px)}}
.loader-card{position:relative;width:min(410px,calc(100vw - 42px));box-sizing:border-box;padding:29px 32px 25px;background:linear-gradient(145deg,#10212beF,#101b20f2);border:1px solid #d5aa5c88;border-radius:15px;box-shadow:0 24px 90px #0009;backdrop-filter:blur(12px)}
.loader-kicker{color:#e2bd78;font-size:10px;letter-spacing:.2em;font-weight:700}.loader-mark{position:absolute;right:30px;top:25px;font-family:Georgia,serif;font-weight:bold;font-size:26px;color:#eee3cb;border:1px solid #d5aa5c88;border-radius:50%;width:44px;height:44px;display:grid;place-items:center}.loader-mark span{color:#d5aa5c}
.loader-card h1{font-family:Georgia,'Times New Roman',serif;font-weight:600;letter-spacing:.025em;line-height:.98;font-size:clamp(32px,7vw,48px);margin:29px 0 25px}.loader-card h1 br{display:block}
#status-loading-label{font-size:14px;font-weight:700;letter-spacing:.045em;margin:0 0 17px}#status-loading-label span{display:block;margin-top:6px;color:#a9b7b0;font-size:12px;font-weight:400;letter-spacing:0}
.loader-progress{display:flex;align-items:center;gap:13px}#status-progress{position:static;display:block;width:100%;height:7px;left:auto;right:auto;bottom:auto;margin:0;border:0;border-radius:8px;overflow:hidden;background:#28383b}.loader-progress progress::-webkit-progress-bar{background:#28383b}.loader-progress progress::-webkit-progress-value{background:#d6aa5c;border-radius:8px}.loader-progress progress::-moz-progress-bar{background:#d6aa5c;border-radius:8px}.loader-progress strong{min-width:36px;text-align:right;color:#e2bd78;font-size:12px;font-variant-numeric:tabular-nums}
#loader-detail{margin-top:17px;color:#85968f;font-size:9px;letter-spacing:.15em}#status-notice{display:none;margin-top:18px;padding:12px;color:#f0d9cf;background:#512d2b;border:1px solid #945c53;border-radius:8px;white-space:pre-wrap;font-size:12px;line-height:1.45}
@media(max-width:600px){.loader-stands{top:29%;height:35%}.loader-field{left:4%;right:4%;top:53%}.loader-lights{right:7%;top:12%}.loader-card{padding:24px 24px 21px}.loader-mark{right:24px;top:20px}.loader-card h1{margin-top:28px}}
'''

CONTEXT_MENU_GUARD = '''
		<script>
			document.addEventListener('contextmenu', (event) => event.preventDefault(), { capture: true });
		</script>
'''


def prepare(path: Path) -> None:
    html = path.read_text(encoding="utf-8")
    html = html.replace('<html lang="en">', '<html lang="es-AR">', 1)
    html = html.replace("<title>BARRAS</title>", "<title>BARRAS — El club se juega acá</title>", 1)
    html, count = re.subn(r"\s*<div id=\"status\">.*?</div>\s*(?=\n\t\t<script src=\"index\.js\">)", "\n" + LOADER, html, count=1, flags=re.S)
    if count != 1:
        raise RuntimeError("Godot export did not contain its expected status loader")
    html = html.replace("\t\t</style>", STYLE + "\n\t\t</style>", 1)
    html = html.replace('\t\t<script src="index.js"></script>', CONTEXT_MENU_GUARD + '\t\t<script src="index.js"></script>', 1)
    html = html.replace("const statusNotice = document.getElementById('status-notice');", "const statusNotice = document.getElementById('status-notice');\n\tconst loaderPercent = document.getElementById('loader-percent');\n\tconst loaderDetail = document.getElementById('loader-detail');", 1)
    html = html.replace("statusProgress.value = current;\n\t\t\t\t\tstatusProgress.max = total;", "statusProgress.value = current / total * 100;\n\t\t\t\t\tstatusProgress.max = 100;\n\t\t\t\t\tloaderPercent.textContent = Math.floor(current / total * 100) + '%';\n\t\t\t\t\tloaderDetail.textContent = 'DESCARGA LOCAL　·　PREPARANDO EL PARTIDO';", 1)
    html = html.replace("statusProgress.removeAttribute('value');\n\t\t\t\t\tstatusProgress.removeAttribute('max');", "statusProgress.removeAttribute('value');\n\t\t\t\t\tstatusProgress.removeAttribute('max');\n\t\t\t\t\tloaderPercent.textContent = '…';\n\t\t\t\t\tloaderDetail.textContent = 'INICIANDO EL MOTOR DEL PARTIDO';", 1)
    if "loaderPercent.textContent" not in html or "index.wasm" not in html:
        raise RuntimeError("Custom loader progress wiring is missing")
    if "addEventListener('contextmenu'" not in html or "event.preventDefault()" not in html:
        raise RuntimeError("Web canvas context-menu suppression is missing")
    path.write_text(html, encoding="utf-8", newline="")


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("outputs/web/index.html")
    prepare(target)
    print(f"BARRAS web loader prepared: {target}")
