/* CodeFix · Núcleo · 💵 Caja: abrir y cerrar (G198 #20 · módulo 'cierre_caja' de Billetera, Despega, BiciTaller, Estaciona y Barbería; SQL: sql/caja.sql).
   🔓 Abrir caja (con cuánto efectivo partes) → vendes → 🔒 Cerrar caja (cuentas: cuadra, sobra o falta) → 🔓 abrir otra vez. Historial de cierres.
   Uso (lo carga ayuda.js la primera vez):
     CFX_CIERRE.montar(zona, { rpc: (f, a) => datos, efectivo?: (desde: Date, hasta: Date) => ({ ventas, abonos?, gastos?, otros?, otros_gastos? }),
                               verDia?: (dia 'AAAA-MM-DD') => href, alCambiar?: (estado) => {} })
   La base calcula el efectivo si la app tiene el gancho cfx_caja_efectivo_app; si no, lo da `efectivo` (Despega: ventas del teléfono) o se escribe a mano. */
(function () {
  'use strict';
  const IC = (e, n, c) => (window.CodeFixIconos ? window.CodeFixIconos.ic(n, c) : e);
  const esc = window.CFX_ESC || ((s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])));
  const D = () => window.CFX_DIALOGO || { avisar: async () => {}, confirmar: async () => false };
  const aviso = (t) => (window.CFX_AVISO ? window.CFX_AVISO(t) : D().avisar(t));
  const plata = (n) => (n < 0 ? '−' : '') + '$' + Math.abs(Math.round(Number(n) || 0)).toLocaleString('es-CL');
  const hora = (d) => d ? new Date(d).toLocaleTimeString('es-CL', { hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }) : '';
  const dia = (d) => d ? new Date(d).toLocaleDateString('es-CL', { weekday: 'short', day: 'numeric', month: 'short' }) : '';
  const cuando = (d) => { if (!d) return ''; const x = new Date(d), h = new Date(); return (x.toDateString() === h.toDateString() ? 'hoy' : dia(d)) + ' ' + hora(d); };
  const num = (v) => { const n = Math.round(Number(String(v == null ? '' : v).replace(/[^\d]/g, ''))); return Number.isFinite(n) ? n : 0; };
  const CSS = '.cfx-cj{display:grid;gap:10px;min-width:0}.cfx-cj p{margin:2px 0}.cfx-cj-c{border:1px solid var(--cfx-borde);border-radius:var(--cfx-radio,14px);padding:12px;display:grid;gap:8px;background:var(--cfx-tarjeta);min-width:0}' +
    '.cfx-cj-est{display:flex;gap:10px;align-items:center;flex-wrap:wrap}.cfx-cj-est b{font-size:17px}.cfx-cj-pt{width:12px;height:12px;border-radius:50%;flex:0 0 12px;background:var(--cfx-texto-2)}' +
    '.cfx-cj-pt.on{background:var(--cfx-ok);box-shadow:0 0 0 4px color-mix(in srgb,var(--cfx-ok) 25%,transparent)}.cfx-cj-l{display:flex;justify-content:space-between;gap:8px;align-items:baseline}' +
    '.cfx-cj-l>span{min-width:0;overflow-wrap:normal;word-break:normal}.cfx-cj-l>b{white-space:nowrap}.cfx-cj-tot{border-top:1px solid var(--cfx-borde);padding-top:8px;font-size:16px}' +
    '.cfx-cj label{font-weight:600;font-size:14px;display:block;margin-bottom:4px}.cfx-cj input{width:100%;box-sizing:border-box;min-height:44px;font-size:16px}' +
    '.cfx-cj-bt{width:100%;min-height:48px;border-radius:12px;border:0;font:inherit;font-weight:800;cursor:pointer;background:var(--brand,var(--marca,#2563eb));color:#fff;padding:8px 12px;white-space:normal}' +
    '.cfx-cj-bt.alt{background:var(--cfx-campo);color:var(--cfx-texto);border:1px solid var(--cfx-borde);font-weight:600;min-height:42px}.cfx-cj-bt:disabled{opacity:.6}' +
    '.cfx-cj-ok{color:var(--cfx-ok)}.cfx-cj-mal{color:var(--cfx-mal)}.cfx-cj-sut{color:var(--cfx-texto-2);font-size:13px}' +
    '.cfx-cj-dif{border-radius:10px;padding:8px 10px;font-weight:700;background:color-mix(in srgb,var(--cfx-ok) 14%,transparent)}.cfx-cj-dif.mal{background:color-mix(in srgb,var(--cfx-mal) 14%,transparent)}' +
    '.cfx-cj details summary{cursor:pointer;font-weight:600}.cfx-cj-h{display:flex;gap:8px;align-items:center;padding:8px 0;border-bottom:1px solid var(--cfx-borde);color:inherit;text-decoration:none}' +
    '.cfx-cj-h>div{flex:1 1 auto;min-width:0}.cfx-cj-tag{white-space:nowrap;font-weight:700;font-size:13px;padding:2px 8px;border-radius:99px;background:var(--cfx-campo)}' +
    '.cfx-cj-dos{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:8px}';
  function estilo() { if (!document.getElementById('cfx-cj-css')) { const s = document.createElement('style'); s.id = 'cfx-cj-css'; s.textContent = CSS; document.head.appendChild(s); } }
  const r1 = async (rpc, f, a) => { const r = await rpc(f, a); if (r && r.ok === false) throw new Error(r.error || 'No se pudo'); return r; };
  const calc = (i, t) => { if (window.CFX_CALC && CFX_CALC.boton) try { CFX_CALC.boton(i, { titulo: t }); } catch (e) { /* sin 🧮 */ } };
  const difTxt = (d) => d === 0 ? IC('✅ ', 'check', 'ok') + 'Cuadra perfecto' : (d > 0 ? IC('⬆️ ', 'subir') + 'Sobran ' : IC('⬇️ ', 'bajar') + 'Faltan ') + plata(Math.abs(d));
  const difPlano = (d) => d === 0 ? 'cuadra perfecto' : (d > 0 ? 'sobran ' : 'faltan ') + plata(Math.abs(d));
  const tag = (h) => '<span class="cfx-cj-tag ' + (h.diferencia === 0 ? 'cfx-cj-ok' : 'cfx-cj-mal') + '">' + (h.diferencia === 0 ? '✓ cuadró' : (h.diferencia > 0 ? '+' : '−') + plata(Math.abs(h.diferencia)).replace('−', '')) + '</span>';

  async function montar(z, o) {
    o = o || {}; estilo(); const rpc = o.rpc;
    z.classList.add('cfx-cj'); z.dataset.cfxCierre = '1';
    z.innerHTML = '<p class="cfx-cj-sut">Cargando…</p>';
    let e;
    try { e = await r1(rpc, 'cfx_caja_estado', {}); } catch (x) { z.innerHTML = '<p class="cfx-cj-mal">' + IC('⚠️ ', 'alerta', 'ambar') + esc(x.message || x) + '</p>'; return; }
    if (!e.puede) {  // módulo apagado o sin derecho: se dice y se ofrece (nunca en silencio)
      z.innerHTML = '<div class="cfx-cj-c" data-cj="modulo"><b>' + IC('🧩 ', 'apps') + 'Abrir y cerrar caja es un módulo</b>' +
        '<p class="cfx-cj-sut">Partes con tu efectivo, vendes y al cerrar cuentas: ves al tiro si cuadra, sobra o falta. Queda el historial de cada cierre.</p>' +
        '<button type="button" class="cfx-cj-bt" data-cj="ver">' + IC('🧩 ', 'apps') + 'Ver el módulo</button></div>';
      z.querySelector('[data-cj="ver"]').onclick = () => (window.CFX_MODULOS_TIENDA && CFX_MODULOS_TIENDA.probar ? CFX_MODULOS_TIENDA.probar('cierre_caja') : o.probar ? o.probar('cierre_caja') : aviso('Pídelo en 🛟 Soporte'));
      return;
    }
    const ab = e.abierta;
    // Efectivo de la caja abierta: la base (gancho) o la app (ventas del teléfono) o a mano.
    let mov = ab ? ab.mov : null, fuente = e.auto ? 'base' : (o.efectivo ? 'app' : 'mano');
    if (ab && fuente === 'app') {
      try { const m = await o.efectivo(new Date(ab.desde), new Date()) || {}; mov = { fuente: 'app', ventas: num(m.ventas), abonos: num(m.abonos), gastos: num(m.gastos), otros: num(m.otros), otros_gastos: num(m.otros_gastos) }; }
      catch (x) { fuente = 'mano'; }
    }
    if (ab && fuente === 'mano') mov = { fuente: 'mano', ventas: 0, abonos: 0, gastos: 0 };
    const hist = (e.historial || []).map((h) => {
      const lin = '<div><div><b>' + esc(dia(h.cerrada || h.dia)) + '</b>' + (h.legado ? '' : ' · ' + esc(hora(h.abierta)) + '–' + esc(hora(h.cerrada))) + '</div>' +
        '<div class="cfx-cj-sut">Contaste ' + plata(h.contado) + (h.retiro ? ' · ' + IC('💸 ', 'billete') + 'sacaste ' + plata(h.retiro) : '') + (h.nota ? ' · ' + esc(h.nota) : '') + '</div></div>' + tag(h);
      const href = o.verDia ? o.verDia(String(h.dia).slice(0, 10)) : '';
      return href ? '<a class="cfx-cj-h" href="' + esc(href) + '">' + lin + '</a>' : '<div class="cfx-cj-h">' + lin + '</div>';
    }).join('');
    const como = '<details data-cj="como"><summary>' + IC('❓ ', 'ayuda') + '¿Cómo funciona?</summary><div class="cfx-cj-sut">' +
      '<p>1. ' + IC('🔓 ', 'candado') + '<b>Abre la caja</b> con el efectivo que tienes para dar vuelto.</p>' +
      '<p>2. Vende como siempre: lo cobrado en efectivo se suma solo' + (fuente === 'mano' ? ' (aquí lo anotas al cerrar)' : '') + '.</p>' +
      '<p>3. ' + IC('🔒 ', 'candado') + '<b>Cierra la caja</b>: cuenta los billetes y ves al tiro si cuadra, sobra o falta.</p>' +
      '<p>4. Después puedes abrirla otra vez (otro turno u otro día). Si olvidaste abrirla, cuenta lo vendido desde el último cierre o desde las 00:00 de hoy.</p>' +
      '<p>' + IC('📲 ', 'celular') + 'Transferencia y tarjeta van a tu cuenta: se muestran aparte y no se cuentan. Cerrar caja no cambia tus ventas.</p></div></details>';
    const histHtml = hist ? '<details data-cj="hist"><summary>' + IC('📅 ', 'calendario') + 'Cierres anteriores (' + e.historial.length + ')</summary>' + hist + '</details>' : '';

    if (!ab) {  // ---------- 🔒 cerrada → 🔓 Abrir caja ----------
      const u = e.ultima, reciente = u && !u.legado && (Date.now() - new Date(u.cerrada)) < 864e5;
      z.innerHTML = '<div class="cfx-cj-c" data-cj="cerrada"><div class="cfx-cj-est"><span class="cfx-cj-pt"></span><b>Caja cerrada</b></div>' +
        (u ? '<p class="cfx-cj-sut" data-cj="ultima">Último cierre: ' + esc(cuando(u.cerrada)) + ' · ' + difTxt(u.diferencia) + '</p>' : '<p class="cfx-cj-sut">Ábrela al empezar a vender.</p>') +
        '<div><label for="cjIni">' + IC('💵 ', 'billete') + 'Efectivo con que partes</label><input id="cjIni" type="number" inputmode="numeric" min="0" value="' + (e.sugerido || 0) + '"></div>' +
        (e.sugerido ? '<p class="cfx-cj-sut">Es lo que quedó en la caja al cerrar la última vez.</p>' : '') +
        '<button type="button" class="cfx-cj-bt" data-cj="abrir">' + IC('🔓 ', 'candado') + 'Abrir caja</button>' +
        (reciente ? '<button type="button" class="cfx-cj-bt alt" data-cj="reabrir">' + IC('↩️ ', 'volver') + 'Me equivoqué: reabrir la última</button>' : '') + '</div>' + como + histHtml;
      const ini = z.querySelector('#cjIni'); calc(ini, 'Efectivo con que partes');
      z.querySelector('[data-cj="abrir"]').onclick = async (ev) => {
        const b = ev.currentTarget; b.disabled = true;
        try { await r1(rpc, 'cfx_caja_abrir', { p_inicial: num(ini.value), p_nota: '' }); aviso('✅ Caja abierta con ' + plata(num(ini.value))); montar(z, o); if (o.alCambiar) o.alCambiar('abierta'); }
        catch (x) { b.disabled = false; aviso(x.message || x); }
      };
      const re = z.querySelector('[data-cj="reabrir"]');
      if (re) re.onclick = async () => {
        if (!(await D().confirmar('¿Reabrir la última caja? Vuelves a contar y cerrar.', { si: 'Reabrir', no: 'Cancelar' }))) return;
        try { await r1(rpc, 'cfx_caja_reabrir', {}); montar(z, o); if (o.alCambiar) o.alCambiar('abierta'); } catch (x) { aviso(x.message || x); }
      };
      return;
    }

    // ---------- 🟢 abierta → 🔒 Cerrar caja ----------
    const lin = (t, v, cl, id) => '<div class="cfx-cj-l"><span>' + t + '</span><b class="' + (cl || '') + '"' + (id ? ' id="' + id + '"' : '') + '>' + v + '</b></div>';
    const dig = mov.otros || 0, digS = mov.otros_gastos || 0;
    z.innerHTML = '<div class="cfx-cj-c" data-cj="abierta"><div class="cfx-cj-est"><span class="cfx-cj-pt on"></span><b>Caja abierta</b><span class="cfx-cj-sut">desde ' + esc(cuando(ab.abierta)) + '</span></div>' +
      (new Date(ab.desde) < new Date(ab.abierta) - 6e4 ? '<p class="cfx-cj-sut">Cuenta lo vendido desde ' + esc(cuando(ab.desde)) + '</p>' : '') +
      lin(IC('💵 ', 'billete') + 'Partiste con', plata(ab.inicial)) +
      (fuente === 'mano'
        ? '<div class="cfx-cj-dos"><div><label for="cjEnt">' + IC('➕ ', 'mas') + 'Entró en efectivo</label><input id="cjEnt" type="number" inputmode="numeric" min="0" placeholder="0"></div>' +
          '<div><label for="cjSal">' + IC('➖ ', 'menos') + 'Salió en efectivo</label><input id="cjSal" type="number" inputmode="numeric" min="0" placeholder="0"></div></div>'
        : lin(IC('➕ ', 'mas') + 'Ventas en efectivo', plata(mov.ventas), 'cfx-cj-ok') + (mov.abonos ? lin(IC('➕ ', 'mas') + 'Abonos en efectivo', plata(mov.abonos), 'cfx-cj-ok') : '') +
          lin(IC('➖ ', 'menos') + 'Gastos en efectivo', plata(mov.gastos), 'cfx-cj-mal')) +
      '<div class="cfx-cj-l cfx-cj-tot"><span>Debería haber</span><b id="cjEsp"></b></div></div>' +
      (dig || digS ? '<div class="cfx-cj-c" data-cj="digital"><b>' + IC('📲 ', 'celular') + 'Transferencia y tarjeta (no se cuenta)</b>' + lin('Entró', plata(dig), 'cfx-cj-ok') + (digS ? lin('Salió', plata(digS), 'cfx-cj-mal') : '') + '</div>' : '') +
      '<div class="cfx-cj-c"><div><label for="cjCont">' + IC('🧮 ', 'calculadora') + 'Efectivo que contaste</label><input id="cjCont" type="number" inputmode="numeric" min="0" placeholder="Lo que hay en la caja"></div>' +
      '<div id="cjDif"></div>' +
      '<div><label for="cjRet">' + IC('💸 ', 'billete') + 'Lo que sacas al cerrar (banco/transferencia)</label><input id="cjRet" type="number" inputmode="numeric" min="0" placeholder="0"></div>' +
      '<button type="button" class="cfx-cj-bt alt" data-cj="todo">' + IC('💸 ', 'billete') + 'Lo saco todo</button>' +
      lin('Queda en caja para la próxima', '', '', 'cjQueda') +
      '<div><label for="cjNota">Nota (opcional)</label><input id="cjNota" maxlength="200" placeholder="Ej: faltó cambio" value="' + esc(ab.nota || '') + '"></div>' +
      '<button type="button" class="cfx-cj-bt" data-cj="cerrar">' + IC('🔒 ', 'candado') + 'Cerrar caja</button></div>' + como + histHtml;
    const q = (s) => z.querySelector(s), con = q('#cjCont'), ret = q('#cjRet'), ent = q('#cjEnt'), sal = q('#cjSal');
    [[con, 'Efectivo que contaste'], [ret, 'Lo que sacas'], [ent, 'Entró en efectivo'], [sal, 'Salió en efectivo']].forEach(([i, t]) => i && calc(i, t));
    const movAhora = () => fuente === 'mano' ? { fuente: 'mano', ventas: num(ent.value), abonos: 0, gastos: num(sal.value) } : mov;
    const esperado = () => { const m = movAhora(); return ab.inicial + (m.ventas || 0) + (m.abonos || 0) - (m.gastos || 0); };
    const pinta = () => {
      q('#cjEsp').textContent = plata(esperado());
      q('#cjQueda').textContent = plata(Math.max(0, num(con.value) - num(ret.value)));
      const d = q('#cjDif'); if (con.value === '') { d.innerHTML = ''; return; }
      const df = num(con.value) - esperado(); d.innerHTML = '<div class="cfx-cj-dif' + (df === 0 ? '' : ' mal') + '">' + difTxt(df) + '</div>';
    };
    [con, ret, ent, sal].forEach((i) => i && i.addEventListener('input', pinta)); pinta();
    q('[data-cj="todo"]').onclick = () => { ret.value = con.value || 0; pinta(); };
    q('[data-cj="cerrar"]').onclick = async (ev) => {
      if (con.value === '') return aviso('Escribe cuánto efectivo contaste');
      if (num(ret.value) > num(con.value)) return aviso('Lo que sacas no puede ser más que lo que contaste');
      const b = ev.currentTarget; b.disabled = true;
      try {
        const r = await r1(rpc, 'cfx_caja_cerrar', { p_contado: num(con.value), p_retiro: num(ret.value), p_nota: q('#cjNota').value.trim(), p_mov: fuente === 'base' ? null : movAhora() });
        aviso('✅ Caja cerrada: ' + difPlano(r.turno ? r.turno.diferencia : 0) + '. Ya puedes abrirla otra vez.');
        montar(z, o); if (o.alCambiar) o.alCambiar('cerrada');
      } catch (x) { b.disabled = false; aviso(x.message || x); }
    };
  }
  window.CFX_CIERRE = { montar };
})();
