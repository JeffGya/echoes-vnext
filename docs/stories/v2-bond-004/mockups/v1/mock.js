'use strict';
/* V2-BOND-004 mockup v1. Static placeholders. Every player-facing text is a WORKING LABEL, agent-written. */
(function () {
  var COL = { ground: '#120E0C', band: '#1A271E', parch: '#F3E7D3', card: '#E0D5C3', ink: '#3D2817', deep: '#5C4020', gold: '#D4AF37', tan: '#C8A96E', cream: '#F5F1E7', btn: '#E6D6B8' };
  var TIERS = ['Familiar', 'Friendly', 'Trusted', 'Bonded', 'Kindred'];
  var ECHO = { K: { n: 'Kweku', c: '#46566B' }, Y: { n: 'Yaw', c: '#6B4A46' }, E: { n: 'Efua', c: '#4A6B52' }, A: { n: 'Ama', c: '#6B5F46' } };
  var SCREENS = [
    ['S1', 'The stop, choice bar'], ['S2', 'Leans on cards'], ['S3', 'Bond line'], ['S4', 'Waiting arch'],
    ['S5', 'Benched, dead, disabled'], ['S6', 'Beats'], ['S7', 'Rescue cost'], ['S8', 'Forced early leave'],
    ['S9', 'Party bond rows'], ['S10', 'Resolve reasons'], ['S11', 'Undecided options'], ['S12', 'Sizes and contrast']
  ];
  /* share of height (or width for btnW, or of card height for drop), floor, cap, basis */
  var SH = {
    barH: [0.105, 72, 112, 'H'], btnH: [0.081, 56, 72, 'H'], btnW: [0.14, 168, 260, 'W'], cardH: [0.08, 56, 96, 'H'],
    drop: [0.06, 3, 8, 'card'], costIc: [0.032, 20, 32, 'H'], lean: [0.033, 24, 40, 'H'], glyph: [0.055, 32, 56, 'H'],
    bl1: [0.0028, 2, 4, 'H'], bl2: [0.0049, 3, 6.5, 'H'], bl3: [0.0069, 4, 9, 'H'], bl4: [0.009, 5, 11.5, 'H'], bl5: [0.0111, 6, 14, 'H'],
    notch: [0.014, 8, 20, 'H'], rowH: [0.075, 52, 84, 'H'], softH: [0.10, 72, 128, 'H'], travel: [0.06, 24, 64, 'H']
  };
  var SH_LABEL = {
    barH: 'Choice bar height', btnH: 'Choice button height', btnW: 'Choice button width (share of width)', cardH: 'Echo card height',
    drop: 'Benched drop (share of card height)', costIc: 'Cost icon', lean: 'Lean mark', glyph: 'Stop glyph on card',
    bl1: 'Bond line, Familiar', bl2: 'Bond line, Friendly', bl3: 'Bond line, Trusted', bl4: 'Bond line, Bonded', bl5: 'Bond line, Kindred',
    notch: 'Notch width', rowH: 'Party bond row height', softH: 'Soft-defeat strip', travel: 'Cost chip travel'
  };
  var PACKS = {
    poor: { name: 'Poor pack', stand: 1, ase: 22, ek: 2, hp: 90, band: 'light' },
    empty: { name: 'Empty pack', stand: 1, ase: 0, ek: 0, hp: 90, band: 'light' },
    heavy: { name: 'Heavy pack', stand: 6, ase: 156, ek: 18, hp: 140, band: 'heavy' },
    s9: { name: 'Standing 9', stand: 9, ase: 408, ek: 48, hp: 180, band: 'severe' }
  };
  var PCT = { light: 0.10, heavy: 0.15, severe: 0.25 };
  var BANDNAME = { light: 'light cost', heavy: 'heavy cost', severe: 'severe cost' };
  var BEATS = { rescue: 0.85, abandon: 0.5, turnback: 0.6 };
  var GUARD = 0.30;

  var $ = function (s) { return document.querySelector(s); };
  var clamp = function (v, a, b) { return Math.max(a, Math.min(b, v)); };
  var lerp = function (a, b, t) { return a + (b - a) * t; };
  var ease = function (t) { return 1 - Math.pow(1 - clamp(t, 0, 1), 3); };
  var R1 = function (v) { return Math.round(v * 10) / 10; };

  /* ---------- state ---------- */
  var reducedPref = false;
  try { reducedPref = window.matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) {}
  var DEF = { s: 'S1', size: '1280', cb: 'none', mo: reducedPref ? 'reduced' : 'full', speed: '1', tier: '3', lean: 'mix', pack: 'poor', out: 'none', fit: 'fit', notes: '1', test: '0', shot: '0', t: '0' };
  var choices = { a: '', b: '', c: '' };
  var ledgerOpen = false;
  var S = null, anim = null, guardTimer = null;

  function parse() {
    var o = {}, k;
    for (k in DEF) o[k] = DEF[k];
    location.hash.replace(/^#/, '').split('&').forEach(function (p) {
      var kv = p.split('=');
      if (kv[0] && kv[1] !== undefined && kv[0] in DEF) o[kv[0]] = decodeURIComponent(kv[1]);
    });
    return o;
  }
  function setHash(patch) {
    var o = parse(), k;
    for (k in patch) o[k] = patch[k];
    var h = Object.keys(o).map(function (key) { return key + '=' + encodeURIComponent(o[key]); }).join('&');
    if (location.hash.replace(/^#/, '') === h) render(); else location.hash = h;
  }

  /* ---------- sizes ---------- */
  function profile(sizeKey) { return sizeKey === '1920' ? { W: 1920, H: 1080 } : sizeKey === '960' ? { W: 960, H: 540 } : { W: 1280, H: 720 }; }
  function sz(key, P, cardH) {
    var d = SH[key], b = d[3] === 'W' ? P.W : d[3] === 'card' ? (cardH || sz('cardH', P)) : P.H;
    return R1(clamp(d[0] * b, d[1], d[2]));
  }
  function bw(tier, P) { return sz('bl' + clamp(tier, 1, 5), P); }

  /* ---------- cost model ---------- */
  function cost(pk) {
    var p = PACKS[pk];
    var ase = p.ase > 0 ? Math.max(1, Math.ceil(p.ase * PCT[p.band] - 1e-9)) : 0;
    var ek = Math.floor(p.ek * PCT[p.band] + 1e-9);
    var hp = Math.min(Math.max(1, Math.round(p.hp * 0.03)), p.hp - 1);
    return { ase: ase, ek: ek, hp: hp };
  }
  function model(st) {
    var p = PACKS[st.pack], c = cost(st.pack);
    var m = { ase: p.ase, ek: p.ek, tier: +st.tier, nick: false, benched: false, hand: true, tending: false, cost: c };
    if (st.out === 'rescue') { m.ase -= c.ase; m.ek -= c.ek; m.tier = Math.min(5, m.tier + 1); m.tending = true; m.hand = false; }
    else if (st.out === 'abandon') { m.tier = Math.max(1, m.tier - 1); m.nick = true; m.benched = true; m.hand = false; }
    return m;
  }

  /* ---------- icons ---------- */
  function svg(w, h, vb, inner, extra) { return '<svg width="' + w + '" height="' + h + '" viewBox="' + vb + '" aria-hidden="true" ' + (extra || '') + '>' + inner + '</svg>'; }
  function coin(s) { return svg(s, s, '0 0 24 24', '<circle cx="12" cy="12" r="10" fill="' + COL.gold + '" stroke="' + COL.ink + '" stroke-width="2"/><circle cx="12" cy="12" r="5.5" fill="none" stroke="' + COL.ink + '" stroke-width="1.5"/>'); }
  function seed(s) { return svg(s, s, '0 0 24 24', '<path d="M12 2 L21 12 L12 22 L3 12 Z" fill="' + COL.cream + '" stroke="' + COL.ink + '" stroke-width="2"/>'); }
  function pause(s) { return svg(s, s, '0 0 24 24', '<circle cx="12" cy="12" r="11" fill="' + COL.cream + '" stroke="currentColor" stroke-width="2"/><rect x="7.5" y="6.5" width="3.2" height="11" fill="' + COL.ink + '"/><rect x="13.3" y="6.5" width="3.2" height="11" fill="' + COL.ink + '"/>'); }
  function spark(s) {
    var r = '', i, a;
    for (i = 0; i < 8; i++) { a = i * Math.PI / 4; r += '<line x1="' + R1(12 + 7.5 * Math.cos(a)) + '" y1="' + R1(12 + 7.5 * Math.sin(a)) + '" x2="' + R1(12 + 11 * Math.cos(a)) + '" y2="' + R1(12 + 11 * Math.sin(a)) + '" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>'; }
    return svg(s, s, '0 0 24 24', '<circle cx="12" cy="12" r="5" fill="none" stroke="currentColor" stroke-width="2.5"/>' + r);
  }
  function seat(s) { return svg(s, s, '0 0 24 24', '<rect x="3" y="9" width="18" height="5" rx="1" fill="' + COL.cream + '" stroke="currentColor" stroke-width="2"/><rect x="5" y="14" width="3" height="7" fill="currentColor"/><rect x="16" y="14" width="3" height="7" fill="currentColor"/>'); }
  function seatBar() { return svg(30, 12, '0 0 30 12', '<rect x="1" y="1" width="28" height="5" rx="1" fill="' + COL.cream + '" stroke="' + COL.ink + '" stroke-width="1.5"/><rect x="5" y="6" width="3" height="5" fill="' + COL.ink + '"/><rect x="22" y="6" width="3" height="5" fill="' + COL.ink + '"/>'); }
  function arrow(s, dir) { return svg(s, s, '0 0 24 24', dir === 'L' ? '<path d="M21 12H4 M11 5L4 12L11 19" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>' : '<path d="M3 12H20 M13 5L20 12L13 19" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'); }
  function hand(s) { return svg(s, s, '0 0 24 24', '<g fill="' + COL.cream + '" stroke="' + COL.ink + '" stroke-width="1.4" stroke-linejoin="round"><rect x="7" y="11" width="11" height="9" rx="2.5"/><rect x="7" y="4" width="2.8" height="9" rx="1.4"/><rect x="10.2" y="2.5" width="2.8" height="10" rx="1.4"/><rect x="13.4" y="3" width="2.8" height="10" rx="1.4"/><rect x="16.2" y="5" width="2.6" height="8" rx="1.3"/><path d="M7 14 L3.5 11.5 Q2.5 10.5 3.8 9.8 Q5 9.5 7 11.5 Z"/></g>'); }
  function chev(n, dir, s) {
    var w = 10 + 7 * (n - 1) + 4, i, p = '';
    for (i = 0; i < n; i++) {
      var x = 4 + i * 7;
      p += dir === 'R' ? '<polyline points="' + x + ',4 ' + (x + 8) + ',12 ' + x + ',20"/>' : '<polyline points="' + (w - x) + ',4 ' + (w - x - 8) + ',12 ' + (w - x) + ',20"/>';
    }
    return svg(Math.round(w * s / 24), s, '0 0 ' + w + ' 24', '<g fill="none" stroke="' + COL.ink + '" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">' + p + '</g>', 'class="chev"');
  }
  function wavy(s) { return svg(s, s, '0 0 24 24', '<path d="M2 9 Q5 5 8 9 T14 9 T22 9 M2 16 Q5 12 8 16 T14 16 T22 16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>'); }

  /* ---------- bond line ---------- */
  /* o: kind line|gap|cut|nick|dash, tier 1..5, w, ground parch|dark|card, bright, P, weight, ticks, col */
  function bond(o) {
    var P = o.P || S.P, kind = o.kind || 'line', tier = o.tier || 1;
    var t = o.weight || bw(tier, P);
    var bg = o.ground === 'dark' ? COL.band : o.ground === 'card' ? COL.card : o.ground === 'btn' ? COL.btn : COL.parch;
    var col = o.col || (o.ground === 'dark' ? (o.bright ? COL.cream : COL.tan) : COL.deep);
    var w = o.w, padV = Math.ceil(bw(5, P) / 2) + 1, pad = Math.ceil(t / 2) + 1, tickH = Math.round(bw(5, P) * 0.9) + 2;
    var tw = Math.max(1.5, R1(bw(1, P) * 0.9));
    var x0 = pad, x1 = w - pad, cx = w / 2;
    var n = o.ticks !== undefined ? o.ticks : (kind === 'line' || kind === 'nick' || kind === 'dash') ? tier - 1 : 0;
    var arc = (kind === 'line' || kind === 'nick' || kind === 'dash');
    var sag = arc ? clamp(Math.round(w * 0.05), 2, 8) : 0;
    var y0 = tickH + 4 + padV, hgt = y0 + sag + padV + 2, g = '';
    if (kind === 'gap') {
      var tg = bw(2, P), L = (x1 - x0) * 0.30;
      g += '<rect x="' + x0 + '" y="' + (y0 - tg / 2) + '" width="' + L + '" height="' + tg + '" fill="' + col + '"/><rect x="' + (x1 - L) + '" y="' + (y0 - tg / 2) + '" width="' + L + '" height="' + tg + '" fill="' + col + '"/>';
    } else if (kind === 'cut') {
      var tc = bw(3, P), gap = (x1 - x0) * 0.10, v = Math.min(tc * 0.7, gap * 0.9);
      g += '<polygon points="' + x0 + ',' + (y0 - tc / 2) + ' ' + (cx - gap) + ',' + (y0 - tc / 2) + ' ' + (cx - gap - v) + ',' + y0 + ' ' + (cx - gap) + ',' + (y0 + tc / 2) + ' ' + x0 + ',' + (y0 + tc / 2) + '" fill="' + col + '"/>';
      g += '<polygon points="' + x1 + ',' + (y0 - tc / 2) + ' ' + (cx + gap) + ',' + (y0 - tc / 2) + ' ' + (cx + gap + v) + ',' + y0 + ' ' + (cx + gap) + ',' + (y0 + tc / 2) + ' ' + x1 + ',' + (y0 + tc / 2) + '" fill="' + col + '"/>';
    } else {
      var dash = kind === 'dash' ? ' stroke-dasharray="' + R1(6 * P.H / 720) + ' ' + R1(4 * P.H / 720) + '"' : '';
      g += '<path d="M' + x0 + ' ' + y0 + ' Q' + cx + ' ' + (y0 + 2 * sag) + ' ' + x1 + ' ' + y0 + '" fill="none" stroke="' + col + '" stroke-width="' + t + '" stroke-linecap="' + (kind === 'dash' ? 'butt' : 'round') + '"' + dash + '/>';
      var sp = Math.min(6, (w * 0.5) / Math.max(1, n)), i, x, u, y;
      for (i = 0; i < n; i++) {
        x = cx + (i - (n - 1) / 2) * sp; u = (x - x0) / (x1 - x0); y = y0 + 4 * sag * u * (1 - u);
        g += '<line x1="' + R1(x) + '" y1="' + R1(y - t / 2 - 1) + '" x2="' + R1(x) + '" y2="' + R1(y - t / 2 - 1 - tickH + 4) + '" stroke="' + col + '" stroke-width="' + tw + '"/>';
      }
      if (kind === 'nick') {
        var nn = clamp(sz('notch', P) / 2, 3, 10), ny = y0 + sag - t / 2, depth = Math.max(1.2, t * 0.7);
        nn = Math.min(nn, w * 0.12);
        g += '<polygon points="' + (cx - nn) + ',' + (ny - 0.6) + ' ' + cx + ',' + R1(ny + depth) + ' ' + (cx + nn) + ',' + (ny - 0.6) + '" fill="' + bg + '"/>';
      }
    }
    return svg(w, hgt, '0 0 ' + w + ' ' + hgt, g, 'class="bond" role="img" aria-label="' + (kind === 'gap' ? 'rival gap' : kind === 'cut' ? 'cut bond' : TIERS[tier - 1] + ' bond' + (kind === 'nick' ? ', left behind' : kind === 'dash' ? ', preview' : '')) + '"');
  }

  /* ---------- echo card ---------- */
  function ecard(o) {
    var e = ECHO[o.id], st = o.state || 'normal', cls = 'ecard' + (st !== 'normal' ? ' ' + st : '');
    var h = '<div class="' + cls + '" data-echo="' + o.id + '">';
    if (st === 'benched') h += '<span class="seatbadge">' + seat(14) + 'Sitting out</span>';
    h += '<div class="por" style="background:' + e.c + ';transform:rotate(' + (o.tilt || 0) + 'deg)">' + e.n[0] + (st === 'benched' ? '<span class="seatbar">' + seatBar() + '</span>' : '') + '</div>';
    h += '<div class="tx"><div class="r1"' + (o.hand ? ' style="justify-content:flex-start"' : '') + '><b>' + e.n + '</b>';
    if (o.lean) h += chev(o.lean.n, o.lean.dir, S.Z.lean);
    if (o.hand) h += hand(S.Z.lean);
    h += '</div><div class="r2">' + (o.chip === '' ? '' : '<span class="chip">' + (o.chip || 'Steady') + '</span>') + (o.bondHtml || '') + '</div></div>';
    if (o.glyph) h += '<div class="gl waiting"><span class="ring"></span><img src="art/stop_held_up.png" alt="Stop mark, waiting"></div>';
    return h + '</div>';
  }
  function leanFor(id, S0) {
    var idx = { K: 0, Y: 1, E: 2, A: 3 }[id], toward = idx < 2 ? 'R' : 'L', away = toward === 'R' ? 'L' : 'R', k = S0.lean, lv, dr;
    if (k === 'none') return null;
    if (k === 'mix') { var mx = { K: [2, toward], Y: [1, away], A: [1, toward] }[id]; if (!mx) return null; lv = mx[0]; dr = mx[1]; }
    else { var q = k.split('-'); lv = q[0] === 's' ? 1 : 2; dr = q[1] === 'toward' ? toward : away; }
    return { n: lv, dir: dr, tilt: (dr === 'R' ? 1 : -1) * (lv === 1 ? 6 : 12) };
  }
  function leanCard(id, S0, extra) {
    var ln = leanFor(id, S0), o = { id: id, chip: extra.chip, bondHtml: extra.bondHtml, state: extra.state };
    if (ln) { o.lean = { n: ln.n, dir: ln.dir }; o.tilt = ln.tilt; }
    return ecard(o);
  }
  function pairBond(kind, tier, w, ground, nick) { return bond({ kind: nick ? 'nick' : kind, tier: tier, w: w, ground: ground || 'card' }); }

  /* ---------- S1 board ---------- */
  function tokens(st, outcome) {
    var cols = outcome === 'rescue' ? { K: 4, Y: 5, A: 6 } : { K: 5, Y: 6, A: 7 }, h = '', k;
    for (k in cols) h += '<div class="tok" style="left:' + ((cols[k] + 0.5) * 100 / 11) + '%;top:50%;width:' + R1(S.Z.cardH * 0.8) + 'px;height:' + R1(S.Z.cardH * 0.8) + 'px;transform:translate(-50%,-50%)">' + k + '</div>';
    h += '<div class="tok' + (outcome === 'none' ? ' ringed' : '') + '" style="left:' + (3.5 * 100 / 11) + '%;top:50%;width:' + R1(S.Z.cardH * 0.8) + 'px;height:' + R1(S.Z.cardH * 0.8) + 'px;transform:translate(-50%,-50%);background:#4A6B52">E</div>';
    return h;
  }
  function cells() {
    var h = '', c, r;
    for (r = 0; r < 3; r++) for (c = 0; c < 11; c++) {
      var cls = 'cell' + (r === 1 ? ' path' : '') + ((r === 1 && c === 3) || (r === 0 && c === 3) || (r === 2 && c === 2) ? ' burn' : '');
      h += '<div class="' + cls + '" style="left:' + (c * 100 / 11) + '%;top:' + (r * 100 / 3) + '%;width:' + (100 / 11) + '%;height:' + (100 / 3) + '%"></div>';
    }
    return h;
  }
  function hudHtml(m, rise) {
    var p = PACKS[S.pack];
    var h = '<div class="hud" aria-label="Pack"><span class="res">' + coin(S.Z.costIc) + 'Ase <b>' + m.ase + '</b></span><span class="res">' + seed(S.Z.costIc) + 'Ekwan <b>' + m.ek + '</b></span>';
    if (rise) {
      var t = (m.cost.ase > 0 ? '<span class="chipfloat rise" style="left:64px;bottom:calc(100% + 4px)">' + coin(S.Z.costIc) + '-' + m.cost.ase + '</span>' : '');
      if (m.cost.ase === 0 && m.cost.ek === 0) t = '<span class="chipfloat rise" style="left:64px;bottom:calc(100% + 4px)">' + coin(S.Z.costIc) + '0</span>';
      h += t;
      if (m.cost.ek > 0) h += '<span class="chipfloat rise" style="left:190px;bottom:calc(100% + 4px)">' + seed(S.Z.costIc) + '-' + m.cost.ek + '</span>';
    }
    return h + '</div>';
  }
  function costRescue(m) { var c = m.cost; return '<span>' + coin(S.Z.costIc) + (c.ase ? '-' + c.ase : '0') + '</span><span>' + pause(S.Z.costIc) + 'Rest</span><span>' + spark(S.Z.costIc) + '-' + c.hp + '</span>'; }
  function costAbandon(m) {
    var t = Math.max(1, m.tier - 1);
    return '<span>' + seat(S.Z.costIc) + 'Sits out</span><span>' + bond({ kind: 'line', tier: t, ticks: 0, w: 20, ground: 'btn', P: S.P }) + 'Thinner</span>';
  }
  function choiceBar(m) {
    return '<div class="cbar" role="group" aria-label="Efua needs help">' +
      '<div class="minie"><div class="minip" style="background:' + ECHO.E.c + '">E</div><span>Efua</span>' + hand(S.Z.lean) + '</div>' +
      '<div class="dist">Efua is hurt. She can\'t keep up.</div>' +
      '<div class="cbtns"><button class="cbtn back guarding" data-act="back" aria-label="Go back for Efua">' +
      '<span class="lab">' + arrow(22, 'L') + 'Go back</span><span class="cost">' + costRescue(m) + '</span><i class="guard"></i></button>' +
      '<button class="cbtn keep guarding" data-act="keep" aria-label="Keep going without Efua"><span class="lab">Keep going' + arrow(22, 'R') + '</span><span class="cost">' + costAbandon(m) + '</span><i class="guard"></i></button></div></div>';
  }
  function s1() {
    var m = model(S), out = S.out;
    var h = '<div class="board" style="margin-top:12px">' + cells() + tokens(S, out) + hudHtml(m, out === 'rescue') + '</div>';
    var kb = pairBond('line', m.tier, 56, 'card', m.nick), yb = bond({ kind: 'gap', w: 56, ground: 'card' });
    var ef = ecard({ id: 'E', chip: out === 'rescue' ? 'Shaky' : 'Hurt', state: m.benched ? 'benched' : 'normal', hand: m.hand, glyph: out === 'none' });
    h += '<div class="pstrip" style="padding-top:calc(var(--glyph) * .5 + 6px)">' +
      leanCard('K', S, { chip: 'Steady', bondHtml: kb }) + leanCard('Y', S, { chip: 'Tense', bondHtml: yb }) + ef + leanCard('A', S, { chip: 'Calm' }) + '</div>';
    h += '<div class="advrow">';
    if (out === 'none') h += choiceBar(m) + '<span class="sp"></span><div class="adv" aria-disabled="true">' + pause(S.Z.costIc) + 'Waiting</div>';
    else if (out === 'rescue') h += '<span class="sp"></span><div class="adv live">' + pause(S.Z.costIc) + 'Rest a moment</div>';
    else h += '<span class="sp"></span><div class="adv live">Advance</div>';
    return h + '</div>';
  }
  function s1Notes() {
    return ['Board is fully visible: no scrim, no blur, no dim. Efua\'s token has one gold ring (3 px outline, 7.4:1 on the dark board).',
      'The bar sits in the Advance row, width at most 62 % of the frame width. The Advance button stays, disabled, with a pause icon and "Waiting".',
      'Buttons have EQUAL weight (D-53): same fill, same edge, same size. Only the arrow differs. Order is fixed: Go back, then Keep going. Plain arrows, no Sankofa.',
      'Each button shows its own cost on one line. Rescue: coin, pause, spark ring. Abandon: seat, thinner bond line. (Ekwan share shows in S7, not on the bar. See README, undecided.)',
      'Input guard 0.30 s: an ink underline fills across each button. No focus during the guard. Then focus lands on Go back (D-52). Click either button to play the outcome. Use "Outcome: none" to replay.',
      'Cards: lean chevrons (one slight, two strong) plus portrait tilt. Kweku and Yaw have a bond line to Efua; Ama has no line (pair not met, D-22). Yaw shows the rival gap mark.',
      'Efua\'s card carries the open-hand mark and the arch with its gold ring (breathes, or static ring when motion is reduced).'];
  }

  /* ---------- S2 ---------- */
  function s2() {
    var variants = [['none', 'No lean'], ['s-toward', 'Slight, toward the rescue'], ['g-toward', 'Strong, toward the rescue'], ['s-away', 'Slight, keep going'], ['g-away', 'Strong, keep going']], h = '<div class="sheet"><h3>Leans on Echo cards. Left: colour. Right: greyscale (forced).</h3>', col = '', gry = '';
    variants.forEach(function (v) {
      var Sx = { lean: v[0] };
      var pair = '<div class="cell-lbl">' + v[1] + '</div><div style="display:flex;gap:10px;padding-top:calc(var(--glyph) * .5 + 6px)">' +
        leanCard('K', Sx, { chip: 'Steady', bondHtml: pairBond('line', +S.tier, 56, 'card') }) + ecard({ id: 'E', chip: 'Hurt', hand: true, glyph: true }) + '</div>';
      col += '<div class="col" style="border-top:1px solid #3b362e;padding-top:4px">' + pair + '</div>'; gry += '<div class="col" style="border-top:1px solid #3b362e;padding-top:4px">' + pair + '</div>';
    });
    h += '<div class="row" style="gap:28px"><div class="col" style="gap:6px">' + col + '</div><div class="col gscale" style="gap:6px">' + gry + '</div></div>';
    return h + '</div>';
  }
  function s2Notes() { return ['Chevron count is the level: one is slight, two is strong. Direction points at Efua (rescue) or away from her (keep going). The portrait also tilts 6 or 12 degrees the same way.', 'No hue carries the lean. The greyscale column must read the same as the colour column.', 'The lean mark is ' + S.Z.lean + ' px (3.3 % of height, floor 24, cap 40).']; }

  /* ---------- S3 ---------- */
  var VARIANTS = [
    { id: 't1', name: 'Familiar', kind: 'line', tier: 1 }, { id: 't2', name: 'Friendly', kind: 'line', tier: 2 }, { id: 't3', name: 'Trusted', kind: 'line', tier: 3 },
    { id: 't4', name: 'Bonded', kind: 'line', tier: 4 }, { id: 't5', name: 'Kindred', kind: 'line', tier: 5 },
    { id: 'gap', name: 'Rival gap', kind: 'gap', tier: 2 }, { id: 'cut', name: 'Cut', kind: 'cut', tier: 3 },
    { id: 'nick', name: 'Left behind', kind: 'nick', tier: 3 }, { id: 'dash', name: 'Preview', kind: 'dash', tier: 3 }
  ];
  var SHORT = { t1: 'Fam', t2: 'Fri', t3: 'Tru', t4: 'Bon', t5: 'Kin', gap: 'Riv', cut: 'Cut', nick: 'Nick', dash: 'Dash' };
  function s3() {
    var h = '<div class="sheet" style="gap:10px"><h3>Bond line: five weights for five friend tiers, plus rival gap, cut, left-behind nick and preview (dashed)</h3><div class="row" style="gap:10px">', w = 112;
    VARIANTS.forEach(function (v) {
      h += '<div class="col" style="width:' + (w + 8) + 'px;gap:4px"><div class="cell-lbl">' + v.name + '</div><div class="ground-parch" style="padding:4px 4px">' + bond({ kind: v.kind, tier: v.tier, w: w, ground: 'parch' }) + '</div><div class="ground-dark" style="padding:4px 4px">' + bond({ kind: v.kind, tier: v.tier, w: w, ground: 'dark' }) + '</div></div>';
    });
    h += '</div><div class="row" style="gap:28px;align-items:flex-end"><div class="col"><div class="cell-lbl">Thread rope, same scale (real art, copied read-only)</div><div class="row" style="gap:14px;align-items:flex-end"><div class="rope" role="img" aria-label="Thread rope, vertical"></div><div class="col"><div class="ropeh"><img src="art/rope.png" alt="Thread rope, turned flat" width="67" height="542"></div><div class="ground-parch" style="padding:4px;width:208px">' + bond({ kind: 'line', tier: 5, w: 200, ground: 'parch' }) + '</div><div class="cell-lbl">Kindred bond line, same px</div></div></div></div>';
    var small = '', gsmall = '';
    VARIANTS.forEach(function (v) { var cell = '<div class="col" style="align-items:center;gap:2px"><div class="ground-parch" style="padding:2px 0;width:32px;display:flex;justify-content:center">' + bond({ kind: v.kind, tier: v.tier, w: 28, ground: 'parch' }) + '</div><div style="font-size:14px">' + SHORT[v.id] + '</div></div>'; small += cell; gsmall += cell; });
    h += '<div class="col"><div class="cell-lbl">28 px wide (true size). Colour, then greyscale</div><div class="row" style="gap:6px;flex-wrap:nowrap">' + small + '</div><div class="row gscale" style="gap:6px;flex-wrap:nowrap">' + gsmall + '</div></div></div></div>';
    return h;
  }
  function s3Notes() {
    return ['FIVE weights (D-53). At 1280x720 the line weights are ' + [1, 2, 3, 4, 5].map(function (t) { return bw(t, S.P); }).join(', ') + ' px. Tick count is extra cue: Familiar 0 ticks, Friendly 1, Trusted 2, Bonded 3, Kindred 4. The tier name is the third cue.',
      'Rival gap: two flat stubs. Cut: two stubs with V ends and a wider gap. Left behind: whole line with a V bite in the top edge. Preview: dashed, same weight.',
      'The rope is thick (67 art px), twisted, tinted and vertical. The bond line is one smooth stroke, 2 to 12 px, no tassel, no bead, no hue.',
      'FINDING: at 28 px, Familiar and Friendly differ by about 1.5 px of weight. Ticks (0 against 1) carry the difference. Read the 28 px strip and decide if this is enough (D-53 asks the artist to report if it is not).',
      'FINDING: the V bite on a Familiar line is only about 1.5 px deep at 1280x720. It reads weakly. Options in README.'];
  }

  /* ---------- S4 ---------- */
  function glx(src, mode, size, ground) {
    var bg = ground === 'dark' ? COL.band : COL.parch;
    return '<div class="col" style="align-items:center;gap:4px"><div style="background:' + bg + ';padding:14px;border-radius:8px;border:2px solid ' + (ground === 'dark' ? 'rgba(200,169,110,.6)' : 'rgba(160,125,62,.72)') + '"><div class="gl ' + (mode === 'wait' ? 'waiting' : mode === 'static' ? 'waiting' : '') + '" style="position:relative;width:' + size + 'px;height:' + size + 'px;display:flex;align-items:center;justify-content:center"><span class="ring" style="' + (mode === 'none' ? 'display:none;' : mode === 'static' ? 'animation:none;opacity:1;' : '') + '"></span><img src="art/' + src + '.png" style="width:100%;height:100%;position:relative;z-index:1;' + (mode === 'static' ? 'animation:none;' : '') + '" alt=""></div></div></div>';
  }
  function s4() {
    var h = '<div class="sheet"><h3>Waiting arch: the one arch glyph plus a gold ring. No new glyph shape (D-11)</h3>';
    ['parch', 'dark'].forEach(function (g) {
      h += '<div class="row" style="gap:16px;align-items:flex-end"><div class="cell-lbl" style="width:120px">' + (g === 'parch' ? 'On parchment' : 'On the dark band') + '</div>' +
        '<div class="col" style="align-items:center">' + glx('stop_held_up', 'none', 96, g) + '<div class="cell-lbl">Arch, not waiting</div></div>' +
        '<div class="col" style="align-items:center">' + glx('stop_held_up', 'wait', 96, g) + '<div class="cell-lbl">Waiting (breath' + (S.mo === 'reduced' ? ', paused: reduced motion' : '') + ')</div></div>' +
        '<div class="col" style="align-items:center">' + glx('stop_held_up', 'static', 96, g) + '<div class="cell-lbl">Waiting, static ring (reduced motion)</div></div>' +
        '<div class="col" style="align-items:center">' + glx('stop_held_up', 'static', 40, g) + '<div class="cell-lbl">Card size, static</div></div></div>';
    });
    h += '<div class="row" style="gap:10px"><div class="cell-lbl" style="width:120px">Six live glyphs, for contrast</div>';
    ['stop_arrived_at', 'stop_capacity_spent', 'stop_interrupted', 'stop_no_route', 'stop_paused_to_read', 'stop_spotted_ahead'].forEach(function (n) { h += '<div class="glyphcell">' + glx(n, 'none', 64, 'dark') + n.replace('stop_', '').replace(/_/g, ' ') + '</div>'; });
    return h + '</div></div>';
  }
  function s4Notes() { return ['The arch does not change. The waiting state is a ring (3 px, gold) and, in full motion, a 1.6 s breath: glyph scale 1.00 to 1.06, ring alpha 0 to 0.35. The breath stops when the player answers.', 'Reduced motion: no breath. A static ring stays round the glyph while waiting. The ring is the cue, not the motion.', 'Art: stop_held_up.png and the six live glyphs are copied read-only from assets/ui/stage_stop_glyphs/. The arch has a heavy outline and no halo (v3 finding), so on the dark band the ring does the lifting.']; }

  /* ---------- S5 ---------- */
  function erow(id, state, chip) {
    var e = ECHO[id];
    return '<div class="brow" style="width:420px;position:relative"><div class="minip" style="background:' + e.c + ';' + (state === 'dead' ? 'filter:brightness(.45);' : '') + '">' + e.n[0] + (state === 'benched' ? '<span style="position:absolute;left:50%;bottom:-8px;transform:translateX(-50%)">' + seatBar() + '</span>' : '') + '</div><span class="nm">' + e.n + '</span><span class="chip">' + chip + '</span>' +
      (state === 'benched' ? '<span class="seatbadge" style="position:static;margin-left:auto;display:flex;align-items:center;gap:4px;background:' + COL.ink + ';color:' + COL.cream + ';padding:0 8px 0 5px;border-radius:8px 3px 8px 3px;font:14px/22px Georgia,serif;height:22px">' + seat(14) + 'Sitting out</span>' : '') + '</div>';
  }
  function s5() {
    var P = S.P, h = '<div class="sheet" style="gap:12px"><h3>Benched is not dead and not disabled (D-36, D-41, D-54). Colour, then greyscale.</h3>';
    function strip(cls) {
      return '<div class="row ' + cls + '" style="gap:12px;padding-top:calc(var(--glyph) * .5 + 4px)"><div class="col"><div class="cell-lbl">Normal</div>' + ecard({ id: 'K', chip: 'Steady', bondHtml: bond({ kind: 'line', tier: 3, w: 56, ground: 'card' }) }) + '</div>' +
        '<div class="col"><div class="cell-lbl">Benched: alive, sits out</div>' + ecard({ id: 'E', chip: 'Hurt', state: 'benched', bondHtml: bond({ kind: 'nick', tier: 2, w: 56, ground: 'card' }) }) + '</div>' +
        '<div class="col"><div class="cell-lbl">Dead (combat dim)</div>' + ecard({ id: 'Y', chip: '', state: 'dead' }) + '</div>' +
        '<div class="col"><div class="cell-lbl">Disabled (control)</div>' + ecard({ id: 'A', chip: 'Calm', state: 'disabled' }) + '</div></div>';
    }
    h += strip('') + strip('gscale');
    h += '<div class="row" style="gap:20px;align-items:flex-start"><div class="col"><div class="cell-lbl">Party screen row</div>' + erow('E', 'benched', 'Hurt') + '</div><div class="col"><div class="cell-lbl">Resolve card list</div>' + erow('E', 'benched', 'Hurt') + erow('K', 'normal', 'Steady') + '</div>';
    var tk = function (l, cls, dim) { return '<div class="tok ' + cls + '" style="position:relative;display:inline-flex;margin-right:8px;width:44px;height:44px;' + (dim ? '' : '') + '">' + l + '</div>'; };
    h += '<div class="col"><div class="cell-lbl">Next fight: combat board (no ghost token for a benched Echo)</div><div style="background:#1c1510;border-radius:8px;padding:10px;display:flex;align-items:center">' + tk('K', '') + tk('A', '') + tk('Y', 'dead') + '<span style="font-size:14px;color:' + '#C8A96E">Efua: no token</span></div>' +
      '<div class="cell-lbl">Fight entry card list (seat badge shows here only)</div><div style="display:flex;gap:8px;padding-top:20px">' + ecard({ id: 'K', chip: 'Steady' }).replace('class="ecard"', 'class="ecard" style="width:200px"') + '</div></div></div></div>';
    return h;
  }
  function s5Notes() {
    return ['Benched: full colour, full alpha. It has a seat bar under the portrait, an ink edge (the others have a gold edge), an ink badge "Sitting out", a striped card ground and a small drop (' + R1(sz('drop', S.P)) + ' px). The emotion chip stays live.', 'Dead (combat): the portrait is dimmed and the chip is gone. Disabled: the whole card is at 45 % alpha and desaturated. A dimmed card means disabled. A seat means benched.',
      'D-54: the benched card must look clearly different. The drop alone is only ' + R1(sz('drop', S.P)) + ' px, so the ink badge, ink edge and stripes do the work. Check in the greyscale row.', 'D-54: no board token for a benched Echo. The seat badge shows on the fight-entry card list only.'];
  }

  /* ---------- S6 beats ---------- */
  function beatScene(kind, t) {
    var P = S.P, m0 = +S.tier, h = '<div class="bs">';
    var weight, ticks, col = COL.tan, nick = false, benchedLook = false, handOn = true, drop = 0, chipPos = null, sparkOn = false;
    if (kind === 'rescue') {
      var tn = Math.min(5, m0 + 1), g = ease(t / 0.4);
      weight = lerp(bw(m0, P), bw(tn, P), g); ticks = (t / 0.4 > 0.5 ? tn : m0) - 1;
      var br = t < 0.4 ? t / 0.4 : Math.max(0, 1 - (t - 0.4) / 0.6); col = br > 0.5 ? COL.cream : COL.tan;
      handOn = t < 0.5; sparkOn = t > 0.2 && t < 0.7; chipPos = t > 0.4 ? { y: ease((t - 0.4) / 0.6), a: S.mo === 'reduced' ? 1 : 1 - clamp((t - 0.7) / 0.3, 0, 1) } : null;
    } else if (kind === 'abandon') {
      var ta = Math.max(1, m0 - 1), g2 = ease(t / 0.6);
      weight = lerp(bw(m0, P), bw(ta, P), g2); ticks = (t / 0.6 > 0.5 ? ta : m0) - 1; nick = t >= 0.3; benchedLook = t >= 0.5; drop = benchedLook ? sz('drop', P) : lerp(0, sz('drop', P), clamp((t - 0.2) / 0.3, 0, 1)); handOn = t < 0.5;
    } else { weight = bw(m0, P); ticks = m0 - 1; }
    var bl = bond({ kind: nick ? 'nick' : 'line', tier: kind === 'abandon' && t / 0.6 > 0.5 ? Math.max(1, m0 - 1) : m0, w: 120, ground: 'dark', weight: R1(weight), ticks: ticks, col: col });
    h += '<div class="mc" style="left:6px;top:10px"><div class="minip" style="background:' + ECHO.K.c + '">K</div>Kweku</div>';
    h += '<div class="mc' + (benchedLook ? ' benched' : '') + '" style="right:6px;top:' + (10 + drop) + 'px;' + (benchedLook ? 'border-color:' + COL.ink + ';background:repeating-linear-gradient(0deg,#E0D5C3 0 6px,#D3C5AD 6px 7px)' : '') + '"><div class="minip" style="background:' + ECHO.E.c + ';position:relative">E' + (benchedLook ? '<span style="position:absolute;left:50%;bottom:-7px;transform:translateX(-50%)">' + seatBar() + '</span>' : '') + '</div>Efua' + (handOn ? '<span style="position:absolute;right:6px;top:54px">' + hand(22) + '</span>' : '') + (benchedLook ? '<span style="position:absolute;right:-2px;top:-11px;background:' + COL.ink + ';color:' + COL.cream + ';font:12px/18px Georgia,serif;padding:0 6px;border-radius:6px 2px 6px 2px;white-space:nowrap">Sitting out</span>' : '') + '</div>';
    h += '<div style="position:absolute;left:110px;top:' + (22 - 8) + 'px;width:120px">' + bl + '</div>';
    if (sparkOn) h += '<div class="chipfloat" style="right:12px;top:66px;height:24px;font-size:14px;color:' + COL.ink + '">' + spark(18) + '-' + cost(S.pack).hp + '</div>';
    var tk = kind === 'turnback' ? lerp(0, -1, ease(t)) : 0, i;
    for (i = 0; i < 7; i++) h += '<div class="cellm" style="left:' + (8 + i * 46) + 'px"></div>';
    var party = ['K', 'Y', 'A'], base = kind === 'rescue' ? [3, 4, 5] : [4, 5, 6];
    h += '<div class="tkm" style="left:' + (8 + 3 * 46 + 10) + 'px;background:#4A6B52">E</div>';
    party.forEach(function (p, ix) { h += '<div class="tkm" style="left:' + (8 + (base[ix] + tk) * 46 + 10) + 'px">' + p + '</div>'; });
    if (chipPos) h += '<div class="chipfloat" style="left:' + 150 + 'px;bottom:' + (66 + chipPos.y * sz('travel', P) * 0.8) + 'px;height:24px;font-size:14px;opacity:' + R1(chipPos.a) + '">' + coin(18) + '-' + (cost(S.pack).ase || 0) + '</div>';
    return h + '</div>';
  }
  var BEATNAME = { rescue: 'Rescue (0.85 s)', abandon: 'Abandon (0.5 s)', turnback: 'Turn back (existing walk, reversed one cell, assumed 0.6 s)' };
  function s6() {
    var tNow = +S.t || 0, h = '<div class="sheet" style="gap:6px"><h3>Beats: frame strips (true timing) and a live panel. Reduced motion shows the first and last panel only.</h3>';
    h += '<div class="row" style="gap:10px;align-items:center"><button class="sheetbtn" data-act="play">Play beats</button><label style="font-size:14px">Scrub <input type="range" min="0" max="100" value="' + Math.round(tNow * 100) + '" data-act="scrub" style="width:260px"></label><span class="mutedtxt">t = ' + R1(tNow) + (S.mo === 'reduced' ? ' (reduced motion: Play cuts to the end state)' : '') + '</span></div>';
    ['rescue', 'turnback', 'abandon'].forEach(function (k) {
      var steps = S.mo === 'reduced' ? [0, 1] : [0, 0.25, 0.5, 0.75, 1], dur = BEATS[k];
      h += '<div class="cell-lbl">' + BEATNAME[k] + '</div><div class="beatrow">';
      steps.forEach(function (tt) { h += '<figure>' + beatScene(k, tt) + '<figcaption>' + Math.round(tt * dur * 100) / 100 + ' s</figcaption></figure>'; });
      h += '<figure class="live" data-kind="' + k + '">' + beatScene(k, tNow) + '<figcaption>Live, t ' + R1(tNow) + '</figcaption></figure></div>';
    });
    return h + '</div>';
  }
  function s6Notes() { return ['Rescue: the bond line grows one weight step and brightens, then settles. The coin chip rises ' + R1(sz('travel', S.P)) + ' px and fades. Efua\'s hand mark goes. Reduced motion: the end weight shows at once and the chip stays until the next Advance.', 'Abandon: the line thins one step, the V nick appears in a 0.12 s cut, Efua\'s card drops and gets the seat look.', 'Turn back: the party steps back one cell with the existing walk. No new motion. The panels are drawn at true line weights; the live panel follows the Scrub slider.', 'No shake of our own. Damage tick uses the existing hazard feedback (spark ring and "-N").'];}

  /* ---------- S7 ---------- */
  function pcol(key) {
    var p = PACKS[key], c = cost(key), a1 = p.ase - c.ase, e1 = p.ek - c.ek;
    return '<div class="ground-dark col" style="width:280px;gap:8px"><div style="font-size:16px"><b>' + p.name + '</b> <span class="mutedtxt">(' + BANDNAME[p.band] + ')</span></div>' +
      '<div class="row" style="gap:8px;align-items:center;font-size:16px">' + coin(S.Z.costIc) + 'Ase ' + p.ase + ' &rarr; <b>' + a1 + '</b>' + (c.ase ? '<span class="chipfloat" style="position:static;height:26px">' + coin(S.Z.costIc) + '-' + c.ase + '</span>' : '<span class="mutedtxt">no coin lost</span>') + '</div>' +
      '<div class="row" style="gap:8px;align-items:center;font-size:16px">' + seed(S.Z.costIc) + 'Ekwan ' + p.ek + ' &rarr; <b>' + e1 + '</b>' + (c.ek ? '<span class="chipfloat" style="position:static;height:26px">' + seed(S.Z.costIc) + '-' + c.ek + '</span>' : '<span class="mutedtxt">none lost</span>') + '</div>' +
      '<div class="row" style="gap:8px;align-items:center;font-size:16px;color:' + COL.cream + '">' + spark(S.Z.costIc) + ' Damage tick <span class="chipfloat" style="position:static;height:26px">' + spark(S.Z.costIc) + '-' + c.hp + '</span></div>' +
      '<div class="row" style="gap:8px;align-items:center"><div class="adv" style="width:100%;font-size:18px;height:48px">' + pause(S.Z.costIc) + 'Rest a moment</div></div>' +
      '<div class="mutedtxt" style="font-size:14px">Rescue still goes through.' + (p.ase === 0 ? ' Nothing to pay.' : '') + '</div></div>';
  }
  function s7() {
    var h = '<div class="sheet" style="gap:10px"><h3>Rescue cost: pack coins, tending pause, damage tick. No exposure stamp (D-38). Rescue is never refused (D-20).</h3><div class="row" style="gap:12px;flex-wrap:wrap">';
    ['poor', 'empty', 'heavy', 's9'].forEach(function (k) { h += pcol(k); });
    h += '</div><div class="row" style="gap:16px;align-items:flex-end"><div class="col"><div class="cell-lbl">Advance button: waiting, tending (rescue), normal</div><div class="row" style="gap:10px"><div class="adv">' + pause(S.Z.costIc) + 'Waiting</div><div class="adv live">' + pause(S.Z.costIc) + 'Rest a moment</div><div class="adv live">Advance</div></div></div>' +
      '<div class="col" style="padding-top:calc(var(--glyph) * .5)"><div class="cell-lbl">Efua after the tick</div><div class="row" style="position:relative">' + ecard({ id: 'E', chip: 'Shaky' }) + '<span class="chipfloat" style="right:8px;top:-14px">' + spark(S.Z.costIc) + '-' + cost(S.pack).hp + '</span></div></div></div></div>';
    return h;
  }
  function s7Notes() { return ['Pack readout before and after, with the "-N" chip. Ase takes at least 1 if any is held; Ekwan rounds down. A missing currency costs 0. (D-20)', 'Poor pack: small chip (3 coins, no Ekwan). Empty pack: no chip, "no coin lost". The rescue button stays live in both.', 'Standing 9: severe cost, the largest case in the table (102 Ase, 12 Ekwan from a pack of 408 and 48).', 'The tending pause shows as a pause icon on the Advance button ("Rest a moment"). It is a pause with no walk. There is no exposure stamp shown (D-38).', 'Cost bands and numbers come from p1-numbers.md (PROPOSED DEFAULTS). Numbers show on the pack chips only, not in sentences.']; }

  /* ---------- S8 ---------- */
  function s8() {
    var p = PACKS[S.pack], rolled = { a: Math.round(p.ase * 0.75), e: Math.round(p.ek * 0.75) };
    var rows = ['K', 'Y', 'E', 'A'].map(function (id) { return erow(id, 'benched', id === 'E' ? 'Hurt' : 'Tired').replace('width:420px', 'width:100%'); }).join('<div style="height:8px"></div>');
    var h = '<div class="sheet" style="justify-content:flex-start"><div class="resolve"><div class="softstrip" role="status"><span style="color:' + COL.deep + '">' + wavy(Math.round(S.Z.softH * 0.5)) + '</span><div><div class="t">The party pulled back.</div><div class="s">Nobody fell. They sat this one out.</div></div></div>';
    h += '<div>' + rows + '</div>';
    h += '<div class="reason" style="min-height:0;gap:14px"><span class="res" style="display:flex;align-items:center;gap:6px">' + coin(S.Z.costIc) + 'Ase ' + p.ase + ' &rarr; <b>' + rolled.a + '</b></span><span style="display:flex;align-items:center;gap:6px">' + seed(S.Z.costIc) + 'Ekwan ' + p.ek + ' &rarr; <b>' + rolled.e + '</b></span><span style="font-size:14px">Packs settled.</span></div>';
    h += '<div class="reason" style="gap:14px"><div style="position:relative;width:96px;height:' + Math.round(S.Z.softH * 0.9) + 'px;flex:none;overflow:hidden;background:#fff0;"><img src="art/ball_ready_compromised.png" alt="Thread, compromised" style="height:100%;display:block"></div><span style="color:' + COL.deep + '">' + wavy(26) + '</span><span>This stretch of the Thread is marked. It stays marked.</span></div>';
    return h + '</div></div>';
  }
  function s8Notes() { return ['The strip is parchment with a wavy double-line mark, ink on cream. No red, no black, no cross, no grave. Title and subtitle say the party withdrew and did not fall (D-27, D-35).', 'Every Echo is in a benched row. Each row has the seat bar and badge. Nobody is dimmed.', 'Packs settle by the early-leave roll (ANSWERS #87). The 75 % figure here is a placeholder, not the roll.', 'The Thread mark is the existing compromised Thread art (copied read-only). It is a lasting mark (D-40). Its look is not changed. Strip height is ' + R1(S.Z.softH) + ' px (10 % of height, floor 72, cap 128). No rank cap is shown (D-35).'];}

  /* ---------- S9 ---------- */
  function s9() {
    var m = model(S), P = S.P, w = 200;
    function prow(a, b, bondHtml, tn, benchedB) {
      var ea = ECHO[a], eb = ECHO[b];
      return '<div class="brow"><div class="minip" style="background:' + ea.c + '">' + ea.n[0] + '</div><span class="nm" style="width:80px">' + ea.n + '</span>' + bondHtml + '<span class="nm" style="width:80px;text-align:right">' + eb.n + '</span><div class="minip" style="background:' + eb.c + '">' + eb.n[0] + (benchedB ? '<span style="position:absolute;left:50%;bottom:-8px;transform:translateX(-50%)">' + seatBar() + '</span>' : '') + '</div><span class="tn">' + tn + '</span>' + (benchedB ? '<span style="display:flex;align-items:center;gap:4px;background:' + COL.ink + ';color:' + COL.cream + ';padding:0 8px 0 5px;border-radius:8px 3px 8px 3px;font:14px/22px Georgia,serif;height:22px;white-space:nowrap">' + seat(14) + 'Sitting out</span>' : '') + '</div>';
    }
    var h = '<div class="sheet" style="align-items:center"><div class="ground-parch col" style="width:min(70%,860px);gap:8px"><div style="font:600 24px Georgia,serif">The party, who knows who</div>';
    h += prow('K', 'Y', bond({ kind: 'line', tier: 2, w: w, ground: 'card' }), 'Friendly');
    h += prow('K', 'E', bond({ kind: m.nick ? 'nick' : 'line', tier: m.tier, w: w, ground: 'card' }), TIERS[m.tier - 1], m.benched);
    h += prow('K', 'A', bond({ kind: 'line', tier: 1, w: w, ground: 'card' }), 'Familiar');
    h += prow('Y', 'E', bond({ kind: 'gap', w: w, ground: 'card' }), 'Rival', m.benched);
    return h + '</div></div>';
  }
  function s9Notes() { return ['Rows exist for pairs that have met only (D-22). Yaw and Ama, and Efua and Ama, have not met. They have no row and no empty slot.', 'Row = portrait, name, bond line, name, portrait, tier name. A nick shows after "Keep going". A benched Echo has the seat bar and badge. The Yaw and Efua row shows the rival gap, no line.', 'Use Bond tier and Outcome in the strip to see the row change. Row height ' + R1(S.Z.rowH) + ' px (7.5 % of height, floor 52, cap 84).']; }

  /* ---------- S10 ---------- */
  function reasonMark(kind) {
    var bar = '<rect x="0" y="' + (kind === 'floor' ? 19 : 1) + '" width="28" height="4.5" rx="1" fill="' + COL.ink + '"/>', stem = '<rect x="12" y="' + (kind === 'floor' ? 5 : 5.5) + '" width="4" height="14" fill="' + COL.deep + '"/>';
    return svg(30, 24, '0 0 28 24', bar + stem, 'role="img" aria-label="' + (kind === 'floor' ? 'floor reached' : 'cap reached') + '"');
  }
  function s10() {
    var h = '<div class="sheet" style="justify-content:flex-start"><div class="resolve"><div class="ttl">Path cleared</div><div style="display:flex;gap:14px;align-items:center;font-size:16px">' + coin(S.Z.costIc) + 'Ase +46 ' + seed(S.Z.costIc) + 'Ekwan +4</div>';
    h += '<div class="reason"><div class="minip" style="background:' + ECHO.Y.c + '">Y</div>' + bond({ kind: 'gap', w: 70, ground: 'parch' }) + '<div class="minip" style="background:' + ECHO.E.c + '">E</div>' + reasonMark('floor') + '<span>Yaw and Efua are as far apart as a fight can push them.</span></div>';
    h += '<div class="reason"><div class="minip" style="background:' + ECHO.K.c + '">K</div>' + bond({ kind: 'line', tier: +S.tier, w: 70, ground: 'parch' }) + '<div class="minip" style="background:' + ECHO.A.c + '">A</div>' + reasonMark('cap') + '<span>That is as close as Kweku and Ama could get in one go.</span><button class="ledbtn" style="margin-left:auto" data-act="ledger" aria-expanded="' + ledgerOpen + '" aria-label="Show why">' + (ledgerOpen ? '&minus;' : '+') + '</button></div>';
    if (ledgerOpen) h += '<div class="reason" style="flex-direction:column;align-items:flex-start;gap:2px;border-top:none"><span>Kweku and Ama fought side by side.</span><span>Kweku covered Ama once.</span></div>';
    return h + '</div></div>';
  }
  function s10Notes() { return ['One reason line per limit. Floor: a short stem standing ON a flat bar. Cap: a short stem hanging FROM a flat bar. The shape tells them apart, not the colour.', 'The + / - button (48x48 min) opens the ledger lines, like the accepted objectives mockup. Click it.', 'No numbers in the reason lines. The floor and the cap values never show (D-25).']; }

  /* ---------- S11 ---------- */
  function optPanel(id, title, body, acc, cut) {
    var ch = choices[id], stamp = ch ? '<span class="stamp' + (ch === 'cut' ? ' cut' : '') + '">' + (ch === 'accept' ? 'Accepted' : 'Cut') + '</span>' : '';
    return '<div class="col" style="width:' + Math.floor((S.P.W - 48 - 40) / 3) + 'px;gap:8px"><div><span class="optbanner">OPTION, Jeff accepts or cuts</span>' + stamp + '</div><div class="cell-lbl"><b>' + title + '</b></div>' + body +
      '<div class="cell-lbl" style="color:' + '#C8A96E">Accept: ' + acc + '</div><div class="cell-lbl" style="color:#C8A96E">Cut: ' + cut + '</div>' +
      '<div class="row" style="gap:8px"><button class="sheetbtn" style="min-height:48px;min-width:96px;font-size:16px" data-act="opt" data-id="' + id + '" data-v="accept">Accept</button><button class="sheetbtn" style="min-height:48px;min-width:96px;font-size:16px" data-act="opt" data-id="' + id + '" data-v="cut">Cut</button></div></div>';
  }
  function s11() {
    var t = +S.tier, up = Math.min(5, t + 1);
    var a = '<div class="ground-dark col" style="gap:10px"><div class="row" style="align-items:center;flex-wrap:nowrap;gap:10px"><div class="minip" style="background:' + ECHO.K.c + '">K</div><div class="col" style="gap:0">' + bond({ kind: 'line', tier: t, w: 150, ground: 'dark' }) + '<span class="mutedtxt" style="margin-top:-4px">now</span>' + bond({ kind: 'dash', tier: up, w: 150, ground: 'dark' }) + '<span class="mutedtxt">if you do this</span></div><div class="minip" style="background:' + ECHO.A.c + '">A</div></div></div>';
    function sp(spread) { return '<div style="background:#2a2018;border-radius:8px;height:70px;position:relative;width:320px">' + [['K', 10], ['E', 74 + spread], ['A', 138 + spread], ['Y', 202 + spread]].map(function (q) { return '<div class="tok" style="left:' + q[1] + 'px;top:11px;width:48px;height:48px;background:' + ECHO[q[0]].c + '">' + q[0] + '</div>'; }).join('') + '</div>'; }
    var b = '<div class="col" style="gap:6px"><div class="cell-lbl">A, with spacing (abandoned pair stands apart)</div>' + sp(40) + '<div class="cell-lbl">B, without (same spacing as everyone)</div>' + sp(0) + '</div>';
    var c = '<div class="ground-parch col" style="gap:8px"><div class="row" style="align-items:center;flex-wrap:nowrap"><div class="minip" style="background:' + ECHO.K.c + '">K</div><div style="position:relative;width:170px"><span class="glow" style="position:absolute;left:4px;right:4px;top:8px;height:24px;border-radius:12px;background:rgba(212,175,55,.35);' + (S.mo === 'reduced' ? 'display:none;' : 'animation:glowp calc(.6s / var(--sp)) ease-in-out 1 both;') + '"></span>' + bond({ kind: 'line', tier: up, w: 170, ground: 'parch' }) + (S.mo === 'reduced' ? '<span style="position:absolute;left:78px;top:6px;width:16px;height:16px;border:3px solid ' + COL.ink + ';border-radius:50%"></span>' : '') + '</div><div class="minip" style="background:' + ECHO.A.c + '">A</div></div><div class="cell-lbl">' + (S.mo === 'reduced' ? 'Reduced motion: a static ring on the line.' : 'One pulse along the line, then rest. Change Motion to reduced to see the ring.') + '</div><button class="sheetbtn" data-act="replay">Replay pulse</button></div>';
    var h = '<div class="sheet" style="gap:10px"><h3>Undecided. Built only if Jeff accepts them. Do not read these as decided.</h3><div class="row" style="align-items:flex-start;gap:20px">' +
      optPanel('a', 'a) Rite preview with dashed bond lines', a, 'the rite shows the line it would make before you commit. Build: preview line in the rite screen.', 'the rite shows no preview. Nothing to build.') +
      optPanel('b', 'b) Sanctum spacing of an abandoned pair', b, 'the pair stands apart in the Sanctum until a repair clears the mark (D-31). Build: Sanctum placement rule.', 'the Sanctum places everyone the same. Nothing to build.') +
      optPanel('c', 'c) Crossing glow on the Resolve card', c, 'a pulse tells the player a bond crossed a tier. Build also needs crossing hysteresis (D-50).', 'no glow. Resolve shows reasons only. No hysteresis built.') + '</div>';
    var sum = ['a', 'b', 'c'].map(function (k) { return k + ': ' + (choices[k] || 'not set'); }).join('   ');
    return h + '<div class="mutedtxt">Your marks (kept in this page only, lost on reload): ' + sum + '</div></div>';
  }
  function s11Notes() { return ['These three are OPTIONS. The mockup shows them so Jeff can accept or cut each one (plan P2, D-50).', 'a) The dashed line is the same weight as the line it would become, one tier up. b) Spacing is a placeholder strip, not the real Sanctum. c) The pulse is 0.6 s once; reduced motion shows a static ring.', 'Accept and Cut buttons only mark this page. They do not save anything.']; }

  /* ---------- S12 ---------- */
  function lum(hex) { var c = [1, 3, 5].map(function (i) { var v = parseInt(hex.substr(i, 2), 16) / 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }); return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; }
  function ratio(a, b) { var x = lum(a), y = lum(b), hi = Math.max(x, y), lo = Math.min(x, y); return (hi + 0.05) / (lo + 0.05); }
  var PAIRS = [
    ['Ink on parchment', COL.ink, COL.parch, 'text', 4.5], ['Ink on Echo card', COL.ink, COL.card, 'text', 4.5], ['Ink on gold fill', COL.ink, COL.gold, 'text', 4.5],
    ['Deep ink bond line on parchment', COL.deep, COL.parch, 'line', 3], ['Deep ink bond line on Echo card', COL.deep, COL.card, 'line', 3], ['Gold ring on dark band', COL.gold, COL.band, 'line', 3],
    ['Cream on dark band', COL.cream, COL.band, 'text', 4.5], ['Tan bond line on dark band', COL.tan, COL.band, 'line', 3],
    ['Cream on ink (Sitting out badge)', COL.cream, COL.ink, 'text', 4.5], ['Ink focus ring on parchment', COL.ink, COL.parch, 'line', 3], ['Gold focus ring on parchment', COL.gold, COL.parch, 'line', 3],
    ['Tan line on parchment (not used)', COL.tan, COL.parch, 'line', 3], ['Warm tan on parchment (not used)', '#8B7355', COL.parch, 'line', 3], ['Terracotta on parchment (not used)', '#C85A54', COL.parch, 'line', 3]
  ];
  function s12() {
    var profs = [{ W: 960, H: 540 }, { W: 1280, H: 720 }, { W: 1920, H: 1080 }];
    var h = '<div class="sheet" style="gap:8px"><h3>Sizes (share of logical height, with floor and cap) and measured contrast</h3><div class="row" style="flex-wrap:nowrap;gap:14px;align-items:flex-start"><div><table class="tbl"><tr><th>Block</th><th>Share</th><th>Floor</th><th>Cap</th><th>At 540</th><th>At 720</th><th>At 1080</th></tr>';
    Object.keys(SH).forEach(function (k) {
      var d = SH[k], cells = profs.map(function (P) { var v = sz(k, P), raw = d[0] * (d[3] === 'W' ? P.W : d[3] === 'card' ? sz('cardH', P) : P.H); return v + (raw < d[1] ? ' (floor)' : raw > d[2] ? ' (cap)' : ''); });
      h += '<tr><td>' + SH_LABEL[k] + '</td><td>' + R1(d[0] * 100) + ' %</td><td>' + d[1] + '</td><td>' + d[2] + '</td><td>' + cells.join('</td><td>') + '</td></tr>';
    });
    h += '</table></div><div><table class="tbl"><tr><th>Pair (WCAG formula, computed here)</th><th>Ratio</th><th>Needs</th><th>Result</th></tr>';
    PAIRS.forEach(function (p) { var r = ratio(p[1], p[2]), ok = r >= p[4]; h += '<tr><td>' + p[0] + '</td><td>' + (Math.round(r * 100) / 100) + '</td><td>' + p[4] + ':1 (' + p[3] + ')</td><td class="' + (ok ? 'ok' : 'fail') + '">' + (ok ? 'pass' : 'FAIL') + '</td></tr>'; });
    return h + '</table></div></div></div>';
  }
  function s12Notes() { return ['Shares are PROPOSED DEFAULTS from mockup-look 1.4. Values come from the same function the screens use, so the table cannot drift from the frame.', 'The 540 column is the smallest desktop size (960x540). The five bond weights keep their order there: floors keep them apart.', 'The gold focus ring FAILS 3:1 on parchment, so the focus ring is ink + gold (a gold ring with an ink ring outside it). The ink ring carries the contrast.', 'Fonts do not scale: 14, 16, 20 and 24 px at every size (theme sizes).'];}

  /* ---------- dispatch and render ---------- */
  var FN = { S1: [s1, s1Notes], S2: [s2, s2Notes], S3: [s3, s3Notes], S4: [s4, s4Notes], S5: [s5, s5Notes], S6: [s6, s6Notes], S7: [s7, s7Notes], S8: [s8, s8Notes], S9: [s9, s9Notes], S10: [s10, s10Notes], S11: [s11, s11Notes], S12: [s12, s12Notes] };

  function setVars() {
    var P = S.P, f = $('#frame'), Z = {}, k;
    Z.cardH = sz('cardH', P);
    for (k in SH) Z[k] = sz(k, P, Z.cardH);
    S.Z = Z;
    f.style.width = P.W + 'px'; f.style.height = P.H + 'px';
    f.style.setProperty('--barH', Z.barH + 'px'); f.style.setProperty('--btnH', Z.btnH + 'px'); f.style.setProperty('--btnW', Z.btnW + 'px');
    Z.cardW = Math.min(R1(Z.cardH * 4.8), Math.floor((P.W - 62) / 4)); f.style.setProperty('--cardW', Z.cardW + 'px'); f.style.setProperty('--cardH', Z.cardH + 'px'); f.style.setProperty('--drop', Z.drop + 'px'); f.style.setProperty('--costIc', Z.costIc + 'px');
    f.style.setProperty('--lean', Z.lean + 'px'); f.style.setProperty('--glyph', Z.glyph + 'px'); f.style.setProperty('--rowH', Z.rowH + 'px');
    f.style.setProperty('--softH', Z.softH + 'px'); f.style.setProperty('--travel', Z.travel + 'px'); f.style.setProperty('--notch', Z.notch + 'px');
    f.style.setProperty('--sp', S.speed);
    f.className = (S.mo === 'reduced' ? 'rm' : '') + (P.W < 1100 ? ' compact' : '');
  }
  function button(label, key, val, id) {
    return '<button type="button" data-k="' + key + '" data-v="' + val + '" class="' + (S[key] === String(val) ? 'on' : '') + '" aria-pressed="' + (S[key] === String(val)) + '">' + label + '</button>';
  }
  function chrome() {
    $('#gState').innerHTML = SCREENS.map(function (s) { return '<button type="button" class="sbtn ' + (S.s === s[0] ? 'on' : '') + '" data-k="s" data-v="' + s[0] + '"><b>' + s[0] + '</b>' + s[1] + '</button>'; }).join('');
    $('#gSize').innerHTML = button('1280x720', 'size', '1280') + button('1920x1080', 'size', '1920') + button('960x540', 'size', '960');
    $('#gCb').innerHTML = button('Normal', 'cb', 'none') + button('Greyscale', 'cb', 'grey') + button('Deuteranopia', 'cb', 'deut') + button('Protanopia', 'cb', 'prot');
    $('#gMo').innerHTML = button('Full', 'mo', 'full') + button('Reduced', 'mo', 'reduced');
    $('#gSpeed').innerHTML = ['0.25', '0.5', '1', '2'].map(function (v) { return button(v + 'x', 'speed', v); }).join('');
    $('#gTier').innerHTML = [1, 2, 3, 4, 5].map(function (v) { return button(TIERS[v - 1], 'tier', v); }).join('');
    $('#gLean').innerHTML = [['mix', 'Mixed'], ['none', 'None'], ['s-toward', 'Slight to'], ['g-toward', 'Strong to'], ['s-away', 'Slight away'], ['g-away', 'Strong away']].map(function (q) { return button(q[1], 'lean', q[0]); }).join('');
    $('#gPack').innerHTML = Object.keys(PACKS).map(function (k) { return button(PACKS[k].name, 'pack', k); }).join('');
    $('#gOut').innerHTML = button('Choice open', 'out', 'none') + button('Rescued', 'out', 'rescue') + button('Abandoned', 'out', 'abandon');
    $('#gFit').innerHTML = button('Fit window', 'fit', 'fit') + button('100 %', 'fit', 'full');
    $('#gNotes').innerHTML = button('On', 'notes', '1') + button('Off', 'notes', '0');
    $('#gTest').innerHTML = button('Off', 'test', '0') + button('On', 'test', '1');
  }
  function fit() {
    var f = $('#frame'), sc = S.fit === 'full' ? 1 : Math.min(1, (window.innerWidth - 48) / S.P.W);
    f.style.transform = 'scale(' + sc + ')';
    $('#holder').style.height = Math.round(S.P.H * sc) + 'px'; $('#holder').style.width = Math.round(S.P.W * sc) + 'px';
  }

  function render() {
    S = parse(); S.P = profile(S.size);
    if (!FN[S.s]) S.s = 'S1';
    if (anim) { cancelAnimationFrame(anim); anim = null; }
    if (guardTimer) { clearTimeout(guardTimer); guardTimer = null; }
    document.body.className = (S.cb !== 'none' ? 'cb-' + S.cb : '') + (S.shot === '1' ? ' shot' : '');
    setVars();
    $('#frame').innerHTML = FN[S.s][0]();
    var sc = SCREENS.filter(function (s) { return s[0] === S.s; })[0];
    $('#cap').innerHTML = '<b>' + sc[0] + ' ' + sc[1] + '</b> at ' + S.P.W + 'x' + S.P.H + '. All text in the frame is a WORKING LABEL, agent-written. Shapes are placeholders. The page uses Georgia; the game uses the theme fonts.';
    $('#notes').innerHTML = S.notes === '1' ? FN[S.s][1]().map(function (n) { return '<li>' + n + '</li>'; }).join('') : '';
    chrome(); fit(); wire();
    if (S.s === 'S1' && S.out === 'none') startGuard();
    renderTest();
  }

  /* guard: no focus during the 0.30 s, then focus lands on Go back (D-52) */
  function startGuard() {
    var bs = document.querySelectorAll('.cbtn');
    [].forEach.call(bs, function (b) { b.tabIndex = -1; b.setAttribute('aria-disabled', 'true'); });
    if (document.activeElement && document.activeElement.blur) document.activeElement.blur();
    guardTimer = setTimeout(function () {
      [].forEach.call(bs, function (b) { b.tabIndex = 0; b.classList.remove('guarding'); b.removeAttribute('aria-disabled'); });
      var back = $('.cbtn.back'); if (back) { back.classList.add('focused'); back.focus({ preventScroll: true }); }
      guardTimer = null;
    }, GUARD * 1000 / parseFloat(S.speed));
  }

  function wire() {
    var b;
    [].forEach.call(document.querySelectorAll('[data-k]'), function (el) { el.addEventListener('click', function () { var p = {}; p[el.dataset.k] = el.dataset.v; if (el.dataset.k === 's') p.t = '0'; setHash(p); }); });
    [].forEach.call(document.querySelectorAll('.cbtn'), function (el) {
      el.addEventListener('click', function () { if (el.classList.contains('guarding')) return; setHash({ out: el.dataset.act === 'back' ? 'rescue' : 'abandon' }); });
    });
    b = $('[data-act=play]'); if (b) b.addEventListener('click', playBeats);
    b = $('[data-act=scrub]'); if (b) b.addEventListener('input', function (e) { updateLive(e.target.value / 100); });
    b = $('[data-act=ledger]'); if (b) b.addEventListener('click', function () { ledgerOpen = !ledgerOpen; render(); });
    b = $('[data-act=replay]'); if (b) b.addEventListener('click', render);
    [].forEach.call(document.querySelectorAll('[data-act=opt]'), function (el) { el.addEventListener('click', function () { choices[el.dataset.id] = el.dataset.v; render(); }); });
  }
  function updateLive(t) {
    S.t = String(t);
    [].forEach.call(document.querySelectorAll('figure.live'), function (f) { f.innerHTML = beatScene(f.dataset.kind, t) + '<figcaption>Live, t ' + R1(t) + '</figcaption>'; });
  }
  function playBeats() {
    if (S.mo === 'reduced') { setHash({ t: '1' }); return; }
    var t0 = performance.now(), dur = 1000 * 0.85 / parseFloat(S.speed);
    function step(now) { var t = clamp((now - t0) / dur, 0, 1); updateLive(t); var sl = $('[data-act=scrub]'); if (sl) sl.value = Math.round(t * 100); if (t < 1) anim = requestAnimationFrame(step); else anim = null; }
    anim = requestAnimationFrame(step);
  }

  /* ---------- test mode ---------- */
  function renderTest() {
    var old = $('#testpanel'); if (old) old.remove();
    var out = $('#testout');
    if (S.test !== '1') { out.style.display = 'none'; return; }
    var res = [], ok = function (n, v, d) { res.push([n, !!v, d || '']); };
    var cs = { poor: cost('poor'), empty: cost('empty'), heavy: cost('heavy'), s9: cost('s9') };
    ok('poor pack pays 3 Ase, 0 Ekwan', cs.poor.ase === 3 && cs.poor.ek === 0);
    ok('empty pack pays nothing and rescue is still allowed (D-20)', cs.empty.ase === 0 && cs.empty.ek === 0);
    ok('heavy pack pays 24 Ase, 2 Ekwan', cs.heavy.ase === 24 && cs.heavy.ek === 2);
    ok('Standing 9 pays 102 Ase, 12 Ekwan', cs.s9.ase === 102 && cs.s9.ek === 12);
    ok('no case pays more than it holds', Object.keys(PACKS).every(function (k) { return cost(k).ase <= PACKS[k].ase && cost(k).ek <= PACKS[k].ek; }));
    ok('damage tick leaves at least 1 HP', Object.keys(PACKS).every(function (k) { return cost(k).hp <= PACKS[k].hp - 1 && cost(k).hp >= 1; }));
    var r = model({ pack: 'heavy', tier: '3', out: 'rescue' }), a = model({ pack: 'heavy', tier: '3', out: 'abandon' });
    ok('rescue: pack falls, bond grows one tier, tending Advance armed, no bench', r.ase === 132 && r.ek === 16 && r.tier === 4 && r.tending && !r.benched);
    ok('abandon: pack unchanged, bond thins one tier, nick, Efua benched', a.ase === 156 && a.ek === 18 && a.tier === 2 && a.nick && a.benched);
    [{ W: 960, H: 540 }, { W: 1280, H: 720 }, { W: 1920, H: 1080 }].forEach(function (P) {
      var w = [1, 2, 3, 4, 5].map(function (t) { return bw(t, P); }), good = true, i;
      for (i = 1; i < 5; i++) if (w[i] - w[i - 1] < 1) good = false;
      ok('five bond weights are at least 1 px apart at ' + P.H + ': ' + w.join(', '), good);
      ok('button height at least 48 and width at least 168 at ' + P.H, sz('btnH', P) >= 48 && sz('btnW', P) >= 168);
      ok('choice bar fits 62 % width at ' + P.H, 24 + (P.W < 1100 ? 0 : 130) + 12 + sz('btnW', P) * 1.15 + 12 + sz('btnW', P) * 2 + 10 + 4 <= 0.62 * P.W, '');
    });
    ok('guard is 0.30 s', GUARD === 0.30);
    PAIRS.filter(function (p) { return p[0].indexOf('not used') < 0 && p[0].indexOf('Gold focus') < 0; }).forEach(function (p) { ok('contrast ' + p[0], ratio(p[1], p[2]) >= p[4], String(Math.round(ratio(p[1], p[2]) * 100) / 100)); });
    var txt = $('#frame').textContent;
    ok('no "home" or "stage" in frame text', !/\b(home|stage)\b/i.test(txt));
    ok('no "Sankofa" in frame text', !/sankofa/i.test(txt));
    var bk = $('.cbtn.back'), kp = $('.cbtn.keep');
    if (bk && kp) {
      ok('S1: both buttons at least 48x48 (measured)', bk.offsetWidth >= 48 && bk.offsetHeight >= 48 && kp.offsetWidth >= 48 && kp.offsetHeight >= 48, bk.offsetWidth + 'x' + bk.offsetHeight);
      ok('S1: gap between buttons at least 8 (measured)', kp.offsetLeft - (bk.offsetLeft + bk.offsetWidth) >= 8);
      ok('S1: equal weight (same size, fill, border)', bk.offsetWidth === kp.offsetWidth && bk.offsetHeight === kp.offsetHeight && getComputedStyle(bk).backgroundColor === getComputedStyle(kp).backgroundColor && getComputedStyle(bk).borderColor === getComputedStyle(kp).borderColor);
      ok('S1: Go back comes before Keep going', bk.offsetLeft < kp.offsetLeft);
      ok('S1: no cost line is clipped (measured)', [bk, kp].every(function (b) { var c = b.querySelector('.cost'); return c.scrollWidth <= b.clientWidth - 8 && b.scrollHeight <= b.clientHeight + 1; }));
      var bar = $('.cbar'); ok('S1: bar width at most 62 % of frame (measured)', bar.offsetWidth <= 0.62 * S.P.W + 1, bar.offsetWidth + ' of ' + S.P.W);
    } else ok('S1 DOM checks', true, 'n/a: open #s=S1&out=none&test=1');
    var fails = res.filter(function (x) { return !x[1]; }).length;
    out.style.display = 'block'; out.textContent = (fails ? 'FAIL ' + fails : 'PASS all') + ' (' + res.length + ' checks)\n' + res.map(function (x) { return (x[1] ? 'PASS ' : 'FAIL ') + x[0] + (x[2] ? '  [' + x[2] + ']' : ''); }).join('\n');
    document.title = (fails ? 'FAIL ' + fails : 'PASS') + ' V2-BOND-004 mockup v1';
    var pnl = document.createElement('div'); pnl.id = 'testpanel'; pnl.style.cssText = 'margin-top:16px;max-width:1280px';
    var h = '<h2>Test mode: three cases and the rescue against abandon path (heavy tier = ' + TIERS[+S.tier - 1] + ')</h2><div class="row" style="display:flex;gap:12px;flex-wrap:wrap">';
    ['poor', 'heavy', 's9'].forEach(function (k) { h += pcol(k); });
    h += '</div><table class="tbl" style="margin-top:10px"><tr><th>Case</th><th>Choice</th><th>Ase</th><th>Ekwan</th><th>Bond</th><th>Efua card</th><th>Advance button</th></tr>';
    ['poor', 'heavy', 's9'].forEach(function (k) {
      ['rescue', 'abandon'].forEach(function (c) {
        var m = model({ pack: k, tier: S.tier, out: c });
        h += '<tr><td>' + PACKS[k].name + '</td><td>' + (c === 'rescue' ? 'Go back' : 'Keep going') + '</td><td>' + m.ase + '</td><td>' + m.ek + '</td><td>' + TIERS[m.tier - 1] + (m.nick ? ', left-behind nick' : '') + '</td><td>' + (m.benched ? 'Sitting out' : 'Shaky') + '</td><td>' + (m.tending ? 'Rest a moment' : 'Advance') + '</td></tr>';
      });
    });
    h += '</table>';
    pnl.innerHTML = h; $('.page').appendChild(pnl);
  }

  window.addEventListener('hashchange', render);
  window.addEventListener('resize', function () { if (S) fit(); });
  window.addEventListener('error', function (e) { var d = $('#errs'); d.style.display = 'block'; d.textContent += e.message + ' (' + (e.lineno || '?') + ') '; });
  document.addEventListener('DOMContentLoaded', render);
  if (document.readyState !== 'loading') render();
  window.__bond = { cost: cost, model: model, sz: sz, bw: bw, ratio: ratio };
})();
