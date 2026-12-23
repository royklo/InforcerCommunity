function ConvertTo-InforcerComparisonPageHtml {
    <#
    .SYNOPSIS
        Renders the comparison page as one HTML file without external files (Private helper).
    .DESCRIPTION
        All text from policies travels as JSON and is written with textContent, so a policy name can never become markup.
    .PARAMETER Page
        Model from ConvertTo-InforcerComparisonPage.
    .PARAMETER Title
        Heading of the page.
    .PARAMETER Subtitle
        Line under the heading: what is compared.
    .PARAMETER SourceHeading
        Column heading of the source, such as 'Current baseline'.
    .PARAMETER DestinationHeading
        Column heading of the destination.
    .PARAMETER SourceLabel
        How a sentence names the source, such as 'the current baseline'.
    .PARAMETER DestinationLabel
        How a sentence names the destination.
    .PARAMETER Migration
        The reader moves from the source to the destination: also show what a change means and what to do.
    .PARAMETER Notes
        Sentences the reader must see first, such as what was left out.
    .OUTPUTS
        System.String
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]$Page, [Parameter(Mandatory)][string]$Title, [string]$Subtitle,
        [string]$SourceHeading = 'Source', [string]$DestinationHeading = 'Destination', [string]$SourceLabel = 'the source', [string]$DestinationLabel = 'the destination', [switch]$Migration, [string[]]$Notes = @()
    )
    $css = @'
