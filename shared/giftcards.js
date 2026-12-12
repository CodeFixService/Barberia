/* CodeFix · Núcleo · 🎁 Gift cards (G205 d · módulo 'giftcards'; une Despega G96 + Barbería G53; SQL: sql/giftcards.sql).
   Pantalla: CFX_GIFTCARDS.panel(zona, { rpc: (f, a) => datos, probar?: (k) => abre el módulo, dueno?: bool }).
   - Dueño: resumen (vendido este mes · saldo por canjear), 🛒 vender con la venta universal (CFX_VENTA.montar, REGLA G194),
     sus últimas tarjetas (anular) y canjear un código.
   - Equipo (dueno: false): solo canjear un código.
   Usa las funciones del núcleo (cfx_giftcard_*). Sin dependencias fuera de ui.js (si falta CFX_VENTA, formulario simple). */
(function () {
  'use strict';
  if (window.CFX_GIFTCARDS && !window.CFX_GIFTCARDS.cargador) return;
  const CSS = '.cfx-gc{display:grid;gap:10px;min-width:0;max-width:760px;margin:0 auto}.cfx-gc h3{margin:4px 0;font-size:16px}.cfx-gc p{margin:2px 0}' +
    '.cfx-gc-c{border:1px solid var(--cfx-borde,#d4d4d8);border-radius:var(--cfx-radio,14px);padding:12px;display:grid;gap:8px;min-width:0}' +
    '.cfx-gc-k{display:grid;grid-template-columns:1fr 1fr;gap:8px}.cfx-gc-k div{border:1px solid var(--cfx-borde,#d4d4d8);border-radius:12px;padding:8px 10px;min-width:0}' +
    '.cfx-gc-k b{display:block;font-size:18px;font-variant-numeric:tabular-nums}.cfx-gc-sut{color:var(--cfx-texto-2,#71717a);font-size:13px}' +
    '.cfx-gc input{width:100%;box-sizing:border-box;min-height:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d4d4d8);background:var(--cfx-campo,transparent);color:inherit;font:inherit;padding:8px 10px}' +
    '.cfx-gc-bt{display:flex;align-items:center;justify-content:center;min-height:44px;min-width:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d4d4d8);background:var(--cfx-campo,transparent);color:inherit;font:inherit;font-weight:600;cursor:pointer;padding:6px 12px;box-sizing:border-box}' +
    '.cfx-gc-bt.pri{width:100%;border:0;background:var(--brand,var(--marca,#059669));color:#fff;font-weight:800}.cfx-gc-bt:disabled{opacity:.5}' +
    '.cfx-gc-dos{display:grid;grid-template-columns:1fr 1fr;gap:8px}.cfx-gc-l{display:grid;gap:6px}' +
    '.cfx-gc-f{display:flex;align-items:center;gap:8px;border:1px solid var(--cfx-borde,#d4d4d8);border-radius:12px;padding:8px 10px;min-width:0}' +
    '.cfx-gc-f>div{flex:1;min-width:0}.cfx-gc-f b{font-family:ui-monospace,monospace;letter-spacing:.5px;overflow-wrap:anywhere}.cfx-gc-f .off{opacity:.55}' +
    '.cfx-gc-cod{font-family:ui-monospace,monospace;font-size:22px;font-weight:800;letter-spacing:1px;text-align:center;overflow-wrap:anywhere}';
  function estilo() { if (!document.getElementById('cfx-gc-css')) { const s = document.createElement('style'); s.id = 'cfx-gc-css'; s.textContent = CSS; document.head.appendChild(s); } }
  function h(tag, at, ...hijos) {
    const e = document.createElement(tag);
    Object.entries(at || {}).forEach(([k, v]) => { if (v == null || v === false) return; if (k.startsWith('on')) e.addEventListener(k.slice(2), v); else if (k === 'class') e.className = v; else e.setAttribute(k, v === true ? '' : v); });
    hijos.flat().forEach((x) => { if (x != null && x !== false) e.append(x.nodeType ? x : String(x)); });
    return e;
  }
  const plata = (n) => '$' + Math.round(+n || 0).toLocaleString('es-CL');
  const fecha = (d) => { const p = String(d || '').slice(0, 10).split('-'); return p.length === 3 ? p[2] + '/' + p[1] + '/' + p[0] : ''; };
  const aviso = (t) => (window.CFX_AVISO ? window.CFX_AVISO(t) : window.CFX_DIALOGO ? window.CFX_DIALOGO.avisar(t) : alert(t));
  const confirmar = (t) => (window.CFX_DIALOGO && window.CFX_DIALOGO.confirmar ? window.CFX_DIALOGO.confirmar(t) : Promise.resolve(confirm(t)));
  const MONTOS = [10000, 20000, 30000, 50000];

  // 🎁 Canjear un código (dueño y equipo).
  function canje(o) {
    const cod = h('input', { maxlength: '20', placeholder: 'Código (GC…)', autocomplete: 'off', autocapitalize: 'characters', 'aria-label': 'Código de la gift card' });
    const mon = h('input', { inputmode: 'numeric', placeholder: 'Monto a descontar', 'aria-label': 'Monto a descontar' });
    const res = h('p', { class: 'cfx-gc-sut', 'aria-live': 'polite' });
    const muestra = (g) => { res.textContent = g.codigo + ' · saldo ' + plata(g.saldo) + ' · vence ' + fecha(g.vence) + (g.anulada ? ' · ANULADA' : !g.vigente ? ' · no vigente' : ''); };
    const ver = h('button', { type: 'button', class: 'cfx-gc-bt', onclick: async () => { try { muestra(await o.rpc('cfx_giftcard_buscar', { p_codigo: cod.value })); } catch (e) { res.textContent = '⚠️ ' + (e.message || e); } } }, 'Ver saldo');
    const usar = h('button', { type: 'button', class: 'cfx-gc-bt pri', onclick: async () => {
      usar.disabled = true;
      try { const g = await o.rpc('cfx_giftcard_canjear', { p_codigo: cod.value, p_monto: Math.round(+String(mon.value).replace(/\D/g, '') || 0) }); muestra(g); mon.value = ''; aviso('✅ Descontado. Le queda ' + plata(g.saldo)); if (o.alCanjear) o.alCanjear(g); }
      catch (e) { aviso('⚠️ ' + (e.message || e)); } finally { usar.disabled = false; } } }, 'Canjear');
    return h('div', { class: 'cfx-gc-c' }, h('h3', null, '🎁 Canjear una gift card'), cod, mon, h('div', { class: 'cfx-gc-dos' }, ver, usar), res);
  }

  // 🛒 Vender: la venta universal (CFX_VENTA) con montos sugeridos; cada línea × cantidad = una tarjeta.
  function venta(z, o, listo) {
    const caja = h('div');
    const para = h('input', { maxlength: '60', placeholder: 'Para (opcional)', 'aria-label': 'Para' });
    const de = h('input', { maxlength: '60', placeholder: 'De (opcional)', 'aria-label': 'De' });
    const nuevas = h('div', { class: 'cfx-gc-l' });
    z.append(h('div', { class: 'cfx-gc-c' }, h('h3', null, '🛒 Vender una gift card'), h('p', { class: 'cfx-gc-sut' }, 'Elige un monto (o "Otro") y cobra. Cada una trae su código y vale 1 año.'),
      h('div', { class: 'cfx-gc-dos' }, para, de), caja, nuevas));
    const crear = async (monto, medio) => o.rpc('cfx_giftcard_crear', { p_monto: monto, p_para: para.value, p_de: de.value, p_medio: medio });
    const mostrar = (gs) => { nuevas.replaceChildren(...gs.map((g) => h('div', { class: 'cfx-gc-c' }, h('small', { class: 'cfx-gc-sut' }, 'Nueva gift card · ' + plata(g.monto) + (g.para ? ' · para ' + g.para : '')),
      h('div', { class: 'cfx-gc-cod' }, g.codigo), h('small', { class: 'cfx-gc-sut' }, 'Vence el ' + fecha(g.vence))))); para.value = ''; de.value = ''; listo(); };
    if (window.CFX_VENTA && window.CFX_VENTA.montar) {
      window.CFX_VENTA.montar(caja, { titulo: 'Montos', ico: 'regalo', buscar: 'Buscar monto…', boton: 'Vender gift card', flotante: false, calcId: 'giftcards',
        items: MONTOS.map((m) => ({ id: 'gc' + m, t: 'Gift card ' + plata(m), cat: '🎁 Gift cards', precio: m })),
        cobrar: async (v) => {
          const hechas = [];
          for (const it of v.items) for (let i = 0; i < it.cant; i++) {
            try { hechas.push(await crear(Math.round(it.precio), v.medio)); }
            catch (e) { if (hechas.length) mostrar(hechas); throw new Error((e.message || e) + (hechas.length ? ' · ' + hechas.length + ' ya quedaron creadas.' : '')); }
          }
          return hechas;
        },
        alCobrar: (v, hechas) => { mostrar(hechas || []); aviso('🎁 ' + (hechas || []).length + ' gift card' + ((hechas || []).length === 1 ? '' : 's') + ' · ' + plata(v.total)); } });
      return;
    }
    const mon = h('input', { inputmode: 'numeric', placeholder: 'Monto (mín. $1.000)', 'aria-label': 'Monto' });
    const bt = h('button', { type: 'button', class: 'cfx-gc-bt pri', onclick: async () => {
      bt.disabled = true; try { mostrar([await crear(Math.round(+String(mon.value).replace(/\D/g, '') || 0), 'efectivo')]); mon.value = ''; } catch (e) { aviso('⚠️ ' + (e.message || e)); } finally { bt.disabled = false; } } }, 'Crear gift card');
    caja.append(mon, bt);
  }

  async function panel(z, o) {
    o = Object.assign({ dueno: true }, o || {});
    estilo();
    if (!o.dueno) { z.replaceChildren(h('div', { class: 'cfx-gc' }, canje(o))); return; }
    z.replaceChildren(h('p', { class: 'cfx-gc-sut' }, 'Cargando…'));
    let d;
    try { d = await o.rpc('cfx_giftcard_lista', {}); } catch (e) { z.replaceChildren(h('p', { class: 'cfx-gc-sut' }, '⚠️ ' + (e.message || e))); return; }
    const R = h('div', { class: 'cfx-gc' });
    if (!d.activo) {
      R.append(h('div', { class: 'cfx-gc-c' }, h('h3', null, '🎁 Gift cards'), h('p', null, 'Vende tarjetas de regalo con código: se pagan hoy y se canjean después. Activa el módulo para venderlas y canjearlas.'),
        typeof o.probar === 'function' ? h('button', { type: 'button', class: 'cfx-gc-bt pri', onclick: () => o.probar('giftcards') }, '🧩 Ver el módulo') : null));
    } else {
      R.append(h('div', { class: 'cfx-gc-k' }, h('div', null, h('small', { class: 'cfx-gc-sut' }, 'Vendido este mes'), h('b', null, plata(d.vendido_mes))),
        h('div', null, h('small', { class: 'cfx-gc-sut' }, 'Saldo por canjear'), h('b', null, plata(d.saldo)))));
      venta(R, o, () => panel(z, o));
      R.append(canje(Object.assign({}, o, { alCanjear: () => panel(z, o) })));
    }
    const lista = h('div', { class: 'cfx-gc-l' });
    (d.lista || []).forEach((g) => {
      const an = !g.anulada && g.vigente ? h('button', { type: 'button', class: 'cfx-gc-bt', 'aria-label': 'Anular ' + g.codigo, onclick: async () => {
        if (!(await confirmar('¿Anular la gift card ' + g.codigo + '? Ya no se podrá usar.'))) return;
        try { await o.rpc('cfx_giftcard_anular', { p_id: g.id }); panel(z, o); } catch (e) { aviso('⚠️ ' + (e.message || e)); } } }, 'Anular') : null;
      lista.append(h('div', { class: 'cfx-gc-f' }, h('div', { class: g.vigente ? '' : 'off' }, h('b', null, g.codigo),
        h('div', { class: 'cfx-gc-sut' }, plata(g.saldo) + ' de ' + plata(g.monto) + (g.para ? ' · para ' + g.para : '') + ' · ' + (g.anulada ? 'anulada' : g.vigente ? 'vence ' + fecha(g.vence) : g.saldo > 0 ? 'vencida' : 'usada'))), an));
    });
    R.append(h('div', { class: 'cfx-gc-c' }, h('h3', null, 'Tus gift cards'), (d.lista || []).length ? lista : h('p', { class: 'cfx-gc-sut' }, 'Aún no vendes gift cards.')));
    z.replaceChildren(R);
  }

  window.CFX_GIFTCARDS = { panel };
})();
