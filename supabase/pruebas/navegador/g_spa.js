// 🌿 Rubro spa · paso 4 (después de flujo_spa.js, sobre la misma base: ./preparar.sh; node server.js &; node flujo_spa.js && node g_spa.js):
// /b/ del spa: servicios por categoría plegables, 🎁 gift cards destacadas, «Nuestros trabajos» · barbería igual que siempre ·
// equipo del spa: 🩺 observaciones del cliente (campo notas) en su ficha y en su hora · membresía en sesiones al mes.
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('/opt/node22/lib/node_modules/playwright'); } })();
const { Pool } = require('pg');
const fs = require('fs');
const BASE = 'http://localhost:8787/';
const OUT = __dirname + '/capturas/g_spa';
fs.mkdirSync(OUT, { recursive: true });
const pool = new Pool({ host: '/var/tmp/pgb', port: 54329, user: 'postgres', database: 'barberia_ui' });
const q = async (sql, v) => (await pool.query(sql, v)).rows;
const errores = [];
let n = 0;
const ok = (c, msg) => { if (!c) throw new Error('FALLO: ' + msg); console.log('OK:', msg); };
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
const PNG = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkqPcHAAKBAX/1Yh0WAAAAAElFTkSuQmCC';
async function nuevaPagina(browser, quien) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, serviceWorkers: 'block', locale: 'es-CL', timezoneId: 'America/Santiago' });
  await ctx.addInitScript(() => { window.CFX_SIN_HOLA = true; });
  const p = await ctx.newPage();
  p.on('pageerror', (e) => errores.push(quien + ' pageerror: ' + e.message));
  p.on('console', (m) => { if (m.type() === 'error' && !/favicon|404|400|Failed to load resource/.test(m.text())) errores.push(quien + ' console: ' + m.text()); });
  p.on('dialog', (d) => d.accept());
  return p;
}
const foto = async (p, nombre) => p.screenshot({ path: OUT + '/' + String(++n).padStart(2, '0') + '-' + nombre + '.png', fullPage: true });
async function cerrarHojas(p) { for (let i = 0; i < 4; i++) { const c = await p.$('.sheet .cerrar'); if (!c) break; await c.click(); await esperar(250); } }
async function entrar(p, email, clave) {
  await p.goto(BASE + '?entrar=1');
  await p.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
  await p.fill('#email', email); await p.fill('#clave', clave);
  await p.click('#bEntrar');
  await p.waitForSelector('nav.tabs', { timeout: 15000 });
  await esperar(900); await cerrarHojas(p);
}

