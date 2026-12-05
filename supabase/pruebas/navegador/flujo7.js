// v2.1 de punta a punta en un navegador real (base limpia: ./preparar.sh):
// admin: QR de registro y socio → socio entra (sin crear ni borrar) → barbería se registra sola con el link del socio →
// invita a otra barbería (referido) → cliente sin cuenta ve la duración real, cancela antes de la aprobación → "no llegó" →
// recordatorio por WhatsApp a los de mañana → resumen del mes → cliente con cuenta: compartir y abono Premium.
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('/opt/node22/lib/node_modules/playwright'); } })();
const { Pool } = require('pg');
const fs = require('fs');
const BASE = 'http://localhost:8787/';
const OUT = __dirname + '/capturas/7';
const IMG = __dirname + '/comprobante.png';
fs.mkdirSync(OUT, { recursive: true });
const pool = new Pool({ host: '/var/tmp/pgb', port: 54329, user: 'postgres', database: 'barberia_ui' });
const q = async (sql, v) => (await pool.query(sql, v)).rows;
const errores = [];
let n = 0;
const ok = (c, msg) => { if (!c) throw new Error('FALLO: ' + msg); console.log('OK:', msg); };

async function nuevaPagina(browser, quien) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, serviceWorkers: 'block', locale: 'es-CL', timezoneId: 'America/Santiago' });
  await ctx.addInitScript(() => { window.CFX_SIN_HOLA = true; });  // sin la ventana de términos del núcleo (aceptarlos no es parte de este flujo)
  const p = await ctx.newPage();
  p.on('pageerror', (e) => errores.push(quien + ' pageerror: ' + e.message + ' ' + (e.stack || '').split('\n').slice(0, 3).join(' | ')));
  p.on('console', (m) => { if (m.type() === 'error' && !/favicon|404|400|Failed to load resource/.test(m.text())) errores.push(quien + ' console: ' + m.text()); });
  p.on('dialog', (d) => d.accept());
  return p;
}
const foto = async (p, nombre) => p.screenshot({ path: OUT + '/' + String(++n).padStart(2, '0') + '-' + nombre + '.png', fullPage: true });
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
async function entrar(p, email, clave) {
  await p.goto(BASE + '?entrar=1');
  await p.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
  await p.fill('#email', email);
  await p.fill('#clave', clave);
  await p.click('#bEntrar');
  await p.waitForSelector('nav.tabs', { timeout: 15000 });
  await esperar(900);
  await cerrarHojas(p); // recorrido inicial
}
// Más ya no tiene filas [data-s] (G113: páginas que se deslizan): se abre cada sección por su ruta (#servicios, #links…).
async function abrir(p, s) { await cerrarHojas(p); await p.evaluate((x) => { location.hash = '#' + x; }, s); await esperar(900); }
async function cerrarHojas(p) {
  for (let i = 0; i < 4; i++) { const c = await p.$('.sheet .cerrar'); if (!c) break; await c.click(); await esperar(250); }
  // G113: las secciones de Más abren en hojas del núcleo (.cfx-hoja-m): ✕ / ← Volver hasta cerrarlas todas.
  for (let i = 0; i < 4; i++) { const x = await p.$('.cfx-hoja-m:not(.cfx-hm-sale):not(.cfx-hm-tapada) .cfx-hm-x'); if (!x) break; await x.click(); await esperar(300); }
  // La barra de abajo del núcleo se esconde al bajar (cfx-barra-oculta): arriba de nuevo para poder tocar las pestañas.
  if (await p.evaluate(() => scrollY > 0)) { await p.evaluate(() => scrollTo(0, 0)); await esperar(400); }
}
const claveDeHoja = async (p) => /Clave: (\S+)/.exec(await p.inputValue('.sheet textarea'))[1];
async function subirFoto(p, boton) {
  const [fc] = await Promise.all([p.waitForEvent('filechooser'), p.click(boton)]);
  await fc.setFiles(IMG);
  await esperar(600);
}
async function texto(p) { return p.evaluate(() => document.body.innerText); }
const raizLocal = (u) => u.replace(/^https?:\/\/[^/]+\//, BASE);

// G34: el panel del admin vive en el Centro de Mando (otra app): admin/ redirige allí. La prueba comprueba la redirección
// y hace lo que el admin hace en el CM con las MISMAS RPC/función, por HTTP contra el servidor simulado y con su sesión.
const CM = /^https:\/\/saas\.[^/]+\/admin\//;
async function adminApi(email, clave) {
  const r = await fetch(BASE + 'sb/auth/v1/token?grant_type=password', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ email, password: clave }) });
  const tok = (await r.json()).access_token;
  const post = async (ruta, body) => {
    const x = await fetch(BASE + 'sb' + ruta, { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + tok, apikey: 'x' }, body: JSON.stringify(body || {}) });
    const j = await x.json().catch(() => null);
    if (!x.ok) throw new Error(ruta + ': ' + (j && j.message));
    return j;
  };
  return { rpc: (fn, args) => post('/rest/v1/rpc/' + fn, args), funcion: (body) => post('/functions/v1/enviar', body) };
}

