from pathlib import Path
import base64,json
R=Path(__file__).resolve().parents[1];F=R/'frontend';h=(F/'index.html').read_text()
for s in ['style.css','intro.css','studio.css']:h=h.replace(f'<link rel="stylesheet" href="{s}">','<style>'+ (F/s).read_text()+'</style>')
assets={s:'data:application/octet-stream;base64,'+base64.b64encode((F/s).read_bytes()).decode() for s in ['network/ResQ_AI_Network.pkt','network/FIXES.md']}
h=h.replace('<script src="data.js"></script>','<script>const EMBEDDED_ASSETS='+json.dumps(assets)+'</script><script src="data.js"></script>')
for s in ['data.js','competition.js','vendor/vue.global.js','network-data.js','studio.js','app.js','intro.js']:h=h.replace(f'<script src="{s}"></script>','<script>'+ (F/s).read_text().replace('</script>','<\\/script>')+'</script>')
(R/'ResQ_AI_V6.html').write_text(h)
