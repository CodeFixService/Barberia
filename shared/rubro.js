/* 🌿 Rubro del negocio: 'barberia' | 'spa'. Mismo código y misma base; solo cambian las palabras, el emoji y el color de partida.
   Uso: K.t('barbero') → "barbero" / "terapeuta". Con la primera letra en mayúscula, sale en mayúscula: K.t('Barbero') → "Barbero" / "Terapeuta".
   K.rubro = el de la cuenta (mi_cuenta().barberia.rubro); en /b/ y /r/ lo fija la página con Rubro.fijar(datos.rubro).
   Sin datos: ?rubro=spa en la URL o el último usado en este equipo; si no, 'barberia' (todo se ve como siempre). */
(function (global) {
  'use strict';

  const DIC = {
    barberia: {
      emoji: '💈', tijera: '✂️', color: '#b07d2b',
      negocio: 'barbería', negocios: 'barberías', el_negocio: 'la barbería', del_negocio: 'de la barbería', al_negocio: 'a la barbería',
      tu_negocio: 'tu barbería', mi_negocio: 'mi barbería', este_negocio: 'esta barbería', un_negocio: 'una barbería', nuestro_negocio: 'nuestra barbería', otro_negocio: 'otra barbería', todo_negocio: 'toda la barbería',
      barbero: 'barbero', barberos: 'barberos', el_barbero: 'el barbero', tu_barbero: 'tu barbero', un_barbero: 'un barbero', los_barberos: 'los barberos', todos_barberos: 'todos los barberos', del_barbero: 'del barbero', al_barbero: 'al barbero', otro_barbero: 'otro barbero', nuevo_barbero: 'nuevo barbero',
      corte: 'corte', cortes: 'cortes', el_corte: 'el corte', tu_corte: 'tu corte', un_corte: 'un corte', los_cortes: 'los cortes', ultimo_corte: 'último corte',
      portafolio: 'Nuestros cortes', portafolio_item: 'Corte', panel: 'Panel de la barbería',
      bienvenida: 'Elige tu corte, tu barbero y tu hora.', app: 'App de reservas para barberías'
    },
    spa: {
      emoji: '🌿', tijera: '🌿', color: '#5f8f7a',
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
    if (global.Core && global.Core.aplicarIcono) global.Core.aplicarIcono();  // favicon + ícono de la app según el rubro
  }
  function fijar(r) {
    rubro = valido(r);
    try { localStorage.setItem(LLAVE, rubro); } catch (e) { /* lleno */ }
    if (typeof document !== 'undefined' && document.body) aplicar();
    return rubro;
  }

  // 🌿 Paso 4: servicios agrupados por categoría. Barbería = como siempre (título + filas). Spa = categorías plegables con emoji
  // (35 servicios de fábrica en 10 categorías): abierta la primera, las que tienen algo en el carro y las que la persona abrió.
  const CAT = { 'Masajes': '💆', 'Terapias': '🪷', 'Faciales y estética': '🧖', 'Corporal': '🛁', 'Depilación': '🌸', 'Uñas': '💅',
    'Pestañas y cejas': '👁️', 'Podología': '🦶', 'Maquillaje': '💄', 'Paquetes': '🎁' };
  const catEmoji = (c) => CAT[c] || (actual() === 'spa' ? '🌿' : '✂️');
  const escH = (x) => String(x == null ? '' : x).replace(/[&<>"']/g, (m) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[m]);
  // lista = servicios; fila(s) = HTML de cada uno; o = { abiertas: Set de categorías abiertas, carro: Set de ids }
  function servicios(lista, fila, o) {
    o = o || {};
    const cats = [...new Set((lista || []).map((s) => s.categoria || ''))];
    if (actual() !== 'spa' || cats.length < 2) {
      return cats.map((cat) => (cat ? '<div class="sec-tit">' + escH(cat) + '</div>' : '') + lista.filter((s) => (s.categoria || '') === cat).map(fila).join('')).join('');
    }
    const ab = o.abiertas, carro = o.carro;
    return cats.map((cat, i) => {
      const de = lista.filter((s) => (s.categoria || '') === cat);
      const enCarro = carro ? de.filter((s) => carro.has(s.id)).length : 0;
      const abierta = ab && ab.has(cat) ? true : ab && ab.has('-' + cat) ? false : (i === 0 || enCarro > 0);
      return '<details class="cat-serv" data-cat="' + escH(cat) + '"' + (abierta ? ' open' : '') + '><summary><span>' + catEmoji(cat) + '</span><b>' + escH(cat || 'Otros') + '</b>' +
        '<small>' + (enCarro ? '✓ ' + enCarro + ' · ' : '') + de.length + '</small></summary>' + de.map(fila).join('') + '</details>';
    }).join('');
  }
  // Recuerda lo que la persona abre o cierra (el carro vuelve a pintar todo en cada toque).
  function recordarCats(el, abiertas) {
    if (!el || !abiertas) return;
    el.querySelectorAll('details.cat-serv').forEach((d) => d.addEventListener('toggle', () => {
      const c = d.dataset.cat; abiertas.delete(c); abiertas.delete('-' + c); abiertas.add(d.open ? c : '-' + c);
    }));
  }

  // Textos editables globales (tabla textos, iguales para todas las tiendas) escritos para barbería → en un spa se adaptan.
  // Palabra entera con letras con tilde (\b de JS no conoce la "í": "cortesía" no es "cortes").
  const W = (x) => new RegExp('(?<!\\p{L})' + x + '(?!\\p{L})', 'gu');
  const ADAPTA = [[W('(de|a|con|en|por|para) la barbería'), (m, p) => (p === 'de' ? 'del spa' : p === 'a' ? 'al spa' : p + ' el spa')],
    [W('La barbería'), 'El spa'], [W('la barbería'), 'el spa'], [W('([Uu])na barbería'), '$1n spa'], [W('([Ee])sta barbería'), '$1ste spa'],
    [W('barberías'), 'spas'], [W('Barberías'), 'Spas'], [W('barbería'), 'spa'], [W('Barbería'), 'Spa'],
    [W('([Ee])l barbero'), (m, e) => (e === 'E' ? 'La' : 'la') + ' terapeuta'], [W('([Uu])n barbero'), (m, u) => (u === 'U' ? 'Una' : 'una') + ' terapeuta'],
    [W('barberos'), 'terapeutas'], [W('Barberos'), 'Terapeutas'], [W('barbero'), 'terapeuta'], [W('Barbero'), 'Terapeuta'],
    [W('([Ee])l corte'), (m, e) => (e === 'E' ? 'La' : 'la') + ' sesión'], [W('([Uu])n corte'), (m, u) => (u === 'U' ? 'Una' : 'una') + ' sesión'],
    [W('cortes'), 'sesiones'], [W('Cortes'), 'Sesiones'], [W('corte'), 'sesión'], [W('Corte'), 'Sesión'], [/💈/g, '🌿']];
  function adaptar(txt) {
    let x = String(txt == null ? '' : txt);
    if (actual() !== 'spa') return x;
    ADAPTA.forEach(([re, por]) => { x = x.replace(re, por); });
    return x;
  }

  global.Rubro = { t, fijar, aplicar, DIC, valido, catEmoji, servicios, recordarCats, adaptar, get rubro() { return actual(); } };
  if (typeof document !== 'undefined') {
    document.documentElement.setAttribute('data-rubro', rubro);
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => aplicar()); else aplicar();
  }
})(window);
