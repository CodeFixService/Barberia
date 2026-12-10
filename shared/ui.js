/* CodeFix · Núcleo · Detalles de pantalla iguales en todas las apps (mismo archivo en cada repositorio; Cerebro no lo usa).
   G42a ⬆️ Subir: al pasar el 30% de lo que se puede bajar (página o ventana) aparece un botón redondo; toca → sube suave.
   G179 ⬆️ Solo tras bajar más de una pantalla y nunca encima de algo tocable (botón, link, campo, tarjeta): ahí se esconde.
   G150 📌 Títulos: ya NO se quedan fijos (G42k/G149 retirados): bajan con la página como vienen de fábrica.
        window.CFX_FIJO.arriba() = dónde termina la barra de arriba (lo usa el aviso emergente).
   G42c ✋ Ordenar a gusto: mantener presionado un elemento de una lista marcada y arrastrarlo arriba o abajo. Se guarda por usuario.
        Marcar:  <div data-cfx-orden="clave"> con hijos directos data-cfx-oi="id" (sin data-cfx-oi usa data-k o el título).
        API: CFX_ORDEN.lista(el, 'clave') marca una lista ya dibujada (ej. las tarjetas de una pantalla). */
(function () {
  'use strict';
  if (window.CFX_ORDEN) return;
  const d = document, raiz = d.documentElement;
  const quieto = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const css = d.createElement('style');
  css.textContent =
    '.cfx-subir{position:fixed;right:16px;bottom:calc(var(--cfx-subir-b,20px) + env(safe-area-inset-bottom));z-index:46;width:46px;height:46px;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;' +
    'display:grid!important;place-items:center;border-radius:50%!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-tarjeta,#fff)!important;color:var(--brand,var(--marca,#2563eb))!important;' +
    'box-shadow:0 8px 22px -6px rgba(15,23,42,.35)!important;cursor:pointer;opacity:0;transform:translateY(12px) scale(.9);pointer-events:none;transition:opacity .2s,transform .2s}' +
    '.cfx-subir.on{opacity:1;transform:none;pointer-events:auto}.cfx-subir svg{width:22px;height:22px}' +
    '[data-cfx-orden]>*{-webkit-touch-callout:none}[data-cfx-orden]>.cfx-fila,[data-cfx-orden]>*>:is(h2,h3,.cfx-aj-g){-webkit-user-select:none;user-select:none}' +
    '[data-cfx-orden]>.cfx-aj-sec>.cfx-aj-g{display:flex;align-items:center;gap:8px;cursor:grab}[data-cfx-orden]>.cfx-aj-sec>.cfx-aj-g::after{content:"";margin-left:auto;flex:none;width:14px;height:14px;opacity:.55;background:currentColor;' +
    '-webkit-mask:radial-gradient(circle,#000 1.6px,transparent 1.9px) 0 0/7px 4.7px;mask:radial-gradient(circle,#000 1.6px,transparent 1.9px) 0 0/7px 4.7px}' +
    '.cfx-arrastra{position:relative;z-index:20!important;transition:none!important;box-shadow:0 16px 36px -10px rgba(15,23,42,.45)!important;scale:1.02;opacity:.97;' +
    'outline:2px solid var(--brand,var(--marca,#2563eb));outline-offset:-2px;border-radius:14px;background:var(--cfx-tarjeta,#fff)}html.cfx-ordenando,html.cfx-ordenando *{user-select:none!important;-webkit-user-select:none!important;cursor:grabbing!important}' +
    '.cfx-orden-ok{animation:cfxOrdOk .5s ease}@keyframes cfxOrdOk{50%{scale:1.015}}' +
    '@media (prefers-reduced-motion:reduce){.cfx-subir{transition:none}.cfx-orden-ok{animation:none}}';
  (d.head || raiz).appendChild(css);

  // ---------- ⬆️ Subir ----------
  // Lo que baja: la página o la caja que la persona está bajando (ventana del núcleo, pantalla con su propio scroll).
  let caja = null;
  const btn = d.createElement('button');
  btn.type = 'button'; btn.className = 'cfx-subir no-ico'; btn.setAttribute('aria-label', 'Subir al inicio'); btn.title = 'Subir';
  btn.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 19V5M5 12l7-7 7 7"/></svg>';
  const pagina = () => d.scrollingElement || raiz;
  const vale = (e) => e && e !== pagina() && e.isConnected && e.getClientRects().length && e.scrollHeight > e.clientHeight + 40;
  function revisar() {
    if (caja && !vale(caja)) caja = null;
    const e = caja || pagina(), alto = caja ? caja.clientHeight : innerHeight;
    const max = e.scrollHeight - alto, y = e.scrollTop;
    let on = max > alto * 0.5 && y > Math.max(alto, max * 0.3) && !d.querySelector('dialog[open]');  // G179: recién tras bajar una pantalla
    if (on) {
      if (!btn.isConnected) d.body.appendChild(btn);
      raiz.style.setProperty('--cfx-subir-b', (caja ? 20 : sobreCarro()) + 'px');  // G146: sobre el menú y sobre el 🛒 (nunca debajo)
      if (tapa()) on = false;  // G179: no se pone encima de un botón o tarjeta; vuelve apenas queda libre
    }
    btn.classList.toggle('on', on);
  }
  // G179: ¿hay algo tocable bajo el lugar del ↑? (con 6px de aire). Tarjetas o zonas grandes (más de 140px de alto) no cuentan.
  const TOCABLE = 'button, a[href], input, select, textarea, summary, label, [role=button], [role=tab], [onclick]';
  function tapa() {
    const q = btn.getBoundingClientRect(); if (!q.width) return false;
    const a = 6, x1 = q.left - a, x2 = q.right + a, y1 = q.top - a - 12, y2 = q.bottom + a;  // -12: el ↑ sube 12px al aparecer
    for (const [x, y] of [[x1, y1], [x2, y1], [x1, y2], [x2, y2], [(x1 + x2) / 2, (y1 + y2) / 2], [x1, (y1 + y2) / 2], [(x1 + x2) / 2, y1]]) {
      if (x < 0 || y < 0 || x >= innerWidth || y >= innerHeight) continue;
      for (const e of d.elementsFromPoint(x, y)) {
        if (e === btn || btn.contains(e) || e === d.body || e === raiz) continue;
        if (e.closest('.cfx-carro-f, nav.cfx-barra')) break;
        const c = e.closest(TOCABLE) || (getComputedStyle(e).cursor === 'pointer' ? e : null);
        if (c && c.getBoundingClientRect().height <= 140) return true;
        break;  // solo cuenta lo que está más arriba en ese punto
      }
    }
    return false;
  }
  let raf = 0;
  addEventListener('scroll', (ev) => {
    const t = ev.target;
    if (t && t.nodeType === 1 && t !== pagina() && !t.closest('.cfx-barra, nav, .tabs, .chips') && t.scrollHeight > t.clientHeight + 40 && t.clientHeight > innerHeight * 0.35) caja = t;
    else if (t === d || t === pagina()) caja = null;
    if (!raf) raf = requestAnimationFrame(() => { raf = 0; revisar(); });
  }, { passive: true, capture: true });
  addEventListener('resize', revisar); addEventListener('hashchange', () => { caja = null; setTimeout(revisar, 300); });
  btn.addEventListener('click', () => { (caja || pagina()).scrollTo({ top: 0, behavior: quieto() ? 'auto' : 'smooth' }); btn.classList.remove('on'); });
  // Si la ventana que se bajaba se cierra, el botón vuelve a mirar la página.
  new MutationObserver(() => { if (caja && !caja.isConnected) { caja = null; revisar(); } }).observe(raiz, { childList: true, subtree: true });

  // ---------- 🛒 G146 Carrito flotante (CFX_CARRITO) ----------
  // Antes cada app tenía una barra "Ver pedido" a lo ancho abajo: el menú (que se esconde y vuelve) la tapaba y ↑ tapaba el total.
  // Ahora: 🛒 redondo y chico abajo a la derecha, SIEMPRE sobre el menú (sube y baja con él), con contador y total; ↑ va encima.
  // ✕ lo quita de la vista → 🛒 chico con contador en la cabecera (al lado de 🔔). El pedido NO se borra. Tocar cualquiera abre el pedido.
  //   CFX_CARRITO.montar({ abrir: () => …, barra: elemento viejo (se deja de mostrar), cabecera: elemento (opcional) })
  //   CFX_CARRITO.poner(cantidad, 'total en texto')   → 0 = sin carrito (no se ve ninguno de los dos)
  // Barra propia de una app que debe quedar sobre el menú: data-cfx-sobre-menu + bottom:calc(var(--cfx-carro-b,16px) + env(safe-area-inset-bottom)).
  // (Antes de que ui.js cargue, la barra no tiene la variable: por eso en tema/CSS de la app el valor por defecto alto, ej. 76px.)
  const SVG_CARRO = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="9" cy="20" r="1.4"/><circle cx="18" cy="20" r="1.4"/><path d="M2.5 3.5h2.6l2.4 11.2a1.6 1.6 0 0 0 1.6 1.3h8.3a1.6 1.6 0 0 0 1.6-1.2l1.6-6.8H6.1"/></svg>';
  const SVG_X = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>';
  css.textContent +=
    '.cfx-carro-f{position:fixed;right:16px;bottom:calc(var(--cfx-carro-b,16px) + env(safe-area-inset-bottom));z-index:44;display:flex;align-items:center;gap:6px;transition:bottom .3s cubic-bezier(.2,.8,.2,1),opacity .2s;pointer-events:none}' +
    '.cfx-carro-f[hidden]{display:none!important}.cfx-carro-f>*{pointer-events:auto}' +
    '.cfx-carro-f .cfx-carro-t{font:700 13px/1 inherit;padding:8px 10px;border-radius:999px;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#0f172a);border:1px solid var(--cfx-borde,#dce3ea);box-shadow:0 6px 16px -6px rgba(15,23,42,.35);white-space:nowrap;cursor:pointer;min-height:0!important;margin:0!important}' +
    '.cfx-carro-b{position:relative;width:56px!important;height:56px!important;aspect-ratio:1;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border-radius:50%!important;display:grid!important;place-items:center;' +
    'background:var(--ok,var(--cfx-ok,#16a34a))!important;color:#fff!important;border:0!important;box-shadow:0 10px 24px -8px rgba(15,23,42,.5)!important;cursor:pointer}.cfx-carro-b svg{width:26px;height:26px}' +
    '.cfx-carro-b .cfx-num,.cfx-carro-mini .cfx-num{position:absolute;top:-4px;right:-4px;min-width:20px;height:20px;padding:0 5px;border-radius:999px;display:grid;place-items:center;font:800 11px/1 inherit;background:#dc2626;color:#fff;box-shadow:0 0 0 2px var(--cfx-tarjeta,#fff)}' +
    '.cfx-carro-x{position:absolute;top:-8px;left:-8px;width:24px!important;height:24px!important;aspect-ratio:1;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border-radius:50%!important;display:grid!important;place-items:center;' +
    'background:var(--cfx-tarjeta,#fff)!important;color:var(--cfx-texto,#0f172a)!important;border:1px solid var(--cfx-borde,#dce3ea)!important;box-shadow:0 2px 6px rgba(0,0,0,.25);cursor:pointer}.cfx-carro-x svg{width:12px;height:12px}' +
    '.cfx-carro-x::after{content:"";position:absolute;inset:-8px}' +  /* zona de toque más grande sin agrandar el círculo */
    '.cfx-carro-mini{position:relative;flex:none;width:32px!important;height:32px!important;aspect-ratio:1;min-width:0!important;min-height:0!important;padding:0!important;margin:0 4px!important;border-radius:50%!important;display:grid!important;place-items:center;' +
    'background:var(--cfx-tarjeta,#fff)!important;color:var(--ok,var(--cfx-ok,#16a34a))!important;border:1px solid var(--cfx-borde,#dce3ea)!important;cursor:pointer}.cfx-carro-mini[hidden]{display:none!important}.cfx-carro-mini svg{width:18px;height:18px}' +
    'html.cfx-teclado .cfx-carro-f{display:none!important}' +
    '@media (prefers-reduced-motion:reduce){.cfx-carro-f{transition:none}}';
  // Altura que ocupa el menú de abajo, SIN su animación (así ↑ y 🛒 se acomodan al tiro, no a medio camino).
  function altoMenu() {
    const n = d.querySelector('nav.cfx-barra');
    if (!n || innerWidth >= 900 || n.classList.contains('cfx-escondida') || raiz.classList.contains('cfx-teclado') || !n.getClientRects().length) return 0;
    const st = getComputedStyle(n); if (st.display === 'none' || st.visibility === 'hidden') return 0;
    let ty = 0; try { if (st.transform && st.transform !== 'none') ty = new DOMMatrix(st.transform).m42; } catch (e) { ty = 0; }
    const top = n.getBoundingClientRect().top - ty;
    return top < innerHeight && top > innerHeight * 0.4 ? Math.round(innerHeight - top) : 0;
  }
  const K = { n: 0, total: '', abrir: null, min: false, f: null, mini: null, cab: null };
  try { K.min = sessionStorage.getItem('cfx-carro-min') === '1'; } catch (e) { /* sin almacenamiento */ }
  const tapado = () => !!d.querySelector('dialog[open], .cfx-mv, .cfx-hoja-m');
  const carroB = () => { const a = altoMenu(); return a ? a + 12 : 16; };
  function sobreCarro() {
    const a = altoMenu(), base = a ? a + 12 : 20;
    let b = K.f && !K.f.hidden ? carroB() + 56 + 12 : base;
    // Barras propias de una app que también van sobre el menú (Barbería: servicios elegidos + "Vaciar"): ↑ queda encima de ellas.
    d.querySelectorAll('[data-cfx-sobre-menu]').forEach((x) => { if (!x.getClientRects().length) return; const r = x.getBoundingClientRect(); if (r.height && r.top < innerHeight && r.bottom > innerHeight * 0.6) b = Math.max(b, Math.round(innerHeight - r.top + 12)); });
    return b;
  }
  function lugar() {
    raiz.style.setProperty('--cfx-carro-b', carroB() + 'px');
    if (K.f) K.f.hidden = !(K.n > 0 && !K.min) || tapado();
    if (K.mini) K.mini.hidden = !(K.n > 0 && K.min);
    if (btn.classList.contains('on') && !caja) raiz.style.setProperty('--cfx-subir-b', sobreCarro() + 'px');
  }
  function cabCarro() {
    if (K.cab && K.cab.isConnected) return K.cab;
    return d.querySelector('.cfx-cab') || [...d.querySelectorAll('header')].find((x) => { const s = getComputedStyle(x); return /fixed|sticky/.test(s.position) && x.getClientRects().length; }) || d.querySelector('header');
  }
  function armar() {
    if (!K.f) {
      K.f = d.createElement('div'); K.f.className = 'cfx-carro-f'; K.f.hidden = true;
      K.f.innerHTML = '<button type="button" class="cfx-carro-t no-ico" data-cfx-queda></button><button type="button" class="cfx-carro-b no-ico" data-cfx-queda>' + SVG_CARRO + '<span class="cfx-num">0</span>' +
        '<span class="cfx-carro-x" role="button" tabindex="0" aria-label="Quitar el carrito de la vista (el pedido no se borra)">' + SVG_X + '</span></button>';
      const x = K.f.querySelector('.cfx-carro-x');
      const quitar = (e) => { e.preventDefault(); e.stopPropagation(); K.min = true; try { sessionStorage.setItem('cfx-carro-min', '1'); } catch (er) { /* nada */ } pintar(); };
      x.addEventListener('click', quitar); x.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') quitar(e); });
      K.f.querySelector('.cfx-carro-b').addEventListener('click', (e) => { if (!e.target.closest('.cfx-carro-x')) abrirPedido(); });
      K.f.querySelector('.cfx-carro-t').addEventListener('click', abrirPedido);
    }
    if (!K.f.isConnected && d.body) d.body.appendChild(K.f);
    const cab = cabCarro();
    if (!K.mini) {
      K.mini = d.createElement('button'); K.mini.type = 'button'; K.mini.className = 'cfx-carro-mini no-ico'; K.mini.hidden = true; K.mini.dataset.cfxQueda = '';
      K.mini.innerHTML = SVG_CARRO + '<span class="cfx-num">0</span>';
      K.mini.addEventListener('click', abrirPedido);
    }
    if (cab && K.mini.parentNode !== cab) {
      const camp = cab.querySelector('[data-cfx-campana]');
      if (camp && camp.parentNode === cab) cab.insertBefore(K.mini, camp); else cab.appendChild(K.mini);
    }
  }
  function abrirPedido() { if (typeof K.abrir === 'function') try { K.abrir(); } catch (e) { /* la app sigue */ } }
  function pintar() {
    if (!K.n && !K.f) return;
    armar();
    const n = K.n > 99 ? '99+' : String(K.n), etq = 'Ver pedido: ' + K.n + (K.n === 1 ? ' producto' : ' productos') + (K.total ? ' · ' + K.total : '');
    K.f.querySelector('.cfx-carro-b .cfx-num').textContent = n; K.mini.querySelector('.cfx-num').textContent = n;
    K.f.querySelector('.cfx-carro-b').setAttribute('aria-label', etq); K.mini.setAttribute('aria-label', etq); K.mini.title = etq;
    const t = K.f.querySelector('.cfx-carro-t'); t.textContent = K.total; t.hidden = !K.total; t.setAttribute('aria-label', etq);
    lugar(); revisar();
  }
  window.CFX_CARRITO = {
    montar(o) {
      o = o || {};
      K.abrir = o.abrir || K.abrir;
      if (o.cabecera) K.cab = typeof o.cabecera === 'string' ? d.querySelector(o.cabecera) : o.cabecera;
      const v = typeof o.barra === 'string' ? d.querySelector(o.barra) : o.barra;
      if (v) v.dataset.cfxCarroViejo = '';  // la barra antigua deja de mostrarse: su botón es ahora el 🛒 (misma acción)
      return this;
    },
    poner(n, total) {
      K.n = Math.max(0, parseInt(n, 10) || 0); K.total = total == null ? '' : String(total);
      if (!K.n && K.min) { K.min = false; try { sessionStorage.removeItem('cfx-carro-min'); } catch (e) { /* nada */ } }  // carrito vacío: la próxima vez vuelve el flotante
      pintar();
    },
    mostrar() { K.min = false; try { sessionStorage.removeItem('cfx-carro-min'); } catch (e) { /* nada */ } pintar(); },
    estado: () => ({ n: K.n, total: K.total, min: K.min })
  };
  css.textContent += '[data-cfx-carro-viejo]{display:none!important}';
  let rafC = 0;
  const pronto = () => { if (!rafC) rafC = requestAnimationFrame(() => { rafC = 0; lugar(); }); };  // --cfx-carro-b siempre al día (lo usan las barras propias)
  addEventListener('scroll', pronto, { passive: true, capture: true }); addEventListener('resize', pronto);
  // El menú se esconde/aparece cambiando su clase (y el teclado o las hojas cambian la página): el 🛒 y ↑ lo siguen al tiro.
  new MutationObserver(pronto).observe(raiz, { attributes: true, attributeFilter: ['class'], subtree: true, childList: true });

  // ---------- 📌 Títulos: G150 ya NO se fijan (bajan con la página, normal). Solo queda saber dónde termina la barra de arriba. ----------
  // Dónde queda pegada (sticky: su "top", aunque todavía no haya llegado; fija: donde está).
  const arriba = (x, st, r) => st.position === 'sticky' && /px$/.test(st.top) ? parseFloat(st.top) : r.top;
  const cabecera = () => {
    const h = [...d.querySelectorAll('header')].find((x) => { const s = getComputedStyle(x); return (s.position === 'fixed' || s.position === 'sticky') && x.getClientRects().length && x.getBoundingClientRect().top <= 1; });
    let b = h ? Math.max(0, Math.round(h.getBoundingClientRect().bottom)) : 0;
    // G138: también las pestañas fijas que van bajo la cabecera (Mi Caja, tienda): el título queda DEBAJO de ellas, no escondido detrás.
    if (b) for (let i = 0; i < 3; i++) {
      const n = [...d.querySelectorAll('nav:not(.cfx-barra), .tabs, [data-cfx-pestanas]')].find((x) => { const st = getComputedStyle(x); if (!/fixed|sticky/.test(st.position) || x.closest('dialog, .cfx-hoja-m')) return false;
        const r = x.getBoundingClientRect(), t = arriba(x, st, r); return r.height > 0 && r.height < 160 && r.width > innerWidth * 0.5 && t <= b + 8 && t + r.height > b + 1; });
      if (!n) break; b = Math.round(arriba(n, getComputedStyle(n), n.getBoundingClientRect()) + n.getBoundingClientRect().height);
    }
    return b;
  };
  window.CFX_FIJO = { arriba: cabecera, fijar() { /* G150: los títulos ya no se fijan */ } };  // el aviso emergente (ayuda.js) baja justo debajo de la barra de arriba

  // ---------- ✋ Ordenar ----------
  const quien = () => {
    try {
      for (let i = 0; i < localStorage.length; i++) {
        const k = localStorage.key(i);
        if (/^sb-.*-auth-token$/.test(k)) { const u = (JSON.parse(localStorage.getItem(k)) || {}).user; if (u && u.id) return u.id; }
      }
    } catch (e) { /* sin almacenamiento */ }
    return 'yo';
  };
  const llave = (c) => 'cfx-orden:' + location.pathname.replace(/index\.html$/, '') + ':' + quien() + ':' + c;
  const norm = (t) => String(t || '').replace(/[\p{Extended_Pictographic}️‍]/gu, '').replace(/\s+/g, ' ').trim().toLowerCase().slice(0, 60);
  const idDe = (e) => e.dataset.cfxOi || e.dataset.k || norm((e.querySelector('h2, h3, b') || e).textContent);
  const items = (l) => [...l.children].filter((e) => e.nodeType === 1 && (e.dataset.cfxOi || e.dataset.k || l.dataset.cfxOrdenTodo) && !e.classList.contains('cfx-oc'));
  function aplicar(l) {
    let g; try { g = JSON.parse(localStorage.getItem(llave(l.dataset.cfxOrden)) || 'null'); } catch (e) { g = null; }
    if (!Array.isArray(g) || !g.length) return;
    const L = items(l); if (L.length < 2) return;
    const pos = (e) => { const i = g.indexOf(idDe(e)); return i < 0 ? 1e6 + L.indexOf(e) : i; };
    const orden = L.slice().sort((a, b) => pos(a) - pos(b));
    if (orden.every((e, i) => e === L[i])) return;
    const marcas = L.map((e) => { const m = d.createComment(''); e.before(m); return m; });
    orden.forEach((e, i) => marcas[i].replaceWith(e));
  }
  const guardar = (l) => { try { localStorage.setItem(llave(l.dataset.cfxOrden), JSON.stringify(items(l).map(idDe))); } catch (e) { /* lleno */ } };
  function preparar(l) {
    if (l._cfxOrd === l.children.length + ':' + l.dataset.cfxOrden) return;
    l._cfxOrd = l.children.length + ':' + l.dataset.cfxOrden;
    aplicar(l);
  }
  const revisarListas = () => d.querySelectorAll('[data-cfx-orden]').forEach(preparar);
  let tOrd = 0;
  new MutationObserver(() => { clearTimeout(tOrd); tOrd = setTimeout(revisarListas, 60); }).observe(raiz, { childList: true, subtree: true });

  let arm = null, drag = null;
  const lista = (e) => { const l = e.parentElement; return l && l.dataset && l.dataset.cfxOrden ? l : null; };
  const deEvento = (t) => {
    // El más cercano al dedo: una opción dentro de una sección gana sobre la sección completa.
    for (let x = t; x && x.nodeType === 1 && x !== d.body; x = x.parentElement) { const l = lista(x); if (l && items(l).includes(x) && items(l).length > 1) return x; }
    return null;
  };
  d.addEventListener('pointerdown', (e) => {
    if (e.button > 0 || drag) return;
    if (e.target.closest('input, textarea, select, [contenteditable], .cfx-hm-cab, .cfx-hm-pie')) return;
    const it = deEvento(e.target); if (!it) return;
    arm = { it, x: e.clientX, y: e.clientY, id: e.pointerId, t: setTimeout(() => empezar(e.clientY), 480) };
  }, true);
  function empezar(y) {
    if (!arm) return;
    const it = arm.it, l = lista(it); arm = null;
    drag = { it, l, y0: y, top0: it.getBoundingClientRect().top, cambio: false };
    raiz.classList.add('cfx-ordenando'); it.classList.add('cfx-arrastra');
    try { navigator.vibrate && navigator.vibrate(15); } catch (e) { /* nada */ }
  }
  const cancelarArm = () => { if (arm) { clearTimeout(arm.t); arm = null; } };
  d.addEventListener('pointermove', (e) => {
    if (arm && Math.hypot(e.clientX - arm.x, e.clientY - arm.y) > 10) cancelarArm();
    if (!drag) return;
    e.preventDefault();
    const { it, l } = drag;
    const L = items(l).filter((x) => x !== it);
    // Se mueve en la lista donde va quedando y la tarjeta sigue al dedo.
    let antes = null;
    for (const x of L) { const r = x.getBoundingClientRect(); if (e.clientY < r.top + r.height / 2) { antes = x; break; } }
    const actualSig = items(l)[items(l).indexOf(it) + 1] || null;
    if (antes !== actualSig) {
      if (antes) antes.before(it); else { const u = L[L.length - 1]; if (u) u.after(it); }
      drag.cambio = true;
    }
    const cur = parseFloat(String(it.style.translate || '0 0').split(' ')[1]) || 0, nat = it.getBoundingClientRect().top - cur;
    it.style.translate = '0 ' + Math.round(drag.top0 + e.clientY - drag.y0 - nat) + 'px';
    // Cerca del borde: baja o sube solo.
    const sc = it.closest('.cfx-hm-zona') || pagina(), r = sc === pagina() ? { top: 0, bottom: innerHeight } : sc.getBoundingClientRect();
    if (e.clientY < r.top + 70) sc.scrollTop -= 12; else if (e.clientY > r.bottom - 90) sc.scrollTop += 12;
  }, { passive: false, capture: true });
  // Mientras se arrastra con el dedo, la pantalla no se mueve.
  // G48: el dedo siempre tiembla un poco; solo se cancela si se movió de verdad (más de 10 px = quiere bajar la pantalla).
  d.addEventListener('touchmove', (e) => {
    if (drag) return e.preventDefault();
    const t = e.touches && e.touches[0]; if (arm && (!t || Math.hypot(t.clientX - arm.x, t.clientY - arm.y) > 10)) cancelarArm();
  }, { passive: false, capture: true });
  d.addEventListener('contextmenu', (e) => { if (arm || drag) e.preventDefault(); }, true);
  d.addEventListener('selectstart', (e) => { if (arm || drag) e.preventDefault(); }, true);  // mantener presionado un título no selecciona el texto
  const soltar = () => {
    cancelarArm();
    if (!drag) return;
    const { it, l, cambio } = drag; drag = null;
    it.classList.remove('cfx-arrastra'); it.style.translate = '';
    raiz.classList.remove('cfx-ordenando');
    // El toque que terminó el arrastre no debe abrir la opción.
    const tragar = (ev) => { ev.preventDefault(); ev.stopPropagation(); };
    d.addEventListener('click', tragar, { capture: true, once: true }); setTimeout(() => d.removeEventListener('click', tragar, true), 350);
    if (cambio) { guardar(l); it.classList.add('cfx-orden-ok'); setTimeout(() => it.classList.remove('cfx-orden-ok'), 600); }
  };
  d.addEventListener('pointerup', soltar, true); d.addEventListener('pointercancel', soltar, true);
  // Pista una vez: cómo se ordena (usa las pistas de la barra si están).
  setInterval(() => {
    if (!window.CodeFixBarra || !CodeFixBarra.pista || window.CFX_SIN_PISTAS || window.CFX_SIN_HOLA) return;
    const l = [...d.querySelectorAll('[data-cfx-orden]')].find((x) => items(x).length > 2 && x.getClientRects().length && x.getBoundingClientRect().top < innerHeight - 120 && x.getBoundingClientRect().bottom > 80);
    if (l) CodeFixBarra.pista('ordenar', l, 'Mantén presionado para ordenar', 'arriba');
  }, 4000);

  window.CFX_ORDEN = {
    lista(el, clave, todo) { if (!el) return; el.dataset.cfxOrden = clave; if (todo) el.dataset.cfxOrdenTodo = '1'; el._cfxOrd = ''; preparar(el); },
    borrar(clave) { try { localStorage.removeItem(llave(clave)); } catch (e) { /* nada */ } },
    // G113 d: leer/guardar un dato propio de la persona con la misma llave (orden de las páginas del Más, nombres editados).
    leer(clave) { try { return JSON.parse(localStorage.getItem(llave(clave)) || 'null'); } catch (e) { return null; } },
    guardar(clave, v) { try { localStorage.setItem(llave(clave), JSON.stringify(v)); } catch (e) { /* lleno */ } }
  };
  window.CFX_SUBIR = { revisar };
  if (d.readyState === 'loading') d.addEventListener('DOMContentLoaded', () => { revisarListas(); }); else { revisarListas(); }
})();