(async () => {
  const browser = await chromium.launch();
  try {
    const [bs] = await q("select * from barberias where nombre = 'Spa Armonía'");
    const [bb] = await q("select * from barberias where nombre = 'Barbería Filo'");
    ok(bs && bb, 'parte de lo que dejó flujo_spa.js (Spa Armonía y Barbería Filo)');
    const [ana] = await q("select id from profiles where email = 'ana@armonia.cl'");
    const [carla] = await q("select id from profiles where email = 'carla@mail.cl'");
    const [sv] = await q("select id, nombre, precio, duracion from servicios where barberia_id = $1 and categoria = 'Masajes' order by orden limit 1", [bs.id]);
    // Repetible: borra lo que dejó una corrida anterior
    await q('delete from reservas where barberia_id = $1 and cliente_id = $2', [bs.id, carla.id]);
    await q('delete from bar_portafolio where barberia_id in ($1, $2)', [bs.id, bb.id]);
    await q('delete from bar_membresias where barberia_id = $1', [bs.id]);
    // Observaciones de la clienta (campo notas de siempre) y una hora agendada con la dueña
    await q("update profiles set notas = 'Alergia al látex · embarazo 20 semanas' where id = $1", [carla.id]);
    const [r] = await q(`insert into reservas (barberia_id, barbero_id, cliente_id, inicio, fin, servicios, total, abono, estado, pagado_con)
      values ($1, $2, $3, date_trunc('hour', now()) + interval '2 day', date_trunc('hour', now()) + interval '2 day 1 hour', $4::jsonb, $5, 0, 'agendada', 'interno') returning id`,
      [bs.id, ana.id, carla.id, JSON.stringify([{ id: sv.id, nombre: sv.nombre, precio: sv.precio, duracion: sv.duracion }]), sv.precio]);
    await q("update barberias set datos_transferencia = 'Banco Estado · Cuenta RUT 11.111.111-1', whatsapp = coalesce(whatsapp, '+56911112222') where id in ($1, $2)", [bs.id, bb.id]);
    await q('insert into bar_portafolio (barberia_id, foto, titulo) values ($1, $2, $3), ($4, $2, $5)', [bs.id, PNG, 'Manicure francesa', bb.id, 'Fade']);
    const [tiene] = await q("select bar_tiene('giftcards', $1) g, bar_tiene('portafolio', $1) p, bar_tiene('membresia', $1) m", [bs.id]);
    ok(tiene.g && tiene.p && tiene.m, 'el spa tiene gift cards, portafolio y membresía (venta de módulos apagada = gratis)');

    // 1) /b/ del spa
    const pub = await nuevaPagina(browser, 'b-spa');
    await pub.goto(BASE + 'b/?b=' + bs.codigo);
    await pub.waitForSelector('#reservar details.cat-serv', { timeout: 15000 });
    const cats = await pub.$$eval('details.cat-serv', (d) => d.map((x) => ({ c: x.dataset.cat, open: x.open, n: x.querySelectorAll('.serv').length, s: x.querySelector('summary').innerText })));
    ok(cats.length === 10, 'servicios del spa en 10 categorías plegables (' + cats.map((c) => c.c).join(', ') + ')');
    ok(cats[0].open && cats.slice(1).every((c) => !c.open), 'abierta solo la primera');
    ok(cats.every((c) => c.n > 0 && c.s.includes(String(c.n))), 'cada categoría dice cuántos servicios trae');
    ok(await pub.$eval('details.cat-serv[data-cat="Uñas"] summary span', (e) => /💅|<svg/.test(e.innerHTML)), 'con ícono por categoría (💅 Uñas; el núcleo lo pasa a SVG)');
    ok(!(await pub.$('#reservar .sec-tit')), 'sin los títulos planos de la barbería');
    await pub.click('details.cat-serv[data-cat="Uñas"] summary');
    await pub.click('details.cat-serv[data-cat="Uñas"] .serv');
    await esperar(300);
    ok(await pub.$eval('details.cat-serv[data-cat="Uñas"]', (d) => d.open && d.querySelector('summary').innerText.includes('✓ 1')), 'al agregar un servicio la categoría sigue abierta y marca ✓ 1');
    await pub.click('details.cat-serv[data-cat="Masajes"] summary');
    await pub.click('details.cat-serv[data-cat="Uñas"] .serv');  // lo quita: vuelve a pintar
    await esperar(300);
    ok(!(await pub.$eval('details.cat-serv[data-cat="Masajes"]', (d) => d.open)), 'recuerda la categoría que se cerró');
    ok(await pub.isVisible('#bRegalo'), '🎁 gift cards destacadas arriba');
    const gc = await pub.$$eval('#bRegalo [data-gc]', (a) => a.map((x) => x.href));
    ok(gc.length === 4 && gc.every((h) => h.startsWith('https://wa.me/') && decodeURIComponent(h).includes('gift card de Spa Armonía')), 'montos que piden la gift card por WhatsApp');
    ok(await pub.evaluate(() => { const r = document.getElementById('bRegalo'), s = document.getElementById('reservar'); return !!(r.compareDocumentPosition(s) & Node.DOCUMENT_POSITION_FOLLOWING); }), 'la gift card va antes de reservar');
    let t = await pub.evaluate(() => document.body.innerText);
    ok(/nuestros trabajos/i.test(t) && !/nuestros cortes/i.test(t), 'portafolio = «Nuestros trabajos»');
    ok(!/barber|💈/i.test(t), '/b/ del spa no dice barbería');
    await foto(pub, 'b-spa');

    // 2) /b/ de la barbería: igual que siempre
    const pb = await nuevaPagina(browser, 'b-barberia');
    await pb.goto(BASE + 'b/?b=' + bb.codigo);
    await pb.waitForSelector('#reservar .serv', { timeout: 15000 });
    ok(!(await pb.$('details.cat-serv')) && (await pb.$$eval('#reservar .sec-tit', (x) => x.map((e) => e.textContent))).includes('Cortes'), 'la barbería sigue con sus títulos de categoría de siempre');
    ok(!(await pb.$('#bRegalo')), 'la barbería no muestra la tarjeta de regalo');
    t = await pb.evaluate(() => document.body.innerText);
    ok(/nuestros cortes/i.test(t), 'portafolio de la barbería = «Nuestros cortes»');
    await foto(pb, 'b-barberia');

    // 3) Equipo del spa: observaciones en la hora y en la ficha; membresía en sesiones
    const eq = await nuevaPagina(browser, 'equipo-spa');
    await entrar(eq, 'ana@armonia.cl', 'clave123');
    await eq.goto(BASE + 'equipo/#agenda?r=' + r.id);
    await eq.waitForSelector('.sheet:has-text("Observaciones")', { timeout: 15000 });
    t = await eq.$eval('.sheet:has-text("Observaciones")', (s) => s.innerText);
    ok(/Observaciones/.test(t) && t.includes('Alergia al látex'), 'la hora muestra las observaciones de la clienta');
    await foto(eq, 'hora-observaciones');
    await cerrarHojas(eq);
    await eq.goto(BASE + 'equipo/#clientes');
    await eq.waitForSelector('#lCli li:has-text("Carla")', { timeout: 15000 });
    await eq.click('#lCli li:has-text("Carla")');
    await eq.waitForSelector('.sheet [data-notas]');
    t = await eq.$eval('.sheet:has([data-notas])', (s) => s.innerText);
    ok(/Observaciones/.test(t) && /alergias, contraindicaciones/.test(t), 'la ficha pide observaciones (alergias, contraindicaciones)');
    ok((await eq.inputValue('.sheet [data-notas]')).includes('látex'), 'en el mismo campo de notas');
    await foto(eq, 'ficha-observaciones');
    await cerrarHojas(eq);
    await eq.goto(BASE + 'equipo/#membresias');
    await eq.waitForSelector('#bMbNueva', { timeout: 15000 });
    await eq.click('#bMbNueva');
    await eq.waitForSelector('.sheet [data-c]');
    ok((await eq.$eval('.sheet:has([data-c])', (s) => s.innerText)).includes('Sesiones al mes'), 'la membresía se arma en sesiones al mes');
    await eq.fill('.sheet [data-n]', 'Carla Cliente'); await eq.fill('.sheet [data-p]', '45000');
    await eq.click('.sheet button:has-text("Guardar")');
    await eq.waitForSelector('#mbZona li', { timeout: 15000 });
    t = await eq.$eval('#mbZona', (s) => s.innerText);
    ok(/de 4 sesiones este mes/.test(t) && await eq.$eval('#mbZona [data-u]', (b) => /🌿|ic-e verde/.test(b.innerHTML)), 'la lista dice sesiones y 🌿 Usar');
    const [cj] = await q("select servicio from caja where barberia_id = $1 and nota = 'Membresía' order by created_at desc limit 1", [bs.id]);
    ok(cj && cj.servicio === '🔁 Membresía 4 sesiones', 'en la caja entra como «Membresía 4 sesiones»');
    await foto(eq, 'membresia-sesiones');

    ok(!errores.length, 'sin errores en consola: ' + errores.join(' · '));
    console.log('✅ g_spa: todo bien');
  } catch (e) { console.error(e.message); console.error(errores.join('\n')); process.exitCode = 1; }
  finally { await browser.close(); await pool.end(); }
})();
