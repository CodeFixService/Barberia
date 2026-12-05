// 🌐 Rubro spa · paso 6 (después de flujo_spa.js, misma base): dominio propio por tienda.
// Chromium resuelve reservas.armonia.cl y otra-tienda.cl a 127.0.0.1 (--host-resolver-rules), así se prueba el host real.
// · dueña: Más → Links → 🌐 Tu dominio (guardar, instrucciones CNAME, repetido = error)
// · desde el dominio: /b/ sin ?b= abre la tienda; login, título, marca y manifest con su nombre
// · host desconocido y localhost: marca CodeFix.cl.
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('/opt/node22/lib/node_modules/playwright'); } })();
const { Pool } = require('pg');
const fs = require('fs');
const PORT = 8787;
const BASE = 'http://localhost:' + PORT + '/';
const PROPIO = 'http://reservas.armonia.cl:' + PORT + '/';
const OTRO = 'http://otra-tienda.cl:' + PORT + '/';
const OUT = __dirname + '/capturas/g_dominio';
fs.mkdirSync(OUT, { recursive: true });
const pool = new Pool({ host: '/var/tmp/pgb', port: 54329, user: 'postgres', database: 'barberia_ui' });
const q = async (sql, v) => (await pool.query(sql, v)).rows;
const errores = [];
let n = 0;
const ok = (c, msg) => { if (!c) throw new Error('FALLO: ' + msg); console.log('OK:', msg); };
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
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
const texto = (p) => p.evaluate(() => document.body.innerText);
const marca = (p) => p.evaluate(() => { const f = document.querySelector('footer.marca'); return f ? f.innerText : ''; });
async function cerrarHojas(p) { for (let i = 0; i < 4; i++) { const c = await p.$('.sheet .cerrar'); if (!c) break; await c.click(); await esperar(250); } }

