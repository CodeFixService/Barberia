/* CodeFix · Núcleo · 🔎 Buscador universal (G189). Mismo archivo en cada repositorio.
   Una barra "Buscar en la app…" en el INICIO de cada app (la pantalla que se ve al entrar): desde ahí se llega rápido a
   cualquier cosa accesible, sin recorrer menús.
   Busca solo (sin que la app haga nada):
     - 🧭 Pantallas: los botones de la barra de abajo / menú del lado (también los que pasaron al ⋯ Más).
     - ☰ Opciones del Más y de los Ajustes (CFX_MENU / CFX_AJUSTES): las que están armadas y las que se vieron antes en este
       equipo (se recuerdan; al tocarlas abre el Más y la opción).
     - 📑 Pestañas de cada pantalla ([data-cfx-pestanas], nav.tabs.sub) que ya estén dibujadas.
   La app suma lo suyo:
     CFX_BUSCAR.montar(nodo, {
       texto: 'Buscar clientes, horas, ajustes…',   // texto del campo
       atajos: [{ t, d, ico, ir: '#hash' | 'url', accion: () => … , extra: 'palabras clave' }] | () => [...],
       fuentes: [{ k: 'clientes', t: 'Clientes', ico: 'usuarios', min: 2,
                   buscar: async (q, norm) => [{ t, d, ico, img, ir | accion }] }],   // datos (clientes, productos, horas…)
       preparar: () => …,     // al enfocar la 1.ª vez (ej. armar el Más escondido para que sus opciones se puedan buscar)
       abrirMenu: () => …,    // cómo abrir el Más (por defecto toca ⋯ Más de la barra)
     })
     CFX_BUSCAR.fuente(f) / CFX_BUSCAR.atajo(a | [a] | () => [a]): suma una fuente o atajo desde cualquier parte (todas las barras montadas los usan).
     CFX_BUSCAR.enfocar(): pone el cursor en la barra visible. Atajos de teclado: "/" o Ctrl/⌘+K.
   Sin tildes ni mayúsculas; varias palabras = todas deben estar. ↑ ↓ Enter para elegir; Esc limpia.
   Clases con prefijo cfx-bus. Colores var(--cfx-*). */