/* G52b 💬 Avisos propios en vez de los de Chrome (confirm / prompt / alert): misma tarjeta, colores y letra de la app; solo cambia el texto.
   API (todas devuelven una promesa):  CFX_DIALOGO.confirmar(texto, { si, no, peligro }) → true/false
        CFX_DIALOGO.pedir(texto, valor, { tipo, si }) → texto escrito o null       CFX_DIALOGO.avisar(texto) → al cerrar
   window.alert queda reemplazado (no bloquea). confirm/prompt de Chrome NO se reemplazan solos (son síncronos): usar estas funciones con await. */
(function () {
  'use strict';
  if (window.CFX_DIALOGO) return;
  const d = document;
  const PELIGRO = /eliminar|borrar|quitar|anular|bloquear|vaciar|reemplazar|desconectar|cancelar (este|tu|el) |limpiar/i;
  let css = null;
  function estilo() {
    if (css) return; css = d.createElement('style');
    css.textContent = '.cfx-dlg{position:fixed;inset:0;z-index:2147483000;display:flex;align-items:flex-end;justify-content:center;padding:0 0 env(safe-area-inset-bottom);background:rgba(8,12,24,.55);' +
      'backdrop-filter:blur(2px);-webkit-backdrop-filter:blur(2px);font-family:var(--cfx-letra,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif);animation:cfxDlgF .16s ease both}' +
      '.cfx-dlg-c{box-sizing:border-box;width:100%;max-width:520px;margin:0 auto;padding:18px 16px 16px;border-radius:20px 20px 0 0;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);' +
      'border:1px solid var(--cfx-borde,#dce3ea);border-bottom:0;box-shadow:0 -12px 40px -12px rgba(0,0,0,.45);animation:cfxDlgS .2s cubic-bezier(.2,.8,.2,1) both}' +
      '.cfx-dlg-t{margin:0 0 14px;font-size:16px;line-height:1.4;font-weight:600;white-space:pre-line;overflow-wrap:anywhere}' +
      '.cfx-dlg-i{box-sizing:border-box;width:100%;margin:0 0 14px;padding:12px;border-radius:12px;border:1.5px solid var(--cfx-borde,#dce3ea);background:var(--cfx-campo,#f7f9fb);color:inherit;font:inherit;font-size:16px}' +
      '.cfx-dlg-l{list-style:none;margin:0 0 14px;padding:0;display:flex;flex-direction:column;gap:6px;max-height:45vh;overflow:auto}' +
      '.cfx-dlg-l li{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 14px;border-radius:14px;background:var(--cfx-campo,#f1f4f7);border:1px solid var(--cfx-borde,#dce3ea);font-size:15px;font-weight:600;overflow-wrap:anywhere}' +
      '.cfx-dlg-l li span{flex:none;font-weight:500;font-size:13px;opacity:.75}' +
      '.cfx-dlg-i:focus{outline:2px solid var(--brand,#2563eb);outline-offset:0}.cfx-dlg-b{display:flex;gap:10px}' +
      '.cfx-dlg-b button{flex:1;min-height:46px;border-radius:14px;border:0;font:inherit;font-weight:700;font-size:15px;cursor:pointer}' +
      '.cfx-dlg-no{background:var(--cfx-campo,#f1f4f7);color:var(--cfx-texto,#111827);border:1px solid var(--cfx-borde,#dce3ea)!important}' +
      '.cfx-dlg-si{background:var(--brand,#2563eb);color:var(--brand-ink,#fff)}.cfx-dlg-si.peligro{background:var(--cfx-rojo,#dc2626);color:#fff}' +
      'dialog.cfx-dlg{border:0;margin:0;width:auto;height:auto;max-width:none;max-height:none;color:inherit;overflow:visible}dialog.cfx-dlg::backdrop{background:transparent}' +
      '@keyframes cfxDlgF{from{opacity:0}}@keyframes cfxDlgS{from{transform:translateY(24px);opacity:.6}}' +
      '@media (min-width:700px){.cfx-dlg{align-items:center}.cfx-dlg-c{border-radius:20px;border-bottom:1px solid var(--cfx-borde,#dce3ea)}}' +
      '@media (prefers-reduced-motion:reduce){.cfx-dlg,.cfx-dlg-c{animation:none}}';
    (d.head || d.documentElement).appendChild(css);
  }
  function abrir(texto, o) {
    estilo();
    return new Promise((fin) => {
      const antes = d.activeElement, v = d.createElement('dialog');  // G55: <dialog> modal → queda ENCIMA de otra ventana abierta (antes quedaba detrás y no se podía tocar)
      v.className = 'cfx-dlg'; v.setAttribute('role', 'presentation');
      const c = d.createElement('div'); c.className = 'cfx-dlg-c'; c.setAttribute('role', o.input ? 'dialog' : 'alertdialog'); c.setAttribute('aria-modal', 'true');
      const t = d.createElement('p'); t.className = 'cfx-dlg-t'; t.id = 'cfxDlgT' + Date.now(); t.textContent = String(texto == null ? '' : texto); c.setAttribute('aria-labelledby', t.id); c.appendChild(t);
      // G113 a: opción lista → cada elemento en su fila con fondo redondeado (texto o { t, d }: nombre + detalle a la derecha)
      if (Array.isArray(o.lista) && o.lista.length) { const ul = d.createElement('ul'); ul.className = 'cfx-dlg-l';
        o.lista.forEach((x) => { const li = d.createElement('li'), n = d.createElement('b'); n.textContent = String(x && typeof x === 'object' ? x.t : x); li.appendChild(n);
          if (x && typeof x === 'object' && x.d != null && x.d !== '') { const s = d.createElement('span'); s.textContent = String(x.d); li.appendChild(s); } ul.appendChild(li); });
        c.appendChild(ul); }
      let inp = null;
      if (o.input) { inp = d.createElement('input'); inp.className = 'cfx-dlg-i'; inp.type = o.tipo || 'text'; inp.value = o.valor == null ? '' : String(o.valor); if (o.tipo === 'number') inp.inputMode = 'decimal'; c.appendChild(inp); }
      const b = d.createElement('div'); b.className = 'cfx-dlg-b';
      const si = d.createElement('button'); si.type = 'button'; si.className = 'cfx-dlg-si' + (o.peligro ? ' peligro' : ''); si.textContent = o.si || 'Aceptar';
      if (o.no !== false) { const no = d.createElement('button'); no.type = 'button'; no.className = 'cfx-dlg-no'; no.textContent = o.no || 'Cancelar'; no.onclick = () => cerrar(o.vacio); b.appendChild(no); }
      b.appendChild(si); c.appendChild(b); v.appendChild(c);
      function cerrar(r) { d.removeEventListener('keydown', tecla, true); try { v.close(); } catch (e) { /* nada */ } v.remove(); try { if (antes && antes.focus) antes.focus({ preventScroll: true }); } catch (e) { /* nada */ } fin(r); }
      function tecla(e) { if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); cerrar(o.vacio); } else if (e.key === 'Enter' && (inp ? d.activeElement === inp : true)) { e.preventDefault(); si.click(); } }
      si.onclick = () => cerrar(inp ? inp.value : o.lleno);
      v.addEventListener('click', (e) => { if (e.target === v) cerrar(o.vacio); });
      d.addEventListener('keydown', tecla, true);
      v.addEventListener('cancel', (e) => { e.preventDefault(); cerrar(o.vacio); });
      d.body.appendChild(v);
      try { v.showModal(); } catch (e) { v.setAttribute('open', ''); }
      setTimeout(() => { if (inp) { inp.focus(); inp.select(); } else si.focus(); }, 30);
    });
  }
  // El botón rojo dice la acción ("Eliminar", "Quitar"…), no "Aceptar".
  const verbo = (t) => { const m = String(t).match(PELIGRO); if (!m) return null; const v = m[0].trim().split(' ')[0].toLowerCase(); return v === 'cancelar' ? 'Sí, cancelar' : v[0].toUpperCase() + v.slice(1); };
  const confirmar = (texto, o = {}) => { const pel = o.peligro != null ? o.peligro : PELIGRO.test(String(texto));
    return abrir(texto, { si: o.si || (pel && verbo(texto)) || undefined, no: o.no || (pel ? 'No' : undefined), peligro: pel, vacio: false, lleno: true, lista: o.lista }); };
  const pedir = (texto, valor, o = {}) => abrir(texto, { input: true, valor, tipo: o.tipo, si: o.si || 'Listo', vacio: null });
  const avisar = (texto, o = {}) => abrir(texto, { si: o.si || 'Entendido', no: false, vacio: undefined, lleno: undefined, lista: o.lista });
  window.CFX_DIALOGO = { confirmar, pedir, avisar };

  // ---------- G113 b · 🗂️ CFX_CAJA: elegir entre muchas opciones (CSS .ca en tema.css) ----------
  // CFX_CAJA.montar(cont, { opciones: [{ id, t, sub?, img?, ico?, color? }], actual, alElegir(id), aviso?, titulo?, extra?(op, editando), pie?(editando), dato? })
  //  img = URL (si no carga → cuadro neutro) · ico = emoji/HTML ya seguro · color = punto de color. Devuelve { pintar, actual() }.
  const escH = (x) => String(x == null ? '' : x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  function caja(cont, o) {
    o = o || {}; let abierta = false; const st = { editando: false };
    const ops = () => (typeof o.opciones === 'function' ? o.opciones() : o.opciones) || [];
    const dato = o.dato || 'ca-op';
    const fig = (x) => x.img ? '<img class="ca-img" alt="" src="' + escH(x.img) + '">' : x.color ? '<i class="ca-img ca-punto" style="background:' + escH(x.color) + '"></i>' : x.ico ? '<span class="ca-img" aria-hidden="true">' + x.ico + '</span>' : '';
    function pintar() {
      const L = ops(); const a = L.find((x) => String(x.id) === String(o.actual)) || L[0]; if (!a) { cont.innerHTML = ''; return; }
      o.actual = a.id;
      cont.innerHTML = '<div class="ca' + (abierta ? ' abierta' : '') + '">' +
        '<button type="button" class="ca-btn" data-ca="abrir" aria-expanded="' + abierta + '"' + (o.titulo ? ' aria-label="' + escH(o.titulo + ': ' + a.t) + '"' : '') + '>' + fig(a) +
          '<span class="ca-txt"><b>' + escH(a.t) + '</b><small>' + escH(abierta ? (o.titulo || 'Elige una opción') : (o.aviso || 'Toca para cambiar')) + '</small></span><span class="ca-flecha" aria-hidden="true"></span></button>' +
        (abierta ? '<div class="ca-lista" role="listbox">' + L.map((x) => { const on = String(x.id) === String(a.id); return '<div class="ca-fila' + (on ? ' on' : '') + '">' +
            '<button type="button" class="ca-op" role="option" aria-selected="' + on + '" data-' + dato + '="' + escH(x.id) + '">' + fig(x) +
              '<span class="ca-txt"><b>' + escH(x.t) + '</b>' + (x.sub ? '<small>' + escH(x.sub) + '</small>' : '') + '</span>' + (on ? '<span class="ca-ok" aria-hidden="true">' + (window.CodeFixIconos ? window.CodeFixIconos.ic('check', 'solo') : '✓') + '</span>' : '') + '</button>' +
            (o.extra ? (o.extra(x, st.editando) || '') : '') + '</div>'; }).join('') + (o.pie ? (o.pie(st.editando) || '') : '') + '</div>' : '') + '</div>';
      const sin = (i) => { const s2 = d.createElement('span'); s2.className = 'ca-img sin'; i.replaceWith(s2); };
      cont.querySelectorAll('img.ca-img').forEach((i) => { if (i.complete && !i.naturalWidth) sin(i); else i.onerror = () => sin(i); });
    }
    const clave = dato.replace(/-([a-z])/g, (m, c) => c.toUpperCase());
    cont.onclick = (ev) => {
      const b = ev.target.closest('[data-ca],[data-' + dato + ']');
      if (b && b.dataset.ca === 'abrir') { abierta = !abierta; st.editando = false; return pintar(); }
      if (b && b.dataset[clave] != null) { abierta = false; const id = b.dataset[clave]; if (String(id) === String(o.actual)) return pintar();
        const op = ops().find((x) => String(x.id) === id); o.actual = op ? op.id : id; pintar(); return o.alElegir && o.alElegir(o.actual); }
      if (o.alTocar) o.alTocar(ev, st, pintar);
    };
    pintar();
    return { pintar, actual: () => o.actual, estado: st };
  }
  window.CFX_CAJA = { montar: caja };
  window.alert = (t) => { window.CFX_DIALOGO.avisar(t); };
})();