:root { color-scheme: light dark;
  /* page, raised surface, hover and table head, lines */
  --bg: light-dark(#ffffff, #12152b); --card: light-dark(#f5f7fb, #1b1f3b); --soft: light-dark(#f5f7fb, #232849); --line: light-dark(#e3e6ef, #2e3459); --edge: light-dark(#e3e6ef, #3a4170);
  /* text: headings, body, secondary */
  --navy: light-dark(#14183a, #f1f3ff); --ink: light-dark(#2b2f4a, #ccd1ea); --muted: light-dark(#5d6280, #9ba3c9);
  /* meaning */
  --blue: light-dark(#0f6fc0, #7cb8ff); --fail: light-dark(#b91c1c, #ff9c94); --pass: light-dark(#15803d, #6fdca0); --source: light-dark(#0072b8, #6cc0ff); --dest: light-dark(#6d4bc3, #b9a2ff); --field: light-dark(#8b90a8, #6d75a6);
  /* panels, and only in the dark the glow of the header running on */
  --panel: light-dark(#ffffff, #191d37); --glow-a: light-dark(transparent, rgb(30 105 230 / 0.17)); --glow-b: light-dark(transparent, rgb(120 50 240 / 0.17)); }
:root[data-theme=light] { color-scheme: light; } :root[data-theme=dark] { color-scheme: dark; }
@font-face { font-family: 'Report'; src: local('Geist'), local('Inter'), local('Segoe UI'); font-display: swap; }
* { box-sizing: border-box; } body { margin: 0; background: radial-gradient(60% 520px at 0% 200px, var(--glow-a), transparent) no-repeat, radial-gradient(55% 520px at 100% 200px, var(--glow-b), transparent) no-repeat, var(--bg); color: var(--ink); font: 16px/1.55 'Report', system-ui, -apple-system, sans-serif; -webkit-font-smoothing: antialiased; } button, input { font: inherit; color: inherit; }
:focus-visible { outline: 2px solid var(--blue); outline-offset: 2px; } a { color: var(--blue); }
header { color: #fff; box-shadow: 0 1px 0 light-dark(transparent, rgb(255 255 255 / 0.09)); background: radial-gradient(90% 150% at 0% 118%, #0a4d9e 0%, rgb(10 45 140 / 0.65) 32%, transparent 62%), radial-gradient(70% 170% at 102% 112%, #5b00d6 0%, rgb(62 0 160 / 0.6) 34%, transparent 64%), #04043d; padding: 40px 0 44px; }
.wrap { max-width: 1360px; margin: 0 auto; padding: 0 clamp(16px, 4vw, 56px); } header .wrap { display: flex; justify-content: space-between; align-items: flex-start; gap: 24px; } h1 { margin: 0; font-size: clamp(28px, 4.2vw, 44px); font-weight: 700; line-height: 1.1; letter-spacing: -0.02em; overflow-wrap: anywhere; } header p { margin: 12px 0 0; font-size: 18px; color: rgb(255 255 255 / 0.92); overflow-wrap: anywhere; } header .meta { font-size: 14px; color: rgb(255 255 255 / 0.75); }
main.wrap { padding-top: 26px; padding-bottom: 32px; } footer.wrap { padding-top: 16px; padding-bottom: 36px; color: var(--muted); font-size: 14px; }
#theme { flex: none; width: 42px; height: 42px; display: grid; place-items: center; border: 1px solid rgb(255 255 255 / 0.4); border-radius: 50%; background: rgb(255 255 255 / 0.08); color: #fff; padding: 0; cursor: pointer; } #theme svg { grid-area: 1 / 1; width: 21px; height: 21px; fill: none; stroke: light-dark(transparent, #fff); stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; } #theme .moon { stroke: light-dark(#fff, transparent); } #theme:hover { background: rgb(255 255 255 / 0.18); } #theme:focus-visible { outline-color: #fff; }
.sums { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 14px; margin: 18px 0 22px; } .sums div { --c: var(--fail); background: linear-gradient(light-dark(transparent, color-mix(in srgb, var(--c) 13%, transparent)), transparent) var(--card); border: 1px solid var(--edge); border-top: 3px solid var(--c); border-radius: 8px; padding: 14px 16px; font-size: 14px; color: var(--muted); } .sums b { display: block; font-size: 28px; line-height: 1.2; font-weight: 700; color: var(--c); font-variant-numeric: tabular-nums; } .sums .a { --c: var(--source); } .sums .b { --c: var(--dest); } .sums .s { --c: var(--pass); } .sums .p { --c: var(--navy); }
nav label { display: block; font-size: 14px; color: var(--muted); margin: 12px 0 0 2px; } nav select { width: 100%; margin-top: 4px; font: inherit; font-size: 15px; color: var(--ink); border: 1px solid var(--field); border-radius: 8px; height: 40px; padding: 0 9px; background: light-dark(#fff, #1b1f3b); }
.lay { display: grid; grid-template-columns: 290px minmax(0, 1fr); gap: 36px; align-items: start; } nav { position: sticky; top: 0; max-height: 100vh; overflow-y: auto; padding: 14px 0 30px; } nav input { width: 100%; font-size: 15px; border: 1px solid var(--field); border-radius: 8px; padding: 9px 11px; background: light-dark(#fff, #1b1f3b); } nav input::placeholder { color: var(--muted); opacity: 1; }
#tree button { width: 100%; font-size: 14.5px; text-align: left; display: flex; justify-content: space-between; gap: 10px; border: 0; border-left: 3px solid transparent; background: none; padding: 5px 8px 5px 12px; cursor: pointer; } #tree button:hover { background: var(--soft); } #tree button[aria-current=true] { border-color: var(--blue); background: var(--soft); color: var(--navy); font-weight: 600; } #tree button span { color: var(--muted); font-weight: 400; font-variant-numeric: tabular-nums; } #tree button.pb { font-weight: 600; font-size: 15px; color: var(--navy); padding: 8px 8px 8px 12px; } #tree .kids button { padding-left: 26px; }
#out { outline: 0; padding-top: 14px; min-height: 80vh; min-width: 0; } #out h2 { margin: 0; font-size: 26px; line-height: 1.25; color: var(--navy); } #out h3 { font-size: 17px; color: var(--navy); } .crumb { color: var(--muted); font-size: 14px; margin: 0 0 4px; } .sumline { margin: 6px 0 14px; } .sub, .leg { color: var(--muted); font-size: 14px; } .leg { margin: 0 0 6px; }
.cnt, .sb { border: 0; background: none; padding: 0; cursor: pointer; text-align: left; } .cnt { color: var(--blue); text-decoration: underline; text-underline-offset: 3px; } .sb { font-weight: 600; color: var(--navy); overflow-wrap: anywhere; } .sb:hover { text-decoration: underline; text-underline-offset: 3px; }
.must { background: var(--card); border-left: 4px solid var(--blue); padding: 14px 18px; margin: 14px 0; } .more { margin: 18px 0; } .more > summary, .mini > summary { cursor: pointer; color: var(--blue); } .miss { color: var(--muted); }
.pol { border-top: 1px solid var(--line); padding: 14px 0 18px; } .pol > button { width: 100%; text-align: left; background: none; border: 0; padding: 0; cursor: pointer; display: grid; grid-template-columns: 18px minmax(0, 1fr) auto; gap: 4px; color: var(--navy); } .pol > button::before, .pr1 > button::before { content: "\25B8"; color: var(--blue); } .pol > button[aria-expanded=true]::before, .pr1 > button[aria-expanded=true]::before { content: "\25BE"; } .pol .nm { font-weight: 600; font-size: 16.5px; overflow-wrap: anywhere; } .pol .ct2 { color: var(--muted); font-size: 14px; white-space: nowrap; padding-left: 14px; } .pol .fr { grid-column: 2 / 4; color: var(--muted); font-size: 14px; overflow-wrap: anywhere; } .pol .in { padding-left: 22px; }
.ct { width: 100%; border-collapse: separate; border-spacing: 0; table-layout: fixed; margin-top: 12px; font-size: 15px; background: var(--panel); border: 1px solid var(--line); border-radius: 8px; overflow: hidden; } .ct tr:last-child > td { border-bottom: 0; } .ct th { text-align: left; font-size: 14px; background: var(--soft); color: var(--navy); padding: 9px 14px; border-bottom: 2px solid var(--blue); } .ct th:first-child { width: 38%; } .gl th:first-child { width: 26%; } .ct .sec > td { background: var(--card); color: var(--blue); font-weight: 600; padding-top: 14px; } .ct td { padding: 10px 14px; border-bottom: 1px solid var(--line); vertical-align: top; overflow-wrap: anywhere; } .ct .cx { display: block; color: var(--muted); font-size: 13px; font-weight: 400; } .vl { display: block; } .vl + .vl { margin-top: 2px; } .red { color: var(--fail); font-weight: 700; } .ct .row:hover > td { background: light-dark(#fafbfe, rgb(255 255 255 / 0.03)); } .ct .fr > td { background: light-dark(#fafbfe, rgb(0 0 0 / 0.16)); }
.full dl { margin: 0; } .full dt { color: var(--muted); font-size: 13px; } .full dd { margin: 0 0 8px; white-space: pre-line; overflow-wrap: anywhere; font-size: 14px; }
.plist { background: var(--panel); border: 1px solid var(--line); border-radius: 8px; overflow: hidden; } .pr1 + .pr1 { border-top: 1px solid var(--line); } .pr1 > button:hover { background: light-dark(#fafbfe, rgb(255 255 255 / 0.03)); } .pr1 > button:focus-visible { outline-offset: -3px; } .pr1 > button { width: 100%; background: none; border: 0; text-align: left; cursor: pointer; display: grid; grid-template-columns: 18px 260px minmax(0, 1fr) auto; gap: 4px 10px; padding: 14px 16px; align-items: baseline; } .pr1 b { color: var(--navy); font-size: 17px; font-weight: 600; } .pr1 .mt2 { color: var(--muted); font-size: 14.5px; } .pr1 .nn { font-variant-numeric: tabular-nums; } .pr1 ul { list-style: none; margin: 0 16px 14px 44px; padding: 0; } .pr1 li { display: flex; justify-content: space-between; gap: 12px; padding: 5px 0; font-size: 15px; border-top: 1px solid var(--line); } .pr1 li span { color: var(--muted); }
.tp { border-top: 1px solid var(--line); padding: 22px 0 20px; margin-top: 8px; } #out .tp h3 { margin: 0; font-size: 20px; outline: 0; } .sts { margin: 2px 0 12px; color: var(--muted); font-size: 14.5px; } .two { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; } .side { background: var(--card); border: 1px solid light-dark(transparent, var(--line)); border-radius: 8px; padding: 12px 16px 14px; min-width: 0; } .side p { margin: 0; } .sh { font-weight: 600; color: var(--navy); font-size: 14px; } .card { border-top: 1px solid var(--edge); margin-top: 10px; padding-top: 10px; } .card .cn { font-weight: 600; color: var(--navy); font-size: 15px; overflow-wrap: anywhere; } .card dl { display: grid; grid-template-columns: 130px minmax(0, 1fr); gap: 3px 12px; margin: 6px 0 0; font-size: 14.5px; } .card dt { color: var(--muted); } .card dd { margin: 0; overflow-wrap: anywhere; } .nt2 { margin: 10px 0 0; font-size: 15px; } .nt2 b { color: var(--navy); } .nt2 .do { display: block; color: var(--navy); }
.ct .src > td { padding: 10px 14px 14px; } .scr summary { cursor: pointer; color: var(--blue); font-size: 14px; } .scr .cb { max-height: 480px; overflow: auto; margin-top: 8px; border: 1px solid var(--edge); border-radius: 8px; background: var(--bg); } .scr .sh { margin: 12px 0 0; } .scr .cnt { font-size: 14px; margin-top: 8px; }
.ct .code { width: 100%; border-collapse: collapse; table-layout: fixed; font: 12.5px/1.55 ui-monospace, 'Cascadia Mono', Consolas, Menlo, monospace; } .ct .code td { padding: 0 10px; border: 0; white-space: pre-wrap; } .ct .code .no { width: 58px; padding: 0 6px; text-align: right; color: var(--muted); user-select: none; -webkit-user-select: none; white-space: nowrap; } .ct .code th { width: auto; position: sticky; top: 0; font: 600 13px/1.4 'Report', system-ui, sans-serif; padding: 6px 10px; border-bottom: 1px solid var(--edge); } .code .no + td + .no { border-left: 1px solid var(--edge) !important; } .code { --k: light-dark(#7a3aa8, #cfa5ff); --s: light-dark(#0a6340, #7fd8a9); --v: light-dark(#0b5a9e, #8cc8ff); --f: light-dark(#7d4b00, #f0c674); --t: light-dark(#0a5f6d, #74d4de); } .code i { font-style: normal; } .code .kk { color: var(--k); } .code .ks { color: var(--s); } .code .kv { color: var(--v); } .code .kf { color: var(--f); } .code .kt { color: var(--t); } .code .kc { color: var(--muted); font-style: italic; }
#up { position: fixed; right: 20px; bottom: 20px; border: 1px solid var(--edge); border-radius: 20px; padding: 8px 15px; background: var(--panel); color: var(--blue); cursor: pointer; font-size: 14px; box-shadow: 0 2px 10px rgb(0 0 0 / 0.18); } .scr .cnt + .cnt { margin-left: 16px; } nav label.ckb { display: flex; gap: 7px; align-items: baseline; cursor: pointer; } nav .ckb input { width: auto; accent-color: var(--blue); }
.code .chg { background: color-mix(in srgb, var(--fail) 13%, transparent); } .code .no.chg { color: var(--fail); font-weight: 700; } .code .gap { background: var(--soft); }
@media (max-width: 860px) { .sums { grid-template-columns: 1fr 1fr; } header { padding: 28px 0 30px; } .lay { grid-template-columns: 1fr; gap: 10px; } nav { position: static; max-height: none; padding-bottom: 0; } .pol .in { padding-left: 0; } .pol > button { grid-template-columns: 18px minmax(0, 1fr); } .pol .ct2 { grid-column: 2; padding: 0; } .pol .fr { grid-column: 2; } .pr1 > button { grid-template-columns: 18px minmax(0, 1fr) auto; } .pr1 .mt2 { grid-column: 2 / 4; grid-row: 2; } .two { grid-template-columns: 1fr; } .card dl { grid-template-columns: 110px minmax(0, 1fr); } }
@media print { .scr .cb { max-height: none; } header { color: #000; background: none; } header p, header .meta { color: #000; } nav, #theme, #up { display: none; } .lay { display: block; } }
'@
    $script = @'
(function () {
  var d = document, $ = function (s, r) { return (r || d).querySelector(s); }, T = DATA.t.concat(DATA.rest), A = DATA.a, B = DATA.b, LA = DATA.la, LB = DATA.lb, O = $('#out'), at = -1;
  function el(tag, cls, text) { var n = d.createElement(tag); if (cls) n.className = cls; if (text != null) n.textContent = text; return n; }
  function btn(cls, text) { var b = el('button', cls, text); b.type = 'button'; return b; }
  function n(x) { return x.toLocaleString('en'); }
  function sum(a) { return a.reduce(function (x, y) { return x + y; }, 0); }
  var only = '', assigned1 = false, WHO = [{}, {}];   // who: type and policy to its assignments, per side
  if (DATA.as) DATA.as.forEach(function (x) { if (x.o) WHO[0][x.ty + '\u0000' + x.n] = x.o; if (x.w) WHO[1][x.ty + '\u0000' + (x.m || x.n)] = x.w; });
  function who(r, i) { var u = {}; r.t.forEach(function (x) { x[i + 1].forEach(function (p) { u[p] = WHO[i][x[3] + '\u0000' + p]; }); }); return u; }
  function idle(r) { var known = false; for (var i = 0; i < 2; i++) { var u = who(r, i); for (var p in u) { if (!u[p] || u[p].length) return false; known = true; } } return known; }
  function want(r) { return (only === 'all' || (only ? r.st === only : r.st !== 's')) && !(assigned1 && idle(r)); }
  function what(x) { return n(x) + (only === 's' ? (x === 1 ? ' setting is the same' : ' settings are the same') : only === 'all' ? (x === 1 ? ' setting' : ' settings') : x === 1 ? ' difference' : ' differences'); }
  var root = d.documentElement, media = matchMedia('(prefers-color-scheme: dark)'), tb = $('#theme');
  function isDark() { return root.dataset.theme ? root.dataset.theme === 'dark' : media.matches; }
  function named() { var t = isDark() ? 'Switch to light mode' : 'Switch to dark mode'; tb.setAttribute('aria-label', t); tb.title = t; }
  // The page follows the system. A choice of your own is kept, until it is the same as the system again.
  function keep(v) { try { if (v) localStorage.setItem('inforcer-comparison-theme', v); else localStorage.removeItem('inforcer-comparison-theme'); } catch (x) { /* a file without storage still works */ } }
  try { var kept = localStorage.getItem('inforcer-comparison-theme'); if (kept === 'dark' || kept === 'light') root.dataset.theme = kept; } catch (x) { /* follow the system */ }
  tb.addEventListener('click', function () { var next = isDark() ? 'light' : 'dark'; if ((next === 'dark') === media.matches) { delete root.dataset.theme; keep(''); } else { root.dataset.theme = next; keep(next); } named(); }); media.addEventListener('change', named); named();
  T.forEach(function (t) { t.look = [['old', DATA.old], ['twice', DATA.twice]].map(function (x) { return x[1].filter(function (r) { return r.at === t.crumb; }); }); t.g.forEach(function (g) { g.rows.forEach(function (r) { r.s = [r.n, r.c, r.o, r.w, r.t, r.h, t.name, t.p].join(' ').toLowerCase(); }); }); });
  var products = T.map(function (t) { return t.p; }).filter(function (p, i, a) { return a.indexOf(p) === i; });

  // every value in full; red is what becomes different: a new value, or an item that goes away
  function cell(v, other, st, isNew, per) {
    var c = el('td'); if (v === null) { c.className = 'miss'; c.textContent = 'To be checked'; return c; } if (!v.length) { c.className = isNew && st !== 's' ? 'red' : 'miss'; c.textContent = 'Not set'; return c; }
    var o = other || [], only = v.filter(function (x) { return o.indexOf(x) < 0; }), list = st === 'ch' && (v.length > 1 || o.length > 1) && only.length < v.length;
    function red(x) { return st !== 's' && only.indexOf(x) >= 0 && (isNew || list); }
    if (v.length > 12) {
      c.appendChild(el('span', 'vl', v.length + ' items')); var rd = v.filter(red);
      if (rd.length) c.appendChild(el('span', 'vl red', rd.join(', '))); var rest = v.filter(function (x) { return !red(x); });
      if (rest.length) { var m = el('details', 'mini'); m.appendChild(el('summary', '', rest.length + (rd.length ? ' items on both sides' : st === 'ch' ? ' items, all on both sides' : ' items'))); m.appendChild(el('span', '', rest.join(', '))); c.appendChild(m); } return c;
    }
    v.forEach(function (x, i) { var p = x.split('\u0001'); c.appendChild(el('span', 'vl' + (red(x) ? ' red' : ''), p[0])); if (p[1]) c.appendChild(el('span', 'cx', p[1])); if (per && per.length) c.appendChild(el('span', 'cx', per[i])); }); return c;
  }
  function pols(r, i) { var u = []; r.t.forEach(function (x) { x[i].forEach(function (p) { if (u.indexOf(p) < 0) u.push(p); }); }); return u; }
  function row(r, where) {
    var tr = el('tr', 'row'), b = btn('sb', r.n), a = el('td'); b.setAttribute('aria-expanded', 'false'); a.appendChild(b); if (r.c) a.appendChild(el('span', 'cx', r.c)); if (r.q) a.appendChild(el('span', 'cx', 'Set more than once')); tr.appendChild(a); tr.appendChild(cell(r.o, r.w, r.st, false, r.q && r.q[0])); tr.appendChild(cell(r.w, r.o, r.st, true, r.q && r.q[1]));
    if (r.f && r.st !== 's') Array.prototype.forEach.call(tr.cells[2].querySelectorAll('.vl'), function (x) { x.classList.add('red'); });   // two versions can have the same length
    if (where) [1, 2].forEach(function (i) { var p = pols(r, i); if (p.length && !(r.q && r.q[i - 1].length && r.q[i - 1].length <= 12)) tr.cells[i].appendChild(el('span', 'cx', p.join(', '))); });
    b.addEventListener('click', function () {
      var o = b.getAttribute('aria-expanded') === 'true'; b.setAttribute('aria-expanded', !o); if (o) { tr.parentNode.removeChild(tr.nextSibling); return; }
      function all(i) { var u = []; r.t.forEach(function (x) { x[i].forEach(function (p) { if (u.indexOf(p) < 0) u.push(p); }); }); var w = who(r, i - 1); return u.map(function (p) { return p + (w[p] ? ' (' + (w[p].length ? 'assigned to ' + w[p].join(', ') : 'not assigned') + ')' : ''); }).join('\n') || 'No policy'; }
      var x = el('tr', 'fr'), c = el('td', 'full'), l = el('dl'); c.colSpan = 3; [['Policy in ' + LA, all(1)], ['Policy in ' + LB, all(2)], ['Technical name', r.t.map(function (y) { return y[0]; }).join('\n')]].concat(r.h ? [['Where in Intune', r.h]] : []).concat(r.d ? [['What Microsoft says', DATA.desc[r.d]]] : []).forEach(function (y) { l.appendChild(el('dt', '', y[0])); l.appendChild(el('dd', '', y[1])); });
      c.appendChild(l); x.appendChild(c); tr.parentNode.insertBefore(x, tr.nextSibling);
    }); return tr;
  }
  function lines(t) { return t.trimEnd().split(/\r\n|\r|\n/); }
  // Two texts side by side: [line in a, line in b, changed], -1 where a side has no line.
  function diff(a, b) {
    var s = 0, e = 0, out = [], i, j, k, x = [], y = [];
    while (s < a.length && s < b.length && a[s] === b[s]) out.push([s, s++, false]);
    while (e < a.length - s && e < b.length - s && a[a.length - 1 - e] === b[b.length - 1 - e]) e++;
    var m = a.length - s - e, w = b.length - s - e, L = [];
    // ponytail: above 5000 by 5000 changed lines the whole block counts as changed; a linear-space diff if that ever happens.
    if (m * w <= 25e6) for (i = m; i >= 0; i--) { L[i] = new Uint16Array(w + 1); if (i < m) for (j = w - 1; j >= 0; j--) L[i][j] = a[s + i] === b[s + j] ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]); }
    function flush() { for (k = 0; k < Math.max(x.length, y.length); k++) out.push([k < x.length ? x[k] : -1, k < y.length ? y[k] : -1, true]); x = []; y = []; }
    for (i = 0, j = 0; i < m || j < w;) {
      if (L.length && i < m && j < w && a[s + i] === b[s + j]) { flush(); out.push([s + i++, s + j++, false]); }
      else if (j >= w || i < m && (!L.length || L[i + 1][j] >= L[i][j + 1])) x.push(s + i++);
      else y.push(s + j++);
    }
    flush(); for (k = 0; k < e; k++) out.push([a.length - e + k, b.length - e + k, false]); return out;
  }
  // Code in colour, by the form of a word: only the fixed words of each language are listed, no commands.
  var LANG = {
    ps: /(<#[\s\S]*?#>|(?<![\w$`])#[^\n]*)|(@"\n[\s\S]*?\n"@|@'\n[\s\S]*?\n'@|"(?:[^"`]|`[\s\S]|"")*"|'(?:[^']|'')*')|(\$(?:\{[^}\n]+\}|[\w:]+|[?$^]))|(\[[A-Za-z][\w.]*(?:\[\])?\])|((?<![-\w$.])[A-Za-z]+-[A-Za-z]\w*)|((?<![-\w$.])(?:if|else|elseif|foreach|for|while|do|until|switch|try|catch|finally|throw|return|function|filter|param|begin|process|end|class|enum|using|trap|break|continue|exit|in)(?![-\w]))/gi,
    sh: /((?<![\w$\\{&])#[^\n]*)|("(?:[^"\\]|\\[\s\S])*"|'[^']*')|(\$(?:\{[^}\n]+\}|\w+|[?@#*!$-]))|()()((?<![-\w$./])(?:if|then|else|elif|fi|for|in|do|done|while|until|case|esac|function|return|local|export|readonly|exit|break|continue|set|trap)(?![-\w./=]))/g,
    py: /(#[^\n]*)|("{3}[\s\S]*?"{3}|'{3}[\s\S]*?'{3}|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')|()()(@\w+)|(\b(?:def|class|import|from|as|return|if|elif|else|for|while|try|except|finally|with|in|is|not|and|or|None|True|False|lambda|raise|pass|break|continue|global|yield)\b)/g,
    xml: /(<\!--[\s\S]*?-->)|("[^"\n]*"(?=[^<>]*>))|([\w:.-]+(?==["']))|(<[!?\/]?[\w:.-]+|[?\/]?>)|()()/g,
    json: /()("(?:[^"\\\n]|\\.)*"(?!\s*:))|("(?:[^"\\\n]|\\.)*")|()(-?\b\d+(?:\.\d+)?\b)|(\b(?:true|false|null)\b)/g
  }, CLS = ['kc', 'ks', 'kv', 'kt', 'kf', 'kk'];
  function kind(name, text) { return /rulesContent$/.test(name) ? 'json' : /^\s*#!.*python/.test(text) ? 'py' : /^\s*#!/.test(text) ? 'sh' : /^\s*<(?!#)/.test(text) ? 'xml' : 'ps'; }
  // per line a list of [text, colour]; a comment or string over several lines keeps its colour
  function paint(ls, lang) {
    var out = [[]], text = ls.join('\n'), re = new RegExp(LANG[lang].source, LANG[lang].flags), at = 0, m;
    if (text.length > 5e4) return ls.map(function (x) { return x ? [[x, '']] : []; });   // colouring very long text can freeze the page
    function put(s, c) { s.split('\n').forEach(function (x, i) { if (i) out.push([]); if (x) out[out.length - 1].push([x, c]); }); }
    while ((m = re.exec(text))) { if (!m[0]) { re.lastIndex++; continue; } put(text.slice(at, m.index), ''); put(m[0], CLS[m.slice(1).findIndex(function (x) { return x; })]); at = m.index + m[0].length; }
    put(text.slice(at), ''); return out;
  }
  function copier(label, text) {
    var b = btn('cnt', label); b.addEventListener('click', function () {
      function done(ok) { b.textContent = ok ? 'Copied' : 'Not copied: select the text instead'; setTimeout(function () { b.textContent = label; }, 1800); }
      if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(text).then(function () { done(true); }, function () { done(false); });
      else { var a = el('textarea'); a.value = text; d.body.appendChild(a); a.select(); var ok = false; try { ok = d.execCommand('copy'); } catch (x) { /* shown to the reader */ } d.body.removeChild(a); done(ok); }
    }); return b;
  }
  function listing(rows, sides, heads, lang) {
    var ink = sides.map(function (s) { return paint(s, lang); });
    var box = el('div', 'cb'), t = el('table', 'code'), b; box.tabIndex = 0; box.setAttribute('role', 'region'); box.setAttribute('aria-label', heads.join(' and '));
    if (sides.length > 1) { var h = t.createTHead().insertRow(); heads.forEach(function (x) { var c = el('th', 'no'), y = el('th', '', x); h.appendChild(c); h.appendChild(y); }); } b = t.createTBody();
    rows.forEach(function (r) { var tr = b.insertRow(); sides.forEach(function (s, i) { var at = r[i], cls = at < 0 ? ' gap' : r[2] ? ' chg' : ''; tr.appendChild(el('td', 'no' + cls, at < 0 ? '' : (at + 1) + (r[2] ? (i ? ' +' : ' \u2212') : ''))); var c = el('td', cls.trim()); if (at >= 0) ink[i][at].forEach(function (x) { c.appendChild(x[1] ? el('i', x[1], x[0]) : d.createTextNode(x[0])); }); tr.appendChild(c); }); }); box.appendChild(t); return box;
  }
  // a script or profile in full below its row; two versions of one stand side by side
  function content(r) {
    var tr = el('tr', 'src'), c = el('td'), w = el('details', 'scr'), sm = el('summary'), f = r.f; c.colSpan = 3; tr.appendChild(c); c.appendChild(w); w.appendChild(sm);
    if (r.st === 'ch' && f[0].length === 1 && f[1].length === 1) {
      var a = lines(DATA.text[f[0][0]]), b = lines(DATA.text[f[1][0]]), rows = diff(a, b), ch = rows.filter(function (x) { return x[2]; }), count = function (i) { return ch.filter(function (x) { return x[i] >= 0; }).length; };
      function bare(x) { return x.join('').replace(/\s+/g, ''); }
      sm.textContent = !ch.length ? 'Every line is the same. Only the line endings, the encoding or the empty lines at the end differ' : 'Side by side: ' + n(count(0)) + (count(0) === 1 ? ' line' : ' lines') + ' only in ' + LA + ', ' + n(count(1)) + ' only in ' + LB + (bare(a) === bare(b) ? '. Only spaces and line breaks differ' : '');
      w.open = ch.length > 0; var box = listing(rows, [a, b], [A, B], kind(r.t[0][0], DATA.text[f[1][0]]));
      if (ch.length) { var at = -1, starts = []; rows.forEach(function (x, i) { if (x[2] && !(i && rows[i - 1][2])) starts.push(i); }); var nx = btn('cnt', starts.length === 1 ? 'Go to the change' : 'Go to the next of ' + n(starts.length) + ' changes'); nx.addEventListener('click', function () { at = (at + 1) % starts.length; var y = $('tbody', box).rows[starts[at]]; box.scrollTop += y.getBoundingClientRect().top - box.getBoundingClientRect().top - 60; }); w.appendChild(nx); }
      w.appendChild(copier('Copy from ' + A, DATA.text[f[0][0]])); w.appendChild(copier('Copy from ' + B, DATA.text[f[1][0]])); w.appendChild(box); return tr;
    }
    sm.textContent = 'Show the full text'; var list = [];
    f.forEach(function (x, i) { x.forEach(function (k) { if (!list.some(function (y) { return y[0] === k; })) list.push([k, r.st === 's' ? '' : i ? B : A]); }); });
    w.addEventListener('toggle', function () { if (w.children.length > 1) return; list.forEach(function (x) { var a = lines(DATA.text[x[0]]); if (list.length > 1) w.appendChild(el('p', 'sh', x[1])); w.appendChild(copier('Copy', DATA.text[x[0]])); w.appendChild(listing(a.map(function (z, i) { return [i]; }), [a], [r.n], kind(r.t[0][0], DATA.text[x[0]]))); }); }); return tr;
  }
  function table(rows, where) {
    var t = el('table', 'ct'), h = t.createTHead().insertRow(), b = t.createTBody(); ['Setting', A, B].forEach(function (x) { h.appendChild(el('th', '', x)); });
    rows.forEach(function (r) { b.appendChild(row(r, where)); if (r.f) b.appendChild(content(r)); }); return t;
  }
  function dif(g) { return g.rows.filter(want).length; }
  // what the data does not have is shown, but is not a difference
  function num(g) { return g.rows.filter(function (r) { return want(r) && (only === 'all' || r.st !== 'c'); }).length; }
  function looks(t) { return !only || only === 'all' ? t.look[0].length + t.look[1].length : 0; }
  function shown(t) { return t.g.some(dif) || looks(t); }
  function policy(g, open) {
    var rows = g.rows.filter(function (r) { return want(r); });
    var w = el('section', 'pol'), b = btn('', ''), inn = el('div', 'in');
    b.appendChild(el('span', 'nm', g.new || g.old[0])); b.appendChild(el('span', 'ct2', num(g) ? what(num(g)) : 'To be checked'));
    if ((g.kind === 'ch' || g.kind === 'u' || g.kind === 's') && !(g.old.length === 1 && g.old[0] === g.new)) b.appendChild(el('span', 'fr', A + ': ' + g.old.join(', '))); else if (g.part) b.appendChild(el('span', 'fr', 'These settings are not in ' + LB + '.'));
    function show(o) { b.setAttribute('aria-expanded', o); inn.hidden = !o; if (o && !inn.firstChild) { inn.appendChild(table(rows, g.kind === 'set')); } }
    b.addEventListener('click', function () { show(b.getAttribute('aria-expanded') !== 'true'); }); w.appendChild(b); w.appendChild(inn); show(open); w.show = show; return w;
  }
  function note(x) { var p = el('p', 'nt2'); p.appendChild(el('b', '', x[0] + '. ')); p.appendChild(d.createTextNode(x[1])); if (x[2]) p.appendChild(el('span', 'do', /^To be checked/.test(x[2]) ? x[2] : 'What to do: ' + x[2])); if (x[3]) { var a = el('a', '', 'Microsoft Learn'); a.href = x[3]; a.target = '_blank'; a.rel = 'noopener'; p.appendChild(d.createTextNode(' ')); p.appendChild(a); } return p; }
  function unknown() { return 'Users and exclusions of these policies are not in the data.' + (DATA.move ? ' Write down who is left out of each policy in ' + LA + ', and add the same people to the new policies. Leave out at least one emergency account, so nobody can lock everyone out.' : ' Compare them in the tenants.'); }
  var TS = { ch: 'In both, but different', o: 'Only in ' + LA, n: 'Only in ' + LB, s: 'The same in both' };
  function topics(i) {
    var t = T[i], tb = el('table', 'ct gl'), h = tb.createTHead().insertRow(), b = tb.createTBody(), body = []; at = i; O.textContent = ''; O.appendChild(el('p', 'crumb', t.crumb)); O.appendChild(el('h2', '', t.name));
    O.appendChild(el('p', 'sumline', 'What each side does, by topic. Select a topic to see the policies behind it.')); ['Topic', A, B].forEach(function (x) { h.appendChild(el('th', '', x)); });
    t.topics.forEach(function (x) {
      if (only && only !== 'all' && x.st !== only) return;
      var s = el('section', 'tp'), g = el('div', 'two'), hd = el('h3', '', x.t); hd.tabIndex = -1; s.appendChild(hd); s.appendChild(el('p', 'sts', TS[x.st]));
      [[A, x.o], [B, x.w]].forEach(function (y, isNew) {
        var c = el('div', 'side'); c.appendChild(el('p', 'sh', y[0])); if (!y[1].length) c.appendChild(el('p', isNew ? 'red' : 'miss', 'No policy for this'));
        y[1].forEach(function (p) { var k = el('div', 'card'), l = el('dl'); k.appendChild(el('p', 'cn', p.p)); p.l.forEach(function (z) { l.appendChild(el('dt', '', z[0])); var dd = el('dd'); var long = z[1].length > 12, rest = z[1].filter(function (v) { return long && !v[1]; }); if (long) dd.appendChild(el('span', 'vl', z[1].length + ' items')); z[1].forEach(function (v) { if (!long || v[1]) dd.appendChild(el('span', 'vl' + (v[1] ? ' red' : ''), v[0])); });
          if (rest.length) { var m = el('details', 'mini'); m.appendChild(el('summary', '', rest.length + ' items' + (rest.length < z[1].length ? ' on both sides' : ''))); m.appendChild(el('span', '', rest.map(function (v) { return v[0]; }).join(', '))); dd.appendChild(m); } l.appendChild(dd); }); k.appendChild(l); c.appendChild(k); }); g.appendChild(c);
      });
      s.appendChild(g); if (DATA.move) x.notes.forEach(function (n) { s.appendChild(note(n)); }); body.push(s);
      var r = b.insertRow(), a = r.insertCell(), go = btn('sb', x.t); go.addEventListener('click', function () { s.scrollIntoView(); hd.focus({ preventScroll: true }); }); a.appendChild(go); a.appendChild(el('span', 'cx', TS[x.st])); [x.a, x.b].forEach(function (y) { var c = el('td'); if (!y.length) { c.className = 'miss'; c.textContent = 'No policy for this'; } y.forEach(function (z) { c.appendChild(el('span', 'vl', z)); }); r.appendChild(c); });
    });
    O.appendChild(tb); if (t.unknown) O.appendChild(el('p', 'must', unknown())); body.forEach(function (s) { O.appendChild(s); });
    var m = el('details', 'more'); m.appendChild(el('summary', '', 'Policy by policy: ' + what(t.n))); t.g.forEach(function (g) { if (dif(g)) m.appendChild(policy(g, true)); }); O.appendChild(m); attention(t); mark();
  }
  function type(i) {
    if (T[i].topics) return topics(i); if (T[i].one || !T[i].g.some(dif)) return single(i);
    var t = T[i], ws = [], flat = t.g[0].kind === 'set'; at = i; O.textContent = ''; O.appendChild(el('p', 'crumb', t.crumb)); O.appendChild(el('h2', '', t.name));
    var s = el('p', 'sumline', what(t.n) + '. ' + (!only && t.same ? n(t.same) + (t.same === 1 ? ' setting is the same. ' : ' settings are the same. ') : '')), all = t.g.length <= 3 || t.n <= 60; O.appendChild(s);
    if (t.g.length > 1) { var b = btn('cnt', all ? (flat ? 'Close all' : 'Close all policies') : (flat ? 'Open all' : 'Open all policies')); b.addEventListener('click', function () { all = !all; ws.forEach(function (w) { w.show(all); }); b.textContent = all ? (flat ? 'Close all' : 'Close all policies') : (flat ? 'Open all' : 'Open all policies'); }); s.appendChild(b); }
    var list = t.g.filter(function (g) { return dif(g); });
    if (flat) { O.appendChild(el('p', 'leg', 'Compared by setting, so it does not matter which Intune policy holds it. The policy is below each value.')); }
    if (t.unknown) O.appendChild(el('p', 'must', unknown())); var names = { ch: 'In both', o: 'Only in ' + LA, n: 'Only in ' + LB, u: 'Same settings, but check who they apply to', s: 'Nothing differs' }, last = '';
    list.forEach(function (g) { if (!flat && g.kind !== last) { last = g.kind; var h = el('h3', '', names[last] + ' (' + list.filter(function (x) { return x.kind === last; }).length + ')'); h.style.margin = '22px 0 8px'; O.appendChild(h); } var w = policy(g, all); ws.push(w); O.appendChild(w); });
    if (t.quiet.length && !flat && !only) { var x = el('details', 'more'); x.appendChild(el('summary', '', t.quiet.length === 1 ? '1 policy without a real difference' : t.quiet.length + ' policies without a real difference')); t.quiet.forEach(function (p) { x.appendChild(el('div', '', p)); }); O.appendChild(x); }
    attention(t); mark();
  }
  // one table for the whole type: the name of a policy is a line in it, nothing to open
  function single(i) {
    var t = T[i], list = t.g.filter(dif); at = i; O.textContent = ''; O.appendChild(el('p', 'crumb', t.crumb)); O.appendChild(el('h2', '', t.name));
    O.appendChild(el('p', 'sumline', what(t.n) + '. ' + (!only && t.same ? n(t.same) + (t.same === 1 ? ' setting is the same.' : ' settings are the same.') : '')));
    if (list.length) { var tb = table([]), b = tb.tBodies[0]; list.forEach(function (g) { var r = b.insertRow(), c = r.insertCell(); r.className = 'sec'; c.colSpan = 3; c.textContent = g.new || g.old[0]; g.rows.filter(want).forEach(function (x) { b.appendChild(row(x)); if (x.f) b.appendChild(content(x)); }); }); O.appendChild(tb); }
    attention(t); mark();
  }
  // below the differences of a type: what needs a look whatever the other side does
  function attention(t) {
    if (!looks(t)) return;
    [['Deprecated settings', 'Microsoft marks these settings or values as deprecated. They can stop working.'], ['Set more than once', 'These settings have different values in two or more policies on the same side. That can be on purpose, such as update rings for different groups. When one device gets both, the result is a conflict or not predictable.']].forEach(function (x, i) {
      if (!t.look[i].length) return; var h = el('h3', '', x[0] + ' (' + t.look[i].length + ')'); h.style.margin = '30px 0 0'; O.appendChild(h); O.appendChild(el('p', 'sub', x[1])); grid(['Setting', A, B], t.look[i], each);
    });
  }
  // a table of settings with, per side, each value and the policies that set it
  function plain(title, text, head, rows, fill, code) { at = code; O.textContent = ''; O.appendChild(el('h2', '', title)); O.appendChild(el('p', 'sumline', text)); grid(head, rows, fill); mark(); }
  function grid(head, rows, fill) {
    var t = el('table', 'ct'), h = t.createTHead().insertRow(), b = t.createTBody(); head.forEach(function (x) { h.appendChild(el('th', '', x)); });
    rows.forEach(function (r) { var tr = b.insertRow(), a = el('td'); tr.className = 'row'; a.appendChild(el('b', '', r.n)); if (r.c) a.appendChild(el('span', 'cx', r.c)); tr.appendChild(a); [r.o, r.w].forEach(function (v, i) { var c = el('td'); fill(c, v, r, i); tr.appendChild(c); }); }); O.appendChild(t);
  }
  function each(c, v) { if (!v.length) { c.className = 'miss'; c.textContent = 'Not set'; } v.forEach(function (x) { x[0].forEach(function (y) { c.appendChild(el('span', 'vl', y.split('\u0001')[0])); }); c.appendChild(el('span', 'cx', x[1].join(', '))); }); }
  function assigned() {
    var m = DATA.as.filter(function (x) { return !only || only === 'all' || x.st === only; }), cnt = function (s) { return DATA.as.filter(function (x) { return x.st === s; }).length; }, k = cnt('ch'), u = cnt('u');
    plain('Assignments', 'Who each policy is assigned to. ' + (k ? n(k) + (k === 1 ? ' policy is' : ' policies are') + ' assigned differently. ' : '') + (u ? n(u) + (u === 1 ? ' policy differs' : ' policies differ') + ' only in the ID of a group or filter. The same group has another ID in every tenant, so check these, or compare again with -FetchGraphData to see names. ' : '') + 'Assignments do not count in the score.', ['Policy', A, B], m, function (c, v, r, i) {
      if (i && r.m) c.appendChild(el('span', 'cx', r.m));
      if (v === null) { c.className = 'miss'; c.appendChild(d.createTextNode(r.st === 'c' ? 'Not in the data' : 'No such policy')); return; } if (!v.length) { c.appendChild(el('span', 'vl', 'Not assigned')); return; }
      var o = (i ? r.o : r.w) || []; v.forEach(function (x) { c.appendChild(el('span', 'vl' + (i && r.st === 'ch' && o.indexOf(x) < 0 ? ' red' : ''), x)); }); }, -5);
  }
  function overview() {
    at = -1; O.textContent = ''; DATA.notes.forEach(function (x) { O.appendChild(el('p', 'must', x)); }); O.appendChild(el('h2', '', DATA.t.length ? 'Where the differences are' : 'No differences')); var box = el('div', 'sums'), tot = function (k) { return sum(T.map(function (t) { return t.c[k]; })); }; [['p', DATA.score === null ? 'No score' : DATA.score + '%', 'alignment score: the part of all settings that is the same'], ['', tot(0), 'different values'], ['a', tot(1), 'only in ' + LA], ['b', tot(2), 'only in ' + LB], ['s', sum(T.map(function (t) { return t.same; })), 'settings are the same']].forEach(function (x) { var c = el('div', x[0]); c.appendChild(el('b', '', typeof x[1] === 'number' ? n(x[1]) : x[1])); c.appendChild(d.createTextNode(x[2])); box.appendChild(c); }); O.appendChild(box);
    if (tot(3)) O.appendChild(el('p', 'sub', n(tot(3)) + ' more cannot be compared, because the data does not have them.')); O.appendChild(el('p', 'sumline', 'Select a product to see its policy types. Select a policy type to see the differences.'));
    var list = el('div', 'plist'); O.appendChild(list);
    products.forEach(function (p) {
      var l = T.filter(function (x) { return x.p === p && shown(x); }), big = l.filter(function (x) { return x.n; }).sort(function (a, b) { return b.n - a.n; }).slice(0, 2).map(function (x) { return x.name; }), w = el('section', 'pr1'), b = btn('', ''), u = el('ul'), c = sum(l.map(function (x) { return x.n; })); if (!l.length) return;
      b.appendChild(el('b', '', p)); b.appendChild(el('span', 'mt2', (l.length > 2 ? 'Mostly ' : '') + big.join(' and '))); b.appendChild(el('span', 'nn', what(c))); b.setAttribute('aria-expanded', 'false'); u.hidden = true;
      l.forEach(function (x) { var i = el('li'), k = btn('cnt', x.name); k.addEventListener('click', function () { go(T.indexOf(x)); }); i.appendChild(k); i.appendChild(el('span', '', (looks(x) ? [x.look[0].length ? n(x.look[0].length) + ' deprecated' : '', x.look[1].length ? n(x.look[1].length) + ' set more than once' : ''].filter(Boolean).join(', ') + ' \u00B7 ' : '') + what(x.n))); u.appendChild(i); });
      b.addEventListener('click', function () { u.hidden = !u.hidden; b.setAttribute('aria-expanded', !u.hidden); }); w.appendChild(b); w.appendChild(u); list.appendChild(w);
    });
    if (DATA.hidden) O.appendChild(el('p', 'sub', n(DATA.hidden) + ' more properties differ but configure nothing, such as dates, authors, internal IDs and empty values. They are left out and do not count.'));
    O.appendChild(el('p', 'sub', 'Settings that say one thing together are one difference. The ' + n(tot(0) + tot(1) + tot(2)) + ' differences cover ' + n(sum(T.map(function (t) { return t.s - t.c[3]; }))) + ' settings. A setting that has the same value, but is set for the device on one side and for the user on the other, counts as the same.')); O.appendChild(el('p', 'sub', 'No differences: ' + (DATA.none.map(function (x) { return x[1] + ' (' + x[0] + ')'; }).join(', ') || 'none') + '.')); mark();
  }
  function search(q) {
    var w = q.toLowerCase().split(/\s+/).filter(Boolean), tot = 0; at = -2; O.textContent = ''; var h = el('h2', '', ''); O.appendChild(h);
    T.forEach(function (t, i) { var l = []; t.g.forEach(function (g) { l = l.concat(g.rows.filter(function (r) { return want(r) && w.every(function (x) { return r.s.indexOf(x) >= 0; }); })); }); if (!l.length) return; tot += l.length; var x = el('h3'); x.style.margin = '22px 0 6px'; var b = btn('cnt', t.p + ': ' + t.name + ' (' + l.length + ')'); b.addEventListener('click', function () { go(i); }); x.appendChild(b); O.appendChild(x); var y = el('div', 'in'); y.style.padding = 0; y.appendChild(table(l, true)); O.appendChild(y); });
    h.textContent = what(tot) + (only === 's' ? '' : ' found'); mark();
  }
  function mark() { Array.prototype.forEach.call(d.querySelectorAll('#tree button[data-i]'), function (b) { b.setAttribute('aria-current', +b.dataset.i === at); }); Array.prototype.forEach.call(d.querySelectorAll('#tree .kids'), function (k) { if (at >= 0) fold(k, k.dataset.p === T[at].p); }); }
  function fold(k, o) { k.hidden = !o; k.previousSibling.setAttribute('aria-expanded', o); }
  function go(i) { $('#q').value = ''; if (PG[i]) PG[i](); else if (i < 0) overview(); else type(i); try { history.replaceState(null, '', i === -1 ? '#' : '#' + i); } catch (x) {} var y = $('.lay').getBoundingClientRect().top + window.pageYOffset; if (window.innerWidth < 861) y = O.getBoundingClientRect().top + window.pageYOffset; if (window.pageYOffset > y || window.innerWidth < 861 && i >= 0) window.scrollTo(0, y); }
  var PG = { '-5': assigned };
  var tree = $('#tree'); function item(i, name, c) { var b = btn('', name); b.dataset.i = i; if (c != null) b.appendChild(el('span', '', n(c))); b.addEventListener('click', function () { go(i); }); tree.appendChild(b); }
  function build() {
  tree.textContent = ''; T.forEach(function (t) { t.n = sum(t.g.map(num)); });
  item(-1, 'Overview'); tree.lastChild.style.marginTop = '10px'; if (DATA.as && DATA.as.length) item(-5, 'Assignments', DATA.as.length);
  products.forEach(function (p) { var l = T.filter(function (t) { return t.p === p && shown(t); }); if (!l.length) return; var b = btn('pb', p), k = el('div', 'kids'); b.appendChild(el('span', '', n(sum(l.map(function (t) { return t.n; }))))); tree.appendChild(b); k.dataset.p = p; k.hidden = true; tree.appendChild(k); b.setAttribute('aria-expanded', 'false'); b.addEventListener('click', function () { fold(k, k.hidden); }); var keep = tree; tree = k; l.forEach(function (t) { item(T.indexOf(t), t.name, t.n); }); tree = keep; });
  }
  var pick = $('#only'); [['', 'All differences'], ['ch', 'Different values'], ['o', 'Only in ' + LA], ['n', 'Only in ' + LB], ['s', 'The same on both sides'], ['all', 'Everything']].forEach(function (x) { var o = el('option', '', x[1]); o.value = x[0]; pick.appendChild(o); });
  if (DATA.as && DATA.as.length) { var lab = el('label', 'ckb'), chk = el('input'); chk.type = 'checkbox'; chk.id = 'assigned'; lab.appendChild(chk); lab.appendChild(d.createTextNode('Leave out policies that are not assigned')); pick.parentNode.parentNode.insertBefore(lab, $('#tree')); chk.addEventListener('change', function () { assigned1 = chk.checked; redo(); }); }
  var up = $('#up'); up.addEventListener('click', function () { window.scrollTo(0, 0); $('#q').focus({ preventScroll: true }); }); window.addEventListener('scroll', function () { up.hidden = window.pageYOffset < 900; }, { passive: true });
  pick.addEventListener('change', function () { only = pick.value; redo(); });
  function redo() { var i = at; build(); if ($('#q').value.trim()) search($('#q').value.trim()); else if (PG[i]) PG[i](); else if (i < 0 || !shown(T[i])) overview(); else type(i); }
  build();
  var timer; $('#q').addEventListener('input', function () { clearTimeout(timer); var v = this.value.trim(); timer = setTimeout(function () { if (v) search(v); else overview(); }, 150); });
  var h = +location.hash.slice(1); if (location.hash.length > 1 && T[h]) type(h); else if (PG[h] && (h !== -5 || DATA.as)) PG[h](); else overview();
})();
'@
    $data = [ordered]@{ a = $SourceHeading; b = $DestinationHeading; la = $SourceLabel; lb = $DestinationLabel; move = [bool]$Migration; notes = [string[]]@($Notes); hidden = $Page.hidden; rest = [object[]]@($Page.rest); score = $Page.score; twice = [object[]]@($Page.twice); old = [object[]]@($Page.old); as = $Page.as; t = $Page.t; none = $Page.none; desc = $Page.desc; text = $Page.text }
    # '<' never appears raw inside the script element, so no value can close it or open a comment.
    $json = (ConvertTo-Json -InputObject $data -Depth 100 -Compress).Replace('<', '\u003c').Replace([string][char]0x2028, '\u2028').Replace([string][char]0x2029, '\u2029')
    $encode = { param($Text) [System.Net.WebUtility]::HtmlEncode($Text) }
    @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(& $encode $Title)</title>
<style>
$css
</style>
</head>
<body>
<header><div class="wrap"><div><h1>$(& $encode $Title)</h1><p>$(& $encode $Subtitle)</p><p class="meta">Made on $([datetime]::UtcNow.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture))</p></div><button type="button" id="theme" aria-label="Switch between light and dark mode"><svg class="sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.2"/><path d="M12 2.5v2.4M12 19.1v2.4M2.5 12h2.4M19.1 12h2.4M5.3 5.3 7 7M17 17l1.7 1.7M18.7 5.3 17 7M7 17l-1.7 1.7"/></svg><svg class="moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 14.2A8.2 8.2 0 0 1 9.8 4a8.2 8.2 0 1 0 10.2 10.2Z"/></svg></button></div></header>
<main class="wrap"><div class="lay"><nav aria-label="Products and policy types"><input id="q" type="search" placeholder="Search a setting, value or policy" aria-label="Search all differences"><label>Show<select id="only"></select></label><div id="tree"></div></nav><div id="out" tabindex="-1"></div></div></main>
<footer class="wrap">Made with InforcerCommunity. Community project by Roy Klooster, not an official inforcer product. <a href="https://github.com/royklo/InforcerCommunity/issues" target="_blank" rel="noopener">Report a problem</a>.</footer>
<button type="button" id="up" hidden>Back to top</button>
<script>var DATA=$json;</script>
<script>
$script
</script>
</body>
</html>
"@
}