(function () {
  'use strict';
  if (window.CFX_BUSCAR) return;
  const d = document;
  const css = d.createElement('style');
  css.textContent =
    '.cfx-bus{position:relative;margin:4px 0 12px;min-width:0}' +
    '.cfx-bus-caja{position:relative;display:flex;align-items:center;min-width:0}' +
    '.cfx-bus-caja>svg{position:absolute;left:14px;width:19px;height:19px;opacity:.65;pointer-events:none;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-bus input.cfx-bus-q{width:100%;min-width:0;height:48px;margin:0!important;padding:0 44px 0 44px!important;border-radius:var(--cfx-radio,14px)!important;' +
    'border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-tarjeta,#fff)!important;color:var(--cfx-texto,#111827)!important;font:inherit;font-size:16px;' +
    'box-shadow:0 1px 3px rgba(0,0,0,.05)!important;-webkit-appearance:none;appearance:none}' +
    '.cfx-bus input.cfx-bus-q:focus{outline:none;border-color:var(--brand,var(--marca,#2563eb))!important;box-shadow:0 0 0 3px color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 18%,transparent)!important}' +
    '.cfx-bus input.cfx-bus-q::-webkit-search-cancel-button{display:none}' +
    '.cfx-bus-x{position:absolute;right:8px;width:34px;height:34px;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border:0!important;border-radius:50%!important;' +
    'background:transparent!important;color:var(--cfx-texto-2,#5b6472)!important;display:grid;place-items:center;cursor:pointer;box-shadow:none!important}.cfx-bus-x[hidden]{display:none}' +
    '.cfx-bus-res{margin-top:6px;border-radius:var(--cfx-radio,14px);background:var(--cfx-tarjeta,#fff);border:1px solid var(--cfx-borde,#dce3ea);' +
    'box-shadow:0 8px 24px rgba(0,0,0,.10);overflow:hidden;max-height:min(70vh,560px);overflow-y:auto;overscroll-behavior:contain}.cfx-bus-res[hidden]{display:none}' +
    '.cfx-bus-g{padding:10px 14px 4px;font-size:12px;font-weight:700;letter-spacing:.02em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-bus-it{display:flex!important;align-items:center;gap:12px;width:100%;min-height:52px!important;margin:0!important;padding:8px 14px!important;border:0!important;border-radius:0!important;' +
    'background:transparent!important;color:var(--cfx-texto,#111827)!important;font:inherit;text-align:left;cursor:pointer;box-shadow:none!important;-webkit-tap-highlight-color:transparent}' +
    '.cfx-bus-it:hover,.cfx-bus-it.on{background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 10%,transparent)!important}' +
    '.cfx-bus-ic{flex:none;width:34px;height:34px;border-radius:10px;display:grid;place-items:center;background:var(--cfx-campo,#f1f4f8);color:var(--cfx-icono,var(--brand,#2563eb));font-size:17px;overflow:hidden}' +
    '.cfx-bus-ic svg{width:19px;height:19px}.cfx-bus-ic img{width:100%;height:100%;object-fit:cover}' +
    '.cfx-bus-tx{flex:1;min-width:0;display:flex;flex-direction:column;gap:1px}' +
    '.cfx-bus-tx b{font-weight:600;font-size:15px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}' +
    '.cfx-bus-tx small{font-size:12.5px;color:var(--cfx-texto-2,#5b6472);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}' +
    '.cfx-bus-tx mark{background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 22%,transparent);color:inherit;border-radius:3px;padding:0 1px}' +
    '.cfx-bus-dn{flex:none;font-size:11.5px;font-weight:600;color:var(--cfx-texto-2,#5b6472);max-width:34%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}' +
    '.cfx-bus-mas{display:block;width:100%;margin:0!important;padding:8px 14px 10px!important;min-height:0!important;border:0!important;background:none!important;box-shadow:none!important;' +
    'color:var(--brand,var(--marca,#2563eb))!important;font:inherit;font-size:13.5px;font-weight:700;text-align:left;cursor:pointer}' +
    '.cfx-bus-msg{padding:12px 14px;font-size:13.5px;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-bus-enganche{margin:0}.cfx-bus-enganche .cfx-bus-res{margin-top:6px}' +
    '.cfx-bus-vacio{padding:18px 14px;text-align:center;font-size:14px;color:var(--cfx-texto-2,#5b6472)}';
  (d.head || d.documentElement).appendChild(css);

  const SVG = {
    lupa: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>',
    x: '<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    ir: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 6l6 6-6 6"/></svg>'
  };
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const norm = (s) => String(s == null ? '' : s).toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[\p{Extended_Pictographic}\u{FE0F}\u{200D}]/gu, ' ').replace(/\s+/g, ' ').trim();
  const limpio = (s) => String(s == null ? '' : s).replace(/[\p{Extended_Pictographic}\u{FE0F}\u{200D}]/gu, '').replace(/\s+/g, ' ').trim();
  const visible = (el) => !!(el && el.isConnected && el.getClientRects().length);
  const LLAVE = 'cfx-bus:' + location.pathname;
  const leer = (k, def) => { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? def : v; } catch (e) { return def; } };
  const guardar = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { /* lleno o privado */ } };

  // ---------- Íconos: nombre del núcleo (iconos.js), emoji o svg propio ----------
  function icono(ic, def) {
    const I = window.CodeFixIconos;
    if (ic && /^\s*</.test(ic)) return ic;  // svg o img que trae la app
    if (I && I.svg) {
      if (ic && I.iconos && I.iconos.includes(ic)) return I.svg(ic);
      const n = ic && I.deEmoji ? I.deEmoji(String(ic).trim()) : null;
      if (n) return I.svg(n);
      if (def) return I.svg(def);
    }
    return ic ? esc(ic) : SVG.ir;
  }

  // ---------- Registro de menús (ayuda.js lo llena con cada CFX_AJUSTES / CFX_MENU que se arma) ----------
  const REG = window.CFX_BUSCAR_REG = window.CFX_BUSCAR_REG || [];
  const vivos = () => REG.filter((r) => r.el && r.el.isConnected);
  function recordarMenu() {  // lo del Más se recuerda (texto y clave, nada de datos) para buscarlo aunque aún no se haya abierto
    const m = vivos().filter((r) => r.menu);
    if (!m.length) return;
    const L = [];
    m.forEach((r) => (r.L() || []).forEach((s) => { if (s && s.k && s.t && s.k !== 'salir' && !/^cfx-barra-/.test(s.k)) L.push({ k: s.k, t: limpio(s.t), d: limpio(s.d || ''), g: s.grupo || '', ic: typeof s.ico === 'string' && !/^\s*</.test(s.ico) ? s.ico : '' }); }));
    if (L.length) guardar(LLAVE + ':menu', L.slice(0, 200));
  }

  // ---------- Índice de lo navegable ----------
  const extras = { fuentes: [], atajos: [] };
  function textoDe(b) { return limpio((b.getAttribute('aria-label') || b.textContent || '').replace(/\d+/g, '')); }
  function indice(cfg) {
    const out = [], vistos = new Set();
    const push = (x) => { const t = limpio(x.t); if (!t) return; const n = norm(t); if (vistos.has(n)) return; vistos.add(n); x.t = t; x.n = norm(t + ' ' + (x.d || '') + ' ' + (x.g || '') + ' ' + (x.extra || '')); out.push(x); };
    // 1) Atajos de la app (lo más preciso primero)
    const A = [].concat(typeof cfg.atajos === 'function' ? cfg.atajos() || [] : cfg.atajos || [], ...extras.atajos.map((a) => (typeof a === 'function' ? a() || [] : [a])));
    A.filter(Boolean).forEach((a) => push(Object.assign({ g: 'Ir a', ico: a.ico }, a)));
    // 2) Barra de abajo / menú del lado (con los que pasaron al ⋯ Más)
    const nav = d.querySelector('nav.cfx-barra');
    if (nav) {
      const bs = [...nav.querySelectorAll(':scope > button, :scope > a')].concat(nav.cfxExtras || []);
      bs.forEach((b) => {
        if (b.classList.contains('cfx-menu-app') || b.classList.contains('cfx-menu') || b.classList.contains('cfx-mas') || b.hidden) return;
        const t = textoDe(b); if (!t || /^m[aá]s$/i.test(t) || t === '+') return;
        const ic = b.querySelector('.cfx-ico svg, svg');
        push({ t, g: 'Pantalla', ico: ic ? ic.outerHTML : '', accion: () => b.click() });
      });
    }
    // 3) Opciones del Más y Ajustes que están armados
    const enVivo = new Set();
    vivos().forEach((r) => (r.L() || []).forEach((s) => {
      if (!s || !s.t || s.k === 'salir') return;
      enVivo.add(s.k);
      push({ t: s.t, d: s.d || '', g: s.grupo === 'Configuración' ? 'Ajustes' : s.grupo || (r.menu ? 'Más' : 'Ajustes'), ico: s.ico, accion: () => r.abrir(s.k) });
    }));
    // 4) Lo del Más visto antes en este equipo (aún no armado ahora)
    leer(LLAVE + ':menu', []).forEach((s) => { if (!enVivo.has(s.k)) push({ t: s.t, d: s.d, g: s.g === 'Configuración' ? 'Ajustes' : s.g || 'Más', ico: s.ic, accion: () => abrirDelMenu(s.k, cfg) }); });
    // 5) Pestañas de cada pantalla ya dibujadas
    d.querySelectorAll('[data-cfx-pestanas] > button, nav.tabs.sub > button, [data-cfx-pestanas] > a').forEach((b) => {
      const t = textoDe(b); if (!t || b.disabled) return;
      const sec = b.closest('section[id], .view[id], [data-v-id]');
      const padre = sec && nav ? [...nav.querySelectorAll('button, a')].concat(nav.cfxExtras || []).find((x) => { const k = x.dataset.v || x.dataset.r || x.dataset.k || x.dataset.tab || (x.getAttribute('href') || '').replace(/^#\/?/, ''); return k && ('v-' + k === sec.id || k === sec.id); }) : null;
      push({ t, d: padre ? textoDe(padre) : '', g: 'Sección', accion: () => { if (padre && !visible(b)) padre.click(); setTimeout(() => b.click(), padre ? 60 : 0); } });
    });
    return out;
  }

  // Abrir una opción del Más que aún no está armada: abre el Más y espera que aparezca.
  function abrirDelMenu(k, cfg) {
    const ya = vivos().find((r) => (r.L() || []).some((s) => s && s.k === k));
    if (ya) return ya.abrir(k);
    try {
      if (cfg.abrirMenu) cfg.abrirMenu();
      else { const m = d.querySelector('nav.cfx-barra .cfx-menu-app') || [...d.querySelectorAll('nav.cfx-barra > button, nav.cfx-barra > a')].find((b) => /^m[aá]s$/i.test(textoDe(b))); if (m) m.click(); }
    } catch (e) { /* sigue esperando igual */ }
    let n = 0;
    const t = setInterval(() => {
      const r = vivos().find((x) => (x.L() || []).some((s) => s && s.k === k));
      if (r) { clearInterval(t); r.abrir(k); } else if (++n > 40) clearInterval(t);
    }, 100);
  }

  // ---------- Coincidencia y orden ----------
  function puntaje(x, q, P) {
    if (!P.every((p) => x.n.includes(p))) return -1;
    const t = norm(x.t);
    return t === q ? 0 : t.startsWith(q) ? 1 : (' ' + t).includes(' ' + q) ? 2 : t.includes(q) ? 3 : P.every((p) => t.includes(p)) ? 4 : 5;
  }
  function resaltar(txt, P) {
    const s = String(txt || ''), n = s.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');
    if (n.length !== s.length || !P.length) return esc(s);  // con letras combinadas raras: sin resaltar
    const marcas = [];
    P.forEach((p) => { let i = n.indexOf(p); while (p && i >= 0) { marcas.push([i, i + p.length]); i = n.indexOf(p, i + p.length); } });
    if (!marcas.length) return esc(s);
    marcas.sort((a, b) => a[0] - b[0]);
    let o = '', j = 0;
    marcas.forEach(([a, b]) => { if (a < j) return; o += esc(s.slice(j, a)) + '<mark>' + esc(s.slice(a, b)) + '</mark>'; j = b; });
    return o + esc(s.slice(j));
  }

  // ---------- La barra ----------
  const BARRAS = [];
  function montar(nodo, cfg) {
    if (!nodo) return null;
    cfg = cfg || {};
    if (nodo._cfxBus) { Object.assign(nodo._cfxBus.cfg, cfg); if (!BARRAS.includes(nodo._cfxBus)) BARRAS.push(nodo._cfxBus); return nodo._cfxBus; }
    const ph = cfg.texto || 'Buscar en la app…';
    nodo.classList.add('cfx-bus');
    let I, X, R;
    if (cfg.campo) {  // enganche: usa un campo que la app ya tiene (ej. el de direcciones sobre el mapa); los resultados van en nodo
      I = cfg.campo; nodo.classList.add('cfx-bus-enganche');
      nodo.innerHTML = '<div class="cfx-bus-res" role="listbox" hidden></div>';
      R = nodo.querySelector('.cfx-bus-res'); X = d.createElement('span');
      if (cfg.texto) { I.placeholder = ph; I.setAttribute('aria-label', ph); }
      I.setAttribute('aria-expanded', 'false'); I.setAttribute('aria-autocomplete', 'list'); I.setAttribute('autocomplete', 'off');
    } else {
      nodo.setAttribute('role', 'search');
      nodo.innerHTML = '<label class="cfx-bus-caja">' + SVG.lupa +
        '<input class="cfx-bus-q cfx-nativo" type="search" data-sin-voz data-tipo="no" enterkeyhint="search" autocomplete="off" autocapitalize="off" spellcheck="false" maxlength="80" placeholder="' + esc(ph) + '" aria-label="' + esc(ph) + '" aria-expanded="false" aria-autocomplete="list">' +
        '<button type="button" class="cfx-bus-x no-ico" aria-label="Borrar búsqueda" hidden>' + SVG.x + '</button></label>' +
        '<div class="cfx-bus-res" role="listbox" hidden></div>';
      I = nodo.querySelector('.cfx-bus-q'); X = nodo.querySelector('.cfx-bus-x'); R = nodo.querySelector('.cfx-bus-res');
    }
    const ctl = { cfg, nodo, enfocar: () => { I.focus(); }, limpiar: () => { I.value = ''; pintar(); } };
    nodo._cfxBus = ctl;
    BARRAS.push(ctl);
    let preparado = false, turno = 0, items = [], sel = -1, tm = 0;
    const abiertos = {};

    const recientes = () => leer(LLAVE + ':rec', []);
    const sumarReciente = (x) => { if (!x || x.fuente) return; const L = recientes().filter((t) => norm(t) !== norm(x.t)); L.unshift(x.t); guardar(LLAVE + ':rec', L.slice(0, 5)); };

    function elegir(x) {
      if (!x) return;
      sumarReciente(x);
      I.value = ''; cerrar(); I.blur();
      try {
        if (x.ir) {
          if (/^#/.test(x.ir)) { if (location.hash === x.ir) window.dispatchEvent(new HashChangeEvent('hashchange')); else location.hash = x.ir; }
          else location.href = x.ir;
        } else if (x.accion) x.accion();
      } catch (e) { if (window.CFX_AVISO && CFX_AVISO.mostrar) CFX_AVISO.mostrar('No se pudo abrir: ' + e.message); }
    }
    function cerrar() { R.hidden = true; R.innerHTML = ''; I.setAttribute('aria-expanded', 'false'); X.hidden = !I.value; items = []; sel = -1; }
    function fila(x, P, i) {
      return '<button type="button" class="cfx-bus-it no-ico" role="option" data-i="' + i + '">' +
        '<span class="cfx-bus-ic">' + (x.img ? '<img alt="" loading="lazy" src="' + esc(window.CFX_URL ? CFX_URL(x.img) : x.img) + '">' : icono(x.ico, x.fuente ? x.fuente.icoDef : 'siguiente')) + '</span>' +
        '<span class="cfx-bus-tx"><b>' + resaltar(x.t, P) + '</b>' + (x.d ? '<small>' + resaltar(limpio(x.d), P) + '</small>' : '') + '</span>' +
        (x.g && !x.fuente && x.g !== 'Ir a' ? '<span class="cfx-bus-dn">' + esc(x.g) + '</span>' : '') + '</button>';
    }
    function pintar() {
      const q = norm(I.value), P = q.split(' ').filter(Boolean), yo = ++turno;
      X.hidden = !I.value;
      items = []; sel = -1;
      if (!q) {  // vacío: lo último que abriste
        const rec = recientes();
        if (!rec.length) return cerrar();
        const idx = indice(cfg), L = rec.map((t) => idx.find((x) => norm(x.t) === norm(t))).filter(Boolean);
        if (!L.length) return cerrar();
        items = L;
        R.innerHTML = '<div class="cfx-bus-g">Abriste hace poco</div>' + L.map((x, i) => fila(x, [], i)).join('');
        R.hidden = false; I.setAttribute('aria-expanded', 'true');
        return;
      }
      const nav = indice(cfg).map((x) => [x, puntaje(x, q, P)]).filter((x) => x[1] >= 0).sort((a, b) => a[1] - b[1]).map((x) => x[0]);
      const F = [].concat(cfg.fuentes || [], extras.fuentes).filter((f) => f && f.buscar);
      const bloques = [];
      const NAV_MAX = abiertos._nav ? 50 : 6;
      if (nav.length) bloques.push({ k: '_nav', t: 'Ir a', L: nav, max: NAV_MAX });
      F.forEach((f) => bloques.push({ k: f.k || f.t, f, t: f.t || 'Datos', L: null }));
      const dibujar = () => {
        if (yo !== turno) return;
        items = [];
        let h = '';
        bloques.forEach((b) => {
          if (b.f && q.length < (b.f.min || 2)) return;
          if (b.L === null) { h += '<div class="cfx-bus-g">' + esc(b.t) + '</div><div class="cfx-bus-msg">Buscando…</div>'; return; }
          if (b.error) { h += '<div class="cfx-bus-g">' + esc(b.t) + '</div><div class="cfx-bus-msg">No se pudo buscar aquí ahora.</div>'; return; }
          if (!b.L.length) return;
          const max = b.f ? (abiertos[b.k] ? 50 : b.f.max || 5) : b.max;
          h += '<div class="cfx-bus-g">' + esc(b.t) + '</div>' + b.L.slice(0, max).map((x) => { items.push(x); return fila(x, P, items.length - 1); }).join('');
          if (b.L.length > max) h += '<button type="button" class="cfx-bus-mas no-ico" data-mas="' + esc(b.k) + '">Ver ' + (Math.min(b.L.length, 50) - max) + ' más</button>';
        });
        const cargando = bloques.some((b) => b.L === null && !(b.f && q.length < (b.f.min || 2)));
        if (!items.length && !cargando) h = '<div class="cfx-bus-vacio">Nada con “' + esc(I.value.trim()) + '”. Prueba con otra palabra.</div>';
        R.innerHTML = h;
        R.hidden = false; I.setAttribute('aria-expanded', 'true');
        if (items.length) marcar(0);
      };
      dibujar();
      bloques.filter((b) => b.f && q.length >= (b.f.min || 2)).forEach((b) => {
        Promise.resolve().then(() => b.f.buscar(I.value.trim(), norm)).then((L) => {
          b.L = (L || []).filter((x) => x && x.t).slice(0, 50).map((x) => Object.assign({ fuente: b.f }, x));
        }).catch((e) => { b.L = []; b.error = true; if (window.console) console.warn('CFX_BUSCAR', b.t, e); }).then(dibujar);
      });
    }
    function marcar(i) {
      const bs = R.querySelectorAll('.cfx-bus-it');
      bs.forEach((b) => b.classList.remove('on'));
      sel = Math.max(-1, Math.min(i, bs.length - 1));
      if (sel >= 0) { bs[sel].classList.add('on'); bs[sel].scrollIntoView({ block: 'nearest' }); }
    }
    const preparar = () => { if (preparado) return; preparado = true; try { if (cfg.preparar) cfg.preparar(); } catch (e) { /* la app sigue igual */ } setTimeout(recordarMenu, 300); };

    I.addEventListener('focus', () => { preparar(); pintar(); });
    I.addEventListener('input', () => { clearTimeout(tm); X.hidden = !I.value; Object.keys(abiertos).forEach((k) => delete abiertos[k]); tm = setTimeout(pintar, 160); });
    I.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown') { e.preventDefault(); marcar(sel + 1); }
      else if (e.key === 'ArrowUp') { e.preventDefault(); marcar(sel - 1); }
      else if (e.key === 'Enter') { e.preventDefault(); clearTimeout(tm); if (sel >= 0 && items[sel]) elegir(items[sel]); else { pintar(); } }
      else if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); if (I.value) { I.value = ''; pintar(); } else { cerrar(); I.blur(); } }
    });
    X.addEventListener('click', () => { I.value = ''; Object.keys(abiertos).forEach((k) => delete abiertos[k]); pintar(); I.focus(); });
    R.addEventListener('mousedown', (e) => e.preventDefault());  // que el campo no pierda el foco antes del toque
    R.addEventListener('click', (e) => {
      const m = e.target.closest('[data-mas]'); if (m) { abiertos[m.dataset.mas] = 1; pintar(); I.focus(); return; }
      const b = e.target.closest('.cfx-bus-it'); if (b) elegir(items[+b.dataset.i]);
    });
    ctl.fuera = (e) => { if (!R.hidden && !nodo.contains(e.target) && e.target !== I) { if (!I.value) cerrar(); else { R.hidden = true; I.setAttribute('aria-expanded', 'false'); } } };
    setTimeout(recordarMenu, 1500);
    return ctl;
  }

  // Un solo oyente para todas las barras (las que la app volvió a dibujar y ya no están se sueltan).
  d.addEventListener('pointerdown', (e) => {
    for (let i = BARRAS.length - 1; i >= 0; i--) { const b = BARRAS[i]; if (!b.nodo.isConnected) { BARRAS.splice(i, 1); continue; } b.fuera(e); }
  }, true);
  function enfocar() { const b = BARRAS.find((x) => visible(x.cfg.campo || x.nodo)); if (b) { (b.cfg.campo || b.nodo).scrollIntoView({ block: 'nearest' }); b.enfocar(); return true; } return false; }
  d.addEventListener('keydown', (e) => {
    const t = e.target, escribe = t && (t.isContentEditable || /^(input|textarea|select)$/i.test(t.tagName));
    if (((e.ctrlKey || e.metaKey) && (e.key === 'k' || e.key === 'K')) || (e.key === '/' && !escribe && !e.ctrlKey && !e.metaKey && !e.altKey)) { if (enfocar()) e.preventDefault(); }
  });
  // Cuando el Más se arma o cambia, se recuerda lo que trae (para buscarlo la próxima vez desde el inicio).
  d.addEventListener('cfx-buscar-menu', () => setTimeout(recordarMenu, 50));

  // Fuente fácil: carga la lista UNA vez (se renueva cada `ttl` ms, 60 s por defecto) y filtra aquí mismo.
  //   CFX_BUSCAR.lista(async () => [{ t, d, ico, img, extra, ir | accion }], { ttl })
  function lista(cargar, o) {
    o = o || {};
    let cache = null, t = 0, prom = null;
    return async (q) => {
      if (!cache || Date.now() - t > (o.ttl || 60000)) {
        if (!prom) prom = Promise.resolve().then(cargar).then((L) => { cache = (L || []).filter((x) => x && x.t).map((x) => Object.assign({ _n: norm([x.t, x.d, x.extra].join(' ')) }, x)); t = Date.now(); prom = null; return cache; }, (e) => { prom = null; throw e; });
        await prom;
      }
      const n = norm(q), P = n.split(' ').filter(Boolean);
      return cache.filter((x) => P.every((p) => x._n.includes(p))).sort((a, b) => (norm(a.t).startsWith(n) ? 0 : 1) - (norm(b.t).startsWith(n) ? 0 : 1));
    };
  }

  window.CFX_BUSCAR = {
    montar,
    lista,
    enfocar,
    fuente: (f) => { if (f) extras.fuentes.push(f); },
    atajo: (a) => { if (typeof a === 'function') extras.atajos.push(a); else [].concat(a || []).forEach((x) => extras.atajos.push(x)); },
    norm,
    _indice: (cfg) => indice(cfg || {})  // para pruebas
  };
  // Montaje declarativo: <div data-cfx-buscar></div> (+ window.CFX_BUSCAR_CFG opcional).
  const auto = () => d.querySelectorAll('[data-cfx-buscar]').forEach((n) => { if (!n._cfxBus) montar(n, Object.assign({ texto: n.dataset.cfxBuscar || undefined }, window.CFX_BUSCAR_CFG || {})); });
  if (d.readyState === 'loading') d.addEventListener('DOMContentLoaded', auto); else auto();
})();