/* G58 🔔 Avisos modernos (toast) iguales en todas las apps: tarjeta que sobresale (sombra 3D), ícono según el tipo,
   barrita de carga que se va vaciando, al final se difumina y desaparece. Se borra deslizándola hacia el lado o con la ✕
   (la ✕ no se puede tocar mientras el aviso está apareciendo). Mantener el dedo encima pausa la barrita.
   API: CFX_AVISO(texto, { tipo: 'ok'|'error'|'info', ms, accion: { texto, fn } }) → el aviso. Cada app llama a su toast() de siempre
   y este lo dibuja (si el núcleo no cargó, la app usa su aviso viejo). Máximo 3 a la vez. */
(function () {
  'use strict';
  if (window.CFX_AVISO) return;
  const d = document, quieto = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  let pila = null;
  const ICO = {
    ok: '<path d="M20 6 9 17l-5-5"/>',
    error: '<path d="M12 8v5M12 16.5v.01"/><path d="M10.3 3.9 2.4 17.5A2 2 0 0 0 4.1 20.5h15.8a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8v.01"/>'
  };
  function estilo() {
    if (pila) return;
    const s = d.createElement('style');
    s.textContent =
      '.cfx-tsts{position:fixed;left:50%;top:calc(10px + env(safe-area-inset-top));transform:translateX(-50%);z-index:2147483100;width:min(94vw,440px);display:flex;flex-direction:column;gap:8px;pointer-events:none;font-family:var(--cfx-letra,system-ui,sans-serif)}' +
      '.cfx-tst{--c:var(--brand,var(--marca,#2563eb));position:relative;display:flex;align-items:center;gap:10px;padding:12px 12px 15px 12px;border-radius:16px;overflow:hidden;pointer-events:auto;touch-action:pan-y;' +
      'background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);border:1px solid var(--cfx-borde,#dce3ea);' +
      'box-shadow:0 1px 0 rgba(255,255,255,.06) inset,0 2px 4px rgba(15,23,42,.08),0 14px 34px -10px rgba(15,23,42,.42);' +
      'animation:cfxAvEntra .38s cubic-bezier(.2,.9,.25,1.15) both;transition:transform .25s ease,opacity .25s ease,filter .25s ease}' +
      '.cfx-tst.ok{--c:var(--cfx-ok,#16a34a)}.cfx-tst.error{--c:var(--cfx-mal,#dc2626)}' +
      '.cfx-tst-i{flex:none;display:grid;place-items:center;width:34px;height:34px;border-radius:11px;color:#fff;background:var(--c);box-shadow:0 6px 14px -6px var(--c)}' +
      '.cfx-tst-i svg{width:19px;height:19px}.cfx-tst-t{flex:1;min-width:0;font-size:14.5px;line-height:1.35;font-weight:600;overflow-wrap:anywhere;white-space:pre-line}' +
      '.cfx-tst-a{flex:none;min-height:34px;padding:0 12px;border-radius:10px;border:0;background:color-mix(in srgb,var(--c) 14%,transparent);color:var(--c);font:inherit;font-weight:700;font-size:13.5px;cursor:pointer}' +
      '.cfx-tst-x{flex:none;display:grid;place-items:center;width:30px;height:30px;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border-radius:50%!important;border:0!important;background:transparent!important;color:var(--cfx-texto-2,#5b6472)!important;cursor:pointer;transition:opacity .2s}' +
      '.cfx-tst-x svg{width:16px;height:16px}.cfx-tst.entrando .cfx-tst-x{opacity:.3;pointer-events:none}' +
      '.cfx-tst-b{position:absolute;left:0;right:0;bottom:0;height:4px;background:color-mix(in srgb,var(--c) 14%,transparent)}' +
      '.cfx-tst-b i{display:block;height:100%;width:100%;background:var(--c);border-radius:0 4px 4px 0;transform-origin:left;animation:cfxAvBarra var(--ms,3000ms) linear forwards}' +
      '.cfx-tst.pausa .cfx-tst-b i{animation-play-state:paused}' +
      '.cfx-tst.sale{opacity:0;filter:blur(6px);transform:scale(.96) translateY(-6px);pointer-events:none}' +
      '.cfx-tst.arrastra{transition:none;animation:none}' +
      '@keyframes cfxAvEntra{from{opacity:0;transform:translateY(-18px) scale(.94)}}@keyframes cfxAvBarra{to{transform:scaleX(0)}}' +
      '@media (prefers-reduced-motion:reduce){.cfx-tst{animation:none;transition:opacity .2s}.cfx-tst.sale{filter:none;transform:none}}' +
      '@media print{.cfx-tsts{display:none}}';
    (d.head || d.documentElement).appendChild(s);
    pila = d.createElement('div'); pila.className = 'cfx-tsts'; pila.setAttribute('role', 'status'); pila.setAttribute('aria-live', 'polite');
    d.body.appendChild(pila);
  }
  const tipoDe = (t) => /^\s*(⚠️|❌|⛔|🚫)|\b(error|no se pudo|falló|fall[oó]|inválid|incorrect|sin conexión)/i.test(t) ? 'error' : /^\s*(✅|✔️|🎉|👍)|\b(listo|guardad|enviad|copiad|creado|agregad|actualizad)/i.test(t) ? 'ok' : 'info';
  function aviso(texto, o) {
    o = o || {}; texto = String(texto == null ? '' : texto);
    if (!d.body) return null;
    estilo();
    if (!pila.isConnected) d.body.appendChild(pila);
    const tipo = o.tipo || (o.error ? 'error' : tipoDe(texto));
    const ms = Math.max(1500, +o.ms || (o.accion ? 8000 : tipo === 'error' ? 5000 : 3200));
    // el mismo texto otra vez → no se apila: se reinicia el que ya está
    for (const v of pila.children) if (v._t === texto && !v.classList.contains('sale')) { v._reiniciar(); return v; }
    while (pila.children.length >= 3) pila.firstElementChild._cerrar(true);
    const v = d.createElement('div'); v.className = 'cfx-tst entrando ' + tipo; v._t = texto; v.style.setProperty('--ms', ms + 'ms');
    if (tipo === 'error') v.setAttribute('role', 'alert');
    v.innerHTML = '<span class="cfx-tst-i"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICO[tipo] + '</svg></span>' +
      '<span class="cfx-tst-t"></span><button type="button" class="cfx-tst-x no-ico" aria-label="Cerrar aviso"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18"/></svg></button>' +
      '<span class="cfx-tst-b" aria-hidden="true"><i></i></span>';
    v.querySelector('.cfx-tst-t').textContent = texto.replace(/^\s*(✅|✔️|❌|⚠️|⛔|🚫|ℹ️)\uFE0F?\s*/u, '');  // el ícono de la izquierda ya lo dice
    if (o.accion && o.accion.texto) {
      const a = d.createElement('button'); a.type = 'button'; a.className = 'cfx-tst-a no-ico'; a.textContent = o.accion.texto;
      a.onclick = () => { try { o.accion.fn && o.accion.fn(); } finally { cerrar(); } };
      v.insertBefore(a, v.querySelector('.cfx-tst-x'));
    }
    let fin = null, resta = ms, desde = 0, ido = false;
    const correr = () => { clearTimeout(fin); desde = Date.now(); fin = setTimeout(cerrar, resta); };
    const pausar = () => { if (ido || v.classList.contains('pausa')) return; clearTimeout(fin); resta = Math.max(400, resta - (Date.now() - desde)); v.classList.add('pausa'); };
    const seguir = () => { if (ido || !v.classList.contains('pausa')) return; v.classList.remove('pausa'); correr(); };
    function cerrar(ya) {
      if (ido) { if (ya) v.remove(); return; }  // 🐞 barrido: el 4.º aviso con el más viejo ya saliendo colgaba la página (while sin fin)
      ido = true; clearTimeout(fin); v.classList.add('sale');
      if (ya || quieto()) v.remove(); else setTimeout(() => v.remove(), 260);
    }
    v._cerrar = cerrar;
    v._reiniciar = () => { resta = ms; const b = v.querySelector('.cfx-tst-b i'); b.style.animation = 'none'; void b.offsetWidth; b.style.animation = ''; v.classList.remove('pausa'); correr(); };
    v.querySelector('.cfx-tst-x').onclick = () => cerrar();
    setTimeout(() => v.classList.remove('entrando'), quieto() ? 0 : 420);
    // deslizar hacia el lado para borrar
    let x0 = null, y0 = 0, dx = 0, lado = false;
    v.addEventListener('pointerdown', (e) => { if (e.target.closest('button')) return; x0 = e.clientX; y0 = e.clientY; dx = 0; lado = false; pausar(); });
    v.addEventListener('pointermove', (e) => {
      if (x0 == null) return; dx = e.clientX - x0;
      if (!lado && Math.abs(dx) > 8 && Math.abs(dx) > Math.abs(e.clientY - y0)) { lado = true; v.classList.add('arrastra'); try { v.setPointerCapture(e.pointerId); } catch (er) { /* nada */ } }
      if (lado) { v.style.transform = 'translateX(' + dx + 'px) rotate(' + (dx / 40) + 'deg)'; v.style.opacity = String(Math.max(.15, 1 - Math.abs(dx) / 260)); }
    });
    const soltar = () => {
      if (x0 == null) return; x0 = null; v.classList.remove('arrastra');
      if (lado && Math.abs(dx) > 90) { ido = true; clearTimeout(fin); v.style.transition = 'transform .2s ease,opacity .2s ease'; v.style.transform = 'translateX(' + (dx > 0 ? 120 : -120) + '%)'; v.style.opacity = '0'; setTimeout(() => v.remove(), 210); return; }
      v.style.transform = ''; v.style.opacity = ''; seguir();
    };
    v.addEventListener('pointerup', soltar); v.addEventListener('pointercancel', soltar); v.addEventListener('pointerleave', (e) => { if (e.pointerType === 'mouse') soltar(); });
    pila.appendChild(v); correr();
    return v;
  }
  window.CFX_AVISO = aviso;
})();

/* G81 c 📅📋 Calendario, hora y listas PROPIOS (no los de Android/Chrome): mismo tema claro/oscuro y colores de la app.
   Reemplaza al tocar: <input type=date|time|datetime-local> y <select> (de una opción). Se abre una hoja desde abajo (al centro en PC).
   Elegir → pone el valor y avisa input/change como el nativo (el código de cada app no cambia). Respeta min, max, required y disabled.
   Teclado: sigue el nativo (Tab + flechas o escribir). Para dejar el nativo: class="cfx-nativo" o data-nativo. API: CFX_ELEGIR.abrir(el). */
