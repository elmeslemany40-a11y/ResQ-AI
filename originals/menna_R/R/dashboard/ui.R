APP_CSS <- "
:root {
  --bg:#F6EFE5; --card:#FFFFFF; --text:#0E3655; --muted:#5E6E7E; --line:#E6DCCD;
  --stripe:#FBF6EE; --brand:#0E3655; --accent:#FE7522; --cream:#E8D5BF;
  --shadow:0 2px 12px rgba(14,54,85,.10); --shadow-lg:0 10px 26px rgba(14,54,85,.18);
}
[data-bs-theme=dark] {
  --bg:#07192A; --card:#0E3655; --text:#F1E4D2; --muted:#A9BBCB; --line:#1E4C72;
  --stripe:#0B2E4A; --shadow:0 2px 12px rgba(0,0,0,.35); --shadow-lg:0 10px 26px rgba(0,0,0,.5);
}
body { background:var(--bg); color:var(--text); font-family:Helvetica,'Helvetica Neue',Arial,sans-serif;
       transition:background .4s, color .4s; }
h1,h2,h3,h4,h5,.kpi-value,.tile-value,.chip-value,.dial-label {
  font-family:'Sitka Heading','Sitka Text',Georgia,'Times New Roman',serif; }

/* Navigation */
nav.navbar.navbar { background:linear-gradient(90deg,#0E3655,#0A2840) !important;
                    border-bottom:4px solid var(--accent); }
nav.navbar .navbar-brand { color:#fff !important; font-weight:800; letter-spacing:.5px;
                           font-family:'Sitka Heading',Georgia,serif; }
nav.navbar .nav-link { color:#E8D5BF !important; font-weight:600; border-radius:20px;
                       padding:6px 14px !important; margin:0 2px; transition:all .25s; }
nav.navbar .nav-link:hover { color:#fff !important; background:rgba(255,255,255,.12);
                             transform:translateY(-1px); }
nav.navbar .nav-link.active { color:#fff !important; background:var(--accent) !important;
                              box-shadow:0 4px 12px rgba(254,117,34,.45); }
.navbar-toggler { background:#fff; }
bslib-input-dark-mode .btn, .bslib-input-dark-mode .btn { color:#E8D5BF !important; }

/* Navigation fit */
nav.navbar .nav-link { font-size:.92rem; padding:6px 10px !important; }
nav.navbar .navbar-nav { flex-wrap:nowrap; align-items:center; }
nav.navbar .nav-item { display:flex; align-items:center; }
nav.navbar .form-group, nav.navbar .shiny-input-container { margin:0 !important; width:auto !important; }
nav.navbar bslib-input-dark-mode { margin-left:8px; }

/* Loading screen */
#splash { position:fixed; inset:0; z-index:99999; display:flex; flex-direction:column;
          align-items:center; justify-content:center; color:#E8D5BF; text-align:center;
          background:radial-gradient(circle at 50% 38%,#14507d 0%,#0E3655 38%,#07192A 80%);
          transition:opacity .9s ease, visibility .9s ease; }
#splash.hide { opacity:0; visibility:hidden; }
.radar { position:relative; width:210px; height:210px; border-radius:50%;
         border:2px solid rgba(232,213,191,.4);
         background:repeating-radial-gradient(circle,transparent 0 33px,rgba(232,213,191,.16) 34px 35px); }
.radar::before { content:''; position:absolute; inset:0; border-radius:50%;
                 background:conic-gradient(from 0deg,rgba(254,117,34,.65),rgba(254,117,34,0) 75deg,transparent 75deg);
                 animation:spin 2.6s linear infinite; }
.radar::after { content:''; position:absolute; inset:-14px; border-radius:50%;
                border:2px solid rgba(254,117,34,.55); animation:ring 2.6s ease-out infinite; }
@keyframes spin { to { transform:rotate(360deg); } }
@keyframes ring { from { transform:scale(.9); opacity:.9; } to { transform:scale(1.35); opacity:0; } }
.radar .cross { position:absolute; left:50%; top:50%; width:46px; height:46px; margin:-23px 0 0 -23px;
                animation:heart 1.3s ease-in-out infinite; }
.radar .cross::before, .radar .cross::after { content:''; position:absolute; background:#FE7522; border-radius:4px; }
.radar .cross::before { left:17px; top:0; width:12px; height:46px; }
.radar .cross::after { left:0; top:17px; width:46px; height:12px; }
@keyframes heart { 0%,100% { transform:scale(1); } 15% { transform:scale(1.22); } 30% { transform:scale(1); } 45% { transform:scale(1.14); } }
.blip { position:absolute; width:11px; height:11px; border-radius:50%; background:#E8D5BF;
        box-shadow:0 0 10px #FE7522; animation:blip 2.6s ease-in-out infinite; }
@keyframes blip { 0%,100% { opacity:.15; transform:scale(.6); } 50% { opacity:1; transform:scale(1.2); } }
.splash-ecg { width:300px; height:50px; margin-top:26px; }
.splash-ecg path { fill:none; stroke:#FE7522; stroke-width:2.5; stroke-linejoin:round;
                   stroke-dasharray:240 700; animation:run 1.8s linear infinite; }
@keyframes run { from { stroke-dashoffset:240; } to { stroke-dashoffset:-700; } }
#splash h2 { margin:14px 0 4px; font-size:34px; letter-spacing:1px; }
#splash p { margin:0 0 18px; color:#A9BBCB; font-size:14px; }
.splash-bar { width:240px; height:5px; background:rgba(232,213,191,.2); border-radius:4px; overflow:hidden; }
.splash-bar div { height:100%; width:40%; background:linear-gradient(90deg,#FE7522,#F2B01E);
                  border-radius:4px; animation:load 1.5s ease-in-out infinite; }
@keyframes load { from { transform:translateX(-100%); } to { transform:translateX(260%); } }

/* Page transition */
.tab-pane.active { animation:pageIn .55s cubic-bezier(.2,.7,.2,1) both; }
@keyframes pageIn { from { opacity:0; transform:translateY(14px); } to { opacity:1; transform:none; } }
@keyframes rise { from { opacity:0; transform:translateY(18px) scale(.98); } to { opacity:1; transform:none; } }
.kpi,.tile,.finding,.card { animation:rise .6s cubic-bezier(.2,.7,.2,1) both; animation-delay:calc(var(--i,0) * 70ms); }

/* Hero */
.hero { background:linear-gradient(125deg,#0E3655 0%,#0E3655 40%,#B8531C 100%); background-size:200% 200%;
        animation:drift 14s ease-in-out infinite alternate; color:#fff; border-radius:18px;
        padding:30px 36px; margin-bottom:20px; display:flex; justify-content:space-between;
        align-items:center; flex-wrap:wrap; gap:18px; box-shadow:var(--shadow-lg);
        position:relative; overflow:hidden; }
@keyframes drift { from { background-position:0% 50%; } to { background-position:100% 50%; } }
.hero > * { position:relative; z-index:1; }
.hero::after { content:''; position:absolute; right:-80px; top:-90px; width:260px; height:260px;
               border-radius:50%; border:34px solid rgba(254,117,34,.20); z-index:0; }
.ecg { position:absolute !important; left:0; bottom:8px; width:100%; height:70px; z-index:0 !important;
       opacity:.6; }
.ecg path { fill:none; stroke:#FE7522; stroke-width:2.5; stroke-linejoin:round;
            stroke-dasharray:260 1000; animation:beat 4s linear infinite; }
@keyframes beat { from { stroke-dashoffset:260; } to { stroke-dashoffset:-1000; } }
.hero-eyebrow { color:#0E3655; font-weight:800; letter-spacing:3px; font-size:12px;
                background:#E8D5BF; display:inline-block; padding:2px 12px; border-radius:20px; }
.hero h1 { font-size:32px; font-weight:700; margin:12px 0 6px; }
.hero p { margin:0; color:#E8D5BF; }
.hero-next { display:flex; align-items:center; gap:18px; background:rgba(255,255,255,.08);
             border:1px solid rgba(232,213,191,.3); border-radius:16px; padding:12px 22px;
             backdrop-filter:blur(4px); }
.chip-label { font-size:12px; text-transform:uppercase; letter-spacing:1px; color:#E8D5BF; }
.chip-value { font-size:30px; font-weight:700; }
.live-dot { display:inline-block; width:8px; height:8px; border-radius:50%; background:#FE7522;
            margin-right:6px; animation:pulse 1.6s ease-out infinite; }
@keyframes pulse { 0% { box-shadow:0 0 0 0 rgba(254,117,34,.7); } 100% { box-shadow:0 0 0 12px rgba(254,117,34,0); } }

/* Shift dial */
.dial { position:relative; width:130px; height:130px; }
.dial svg { width:100%; height:100%; }
.dial-arc { fill:none; stroke-width:12; opacity:.32; transition:opacity .4s; }
.dial-arc.active { opacity:1; animation:glow 2.4s ease-in-out infinite; }
@keyframes glow { 50% { filter:drop-shadow(0 0 7px rgba(254,117,34,.9)); } }
.dial-hand { transform-origin:70px 70px; transform:rotate(var(--angle)); animation:sweep 1.6s cubic-bezier(.2,.8,.2,1) both; }
@keyframes sweep { from { transform:rotate(0deg); } to { transform:rotate(var(--angle)); } }
.dial-hand line { stroke:#E8D5BF; stroke-width:2.5; stroke-linecap:round; }
.dial-pin { fill:#E8D5BF; }
.dial-label { position:absolute; inset:0; display:flex; flex-direction:column; align-items:center;
              justify-content:center; font-size:0; pointer-events:none; }
.dial-label span { display:none; }

/* Section headings and cards */
.section { color:var(--text); font-weight:700; margin:28px 0 14px; padding-left:12px;
           border-left:5px solid var(--accent); font-size:20px; }
.card { background:var(--card); color:var(--text); border:none; border-radius:16px;
        box-shadow:var(--shadow); margin-bottom:16px; transition:box-shadow .3s, transform .3s, background .4s; }
.card:hover { box-shadow:var(--shadow-lg); transform:translateY(-2px); }
.card-header { background:transparent; font-weight:700; color:var(--text); border-bottom:0;
               border-radius:16px 16px 0 0 !important; font-family:'Sitka Heading',Georgia,serif; }
.card-header::before { content:''; display:inline-block; width:8px; height:8px; border-radius:50%;
                       background:var(--accent); margin-right:8px; }

.card-header:has(.nav)::before { display:none; }
.card .card-body, .card .tab-content, .card .tab-pane { overflow:visible !important; }

/* KPI cards */
.kpi { background:var(--card); border-radius:16px; padding:16px 18px; position:relative;
       box-shadow:var(--shadow); margin-bottom:12px; overflow:hidden;
       border-bottom:4px solid var(--accent); transition:transform .3s, box-shadow .3s, background .4s; }
.kpi:hover { transform:translateY(-4px); box-shadow:var(--shadow-lg); }
.kpi-icon { position:absolute; right:14px; top:14px; width:40px; height:40px; border-radius:12px;
            background:var(--accent); color:#fff; display:flex; align-items:center;
            justify-content:center; font-size:17px; transition:transform .4s; }
.kpi:hover .kpi-icon { transform:rotate(-10deg) scale(1.1); }
.kpi-title { font-size:12px; text-transform:uppercase; letter-spacing:.8px; color:var(--muted); }
.kpi-value { font-size:28px; font-weight:700; color:var(--text); margin-top:2px; }
.kpi-note { font-size:12px; color:var(--muted); }

/* Risk tiles */
.tiles { display:grid; grid-template-columns:repeat(auto-fill,minmax(210px,1fr)); gap:14px; }
.tile { background:var(--card); border-radius:16px; padding:14px 16px; border-left:6px solid var(--accent);
        box-shadow:var(--shadow); transition:transform .3s, box-shadow .3s, background .4s;
        background-image:linear-gradient(135deg,transparent 55%,color-mix(in srgb,var(--accent) 16%,transparent)); }
.tile:hover { transform:translateY(-4px) scale(1.01); box-shadow:var(--shadow-lg); }
.tile-head { display:flex; justify-content:space-between; align-items:center; }
.tile-area { font-weight:700; color:var(--text); }
.badge-risk { background:var(--accent); color:#fff; font-size:11px; font-weight:700;
              padding:2px 10px; border-radius:20px; }
.tile-value { font-size:32px; font-weight:700; color:var(--text); }
.tile-unit { font-size:13px; font-weight:500; color:var(--muted); font-family:Helvetica,Arial,sans-serif; }
.tile-meta,.tile-prob { font-size:12px; color:var(--muted); }
.tile-bar { height:7px; background:var(--line); border-radius:4px; margin:8px 0 4px; overflow:hidden; }
.tile-bar div { height:100%; background:var(--accent); border-radius:4px; transform-origin:left;
                animation:grow 1.2s cubic-bezier(.2,.8,.2,1) .3s both; }
@keyframes grow { from { transform:scaleX(0); } to { transform:scaleX(1); } }

/* Findings */
.findings { display:grid; grid-template-columns:repeat(auto-fill,minmax(300px,1fr)); gap:14px; }
.finding { background:var(--card); border-radius:14px; padding:14px 16px; border-top:4px solid var(--accent);
           box-shadow:var(--shadow); font-size:14px; transition:transform .3s, background .4s; }
.finding:hover { transform:translateY(-3px); }
.finding-title { font-weight:700; color:var(--text); margin-bottom:4px;
                 font-family:'Sitka Heading',Georgia,serif; }

/* Controls and tables */
.btn-run { background:var(--accent); border:none; color:#fff; font-weight:700; width:100%;
           border-radius:10px; padding:10px; transition:all .25s; }
.btn-run:hover { background:#e0600f; color:#fff; transform:translateY(-2px);
                 box-shadow:0 6px 16px rgba(254,117,34,.4); }
.progress { height:12px; border-radius:8px; background:var(--line); }
.progress-bar { background:linear-gradient(90deg,#FE7522,#F2B01E) !important;
                background-size:40px 40px; animation:stripes 1s linear infinite; transition:width .6s; }
@keyframes stripes { from { background-position:0 0; } to { background-position:40px 0; } }
.downloads .btn { margin:0 8px 8px 0; }
pre.log { background:#07192A; color:#E8D5BF; max-height:220px; overflow:auto; font-size:12px; }
table.dataTable, .dataTables_wrapper { color:var(--text) !important; }
table.dataTable tbody tr { background:transparent !important; color:var(--text) !important; }
table.dataTable tbody td, table.dataTable thead th, table.dataTable thead { background:transparent !important; }
table.dataTable.stripe tbody tr.odd td, table.dataTable.stripe tbody tr.odd { background:var(--stripe) !important; }
.bslib-sidebar-layout > .sidebar { background:var(--card) !important; color:var(--text) !important; }
.bslib-sidebar-layout > .sidebar .form-control, .bslib-sidebar-layout > .sidebar .input-group-text { color:var(--text); }
table.dataTable.hover tbody tr:hover { background:rgba(254,117,34,.14) !important; }
table.dataTable thead th { border-bottom:2px solid var(--accent) !important; color:var(--text); }
table.dataTable.no-footer { border-bottom:1px solid var(--line); }
.dataTables_wrapper .dataTables_paginate .paginate_button { color:var(--text) !important; }
.nav-tabs .nav-link { color:var(--muted); }
.nav-tabs .nav-link.active { color:var(--text); background:transparent; border-bottom:3px solid var(--accent); }
.form-label,.control-label,label { color:var(--text); }
.irs--shiny .irs-bar, .irs--shiny .irs-handle { background:var(--accent); border-color:var(--accent); }
.irs--shiny .irs-from,.irs--shiny .irs-to,.irs--shiny .irs-single { background:var(--accent); }
.js-plotly-plot { transition:opacity .4s; }
@media (prefers-reduced-motion:reduce) { *,*::before,*::after { animation:none !important; transition:none !important; } }
"

SPLASH <- tags$div(id = "splash",
  tags$div(class = "radar",
           tags$span(class = "blip", style = "left:58%;top:16%;animation-delay:.2s"),
           tags$span(class = "blip", style = "left:20%;top:30%;animation-delay:.8s"),
           tags$span(class = "blip", style = "left:76%;top:56%;animation-delay:1.3s"),
           tags$span(class = "blip", style = "left:34%;top:72%;animation-delay:1.8s"),
           tags$span(class = "blip", style = "left:12%;top:58%;animation-delay:2.2s"),
           tags$span(class = "cross")),
  tags$svg(class = "splash-ecg", viewBox = "0 0 300 50",
           tags$path(d = "M0 25 H70 L80 25 L90 6 L102 44 L112 25 H170 L180 25 L190 10 L200 40 L208 25 H300")),
  tags$h2("ResQ AI"),
  tags$p("Emergency demand forecasting and risk analysis"),
  tags$div(class = "splash-bar", tags$div()))

APP_JS <- "
// Loading screen stays at least 2.6 s, then fades once the app has rendered
(function () {
  var started = Date.now(), closed = false;
  function close() {
    if (closed) return;
    closed = true;
    var wait = Math.max(0, 2600 - (Date.now() - started));
    setTimeout(function () {
      var s = document.getElementById('splash');
      if (!s) return;
      s.classList.add('hide');
      setTimeout(function () { s.remove(); }, 1000);
    }, wait);
  }
  $(document).one('shiny:idle', close);
  setTimeout(close, 15000);
})();

// Re-colour Plotly text and grid lines when the theme changes or a plot renders
(function () {
  var themes = { light: { font: '#0E3655', grid: 'rgba(14,54,85,.12)' },
                 dark:  { font: '#F1E4D2', grid: 'rgba(241,228,210,.14)' } };
  function mode() { return document.documentElement.getAttribute('data-bs-theme') || 'light'; }
  function paint() {
    var t = themes[mode()];
    document.querySelectorAll('.js-plotly-plot').forEach(function (el) {
      try { Plotly.relayout(el, { 'font.color': t.font, 'xaxis.gridcolor': t.grid,
                                  'yaxis.gridcolor': t.grid, 'legend.font.color': t.font }); }
      catch (e) {}
    });
  }
  new MutationObserver(paint).observe(document.documentElement,
    { attributes: true, attributeFilter: ['data-bs-theme'] });

  // Stagger entrance of cards and count KPI numbers up from zero
  function decorate() {
    document.querySelectorAll('.tiles, .findings, .bslib-grid, .tab-pane.active').forEach(function (box) {
      Array.prototype.forEach.call(box.children, function (el, i) {
        if (!el.style.getPropertyValue('--i')) el.style.setProperty('--i', i);
      });
    });
    document.querySelectorAll('.kpi-value[data-count]').forEach(function (el) {
      if (el.dataset.done) return;
      el.dataset.done = '1';
      var target = parseFloat(el.dataset.count), d = parseInt(el.dataset.decimals || '0'),
          suffix = el.dataset.suffix || '', start = null;
      if (isNaN(target)) return;
      function step(ts) {
        if (!start) start = ts;
        var p = Math.min((ts - start) / 1100, 1), e = 1 - Math.pow(1 - p, 3);
        el.textContent = (target * e).toLocaleString('en-US',
          { minimumFractionDigits: d, maximumFractionDigits: d }) + suffix;
        if (p < 1) requestAnimationFrame(step);
      }
      requestAnimationFrame(step);
    });
  }
  var timer;
  function later() { clearTimeout(timer); timer = setTimeout(function () { paint(); decorate(); }, 350); }
  $(document).on('shiny:value shiny:idle', later);
  $(document).on('shown.bs.tab', later);
})();
"

ui <- page_navbar(
  title = "ResQ AI",
  window_title = "ResQ AI | Emergency Demand Analytics",
  theme = bs_theme(version = 5, primary = COL$navy, danger = COL$danger),
  fillable = FALSE,
  header = tagList(tags$head(tags$style(HTML(APP_CSS)), tags$script(HTML(APP_JS))), SPLASH),
  overview_ui(), data_ui(), exploration_ui(), map_ui(), probability_ui(), clustering_ui(),
  knn_ui(), forecasting_ui(), risk_ui(),
  nav_spacer(),
  nav_item(conditionalPanel("output.several",
                            selectInput("results", NULL, choices = NULL, width = "210px"))),
  nav_item(input_dark_mode(id = "mode", mode = "light")))
