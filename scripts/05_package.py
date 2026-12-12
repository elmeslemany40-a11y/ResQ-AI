from pathlib import Path
import base64,re
R=Path(__file__).resolve().parents[1];F=R/'frontend'; h=(F/'index.html').read_text()
for s in ['style.css','intro.css']:
 h=h.replace(f'<link rel="stylesheet" href="{s}">','<style>'+ (F/s).read_text()+'</style>')
for s in ['data.js','competition.js','app.js','intro.js']:
 h=h.replace(f'<script src="{s}"></script>','<script>'+ (F/s).read_text().replace('</script>','<\\/script>')+'</script>')
for f in ['yrm_logo.png','yrm_reveal.gif']:
 h=h.replace('assets/'+f,'data:image/'+('png' if f.endswith('png') else 'gif')+';base64,'+base64.b64encode((F/'assets'/f).read_bytes()).decode())
# The standalone file cannot include relative network kit downloads; direct the user to ZIP.
h=h.replace('network_kit/START_HERE.html','network_kit/START_HERE.html')
(R/'ResQ_AI_Competition.html').write_text(h)