(function () {
  'use strict';
  if (window.CFX_ELEGIR) return;
  const d = document;
  const TIPOS = { date: 1, time: 1, 'datetime-local': 1 };
  const MES = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const css = d.createElement('style');
  css.textContent =
    'dialog.cfx-el{border:0;padding:0;margin:auto auto 0;width:100%;max-width:440px;max-height:88vh;background:transparent;color:inherit;overflow:visible}dialog.cfx-el::backdrop{background:rgba(15,23,42,.5)}' +
    '@media(min-width:600px){dialog.cfx-el{margin:auto}}.cfx-el *{box-sizing:border-box}' +
    '.cfx-el>div{background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);border-radius:22px 22px 0 0;padding:10px 14px calc(14px + env(safe-area-inset-bottom));font-family:var(--cfx-letra,system-ui,sans-serif);' +
    'max-height:88vh;display:flex;flex-direction:column;box-shadow:0 -10px 40px -10px rgba(15,23,42,.35);animation:cfxElSube .22s cubic-bezier(.2,.9,.3,1)}@media(min-width:600px){.cfx-el>div{border-radius:22px}}' +
    '@keyframes cfxElSube{from{transform:translateY(30px);opacity:.4}}@media(prefers-reduced-motion:reduce){.cfx-el>div{animation:none}}' +
    '.cfx-el-asa{width:42px;height:5px;border-radius:9px;background:var(--cfx-borde,#d0d5dd);margin:0 auto 8px}' +
    '.cfx-el-cab{display:flex;align-items:center;gap:8px;margin:0 0 8px}.cfx-el-cab b{flex:1;min-width:0;font-size:17px;overflow-wrap:anywhere}' +
    '.cfx-el button{font:inherit;color:inherit;cursor:pointer;-webkit-tap-highlight-color:transparent}' +
    '.cfx-el-x,.cfx-el-nav{flex:none;width:40px;height:40px;border-radius:50%;border:1px solid var(--cfx-borde,#d0d5dd);background:transparent;display:grid;place-items:center;font-size:18px;line-height:1;padding:0}' +
    '.cfx-el-x:focus-visible,.cfx-el-nav:focus-visible,.cfx-el-d:focus-visible,.cfx-el-op:focus-visible,.cfx-el-ch:focus-visible{outline:2px solid var(--brand,var(--marca,#2563eb));outline-offset:2px}' +
    '.cfx-el-sem{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:2px;text-align:center;font-size:12px;font-weight:700;opacity:.6;margin:4px 0}' +
    '.cfx-el-dias{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:2px}' +
    '.cfx-el-d{aspect-ratio:1;min-height:38px;border-radius:50%;border:0;background:transparent;font-size:15px;font-weight:600;padding:0}' +
    '.cfx-el-d:hover:not(:disabled){background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 12%,transparent)}' +
    '.cfx-el-d.hoy{box-shadow:inset 0 0 0 2px var(--brand,var(--marca,#2563eb))}.cfx-el-d.on{background:var(--brand,var(--marca,#2563eb))!important;color:var(--cfx-mas-ink,#fff)}' +
    '.cfx-el-d:disabled{opacity:.28;cursor:default}.cfx-el-d.fuera{visibility:hidden}' +
    '.cfx-el-pie{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}.cfx-el-pie button{min-height:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d0d5dd);background:transparent;font-weight:700}' +
    '.cfx-el-pie button.si{background:var(--brand,var(--marca,#2563eb));border-color:transparent;color:var(--cfx-mas-ink,#fff)}.cfx-el-pie button:only-child{grid-column:1/-1}' +
    '.cfx-el-lista{overflow:auto;margin:0 -14px;padding:0 14px;overscroll-behavior:contain}' +
    '.cfx-el-op{display:flex;align-items:center;gap:10px;width:100%;min-height:48px;padding:10px 12px;border:0;border-radius:12px;background:transparent;text-align:left;font-size:16px}' +
    '.cfx-el-op span{flex:1;min-width:0;overflow-wrap:anywhere}.cfx-el-op:hover:not(:disabled){background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 10%,transparent)}' +
    '.cfx-el-op.on{color:var(--brand,var(--marca,#2563eb));font-weight:700;background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 10%,transparent)}.cfx-el-op:disabled{opacity:.4}' +
    '.cfx-el-op svg{flex:none;width:20px;height:20px}.cfx-el-g{font-size:12px;font-weight:800;letter-spacing:.04em;text-transform:uppercase;opacity:.6;margin:10px 12px 2px}' +
    '.cfx-el-bus{width:100%;min-height:44px;margin:0 0 8px;padding:8px 12px;border-radius:12px;border:1px solid var(--cfx-borde,#d0d5dd);background:var(--cfx-campo,transparent);color:inherit;font:inherit}' +
    '.cfx-el-hr{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:6px}.cfx-el-mi{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:6px}' +
    '.cfx-el-ch{min-height:40px;border-radius:10px;border:1px solid var(--cfx-borde,#d0d5dd);background:transparent;font-weight:700;font-variant-numeric:tabular-nums;padding:0}' +
    '.cfx-el-ch.on{background:var(--brand,var(--marca,#2563eb));border-color:transparent;color:var(--cfx-mas-ink,#fff)}.cfx-el-ch:disabled{opacity:.3}.cfx-el-ch.abre:not(.on){border-color:var(--brand,var(--marca,#2563eb));color:var(--brand,var(--marca,#2563eb))}' +
    '.cfx-el-sub{font-size:13px;font-weight:700;opacity:.7;margin:8px 0 6px}.cfx-el-vacio{opacity:.6;padding:12px;text-align:center}';
  (d.head || d.documentElement).appendChild(css);

  const p2 = (n) => String(n).padStart(2, '0');
  const iso = (y, m, dd) => y + '-' + p2(m + 1) + '-' + p2(dd);
  const hoyIso = () => { const t = new Date(); return iso(t.getFullYear(), t.getMonth(), t.getDate()); };
  const OK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>';
  const ojo = (el) => !el.disabled && !el.readOnly && !el.matches('.cfx-nativo, [data-nativo], .cfx-nativo *, [data-nativo] *');
  const sirve = (el) => el && el.isConnected && ojo(el) && ((el.tagName === 'SELECT' && !el.multiple && !(el.size > 1)) || (el.tagName === 'INPUT' && TIPOS[el.type]));
  // Título de la hoja: la etiqueta del campo (sin el texto del propio campo).
  function titulo(el) {
    if (el.getAttribute('aria-label')) return el.getAttribute('aria-label');
    const l = el.labels && el.labels[0];
    if (l) { const c = l.cloneNode(true); c.querySelectorAll('select, input, textarea, .ic-e, small, .sub').forEach((x) => x.remove()); const t = c.textContent.replace(/\s+/g, ' ').trim(); if (t) return t; }
    return el.title || el.placeholder || (el.tagName === 'SELECT' ? 'Elige una opción' : el.type === 'time' ? 'Elige la hora' : 'Elige la fecha');
  }
  function poner(el, v) {
    if (el.value === v) return;
    el.value = v;
    el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true }));
  }
  let abierta = null;
  function hoja(tit, html) {
    if (abierta) abierta.close();
    const g = d.createElement('dialog'); g.className = 'cfx-el';
    g.innerHTML = '<div role="document"><div class="cfx-el-asa"></div><div class="cfx-el-cab"><b>' + esc(tit) + '</b><button type="button" class="cfx-el-x" data-x aria-label="Cerrar">' + (window.CodeFixIconos ? window.CodeFixIconos.ic('cerrar', 'solo') : '✕') + '</button></div>' + html + '</div>';
    (d.body || d.documentElement).appendChild(g);
    g.addEventListener('click', (ev) => { if (ev.target === g || ev.target.closest('[data-x]')) g.close(); });
    g.addEventListener('close', () => { g.remove(); if (abierta === g) abierta = null; });
    g.showModal(); abierta = g;
    return g;
  }
  // ---------- 📋 Lista ----------
  function lista(el) {
    const ops = []; let n = 0;
    for (const h of el.children) {
      if (h.tagName === 'OPTGROUP') { ops.push({ g: h.label }); for (const o of h.children) if (!o.hidden) { ops.push({ o }); n++; } }
      else if (h.tagName === 'OPTION' && !h.hidden) { ops.push({ o: h }); n++; }
    }
    const fila = (x, i) => x.g != null ? '<p class="cfx-el-g">' + esc(x.g) + '</p>'
      : '<button type="button" class="cfx-el-op' + (x.o.selected ? ' on' : '') + '" data-i="' + i + '"' + (x.o.disabled ? ' disabled' : '') + '><span>' + esc(x.o.textContent.trim() || '—') + '</span>' + (x.o.selected ? OK : '') + '</button>';
    const g = hoja(titulo(el), (n > 12 ? '<input class="cfx-el-bus cfx-nativo" type="search" placeholder="Buscar…" aria-label="Buscar" autocomplete="off">' : '') +
      '<div class="cfx-el-lista" role="listbox">' + ops.map(fila).join('') + '</div>');
    const caja = g.querySelector('.cfx-el-lista');
    caja.addEventListener('click', (ev) => { const b = ev.target.closest('[data-i]'); if (!b) return; const o = ops[+b.dataset.i].o; g.close(); poner(el, o.value); });
    const bus = g.querySelector('.cfx-el-bus');
    if (bus) bus.addEventListener('input', () => {
      const q = bus.value.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().trim();
      caja.querySelectorAll('[data-i]').forEach((b) => { b.hidden = !!q && !b.textContent.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().includes(q); });
      caja.querySelectorAll('.cfx-el-g').forEach((t) => { let s = t.nextElementSibling, v = false; while (s && !s.matches('.cfx-el-g')) { if (!s.hidden) v = true; s = s.nextElementSibling; } t.hidden = !v; });
    });
    const on = caja.querySelector('.on'); if (on) on.scrollIntoView({ block: 'center' });
    (on || caja.querySelector('[data-i]:not(:disabled)') || g.querySelector('[data-x]')).focus({ preventScroll: true });
  }
  // ---------- 📅 Calendario (y 🕐 hora) ----------
  function fecha(el) {
    const tipo = el.type, conHora = tipo === 'datetime-local';
    const val = el.value || '', fv = conHora ? val.slice(0, 10) : val, hv = conHora ? val.slice(11, 16) : '';
    const mn = (el.min || '').slice(0, 10), mx = (el.max || '').slice(0, 10), hoy = hoyIso();
    let y, m; { const b = fv || (mn && hoy < mn ? mn : mx && hoy > mx ? mx : hoy); y = +b.slice(0, 4); m = +b.slice(5, 7) - 1; }
    const g = hoja(titulo(el), '<div class="cfx-el-cab"><button type="button" class="cfx-el-nav" data-nav="-1" aria-label="Mes anterior">‹</button><b data-mes style="text-align:center"></b>' +
      '<button type="button" class="cfx-el-nav" data-nav="1" aria-label="Mes siguiente">›</button></div><div class="cfx-el-sem">' + ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sá', 'Do'].map((x) => '<span>' + x + '</span>').join('') + '</div>' +
      '<div class="cfx-el-dias" role="grid"></div><div class="cfx-el-pie">' + (!el.required && val ? '<button type="button" data-borrar>Borrar</button>' : '') +
      ((!mn || hoy >= mn) && (!mx || hoy <= mx) ? '<button type="button" class="si" data-hoy>Hoy</button>' : '') + '</div>');
    const dias = g.querySelector('.cfx-el-dias');
    const pintar = () => {
      g.querySelector('[data-mes]').textContent = MES[m] + ' ' + y;
      const ini = (new Date(y, m, 1).getDay() + 6) % 7, tot = new Date(y, m + 1, 0).getDate();
      let h = ''; for (let i = 0; i < ini; i++) h += '<button type="button" class="cfx-el-d fuera" tabindex="-1" disabled></button>';
      for (let k = 1; k <= tot; k++) { const f = iso(y, m, k), off = (mn && f < mn) || (mx && f > mx);
        h += '<button type="button" class="cfx-el-d' + (f === hoy ? ' hoy' : '') + (f === fv ? ' on' : '') + '" data-f="' + f + '"' + (off ? ' disabled' : '') + ' aria-label="' + k + ' de ' + MES[m] + '">' + k + '</button>'; }
      dias.innerHTML = h;
      const p = g.querySelector('[data-nav="-1"]'), s = g.querySelector('[data-nav="1"]');
      p.disabled = !!mn && iso(y, m, 1) <= mn; s.disabled = !!mx && iso(y, m, tot) >= mx;
    };
    const elegir = (f) => { g.close(); if (conHora) hora(el, f, hv); else poner(el, f); };
    g.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-nav],[data-f],[data-hoy],[data-borrar]'); if (!b || b.disabled) return;
      if (b.dataset.nav) { m += +b.dataset.nav; if (m < 0) { m = 11; y--; } if (m > 11) { m = 0; y++; } pintar(); }
      else if (b.dataset.f) elegir(b.dataset.f);
      else if (b.hasAttribute('data-hoy')) elegir(hoy);
      else { g.close(); poner(el, ''); }
    });
    // Deslizar a los lados cambia de mes.
    let x0 = null; dias.addEventListener('touchstart', (e) => { x0 = e.touches[0].clientX; }, { passive: true });
    dias.addEventListener('touchend', (e) => { if (x0 == null) return; const dx = e.changedTouches[0].clientX - x0; x0 = null; if (Math.abs(dx) > 50) { const b = g.querySelector('[data-nav="' + (dx < 0 ? 1 : -1) + '"]'); if (!b.disabled) b.click(); } });
    pintar();
    (dias.querySelector('.on') || dias.querySelector('.hoy:not(:disabled)') || g.querySelector('[data-x]')).focus({ preventScroll: true });
  }
  function hora(el, dia, hv) {
    const conDia = el.type === 'datetime-local', v = hv || (conDia ? '' : el.value.slice(0, 5));
    let hh = v ? +v.slice(0, 2) : null, mi = v ? +v.slice(3, 5) : null;
    const mn = conDia ? (el.min && el.min.slice(0, 10) === dia ? el.min.slice(11, 16) : '') : (el.min || '').slice(0, 5);
    const mx = conDia ? (el.max && el.max.slice(0, 10) === dia ? el.max.slice(11, 16) : '') : (el.max || '').slice(0, 5);
    const paso = Math.max(1, Math.round((+el.step || 300) / 60)), mins = [];
    for (let k = 0; k < 60; k += (paso >= 5 && 60 % paso === 0 ? paso : 5)) mins.push(k);
    if (mi != null && !mins.includes(mi)) { mins.push(mi); mins.sort((a, b) => a - b); }
    const t = conDia ? dia.split('-').reverse().join('/') + ' · ' + titulo(el) : titulo(el);
    const g = hoja(t, '<div class="cfx-el-lista"><p class="cfx-el-sub">Hora</p><div class="cfx-el-hr"></div><p class="cfx-el-sub">Minutos</p><div class="cfx-el-mi"></div></div>' +
      '<div class="cfx-el-pie">' + (!el.required && el.value ? '<button type="button" data-borrar>Borrar</button>' : '') + '<button type="button" class="si" data-listo>Listo</button></div>');
    const fuera = (h, m2) => { const s = p2(h) + ':' + p2(m2); return (mn && s < mn) || (mx && s > mx); };
    // G169: data-desde/data-hasta (HH:MM, el horario del día) marcan las horas abiertas y el selector parte ahí; las demás se pueden elegir igual.
    const de = (el.dataset.desde || '').slice(0, 5), ha = (el.dataset.hasta || '').slice(0, 5);
    const abre = (k) => !!(de && ha && p2(k) + ':59' >= de && p2(k) + ':00' < ha);
    if (de && ha) g.querySelector('.cfx-el-sub').textContent = 'Hora · abierto ' + de + '–' + ha;
    const pintar = () => {
      let a = ''; for (let k = 0; k < 24; k++) { const off = fuera(k, 59) && fuera(k, 0); a += '<button type="button" class="cfx-el-ch' + (k === hh ? ' on' : '') + (abre(k) ? ' abre' : '') + '" data-h="' + k + '"' + (off ? ' disabled' : '') + '>' + p2(k) + '</button>'; }
      g.querySelector('.cfx-el-hr').innerHTML = a;
      g.querySelector('.cfx-el-mi').innerHTML = mins.map((k) => '<button type="button" class="cfx-el-ch' + (k === mi ? ' on' : '') + '" data-m="' + k + '"' + (hh != null && fuera(hh, k) ? ' disabled' : '') + '>' + p2(k) + '</button>').join('');
      g.querySelector('[data-listo]').disabled = hh == null;
    };
    const listo = () => { if (hh == null) return; if (mi == null || fuera(hh, mi)) mi = mins.find((k) => !fuera(hh, k)) ?? 0; g.close(); poner(el, (conDia ? dia + 'T' : '') + p2(hh) + ':' + p2(mi)); };
    g.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-h],[data-m],[data-listo],[data-borrar]'); if (!b || b.disabled) return;
      if (b.dataset.h) { hh = +b.dataset.h; if (mi != null && fuera(hh, mi)) mi = null; pintar(); }
      else if (b.dataset.m) { mi = +b.dataset.m; if (hh != null) listo(); else pintar(); }
      else if (b.hasAttribute('data-listo')) listo();
      else { g.close(); poner(el, ''); }
    });
    pintar();
    const on = g.querySelector('.cfx-el-hr .on') || g.querySelector('.cfx-el-hr .abre') || g.querySelector('[data-h="' + (new Date().getHours()) + '"]');
    if (on) on.scrollIntoView({ block: on.classList.contains('on') ? 'center' : 'start' });
  }
  function abrir(el) {
    if (!sirve(el)) return false;
    if (el.tagName === 'SELECT') lista(el); else if (el.type === 'time') hora(el, '', ''); else fecha(el);
    return true;
  }
  // Tocar (dedo o mouse) abre la hoja propia y frena la del sistema. El teclado sigue con el nativo.
  const objetivo = (ev) => { const el = ev.target && ev.target.closest && ev.target.closest('select, input'); return sirve(el) ? el : null; };
  let porToque = 0;
  d.addEventListener('mousedown', (ev) => { if (ev.button === 0 && objetivo(ev)) ev.preventDefault(); }, true);
  // Solo un TOQUE abre: si el dedo se movió (deslizar la pantalla), no se abre nada.
  let t0 = null;
  d.addEventListener('touchstart', (ev) => { const t = ev.touches[0]; t0 = ev.touches.length === 1 && t ? { x: t.clientX, y: t.clientY } : null; }, { capture: true, passive: true });
  d.addEventListener('touchmove', (ev) => { const t = ev.touches[0]; if (t0 && t && Math.hypot(t.clientX - t0.x, t.clientY - t0.y) > 10) t0 = null; }, { capture: true, passive: true });
  d.addEventListener('touchcancel', () => { t0 = null; }, { capture: true, passive: true });
  d.addEventListener('touchend', (ev) => {
    const el = objetivo(ev); if (!el) return;
    const t = ev.changedTouches[0], toque = t0 && t && Math.hypot(t.clientX - t0.x, t.clientY - t0.y) <= 10; t0 = null;
    porToque = Date.now(); if (!toque) return;  // deslizó: el click que pudiera venir tampoco abre
    ev.preventDefault(); abrir(el);
  }, { capture: true, passive: false });
  d.addEventListener('click', (ev) => {
    const el = objetivo(ev); if (!el) return;
    ev.preventDefault(); if (Date.now() - porToque < 600) return;
    if (ev.detail === 0 && el.tagName === 'SELECT') return;  // click "falso" del teclado
    abrir(el);
  }, true);
  // Si la app pide el selector por código (input.showPicker()), también sale el propio.
  try {
    const orig = HTMLInputElement.prototype.showPicker;
    if (orig) HTMLInputElement.prototype.showPicker = function () { if (!abrir(this)) return orig.call(this); };
    const os = HTMLSelectElement.prototype.showPicker;
    if (os) HTMLSelectElement.prototype.showPicker = function () { if (!abrir(this)) return os.call(this); };
  } catch (e) { /* navegador antiguo */ }
  window.CFX_ELEGIR = { abrir };

  // ---------- G186 b · 🧮 CFX_CALC: calculadora en una hoja (misma de las listas y el calendario) ----------
  // CFX_CALC.abrir({ valor, titulo, alUsar(n) }) · sin alUsar = solo calcular (botón Copiar).
  // CFX_CALC.boton(input, { titulo, decimales }) → pone 🧮 al lado del campo; "Usar" escribe el resultado y avisa input/change.
  // <input data-cfx-calc> lo recibe solo al cargar. Sin eval: + − × ÷ y % (a + b% = a más el b% de a, como en la caja).
  const cs2 = d.createElement('style');
  cs2.textContent =
    '.cfx-calc-pan{font-size:30px;font-weight:800;text-align:right;font-variant-numeric:tabular-nums;padding:6px 4px 0;overflow-wrap:anywhere;min-height:44px}' +
    '.cfx-calc-ex{font-size:14px;text-align:right;opacity:.6;min-height:20px;overflow-wrap:anywhere;padding:0 4px 8px}' +
    '.cfx-calc-k{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}.cfx-calc-k button{min-height:54px;border-radius:14px;border:1px solid var(--cfx-borde,#d0d5dd);background:transparent;font-size:21px;font-weight:700;padding:0}' +
    '.cfx-calc-k .op{color:var(--brand,var(--marca,#2563eb));background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 9%,transparent)}.cfx-calc-k .ig{background:var(--brand,var(--marca,#2563eb));border-color:transparent;color:var(--cfx-mas-ink,#fff)}' +
    '.cfx-calc-k button:active{transform:scale(.96)}.cfx-calc-w{display:flex;gap:6px;align-items:stretch}.cfx-calc-w>input{flex:1;min-width:0}' +
    '.cfx-calc-b{flex:none;width:46px;min-width:46px!important;min-height:44px;margin:0!important;padding:0!important;display:grid!important;place-items:center;border-radius:12px!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-tarjeta,#fff)!important;color:var(--brand,var(--marca,#2563eb))!important;box-shadow:none!important;cursor:pointer}' +
    '.cfx-calc-b svg{width:22px;height:22px}' +
    '.cfx-calc-mas{margin-top:10px;border:1px solid var(--cfx-borde,#d0d5dd);border-radius:14px;padding:4px 10px}.cfx-calc-mas>summary{cursor:pointer;font-weight:700;padding:8px 0;min-height:32px}' +
    '.cfx-calc-ch{display:flex;flex-wrap:wrap;gap:6px;margin:4px 0 8px}.cfx-calc-ch button{min-height:36px;padding:4px 10px;border-radius:999px;border:1px solid var(--cfx-borde,#d0d5dd);background:transparent;font-size:13px;font-weight:600;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cfx-calc-ch button.on{background:var(--brand,var(--marca,#2563eb));color:var(--cfx-mas-ink,#fff);border-color:transparent}' +
    '.cfx-calc-fm{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:6px}.cfx-calc-fm label{display:flex;flex-direction:column;font-size:12px;gap:2px;min-width:0}.cfx-calc-fm input{min-width:0;width:100%}' +
    '.cfx-calc-rs{margin:8px 0 6px;font-size:14px;line-height:1.5;overflow-wrap:anywhere}.cfx-calc-rs b{font-size:17px}.cfx-calc-h>div{overflow-y:auto;overscroll-behavior:contain}';
  (d.head || d.documentElement).appendChild(cs2);
  // G196 Billetera #13 · 🧰 Más cálculos de negocio (dentro de la misma calculadora). Cada uno: campos → resultado → "Pasar" lo deja en la calculadora.
  const N2 = (n) => (!isFinite(n) ? '—' : (Math.round(n * 100) / 100).toLocaleString('es-CL', { maximumFractionDigits: 2 }));
  const HERR = [
    ['prom', 'Promedio', [['l', 'Números (separa con espacio)', 'text']], (v) => { const L = String(v.l || '').split(/[\s;+]+/).filter(Boolean).map(leerNum); if (!L.length) return null; const t = L.reduce((a, b) => a + b, 0); return [t / L.length, 'Promedio <b>' + N2(t / L.length) + '</b><br>Suma ' + N2(t) + ' · ' + L.length + ' números · mín ' + N2(Math.min.apply(0, L)) + ' · máx ' + N2(Math.max.apply(0, L))]; }],
    ['pct', '% de un monto', [['a', 'Monto'], ['p', '%']], (v) => [v.a * v.p / 100, v.p + '% de ' + N2(v.a) + ' = <b>' + N2(v.a * v.p / 100) + '</b><br>Monto + ' + v.p + '% = ' + N2(v.a * (1 + v.p / 100))]],
    ['desc', 'Descuento', [['a', 'Precio'], ['p', '% dcto.']], (v) => [v.a * (1 - v.p / 100), 'Queda en <b>' + N2(v.a * (1 - v.p / 100)) + '</b><br>Ahorro ' + N2(v.a * v.p / 100)]],
    ['margen', 'Margen', [['c', 'Costo'], ['a', 'Precio venta']], (v) => v.a ? [v.a - v.c, 'Ganas <b>' + N2(v.a - v.c) + '</b> por unidad<br>Margen ' + N2((v.a - v.c) / v.a * 100) + '% de la venta' + (v.c ? ' · recargo ' + N2((v.a - v.c) / v.c * 100) + '% sobre el costo' : '')] : null],
    ['precio', 'Precio con ganancia', [['c', 'Costo'], ['p', '% ganancia']], (v) => [v.c * (1 + v.p / 100), 'Véndelo a <b>' + N2(v.c * (1 + v.p / 100)) + '</b><br>Ganas ' + N2(v.c * v.p / 100) + ' por unidad']],
    ['iva', 'IVA 19%', [['a', 'Monto']], (v) => [v.a * 1.19, 'Si es neto: + IVA ' + N2(v.a * 0.19) + ' = <b>' + N2(v.a * 1.19) + '</b><br>Si ya trae IVA: neto ' + N2(v.a / 1.19) + ' · IVA ' + N2(v.a - v.a / 1.19)]],
    ['var', 'Subió / bajó %', [['c', 'Antes'], ['a', 'Ahora']], (v) => v.c ? [(v.a - v.c) / v.c * 100, (v.a >= v.c ? 'Subió ' : 'Bajó ') + '<b>' + N2(Math.abs((v.a - v.c) / v.c * 100)) + '%</b><br>Diferencia ' + N2(v.a - v.c)] : null],
    ['div', 'Dividir / cuotas', [['a', 'Monto'], ['n', 'Entre (personas o cuotas)']], (v) => v.n ? [v.a / v.n, 'Cada uno <b>' + N2(v.a / v.n) + '</b>'] : null],
    ['r3', 'Regla de 3', [['c', 'Si'], ['a', 'vale'], ['n', 'entonces']], (v) => v.c ? [v.n * v.a / v.c, 'Vale <b>' + N2(v.n * v.a / v.c) + '</b>'] : null]
  ];
  const fmtN = (n) => { if (!isFinite(n)) return 'Error'; const r = Math.round(n * 100) / 100; return r.toLocaleString('es-CL', { maximumFractionDigits: 2 }); };
  const fmtEx = (s) => s.replace(/\d+(\.\d*)?/g, (m) => { const [e, dec] = m.split('.'); return (+e).toLocaleString('es-CL') + (dec != null ? ',' + dec : ''); }).replace(/\*/g, '×').replace(/\//g, '÷').replace(/-/g, '−');
  // Calcula "12+3*4%": números, + - * / y % al final de un número. Devuelve NaN si está incompleto.
  function calcular(s) {
    const t = s.match(/\d+(?:\.\d*)?%?|[-+*/]/g) || [];
    const sumas = []; let prod = null, opP = '*', signo = 1, base = 0, n = null;
    const cerrar = () => { if (prod != null) { sumas.push(signo * prod); base += signo * prod; } };
    for (const k of t) {
      if (/[-+]/.test(k)) { if (prod == null && !sumas.length) { signo = k === '-' ? -1 : 1; continue; } cerrar(); prod = null; signo = k === '-' ? -1 : 1; opP = '*'; continue; }
      if (/[*/]/.test(k)) { opP = k; continue; }
      n = parseFloat(k);
      if (k.endsWith('%')) n = prod == null && sumas.length ? base * n / 100 : n / 100;
      prod = prod == null ? n : opP === '/' ? prod / n : prod * n;
    }
    cerrar();
    return sumas.length ? sumas.reduce((a, b) => a + b, 0) : NaN;
  }
  function calc(o) {
    o = o || {};
    let ex = o.valor != null && +o.valor ? String(+o.valor) : '';
    const IC2 = (n) => (window.CodeFixIconos ? window.CodeFixIconos.ic(n, 'solo') : '');
    // G196: productos que la app registra (CFX_CALC.productos = () => [{ nombre, precio }]) u o.productos → tocar = sumar su precio.
    let PROD = []; try { PROD = (o.productos || (typeof window.CFX_CALC.productos === 'function' ? window.CFX_CALC.productos() : []) || []).filter((p) => p && p.nombre && +p.precio > 0).slice(0, 60); } catch (e) { PROD = []; }
    const g = hoja(o.titulo || 'Calculadora', '<div class="cfx-calc-ex" aria-live="polite"></div><div class="cfx-calc-pan"></div>' +
      '<div class="cfx-calc-k">' + [['C', 'C', 'op'], ['%', '%', 'op'], ['⌫', 'b', 'op'], ['÷', '/', 'op'], ['7'], ['8'], ['9'], ['×', '*', 'op'], ['4'], ['5'], ['6'], ['−', '-', 'op'], ['1'], ['2'], ['3'], ['+', '+', 'op'], ['00'], ['0'], [',', '.'], ['=', '=', 'ig']]
        .map((k) => '<button type="button" data-k="' + (k[1] || k[0]) + '" class="' + (k[2] || '') + '" aria-label="' + ({ b: 'Borrar', C: 'Limpiar', '/': 'Dividir', '*': 'Multiplicar', '-': 'Restar', '+': 'Sumar', '=': 'Igual' }[k[1]] || k[0]) + '">' + k[0] + '</button>').join('') + '</div>' +
      '<details class="cfx-calc-mas" data-cfx-calc-herr><summary>🧰 Más cálculos</summary><div class="cfx-calc-ch">' + HERR.map((h) => '<button type="button" data-herr="' + h[0] + '">' + h[1] + '</button>').join('') + '</div><div data-herr-f></div></details>' +
      (PROD.length ? '<details class="cfx-calc-mas"><summary>🏷️ Mis productos (' + PROD.length + ')</summary><p style="font-size:12px;opacity:.7;margin:0 0 4px">Toca uno para sumarlo.</p><div class="cfx-calc-ch">' + PROD.map((p, k) => '<button type="button" data-prod="' + k + '">' + esc(p.nombre) + ' · ' + fmtN(p.precio) + '</button>').join('') + '</div></details>' : '') +
      '<div class="cfx-el-pie"><button type="button" data-x>Cerrar</button><button type="button" class="si" data-usar>' + (o.alUsar ? 'Usar' : 'Copiar') + '</button></div>');
    g.classList.add('cfx-calc-h');  // G196: con 🧰 abierto la hoja se desliza
    const pan = g.querySelector('.cfx-calc-pan'), exE = g.querySelector('.cfx-calc-ex');
    // G196 Billetera #13: herramientas y productos
    const fH = g.querySelector('[data-herr-f]'); let herr = null, resH = null;
    const pintarH = () => {
      if (!herr) { fH.innerHTML = ''; return; }
      const vals = {}; fH.querySelectorAll('[data-hc]').forEach((i) => { vals[i.dataset.hc] = i.type === 'text' ? i.value : leerNum(i.value); });
      let r = null; try { r = herr[3](vals); } catch (e) { r = null; }
      resH = r && isFinite(r[0]) ? r[0] : null;
      fH.querySelector('.cfx-calc-rs').innerHTML = r ? r[1] : '<span style="opacity:.6">Llena los datos.</span>';
      fH.querySelector('[data-herr-usar]').disabled = resH == null;
    };
    const abrirH = (k) => {
      herr = HERR.find((h) => h[0] === k) || null;
      g.querySelectorAll('[data-herr]').forEach((b) => b.classList.toggle('on', !!herr && b.dataset.herr === herr[0]));
      if (!herr) return pintarH();
      fH.innerHTML = '<div class="cfx-calc-fm">' + herr[2].map((c) => '<label>' + esc(c[1]) + '<input data-hc="' + c[0] + '" type="text" inputmode="' + (c[2] ? 'text' : 'decimal') + '" autocomplete="off"' + (c[2] ? ' data-txt' : '') + '></label>').join('') + '</div><div class="cfx-calc-rs" aria-live="polite"></div><button type="button" data-herr-usar style="width:100%">Pasar a la calculadora</button>';
      fH.querySelectorAll('[data-hc]').forEach((i) => { i.oninput = pintarH; });
      const ex1 = calcular(ex), pri = fH.querySelector('[data-hc]'); if (pri && !pri.hasAttribute('data-txt') && ex && isFinite(ex1)) pri.value = String(Math.round(ex1 * 100) / 100).replace('.', ',');
      pintarH(); if (pri) pri.focus();
    };
    const pintar = () => { const r = calcular(ex); exE.textContent = fmtEx(ex); pan.textContent = ex ? (isNaN(r) ? '…' : '= ' + fmtN(r)) : '0'; };
    const tecla = (k) => {
      const ult = ex.slice(-1), esOp = (c) => /[-+*/]/.test(c);
      if (k === 'C') ex = '';
      else if (k === 'b') ex = ex.slice(0, -1);
      else if (k === '=') { const r = calcular(ex); if (!isNaN(r) && isFinite(r)) ex = String(Math.round(r * 100) / 100); }
      else if (esOp(k)) { if (!ex && k !== '-') return; ex = esOp(ult) ? ex.slice(0, -1) + k : ex + k; }
      else if (k === '%') { if (/\d$/.test(ex)) ex += '%'; }
      else if (k === '.') { const seg = ex.split(/[-+*/]/).pop(); if (!/[.%]/.test(seg)) ex += (/\d$/.test(ex) ? '' : '0') + '.'; }
      else { if (ult === '%') ex += '*'; ex += k; }
      if (ex.length > 60) ex = ex.slice(0, 60);
      if (navigator.vibrate) try { navigator.vibrate(6); } catch (e) { /* sin vibración */ }
      pintar();
    };
    g.addEventListener('click', (ev) => {
      const h = ev.target.closest('[data-herr],[data-herr-usar],[data-prod]');
      if (h && h.dataset.herr) return abrirH(herr && herr[0] === h.dataset.herr ? null : h.dataset.herr);
      if (h && h.hasAttribute('data-herr-usar')) { if (resH == null) return; ex = String(Math.round(resH * 100) / 100); if (ex.startsWith('-')) ex = '0' + ex; pintar(); return; }
      if (h && h.dataset.prod != null) { const p = PROD[+h.dataset.prod]; if (!p) return; const pr = String(Math.round(+p.precio * 100) / 100); ex = ex && !/[-+*/]$/.test(ex) ? ex + '+' + pr : ex + pr; if (ex.length > 60) ex = ex.slice(0, 60); pintar(); return; }
      const b = ev.target.closest('[data-k],[data-usar]'); if (!b) return;
      if (b.dataset.k) return tecla(b.dataset.k);
      const r = calcular(ex); if (isNaN(r) || !isFinite(r)) return;
      const n = Math.round(r * 100) / 100;
      if (o.alUsar) { g.close(); o.alUsar(n); }
      else if (navigator.clipboard) navigator.clipboard.writeText(String(n)).then(() => window.CFX_AVISO && window.CFX_AVISO('Copiado: ' + fmtN(n)), () => {});
    });
    g.addEventListener('keydown', (ev) => {
      if (ev.target && ev.target.closest && ev.target.closest('input,textarea')) return;  // G196: escribir en 🧰 Más cálculos
      const m = { Enter: '=', Backspace: 'b', Escape: null, Delete: 'C', ',': '.', x: '*', X: '*' }; let k = ev.key in m ? m[ev.key] : ev.key;
      if (k == null) return;
      if (/^[\d.%+\-*/=Cb]$/.test(k) || k === '00') { ev.preventDefault(); tecla(k); }
    });
    pintar();
    return g;
  }
  const leerNum = (v) => { v = String(v || '').replace(/[^\d,.-]/g, ''); if (/,/.test(v)) v = v.replace(/\./g, '').replace(',', '.'); else if (/^\d{1,3}(\.\d{3})+$/.test(v)) v = v.replace(/\./g, ''); return parseFloat(v) || 0; };
  function boton(inp, o) {
    if (!inp || inp.dataset.cfxCalcOk) return null;
    o = o || {}; inp.dataset.cfxCalcOk = '1';
    const w = d.createElement('span'); w.className = 'cfx-calc-w'; inp.parentNode.insertBefore(w, inp); w.appendChild(inp);
    const b = d.createElement('button'); b.type = 'button'; b.className = 'cfx-calc-b'; b.setAttribute('aria-label', 'Calculadora'); b.title = 'Calculadora';
    b.innerHTML = window.CodeFixIconos ? window.CodeFixIconos.ic('calculadora', 'solo') : '🧮';
    w.appendChild(b);
    b.onclick = () => calc({ valor: leerNum(inp.value), titulo: o.titulo || titulo(inp), alUsar: (n) => {
      inp.value = o.decimales ? String(n).replace('.', ',') : String(Math.round(n));
      inp.dispatchEvent(new Event('input', { bubbles: true })); inp.dispatchEvent(new Event('change', { bubbles: true })); } });
    return b;
  }
  const solos = () => d.querySelectorAll('input[data-cfx-calc]').forEach((i) => boton(i));
  if (d.readyState === 'loading') d.addEventListener('DOMContentLoaded', solos); else solos();

  // ---------- G192 · 🧮 Botón FLOTANTE de la calculadora (solo en la pantalla de venta) ----------
  // CFX_CALC.flotante({ en: elemento, id: 'venta', titulo, valor: () => n, alUsar(n) }) → { quitar() }
  // Se ve SOLO mientras `en` está en la pantalla (cambias de pestaña o de pantalla → desaparece; vuelves → aparece).
  // Se arrastra con el dedo y queda donde lo sueltes (se recuerda por app). Un toque abre la calculadora; "Usar" → alUsar(n).
  const cs3 = d.createElement('style');
  cs3.textContent =
    '.cfx-calc-f{position:fixed;left:0;top:0;z-index:45;width:56px!important;height:56px!important;aspect-ratio:1;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;' +
    'border-radius:50%!important;display:grid!important;place-items:center;border:0!important;cursor:grab;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent;' +
    'background:var(--brand,var(--marca,#2563eb))!important;color:var(--cfx-mas-ink,#fff)!important;box-shadow:0 10px 24px -8px rgba(15,23,42,.55)!important;transition:transform .15s,opacity .2s}' +
    '.cfx-calc-f[hidden]{display:none!important}.cfx-calc-f svg{width:26px;height:26px}.cfx-calc-f *{pointer-events:none}.cfx-calc-f.mueve{cursor:grabbing;transform:scale(1.08);transition:none}' +
    'html.cfx-teclado .cfx-calc-f{display:none!important}';
  (d.head || d.documentElement).appendChild(cs3);
  let FL = null;  // un solo botón flotante a la vez
  function flotante(o) {
    o = o || {};
    if (FL) FL.quitar();
    const T = 56, M = 8, clave = 'cfx-calc-flot-' + (o.id || 'venta');
    const b = d.createElement('button'); b.type = 'button'; b.className = 'cfx-calc-f'; b.hidden = true;
    b.setAttribute('aria-label', 'Calculadora (puedes moverla)'); b.title = 'Calculadora · arrástrala para moverla';
    b.innerHTML = window.CodeFixIconos ? window.CodeFixIconos.ic('calculadora', 'solo') : '🧮';
    (d.body || d.documentElement).appendChild(b);
    // Posición guardada como fracción de la pantalla (así sirve al girar el teléfono).
    let pos = null; try { pos = JSON.parse(localStorage.getItem(clave) || 'null'); } catch (e) { pos = null; }
    const limites = () => {
      const arr = Math.max(M, window.CFX_FIJO ? (window.CFX_FIJO.arriba() || 0) + M : M);
      const abajo = parseInt(getComputedStyle(d.documentElement).getPropertyValue('--cfx-carro-b'), 10) || 16;
      return { x0: M, x1: Math.max(M, innerWidth - T - M), y0: arr, y1: Math.max(arr, innerHeight - abajo - T) };
    };
    const poner = () => {
      const L = limites();
      let x = pos ? pos.x * innerWidth : L.x1, y = pos ? pos.y * innerHeight : Math.round(innerHeight * 0.42);
      x = Math.min(Math.max(x, L.x0), L.x1); y = Math.min(Math.max(y, L.y0), L.y1);
      b.style.transform = 'translate(' + Math.round(x) + 'px,' + Math.round(y) + 'px)'; b._x = x; b._y = y;
    };
    const visible = () => !!(o.en && o.en.isConnected && o.en.getClientRects().length) && !d.querySelector('dialog[open]');
    const revisar = () => {
      if (!FL || FL.b !== b) return;
      if (o.en && !o.en.isConnected) return api.quitar();  // la pantalla se fue para siempre (se repintó otra)
      const v = visible(); if (b.hidden === !v) return;
      b.hidden = !v; if (v) poner();
    };
    // Arrastrar: si el dedo se mueve más de 6 px es mover; si no, es un toque (abre la calculadora).
    let ini = null, movio = false;
    b.addEventListener('pointerdown', (ev) => {
      if (ev.button > 0) return;
      ini = { px: ev.clientX, py: ev.clientY, x: b._x, y: b._y }; movio = false;
      try { b.setPointerCapture(ev.pointerId); } catch (e) { /* sin captura */ }
      addEventListener('pointermove', mover, true); addEventListener('pointerup', soltar, true); addEventListener('pointercancel', soltar, true);
    });
    // Se escucha en toda la ventana mientras se arrastra: así el dedo nunca "se le escapa" al botón.
    function mover(ev) {
      if (!ini) return;
      const dx = ev.clientX - ini.px, dy = ev.clientY - ini.py;
      if (!movio && Math.hypot(dx, dy) < 6) return;
      movio = true; b.classList.add('mueve');
      const L = limites();
      const x = Math.min(Math.max(ini.x + dx, L.x0), L.x1), y = Math.min(Math.max(ini.y + dy, L.y0), L.y1);
      b.style.transform = 'translate(' + Math.round(x) + 'px,' + Math.round(y) + 'px) scale(1.08)'; b._x = x; b._y = y;
      ev.preventDefault();
    }
    function soltar() {
      removeEventListener('pointermove', mover, true); removeEventListener('pointerup', soltar, true); removeEventListener('pointercancel', soltar, true);
      if (!ini) return; ini = null; b.classList.remove('mueve');
      if (!movio) return;
      pos = { x: b._x / innerWidth, y: b._y / innerHeight };
      try { localStorage.setItem(clave, JSON.stringify(pos)); } catch (e) { /* sin almacenamiento */ }
      poner();
    }
    b.addEventListener('click', (ev) => {
      ev.preventDefault();
      if (movio) { movio = false; return; }  // fue un arrastre, no un toque
      const v = typeof o.valor === 'function' ? o.valor() : o.valor;
      calc({ valor: Number(v) || 0, titulo: o.titulo || 'Calculadora', alUsar: o.alUsar });
      setTimeout(revisar, 0);
    });
    const t = setInterval(revisar, 300);
    const alCambiar = () => setTimeout(revisar, 0);
    addEventListener('hashchange', alCambiar); addEventListener('popstate', alCambiar); addEventListener('resize', alCambiar);
    const api = { b, quitar() {
      ini = null; soltar(); clearInterval(t); removeEventListener('hashchange', alCambiar); removeEventListener('popstate', alCambiar); removeEventListener('resize', alCambiar);
      b.remove(); if (FL === api) FL = null;
    }, revisar };
    FL = api; revisar();
    return api;
  }
  window.CFX_CALC = { abrir: calc, boton, calcular, flotante };
})();

