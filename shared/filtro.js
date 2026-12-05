/* CodeFix · Núcleo · 🔎 Buscar y filtrar (G157). Mismo archivo en cada repositorio.
   Una barra igual en todas las apps, solo donde hay algo que buscar: busca SOLO en esa pantalla.
     - 🔎 Buscar: texto libre (sin tildes ni mayúsculas) sobre lo que se ve en cada elemento.
     - Filtros universales: por fecha (Hoy · 7 días · 30 días · Este mes), por tipo (o cualquier grupo: app, estado…) y orden (Recientes · Antiguos · A–Z).
   Modo pantalla (lo más fácil): la barra esconde/ordena los elementos que ya están dibujados.
     CFX_FILTRO.montar(nodo, {
       en: contenedor,            // dónde están los elementos (obligatorio en este modo)
       items: '[data-f]',         // cuáles son (por defecto: hijos directos)
       buscar: 'Buscar falla…',   // texto del campo (false = sin campo)
       grupos: [{ k: 'app', t: 'App' }, { k: 'estado', t: 'Estado', op: [['nuevo', 'Nuevo'], …] }],  // op 'auto' (o sin op) = sale de los elementos
       tipos: [['a', 'A'], …],    // atajo de grupos: [{ k: 'tipo', t: 'Tipo', op }]
       fecha: true, orden: true,  // filtros universales
       clave: 'cm-fallas',        // recuerda lo elegido mientras la pestaña siga abierta
       vacio: 'Nada coincide',
     })
     Cada elemento: data-cfx-<k> (ej. data-cfx-app="despega"; data-cfx-tipo), data-cfx-fecha (ISO o ms), data-cfx-nombre (para A–Z),
     data-cfx-buscar (texto extra para la búsqueda, ej. el correo). Si no trae nombre, usa su texto.
   Modo datos: sin `en`, con alCambiar(estado, ctl) → la app pinta ctl.filtrar(lista, { texto, nombre, fecha, <k> }) (usa los grupos y pone el contador)
     o CFX_FILTRO.aplicar(lista, estado, acc).
   Más (QA 1.8, todo opcional):
     op: [['v', 'Nombre'], …] fijas (se ven TODAS aunque lo cargado no las traiga) + auto: true suma las que lleguen y no estén.
     Opción que junta varias: ['porrevisar', 'Por revisar', ['nuevo', 'listo']]. Un elemento con varios valores: data-cfx-plan="pro|vence" (datos: acc.plan → lista).
     alElegir(k, v, estado): al tocar una opción (k = 'f'/'o'/<grupo>; null al Limpiar). Si devuelve una promesa, la barra dice "Cargando…" y vuelve a filtrar.
     Grupo con { todos: 'Todas' } (nombre del chip vacío) o { sinTodos: true } (siempre hay una elegida; úsalo con inicial).
     inicial: { g: { estado: 'porrevisar' }, o: '', f: '' } (lo elegido si no hay nada recordado; Limpiar vuelve aquí).
     fecha: 'futuro' → Hoy · Mañana · Próximos 7 días · Este mes (horas, reservas, cuotas).
     ordenes: [['monto', 'Mayor monto'], ['nombre', 'Nombre', 'asc']] extra (pantalla: data-cfx-<v> número; datos: acc[v]);
       orden: [[…]] en vez de true = solo esas (la primera = como vienen).
     min: 6 → la barra se esconde si hay menos elementos y no hay nada elegido.
   Devuelve { estado, aplicar(), filtrar(), limpiar(), contar(), refrescar() }. Clases con prefijo cfx-fx. */
