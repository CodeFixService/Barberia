/* Encabezado con logo, 🔔 campanita de avisos (con ✓ / ✓✓ / Visto) y contadores que se actualizan solos. */
(function (global) {
  'use strict';
  const C = global.Core, K = global.Cuenta;
  const esc = C.esc;
  let ultimo = { avisos: 0, mensajes: 0, pendientes: 0 };
  const oyentes = [];

  const ICONOS = { reserva: '📅', chat: '💬', plan: '⭐', oferta: '🏷️', difusion: '📣', aviso: '🔔' };

  // Arma el encabezado: logo + nombre de la barbería + campanita.
  function montar(opts) {
    const a = K.cuenta || {};
    const b = a.barberia || {};
    const h = document.createElement('header');
    h.className = 'top';
    const logo = b.logo;
    h.innerHTML = (opts.sinLogo ? '' :
      '<span class="logo' + (logo ? ' img' : '') + '" style="' + C.fondo(logo) + '">' + (logo ? '' : K.t('emoji')) + '</span>') +
      '<div class="tit"><b>' + esc(opts.titulo || b.nombre || (C.tienda() || {}).nombre || K.t('Negocio')) + '</b>' + (opts.sub ? '<small>' + opts.sub + '</small>' : '') + '</div>' +
      (opts.extra || '') +
      '<button class="icono" id="bCampana" aria-label="Avisos">🔔</button>';  // G20: el número lo pone la campana común (núcleo)
    document.body.prepend(h);
    h.querySelector('#bCampana').onclick = abrir;
    actualizar();
    setInterval(() => { if (!document.hidden) actualizar(); }, 30000);
    document.addEventListener('visibilitychange', () => { if (!document.hidden) actualizar(); });
    return h;
  }

  async function actualizar() {
    try {
      const r = await K.rpc('resumen');
      if (!r) return;
      const antes = ultimo;
      ultimo = r;
      ponerNum('nAvisos', r.avisos);
      document.querySelectorAll('[data-num="mensajes"]').forEach((el) => setNum(el, r.mensajes));
      document.querySelectorAll('[data-num="pendientes"]').forEach((el) => setNum(el, r.pendientes));
      document.querySelectorAll('[data-num="avisos"]').forEach((el) => setNum(el, r.avisos));
      if (r.avisos > antes.avisos && antes !== null && antes.avisos !== undefined && document.visibilityState === 'visible' && antes.cargado) {
        if (window.CFX_ANIM) window.CFX_ANIM.emergente({ titulo: 'Tienes un aviso nuevo', cuerpo: 'Tócalo para verlo' }); else C.toast('🔔 Tienes un aviso nuevo');
      }
      if (r.avisos !== antes.avisos && window.CFX_AYUDA && window.CFX_AYUDA.avisos) window.CFX_AYUDA.avisos();  // globito de la campana común al día
      ultimo.cargado = true;
      oyentes.forEach((f) => { try { f(r, antes); } catch (e) { /* nada */ } });
    } catch (e) { /* sin red */ }
  }
  function setNum(el, n) { el.textContent = n > 99 ? '99+' : (n || ''); el.dataset.n = n || 0; }
  function ponerNum(id, n) { const el = document.getElementById(id); if (el) setNum(el, n); }
  const alCambiar = (f) => oyentes.push(f);

  async function abrir() {
    const h = C.hoja('<h2>🔔 Avisos</h2><div class="seg" style="margin-bottom:10px"><button class="on" data-t="r">Recibidos</button>' +
      '<button data-t="e">Enviados</button></div><div data-lista><p class="muted">Cargando…</p></div>' +
      '<div class="btns"><button class="gris small" data-todo>✓ Marcar todo como visto</button><button class="gris small" data-limpiar>🗑️ Limpiar</button></div>' +
      '<p class="muted chico" data-nota>Los avisos y mensajes se borran solos a los 30 días.</p>');
    const lista = h.q('[data-lista]');
    const recibidos = async () => {
      h.q('[data-todo]').classList.remove('hidden');
      h.q('[data-limpiar]').classList.remove('hidden');
      let av = [];
      try { av = await K.rpc('mis_avisos'); } catch (e) { lista.innerHTML = '<p class="err">' + esc(e.message) + '</p>'; return; }
      if (!av.length) { lista.innerHTML = '<div class="empty"><span class="ico">🔕</span>No tienes avisos todavía.</div>'; return; }
      lista.innerHTML = '<ul class="list">' + av.map((x) =>
        '<li class="aviso tap' + (x.visto_at ? '' : ' nuevo') + '" data-id="' + x.id + '" data-url="' + esc(x.url || '') + '">' +
        '<span class="ico">' + (ICONOS[x.tipo] || '🔔') + '</span><div class="grow"><b>' + esc(x.titulo) + '</b>' +
        '<div class="sub">' + esc(x.cuerpo) + '</div><div class="sub chico">' + esc(x.de) + ' · ' + C.hace(x.created_at) +
        (x.visto_at ? ' · <span class="ticks visto">✓✓</span> visto' : '') + '</div></div><button class="small gris" data-ocultar aria-label="Borrar aviso" style="flex:none;padding:2px 9px">✕</button></li>').join('') + '</ul>';
      lista.querySelectorAll('li').forEach((li) => li.onclick = async (ev) => {
        if (ev.target.closest('[data-ocultar]')) { li.remove(); try { await K.rpc('ocultar_aviso', { p_id: li.dataset.id }); } catch (e) { /* nada */ } actualizar(); return; }
        try { await K.rpc('marcar_vistos', { p_ids: [li.dataset.id] }); } catch (e) { /* nada */ }
        actualizar();
        if (li.dataset.url) { h.cerrar(); K.irA(li.dataset.url); } else { li.classList.remove('nuevo'); }
      });
    };
    const enviados = async () => {
      h.q('[data-todo]').classList.add('hidden');
      h.q('[data-limpiar]').classList.add('hidden');
      let av = [];
      try { av = await K.rpc('avisos_enviados'); } catch (e) { lista.innerHTML = '<p class="err">' + esc(e.message) + '</p>'; return; }
      if (!av.length) { lista.innerHTML = '<div class="empty"><span class="ico">📤</span>Aquí verás si leyeron los avisos que enviaste (confirmaciones, cambios de hora…).</div>'; return; }
      lista.innerHTML = '<p class="muted chico">✓ enviado · ✓✓ recibido · <span class="ticks visto">✓✓</span> visto</p><ul class="list">' + av.map((x) =>
        '<li><div class="grow"><b>' + esc(x.titulo) + '</b><div class="sub">Para ' + esc(x.para) + ' · ' + C.hace(x.created_at) + '</div></div>' +
        estado(x) + '</li>').join('') + '</ul>';
    };
    h.qa('[data-t]').forEach((b) => b.onclick = () => {
      h.qa('[data-t]').forEach((x) => x.classList.toggle('on', x === b));
      (b.dataset.t === 'r' ? recibidos : enviados)();
    });
    h.q('[data-todo]').onclick = async () => { await K.rpc('marcar_vistos', { p_ids: null }); actualizar(); recibidos(); };
    h.q('[data-limpiar]').onclick = async (ev) => {
      if (!await C.confirmar('Se vacía tu campanita. Quien te envió los avisos igual ve que los recibiste.', { titulo: '🗑️ Limpiar avisos', si: 'Limpiar' })) return;
      if (window.CFX_ANIM) await window.CFX_ANIM.salirTodos();
      try { await K.rpc('limpiar_avisos'); C.toast('🗑️ Campanita limpia'); actualizar(); recibidos(); } catch (e) { C.toast('⚠️ ' + e.message); }
    };
    recibidos();
  }

  // ✓ / ✓✓ / ✓✓ azul con la hora.
  function estado(x) {
    if (x.visto_at) return '<span class="chico" style="text-align:right"><span class="ticks visto">✓✓</span><br>' + C.horaDe(x.visto_at) + '</span>';
    if (x.recibido) return '<span class="ticks" title="Recibido">✓✓</span>';
    return '<span class="ticks" title="Enviado">✓</span>';
  }

  // Invita a activar las notificaciones si este celular aún no las tiene.
  async function invitarPush(dentroDe) {
    if (!K.pushPosible() && !K.esIOS()) return;
    if (await K.pushActivo()) return;
    if (C.leer('pushNo', 0) > Date.now()) return;
    const d = document.createElement('div');
    // Tarjeta chica y descartable (la misma del núcleo): ícono, texto, Activar y ✕.
    d.className = 'cfx-av-tarj no-ico'; d.dataset.cfxPush = ''; d.style.setProperty('--cfx-color', 'var(--brand, var(--marca, #b8862b))');
    d.innerHTML = '<span class="cfx-av-ic"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9M10 21a2 2 0 0 0 4 0"/></svg></span>' +
      '<div><b>Activa los avisos</b><small>' + (K.esIOS() && !K.instalada() ? 'En iPhone: Compartir → "Agregar a inicio" y abre la app desde ahí.' : 'Para saber al tiro cuando confirmen tu hora o te escriban.') + '</small></div>' +
      '<button type="button" class="cfx-av-si">Activar</button><button type="button" class="cfx-av-x" aria-label="Ahora no"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><path d="M18 6 6 18M6 6l12 12"/></svg></button>';
    const [bOn, bNo] = d.querySelectorAll('button');
    bOn.onclick = () => C.accion(bOn, async () => { await K.activarPush(); d.remove(); }, '🔔 Notificaciones activadas');
    bNo.onclick = () => { C.guardar('pushNo', Date.now() + 3 * 864e5); d.remove(); };
    (dentroDe || document.querySelector('main')).prepend(d);
  }

  global.Avisos = { montar, actualizar, abrir, alCambiar, estado, invitarPush, get ultimo() { return ultimo; } };
})(window);
