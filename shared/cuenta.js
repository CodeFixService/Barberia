/* Sesión: inicio de sesión, cuenta (rol, plan, barbería), llamadas al servidor, push y actualizaciones. */
(function (global) {
  'use strict';

  const cfg = global.BARB_CONFIG || {};
  const C = global.Core;
  const listo = !!(cfg.SUPABASE_URL && cfg.SUPABASE_ANON_KEY && global.supabase);
  const sb = listo ? global.supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_ANON_KEY, {
    auth: { persistSession: true, autoRefreshToken: true, storageKey: 'barb-auth', detectSessionInUrl: true }  // G32 f: el enlace del correo abre la sesión
  }) : null;
  if (sb) global.CFX_NUBE_SB = sb; // G122 🖼️ fotos de vitrina a Storage (núcleo fotos.js)
  // G32 d/f · 🔑 Entrar con QR y 🔒 clave pausada tras 3 intentos (núcleo qr.js). En las demás páginas se carga solo.
  const qrIni = () => global.CFX_QR.iniciar({ sb, funcion: 'enviar', qrLib: C.raiz() + 'shared/vendor/qrcode.js' });
  if (sb && global.CFX_QR) qrIni(); else if (sb) { const q = document.createElement('script'); q.src = C.raiz() + 'shared/qr.js'; q.onload = qrIni; document.head.appendChild(q); }

  let cuenta = C.leer('cuenta', null);

  function amigable(err) {
    const m = String((err && (err.message || err.error_description || err)) || 'Error');
    if (/Invalid login credentials/i.test(m)) return 'Correo o clave incorrectos';
    if (/rate limit|too many/i.test(m)) return 'Demasiados intentos. Espera unos minutos.';
    if (/Failed to fetch|NetworkError|Load failed|network/i.test(m)) return 'Sin conexión. Revisa tu internet.';
    if (/JWT|token is expired|not authenticated/i.test(m)) return 'Tu sesión expiró. Vuelve a entrar.';
    if (/permission denied/i.test(m)) return 'Sin permiso para esto';
    return m.replace(/^\w*Error:\s*/, '');
  }

  // G199 📴 Sin internet (bandeja del núcleo CFX_COLA): con sesión, las escrituras 🟢/🟡 pasan por la cola → con red igual que antes
  //   (cfx_op: nunca se duplica) · sin red quedan ⏳ en el teléfono y se suben solas (error con .cola = aviso, no falla).
  //   Reservas/horas/stock/giftcards (🟡) se confirman al volver: si el servidor las rechaza (hora tomada…) quedan ⚠️ en la bandeja con el motivo.
  //   Lecturas clave guardan la última respuesta y sin red la muestran ("📴 datos de hace X"). Lo 🔴 (pagos, chat, fotos, admin, /b/ /r/) va directo.
  const ESCRIBE = new Set(('anotar_corte bloquear_contacto borrar_corte borrar_oferta borrar_servicio calificar_barberia calificar_cliente descartar_devolucion ' +
    'guardar_barberia guardar_barbero guardar_cliente guardar_oferta guardar_perfil guardar_servicio guardar_tiempos limpiar_avisos marcar_vistos membresia_guardar ' +
    'ocultar_aviso portafolio_borrar producto_guardar quitar_lista_negra set_agenda_abierta ' +
    'anular_mia borrar_bloqueo confirmar_hora crear_hora giftcard_anular giftcard_canjear giftcard_crear guardar_bloqueo marcar_devuelto marcar_hora ' +
    'membresia_usar mover_hora producto_vender reagendar_mia rechazar_hora reservar unirse_espera ya_abone').split(' '));
  const LEE = new Set(('ver_barberia mis_pendientes ver_caja mis_clientes productos_lista resumen_mes mis_horas ocupacion mis_avisos espera_resumen ' +
    'mi_membresia mis_sellos no_vuelven estadisticas giftcard_lista membresia_lista ver_lista_negra portafolio_lista mis_calificaciones avisos_de_reserva').split(' '));
  const ETIQUETA = { reservar: 'Reservar hora', crear_hora: 'Agendar hora', mover_hora: 'Mover hora', confirmar_hora: 'Confirmar hora', rechazar_hora: 'Anular hora',
    marcar_hora: 'Marcar hora', anular_mia: 'Anular mi hora', reagendar_mia: 'Cambiar mi hora', anotar_corte: 'Corte en caja', borrar_corte: 'Borrar corte',
    producto_vender: 'Venta de producto', giftcard_crear: 'Gift card', giftcard_canjear: 'Canje gift card', membresia_usar: 'Uso de membresía',
    guardar_bloqueo: 'Bloquear horario', borrar_bloqueo: 'Desbloquear horario', unirse_espera: 'Lista de espera', ya_abone: 'Ya aboné' };
  let colaUid = null, avisoViejo = 0;
  const COLA = () => (colaUid && cuenta && cuenta.id === colaUid && global.CFX_COLA) || null;
  function usarCola(a) {
    const Q = global.CFX_COLA; if (!Q || !sb || !a || !a.id || colaUid === a.id) return;
    colaUid = a.id; Q.usar(sb, { app: 'barberia', uid: a.id });
    let antes = 0;
    Q.al((u) => {
      const n = (u.ops || []).filter((o) => o.app === 'barberia' && o.uid === colaUid && o.estado === 'pendiente').length;
      if (n < antes && navigator.onLine) { C.toast('✓ Se subió lo anotado sin internet'); document.dispatchEvent(new CustomEvent('barb-cola-subio')); }
      antes = n;
    });
  }
  function colaError(m) { const e = new Error(m); e.cola = true; return e; }

  async function rpc(nombre, args) {
    if (!sb) throw new Error('Falta configurar el servidor');
    const Q = COLA();
    if (Q && ESCRIBE.has(nombre)) {
      const r = await Q.poner(nombre, args || {}, { etiqueta: ETIQUETA[nombre] || nombre.replace(/_/g, ' ') });
      if (r.estado === 'hecho') return r.resultado;
      if (r.estado === 'pendiente') throw colaError('Guardado sin internet ⏳ Se subirá solo.');
      await Q.descartar(r.op_id, true);  // con red y rechazado: igual que antes (el error de siempre, no queda en la bandeja)
      throw new Error(amigable(r.error || { message: r.motivo }));
    }
    if (Q && LEE.has(nombre)) {
      let r; try { r = await Q.leer('barb:' + colaUid + ':' + nombre + ':' + JSON.stringify(args || {}), () => sb.rpc(nombre, args || {})); } catch (e) { throw new Error(amigable(e)); }
      if (r.viejo) {
        if (r.datos == null) throw new Error('Sin conexión. Revisa tu internet.');
        if (Date.now() - avisoViejo > 60000) { avisoViejo = Date.now(); C.toast('📴 Sin conexión · datos de ' + (r.hace || 'antes')); }
      }
      return r.datos;
    }
    const { data, error } = await sb.rpc(nombre, args || {});
    if (error) throw new Error(amigable(error));
    return data;
  }

  function guardarCuenta(a) {
    cuenta = a;
    C.guardar('cuenta', a);
    usarCola(a);
    if (a) aplicarMarca(a);
  }

  // Colores y logo de la barbería (el color propio es Premium; el del cliente Premium manda en su app).
  function aplicarMarca(a) {
    const b = a && a.barberia;
    let color = null;
    if (b && b.color && tiene('barberia', 'colores', !!b.premium)) color = b.color;
    if (a && a.color && (colorPremium(a) || C.COLORES_LIBRES.includes(a.color))) color = a.color;
    if (b && b.rubro && global.Rubro) global.Rubro.fijar(b.rubro);
    const base = (global.Rubro && global.Rubro.t('color')) || C.COLORES[0][1];  // 🌿 color de partida según el rubro
    C.aplicarColor(color || base);
    try { localStorage.setItem('barb:color', JSON.stringify(color || base).slice(1, -1)); } catch (e) { /* lleno */ }
    if (b) recordarBarberia({ codigo: b.codigo, nombre: b.nombre, logo: b.logo, whatsapp: b.whatsapp, color: b.premium ? b.color : null, rubro: b.rubro });
    // 🌿 Login sin pestañas: este celular recuerda el rubro de cada correo que entró (solo aquí, nunca se pregunta al servidor).
    if (a && a.email && b && b.rubro) { const m = C.leer('correos', {}) || {}; const k = String(a.email).toLowerCase(); if (m[k] !== b.rubro) { m[k] = b.rubro; C.guardar('correos', m); } }
  }

  // Todos los colores y el personalizado: cliente Premium, equipo de barbería Premium o el admin.
  const colorPremium = (a) => !!(a && (a.is_admin || (a.role === 'client' ? tiene('cliente', 'colores', a.is_premium) : tiene('barberia', 'colores', !!(a.barberia && a.barberia.premium)))));

  // La barbería queda recordada en el celular: su logo y su WhatsApp aparecen en el inicio de sesión.
  function recordarBarberia(info) { if (info && info.codigo) C.guardar('local', info); }
  const barberiaLocal = () => C.leer('local', null);

  // 🌐 Dominio propio (paso 6): en el dominio de una tienda, esa tienda queda como la del celular (logo, nombre, rubro)
  // y la marca/título/manifest llevan su nombre. Host desconocido → null y la marca sigue siendo Reservaki.
  function usarTienda(t) {
    if (!t || !t.codigo) return;
    recordarBarberia({ codigo: t.codigo, nombre: t.nombre, logo: t.logo, whatsapp: t.whatsapp, color: t.color, rubro: t.rubro });
    if (global.Rubro && t.rubro) global.Rubro.fijar(t.rubro);
    C.aplicarTienda();
  }
  const tiendaDominio = (async () => {
    const h = C.hostPropio();
    if (!h || !sb) return null;
    let t = C.tienda();
    if (t) usarTienda(t);
    try { t = await rpc('tienda_por_dominio', { p_host: h }); } catch (e) { return t; }  // sin red: lo guardado
    C.guardar('dom:' + h, t || null);
    if (t) usarTienda(t); else C.aplicarTienda();
    return t || null;
  })();

  async function refrescar() {
    if (!sb) return null;
    const { data } = await sb.auth.getSession();
    if (!data.session) { guardarCuenta(null); return null; }
    try {
      const a = await rpc('mi_cuenta');
      if (!a) { guardarCuenta(null); return null; }
      a.revisado = Date.now();
      guardarCuenta(a);
      return a;
    } catch (e) {
      // Sin internet: usamos la copia guardada (máx. 3 días).
      if (cuenta && cuenta.id === data.session.user.id && Date.now() - (cuenta.revisado || 0) < 3 * 864e5) { usarCola(cuenta); return cuenta; }
      throw e;
    }
  }

  const PAGINAS = { admin: 'admin/', socio: 'admin/', owner: 'equipo/', barber: 'equipo/', client: 'cliente/' };
  const paginaDe = (rol) => PAGINAS[rol] || '';

  // Al abrir cada página: exige sesión y el rol correcto.
  async function exigir(roles) {
    let a = null;
    try { a = await refrescar(); } catch (e) { a = cuenta; usarCola(a); }
    try { await ajustes(); } catch (e) { /* usa la copia guardada */ }
    if (!a) { location.replace(C.raiz()); return new Promise(() => {}); }
    if (roles && !roles.includes(a.role)) { location.replace(C.raiz() + paginaDe(a.role)); return new Promise(() => {}); }
    if (a.suspended) {
      document.body.innerHTML = '<main><div class="card centro" style="margin-top:20vh"><div style="font-size:48px">⛔</div><h2 style="justify-content:center">Cuenta suspendida</h2>' +
        '<p class="muted">Comunícate con ' + (a.role === 'client' ? global.Cuenta.t('tu_negocio') : 'CodeFix') + '.</p><button id="salirS" class="gris">Cerrar sesión</button></div></main>';
      document.getElementById('salirS').onclick = async () => { await salir(); location.replace(C.raiz()); };
      return new Promise(() => {});
    }
    sincronizarPush();
    // Núcleo (ayuda.js): cabecera común [campana][FREE/PRO][foto], menú de la cuenta, ayuda y sensación Premium.
    const adm = a.role === 'admin' || a.role === 'socio';
    window.CFX_AYUDA_PEND = Object.assign(window.CFX_AYUDA_PEND || {}, { rpc, app: 'barberia', nombre: C.marcaNombre(), admin: adm, equipo_redes: ['owner', 'barber'].includes(a.role), socio: a.role === 'socio', premium: !!a.is_premium, id: a.id, hasta: a.premium_until,
      nombre: a.nombre, email: a.email, foto: a.foto || null, cuenta: adm ? '#cuenta' : '#perfil', panel: adm && !/\/admin\//.test(location.pathname) ? C.raiz() + 'admin/' : null,
      salir: async () => { await salir(); location.replace(C.raiz()); },
      // 🔔 G20: la campana abre la ventana de avisos del núcleo (deslizar = borrar; tocar = texto completo con ‹ ›). "Enviados" sigue en Más → Avisos.
      avisos: {
        lista: async () => ((await rpc('mis_avisos')) || []).map((x) => ({ id: x.id, titulo: x.titulo, cuerpo: x.cuerpo, de: x.de, fecha: x.created_at, leido: !!x.visto_at,
          url: !x.url || x.url === 'actualizar' ? '' : /^https?:/.test(x.url) ? x.url : '#' + x.url })),
        leer: async (id) => { await rpc('marcar_vistos', { p_ids: [id] }); if (window.Avisos) window.Avisos.actualizar(); },
        borrar: async (id) => { await rpc('ocultar_aviso', { p_id: id }); if (window.Avisos) window.Avisos.actualizar(); },
        limpiar: async () => { await rpc('limpiar_avisos'); if (window.Avisos) window.Avisos.actualizar(); }
      } });
    if (window.CFX_AYUDA) window.CFX_AYUDA.iniciar(window.CFX_AYUDA_PEND);
    return a;
  }

  async function entrar(email, clave) {
    const pw = () => sb.auth.signInWithPassword({ email: email.trim().toLowerCase(), password: clave });  // G32 f: 3 claves malas → enlace al correo
    const { error } = await (global.CFX_QR ? global.CFX_QR.clave(email, pw) : pw());
    if (error) throw new Error(error.code === 'cfx_bloqueado' ? error.message : amigable(error));
    const a = await refrescar();
    sincronizarPush();
    return a;
  }

  async function salir() {
    try { const s = await suscripcionActual(); if (s) await rpc('quitar_push', { p_endpoint: s.endpoint }); } catch (e) { /* sin red */ }
    try { await sb.auth.signOut(); } catch (e) { /* sin red */ }
    guardarCuenta(null);
  }

  async function cambiarClave(nueva) {
    if (String(nueva || '').length < 6) throw new Error('La clave debe tener al menos 6 caracteres');
    const { error } = await sb.auth.updateUser({ password: nueva });
    if (error) throw new Error(amigable(error));
    await rpc('clave_cambiada');
  }

  /* ---------- Función del servidor (crear cuentas, restablecer claves) ---------- */
  async function funcion(body) {
    const { data, error } = await sb.functions.invoke('enviar', { body });
    if (error) {
      let st = 0;
      try { st = error.context && error.context.status; } catch (e) { /* nada */ }
      if (error.name === 'FunctionsFetchError') throw new Error('No se pudo conectar con la función "enviar". Revisa que esté creada en Supabase (guía, paso 4).');
      if (st === 404) throw new Error('Falta crear la función "enviar" en Supabase (guía, paso 4).');
      if (st === 401) throw new Error('En la función "enviar" apaga "Verify JWT" (guía, paso 4).');
      throw new Error('La función "enviar" falló' + (st ? ' (' + st + ')' : ''));
    }
    if (!data || data.ok === false) throw new Error((data && data.error) || 'No se pudo completar');
    return data;
  }
  const crearUsuario = (d) => funcion({ accion: 'crear_usuario', email: d.email, password: d.clave, nombre: d.nombre, tipo: d.tipo, telefono: d.telefono, barberia: d.barberia, rubro: d.rubro });
  const restablecerClave = (id, clave) => funcion({ accion: 'restablecer_clave', id, password: clave });
  const probarServidor = () => funcion({ accion: 'ping' });
  const despertarEnvios = () => { if (sb) sb.functions.invoke('enviar', { body: {} }).catch(() => {}); };

  // Clave genérica fácil de dictar (Corte + 4 números): al crear la cuenta o al restablecerla.
  function claveNueva() {
    const r = crypto.getRandomValues(new Uint32Array(2));
    return 'Corte' + String(1000 + (r[0] % 9000));
  }
  function mensajeAcceso(d) {
    const link = C.raiz() + (d.codigo ? '?b=' + d.codigo + '&entrar=1' : '');
    return 'Hola ' + d.nombre + ' 👋\n' + (d.nuevo === false ? 'Te restablecimos la clave de ' : 'Te creamos tu cuenta en ') + (d.barberia || 'la app') + ' ' + global.Cuenta.t('emoji') + '\n\n' +
      '📲 Entra aquí e instálala: ' + link + '\n' + (d.email ? '👤 Correo: ' + d.email + '\n' : '') + '🔑 Clave: ' + d.clave + '\n\n' +
      'Al entrar, cámbiala en 👤 Mi perfil por una que recuerdes.';
  }

  /* ---------- Push ---------- */
  function b64aBytes(b64) {
    const p = '='.repeat((4 - (b64.length % 4)) % 4);
    const raw = atob((b64 + p).replace(/-/g, '+').replace(/_/g, '/'));
    return Uint8Array.from(raw, (c) => c.charCodeAt(0));
  }
  const pushPosible = () => 'serviceWorker' in navigator && 'PushManager' in global && 'Notification' in global;
  const esIOS = () => /iPhone|iPad|iPod/.test(navigator.userAgent);
  const instalada = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;

  async function suscripcionActual() {
    if (!pushPosible() || Notification.permission !== 'granted') return null;
    const reg = await navigator.serviceWorker.getRegistration();
    return reg && reg.pushManager ? reg.pushManager.getSubscription() : null;
  }
  async function activarPush() {
    if (!pushPosible()) {
      throw new Error(esIOS() ? 'En iPhone primero instala la app: Compartir → "Agregar a inicio", y ábrela desde ahí.' : 'Este navegador no permite notificaciones');
    }
    const pub = await rpc('config_publica');
    if (!pub || !pub.vapid_public) throw new Error('El administrador aún no activa las notificaciones');
    if (await Notification.requestPermission() !== 'granted') throw new Error('Permiso de notificaciones denegado. Actívalo en los ajustes del navegador.');
    const reg = await navigator.serviceWorker.ready;
    const key = b64aBytes(pub.vapid_public);
    let sub = await reg.pushManager.getSubscription();
    if (sub) {
      const cur = sub.options && sub.options.applicationServerKey ? new Uint8Array(sub.options.applicationServerKey) : null;
      if (!cur || cur.length !== key.length || cur.some((b, i) => b !== key[i])) { await sub.unsubscribe(); sub = null; }
    }
    if (!sub) sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key });
    const s = sub.toJSON();
    await rpc('guardar_push', { p_endpoint: s.endpoint, p_p256dh: s.keys.p256dh, p_auth: s.keys.auth });
    return true;
  }
  // Si este celular ya tenía push, queda a nombre de la cuenta con sesión.
  async function sincronizarPush() {
    try {
      const sub = await suscripcionActual();
      if (!sub) return false;
      const s = sub.toJSON();
      await rpc('guardar_push', { p_endpoint: s.endpoint, p_p256dh: s.keys.p256dh, p_auth: s.keys.auth });
      return true;
    } catch (e) { return false; }
  }
  async function pushActivo() { try { return !!(await suscripcionActual()); } catch (e) { return false; } }

  /* ---------- Ajustes públicos del admin (precio, link de pago, WhatsApp) ---------- */
  async function ajustes() {
    try { const s = await rpc('ajustes_publicos'); C.guardar('ajustes', s); return s; }
    catch (e) { return C.leer('ajustes', {}); }
  }

  /* ---------- Planes Free / Premium (los edita el admin) ---------- */
  const PLANES_BASE = {
    barberia: { barberos: [3, 10], clientes: [40, 500], servicios: [8, 100], ofertas: [1, 50], precio: [0, 4900], prueba_dias: [0, 7],
      estadisticas: [0, 1], recordatorios: [0, 1], caja_reportes: [0, 1], colores: [0, 1], ofertas_vip: [0, 1], sellos: [0, 1], horario_barbero: [0, 1], vista_todos: [0, 1],
      fotos_servicios: [0, 1], servicios_barbero: [0, 1], editar_barberos: [0, 1], comisiones: [0, 1], resumen_mes: [0, 1], recuperar: [0, 1], recordar_wsp: [0, 1], cumpleanos: [0, 1] },
    cliente: { activas: [1, 3], dias: [14, 45], mensajes: [3, 0], precio: [0, 4900], prueba_dias: [0, 7],
      lista_espera: [0, 1], favorito: [0, 1], recordatorios: [0, 1], ofertas_vip: [0, 1], colores: [0, 1], prioridad: [0, 1] }
  };
  // Valor de un plan: plan('cliente', 'dias', true) → 45
  function plan(grupo, clave, premium) {
    const p = ((C.leer('ajustes', {}) || {}).planes || {})[grupo] || {};
    const v = p[clave];
    if (v && v[premium ? 'premium' : 'free'] !== undefined) return +v[premium ? 'premium' : 'free'];
    const b = (PLANES_BASE[grupo] || {})[clave];
    return b ? b[premium ? 1 : 0] : 0;
  }
  const limite = (que, premium) => plan(['activas', 'dias', 'mensajes'].includes(que) ? 'cliente' : 'barberia', que, premium);
  const grupoDe = (rol) => (rol === 'owner' ? 'barberia' : 'cliente');
  // Opciones sí/no del plan: tiene('barberia', 'estadisticas', true)
  const tiene = (grupo, clave, premium) => plan(grupo, clave, premium) > 0;
  // Lo que incluye el plan de la barbería de esta cuenta (dueño y barberos).
  // G39 🧩: o la barbería compró el módulo que lo trae (recordatorios, sellos, campañas = no vuelven + cumpleaños).
  // G53: módulos NUEVOS (espera, resenas…) NO vienen en Premium: los dice cuenta.barberia.sueltos (bar_sueltos en la base).
  const MODULO_DE = { recordatorios: 'recordatorios', recordar_wsp: 'recordatorios', sellos: 'sellos', recuperar: 'campanas', cumpleanos: 'campanas',
    espera: 'espera', resenas: 'resenas', antifalta: 'antifalta', portafolio: 'portafolio', giftcards: 'giftcards', membresia: 'membresia',
    productos: 'productos', agenda_redes: 'agenda_redes', otro_negocio: 'otro_negocio' };
  const NUEVOS = ['espera', 'resenas', 'antifalta', 'portafolio', 'giftcards', 'membresia', 'productos', 'agenda_redes', 'otro_negocio', 'cupones'];  // G188: + 🔀
  const barberiaTiene = (clave) => {
    const b = (cuenta && cuenta.barberia) || {};
    if (NUEVOS.includes(clave)) return !!(b.sueltos && b.sueltos[clave]);
    return tiene('barberia', clave, !!b.premium) || !!(b.modulos && b.modulos[MODULO_DE[clave]]);
  };
  // G53 👤: los clientes NO pagan. Todo cómodo gratis; lo que depende de un módulo, solo si SU barbería lo tiene.
  // (Quien ya pagó Premium de cliente lo conserva hasta que venza.)
  const clienteTiene = (clave) => {
    const prem = !!(cuenta && cuenta.is_premium);
    if (clave === 'lista_espera') return barberiaTiene('espera') || tiene('cliente', clave, prem);
    if (clave === 'recordatorios') return barberiaTiene('recordatorios') || tiene('cliente', clave, prem);
    if (['favorito', 'colores', 'ofertas_vip', 'prioridad'].includes(clave)) return true;
    return tiene('cliente', clave, prem);
  };

  /* ---------- Reglas, textos y links (los edita el admin) ---------- */
  const REGLAS_BASE = { minutos_pago: 10, minutos_devolucion: 10, horas_cancelacion: 24, dias_saldo: 90, dias_regalo: 30, dias_aviso: 3,
    dias_comprobantes: 30, dias_anuladas: 30, estrellas_lista_negra: 2, minutos_recordar_revision: 15, activas_invitado: 1,
    apartadas_max: 10, dias_prioridad: 3, dias_sin_volver: 45, descuento_3meses: 15, dias_referido: 30, registro_barberias: 1 };
  function regla(k) { const r = (C.leer('ajustes', {}) || {}).reglas || {}; return r[k] !== undefined ? +r[k] : REGLAS_BASE[k]; }
  // Texto editable con variables: texto('reserva_politica') → reemplaza {minutos}, {devolucion}, {horas}.
  function texto(k, def) {
    const t = ((C.leer('ajustes', {}) || {}).textos || {})[k] || def || '';
    return (global.Rubro ? Rubro.adaptar(t) : t).replace(/\{minutos\}/g, regla('minutos_pago')).replace(/\{devolucion\}/g, regla('minutos_devolucion')).replace(/\{horas\}/g, regla('horas_cancelacion'));
  }
  // Link de pago activo de Premium para un plan: { monto, url, texto }.
  function linkPremium(grupo) {
    const s = C.leer('ajustes', {}) || {};
    const l = (s.links_premium || {})[grupo];
    if (l && l['s' + (l.activo || 1)]) { const x = l['s' + (l.activo || 1)]; return { monto: x.monto != null ? +x.monto : plan(grupo, 'precio', true), url: x.url || '', texto: x.texto || '' }; }
    return { monto: plan(grupo, 'precio', true), url: s['link_pago_' + grupo] || s.link_pago || '', texto: '' };
  }
  // v2.1: link opcional para pagar 3 meses por adelantado: { url, texto, monto, descuento } (null si no está disponible).
  function linkTrimestral(grupo) {
    const d = regla('descuento_3meses');
    if (!(d > 0)) return null;
    const l = ((C.leer('ajustes', {}) || {}).links_premium || {})[grupo] || {};
    const t = l.trimestral || {};
    return { url: t.url || '', texto: t.texto || '', descuento: d, monto: Math.round(linkPremium(grupo).monto * 3 * (100 - d) / 100) };
  }
  // v2.1: ¿se puede reservar este día? Los viernes y sábados con más de N días de anticipación son para clientes Premium.
  function prioridadBloquea(f, premium) {
    return false;  // G53: sin Premium de cliente no hay prioridad de viernes y sábados (antes: regla dias_prioridad)
  }
  function planInfo(grupo, nivel) { return (((C.leer('ajustes', {}) || {}).planes_info || {})[grupo] || {})[nivel] || {}; }

  // Crear cuenta de cliente desde el link o QR de su barbería (la base de datos rechaza cualquier otro registro).
  async function registrarse(d) {
    if (!sb) throw new Error('Falta configurar el servidor');
    if (String(d.clave || '').length < 6) throw new Error('La clave debe tener al menos 6 caracteres');
    const { data, error } = await sb.auth.signUp({ email: d.email.trim().toLowerCase(), password: d.clave,
      options: { data: { rol: 'cliente', barberia: d.codigo, nombre: d.nombre, telefono: d.telefono } } });
    if (error) {
      const m = amigable(error);
      if (/registered|already/i.test(m)) throw new Error(yaTiene(d));
      if (/signups not allowed|Signups not allowed/i.test(m)) throw new Error(global.Cuenta.t('El_negocio') + ' aún no habilita las cuentas nuevas. Puedes reservar sin cuenta.');
      if (/Database error/i.test(m)) throw new Error('No se pudo crear la cuenta. Revisa tu nombre y WhatsApp, o reserva sin cuenta.');
      throw new Error(m);
    }
    if (data.user && Array.isArray(data.user.identities) && !data.user.identities.length) throw new Error(yaTiene(d));  // correo ya registrado (Supabase no lo dice)
    if (!data.session) return { confirmar: true };
    return { cuenta: await refrescar() };
  }

  // v2.1: crear una barbería desde el link o QR de registro (el servidor la crea con sus días de regalo).
  // 🔀 Mismo correo para barbería y spa: el segundo negocio se abre desde la cuenta que ya existe.
  const yaTiene = (d) => 'Ese correo ya tiene cuenta. Entra con tu clave y abre tu ' + (d.rubro === 'spa' ? 'spa' : 'barbería') + ' en Más → 🔀 Mis negocios (módulo 🔀 Barbería + Spa: tu plan y tus módulos sirven para los dos).';
  async function registrarBarberia(d) {
    if (!sb) throw new Error('Falta configurar el servidor');
    if (String(d.clave || '').length < 6) throw new Error('La clave debe tener al menos 6 caracteres');
    const { data, error } = await sb.auth.signUp({ email: d.email.trim().toLowerCase(), password: d.clave,
      options: { emailRedirectTo: volverCorreo(d.rubro), data: { rol: 'barberia', barberia: d.barberia, nombre: d.nombre, telefono: d.telefono, ref: d.ref || '', rubro: d.rubro === 'spa' ? 'spa' : 'barberia' } } });
    if (error) {
      const m = amigable(error);
      if (/registered|already/i.test(m)) throw new Error(yaTiene(d));
      if (/signups not allowed/i.test(m)) throw new Error('El registro aún no está habilitado. Escríbele a CodeFix.');
      if (/Database error/i.test(m)) throw new Error('No se pudo crear ' + global.Cuenta.t('el_negocio') + '. Revisa los datos o intenta más tarde (el registro puede estar cerrado).');
      throw new Error(m);
    }
    // Correo ya registrado (p. ej. tiene barbería y crea un spa): Supabase no da error ni manda correo; avisamos en vez de "Revisa tu correo".
    if (data.user && Array.isArray(data.user.identities) && !data.user.identities.length) throw new Error(yaTiene(d));
    if (!data.session) return { confirmar: true };
    return { cuenta: await refrescar() };
  }
  // Link del correo de verificación: vuelve a esta app (y a su dominio) y abre "Entrar" en el rubro correcto.
  const volverCorreo = (rubro) => C.raiz() + '?entrar=1' + (rubro === 'spa' ? '&rubro=spa' : '');
  // 📧 Reenviar el correo de verificación (no llegó, se fue a spam o venció).
  async function reenviarVerificacion(email, rubro) {
    if (!sb) throw new Error('Falta configurar el servidor');
    const { error } = await sb.auth.resend({ type: 'signup', email: String(email || '').trim().toLowerCase(), options: { emailRedirectTo: volverCorreo(rubro) } });
    if (error) throw new Error(amigable(error));
  }
  // Links para compartir la app (cada perfil tiene el suyo).
  const linkRegistro = (ref, rubro) => { const q = []; if (ref) q.push('ref=' + encodeURIComponent(ref)); if (rubro === 'spa') q.push('rubro=spa'); return C.raiz() + 'registro/' + (q.length ? '?' + q.join('&') : ''); };
  const linkBarberia = (codigo, barbero) => C.raiz() + 'b/?b=' + encodeURIComponent(codigo) + (barbero ? '&con=' + encodeURIComponent(barbero) : '');

  /* ---------- Actualizaciones con botón ---------- */
  const mayor = (a, b) => {
    const x = String(a).split('.').map(Number), y = String(b).split('.').map(Number);
    for (let i = 0; i < Math.max(x.length, y.length); i++) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0);
    return false;
  };
  async function revisarActualizacion() {
    let nueva = '';
    try { nueva = String((await (await fetch(C.raiz() + 'version.json', { cache: 'no-store' })).json()).version); } catch (e) { return; }
    if (!nueva || !mayor(nueva, C.version)) return;
    const s = await ajustes();
    const lib = s.version_liberada || '';
    const admin = !!(cuenta && cuenta.is_admin);
    if (!admin && (!lib || mayor(nueva, lib))) return;
    // G36 · núcleo: el admin (y el socio) la recibe sola apenas se publica; los usuarios, al liberarla, con el botón "🔄 Actualizar".
    if (global.CodeFixAuto && (admin || (lib && !mayor(nueva, lib)))) { global.CodeFixAuto(nueva, () => actualizarAhora(), { admin }); return; }
    if (document.getElementById('bUpd')) return;
    const d = document.createElement('div');
    d.className = 'banner oscuro'; d.id = 'bUpd';
    d.innerHTML = '<div class="grow"><b>🔄 Hay una versión nueva</b><br><span class="chico">Tienes la v' + C.version + ' · Nueva: v' + nueva +
      (admin && (!lib || mayor(nueva, lib)) ? ' (solo tú: pruébala y libérala en Ajustes → Versión)' : '') + '</span></div><button class="small">Actualizar</button>';
    d.querySelector('button').onclick = (ev) => actualizarAhora(ev.target);
    (document.querySelector('main') || document.body).prepend(d);
    // Llegó desde el push "Nueva versión": se actualiza sola.
    if (location.hash === '#actualizar') actualizarAhora(d.querySelector('button'));
  }
  async function actualizarAhora(btn) {
    if (btn) { btn.disabled = true; btn.textContent = 'Actualizando…'; }
    C.toast('🔄 Actualizando la app…', 8000);
    const reg = 'serviceWorker' in navigator && await navigator.serviceWorker.getRegistration();
    const sw = reg && (reg.active || reg.waiting || reg.installing);
    if (sw) await new Promise((ok) => { const ch = new MessageChannel(); ch.port1.onmessage = ok; sw.postMessage({ tipo: 'actualizar' }, [ch.port2]); setTimeout(ok, 30000); });
    if (location.hash === '#actualizar') history.replaceState(null, '', location.pathname);
    location.reload();
  }

  // Ir a lo que indica un aviso ("horas", "agenda?r=…", "chat?con=…", "plan"…), en la página del rol.
  function irA(url) {
    if (!url) return;
    if (url === 'actualizar') {
      const b = document.querySelector('#bUpd button');
      if (b) actualizarAhora(b); else C.toast('✅ Ya tienes la última versión');
      return;
    }
    if (/^https?:/.test(url)) { open(url, '_blank'); return; }
    const pag = paginaDe(cuenta && cuenta.role);
    const destino = C.raiz() + pag + '#' + url;
    if (location.pathname.endsWith('/' + pag) || location.pathname.endsWith('/' + pag + 'index.html')) location.hash = url;
    else location.href = destino;
  }

  // La notificación tocada con la app abierta: ir directo a lo que corresponde.
  if ('serviceWorker' in navigator) {
    navigator.serviceWorker.addEventListener('message', (e) => { if (e.data && e.data.tipo === 'ir') irA(e.data.url); });
  }

  global.Cuenta = {
    listo, sb, rpc, refrescar, exigir, entrar, salir, cambiarClave, crearUsuario, restablecerClave, probarServidor, despertarEnvios,
    claveNueva, mensajeAcceso, activarPush, sincronizarPush, pushActivo, pushPosible, esIOS, instalada, ajustes, revisarActualizacion,
    recordarBarberia, barberiaLocal, tiendaDominio, paginaDe, irA, aplicarMarca, amigable, colorPremium, plan, limite, grupoDe,
    tiene, barberiaTiene, clienteTiene, MODULO_DE, NUEVOS, regla, texto, linkPremium, linkTrimestral, prioridadBloquea, planInfo, registrarse,
    registrarBarberia, reenviarVerificacion, linkRegistro, linkBarberia,
    get cuenta() { return cuenta; },
    t: (k) => (global.Rubro ? global.Rubro.t(k) : k),  // 🌿 textos por rubro (shared/rubro.js)
    get rubro() { return global.Rubro ? global.Rubro.rubro : 'barberia'; },
    premium: () => !!(cuenta && cuenta.is_premium),
    barberiaPremium: () => !!(cuenta && cuenta.barberia && cuenta.barberia.premium)
  };
})(window);
