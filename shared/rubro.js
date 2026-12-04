/* 🌿 Rubro del negocio: 'barberia' | 'spa'. Mismo código y misma base; solo cambian las palabras, el emoji y el color de partida.
   Uso: K.t('barbero') → "barbero" / "terapeuta". Con la primera letra en mayúscula, sale en mayúscula: K.t('Barbero') → "Barbero" / "Terapeuta".
   K.rubro = el de la cuenta (mi_cuenta().barberia.rubro); en /b/ y /r/ lo fija la página con Rubro.fijar(datos.rubro).
   Sin datos: ?rubro=spa en la URL o el último usado en este equipo; si no, 'barberia' (todo se ve como siempre). */
(function (global) {
  'use strict';

  const DIC = {
    barberia: {
      emoji: '💈', color: '#b07d2b',
      negocio: 'barbería', negocios: 'barberías', el_negocio: 'la barbería', del_negocio: 'de la barbería', al_negocio: 'a la barbería',
      tu_negocio: 'tu barbería', mi_negocio: 'mi barbería', este_negocio: 'esta barbería', un_negocio: 'una barbería', nuestro_negocio: 'nuestra barbería', otro_negocio: 'otra barbería', todo_negocio: 'toda la barbería',
      barbero: 'barbero', barberos: 'barberos', el_barbero: 'el barbero', tu_barbero: 'tu barbero', un_barbero: 'un barbero', los_barberos: 'los barberos', todos_barberos: 'todos los barberos', del_barbero: 'del barbero', al_barbero: 'al barbero', otro_barbero: 'otro barbero', nuevo_barbero: 'nuevo barbero',
      corte: 'corte', cortes: 'cortes', el_corte: 'el corte', tu_corte: 'tu corte', un_corte: 'un corte', los_cortes: 'los cortes', ultimo_corte: 'último corte',
      portafolio: 'Nuestros cortes', portafolio_item: 'Corte', panel: 'Panel de la barbería',
      bienvenida: 'Elige tu corte, tu barbero y tu hora.', app: 'App de reservas para barberías'
    },
    spa: {
      emoji: '🌿', color: '#5f8f7a',
      negocio: 'spa', negocios: 'spas', el_negocio: 'el spa', del_negocio: 'del spa', al_negocio: 'al spa',
      tu_negocio: 'tu spa', mi_negocio: 'mi spa', este_negocio: 'este spa', un_negocio: 'un spa', nuestro_negocio: 'nuestro spa', otro_negocio: 'otro spa', todo_negocio: 'todo el spa',
      barbero: 'terapeuta', barberos: 'terapeutas', el_barbero: 'la terapeuta', tu_barbero: 'tu terapeuta', un_barbero: 'una terapeuta', los_barberos: 'las terapeutas', todos_barberos: 'todas las terapeutas', del_barbero: 'de la terapeuta', al_barbero: 'a la terapeuta', otro_barbero: 'otra terapeuta', nuevo_barbero: 'nueva terapeuta',
      corte: 'sesión', cortes: 'sesiones', el_corte: 'la sesión', tu_corte: 'tu sesión', un_corte: 'una sesión', los_cortes: 'las sesiones', ultimo_corte: 'última sesión',
      portafolio: 'Nuestros trabajos', portafolio_item: 'Trabajo', panel: 'Panel del spa',
      bienvenida: 'Elige tu tratamiento, tu terapeuta y tu hora.', app: 'App de reservas para spas'
    }
  };
  const valido = (r) => (r === 'spa' ? 'spa' : 'barberia');
  const LLAVE = 'cfx:rubro';

  let rubro = null;
  try { const u = new URLSearchParams(location.search).get('rubro'); if (u) rubro = valido(u); } catch (e) { /* sin URL */ }
  if (!rubro) { try { rubro = localStorage.getItem(LLAVE); } catch (e) { /* bloqueado */ } }
  rubro = valido(rubro);

  function actual() {
    const c = global.Cuenta && global.Cuenta.cuenta, r = c && c.barberia && c.barberia.rubro;
    if (r && valido(r) !== rubro) fijar(r);
    return rubro;
  }
  function t(clave) {
    const k = String(clave || ''), d = DIC[actual()], b = DIC.barberia;
    if (k in d) return d[k];
    const min = k.charAt(0).toLowerCase() + k.slice(1);
    const v = d[min] != null ? d[min] : b[min];
    if (v == null) return k;
    return k !== min ? v.charAt(0).toUpperCase() + v.slice(1) : v;
  }
  // Textos fijos del HTML: <span data-t="negocio">barbería</span> · title="…" con data-t-title.
  function aplicar(raiz) {
    const r = raiz || document;
    if (!r.querySelectorAll) return;
    r.querySelectorAll('[data-t]').forEach((el) => { el.textContent = t(el.getAttribute('data-t')); });
    r.querySelectorAll('[data-t-title]').forEach((el) => { el.title = t(el.getAttribute('data-t-title')); });
    if (document.documentElement) document.documentElement.setAttribute('data-rubro', rubro);
  }
  function fijar(r) {
    rubro = valido(r);
    try { localStorage.setItem(LLAVE, rubro); } catch (e) { /* lleno */ }
    if (typeof document !== 'undefined' && document.body) aplicar();
    return rubro;
  }

  global.Rubro = { t, fijar, aplicar, DIC, valido, get rubro() { return actual(); } };
  if (typeof document !== 'undefined') {
    document.documentElement.setAttribute('data-rubro', rubro);
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => aplicar()); else aplicar();
  }
})(window);
