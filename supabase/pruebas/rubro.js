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
console.log('✅ rubro.js: todas las pruebas pasaron');