(async () => {
  const browser = await chromium.launch({ args: ['--host-resolver-rules=MAP reservas.armonia.cl 127.0.0.1, MAP otra-tienda.cl 127.0.0.1'] });
  try {
    const [bs] = await q("select * from barberias where nombre = 'Spa Armonía'");
    ok(bs, 'parte de lo que dejó flujo_spa.js (Spa Armonía)');
    await q("update barberias set dominio = null where dominio is not null");

    // 1) La dueña pone su dominio en Más → Links → 🌐 Tu dominio
    const d = await nuevaPagina(browser, 'dueña');
    await d.goto(BASE + '?entrar=1');
    await d.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 });
    await d.fill('#email', 'ana@armonia.cl'); await d.fill('#clave', 'clave123'); await d.click('#bEntrar');
    await d.waitForSelector('nav.tabs', { timeout: 15000 }); await esperar(900); await cerrarHojas(d);
    ok((await marca(d)).includes('CodeFix.cl'), 'en el dominio de la app la marca es CodeFix.cl');
    await d.goto(BASE + 'equipo/#links'); await d.waitForSelector('#cDominio #domIn', { timeout: 15000 }); await esperar(500); await cerrarHojas(d);
    ok((await d.textContent('#cDominio')).includes('Tu dominio'), 'Más → Links muestra 🌐 Tu dominio');
    await d.fill('#domIn', 'no es un dominio'); await d.click('#bDomGuardar'); await esperar(800);
    ok(!(await q("select dominio from barberias where id = $1", [bs.id]))[0].dominio, 'un dominio inválido no se guarda');
    await d.fill('#domIn', 'HTTPS://Reservas.Armonia.cl/'); await d.click('#bDomGuardar');
    await d.waitForSelector('#domDns', { timeout: 10000 });
    ok((await q("select dominio from barberias where id = $1", [bs.id]))[0].dominio === 'reservas.armonia.cl', 'se guarda normalizado: reservas.armonia.cl');
    const dns = await d.textContent('#domDns');
    ok(/CNAME/.test(dns) && /reservas/.test(dns) && /tiendas\.codefix\.cl/.test(dns), 'instrucciones de DNS: CNAME reservas → tiendas.codefix.cl');
    await foto(d, 'tu-dominio');
    const [bb] = await q("select * from barberias where nombre = 'Barbería Filo'");
    await q("update barberias set dominio = 'filo.cl' where id = $1", [bb.id]);
    await d.fill('#domIn', 'filo.cl'); await d.click('#bDomGuardar'); await esperar(900);
    ok((await q("select dominio from barberias where id = $1", [bs.id]))[0].dominio === 'reservas.armonia.cl', 'un dominio de otra tienda no se puede usar');
    await q("update barberias set dominio = null where id = $1", [bb.id]);

    // 2) Desde el dominio propio: /b/ sin ?b=, login sin pestañas, título, marca y manifest con el nombre de la tienda
    const c = await nuevaPagina(browser, 'dominio');
    await c.goto(PROPIO + 'b/'); await c.waitForSelector('#app:not(.hidden)', { timeout: 15000 }); await esperar(800);
    const tb = await texto(c);
    ok(tb.includes('Spa Armonía') && !tb.includes('Abre el link'), '/b/ en el dominio propio abre la tienda sin ?b=');
    ok((await c.title()).includes('Spa Armonía'), 'el título lleva el nombre de la tienda');
    const mb = await marca(c);
    ok(mb.includes('Spa Armonía') && !mb.includes('CodeFix'), 'la marca del pie es el nombre de la tienda');
    ok(!/barbería|💈/i.test(tb.replace(/Spa Armonía/g, '')), 'habla como spa (rubro por el host)');
    await esperar(500);
    const man = await c.evaluate(async () => { const l = document.querySelector('link[rel="manifest"]'); return { href: l.href, json: await (await fetch(l.href)).json() }; });
    ok(man.href.startsWith('blob:') && man.json.name.startsWith('Spa Armonía') && man.json.short_name === 'Spa Armonía', 'el manifest toma el nombre de la tienda');
    ok(man.json.start_url === PROPIO && man.json.icons.every((i) => i.src.startsWith(PROPIO)), 'manifest con direcciones del dominio propio');
    await foto(c, 'b-dominio-propio');
    await c.goto(PROPIO); await c.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 }); await esperar(500);
    ok(await c.evaluate(() => /reserva-spa\.svg/.test(getComputedStyle(document.getElementById('lgLogo')).backgroundImage)), 'login del dominio propio: ícono del spa');
    ok((await c.textContent('#lgNombre')).includes('Spa Armonía'), 'login con el nombre de la tienda');
    ok((await c.title()).startsWith('Spa Armonía'), 'título del login con el nombre de la tienda');
    ok(!(await texto(c)).includes('otras apps de CodeFix'), 'login del dominio propio: sin la franja «otras apps» de CodeFix');
    await foto(c, 'login-dominio-propio');

    // 3) Host desconocido: CodeFix.cl y las pestañas de siempre
    const o = await nuevaPagina(browser, 'otro');
    await o.goto(OTRO); await o.waitForSelector('#cEntrar:not(.hidden)', { timeout: 15000 }); await esperar(800);
    ok(await o.evaluate(() => document.documentElement.dataset.marca === 'neutra'), 'host desconocido: login con marca neutra');
    ok((await marca(o)).includes('CodeFix.cl') || !(await o.$('footer.marca')), 'host desconocido: marca CodeFix.cl');
    const mo = await o.evaluate(async () => { const l = document.querySelector('link[rel="manifest"]'); return (await (await fetch(l.href)).json()).short_name; });
    ok(mo === 'CodeFix.cl', 'host desconocido: el manifest dice CodeFix.cl');
    await o.goto(OTRO + 'b/'); await o.waitForSelector('#app:not(.hidden)', { timeout: 15000 });
    ok((await texto(o)).includes('Abre el link'), 'host desconocido: /b/ sin ?b= pide el link');

    // 4) Quitar el dominio
    await d.goto(BASE + 'equipo/#links'); await d.waitForSelector('#bDomQuitar', { timeout: 15000 });
    // la sección ya estaba abierta (mismo #links): clic directo
    await d.evaluate(() => document.getElementById('bDomQuitar').click());
    await d.waitForFunction(() => !document.getElementById('bDomQuitar'), null, { timeout: 10000 }); await esperar(500);
    ok(!(await q("select dominio from barberias where id = $1", [bs.id]))[0].dominio, 'la dueña puede quitar su dominio');

    ok(errores.length === 0, 'sin errores en consola: ' + errores.join(' | '));
    console.log('✅ g_dominio: todo bien');
  } catch (e) {
    console.error(e.message); console.error(errores.join('\n')); process.exitCode = 1;
  } finally { await browser.close(); await pool.end(); }
})();
