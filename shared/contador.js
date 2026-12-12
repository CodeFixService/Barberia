/* CodeFix · Núcleo · 🧮 Link para el contador (G205 a · módulo 'contador'; motor de Billetera G94; SQL: sql/contador.sql).
   1) Página pública …/contador/?t=<token> (sin cuenta, solo lectura): si existe <main id="contador">, se pinta sola.
      Ventas, gastos y cobros del mes (‹ ›) + planilla CSV. Habla con la base con window.LC.rpc (Billetera) o crea su propio
      cliente con la config pública de la app (LC_CONFIG / CFX_CONFIG / BARB_CONFIG / BT_CONFIG / EST_CONFIG).
   2) Pantalla del dueño: CFX_CONTADOR.panel(zona, { rpc: (f, a) => datos, base?: 'https://…/contador/', probar?: (k) => abre el módulo }) → crear, copiar, mandar y apagar el link.
   Los datos los da el gancho cfx_contador_app(negocio, mes) de cada app. */
(function () {
  'use strict';
  const plata = (n) => (n < 0 ? '−' : '') + '$' + Math.abs(Math.round(Number(n) || 0)).toLocaleString('es-CL');
  const CSS = '.cfx-ct{display:grid;gap:12px;min-width:0;max-width:640px;margin:0 auto}.cfx-ct h1{margin:0;font-size:22px}.cfx-ct h2{margin:0 0 6px;font-size:17px}.cfx-ct p{margin:2px 0}' +
    '.cfx-ct-c{border:1px solid var(--cfx-borde,#d4d4d8);border-radius:var(--cfx-radio,14px);padding:12px;background:var(--cfx-tarjeta,transparent);display:grid;gap:6px;min-width:0}' +
    '.cfx-ct-sut{color:var(--cfx-texto-2,#71717a);font-size:13px}.cfx-ct-l{display:flex;justify-content:space-between;gap:8px;align-items:baseline}.cfx-ct-l>span{min-width:0}.cfx-ct-l>b{white-space:nowrap}' +
    '.cfx-ct-mes{display:flex;justify-content:space-between;align-items:center;gap:8px}.cfx-ct-mes strong{text-transform:capitalize;text-align:center}' +
    '.cfx-ct-big{font-size:30px;font-weight:800;text-align:center}.cfx-ct-ok{color:var(--cfx-ok,#059669)}.cfx-ct-mal{color:var(--cfx-mal,#dc2626)}' +
    '.cfx-ct-bt{min-height:44px;min-width:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d4d4d8);background:var(--cfx-campo,transparent);color:inherit;font:inherit;font-weight:600;cursor:pointer;padding:6px 12px}' +
    '.cfx-ct-bt.pri{width:100%;border:0;background:var(--brand,var(--marca,#059669));color:#fff;font-weight:800}.cfx-ct-bt:disabled{opacity:.5}' +
    '.cfx-ct-link{word-break:break-all;font-family:ui-monospace,monospace;font-size:13px;padding:8px;border-radius:10px;background:var(--cfx-campo,rgba(127,127,127,.12))}' +
    '.cfx-ct-dos{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:8px}';
  function estilo() { if (!document.getElementById('cfx-ct-css')) { const s = document.createElement('style'); s.id = 'cfx-ct-css'; s.textContent = CSS; document.head.appendChild(s); } }
  function h(tag, at, ...hijos) {
    const e = document.createElement(tag);
    Object.entries(at || {}).forEach(([k, v]) => { if (v == null || v === false) return; if (k.startsWith('on')) e.addEventListener(k.slice(2), v); else if (k === 'class') e.className = v; else e.setAttribute(k, v === true ? '' : v); });
    hijos.flat().forEach((x) => { if (x != null && x !== false) e.append(x.nodeType ? x : String(x)); });
    return e;
  }
  const mesDe = (d) => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0');
  const nombreMes = (m) => new Date(m + '-15T12:00:00').toLocaleDateString('es-CL', { month: 'long', year: 'numeric' });

  // RPC pública: la de la app si existe (Billetera: LC.rpc), si no un cliente anónimo con la config pública.
  let cli = null;
  function rpcPublica(f, a) {
    if (window.LC && typeof window.LC.rpc === 'function') return window.LC.rpc(f, a);
    if (!cli) {
      const c = ['LC_CONFIG', 'CFX_CONFIG', 'BARB_CONFIG', 'BT_CONFIG', 'EST_CONFIG'].map((k) => window[k]).find((x) => x && x.SUPABASE_URL);
      if (!c || !window.supabase) return Promise.reject(new Error('No se pudo conectar'));
      cli = window.supabase.createClient(c.SUPABASE_URL, c.SUPABASE_ANON_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
    }
    return cli.rpc(f, a).then(({ data, error }) => { if (error) throw error; return data; });
  }
  const msj = (e) => { const x = window.LC && window.LC.traducir ? window.LC.traducir(e) : e; return (x && x.message) || 'Link no válido'; };

  function csv(D) {
    const c = (s) => '"' + String(s == null ? '' : s).replace(/"/g, '""') + '"';
    const txt = 'fecha,tipo,categoria,descripcion,medio,monto\n' + D.filas.map((f) => [f.fecha, f.tipo, f.categoria, f.descripcion, f.medio, f.monto].map(c).join(',')).join('\n');
    const u = URL.createObjectURL(new Blob(['﻿' + txt], { type: 'text/csv;charset=utf-8' })), a = document.createElement('a');
    a.href = u; a.download = 'caja-' + D.mes + '.csv'; a.click(); setTimeout(() => URL.revokeObjectURL(u), 3000);
  }

  // 1) Página pública del contador
  function pagina(z, t) {
    estilo();
    const mesHoy = mesDe(new Date());
    let mes = mesHoy;
    const mover = (k) => { const d = new Date(mes + '-15T12:00:00'); d.setMonth(d.getMonth() + k); mes = mesDe(d); cargar(); };
    async function cargar() {
      let D;
      try { D = await rpcPublica('cfx_contador_ver', { p_token: t, p_mes: mes }); }
      catch (e) { z.replaceChildren(h('div', { class: 'vacio cfx-ct' }, '🔒 ' + msj(e))); return; }
      const caja = D.caja || [], ing = caja.filter((x) => x.tipo === 'ingreso'), gas = caja.filter((x) => x.tipo === 'gasto');
      const tI = ing.reduce((a, x) => a + +x.total, 0), tG = gas.reduce((a, x) => a + +x.total, 0), filas = D.filas || [];
      const lista = (L) => L.length ? L.map((x) => h('div', { class: 'cfx-ct-l' }, h('span', null, h('div', null, x.categoria), h('div', { class: 'cfx-ct-sut' }, x.n + (+x.n === 1 ? ' registro' : ' registros'))), h('b', null, plata(x.total)))) : h('p', { class: 'cfx-ct-sut' }, 'Sin registros');
      z.replaceChildren(h('div', { class: 'cfx-ct' },
        h('div', null, h('h1', null, '🧮 ' + (D.negocio || 'Caja del mes')), h('p', { class: 'cfx-ct-sut' }, 'Caja del mes · solo lectura')),
        h('div', { class: 'cfx-ct-mes' }, h('button', { class: 'cfx-ct-bt', type: 'button', id: 'mesAnt', 'aria-label': 'Mes anterior', onclick: () => mover(-1) }, '‹'),
          h('strong', { id: 'mesTxt' }, nombreMes(D.mes)),
          h('button', { class: 'cfx-ct-bt', type: 'button', id: 'mesSig', 'aria-label': 'Mes siguiente', disabled: mes >= mesHoy, onclick: () => mover(1) }, '›')),
        D.sin_datos ? h('p', { class: 'cfx-ct-c' }, 'Esta app aún no tiene datos para el contador.') : null,
        h('div', { class: 'cfx-ct-c' }, h('div', { class: 'cfx-ct-sut', style: 'text-align:center' }, 'Balance (ingresos − gastos)'),
          h('div', { class: 'cfx-ct-big ' + (tI - tG >= 0 ? 'cfx-ct-ok' : 'cfx-ct-mal'), id: 'balance' }, plata(tI - tG)),
          h('div', { class: 'cfx-ct-sut', style: 'text-align:center' }, 'Ingresos ' + plata(tI) + ' · Gastos ' + plata(tG))),
        h('div', { class: 'cfx-ct-c' }, h('h2', null, '💰 Ingresos'), lista(ing)),
        h('div', { class: 'cfx-ct-c' }, h('h2', null, '💸 Gastos'), lista(gas)),
        (D.cobros || []).length ? h('div', { class: 'cfx-ct-c', id: 'cobros' }, h('h2', null, '📒 Cobros'), D.cobros.map((x) => h('div', { class: 'cfx-ct-l' }, h('span', null, x.t), h('b', null, plata(x.v))))) : null,
        h('button', { class: 'cfx-ct-bt pri', type: 'button', id: 'bajarCsv', onclick: () => csv(D), disabled: !filas.length }, '⬇️ Planilla para Excel (' + filas.length + ')')));
    }
    cargar();
  }

  // 2) Pantalla del dueño
  async function panel(zona, o) {
    estilo();
    o = o || {};
    const rpc = o.rpc || rpcPublica;
    const base = o.base || location.href.replace(/[?#].*$/, '').replace(/\/(app|admin)\/.*$|\/[^/]*$/, '/') + 'contador/';
    const aviso = (t) => (window.CFX_AVISO ? window.CFX_AVISO(t) : window.CFX_DIALOGO ? window.CFX_DIALOGO.avisar(t) : alert(t));
    const caja = h('div', { class: 'cfx-ct' });
    zona.replaceChildren(caja);
    const pint = (E) => {
      const link = E.token ? base + '?t=' + E.token : '';
      caja.replaceChildren(
        h('h2', null, '🧮 Link para el contador'),
        h('p', { class: 'cfx-ct-sut' }, 'Tu contador ve ventas, gastos y cobros de cada mes, y baja la planilla. No ve nombres de clientes.'),
        !E.dueno ? h('p', { class: 'cfx-ct-c' }, 'Solo el dueño puede crear el link.')
          : E.activo === false ? h('div', { class: 'cfx-ct-c' }, h('p', null, '🧩 Activa el módulo 🧮 Link para el contador para crear el link.'),
            o.probar ? h('button', { class: 'cfx-ct-bt pri', type: 'button', id: 'ctProbar', onclick: () => o.probar('contador') }, '🧩 Ver el módulo') : null)
          : link ? h('div', { class: 'cfx-ct-c' }, h('div', { class: 'cfx-ct-link', id: 'ctLink' }, link),
            h('div', { class: 'cfx-ct-dos' },
              h('button', { class: 'cfx-ct-bt', type: 'button', id: 'ctCopiar', onclick: async () => { try { await navigator.clipboard.writeText(link); aviso('Link copiado'); } catch (e) { aviso(link); } } }, '📋 Copiar'),
              h('a', { class: 'cfx-ct-bt', id: 'ctWa', target: '_blank', rel: 'noopener', href: 'https://wa.me/?text=' + encodeURIComponent('Hola, este es el link de solo lectura con la caja de cada mes: ' + link), style: 'text-align:center;text-decoration:none' }, '📲 WhatsApp'),
              h('button', { class: 'cfx-ct-bt', type: 'button', id: 'ctOff', onclick: () => cambiar(false) }, '⛔ Desactivar')))
          : h('button', { class: 'cfx-ct-bt pri', type: 'button', id: 'ctOn', onclick: () => cambiar(true) }, '🔗 Crear link'));
    };
    async function cambiar(on) {
      try { const t = await rpc('cfx_contador_link', { p_on: on }); E.token = t || null; pint(E); }
      catch (e) { aviso(msj(e)); }
    }
    let E;
    try { E = await rpc('cfx_contador_estado', {}); } catch (e) { caja.replaceChildren(h('p', null, '⚠️ ' + msj(e))); return; }
    pint(E || {});
  }

  window.CFX_CONTADOR = { panel, pagina };
  const z = document.getElementById('contador'), t = new URLSearchParams(location.search).get('t');
  if (z && z.tagName === 'MAIN' && t != null) pagina(z, t);
  else if (z && z.tagName === 'MAIN' && /\/contador\/(index\.html)?$/.test(location.pathname)) pagina(z, '');
})();
