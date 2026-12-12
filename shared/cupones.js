/* CodeFix · Núcleo · 🏷️ Cupones del negocio (G205 e · módulo 'cupones'; SQL: sql/fidelidad.sql = cfx_desc_*).
   Pantalla del dueño: CFX_CUPONES.panel(zona, { rpc: (f, a) => datos, probar?: (k) => abre el módulo }) → crear, ver usos y borrar.
   El descuento lo aplica cada app (Despega en el pedido, Barbería en la reserva con reserva_cupon). Sin dependencias. */
(function () {
  'use strict';
  if (window.CFX_CUPONES && !window.CFX_CUPONES.cargador) return;
  const CSS = '.cfx-cu{display:grid;gap:10px;min-width:0;max-width:640px;margin:0 auto}.cfx-cu h2{margin:0;font-size:17px}.cfx-cu p{margin:2px 0}' +
    '.cfx-cu-sut{color:var(--cfx-texto-2,#71717a);font-size:13px}' +
    '.cfx-cu-c{border:1px solid var(--cfx-borde,#d4d4d8);border-radius:var(--cfx-radio,14px);padding:12px;display:grid;gap:8px;min-width:0}' +
    '.cfx-cu-f{display:grid;grid-template-columns:1fr 1fr;gap:8px}.cfx-cu-f>:first-child{grid-column:1/-1}' +
    '.cfx-cu input{width:100%;box-sizing:border-box;min-height:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d4d4d8);background:var(--cfx-campo,transparent);color:inherit;font:inherit;padding:8px 10px;min-width:0}' +
    '.cfx-cu-bt{display:flex;align-items:center;justify-content:center;min-height:44px;min-width:44px;border-radius:12px;border:1px solid var(--cfx-borde,#d4d4d8);background:var(--cfx-campo,transparent);color:inherit;font:inherit;font-weight:600;cursor:pointer;padding:6px 12px;box-sizing:border-box}' +
    '.cfx-cu-bt.pri{width:100%;border:0;background:var(--brand,var(--marca,#059669));color:#fff;font-weight:800}.cfx-cu-bt:disabled{opacity:.5}' +
    '.cfx-cu-l{list-style:none;margin:0;padding:0;display:grid;gap:6px}.cfx-cu-l li{display:flex;gap:8px;align-items:center;border:1px solid var(--cfx-borde,#d4d4d8);border-radius:12px;padding:8px 10px;min-width:0}' +
    '.cfx-cu-l li>div{flex:1;min-width:0;overflow-wrap:anywhere}.cfx-cu-l .venc{opacity:.6}';
  function estilo() { if (!document.getElementById('cfx-cu-css')) { const s = document.createElement('style'); s.id = 'cfx-cu-css'; s.textContent = CSS; document.head.appendChild(s); } }
  function h(tag, at, ...hijos) {
    const e = document.createElement(tag);
    Object.entries(at || {}).forEach(([k, v]) => { if (v == null || v === false) return; if (k.startsWith('on')) e.addEventListener(k.slice(2), v); else if (k === 'class') e.className = v; else e.setAttribute(k, v === true ? '' : v); });
    hijos.flat().forEach((x) => { if (x != null && x !== false) e.append(x.nodeType ? x : String(x)); });
    return e;
  }
  const aviso = (t) => (window.CFX_AVISO ? window.CFX_AVISO(t) : window.CFX_DIALOGO ? window.CFX_DIALOGO.avisar(t) : alert(t));
  const fecha = (d) => new Date(d + 'T12:00').toLocaleDateString('es');

  async function panel(zona, o) {
    estilo();
    o = o || {};
    if (typeof o.rpc !== 'function') throw new Error('Falta rpc');
    const caja = h('div', { class: 'cfx-cu' });
    zona.replaceChildren(caja);
    const cod = h('input', { id: 'cuCodigo', maxlength: '20', autocapitalize: 'characters', placeholder: 'Código (ej: VERANO10)', 'aria-label': 'Código' });
    const pct = h('input', { id: 'cuPct', type: 'number', inputmode: 'numeric', min: '1', max: '90', placeholder: '% descuento', 'aria-label': 'Porcentaje' });
    const hasta = h('input', { id: 'cuHasta', type: 'date', 'aria-label': 'Válido hasta (opcional)' });
    const bt = h('button', { class: 'cfx-cu-bt pri', type: 'button', id: 'cuGuardar' }, 'Guardar cupón');
    const lista = h('ul', { class: 'cfx-cu-l', id: 'cuLista' });
    async function cargar() {
      lista.replaceChildren(h('li', null, h('div', { class: 'cfx-cu-sut' }, 'Cargando…')));
      try {
        const l = (await o.rpc('cfx_desc_lista', {})) || [];
        const hoy = new Date().toISOString().slice(0, 10);
        lista.replaceChildren(...(l.length ? l.map((c) => h('li', { class: c.hasta && c.hasta < hoy ? 'venc' : null, 'data-cup': c.codigo },
          h('div', null, h('b', null, c.codigo), ' · −' + c.porcentaje + '%', h('div', { class: 'cfx-cu-sut' },
            (c.hasta ? (c.hasta < hoy ? 'Venció el ' : 'Hasta el ') + fecha(c.hasta) : 'Sin vencimiento') + ' · usado ' + (+c.usos || 0) + ' vez/veces')),
          h('button', { class: 'cfx-cu-bt', type: 'button', 'aria-label': 'Borrar ' + c.codigo, onclick: async (ev) => {
            if (!confirm('¿Borrar el cupón ' + c.codigo + '?')) return;
            ev.currentTarget.disabled = true;
            try { await o.rpc('cfx_desc_borrar', { p_id: c.id }); cargar(); } catch (e) { aviso((e && e.message) || 'No se pudo borrar'); }
          } }, '✕'))) : [h('li', null, h('div', { class: 'cfx-cu-sut' }, 'Aún no creas cupones'))]));
      } catch (e) {
        const m = (e && e.message) || 'No se pudo cargar';
        lista.replaceChildren(h('li', null, h('div', { class: 'cfx-cu-sut' }, '⚠️ ' + m)));
        if (/módulo|Pro/i.test(m) && o.probar) lista.append(h('li', null, h('button', { class: 'cfx-cu-bt pri', type: 'button', id: 'cuProbar', onclick: () => o.probar('cupones') }, '🧩 Ver el módulo')));
      }
    }
    bt.addEventListener('click', async () => {
      const c = cod.value.replace(/[^a-z0-9]/gi, ''), p = parseInt(pct.value, 10);
      if (c.length < 3 || c.length > 20) { cod.focus(); return aviso('🏷️ Escribe un código de 3 a 20 letras o números (ej: VERANO10)'); }
      if (!(p >= 1 && p <= 90)) { pct.focus(); return aviso('🏷️ El descuento va de 1 a 90 %'); }
      bt.disabled = true;
      try {
        await o.rpc('cfx_desc_guardar', { p_codigo: c, p_porcentaje: p, p_hasta: hasta.value || null });
        cod.value = ''; pct.value = ''; hasta.value = '';
        aviso('🏷️ Cupón guardado: compártelo con tus clientes'); cargar();
      } catch (e) { aviso((e && e.message) || 'No se pudo guardar'); }
      bt.disabled = false;
    });
    caja.replaceChildren(
      h('h2', null, '🏷️ Cupones'),
      h('p', { class: 'cfx-cu-sut' }, 'Crea un código de descuento y compártelo. El cliente lo escribe al comprar o reservar y se le rebaja el total.'),
      h('div', { class: 'cfx-cu-c' }, h('div', { class: 'cfx-cu-f' }, cod, pct, hasta), bt),
      lista);
    cargar();
  }

  window.CFX_CUPONES = { panel };
})();