/* G186 a · 🗄️ CFX_CAJON: listas largas SIEMPRE en un cajón (nunca todo hacia abajo en la pantalla).
   Cerrado = un botón "Servicios · 2 elegidos ▾". Abierto = buscador (si hay más de 6) + categorías plegables → sus elementos.
   CFX_CAJON.montar(cont, {
     titulo: 'Servicios', ico: 'tijera',             // nombre del ícono (iconos.js) o emoji
     items: [{ id, t, sub?, precio?, cat?, img?, extra? }],  // extra: se busca pero no se ve  // o función que los devuelve (se lee al pintar)
     multi: true,                                    // casillas (varios). false = elegir uno y se cierra
     elegidos: [ids], alCambiar(ids, item),          // multi / uno
     sumar: true, alTocar(id, item), cuenta(id)→n,   // en vez de casillas: cada toque agrega (Caja); cuenta = número al lado
     max: 0, buscar: 'Buscar…', abierto: false, antes: html (botones arriba de la lista), vacio: 'Sin elementos',
     resumen(elegidos, items) → texto chico del botón cerrado
   }) → { pintar(), abrir(), cerrar(), elegidos(), poner(ids) }. Las categorías se ven si hay 2 o más; buscar muestra todo junto. */
(function () {
  'use strict';
  if (window.CFX_CAJON) return;
  const d = document;
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const sinT = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  const ic = (n, c) => (!n ? '' : /^[a-z-]+$/.test(n) && window.CodeFixIconos ? window.CodeFixIconos.ic(n, c || 'solo') : '<span aria-hidden="true">' + esc(n) + '</span>');
  const css = d.createElement('style');
  const M = 'var(--brand,var(--marca,#2563eb))';
  css.textContent =
    '.cj{margin:4px 0 10px;border:1.5px solid var(--cfx-borde,#dce3ea);border-radius:16px;background:var(--cfx-tarjeta,#fff);overflow:hidden}.cj.abierto{border-color:' + M + '}' +
    '.cj button{font:inherit;color:inherit;-webkit-tap-highlight-color:transparent;box-shadow:none!important}' +
    '.cj-btn{display:flex!important;align-items:center;gap:12px;width:100%;min-height:58px;margin:0!important;padding:8px 14px!important;border:0!important;border-radius:0!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;text-align:left;cursor:pointer}' +
    '.cj-ico{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;font-size:20px;background:color-mix(in srgb,' + M + ' 12%,transparent);color:' + M + '}.cj-ico svg{width:22px;height:22px}' +
    '.cj-txt{flex:1;min-width:0;display:flex;flex-direction:column;line-height:1.25}.cj-txt b{font-size:16px}.cj-txt small{font-size:13px;color:var(--cfx-texto-2,#6b7280);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cj-n{flex:none;min-width:24px;height:24px;padding:0 7px;border-radius:99px;background:' + M + ';color:var(--cfx-mas-ink,#fff);font-size:13px;font-weight:800;display:inline-grid;place-items:center}.cj-n[hidden]{display:none}' +
    '.cj-fl{flex:none;width:10px;height:10px;border-right:2.5px solid currentColor;border-bottom:2.5px solid currentColor;transform:rotate(45deg);margin:0 6px 4px;opacity:.7;transition:transform .15s}' +
    '.cj.abierto>.cj-btn .cj-fl{transform:rotate(-135deg);margin-bottom:-4px}' +
    '.cj-pan{border-top:1px solid var(--cfx-borde,#dce3ea)}.cj-pan[hidden]{display:none}' +
    '.cj-bus{padding:10px 12px 4px}.cj-bus input{width:100%;box-sizing:border-box;min-height:44px;margin:0!important;padding:8px 12px!important;border-radius:12px!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-campo,#f7f9fb)!important;color:inherit;font:inherit}' +
    '.cj-antes{display:flex;flex-wrap:wrap;gap:8px;padding:10px 12px 2px}.cj-antes:empty{display:none}' +
    '.cj-cuerpo{max-height:min(58vh,520px);overflow-y:auto;overscroll-behavior-y:auto;padding:4px 0}' +  // G202 BiciTaller #20: al llegar al final del cajón el scroll sigue en la página (contain lo dejaba pegado)
    '.cj-cat{display:flex!important;align-items:center;gap:10px;width:100%;min-height:50px;margin:0!important;padding:6px 14px!important;border:0!important;border-radius:0!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;text-align:left;cursor:pointer;font-weight:700!important}' +
    '.cj-cat+.cj-cat,.cj-grupo+.cj-cat{border-top:1px solid color-mix(in srgb,var(--cfx-borde,#dce3ea) 70%,transparent)!important}' +
    '.cj-cat span:first-child{flex:1;min-width:0}.cj-cat small{font-weight:600;color:var(--cfx-texto-2,#6b7280)}.cj-cat .cj-fl{width:8px;height:8px;transform:rotate(-45deg)}.cj-cat[aria-expanded=true] .cj-fl{transform:rotate(45deg)}' +
    '.cj-grupo{padding:0 0 6px;background:color-mix(in srgb,var(--cfx-texto,#111827) 3%,transparent)}' +
    '.cj-op{display:flex!important;align-items:center;gap:10px;width:100%;min-height:50px;margin:0!important;padding:6px 14px!important;border:0!important;border-radius:0!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;text-align:left;cursor:pointer}' +
    '.cj-op:disabled{opacity:.45;cursor:default}.cj-op.on{background:color-mix(in srgb,' + M + ' 11%,transparent)!important}' +
    '.cj-ch{flex:none;width:24px;height:24px;border-radius:7px;border:2px solid var(--cfx-borde,#c3cbd5);display:grid;place-items:center;color:transparent}.cj-uno .cj-ch{border-radius:50%}' +
    '.cj-op.on .cj-ch{background:' + M + ';border-color:transparent;color:var(--cfx-mas-ink,#fff)}.cj-ch svg{width:16px;height:16px}' +
    '.cj-mas{flex:none;width:28px;height:28px;border-radius:50%;display:grid;place-items:center;font-weight:800;font-size:18px;color:' + M + ';border:2px solid color-mix(in srgb,' + M + ' 45%,transparent)}.cj-op.on .cj-mas{background:' + M + ';color:var(--cfx-mas-ink,#fff);border-color:transparent;font-size:14px}' +
    '.cj-img{flex:none;width:36px;height:36px;border-radius:9px;object-fit:cover;background:color-mix(in srgb,var(--cfx-texto,#111827) 8%,transparent)}' +
    '.cj-t{flex:1;min-width:0;display:flex;flex-direction:column;line-height:1.25}.cj-t b{font-size:15px;font-weight:600;overflow-wrap:anywhere}.cj-t small{font-size:12.5px;color:var(--cfx-texto-2,#6b7280)}' +
    '.cj-p{flex:none;font-weight:800;font-variant-numeric:tabular-nums;font-size:14.5px}' +
    '.cj-pie{display:flex;align-items:center;gap:10px;padding:8px 12px 12px;border-top:1px solid var(--cfx-borde,#dce3ea)}.cj-pie small{flex:1;min-width:0;color:var(--cfx-texto-2,#6b7280)}' +
    '.cj-pie button{min-height:44px;margin:0!important;padding:0 22px!important;border-radius:12px!important;border:0!important;background:' + M + '!important;color:var(--cfx-mas-ink,#fff)!important;font-weight:800!important;cursor:pointer}' +
    '.cj-libre{padding:10px 12px}' +
    '.cj-vacio{padding:16px;text-align:center;color:var(--cfx-texto-2,#6b7280);font-size:14px}';
  (d.head || d.documentElement).appendChild(css);
  const CHK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>';

  function montar(cont, o) {
    o = Object.assign({ multi: true, titulo: 'Elegir', vacio: 'No hay elementos' }, o || {});
    const sel = new Set((o.elegidos || []).map(String));
    const abiertas = new Set(); let abierto = !!o.abierto, q = '';
    const items = () => ((typeof o.items === 'function' ? o.items() : o.items) || []).map((x) => Object.assign({}, x, { id: String(x.id) }));
    const cuenta = (id) => (o.sumar ? (o.cuenta ? +o.cuenta(id) || 0 : 0) : sel.has(id) ? 1 : 0);
    cont.innerHTML = '<div class="cj' + (o.multi && !o.sumar ? '' : ' cj-uno') + '"><button type="button" class="cj-btn" aria-expanded="false"><span class="cj-ico">' + (ic(o.ico) || '☰') + '</span>' +
      '<span class="cj-txt"><b>' + esc(o.titulo) + '</b><small></small></span><span class="cj-n" hidden></span><span class="cj-fl" aria-hidden="true"></span></button>' +
      '<div class="cj-pan" hidden><div class="cj-bus" hidden><input type="search" autocomplete="off" aria-label="Buscar en ' + esc(o.titulo) + '" placeholder="' + esc(o.buscar || 'Buscar…') + '" data-sin-voz></div>' +
      '<div class="cj-antes">' + (o.antes || '') + '</div><div class="cj-cuerpo" role="listbox"' + (o.multi && !o.sumar ? ' aria-multiselectable="true"' : '') + '></div>' +
      '<div class="cj-pie"><small></small><button type="button" data-cj-listo>Listo</button></div></div></div>';
    const R = cont.firstChild, btn = R.querySelector('.cj-btn'), pan = R.querySelector('.cj-pan'), cuerpo = R.querySelector('.cj-cuerpo'), inp = R.querySelector('.cj-bus input');
    if (!o.multi && !o.sumar) R.querySelector('.cj-pie').hidden = true;
    const fila = (x, conCat) => {
      const n = cuenta(x.id), on = n > 0, lleno = o.multi && !o.sumar && o.max && !on && sel.size >= o.max;
      return '<button type="button" class="cj-op' + (on ? ' on' : '') + '" role="option" aria-selected="' + on + '" data-cj-id="' + esc(x.id) + '"' + (lleno || x.off ? ' disabled' : '') + '>' +
        (o.sumar ? '<span class="cj-mas" aria-hidden="true">' + (n ? n : '+') + '</span>' : '<span class="cj-ch">' + CHK + '</span>') +
        (x.img ? '<img class="cj-img" alt="" loading="lazy" src="' + esc(x.img) + '">' : '') +
        '<span class="cj-t"><b>' + esc(x.t) + '</b>' + (x.sub || (conCat && x.cat) ? '<small>' + esc([conCat ? x.cat : '', x.sub].filter(Boolean).join(' · ')) + '</small>' : '') + '</span>' +
        (x.precio != null && x.precio !== '' ? '<span class="cj-p">' + esc(x.precio) + '</span>' : '') + '</button>';
    };
    function resumen(L) {
      const els = L.filter((x) => cuenta(x.id) > 0);
      if (o.resumen) return o.resumen(els, L);
      if (!els.length) return L.length ? 'Toca para ' + (o.sumar ? 'ver' : 'elegir') + ' (' + L.length + ')' : o.vacio;
      return els.map((x) => x.t).join(', ');
    }
    function pintar() {
      const L = items(), st = cuerpo.scrollTop;
      const nSel = o.sumar ? L.reduce((a, x) => a + cuenta(x.id), 0) : L.filter((x) => sel.has(x.id)).length;
      R.classList.toggle('abierto', abierto); btn.setAttribute('aria-expanded', abierto); pan.hidden = !abierto;
      btn.querySelector('small').textContent = resumen(L);
      const nn = btn.querySelector('.cj-n'); nn.hidden = !nSel; nn.textContent = nSel;
      R.querySelector('.cj-pie small').textContent = o.sumar ? '' : nSel ? nSel + (nSel === 1 ? ' elegido' : ' elegidos') + (o.max ? ' de ' + o.max : '') : 'Puedes elegir varios';
      R.querySelector('.cj-bus').hidden = L.length <= 6 && !q;
      if (!abierto) return;
      const t = sinT(q.trim());
      if (t) {
        const F = L.filter((x) => sinT(x.t + ' ' + (x.sub || '') + ' ' + (x.cat || '') + ' ' + (x.extra || '')).includes(t));  // extra: G198 palabras que se buscan sin verse (p. ej. código con/sin ceros)
        cuerpo.innerHTML = F.length ? F.map((x) => fila(x, true)).join('') : '<p class="cj-vacio">Nada coincide con "' + esc(q.trim()) + '"</p>';
      } else {
        const cats = [...new Set(L.map((x) => x.cat || ''))];
        if (cats.length < 2) cuerpo.innerHTML = L.length ? L.map((x) => fila(x)).join('') : '<p class="cj-vacio">' + esc(o.vacio) + '</p>';
        else {
          cats.sort((a, b) => (!a) - (!b) || a.localeCompare(b, 'es'));
          cuerpo.innerHTML = cats.map((c) => {
            const G = L.filter((x) => (x.cat || '') === c), ab = abiertas.has(c), k = G.reduce((a, x) => a + cuenta(x.id), 0);
            return '<button type="button" class="cj-cat" data-cj-cat="' + esc(c) + '" aria-expanded="' + ab + '"><span>' + esc(c || 'Otros') + ' <small>(' + G.length + ')</small></span>' +
              (k ? '<span class="cj-n">' + k + '</span>' : '') + '<span class="cj-fl" aria-hidden="true"></span></button>' +
              (ab ? '<div class="cj-grupo">' + G.map((x) => fila(x)).join('') + '</div>' : '');
          }).join('');
        }
      }
      cuerpo.scrollTop = st;
    }
    const avisar = (x) => o.alCambiar && o.alCambiar([...sel], x);
    R.addEventListener('click', (ev) => {
      if (ev.target.closest('.cj-btn')) { abierto = !abierto; if (!abierto) { q = ''; inp.value = ''; } return pintar(); }
      if (ev.target.closest('[data-cj-listo]')) { abierto = false; q = ''; inp.value = ''; pintar(); return btn.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); }
      const c = ev.target.closest('[data-cj-cat]');
      if (c) { const k = c.dataset.cjCat; if (abiertas.has(k)) abiertas.delete(k); else abiertas.add(k); return pintar(); }
      const b = ev.target.closest('[data-cj-id]'); if (!b || b.disabled) return;
      const id = b.dataset.cjId, x = items().find((y) => y.id === id);
      if (navigator.vibrate) try { navigator.vibrate(8); } catch (e) { /* sin vibración */ }
      if (o.sumar) { if (o.alTocar) o.alTocar(id, x); return pintar(); }
      if (!o.multi) { sel.clear(); sel.add(id); abierto = false; pintar(); return avisar(x); }
      if (sel.has(id)) sel.delete(id); else sel.add(id);
      pintar(); avisar(x);
    });
    inp.addEventListener('input', () => { q = inp.value; pintar(); });
    pintar();
    return {
      pintar, elegidos: () => [...sel],
      poner(ids) { sel.clear(); (ids || []).forEach((i) => sel.add(String(i))); pintar(); },
      abrir() { abierto = true; pintar(); }, cerrar() { abierto = false; pintar(); },
      raiz: R
    };
  }
  // CFX_CAJON.envolver(cont, { titulo, ico, resumen() → texto, abierto }) → mete lo que ya hay en cont dentro de un cajón
  //   (para listas que no son "elegir": partes con estados, tablas, etc.). Devuelve { pintar(), abrir(), cerrar(), cuerpo, raiz }.
  function envolver(cont, o) {
    o = o || {}; let abierto = !!o.abierto;
    const R = d.createElement('div'); R.className = 'cj';
    R.innerHTML = '<button type="button" class="cj-btn" aria-expanded="false"><span class="cj-ico">' + (ic(o.ico) || '☰') + '</span><span class="cj-txt"><b>' + esc(o.titulo || 'Ver') + '</b><small></small></span>' +
      '<span class="cj-n" hidden></span><span class="cj-fl" aria-hidden="true"></span></button><div class="cj-pan" hidden><div class="cj-cuerpo cj-libre"></div><div class="cj-pie"><small></small><button type="button" data-cj-listo>Listo</button></div></div>';
    const cuerpo = R.querySelector('.cj-cuerpo'), btn = R.querySelector('.cj-btn');
    while (cont.firstChild) cuerpo.appendChild(cont.firstChild);
    cont.appendChild(R);
    const pintar = () => {
      R.classList.toggle('abierto', abierto); btn.setAttribute('aria-expanded', abierto); R.querySelector('.cj-pan').hidden = !abierto;
      const r = o.resumen ? o.resumen() : ''; btn.querySelector('small').textContent = r || (abierto ? '' : 'Toca para ver');
      const n = o.numero ? +o.numero() || 0 : 0, nn = btn.querySelector('.cj-n'); nn.hidden = !n; nn.textContent = n;
    };
    btn.addEventListener('click', () => { abierto = !abierto; pintar(); });
    R.querySelector('[data-cj-listo]').addEventListener('click', () => { abierto = false; pintar(); btn.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); });
    pintar();
    return { pintar, abrir() { abierto = true; pintar(); }, cerrar() { abierto = false; pintar(); }, cuerpo, raiz: R };
  }
  window.CFX_CAJON = { montar, envolver };
})();

