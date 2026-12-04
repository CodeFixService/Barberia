// 🌿 Prueba de shared/rubro.js (sin navegador): node supabase/pruebas/rubro.js
const assert = require('assert');
global.window = global; global.location = { search: '' };
global.localStorage = { d: {}, getItem(k) { return this.d[k] || null; }, setItem(k, v) { this.d[k] = String(v); } };
require('../../shared/rubro.js');
const R = window.Rubro;
assert.strictEqual(R.rubro, 'barberia', 'sin datos: barberia');
const igual = { negocio: 'barbería', El_negocio: 'La barbería', Barbero: 'Barbero', barberos: 'barberos', corte: 'corte', Cortes: 'Cortes', emoji: '💈', portafolio: 'Nuestros cortes', color: '#b07d2b', Todos_barberos: 'Todos los barberos' };
for (const k in igual) assert.strictEqual(R.t(k), igual[k], 'barbería: ' + k);
assert.strictEqual(R.t('no_existe'), 'no_existe', 'clave desconocida = la clave');
R.fijar('spa');
const spa = { negocio: 'spa', El_negocio: 'El spa', Barbero: 'Terapeuta', barberos: 'terapeutas', corte: 'sesión', Cortes: 'Sesiones', emoji: '🌿', portafolio: 'Nuestros trabajos', al_negocio: 'al spa', Todo_negocio: 'Todo el spa', Ultimo_corte: 'Última sesión' };
for (const k in spa) assert.strictEqual(R.t(k), spa[k], 'spa: ' + k);
assert.strictEqual(localStorage.getItem('cfx:rubro'), 'spa', 'se recuerda');
window.Cuenta = { cuenta: { barberia: { rubro: 'barberia' } } };
assert.strictEqual(R.rubro, 'barberia', 'la cuenta manda sobre lo recordado');
R.fijar('peluqueria'); assert.strictEqual(R.rubro, 'barberia', 'rubro inválido = barberia');
for (const r of ['barberia', 'spa']) assert.deepStrictEqual(Object.keys(R.DIC[r]).sort(), Object.keys(R.DIC.barberia).sort(), 'mismas claves en ' + r);
// 🌿 Paso 4: textos globales adaptados, servicios por categoría
window.Cuenta = null; R.fijar('barberia');
const T = 'Al reservar aceptas que tu nombre y WhatsApp se usen solo para gestionar tus horas con la barbería.';
assert.strictEqual(R.adaptar(T), T, 'barbería: el texto queda igual');
const L = [{ id: 'a', nombre: 'Masaje', categoria: 'Masajes' }, { id: 'b', nombre: 'Manicure', categoria: 'Uñas' }];
const fila = (s) => '<i>' + s.nombre + '</i>';
assert.strictEqual(R.servicios(L, fila), '<div class="sec-tit">Masajes</div><i>Masaje</i><div class="sec-tit">Uñas</div><i>Manicure</i>', 'barbería: títulos de siempre');
R.fijar('spa');
assert.strictEqual(R.adaptar(T), 'Al reservar aceptas que tu nombre y WhatsApp se usen solo para gestionar tus horas con el spa.', 'spa: con el spa');
assert.strictEqual(R.adaptar('Elige tu corte, tu barbero y tu hora. Tu barbero está verificando. Más barberos y tu barbería de la barbería 💈'),
  'Elige tu sesión, tu terapeuta y tu hora. Tu terapeuta está verificando. Más terapeutas y tu spa del spa 🌿', 'spa: palabras sueltas');
assert.strictEqual(R.adaptar('El barbero confirma un corte; cortesía'), 'La terapeuta confirma una sesión; cortesía', 'spa: concordancia y sin tocar "cortesía"');
const h = R.servicios(L, fila, { abiertas: new Set(), carro: new Set(['b']) });
assert.ok(/<details class="cat-serv" data-cat="Masajes" open>/.test(h) && /data-cat="Uñas" open>.*✓ 1 · 1/.test(h), 'spa: plegables, abierta la 1.ª y la del carro');
assert.ok(!/data-cat="Masajes" open/.test(R.servicios(L, fila, { abiertas: new Set(['-Masajes']) })), 'spa: respeta la que se cerró');
console.log('✅ rubro.js: todas las pruebas pasaron');
