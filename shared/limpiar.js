/* CodeFix · Núcleo · 🧹 Limpiar reporte (mismo archivo en cada repositorio).
   Borra SOLO el registro/historial de un reporte (ventas, movimientos, anulaciones…) para empezar de cero.
   NO toca productos, clientes ni configuración: cada app decide qué borra en su función `borrar`.

   Uso 1 (JS):   CFX_LIMPIAR.boton(nodo, { nombre: 'Movimientos', borrar: async () => { await sb.from('movimientos').delete().eq('cuenta', id) }, listo: () => recargar() })
   Uso 2 (HTML): <span data-cfx-limpiar="miFuncionBorrar" data-nombre="Ventas" data-listo="recargar"></span>
                 (miFuncionBorrar y recargar son funciones globales de la app; se monta solo).
   Antes de borrar ofrece bajar un respaldo (si la app pasa `respaldo: () => ({Hoja: filas})`) y pide escribir BORRAR. */
(function () {
  'use strict';
  if (window.CFX_LIMPIAR) return;

  async function confirmar(nombre) {
    const t = prompt('🧹 Limpiar reporte "' + nombre + '"\n\nSe borra SOLO el registro del reporte (no productos ni clientes). No se puede deshacer.\n\nEscribe BORRAR para confirmar:');
    return (t || '').trim().toUpperCase() === 'BORRAR';
  }

  async function ejecutar(o, btn) {
    const nombre = o.nombre || 'reporte';
    if (!(await confirmar(nombre))) return false;
    try {
      if (o.respaldo && window.CFX_RESPALDO && confirm('¿Bajar un respaldo en Excel antes de borrar?')) {
        CFX_RESPALDO.excel('respaldo-' + nombre.toLowerCase().replace(/\W+/g, '-'), await o.respaldo());
      }
      if (btn) { btn.disabled = true; btn.textContent = '🧹 Limpiando…'; }
      await o.borrar();
      alert('✓ Reporte "' + nombre + '" limpio. Empiezas de cero.');
      if (o.listo) await o.listo();
      return true;
    } catch (e) {
      alert('No se pudo limpiar: ' + (e && e.message || e));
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
