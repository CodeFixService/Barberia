// 🔀 Un correo, varios negocios (bd 3.38; después de flujo_spa.js, misma base): la dueña del spa abre su barbería desde
// Más → Mis negocios, al entrar elige a cuál, y en el spa (inactivo) se sigue pudiendo reservar con ella.
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('/opt/node22/lib/node_modules/playwright'); } })();
const { Pool } = require('pg');
const fs = require('fs');
const BASE = 'http://localhost:8787/';
const OUT = __dirname + '/capturas/g_negocios';
fs.mkdirSync(OUT, { recursive: true });
const pool = new Pool({ host: '/var/tmp/pgb', port: 54329, user: 'postgres', database: 'barberia_ui' });
const q = async (sql, v) => (await pool.query(sql, v)).rows;
const errores = [];
let n = 0;
const ok = (c, msg) => { if (!c) throw new Error('FALLO: ' + msg); console.log('OK:', msg); };
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
const foto = async (p, nombre) => p.screenshot({ path: OUT + '/' + String(++n).padStart(2, '0') + '-' + nombre + '.png', fullPage: true });
async function cerrarHojas(p) {
  for (let i = 0; i < 4; i++) { const c = await p.$('.sheet .cerrar'); if (!c) break; await c.click(); await esperar(250); }
  for (let i = 0; i < 4; i++) { const x = await p.$('.cfx-hoja-m:not(.cfx-hm-sale):not(.cfx-hm-tapada) .cfx-hm-x'); if (!x) break; await x.click(); await esperar(300); }
}
async function entrarComo(p, email) {
  await p.goto(BASE + '?entrar=1'); await p.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
  await p.fill('#email', email); await p.fill('#clave', 'clave123'); await p.click('#bEntrar');
}

(async () => {
  const browser = await chromium.launch();
  try {
    const [spa] = await q("select * from barberias where nombre = 'Spa Armonía'");
    ok(spa, 'parte de lo que dejó flujo_spa.js');
    await q("update profiles set barberia_id = $1 where id = $2", [spa.id, spa.owner_id]);
    await q("delete from barberias where owner_id = $1 and id <> $2", [spa.owner_id, spa.id]);
    const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, serviceWorkers: 'block', locale: 'es-CL', timezoneId: 'America/Santiago' });
    await ctx.addInitScript(() => { window.CFX_SIN_HOLA = true; });
    const p = await ctx.newPage();
    p.on('pageerror', (e) => errores.push('pageerror: ' + e.message));
    p.on('dialog', (d) => d.accept());

    // 1) Con un solo negocio entra directo
    await entrarComo(p, 'ana@armonia.cl');
    await p.waitForURL(/\/equipo\//, { timeout: 15000 }); await p.waitForSelector('nav.tabs'); await esperar(900); await cerrarHojas(p);
    ok(true, 'con un solo negocio entra directo (sin preguntar)');

    // 2) Más → 🔀 Mis negocios → abre su barbería con el mismo correo
    await p.evaluate(() => { location.hash = '#negocios'; }); await p.waitForSelector('#bNgCrear', { timeout: 15000 }); await esperar(400);
    ok((await p.textContent('body')).includes('Abre tu barbería'), 'Mis negocios ofrece abrir la barbería');
    await foto(p, 'mis-negocios');
    await p.fill('#ngNom', 'Barbería de Ana');
    await p.evaluate(() => document.getElementById('bNgCrear').click());
    await p.waitForFunction(() => /Barbería de Ana/.test(document.body.innerText), null, { timeout: 15000 }); await esperar(900); await cerrarHojas(p);
    const [bb] = await q("select * from barberias where nombre = 'Barbería de Ana'");
    ok(bb && bb.rubro === 'barberia' && bb.owner_id === spa.owner_id, 'se creó la barbería con el mismo dueño');
    ok((await q('select count(*)::int c from servicios where barberia_id = $1', [bb.id]))[0].c > 20, 'trae los servicios de fábrica de barbería');
    ok(await p.evaluate(() => Rubro.rubro === 'barberia'), 'quedó dentro de la barbería (textos y marca de barbería)');
    await foto(p, 'dentro-barberia');

    // 3) /b/ del spa (negocio inactivo): la dueña sigue saliendo para reservar
    const pub = await ctx.newPage();
    await pub.goto(BASE + 'b/?b=' + spa.codigo); await pub.waitForSelector('#app:not(.hidden)', { timeout: 15000 }); await esperar(800);
    ok((await pub.textContent('body')).includes('Ana'), 'en el spa se puede seguir reservando con la dueña');
    await pub.close();

    // 4) Salir y entrar: pregunta a cuál negocio
    await p.evaluate(() => Cuenta.salir && Cuenta.salir()).catch(() => {}); await esperar(600);
    await entrarComo(p, 'ana@armonia.cl');
    await p.waitForSelector('[data-neg]', { timeout: 15000 });
    const ops = await p.$$eval('[data-neg]', (xs) => xs.map((x) => x.textContent));
    ok(ops.length === 2 && ops.some((t) => t.includes('Spa Armonía')) && ops.some((t) => t.includes('Barbería de Ana')), 'al entrar pregunta: 💈 Barbería o 🌿 Spa');
    await foto(p, 'elegir-negocio');
    await p.click('[data-neg="' + spa.id + '"]');
    await p.waitForURL(/\/equipo\//, { timeout: 15000 }); await p.waitForSelector('nav.tabs'); await esperar(900);
    ok((await q('select barberia_id from profiles where id = $1', [spa.owner_id]))[0].barberia_id === spa.id, 'eligió el spa y quedó activo');
    ok(await p.evaluate(() => Rubro.rubro === 'spa'), 'dentro del spa: marca y textos de spa');

    // 5) Registro con el mismo correo: lo guía a Mis negocios
    const r = await ctx.newPage();
    await p.evaluate(() => Cuenta.salir && Cuenta.salir()).catch(() => {}); await esperar(400);
    await r.goto(BASE + 'registro/?rubro=spa'); await r.waitForSelector('#bCrear', { timeout: 15000 });
    await r.fill('#rB', 'Otro Spa'); await r.fill('#rN', 'Ana'); await r.fill('#rT', '+56911112299'); await r.fill('#rE', 'ana@armonia.cl'); await r.fill('#rC', 'clave123'); await r.check('#rOk');
    await r.click('#bCrear'); await esperar(2500);
    ok(/Mis negocios/.test(await r.textContent('body')), 'registrar con un correo que ya existe → indica abrirlo en Más → Mis negocios');

    ok(!errores.length, 'sin errores: ' + errores.join(' · '));
    console.log('✅ g_negocios: todo bien');
  } catch (e) {
    console.error(e.message); console.error(errores.join('\n')); process.exitCode = 1;
  } finally { await browser.close(); await pool.end(); }
})();
