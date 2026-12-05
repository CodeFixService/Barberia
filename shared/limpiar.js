/* CodeFix · Núcleo · 🧹 Limpiar reporte (mismo archivo en cada repositorio).
   Borra SOLO el registro/historial de un reporte (ventas, movimientos, anulaciones…) para empezar de cero.
   NO toca productos, clientes ni configuración: cada app decide qué borra en su función `borrar`.

   Uso 1 (JS):   CFX_LIMPIAR.boton(nodo, { nombre: 'Movimientos', borrar: async () => { await sb.from('movimientos').delete().eq('cuenta', id) }, listo: () => recargar() })
   Uso 2 (HTML): <span data-cfx-limpiar="miFuncionBorrar" data-nombre="Ventas" data-listo="recargar"></span>
                 (miFuncionBorrar y recargar son funciones globales de la app; se monta solo).
   Antes de borrar ofrece bajar un respaldo (si la app pasa `respaldo: () => ({Hoja: filas})`) y pide escribir BORRAR. */
(function () {
  'use strict';
  const IC = (e, n, c) => (window.CodeFixIconos ? window.CodeFixIconos.ic(n, c) : e);  // QA 1.7: ícono escrito en el código (emoji si iconos.js aún no cargó)
  if (window.CFX_LIMPIAR) return;

  const CSS = '.cfx-lm{border:0;padding:0;border-radius:18px;max-width:360px;width:calc(100% - 32px);background:#141821;color:#eef1f6;box-shadow:0 20px 60px #0009;font:inherit}' +
    '.cfx-lm::backdrop{background:#0008;backdrop-filter:blur(4px)}.cfx-lm>div{padding:22px}.cfx-lm .ic{font-size:40px;text-align:center}' +
    '.cfx-lm h3{margin:6px 0 8px;text-align:center;font-size:1.15em}.cfx-lm p{margin:0 0 12px;color:#aab3c2;font-size:.92em;line-height:1.4;text-align:center}' +
    '.cfx-lm .av{background:#d9534f22;border:1px solid #d9534f66;color:#ff8a85;border-radius:10px;padding:8px 10px;font-size:.85em;margin-bottom:12px}' +
    '.cfx-lm label{display:flex;gap:8px;align-items:center;font-size:.9em;margin-bottom:12px;color:#cfd6e2}' +
    '.cfx-lm input[type=text]{width:100%;box-sizing:border-box;padding:12px;border-radius:10px;border:1px solid #2c3444;background:#0d1017;color:#fff;font-size:1.05em;text-align:center;letter-spacing:3px;text-transform:uppercase;margin-bottom:14px}' +
    '.cfx-lm .bt{display:flex;gap:10px}.cfx-lm button{flex:1;padding:12px;border-radius:12px;border:0;font-weight:600;font-size:.95em;cursor:pointer}' +
    '.cfx-lm .no{background:#232a37;color:#dfe4ec}.cfx-lm .si{background:#d9534f;color:#fff}.cfx-lm .si:disabled{opacity:.4;cursor:not-allowed}';
  const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

  function dialogo(html) {
    if (!document.getElementById('cfx-lm-css')) { const st = document.createElement('style'); st.id = 'cfx-lm-css'; st.textContent = CSS; document.head.appendChild(st); }
    const d = document.createElement('dialog'); d.className = 'cfx-lm'; d.innerHTML = '<div>' + html + '</div>';
    document.body.appendChild(d); d.addEventListener('close', () => d.remove()); d.showModal(); return d;
  }
  function aviso(ic, titulo, texto) {
    return new Promise((ok) => { const d = dialogo('<div class="ic">' + ic + '</div><h3>' + esc(titulo) + '</h3><p>' + esc(texto) + '</p><div class="bt"><button class="no">Entendido</button></div>');
      d.querySelector('.no').onclick = () => d.close(); d.addEventListener('close', ok); });
  }
  // → null (cancelado) o { respaldo: bool }
  function confirmar(nombre, conRespaldo) {
    return new Promise((ok) => {
      const d = dialogo('<div class="ic">' + IC('🧹', 'escoba', 'solo') + '</div><h3>Limpiar ' + esc(nombre) + '</h3><p>Se borra solo el registro del reporte para empezar de cero. Productos y clientes quedan intactos.</p>' +
        '<div class="av">' + IC('⚠️ ', 'alerta', 'ambar') + 'No se puede deshacer.</div>' + (conRespaldo ? '<label><input type="checkbox" class="rs" checked> Bajar respaldo en Excel antes</label>' : '') +
        '<input type="text" placeholder="Escribe BORRAR" autocomplete="off"><div class="bt"><button class="no">Cancelar</button><button class="si" disabled>Borrar</button></div>');
      const inp = d.querySelector('input[type=text]'), si = d.querySelector('.si'); let r = null;
      inp.oninput = () => { si.disabled = inp.value.trim().toUpperCase() !== 'BORRAR'; };
      d.querySelector('.no').onclick = () => d.close();
      si.onclick = () => { const rs = d.querySelector('.rs'); r = { respaldo: !!(rs && rs.checked) }; d.close(); };
      d.addEventListener('close', () => ok(r)); setTimeout(() => inp.focus(), 50);
    });
  }

  async function ejecutar(o, btn) {
    const nombre = o.nombre || 'reporte';
    const r = await confirmar(nombre, !!(o.respaldo && window.CFX_RESPALDO));
    if (!r) return false;
    try {
      if (r.respaldo) CFX_RESPALDO.excel('respaldo-' + nombre.toLowerCase().replace(/\W+/g, '-'), await o.respaldo());
      if (btn) { btn.disabled = true; btn.textContent = '🧹 Limpiando…'; }
      await o.borrar();
      if (o.listo) await o.listo();
      await aviso('✅', 'Listo', 'Reporte "' + nombre + '" limpio. Empiezas de cero.');
      return true;
    } catch (e) {
      await aviso('⚠️', 'No se pudo limpiar', (e && e.message) || String(e));
      return false;
    } finally {
      if (btn) { btn.disabled = false; btn.textContent = o.texto || '🧹 Limpiar reporte'; }
    }
  }

  function boton(nodo, o) {
    if (!nodo || nodo.querySelector('.cfx-limpiar')) return null;
    const b = document.createElement('button');
    b.type = 'button'; b.className = 'cfx-limpiar btn';
    b.textContent = o.texto || '🧹 Limpiar reporte';
    b.title = 'Borra solo el registro de este reporte para empezar de cero';
    b.style.cssText = 'background:transparent;border:1px solid #d9534f;color:#d9534f;border-radius:8px;padding:6px 12px;font-size:.9em;cursor:pointer';
    b.onclick = () => ejecutar(o, b);
    nodo.appendChild(b);
    return b;
  }

  const fn = (n) => n && typeof window[n] === 'function' ? window[n] : null;
  function montar(raiz) {
    (raiz || document).querySelectorAll('[data-cfx-limpiar]').forEach((n) => {
      const borrar = fn(n.dataset.cfxLimpiar);
      if (borrar) boton(n, { nombre: n.dataset.nombre, texto: n.dataset.texto, borrar, listo: fn(n.dataset.listo), respaldo: fn(n.dataset.respaldo) });
    });
  }

  window.CFX_LIMPIAR = { boton, ejecutar, montar };
  const ir = () => { montar(); new MutationObserver(() => montar()).observe(document.body, { childList: true, subtree: true }); };
  document.readyState === 'loading' ? document.addEventListener('DOMContentLoaded', ir) : ir();
})();