/* G193 🛒 CFX_VENTA: la MISMA pantalla de venta en todas las apps (modelo: Caja → Vender de Despega Pyme).
   Arriba: aviso de stock bajo · cajón de productos y servicios (CFX_CAJON: categorías plegables, buscador, tocar = uno más) · "Otro" sin registrar.
   Abajo: tarjeta "Venta actual" con el total grande, cada línea con − cantidad + (tocar el número o el precio abre la 🧮), stock de cada línea,
   cómo pagó, recibido → vuelto, cliente/propina opcionales y el botón Cobrar con el total. 🧮 flotante (CFX_CALC.flotante): "Usar" suma el monto.
   CFX_VENTA.montar(cont, {
     items: () => [{ id, t, cat?, precio (número), sub?, stock? (número o null = sin control), img?, off? }],
     titulo: 'Productos y servicios', ico: 'carro', buscar, vacio,
     medios: [['efectivo', 'Efectivo', 'billete'], …], medio: 'efectivo',     // [clave, texto, ícono]
     montos: true (false = sin precios: el equipo que no ve plata), editarPrecio: true, otro: true, recibido: true, flotante: true, calcId: 'venta',
     cliente: { lista: [nombres], etiqueta } | false, propina: false, extra: html (va antes de Cobrar; se lee con api.q()),
     elegir: async (item) → { opcion, nombre, precio } | null   (opciones: talla, color…),
     boton: 'Cobrar', cobrar: async (venta) → lo que sea (error = no se borra la venta), alCobrar(venta, r)
   }) → { agregar(item, cant), vaciar(), pintar(), lineas(), total(), medio(), q(sel), raiz }
   venta = { items: [{ id, nombre, cant, precio, opcion?, item }], total, medio, recibido, vuelto, cliente, propina } */
