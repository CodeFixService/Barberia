/* Registro abierto de negocios (🌿 barbería o spa) (link o QR de CodeFix, de un socio o de otra barbería): crea la barbería (parte Free; G95: prueba Premium con botón). */
(async function () {
  'use strict';
  const C = Core, K = Cuenta;
  const $ = C.$, esc = C.esc;
  C.registrarSW();

  const params = new URLSearchParams(location.search);
  const ref = (params.get('ref') || '').trim().toLowerCase();
  const app = $('app');
  const mostrar = (html) => { $('cargando').classList.add('hidden'); app.classList.remove('hidden'); app.innerHTML = html; };
  if (!K.listo) { $('cargando').textContent = 'Falta configurar el servidor.'; return; }

  let yo = null, quien = null;
  try { yo = await K.refrescar(); } catch (e) { yo = null; }
  await K.ajustes();
  if (ref) { try { quien = await K.rpc('ref_publico', { p_ref: ref }); } catch (e) { quien = null; } }
  const regalo = 0;  // G95: ya no hay regalo al crear la barbería; la prueba Premium es con el botón 🎁 (una vez)
  const abierto = K.regla('registro_barberias') > 0;

  // 🌿 Paso 1 "¿Qué tienes?" → rubro (fija los servicios y productos de fábrica; no se cambia después). ?rubro= ya lo trae elegido.
  const urlRubro = params.get('rubro');
  let rubro = urlRubro ? Rubro.fijar(urlRubro) : null;
  const marca = () => { document.querySelectorAll('footer.marca').forEach((e) => e.remove()); C.marca(true); };  // una sola, con el emoji del rubro
  const EJ = { barberia: 'Ej: Barbería El Bigote', spa: 'Ej: Spa Armonía' };

  function cabecera() {
    const ventajas = rubro === 'spa'
      ? '<li>📅 Agenda por terapeuta, sin choques de horas</li><li>💳 Abono con comprobante: menos "no vino"</li><li>🎁 Giftcards, membresías y caja de sesiones</li>'
      : '<li>📅 Agenda por barbero, sin choques de horas</li><li>💳 Abono con comprobante: menos "no vino"</li><li>💵 Caja de cortes y equipo</li>';
    return '<div class="card hero"><div class="logo-grande" style="' + (quien && quien.logo ? C.fondo(quien.logo) : '') + (rubro ? '' : ';font-size:30px') + '">' + (quien && quien.logo ? '' : rubro ? esc(K.t('emoji')) : '💈🌿') + '</div>' +
      '<h1>Crea la app de ' + esc(rubro ? K.t('tu_negocio') : 'tu negocio') + '</h1>' +
      (quien ? '<p class="muted" style="margin:0 0 6px">🤝 Te invitó <b>' + esc(quien.nombre) + '</b></p>' : '') +
      '<p class="muted" style="margin:0">Tus clientes reservan solos con tu link o QR, pagan el abono y tú lo apruebas en un toque.</p>' +
      (rubro ? '<ul class="ventajas">' + ventajas +
        (regalo ? '<li>⭐ <b>' + regalo + ' días de Premium de regalo</b>, después sigues gratis o pagas</li>' : '<li>🆓 Plan Free para siempre · 🎁 prueba Premium gratis cuando quieras</li>') + '</ul>' : '') + '</div>';
  }
  if (yo) {
    mostrar(cabecera() + '<div class="card centro"><p style="margin-top:0">Ya entraste como <b>' + esc(yo.nombre || yo.email) + '</b>.</p><a class="btn full" href="../' + K.paginaDe(yo.role) + '">📲 Abrir mi app</a></div>');
    marca(); return;
  }
  if (!abierto) {
    const wa = (C.leer('ajustes', {}) || {}).whatsapp_admin;
    mostrar(cabecera() + '<div class="card centro"><p style="margin-top:0">El registro de negocios está cerrado por ahora.</p>' +
      (wa ? '<a class="btn wsp full" target="_blank" rel="noopener" href="' + C.wa(wa, 'Hola, quiero la app para ' + (rubro ? K.t('mi_negocio') : 'mi negocio')) + '">💬 Escribir a CodeFix</a>' : '') + '</div>');
    marca(); return;
  }

  function paso1() {
    mostrar(cabecera() + '<div class="card"><h2>🏷️ ¿Qué tienes?</h2><p class="muted" style="margin-top:-4px">Así la app parte con tus servicios y tus palabras. No se cambia después.</p>' +
      '<div class="btns" style="flex-direction:column;gap:10px">' +
      '<button class="grande full" data-elegir="barberia" id="bRubBar">💈 Una barbería</button>' +
      '<button class="grande full" data-elegir="spa" id="bRubSpa">🌿 Un spa</button></div>' +
      '<p class="muted chico centro">¿Ya tienes cuenta? <a href="../?entrar=1">Entra aquí</a></p></div>');
    marca();
    app.querySelectorAll('[data-elegir]').forEach((b) => { b.onclick = () => { rubro = Rubro.fijar(b.dataset.elegir); C.aplicarColor(K.t('color')); paso2(); scrollTo(0, 0); }; });
  }

  function paso2() {
    mostrar(cabecera() + '<div class="card"><h2>✍️ Tus datos</h2>' +
      '<p class="muted chico" style="margin-top:-4px">' + esc(K.t('emoji')) + ' Tienes <b>' + esc(K.t('un_negocio')) + '</b> · <a href="#" id="bCambiarRubro">cambiar</a></p>' +
      '<label>Nombre ' + esc(K.t('del_negocio')) + '</label><input id="rB" maxlength="80" placeholder="' + esc(EJ[rubro]) + '" autocomplete="organization">' +
      '<label>Tu nombre</label><input id="rN" maxlength="80" autocomplete="name">' +
      '<label>WhatsApp ' + esc(K.t('del_negocio')) + '</label><input id="rT" inputmode="tel" autocomplete="tel" placeholder="+56 9 1234 5678">' +
      '<label>Correo <span class="opc">(con este entras)</span></label><input id="rE" type="email" inputmode="email" autocomplete="username" placeholder="tu@correo.cl">' +
      '<label>Clave <span class="opc">(mínimo 6)</span></label><input id="rC" type="password" autocomplete="new-password">' +
      '<label class="check"><input type="checkbox" id="rOk"> <span>Acepto los <a href="../legal.html" target="_blank">términos y la privacidad</a></span></label>' +
      '<p class="err" id="rErr"></p><div class="btns"><button class="grande full" id="bCrear">' + esc(K.t('emoji')) + ' Crear mi ' + esc(K.t('negocio')) + '</button></div>' +
      '<p class="muted chico centro">¿Ya tienes cuenta? <a href="../?entrar=1&rubro=' + rubro + '">Entra aquí</a></p></div>');
    marca();
    $('bCambiarRubro').onclick = (e) => { e.preventDefault(); paso1(); };
    crear();
  }
  if (rubro) paso2(); else paso1();

  function crear() {
    $('bCrear').onclick = (ev) => C.accion(ev.target, async () => {
      $('rErr').textContent = '';
      const d = { barberia: $('rB').value.trim(), nombre: $('rN').value.trim(), telefono: $('rT').value.trim(), email: $('rE').value.trim(), clave: $('rC').value, ref, rubro };
      if (d.barberia.length < 2) throw new Error('Escribe el nombre ' + K.t('del_negocio'));
      if (d.nombre.length < 2) throw new Error('Escribe tu nombre');
      if (d.telefono.replace(/\D/g, '').length < 8) throw new Error('Escribe el WhatsApp');
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(d.email)) throw new Error('Escribe un correo válido');
      if (!$('rOk').checked) throw new Error('Acepta los términos para seguir');
      const r = await K.registrarBarberia(d);
      C.guardar('ultimoEmail', d.email.toLowerCase());
      if (r.confirmar) {
        app.innerHTML = '<div class="card centro"><div style="font-size:52px">📧</div><h2 style="justify-content:center">Revisa tu correo</h2><p class="muted">Te enviamos un link para confirmar tu cuenta. ' +
          'Después entra con tu correo y clave.</p><p class="muted chico">Lo enviamos a <b>' + esc(d.email.toLowerCase()) + '</b>. Si no llega en unos minutos, revisa Spam o Promociones.</p>' +
          '<div class="btns"><button class="full" id="bReenviar">📧 Reenviar correo</button></div><p class="muted chico" id="rReenv"></p>' +
          '<a class="btn full" href="../?entrar=1' + (rubro === 'spa' ? '&rubro=spa' : '') + '">Ir a entrar</a></div>';
        $('bReenviar').onclick = (e2) => C.accion(e2.target, async () => {
          await K.reenviarVerificacion(d.email, rubro);
          $('rReenv').textContent = '✅ Listo, te lo enviamos de nuevo. Revisa también Spam.';
        }).catch((e3) => { $('rReenv').textContent = e3.message; });
        return;
      }
      location.href = '../equipo/';
    }).catch((e) => { $('rErr').textContent = e.message; });
  }
})();
