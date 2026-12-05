/* 🏢 CodeFix · Núcleo · empresa.js (G190) — Quién presta el servicio (Ley 19.496 del consumidor y Ley 19.628/21.719 de datos).
   UN SOLO LUGAR: llena estos datos cuando tengas el inicio de actividades en el SII y salen solos en las 6 apps:
   Términos y Privacidad (sección 1), páginas legales (/legal), comprobantes de pago a CodeFix y la línea de boleta de los planes.
   Vacío = todo sigue como antes ("CodeFix (Chile)", contacto por el chat de soporte). Después: sincronizar.py + versiones.py --subir.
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
  const lista = () => !!(D.razon && D.rut);
  function texto() {
    if (!lista()) return 'CodeFix (Chile)';
    return D.razon + ', RUT ' + D.rut + (D.domicilio ? ', con domicilio en ' + D.domicilio : '') + (D.correo ? ' (correo: ' + D.correo + ')' : '');
  }
  function llenar() { document.querySelectorAll('[data-cfx-empresa]').forEach((el) => { el.textContent = texto(); }); }
  window.CFX_EMPRESA = Object.freeze(Object.assign({}, D, { lista, texto, llenar }));
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', llenar); else llenar();
})();