(function () {
  'use strict';
  if (window.CFX_VENTA) return;
  const d = document;
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const ic = (n, c) => (window.CodeFixIconos ? window.CodeFixIconos.ic(n, c || 'solo') : '');
  const plata = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('es-CL', { maximumFractionDigits: 0 });
  // "1.500" = mil quinientos · "2,5" = dos coma cinco · "$ 15.000" = quince mil.
  const num = (v) => {
    let t = String(v == null ? '' : v).trim().replace(/[$\s]/g, '');
    t = /^\d{1,3}(\.\d{3})+(,\d+)?$/.test(t) ? t.replace(/\./g, '').replace(',', '.') : t.replace(',', '.');
    const n = parseFloat(t); return isNaN(n) ? NaN : n;
  };
  const aviso = (t) => (window.CFX_AVISO ? window.CFX_AVISO(t) : console.log(t));
  const M = 'var(--brand,var(--marca,#2563eb))';
  const css = d.createElement('style');
  css.textContent =
    '.cfx-vt{display:grid;grid-template-columns:minmax(0,1fr);gap:12px;align-items:start;max-width:100%}.cfx-vt>*{min-width:0}@media(min-width:900px){.cfx-vt.ancho{grid-template-columns:minmax(0,1.3fr) minmax(300px,1fr)}}' +
    '.cfx-vt button{font:inherit;-webkit-tap-highlight-color:transparent}.cfx-vt [hidden]{display:none!important}' +
    '.cfx-vt-bajo{display:flex;gap:8px;align-items:flex-start;padding:10px 12px;border-radius:14px;font-size:14px;line-height:1.35;background:color-mix(in srgb,#f59e0b 14%,transparent);color:inherit}.cfx-vt-bajo[hidden]{display:none}' +
    '.cfx-vt-otro{border:1.5px dashed var(--cfx-borde,#dce3ea);border-radius:16px;padding:12px;display:grid;gap:8px;background:var(--cfx-tarjeta,#fff)}.cfx-vt-otro[hidden]{display:none}' +
    '.cfx-vt-otro .fila{display:grid;grid-template-columns:minmax(0,1.6fr) minmax(0,1fr);gap:8px}.cfx-vt-otro label{display:block;font-size:13px;font-weight:600;margin:0 0 4px;color:var(--cfx-texto-2,#6b7280)}' +
    '.cfx-vt-otro input{width:100%;box-sizing:border-box;margin:0!important}' +
    '.cfx-vt-bt{display:flex;gap:8px;flex-wrap:wrap}.cfx-vt-bt>button{flex:1;min-height:46px;margin:0!important;border-radius:12px!important;font-weight:700!important;cursor:pointer}' +
    '.cfx-vt-s{border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;box-shadow:none!important}' +
    '.cfx-vt-p{border:0!important;background:' + M + '!important;color:var(--cfx-mas-ink,#fff)!important}' +
    '.cfx-vt-tk{border:1.5px solid var(--cfx-borde,#dce3ea);border-radius:18px;background:var(--cfx-tarjeta,#fff);padding:14px;box-shadow:0 10px 28px -18px rgba(15,23,42,.35)}' +
    '.cfx-vt-cab{display:flex;align-items:center;gap:10px}.cfx-vt-cab>div{flex:1;min-width:0}.cfx-vt-cab small{display:block;font-size:13px;color:var(--cfx-texto-2,#6b7280)}' +
    '.cfx-vt-tot{font-size:32px;font-weight:800;line-height:1.1;font-variant-numeric:tabular-nums;color:var(--cfx-texto,#111827)}' +
    '.cfx-vt-vac{flex:none!important;min-height:36px!important;padding:0 14px!important;margin:0!important;border-radius:10px!important;font-size:14px!important;font-weight:600!important;cursor:pointer}' +
    '.cfx-vt-lis{margin:10px 0 4px}.cfx-vt-nada{margin:10px 0;color:var(--cfx-texto-2,#6b7280);font-size:14px}' +
    '.cfx-vt-l{display:grid;gap:6px;padding:10px 0;border-top:1px solid color-mix(in srgb,var(--cfx-borde,#dce3ea) 80%,transparent)}.cfx-vt-l:first-child{border-top:0}' +
    '.cfx-vt-r1{display:flex;align-items:baseline;gap:10px}.cfx-vt-r1>b:first-child{flex:1;min-width:0;font-size:15px;font-weight:600;overflow-wrap:anywhere;line-height:1.25}' +
    '.cfx-vt-r2{display:flex;align-items:center;gap:6px 8px;flex-wrap:wrap}' +
    '.cfx-vt-pu{display:inline-flex!important;align-items:center;gap:4px;white-space:nowrap;min-height:30px!important;margin:0!important;padding:0 8px!important;border-radius:8px!important;border:1px dashed var(--cfx-borde,#c3cbd5)!important;background:transparent!important;color:var(--cfx-texto-2,#6b7280)!important;font-size:13px!important;font-weight:600!important;box-shadow:none!important;cursor:pointer}' +
    '.cfx-vt-pu svg{width:13px;height:13px}.cfx-vt-pu[disabled]{border-style:solid!important;cursor:default;opacity:1}' +
    '.cfx-vt-st{font-size:12.5px;font-weight:600;color:var(--cfx-texto-2,#6b7280)}.cfx-vt-st.ojo{color:#b45309}.cfx-vt-st.mal{color:#dc2626}' +
    '.cfx-vt-q{flex:none;margin-left:auto;display:flex;align-items:center;gap:4px}.cfx-vt-q button{width:36px!important;height:36px!important;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border-radius:50%!important;display:grid!important;place-items:center;font-size:19px!important;font-weight:800!important;line-height:1;cursor:pointer;box-shadow:none!important}' +
    '.cfx-vt-q .cfx-vt-c{width:auto!important;min-width:36px!important;border-radius:10px!important;padding:0 6px!important;border:0!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;font-size:16px!important;font-variant-numeric:tabular-nums}' +
    '.cfx-vt-lt{flex:none;text-align:right;font-weight:800;font-variant-numeric:tabular-nums}' +
    '.cfx-vt-tit{display:block;font-size:13px;font-weight:700;color:var(--cfx-texto-2,#6b7280);margin:12px 0 6px}' +
    '.cfx-vt-pago{display:grid;grid-template-columns:repeat(auto-fit,minmax(92px,1fr));gap:6px}' +
    '.cfx-vt-pago button{display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:2px;min-height:56px!important;margin:0!important;padding:6px 4px!important;border-radius:12px!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;font-size:13px!important;font-weight:600!important;line-height:1.15;box-shadow:none!important;cursor:pointer}' +
    '.cfx-vt-pago button svg{width:20px;height:20px}.cfx-vt-pago button.on{border-color:' + M + '!important;background:color-mix(in srgb,' + M + ' 12%,transparent)!important;color:' + M + '!important}' +
    '.cfx-vt-campo{margin-top:10px}.cfx-vt-campo label{display:block;font-size:13px;font-weight:600;margin:0 0 4px;color:var(--cfx-texto-2,#6b7280)}.cfx-vt-campo input,.cfx-vt-campo select{width:100%;box-sizing:border-box;margin:0!important}.cfx-vt-campo[hidden]{display:none}' +
    '.cfx-vt-dos{display:grid;grid-template-columns:1fr 1fr;gap:8px}' +
    '.cfx-vt-vu{min-height:22px;margin-top:6px;font-weight:800;font-size:16px;color:#16a34a}.cfx-vt-vu.falta{color:#dc2626}' +
    '.cfx-vt-mas{margin-top:10px}.cfx-vt-mas>summary{cursor:pointer;font-size:14px;font-weight:600;color:var(--cfx-texto-2,#6b7280);padding:6px 0}' +
    '.cfx-vt-ok{width:100%;min-height:56px!important;margin:14px 0 0!important;border:0!important;border-radius:14px!important;background:#16a34a!important;color:#fff!important;font-size:18px!important;font-weight:800!important;cursor:pointer;box-shadow:0 10px 22px -12px rgba(22,163,74,.8)!important}' +
    '.cfx-vt-ok:disabled{opacity:.55;cursor:default}.cfx-vt-pie{margin-top:8px;display:grid;gap:6px}.cfx-vt-pie:empty{display:none}';
  (d.head || d.documentElement).appendChild(css);
  const MEDIOS = [['efectivo', 'Efectivo', 'billete'], ['transferencia', 'Transferencia', 'banco'], ['tarjeta', 'Tarjeta', 'tarjeta']];

  function montar(cont, o) {
    o = Object.assign({ titulo: 'Productos y servicios', ico: 'carro', montos: true, editarPrecio: true, otro: true, recibido: true, flotante: true, boton: 'Cobrar', medios: MEDIOS }, o || {});
    let lineas = [], medio = o.medio || o.medios[0][0], cj = null, ocupado = false;
    const conPlata = o.montos !== false;
    cont.innerHTML = '<div class="cfx-vt' + (o.ancho ? ' ancho' : '') + '"><div class="cfx-vt-izq"><div class="cfx-vt-bajo" hidden></div><div class="cfx-vt-cj"></div>' +
      (o.otro ? '<div class="cfx-vt-otro" hidden><div class="fila"><div><label>Qué vendiste</label><input data-vt-on maxlength="80" placeholder="Ej: Ajuste, accesorio…" autocomplete="off"></div>' +
        (conPlata ? '<div><label>Precio</label><input data-vt-op inputmode="decimal" placeholder="0"></div>' : '') + '</div>' +
        '<div class="cfx-vt-bt"><button type="button" class="cfx-vt-s" data-vt-oc>Cancelar</button><button type="button" class="cfx-vt-p" data-vt-oa>Agregar a la venta</button></div></div>' : '') +
      '</div><div class="cfx-vt-tk"><div class="cfx-vt-cab"><div><small>Venta actual</small><div class="cfx-vt-tot">' + (conPlata ? '$0' : '0') + '</div></div>' +
      '<button type="button" class="cfx-vt-vac cfx-vt-s" data-vt-vac>Vaciar</button></div><div class="cfx-vt-lis"></div>' +
      (o.medios.length > 1 ? '<span class="cfx-vt-tit">¿Cómo pagó?</span><div class="cfx-vt-pago">' + o.medios.map((m) => '<button type="button" data-vt-m="' + esc(m[0]) + '">' + (m[2] ? ic(m[2]) : '') + '<span>' + esc(m[1]) + '</span></button>').join('') + '</div>' : '') +
      (conPlata && o.recibido ? '<div class="cfx-vt-campo" data-vt-rec><label>Recibido (para calcular el vuelto)</label><input data-vt-r inputmode="decimal" placeholder="0"><div class="cfx-vt-vu" aria-live="polite"></div></div>' : '') +
      (o.cliente || (conPlata && o.propina) || o.extra ? '<details class="cfx-vt-mas"' + (o.extraAbierto ? ' open' : '') + '><summary>Opcional: ' + [o.cliente ? 'cliente' : '', conPlata && o.propina ? 'propina' : '', o.extraTxt || (o.extra ? 'más datos' : '')].filter(Boolean).join(', ') + '</summary>' +
        (o.cliente ? '<div class="cfx-vt-campo"><label>' + esc(o.cliente.etiqueta || 'Cliente') + '</label><input data-vt-cli maxlength="80" autocomplete="off"' + (o.cliente.lista && o.cliente.lista.length ? ' list="cfx-vt-cl"' : '') + '>' +
          (o.cliente.lista && o.cliente.lista.length ? '<datalist id="cfx-vt-cl">' + o.cliente.lista.map((n) => '<option value="' + esc(n) + '">').join('') + '</datalist>' : '') + '</div>' : '') +
        (conPlata && o.propina ? '<div class="cfx-vt-campo"><label>Propina</label><input data-vt-pr inputmode="numeric" placeholder="0"></div>' : '') + (o.extra || '') + '</details>' : '') +
      '<button type="button" class="cfx-vt-ok" data-vt-ok>' + esc(o.boton) + '</button><div class="cfx-vt-pie"></div></div></div>';
    const R = cont.firstChild, q = (s) => R.querySelector(s);
    const items = () => ((typeof o.items === 'function' ? o.items() : o.items) || []).map((x) => Object.assign({}, x, { id: String(x.id) }));
    const total = () => lineas.reduce((s, l) => s + l.precio * l.cant, 0);
    const unidades = () => lineas.reduce((s, l) => s + l.cant, 0);
    const enVenta = (id) => lineas.reduce((s, l) => s + (l.id === id ? l.cant : 0), 0);
    const stockTxt = (l) => {
      if (l.stock == null) return '';
      const n = enVenta(l.id);
      if (n > l.stock) return '<span class="cfx-vt-st mal">' + ic('alerta', 'en') + ' No alcanza: quedan ' + l.stock + '</span>';
      return '<span class="cfx-vt-st' + (l.stock - n <= 3 ? ' ojo' : '') + '">Quedan ' + l.stock + ' en stock</span>';
    };
    function pintarBajo() {
      const B = items().filter((x) => x.stock != null && x.stock <= 3).map((x) => x.t + ' (' + x.stock + ')');
      const z = q('.cfx-vt-bajo'); z.hidden = !B.length || o.stockBajo === false;
      z.innerHTML = ic('alerta', 'en') + '<span><b>Stock bajo:</b> ' + esc(B.slice(0, 8).join(', ')) + (B.length > 8 ? '…' : '') + '</span>';
    }
    function pintarCajon() {
      if (!window.CFX_CAJON) return;
      if (!cj) cj = window.CFX_CAJON.montar(q('.cfx-vt-cj'), { titulo: o.titulo, ico: o.ico, sumar: true, buscar: o.buscar || 'Buscar…', vacio: o.vacio || 'Aún no tienes productos ni servicios',
        antes: o.otro ? '<button type="button" class="cfx-vt-s" data-vt-otro style="min-height:40px;padding:0 14px;border-radius:12px;font-weight:700;cursor:pointer">' + ic('mas', 'en') + ' ' + esc(o.otroTxt || 'Otro (sin registrar)') + '</button>' : '',
        items: () => items().map((x) => ({ id: x.id, t: x.t, cat: x.cat || '', img: x.img, off: x.off, precio: conPlata && x.precio != null ? plata(x.precio) : '',
          sub: [x.sub, x.stock == null ? '' : x.stock <= 0 ? 'Agotado' : 'Stock: ' + x.stock].filter(Boolean).join(' · ') })),
        cuenta: enVenta,
        resumen: (els, L) => els.length ? els.length + (els.length === 1 ? ' en la venta' : ' distintos en la venta') + ' · toca para agregar más' : L.length ? 'Toca para elegir (' + L.length + ')' : (o.otro ? 'Usa "Otro" para vender algo al tiro' : (o.vacio || 'Sin elementos')),
        alTocar: (id) => tocar(id) });
      cj.pintar();
    }
    async function tocar(id) {
      const x = items().find((y) => y.id === id); if (!x) return;
      if (x.stock != null && enVenta(id) >= x.stock && x.stock >= 0) aviso('⚠️ ' + x.t + ': ' + (x.stock > 0 ? 'quedan solo ' + x.stock : 'sin stock'));
      if (o.elegir) {
        const r = await o.elegir(x); if (r === undefined) return agregar(x); if (!r) return;
        return agregar(Object.assign({}, x, { t: r.nombre || x.t, precio: r.precio != null ? r.precio : x.precio, opcion: r.opcion, stock: r.stock !== undefined ? r.stock : x.stock }));
      }
      agregar(x);
    }
    function agregar(x, cant) {
      cant = Math.max(1, Math.round(+cant || 1));
      const it = { id: String(x.id), nombre: x.t || x.nombre || 'Varios', precio: Math.max(0, Math.round(+x.precio || 0)), opcion: x.opcion || '', stock: x.stock == null ? null : +x.stock, item: x };
      const l = lineas.find((y) => y.id === it.id && y.precio === it.precio && (y.opcion || '') === it.opcion && y.nombre === it.nombre);
      if (l) l.cant += cant; else lineas.push(Object.assign({ cant }, it));
      if (navigator.vibrate) try { navigator.vibrate(12); } catch (e) { /* sin vibración */ }
      q('.cfx-vt-pie').innerHTML = '';
      pintar();
    }
    function pintarTicket() {
      const t = total();
      q('.cfx-vt-tot').textContent = conPlata ? plata(t) : unidades() + (unidades() === 1 ? ' ítem' : ' ítems');
      q('.cfx-vt-lis').innerHTML = lineas.length ? lineas.map((l, i) => '<div class="cfx-vt-l"><div class="cfx-vt-r1"><b>' + esc(l.nombre) + '</b>' +
          (conPlata ? '<b class="cfx-vt-lt">' + plata(l.precio * l.cant) + '</b>' : '') + '</div><div class="cfx-vt-r2">' +
          (conPlata ? '<button type="button" class="cfx-vt-pu" data-vt-pu="' + i + '"' + (o.editarPrecio ? ' aria-label="Cambiar el precio de ' + esc(l.nombre) + '"' : ' disabled') + '>' + plata(l.precio) + ' c/u' + (o.editarPrecio ? ' ' + ic('calculadora') : '') + '</button>' : '') +
          stockTxt(l) + '<div class="cfx-vt-q"><button type="button" class="cfx-vt-s" data-vt-i="' + i + '" data-vt-d="-1" aria-label="Quitar uno">−</button>' +
          '<button type="button" class="cfx-vt-c" data-vt-cn="' + i + '" aria-label="Cantidad: ' + l.cant + '. Toca para escribirla">' + l.cant + '</button>' +
          '<button type="button" class="cfx-vt-s" data-vt-i="' + i + '" data-vt-d="1" aria-label="Agregar uno">+</button></div></div></div>').join('')
        : '<p class="cfx-vt-nada">Toca un producto o servicio de arriba para agregarlo' + (o.otro ? ', o usa "Otro"' : '') + '.</p>';
      q('[data-vt-vac]').hidden = !lineas.length;
      const ok = q('[data-vt-ok]'); ok.textContent = o.boton + (conPlata && t > 0 ? ' ' + plata(t) : ''); ok.disabled = ocupado;
      vuelto();
    }
    function vuelto() {
      const z = q('[data-vt-rec]'); if (!z) return;
      z.hidden = medio !== 'efectivo';
      const r = num(q('[data-vt-r]').value), t = total(), v = q('.cfx-vt-vu');
      v.classList.toggle('falta', r > 0 && r < t);
      v.textContent = !isNaN(r) && r > 0 && t > 0 ? (r >= t ? 'Vuelto: ' + plata(r - t) : 'Faltan ' + plata(t - r)) : '';
    }
    function pintarMedios() { R.querySelectorAll('[data-vt-m]').forEach((b) => { const on = b.dataset.vtM === medio; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on); }); vuelto(); }
    function pintar() { pintarBajo(); pintarCajon(); pintarTicket(); }
    function abrirOtro(sinFoco) {
      const f = q('.cfx-vt-otro'); if (!f) return;
      f.hidden = false; if (cj) cj.cerrar();
      q('[data-vt-on]').value = ''; if (q('[data-vt-op]')) q('[data-vt-op]').value = '';
      if (sinFoco !== true) q('[data-vt-on]').focus();
    }
    function agregarOtro() {
      const n = q('[data-vt-on]').value.trim() || 'Varios', ip = q('[data-vt-op]'), p = ip ? num(ip.value) : 0;
      if (ip && (isNaN(p) || p < 0)) { aviso('Escribe el precio'); ip.focus(); return; }
      agregar({ id: 'otro-' + Date.now().toString(36), t: n, precio: p, otro: true });
      q('.cfx-vt-otro').hidden = true;
    }
    function vaciar() { lineas = []; const r = q('[data-vt-r]'); if (r) r.value = ''; const pr = q('[data-vt-pr]'); if (pr) pr.value = ''; pintar(); }
    R.addEventListener('click', async (ev) => {
      const t = ev.target;
      if (t.closest('[data-vt-otro]')) return abrirOtro();
      if (t.closest('[data-vt-oc]')) { q('.cfx-vt-otro').hidden = true; return; }
      if (t.closest('[data-vt-oa]')) return agregarOtro();
      if (t.closest('[data-vt-vac]')) return vaciar();
      const m = t.closest('[data-vt-m]'); if (m) { medio = m.dataset.vtM; return pintarMedios(); }
      const b = t.closest('[data-vt-i]');
      if (b) { const l = lineas[+b.dataset.vtI]; if (!l) return; l.cant += +b.dataset.vtD; if (l.cant <= 0) lineas.splice(+b.dataset.vtI, 1); return pintar(); }
      const c = t.closest('[data-vt-cn]');
      if (c && window.CFX_CALC) { const l = lineas[+c.dataset.vtCn]; if (!l) return;
        return window.CFX_CALC.abrir({ valor: l.cant, titulo: 'Cantidad · ' + l.nombre, alUsar: (n) => { n = Math.round(n); if (n <= 0) lineas.splice(lineas.indexOf(l), 1); else l.cant = Math.min(n, 9999); pintar(); } }); }
      const pu = t.closest('[data-vt-pu]');
      if (pu && o.editarPrecio && window.CFX_CALC) { const l = lineas[+pu.dataset.vtPu]; if (!l) return;
        return window.CFX_CALC.abrir({ valor: l.precio, titulo: 'Precio · ' + l.nombre, alUsar: (n) => { if (n < 0) return aviso('El precio no puede ser negativo'); l.precio = Math.round(n); pintar(); } }); }
      if (t.closest('[data-vt-ok]')) return cobrar();
    });
    R.addEventListener('input', (ev) => { if (ev.target.matches('[data-vt-r]')) vuelto(); });
    R.addEventListener('keydown', (ev) => { if (ev.key === 'Enter' && ev.target.matches('[data-vt-op],[data-vt-on]')) { ev.preventDefault(); if (ev.target.matches('[data-vt-on]') && q('[data-vt-op]')) q('[data-vt-op]').focus(); else agregarOtro(); } });
    async function cobrar() {
      if (ocupado) return;
      if (!lineas.length) { aviso('La venta está vacía: toca un producto o usa "Otro"'); return; }
      const falta = lineas.find((l) => l.stock != null && enVenta(l.id) > l.stock);
      if (falta && o.stockEstricto) { aviso('⚠️ No alcanza el stock de ' + falta.nombre + ' (quedan ' + falta.stock + ')'); return; }
      const rIn = q('[data-vt-r]'), r = rIn ? num(rIn.value) : NaN, t = total();
      const v = { items: lineas.map((l) => ({ id: l.id, nombre: l.nombre, cant: l.cant, precio: l.precio, opcion: l.opcion || undefined, otro: !!(l.item && l.item.otro), item: l.item })),
        total: t, medio, recibido: !isNaN(r) && r > 0 ? r : null, vuelto: !isNaN(r) && r >= t ? r - t : null,
        cliente: q('[data-vt-cli]') ? q('[data-vt-cli]').value.trim() : '', propina: q('[data-vt-pr]') ? Math.max(0, Math.round(num(q('[data-vt-pr]').value) || 0)) : 0 };
      ocupado = true; pintarTicket();
      let res;
      try { res = await o.cobrar(v); }
      catch (e) { ocupado = false; pintarTicket(); aviso('⚠️ ' + ((e && e.message) || e || 'No se pudo cobrar')); return; }
      ocupado = false;
      if (res === false) { pintarTicket(); return; }  // la app canceló (ej.: cerró el cobro con tarjeta)
      vaciar();
      if (typeof o.alCobrar === 'function') o.alCobrar(v, res, api);
      else aviso('✅ Venta registrada' + (conPlata ? ': ' + plata(t) : '') + (v.vuelto ? ' · vuelto ' + plata(v.vuelto) : ''));
    }
    if (window.CFX_CALC) {
      if (q('[data-vt-r]')) window.CFX_CALC.boton(q('[data-vt-r]'), { titulo: 'Recibido' });
      if (q('[data-vt-op]')) window.CFX_CALC.boton(q('[data-vt-op]'), { titulo: 'Precio' });
      if (q('[data-vt-pr]')) window.CFX_CALC.boton(q('[data-vt-pr]'), { titulo: 'Propina' });
      // 🧮 flotante: solo mientras esta venta está en la pantalla; "Usar" = una línea "Monto calculado".
      if (o.flotante && conPlata && window.CFX_CALC.flotante) {
        const fl = window.CFX_CALC.flotante({ en: R, id: o.calcId || 'venta', titulo: 'Calculadora', valor: () => 0, alUsar: (n) => {
          const p = Math.round(n); if (!(p > 0)) return aviso('El monto debe ser mayor a $0');
          agregar({ id: 'calc-' + Date.now().toString(36), t: 'Monto calculado', precio: p, otro: true }); aviso('🧮 ' + plata(p) + ' agregado a la venta'); } });
        // Dentro de una hoja (Más → …) el botón va encima de ella.
        const h = R.closest('.cfx-hoja-m, .sheet, .cfx-mv'); if (h && fl && fl.b) { const z = parseInt(getComputedStyle(h).zIndex, 10); if (z > 0) fl.b.style.zIndex = String(z + 1); }
      }
    }
    const api = { agregar: (x, c) => agregar(x, c), vaciar, pintar, lineas: () => lineas.slice(), total, medio: () => medio, q, raiz: R,
      pie: (html) => { q('.cfx-vt-pie').innerHTML = html || ''; return q('.cfx-vt-pie'); }, abrirOtro };
    pintarMedios(); pintar();
    if (o.otro && !items().length) abrirOtro(true);  // sin catálogo: directo a escribir qué vendió
    return api;
  }
  window.CFX_VENTA = { montar, plata };
})();