(function () {
  'use strict';
  if (window.CFX_FILTRO) return;
  const d = document;
  const css = d.createElement('style');
  css.textContent =
    '.cfx-fx{display:flex;flex-direction:column;gap:8px;margin:8px 0 10px}.cfx-fx[hidden]{display:none}' +
    '.cfx-fx-fila{display:flex;gap:8px;align-items:center;min-width:0}' +
    '.cfx-fx-caja{position:relative;flex:1;min-width:0;display:flex;align-items:center}' +
    '.cfx-fx-caja>svg{position:absolute;left:12px;width:18px;height:18px;opacity:.6;pointer-events:none;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-fx input.cfx-fx-q{width:100%;min-width:0;height:44px;margin:0!important;padding:0 40px 0 40px!important;border-radius:var(--cfx-radio,14px)!important;' +
    'border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-campo,#f7f9fb)!important;color:var(--cfx-texto,#111827)!important;font:inherit;font-size:15px;box-shadow:none!important;-webkit-appearance:none;appearance:none}' +
    '.cfx-fx input.cfx-fx-q:focus{outline:none;border-color:var(--brand,var(--marca,#2563eb))!important;box-shadow:0 0 0 3px color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 18%,transparent)!important}' +
    '.cfx-fx input.cfx-fx-q::-webkit-search-cancel-button{display:none}' +
    '.cfx-fx-x{position:absolute;right:6px;width:32px;height:32px;min-width:0!important;min-height:0!important;padding:0!important;margin:0!important;border:0!important;border-radius:50%!important;' +
    'background:transparent!important;color:var(--cfx-texto-2,#5b6472)!important;display:grid;place-items:center;cursor:pointer;box-shadow:none!important}.cfx-fx-x[hidden]{display:none}' +
    '.cfx-fx-btn{flex:none;height:44px;min-height:0!important;margin:0!important;padding:0 14px!important;display:inline-flex;align-items:center;gap:6px;border-radius:var(--cfx-radio,14px)!important;' +
    'border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-tarjeta,#fff)!important;color:var(--cfx-texto,#111827)!important;font:inherit;font-size:14px;font-weight:600;cursor:pointer;box-shadow:none!important;white-space:nowrap}' +
    '.cfx-fx-btn svg{width:18px;height:18px}.cfx-fx-btn[aria-expanded=true]{border-color:var(--brand,var(--marca,#2563eb))!important;color:var(--brand,var(--marca,#2563eb))!important}' +
    '.cfx-fx-n{min-width:20px;height:20px;padding:0 6px;border-radius:10px;background:var(--brand,var(--marca,#2563eb));color:#fff;font-size:12px;font-weight:700;display:inline-grid;place-items:center;line-height:1}.cfx-fx-n[hidden]{display:none}' +
    '.cfx-fx-pan{display:flex;flex-direction:column;gap:10px;padding:12px;border-radius:var(--cfx-radio,14px);background:var(--cfx-campo,#f7f9fb);border:1px solid var(--cfx-borde,#dce3ea)}.cfx-fx-pan[hidden]{display:none}' +
    '.cfx-fx-g{display:flex;flex-direction:column;gap:6px;min-width:0}.cfx-fx-gt{font-size:12px;font-weight:700;letter-spacing:.02em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-fx-chips{display:flex;flex-wrap:wrap;gap:6px}' +
    '.cfx-fx-chip{min-height:36px!important;height:auto;margin:0!important;padding:6px 12px!important;border-radius:999px!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;background:var(--cfx-tarjeta,#fff)!important;' +
    'color:var(--cfx-texto,#111827)!important;font:inherit;font-size:13px;font-weight:600;cursor:pointer;box-shadow:none!important;white-space:nowrap;-webkit-tap-highlight-color:transparent}' +
    '.cfx-fx-chip[aria-pressed=true]{background:var(--brand,var(--marca,#2563eb))!important;border-color:var(--brand,var(--marca,#2563eb))!important;color:#fff!important}' +
    '.cfx-fx-pie[hidden]{display:none}.cfx-fx-pie{display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:20px;font-size:13px;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-fx-lim{margin:0!important;padding:4px 2px!important;min-height:0!important;border:0!important;background:none!important;color:var(--brand,var(--marca,#2563eb))!important;font:inherit;font-weight:700;cursor:pointer;box-shadow:none!important}.cfx-fx-lim[hidden]{display:none}' +
    '.cfx-fx-no{display:none!important}' +
    '.cfx-fx-vacio{padding:18px 12px;text-align:center;color:var(--cfx-texto-2,#5b6472);font-size:14px}';
  (d.head || d.documentElement).appendChild(css);

  const SVG = {
    lupa: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>',
    x: '<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    filtro: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 6h16M7 12h10M10 18h4"/></svg>'
  };
  const FECHAS = [['', 'Todo'], ['hoy', 'Hoy'], ['7', '7 días'], ['30', '30 días'], ['mes', 'Este mes']];
  const FUTURO = [['', 'Todo'], ['hoy', 'Hoy'], ['manana', 'Mañana'], ['7f', 'Próximos 7 días'], ['mesf', 'Este mes']];
  const ORDENES = [['', 'Recientes'], ['antiguo', 'Antiguos'], ['az', 'A–Z']];
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const norm = (s) => String(s == null ? '' : s).toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/\s+/g, ' ').trim();
  const ms = (v) => { if (v == null || v === '') return NaN; if (v instanceof Date) return +v; const n = +v; return isNaN(n) ? Date.parse(v) : n; };
  const memoria = {};
  const leer = (k) => { if (!k) return null; if (memoria[k]) return memoria[k]; try { return JSON.parse(sessionStorage.getItem('cfx-fx:' + k)); } catch (e) { return null; } };
  const guardar = (k, e) => { if (!k) return; memoria[k] = e; try { sessionStorage.setItem('cfx-fx:' + k, JSON.stringify(e)); } catch (x) { /* modo privado */ } };

  // ¿La fecha cae en el rango elegido?
  function enFecha(t, f) {
    if (!f) return true; if (isNaN(t)) return false;
    const h = new Date(); h.setHours(0, 0, 0, 0);
    const dia = (n) => +new Date(h.getFullYear(), h.getMonth(), h.getDate() + n);
    if (f === 'hoy') return t >= +h && t < dia(1);
    if (f === 'manana') return t >= dia(1) && t < dia(2);
    if (f === '7f') return t >= +h && t < dia(7);
    if (f === 'mesf') return t >= +h && t < +new Date(h.getFullYear(), h.getMonth() + 1, 1);
    if (f === 'mes') return t >= +new Date(h.getFullYear(), h.getMonth(), 1);
    return t >= +h - (+f - 1) * 864e5;
  }
  // ¿El valor calza con la opción elegida? (una opción puede juntar varias: ['porrevisar', 'Por revisar', ['nuevo', 'listo']])
  function calza(grupos, k, sel, val) {
    // Un elemento puede tener varios valores: lista (modo datos) o 'pro|vence' (data-cfx-<k> en pantalla).
    const vals = (Array.isArray(val) ? val : String(val == null ? '' : val).split('|')).filter((v) => v != null && v !== false).map(String);
    const gr = (grupos || []).find((x) => x.k === k), o = gr && Array.isArray(gr.op) && gr.op.find((x) => String(x[0]) === String(sel));
    const quiero = o && Array.isArray(o[2]) ? o[2].map(String) : [String(sel)];
    return vals.some((v) => quiero.includes(v));
  }
  const numero = (v) => { const n = parseFloat(v); return isNaN(n) ? -Infinity : n; };
  // Modo datos: filtra y ordena una lista con las mismas reglas.
  function aplicar(lista, e, acc) {
    acc = acc || {}; e = e || {};
    const q = norm(e.q), pal = q ? q.split(' ') : [], g = e.g || {};
    const txt = acc.texto || ((x) => Object.values(x || {}).filter((v) => typeof v !== 'object').join(' '));
    const fec = acc.fecha ? (x) => ms(acc.fecha(x)) : () => NaN;
    const nom = acc.nombre || txt;
    let r = (lista || []).filter((x) => {
      if (pal.length) { const t = norm(txt(x)); if (!pal.every((p) => t.includes(p))) return false; }
      for (const k in g) if (g[k] && !calza(acc.grupos, k, g[k], acc[k] ? acc[k](x) : (x || {})[k])) return false;
      return enFecha(fec(x), e.f);
    });
    const oe = (acc.ordenes || []).find((x) => x[0] === e.o);
    if (e.o === 'az') r = r.slice().sort((a, b) => norm(nom(a)).localeCompare(norm(nom(b)), 'es'));
    else if (oe && acc[e.o]) r = r.slice().sort((a, b) => { const va = acc[e.o](a), vb = acc[e.o](b), s = oe[2] === 'asc' ? 1 : -1;
      return typeof va === 'string' || typeof vb === 'string' ? s * norm(va).localeCompare(norm(vb), 'es') : s * (numero(va) - numero(vb)); });
    else if (acc.fecha && (e.o === 'antiguo' || e.o === 'reciente')) r = r.slice().sort((a, b) => (e.o === 'antiguo' ? 1 : -1) * ((fec(a) || 0) - (fec(b) || 0)));
    return r;
  }

  const abiertos = {};  // panel abierto por clave (sigue abierto si la app vuelve a montar la barra)
  function montar(nodo, cfg) {
    if (!nodo) return null;
    cfg = Object.assign({ buscar: 'Buscar…', vacio: 'Nada coincide con tu búsqueda' }, cfg || {});
    const grupos = (cfg.grupos || []).slice();
    if (cfg.tipos) grupos.unshift({ k: 'tipo', t: 'Tipo', op: cfg.tipos });
    const ordenes = Array.isArray(cfg.orden) ? cfg.orden : cfg.orden ? ORDENES.concat(cfg.ordenes || []) : [];
    const fechas = cfg.fecha === 'futuro' ? FUTURO : FECHAS;
    const items = () => !cfg.en ? [] : cfg.items ? [...cfg.en.querySelectorAll(cfg.items)] : [...cfg.en.children].filter((x) => !x.classList.contains('cfx-fx-vacio'));
    // Opciones: fijas (op) y/o 'auto' (salen de los elementos: data-cfx-<k> + data-cfx-<k>-t para el nombre visible).
    const opciones = (gr) => {
      const fijas = Array.isArray(gr.op) ? gr.op : [];
      if (fijas.length && !gr.auto) return fijas;
      const m = new Map(fijas.map((o) => [String(o[0]), o]));
      const ya = new Set(); fijas.forEach((o) => (Array.isArray(o[2]) ? o[2] : [o[0]]).forEach((v) => ya.add(String(v))));
      items().forEach((x) => String(x.getAttribute('data-cfx-' + gr.k) || '').split('|').forEach((v) => { if (v && !ya.has(v) && !m.has(v)) m.set(v, [v, x.getAttribute('data-cfx-' + gr.k + '-t') || v]); }));
      (deDatos[gr.k] || []).forEach((v) => { if (!ya.has(v) && !m.has(v)) m.set(v, [v, v]); });
      return [...m.values()];
    };
    const deDatos = {};  // modo datos: valores 'auto' que trajo la lista (ctl.filtrar)
    const ini = () => { const i = cfg.inicial || {}; return { q: '', f: i.f || '', o: i.o || '', g: Object.assign({}, i.g || {}) }; };
    const e = Object.assign(ini(), leer(cfg.clave) || {});
    e.g = Object.assign({}, e.g);
    const conPanel = grupos.length || cfg.fecha || ordenes.length;
    let cargando = false, ultimo = null;
    const chips = (k, ops, val) => '<div class="cfx-fx-chips" role="group">' + ops.map(([v, t]) => '<button type="button" class="cfx-fx-chip no-ico" data-fx-k="' + esc(k) + '" data-fx-v="' + esc(v) + '" aria-pressed="' + (String(val || '') === String(v)) + '">' + esc(t) + '</button>').join('') + '</div>';
    const panel = () => grupos.map((gr) => { const ops = opciones(gr); return (Array.isArray(gr.op) ? ops.length : ops.length > 1) || e.g[gr.k] ? '<div class="cfx-fx-g"><span class="cfx-fx-gt">' + esc(gr.t || gr.k) + '</span>' + chips('g:' + gr.k, (gr.sinTodos ? [] : [['', gr.todos || 'Todos']]).concat(ops), e.g[gr.k]) + '</div>' : ''; }).join('') +
      (cfg.fecha ? '<div class="cfx-fx-g"><span class="cfx-fx-gt">Fecha</span>' + chips('f', fechas, e.f) + '</div>' : '') +
      (ordenes.length ? '<div class="cfx-fx-g"><span class="cfx-fx-gt">Orden</span>' + chips('o', ordenes, e.o) + '</div>' : '');
    nodo.classList.add('cfx-fx');
    const pintar = () => {
      const abierto = !!abiertos[cfg.clave || ''] && !!cfg.clave;
      nodo.innerHTML = '<div class="cfx-fx-fila">' +
        (cfg.buscar !== false ? '<label class="cfx-fx-caja">' + SVG.lupa + '<input class="cfx-fx-q cfx-nativo" type="search" data-sin-voz data-tipo="no" enterkeyhint="search" autocomplete="off" maxlength="80" placeholder="' + esc(cfg.buscar) + '" aria-label="' + esc(cfg.buscar) + '" value="' + esc(e.q) + '">' +
          '<button type="button" class="cfx-fx-x no-ico" aria-label="Borrar búsqueda"' + (e.q ? '' : ' hidden') + '>' + SVG.x + '</button></label>' : '<span style="flex:1"></span>') +
        (conPanel ? '<button type="button" class="cfx-fx-btn no-ico" aria-expanded="' + abierto + '">' + SVG.filtro + 'Filtros<span class="cfx-fx-n" hidden></span></button>' : '') + '</div>' +
        (conPanel ? '<div class="cfx-fx-pan"' + (abierto ? '' : ' hidden') + '>' + panel() + '</div>' : '') +
        '<div class="cfx-fx-pie" aria-live="polite"><span class="cfx-fx-cuenta"></span><button type="button" class="cfx-fx-lim no-ico" hidden>Limpiar filtros</button></div>';
    };
    // Cuántos filtros distintos de lo inicial (lo inicial no cuenta como "filtro puesto").
    const activos = () => { const i = ini(); let n = (e.f !== i.f ? 1 : 0) + (e.o !== i.o ? 1 : 0); new Set(Object.keys(e.g).concat(Object.keys(i.g))).forEach((k) => { if ((e.g[k] || '') !== (i.g[k] || '')) n++; }); return n; };
    const algo = () => !!(e.q || e.f || e.o || Object.values(e.g).some(Boolean));
    let vacio = null;
    const filtrarPantalla = () => {
      const L = items(); if (!L.length && !cfg.en) return { ver: 0, tot: 0 };
      const pal = norm(e.q) ? norm(e.q).split(' ') : [];
      let ver = 0;
      L.forEach((x, i) => {
        if (x.dataset.cfxFxI == null) x.dataset.cfxFxI = i;
        let ok = true;
        if (pal.length) { const t = norm(x.textContent + ' ' + (x.getAttribute('data-cfx-buscar') || '')); ok = pal.every((p) => t.includes(p)); }
        for (const k in e.g) if (ok && e.g[k] && !calza(grupos, k, e.g[k], x.getAttribute('data-cfx-' + k))) ok = false;
        if (ok && e.f) ok = enFecha(ms(x.getAttribute('data-cfx-fecha')), e.f);
        x.classList.toggle('cfx-fx-no', !ok); if (ok) ver++;
      });
      // Orden: se reacomodan dentro de su mismo padre (la primera opción = como vinieron).
      const pad = L.length && L[0].parentNode;
      if (pad && L.every((x) => x.parentNode === pad)) {
        const f = (x) => ms(x.getAttribute('data-cfx-fecha')) || 0, n = (x) => norm(x.getAttribute('data-cfx-nombre') || x.textContent);
        const oe = ordenes.find((x) => x[0] === e.o && !['', 'antiguo', 'az'].includes(x[0]));
        const s = L.slice().sort((a, b) => e.o === 'az' ? n(a).localeCompare(n(b), 'es')
          : oe ? (oe[2] === 'asc' ? 1 : -1) * (numero(a.getAttribute('data-cfx-' + oe[0])) - numero(b.getAttribute('data-cfx-' + oe[0]))) || a.dataset.cfxFxI - b.dataset.cfxFxI
          : e.o === 'antiguo' && L.some((x) => x.hasAttribute('data-cfx-fecha')) ? f(a) - f(b) : a.dataset.cfxFxI - b.dataset.cfxFxI);
        const ancla = L[L.length - 1].nextSibling;
        s.forEach((x) => pad.insertBefore(x, ancla));
      }
      if (cfg.en) {
        if (!vacio || !vacio.isConnected) { vacio = d.createElement('p'); vacio.className = 'cfx-fx-vacio'; }
        vacio.textContent = cfg.vacio;
        if (L.length && !ver) { (pad || cfg.en).insertBefore(vacio, L[L.length - 1].nextSibling); vacio.hidden = false; } else vacio.remove();
      }
      return { ver, tot: L.length };
    };
    // Contador, botón Limpiar y barra escondida si la lista es corta (min).
    const pie = (r) => {
      const n = activos(), b = nodo.querySelector('.cfx-fx-n'), lim = nodo.querySelector('.cfx-fx-lim'), c = nodo.querySelector('.cfx-fx-cuenta'), x = nodo.querySelector('.cfx-fx-x');
      if (b) { b.hidden = !n; b.textContent = n; }
      if (lim) lim.hidden = !(n || e.q);
      if (x) x.hidden = !e.q;
      if (c) c.textContent = cargando ? 'Cargando…' : r && r.tot && (n || e.q || algo()) ? (r.ver === 1 ? '1 de ' + r.tot : r.ver + ' de ' + r.tot) : '';
      const p = nodo.querySelector('.cfx-fx-pie'); if (p) p.hidden = !(c && c.textContent) && !(n || e.q);
      if (cfg.min && r) nodo.hidden = r.tot < cfg.min && !algo() && !cargando;
    };
    const ctl = {
      estado: e,
      aplicar() {
        guardar(cfg.clave, e);
        const r = cfg.en ? filtrarPantalla() : null;
        pie(r || ultimo);
        if (cfg.alCambiar) try { cfg.alCambiar(e, ctl); } catch (er) { console.error(er); }
        return r;
      },
      // Modo datos: filtra y ordena con los grupos de la barra y pone el contador "N de M".
      filtrar(lista, acc) {
        acc = acc || {};
        // Opciones 'auto' desde los datos: si aparecen nuevas, se vuelve a dibujar el panel (sin volver a avisar a la app).
        let nuevas = false;
        grupos.filter((gr) => gr.auto || !Array.isArray(gr.op)).forEach((gr) => {
          const set = new Set(); (lista || []).forEach((x) => { const v = acc[gr.k] ? acc[gr.k](x) : (x || {})[gr.k]; (Array.isArray(v) ? v : [v]).forEach((y) => { if (y != null && y !== '' && y !== false) set.add(String(y)); }); });
          const L = [...set].sort((a, b) => a.localeCompare(b, 'es'));
          if (L.join('\n') !== (deDatos[gr.k] || []).join('\n')) { deDatos[gr.k] = L; nuevas = true; }
        });
        if (nuevas) { const pn = nodo.querySelector('.cfx-fx-pan'); if (pn) pn.innerHTML = panel(); }
        const r = aplicar(lista, e, Object.assign({ grupos, ordenes }, acc));
        ultimo = { ver: r.length, tot: (lista || []).length }; pie(ultimo);
        return r;
      },
      limpiar() { const i = ini(); e.q = i.q; e.f = i.f; e.o = i.o; e.g = i.g; ctl.estado = e; pintar(); elegir(null, null); },
      contar: () => activos() + (e.q ? 1 : 0),
      // Si la lista se volvió a dibujar (mismo contenedor), recalcula opciones 'auto' y vuelve a filtrar (sin tocar el campo de texto).
      refrescar() { const p = nodo.querySelector('.cfx-fx-pan'); if (p) p.innerHTML = panel(); else pintar(); return ctl.aplicar(); }
    };
    // Aviso a la app (puede traer más datos) y vuelve a filtrar.
    function elegir(k, v) {
      let r = null;
      if (cfg.alElegir) try { r = cfg.alElegir(k, v, e); } catch (er) { console.error(er); }
      if (r && typeof r.then === 'function') {
        cargando = true; ctl.aplicar();
        r.catch((er) => console.error(er)).then(() => { cargando = false; if (nodo.isConnected) ctl.refrescar(); });
      } else ctl.aplicar();
    }
    pintar();
    let t = null;
    nodo.addEventListener('input', (ev) => { if (!ev.target.classList.contains('cfx-fx-q')) return; e.q = ev.target.value; clearTimeout(t); t = setTimeout(ctl.aplicar, 120); });
    nodo.addEventListener('keydown', (ev) => { if (ev.target.classList.contains('cfx-fx-q') && ev.key === 'Escape' && e.q) { ev.preventDefault(); ev.stopPropagation(); ev.target.value = ''; e.q = ''; ctl.aplicar(); } });
    nodo.addEventListener('click', (ev) => {
      const b = ev.target.closest('button'); if (!b || !nodo.contains(b)) return;
      ev.stopPropagation();
      if (b.classList.contains('cfx-fx-btn')) { const p = nodo.querySelector('.cfx-fx-pan'); p.hidden = !p.hidden; b.setAttribute('aria-expanded', !p.hidden); abiertos[cfg.clave || ''] = !p.hidden; return; }
      if (b.classList.contains('cfx-fx-x')) { const i = nodo.querySelector('.cfx-fx-q'); i.value = ''; e.q = ''; ctl.aplicar(); i.focus(); return; }
      if (b.classList.contains('cfx-fx-lim')) { ctl.limpiar(); return; }
      const k = b.dataset.fxK; if (k == null) return;
      const v = b.dataset.fxV;
      if (k === 'f') e.f = v; else if (k === 'o') e.o = v; else if (k.startsWith('g:')) { if (v) e.g[k.slice(2)] = v; else delete e.g[k.slice(2)]; }
      b.parentNode.querySelectorAll('.cfx-fx-chip').forEach((c) => c.setAttribute('aria-pressed', c === b));
      elegir(k.startsWith('g:') ? k.slice(2) : k, v);
    });
    ctl.aplicar();
    return ctl;
  }
  window.CFX_FILTRO = { montar, aplicar, norm };
})();
