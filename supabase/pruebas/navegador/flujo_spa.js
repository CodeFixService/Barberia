// 🌿 Rubro spa · paso 3 (base limpia: ./preparar.sh; node server.js &):
// login con pestañas 💈 Barbería | 🌿 Spa (misma cuenta, ?rubro=spa) → registro "¿Qué tienes?" → spa con servicios de fábrica de spa →
// barbería sigue igual → cliente desde /b/ del spa hereda el rubro sin preguntar.
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('/opt/node22/lib/node_modules/playwright'); } })();
const { Pool } = require('pg');
const fs = require('fs');
const BASE = 'http://localhost:8787/';
const OUT = __dirname + '/capturas/spa';
fs.mkdirSync(OUT, { recursive: true });
const pool = new Pool({ host: '/var/tmp/pgb', port: 54329, user: 'postgres', database: 'barberia_ui' });
const q = async (sql, v) => (await pool.query(sql, v)).rows;
const errores = [];
let n = 0;
const ok = (c, msg) => { if (!c) throw new Error('FALLO: ' + msg); console.log('OK:', msg); };
async function nuevaPagina(browser, quien) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, serviceWorkers: 'block', locale: 'es-CL', timezoneId: 'America/Santiago' });
  await ctx.addInitScript(() => { window.CFX_SIN_HOLA = true; });  // sin la ventana de términos del núcleo (su nombre de app es del paso 6)
  const p = await ctx.newPage();
  p.on('pageerror', (e) => errores.push(quien + ' pageerror: ' + e.message));
  p.on('console', (m) => { if (m.type() === 'error' && !/favicon|404|400|Failed to load resource/.test(m.text())) errores.push(quien + ' console: ' + m.text()); });
  p.on('dialog', (d) => d.accept());
  return p;
}
const foto = async (p, nombre) => p.screenshot({ path: OUT + '/' + String(++n).padStart(2, '0') + '-' + nombre + '.png', fullPage: true });
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
// Texto propio de la página: sin la franja "otras apps de CodeFix" del núcleo ni las pestañas del login.
const texto = (p) => p.evaluate(() => {
  const tabs = document.getElementById('lgRubro'), antes = tabs && tabs.style.display;
  if (tabs) tabs.style.display = 'none';
  const t = document.body.innerText.replace(/¿Conoces las otras apps de CodeFix\?[\s\S]*?Arrienda o publica/g, '');
  if (tabs) tabs.style.display = antes;
  return t;
});
async function cerrarHojas(p) { for (let i = 0; i < 4; i++) { const c = await p.$('.sheet .cerrar'); if (!c) break; await c.click(); await esperar(250); } }
async function registrar(p, url, boton, d) {
  await p.goto(BASE + url);
  if (boton) { await p.waitForSelector(boton, { timeout: 15000 }); await p.click(boton); }
  await p.waitForSelector('#bCrear', { timeout: 15000 });
  await p.fill('#rB', d.nombre); await p.fill('#rN', d.dueno); await p.fill('#rT', d.tel); await p.fill('#rE', d.email); await p.fill('#rC', 'clave123');
  await p.check('#rOk');
  await foto(p, 'registro-' + d.email.split('@')[0]);
  await p.click('#bCrear');
  await p.waitForURL(/\/equipo\//, { timeout: 15000 });
  await p.waitForSelector('nav.tabs');
  await esperar(1200); await cerrarHojas(p);
}

(async () => {
  const browser = await chromium.launch();
  try {
    // 1) Login sin tienda conocida: SIN pestañas, marca Reservaki (ícono reserva.svg) hasta reconocer el correo
    const lg = await nuevaPagina(browser, 'login');
    await lg.goto(BASE + '?entrar=1');
    await lg.waitForSelector('#cEntrar:not(.hidden)');
    ok(!(await lg.$('#lgRubro')), 'el login ya no tiene pestañas Barbería | Spa');
    let t = await texto(lg);
    ok(t.includes('Ingresa con tu correo y tu clave') && t.includes('¿Tienes un negocio?') && !/barber|💈|🌿/i.test(t), 'correo desconocido: textos neutros');
    ok(await lg.evaluate(() => document.documentElement.dataset.marca === 'neutra' && /reserva\.svg/.test(getComputedStyle(document.getElementById('lgLogo')).backgroundImage)), 'correo desconocido: ícono neutro');
    ok((await lg.title()).startsWith('Reservaki'), 'correo desconocido: título Reservaki');
    await foto(lg, 'login-neutro');
    await lg.goto(BASE + '?entrar=1&rubro=spa');
    await lg.waitForSelector('#cEntrar:not(.hidden)');
    t = await texto(lg);
    ok(t.includes('Ingresa con la cuenta que te dio tu spa') && t.includes('¿Tienes un spa?'), '?rubro=spa fuerza la marca del spa');
    ok((await lg.getAttribute('#lgRegistro', 'href')) === 'registro/?rubro=spa', 'el link de registro lleva el rubro');
    ok(await lg.evaluate(() => /reserva\.svg/.test(getComputedStyle(document.getElementById('lgLogo')).backgroundImage)), '4.08: el mismo ícono ✓ Reserva en el login del spa');
    await foto(lg, 'login-spa');

    // 2) Registro: primer paso "¿Qué tienes?" → spa
    const spa = await nuevaPagina(browser, 'spa');
    await spa.goto(BASE + 'registro/');
    await spa.waitForSelector('#bRubSpa');
    ok((await texto(spa)).includes('¿Qué tienes?') && !(await spa.$('#bCrear')), 'el registro parte preguntando qué tienes');
    await foto(spa, 'registro-paso1');
    await registrar(spa, 'registro/', '#bRubSpa', { nombre: 'Spa Armonía', dueno: 'Ana Dueña', tel: '+56911112222', email: 'ana@armonia.cl' });
    const [bs] = await q("select * from barberias where nombre = 'Spa Armonía'");
    ok(bs && bs.rubro === 'spa', 'el negocio quedó como spa');
    const [ns] = await q("select count(*)::int n, count(*) filter (where categoria = 'Masajes')::int m, count(*) filter (where nombre ilike '%corte%' or nombre ilike '%barba%')::int c from servicios where barberia_id = $1", [bs.id]);
    ok(ns.n >= 30 && ns.m > 0 && ns.c === 0, 'servicios de fábrica de spa (' + ns.n + ', masajes ' + ns.m + ', sin cortes)');
    t = await texto(spa);
    ok(!/barber|💈/i.test(t), 'el panel del spa no dice barbería');
    await foto(spa, 'spa-inicio');

    // 3) Registro desde el login en Spa (?rubro=spa) salta el paso 1; barbería por el paso 1 queda barbería
    const sp2 = await nuevaPagina(browser, 'spa2');
    await sp2.goto(BASE + 'registro/?rubro=spa');
    await sp2.waitForSelector('#bCrear');
    ok((await texto(sp2)).includes('Tienes un spa'), '?rubro=spa entra directo a los datos del spa (con "cambiar")');
    ok((await sp2.$$('footer.marca')).length === 1, 'una sola marca al pie');
    await sp2.click('#bCambiarRubro'); await sp2.waitForSelector('#bRubBar');
    ok(true, '"cambiar" vuelve a ¿Qué tienes?');
    const bar = await nuevaPagina(browser, 'barberia');
    await bar.evaluate(() => 0);
    await registrar(bar, 'registro/', '#bRubBar', { nombre: 'Barbería Filo', dueno: 'Beto Dueño', tel: '+56933334444', email: 'beto@filo.cl' });
    const [bb] = await q("select * from barberias where nombre = 'Barbería Filo'");
    ok(bb && bb.rubro === 'barberia', 'la barbería quedó como barbería');
    const [nb] = await q("select count(*) filter (where categoria = 'Cortes')::int c, count(*) filter (where categoria = 'Masajes')::int m from servicios where barberia_id = $1", [bb.id]);
    ok(nb.c > 0 && nb.m === 0, 'servicios de fábrica de barbería');
    ok((await texto(bar)).includes('barber'), 'el panel de la barbería sigue diciendo barbería');

    // 4) Cliente desde /b/ del spa: crea su cuenta sin que se le pregunte el rubro y lo hereda
    await q("update barberias set registro = true where id = $1", [bs.id]).catch(() => {});
    const cli = await nuevaPagina(browser, 'cliente');
    await cli.goto(BASE + 'b/?b=' + bs.codigo);
    await cli.waitForSelector('#bCuenta', { timeout: 15000 });
    await cli.click('#bCuenta');
    await cli.waitForSelector('.sheet [data-ok]');
    ok(!(await cli.$('.sheet [data-rubro], .sheet #bRubSpa')), 'al cliente no se le pregunta el rubro');
    await cli.fill('.sheet [data-n]', 'Carla Cliente'); await cli.fill('.sheet [data-t]', '+56955556666');
    await cli.fill('.sheet [data-e]', 'carla@mail.cl'); await cli.fill('.sheet [data-c]', 'clave123');
    await cli.click('.sheet [data-ok]');
    await cli.waitForURL(/\/cliente\//, { timeout: 15000 });
    await esperar(1500); await cerrarHojas(cli);
    const [pc] = await q("select p.role, b.rubro from profiles p join barberias b on b.id = p.barberia_id where p.email = 'carla@mail.cl'");
    ok(pc && pc.role === 'client' && pc.rubro === 'spa', 'la clienta quedó en el spa');
    t = await texto(cli);
    ok(!/barber|💈/i.test(t), 'el inicio de la clienta habla de spa');
    await foto(cli, 'cliente-spa');
    // Al volver al login en ese celular: sin pestañas, con la marca del spa
    await cli.evaluate(() => Cuenta.salir && Cuenta.salir()).catch(() => {});
    await esperar(500);
    await cli.goto(BASE + '?entrar=1');
    await cli.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 }).catch(() => {});
    if (await cli.isVisible('#cEntrar')) {
      ok((await texto(cli)).includes('Spa Armonía'), 'el login muestra el nombre del spa');
      await foto(cli, 'login-tienda-spa');
    }
    // 5) Correo reconocido: en un celular donde Ana ya entró (sin tienda recordada), al escribir su correo el login toma el spa
    await spa.evaluate(() => { localStorage.removeItem('barb:local'); });
    await spa.evaluate(() => Cuenta.salir && Cuenta.salir()).catch(() => {});
    await esperar(400);
    await spa.evaluate(() => { localStorage.removeItem('barb:local'); });
    await spa.goto(BASE + '?entrar=1'); await spa.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
    await spa.fill('#email', 'otro@correo.cl'); await esperar(200);
    ok(await spa.evaluate(() => document.documentElement.dataset.marca === 'neutra'), 'un correo que no entró aquí: marca neutra');
    await spa.fill('#email', 'Ana@Armonia.cl'); await esperar(300);
    ok(await spa.evaluate(() => !document.documentElement.dataset.marca && Rubro.rubro === 'spa' && /reserva\.svg/.test(getComputedStyle(document.getElementById('lgLogo')).backgroundImage)), 'su correo: marca del spa con el ícono ✓ Reserva');
    ok((await texto(spa)).includes('tu spa'), 'su correo: textos del spa');
    ok(await spa.evaluate(() => [...document.querySelectorAll('link[rel="icon"][type="image/svg+xml"]')].every((l) => /reserva\.svg/.test(l.href))), 'favicon ✓ Reserva');
    const man = await spa.evaluate(async () => (await (await fetch(document.querySelector('link[rel="manifest"]').href)).json()).icons.map((i) => i.src).join(' '));
    ok(/icon-192\.png/.test(man) && /icon-maskable-512\.png/.test(man) && !/icon-spa/.test(man), '4.08: la app instalada usa el ícono ✓ Reserva (sin ícono por rubro)');
    await foto(spa, 'login-correo-spa');
    ok(!errores.length, 'sin errores en consola: ' + errores.join(' · '));
    console.log('✅ flujo_spa: todo bien');
  } catch (e) { console.error(e.message); console.error(errores.join('\n')); process.exitCode = 1; }
  finally { await browser.close(); await pool.end(); }
})();
