/* 🏢 CodeFix · Núcleo · empresa.js (G190) — Quién presta el servicio (Ley 19.496 del consumidor y Ley 19.628/21.719 de datos).
   UN SOLO LUGAR: llena estos datos cuando tengas el inicio de actividades en el SII y salen solos en las 6 apps:
   Términos y Privacidad (sección 1), páginas legales (/legal), comprobantes de pago a CodeFix y la línea de boleta de los planes.
   Vacío = todo sigue como antes ("CodeFix (Chile)", contacto por el chat de soporte). Después: sincronizar.py + versiones.py --subir.
   G203: también se escriben SIN código en CM → Pagos → 🏢 Datos de tu empresa (se guardan en la base de las 7 apps, rpc cfx_empresa):
   la base manda y estos datos de aquí son el respaldo. ayuda.js los trae al iniciar (CFX_EMPRESA.usar) y quedan guardados en el teléfono.
   Uso: CFX_EMPRESA.{razon,rut,giro,domicilio,correo} · CFX_EMPRESA.lista() → true si ya tiene razón social y RUT ·
        CFX_EMPRESA.texto() → "CodeFix SpA, RUT 77.123.456-7, domicilio en …" · cualquier elemento con data-cfx-empresa se llena solo. */
(function () {
  'use strict';
  if (window.CFX_EMPRESA) return;
  const D = {
    razon: '',      // razón social o nombre del titular, ej. 'CodeFix SpA'
    rut: '',        // ej. '77.123.456-7'
    giro: '',       // ej. 'Desarrollo de software y servicios informáticos'
    domicilio: '',  // ej. 'Av. Siempre Viva 123, Maipú, Región Metropolitana'
    correo: ''      // correo del NEGOCIO para reclamos y datos personales (no uno personal)
  };
  const K = ['razon', 'rut', 'giro', 'domicilio', 'correo'], E = {};
  // G203: datos de la base (CM → Pagos) encima del respaldo de este archivo; campo vacío en la base = respaldo.
  function aplicar(b) { K.forEach((k) => { const v = b && typeof b[k] === 'string' ? b[k].trim() : ''; E[k] = v || D[k]; }); }
  try { aplicar(JSON.parse(localStorage.getItem('cfx:empresa') || 'null')); } catch (e) { aplicar(null); }
  const lista = () => !!(E.razon && E.rut);
  function texto() {
    if (!lista()) return 'CodeFix (Chile)';
    return E.razon + ', RUT ' + E.rut + (E.domicilio ? ', con domicilio en ' + E.domicilio : '') + (E.correo ? ' (correo: ' + E.correo + ')' : '');
  }
  function llenar() { document.querySelectorAll('[data-cfx-empresa]').forEach((el) => { el.textContent = texto(); }); }
  function usar(b) {
    if (!b || typeof b !== 'object') return;
    aplicar(b); llenar();
    try { localStorage.setItem('cfx:empresa', JSON.stringify(b)); } catch (e) { /* sin almacenamiento */ }
  }
  const respaldo = () => Object.assign({}, D);
  window.CFX_EMPRESA = Object.assign(E, { lista, texto, llenar, usar, respaldo });
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', llenar); else llenar();
})();