(async () => {
  const browser = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium', args: ['--no-sandbox'] }).catch(() => chromium.launch());
  try {
    // 1) Admin: al entrar va al Centro de Mando (admin/ ya no es su panel); crea un socio como lo hace el CM (misma función)
    const adm = await nuevaPagina(browser, 'admin');
    await adm.context().route(CM, (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>Centro de Mando</title><p>CM simulado</p>' }));
    await adm.goto(BASE + '?entrar=1');
    await adm.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
    await adm.fill('#email', 'juanjosuecastilloloyola@gmail.com');
    await adm.fill('#clave', 'admin123');
    await adm.click('#bEntrar');
    await adm.waitForURL(CM, { timeout: 15000 });
    ok(true, 'el admin que entra va al Centro de Mando (' + new URL(adm.url()).host + ')');
    const api = await adminApi('juanjosuecastilloloyola@gmail.com', 'admin123');
    const claveSocia = 'Corte5678';
    ok((await api.funcion({ accion: 'crear_usuario', email: 'socia@codefix.cl', password: claveSocia, nombre: 'Sofía Socia', tipo: 'socio', telefono: '+56955556666' })).ok, 'el admin crea un socio');
    ok((await api.rpc('admin_socios')).some((x) => x.nombre === 'Sofía Socia'), 'y lo ve en Socios');

    // 2) La socia entra al mismo panel, sin "+ Barbería", con su propio link de registro
    const soc = await nuevaPagina(browser, 'socia');
    await entrar(soc, 'socia@codefix.cl', claveSocia);
    ok(soc.url().includes('/admin/'), 'la socia entra al panel de CodeFix');
    await soc.waitForSelector('#cQrReg', { timeout: 15000 });
    await soc.click('#cQrReg');
    await soc.waitForSelector('.sheet input[readonly]');
    const linkSocia = await soc.inputValue('.sheet input[readonly]');
    ok(/registro\/\?ref=s-/.test(linkSocia), 'la socia tiene su link de registro: ' + linkSocia);
    await cerrarHojas(soc);
    await soc.click('nav.tabs [data-v="barberias"]');
    await soc.waitForSelector('#bNuevaB');
    ok(/Barbería/.test(await soc.textContent('#bNuevaB')) && !/QR/.test(await soc.textContent('#bNuevaB')), 'la socia también crea barberías (v2.2; el núcleo quita el «+» del texto)');
    await soc.click('nav.tabs [data-v="ajustes"]');
    await esperar(800);
    ok(!(await texto(soc)).includes('Quién te ayuda y qué puede hacer') && !(await texto(soc)).includes('Claves push y servidor'), 'la socia no ve Socios ni Notificaciones (Versión ya vive en el CM)');
    await foto(soc, 'socia-ajustes');

    // 3) Una barbería se registra sola con el link de la socia
    const own = await nuevaPagina(browser, 'dueño');
    await own.goto(raizLocal(linkSocia));
    await own.waitForSelector('#bRubBar', { timeout: 15000 });  // 🌿 paso 1: ¿Qué tienes?
    await own.click('#bRubBar');
    await own.waitForSelector('#bCrear', { timeout: 15000 });
    ok((await texto(own)).includes('Te invitó'), 'la página de registro muestra quién invita');
    await own.fill('#rB', 'Barbería La Navaja');
    await own.fill('#rN', 'Nico Dueño');
    await own.fill('#rT', '+56977778888');
    await own.fill('#rE', 'nico@navaja.cl');
    await own.fill('#rC', 'navaja123');
    await own.check('#rOk');
    await foto(own, 'registro-barberia');
    await own.click('#bCrear');
    await own.waitForURL(/\/equipo\//, { timeout: 15000 });
    await own.waitForSelector('nav.tabs');
    await esperar(1200);
    await cerrarHojas(own);
    const [nav] = await q("select b.*, s.email as socia from barberias b left join profiles s on s.id = b.socio_id where b.nombre = 'Barbería La Navaja'");
    ok(nav && nav.registro_solo && nav.socia === 'socia@codefix.cl', 'la barbería quedó registrada sola y a nombre de la socia');
    await own.waitForSelector('#cInvitar', { timeout: 10000 });
    await foto(own, 'dueno-inicio-nuevo');

    // 4) Invita a otra barbería (referido)
    await own.click('#cInvitar');
    await own.waitForSelector('.cfx-hoja-m:not(.cfx-hm-sale) .cfx-hm-zona input[readonly]');
    const linkRef = await own.inputValue('.cfx-hoja-m:not(.cfx-hm-sale) .cfx-hm-zona input[readonly]');
    ok(linkRef.endsWith('/registro/?ref=' + nav.codigo), 'el dueño tiene su link para invitar barberías');
    await foto(own, 'dueno-invita');
    const otra = await nuevaPagina(browser, 'otra');
    await otra.goto(raizLocal(linkRef));
    await otra.waitForSelector('#bRubBar', { timeout: 15000 });  // 🌿 el link de una barbería no fija rubro: pregunta ¿Qué tienes?
    await otra.click('#bRubBar');
    await otra.waitForSelector('#bCrear');
    ok((await texto(otra)).includes('Barbería La Navaja'), 'la invitada ve que la invitó La Navaja');
    await otra.fill('#rB', 'Barbería El Peine');
    await otra.fill('#rN', 'Pía');
    await otra.fill('#rT', '+56977779999');
    await otra.fill('#rE', 'pia@peine.cl');
    await otra.fill('#rC', 'peine123');
    await otra.check('#rOk');
    await otra.click('#bCrear');
    await otra.waitForURL(/\/equipo\//, { timeout: 15000 });
    ok((await q("select referida_por from barberias where nombre = 'Barbería El Peine'"))[0].referida_por === nav.id, 'la invitada queda como referida de La Navaja');
    await otra.close();

    // 5) Configurar: servicio, tiempos del dueño (descanso 20) y transferencia
    await abrir(own, 'servicios');
    await own.click('#bNuevoSer');
    await own.fill('.sheet [data-n]', 'Corte');
    await own.fill('.sheet [data-p]', '10000');
    await own.click('.sheet [data-dur="30"]');
    await own.click('.sheet [data-g]');
    await esperar(800);
    await abrir(own, 'tiempos');
    await own.waitForSelector('#tDesc');
    await own.selectOption('#tDesc', '20');
    await own.fill('[data-sv]', '40');
    await own.click('#bGuardarT');
    await esperar(800);
    await abrir(own, 'links');
    await own.waitForSelector('[data-pago="1"]');
    await own.fill('[data-pago="1"] [data-pm]', '4000');
    // G117: los datos de transferencia se escriben por campos (núcleo CodeFixVitrina.transferencia sobre #tTransf)
    await own.selectOption('.fo-tr [data-t="banco"]', { index: 1 });
    await own.selectOption('.fo-tr [data-t="tipo"]', 'CuentaRUT');
    await own.fill('.fo-tr [data-t="rut"]', '12.345.678-5');
    await own.fill('.fo-tr [data-t="titular"]', 'Juan Dueño');
    await own.fill('#tAbP', '0');
    await own.click('#bGuardarL');
    await esperar(900);
    ok((await q("select abono_premium from barberias where id = $1", [nav.id]))[0].abono_premium === 0, 'el dueño deja a los Premium sin abono');

    // 6) Cliente sin cuenta: ve lo que dura de verdad con el barbero, reserva, sube comprobante y cancela al tiro
    const inv = await nuevaPagina(browser, 'invitado');
    await inv.goto(BASE + 'b/?b=' + nav.codigo);
    await inv.waitForSelector('#reservar .serv', { timeout: 15000 });
    ok((await inv.textContent('#reservar .serv')).includes('40 min'), 'el servicio muestra lo que dura con este barbero (40, no 30)');
    await inv.click('#reservar .serv');
    await esperar(400);
    ok((await texto(inv)).includes('Tu cita dura ≈ 1 h con'), 'muestra la duración real con su descanso (40 + 20 = 1 h)');
    await foto(inv, 'invitado-duracion-real');
    let slot = await inv.$('#slots .slot:not([disabled])');
    for (let i = 1; !slot && i < 10; i++) { await inv.click('#tira .dia >> nth=' + i); await esperar(300); slot = await inv.$('#slots .slot:not([disabled])'); }
    await slot.click();
    await inv.waitForSelector('.sheet [data-n]');
    await inv.fill('.sheet [data-n]', 'Gabi Invitada');
    await inv.fill('.sheet [data-t]', '+56 9 1111 3333');
    await inv.click('.sheet [data-ok]');
    await inv.waitForURL(/\/r\/\?t=/, { timeout: 15000 });
    const token = new URL(inv.url()).searchParams.get('t');
    await subirFoto(inv, '[data-foto]');
    await inv.click('[data-enviar]');
    await inv.waitForSelector('text=Tu abono está en revisión', { timeout: 10000 });
    await inv.click('[data-cancelar]');
    await inv.click('.sheet [data-si]');
    await inv.waitForSelector('text=Primero revisa que le haya llegado tu transferencia', { timeout: 10000 });
    ok(true, 'el cliente ve que la devolución depende de que llegue su transferencia');
    await foto(inv, 'invitado-devolucion-por-verificar');

    // 7) El dueño: "devuélvelo solo si llegó" → No llegó
    await cerrarHojas(own);
    await own.click('nav.tabs [data-v="hoy"]');
    await own.waitForSelector('[data-nollego]', { timeout: 10000 });
    ok((await texto(own)).includes('devuélvelo solo si la transferencia llegó'), 'Inicio avisa que el abono no estaba aprobado');
    await foto(own, 'dueno-devolucion-sin-verificar');
    await own.click('[data-nollego]');
    await own.click('.sheet [data-si]');
    await own.waitForSelector('.sheet [data-w]', { timeout: 10000 });
    ok((await own.getAttribute('.sheet [data-w]', 'href')).startsWith('https://wa.me/56911113333'), 'se ofrece avisarle por WhatsApp que no llegó');
    await own.click('.sheet [data-no]');
    ok((await q('select devolucion from reservas where token = $1', [token]))[0].devolucion === 'no_llego', 'queda sin devolución');

    // 8) Recordar por WhatsApp a los de mañana (Premium; G95: ya no hay días de regalo, se le da Premium como si hubiera pagado)
    await q("update profiles set plan = 'premium', premium_until = now() + interval '30 days' where email = 'nico@navaja.cl'");
    await own.reload(); await own.waitForSelector('nav.tabs'); await esperar(900);
    await q(`insert into reservas (barberia_id, barbero_id, cliente_nombre, cliente_tel, inicio, fin, estado, servicios, total, abono, pagado_con, creada_por, confirmada_at)
      select b.id, b.owner_id, 'Mario Mañana', '922221111', ((now() at time zone 'America/Santiago')::date + 1 + time '12:00') at time zone 'America/Santiago',
             ((now() at time zone 'America/Santiago')::date + 1 + time '13:00') at time zone 'America/Santiago', 'agendada', '[{"nombre":"Corte"}]', 10000, 0, 'interno', null, now()
      from barberias b where b.id = $1`, [nav.id]);
    await cerrarHojas(own);
    await own.click('nav.tabs [data-v="agenda"]');
    await own.click('nav.tabs [data-v="hoy"]');
    await own.waitForSelector('[data-recordar]', { timeout: 10000 });
    const href = await own.getAttribute('[data-recordar]', 'href');
    ok(href.startsWith('https://wa.me/56922221111') && href.includes(encodeURIComponent('r/?t=')), 'recordatorio por WhatsApp con el link de su hora: ' + href.slice(0, 40) + '…');
    await foto(own, 'dueno-recordar-manana');

    // 9) Resumen del mes
    await own.waitForSelector('[data-ir-res]', { timeout: 10000 });
    await own.click('[data-ir-res]');
    await own.waitForSelector('#resZona .stats', { timeout: 10000 });
    ok((await texto(own)).includes('Ganaste') && !(await own.$('#resZona .borroso')), 'Premium: el resumen del mes muestra las ganancias');
    await foto(own, 'dueno-resumen-mes');
    // En Free, la plata se ve borrosa
    await q("update profiles set plan = 'free', premium_until = null where email = 'nico@navaja.cl'");
    await own.goto(BASE + 'equipo/#resumen');
    await own.waitForSelector('#resZona .borroso', { timeout: 15000 });
    ok(true, 'Free: la plata del resumen se ve borrosa (para que quiera Premium)');
    await foto(own, 'dueno-resumen-free-borroso');

    // 10) Admin (CM, misma RPC): se registraron solas, socia y referida
    const lb = await api.rpc('admin_barberias');
    const navaja = lb.find((x) => x.nombre === 'Barbería La Navaja'), peine = lb.find((x) => x.nombre === 'Barbería El Peine');
    ok(navaja && navaja.registro_solo && peine && peine.registro_solo && peine.referida === 'Barbería La Navaja' && navaja.socio === 'Sofía Socia · CodeFix',
      'el admin ve las barberías registradas solas, quién las trajo y su socio');

    // 11) v2.2: la socia elimina una barbería (escribiendo su nombre) y queda en el registro; el admin lo ve
    await soc.click('nav.tabs [data-v="barberias"]');
    await soc.waitForSelector('.barb-card');
    await soc.click('.barb-card:has-text("Barbería El Peine")');
    await soc.waitForSelector('.sheet [data-eliminar]', { timeout: 10000 });
    await soc.click('.sheet [data-eliminar]');
    await soc.waitForSelector('.sheet [data-v]');
    await soc.fill('.sheet [data-v]', 'Barbería El Peine');
    await soc.click('.sheet [data-si]');
    await esperar(1500);
    ok(!(await q("select 1 from barberias where nombre = 'Barbería El Peine'")).length && !(await q("select 1 from auth.users where email = 'pia@peine.cl'")).length,
      'la socia elimina una barbería completa (escribiendo su nombre)');
    ok((await api.rpc('admin_auditoria')).some((x) => /Eliminar barbería/.test(x.accion) && x.rol === 'socio' && x.quien === 'Sofía Socia · CodeFix'),
      'el admin ve en el registro lo que eliminó la socia y quién fue');
    // El dueño elimina un cliente con cuenta desde su ficha
    await q("insert into auth.users (email, raw_user_meta_data) values ('cli@navaja.cl', $1)", [JSON.stringify({ rol: 'cliente', barberia: nav.codigo, nombre: 'Cliente Borrable', telefono: '+56933332222' })]);
    await own.goto(BASE + 'equipo/#clientes');
    await own.waitForSelector('#lCli li', { timeout: 15000 });
    await own.click('#lCli li:has-text("Cliente Borrable")');
    await own.click('.sheet [data-eliminar]');
    await own.click('.sheet [data-si]');
    await esperar(1200);
    ok(!(await q("select 1 from profiles where email = 'cli@navaja.cl'")).length, 'el dueño elimina un cliente desde su ficha');

    ok(!errores.length, 'sin errores en el navegador' + (errores.length ? ':\n' + errores.join('\n') : ''));
    console.log('✅ FLUJO v2.1 COMPLETO');
  } catch (e) {
    console.error(e.message);
    if (errores.length) console.error(errores.join('\n'));
    process.exitCode = 1;
  } finally {
    await browser.close();
    await pool.end();
  }
})();
