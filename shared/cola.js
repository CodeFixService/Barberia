/* G199 📴 Apps sin internet · CFX_COLA (bandeja de salida) + lecturas guardadas + indicador. Igual en las 6 apps (núcleo).
   Lo anotado sin red queda en el teléfono (IndexedDB) y se sube solo apenas vuelve la señal; nunca se pierde en silencio.

   1) La app entrega su cliente de Supabase una vez:   CFX_COLA.usar(sb, { app: 'billetera' })
   2) Escribir (en vez de sb.rpc directo):              const r = await CFX_COLA.poner('mi_rpc', { p_x: 1 }, { etiqueta: 'Venta $5.000' })
        → r = { op_id, estado: 'hecho', resultado }  (había red y el servidor contestó)
        → r = { op_id, estado: 'pendiente' }          (sin red: queda ⏳ y se envía después; la app lo muestra al tiro)
        → r = { op_id, estado: 'error', motivo }      (el servidor lo rechazó: queda ⚠️ en la bandeja para reintentar o descartar)
      Cada envío va por cfx_op(p_op_id, p_rpc, p_args) (nucleo/sql/cola.sql): el servidor nunca lo hace dos veces y la RPC no cambia.
      Base sin cfx_op (aún no actualizada) → llama la RPC directo, como hoy. { opId: false } = siempre directo.
   3) Leer con respaldo:  const r = await CFX_COLA.leer('ventas-hoy', () => sb.rpc('ventas_hoy'))
        → { datos, viejo: false } con red · { datos, viejo: true, ts, hace: 'hace 5 min' } sin red (la última respuesta guardada) · { datos: null, viejo: true } si nunca se guardó.
      La función puede devolver la respuesta de Supabase ({ data, error }) o los datos directos.
   4) Indicador arriba: "📴 Sin conexión · N pendientes" (tocar = bandeja). Solo aparece sin red o con algo pendiente/rechazado.
   Respuesta "ok" que es rechazo (límite, duplicado): CFX_COLA.revisar('mi_rpc', (data) => data.ok === false ? 'Supera el límite' : null) → ⚠️ y r.resultado trae la respuesta.
   Varias cuentas en el teléfono: CFX_COLA.usar(sb, { app, uid }) → cada op guarda su uid y solo se envía con esa cuenta.
   Otros: CFX_COLA.pendientes(app?) · .al(fn) (avisa cada cambio) · .enviar() · .reintentar(id) · .descartar(id) · .bandeja() · .enLinea() · .hace(ts) · .guardar(k, datos) · .recuperar(k)
   🔴 Lo que necesita red (pagos, boleta, vitrina…): CFX_COLA.necesitaRed(boton, 'Necesita internet') lo deja deshabilitado con nota mientras no hay señal. */
(function () {
  'use strict';
  if (window.CFX_COLA) return;
  const d = document, w = window;
  const BD = 'cfx-offline', V = 1, CADA = 30000;
  let cliente = null, appDef = '', uidDef = '', enviando = null, sinCfxOp = false, idb = null, memoria = { ops: {}, lecturas: {} };
  const oyentes = [], revisores = {};

  // ---------- Guardado en el teléfono (IndexedDB; si no hay, localStorage) ----------
  function abrirBD() {
    if (idb) return idb;
    idb = new Promise((ok) => {
      try {
        const r = indexedDB.open(BD, V);
        r.onupgradeneeded = () => { const b = r.result; if (!b.objectStoreNames.contains('ops')) b.createObjectStore('ops', { keyPath: 'op_id' }); if (!b.objectStoreNames.contains('lecturas')) b.createObjectStore('lecturas', { keyPath: 'k' }); };
        r.onsuccess = () => ok(r.result);
        r.onerror = () => ok(null);
        r.onblocked = () => ok(null);
      } catch (e) { ok(null); }
    });
    return idb;
  }
  const LS = (t) => 'cfx-cola-' + t;
  function lsLeer(t) { try { return JSON.parse(localStorage.getItem(LS(t)) || '{}'); } catch (e) { return memoria[t]; } }
  function lsGuardar(t, o) { try { localStorage.setItem(LS(t), JSON.stringify(o)); } catch (e) { memoria[t] = o; } }
  async function todos(t) {
    const b = await abrirBD();
    if (!b) return Object.values(lsLeer(t));
    return new Promise((ok) => { try { const q = b.transaction(t).objectStore(t).getAll(); q.onsuccess = () => ok(q.result || []); q.onerror = () => ok([]); } catch (e) { ok([]); } });
  }
  async function uno(t, k) {
    const b = await abrirBD();
    if (!b) return lsLeer(t)[k] || null;
    return new Promise((ok) => { try { const q = b.transaction(t).objectStore(t).get(k); q.onsuccess = () => ok(q.result || null); q.onerror = () => ok(null); } catch (e) { ok(null); } });
  }
  async function poner_(t, o) {
    const b = await abrirBD();
    if (!b) { const m = lsLeer(t); m[o.op_id || o.k] = o; lsGuardar(t, m); return; }
    return new Promise((ok) => { try { const x = b.transaction(t, 'readwrite'); x.objectStore(t).put(o); x.oncomplete = () => ok(); x.onerror = () => ok(); x.onabort = () => ok(); } catch (e) { ok(); } });
  }
  async function quitar(t, k) {
    const b = await abrirBD();
    if (!b) { const m = lsLeer(t); delete m[k]; lsGuardar(t, m); return; }
    return new Promise((ok) => { try { const x = b.transaction(t, 'readwrite'); x.objectStore(t).delete(k); x.oncomplete = () => ok(); x.onerror = () => ok(); } catch (e) { ok(); } });
  }

  // ---------- Utilidades ----------
  const uuid = () => (w.crypto && crypto.randomUUID) ? crypto.randomUUID() : 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => { const r = Math.random() * 16 | 0; return (c === 'x' ? r : (r & 3 | 8)).toString(16); });
  const enLinea = () => navigator.onLine !== false;
  function hace(ts) {
    const s = Math.max(0, (Date.now() - (ts || 0)) / 1000);
    return s < 60 ? 'recién' : s < 3600 ? 'hace ' + Math.round(s / 60) + ' min' : s < 86400 ? 'hace ' + Math.round(s / 3600) + ' h' : 'hace ' + Math.round(s / 86400) + ' d';
  }
  const esc = (s) => (w.CFX_ESC ? w.CFX_ESC(s) : String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])));
  // ¿Falló por la red (se reintenta) o el servidor lo rechazó (⚠️)?
  function deRed(error, status) {
    if (!enLinea()) return true;
    if (status === 0 || status === 408 || status === 429 || status >= 500) return true;
    const m = String((error && (error.message || error)) || '');
    return /fetch|network|load failed|timeout|abort|conexi/i.test(m) && !(error && error.code && /^[0-9A-Z]{5}$/.test(error.code) && !/^PGRST/.test(error.code));
  }
  const deSesion = (error, status) => status === 401 || /jwt|token.*(expired|venc)|PGRST30[13]/i.test(String((error && (error.message || error.code)) || ''));
  async function renovar() {
    if (!cliente || !cliente.auth) return;
    try {
      const { data } = await cliente.auth.getSession();
      const s = data && data.session;
      if (s && s.expires_at && s.expires_at * 1000 - Date.now() < 120000) await cliente.auth.refreshSession();
    } catch (e) { /* sin red: se intenta después */ }
  }

  // ---------- Avisar cambios (app + indicador) ----------
  let ultimo = { pendientes: 0, errores: 0, enLinea: true, ops: [] };
  async function avisar() {
    const ops = (await todos('ops')).sort((a, b) => a.creado - b.creado);
    ultimo = { pendientes: ops.filter((o) => o.estado === 'pendiente').length, errores: ops.filter((o) => o.estado === 'error').length, enLinea: enLinea(), ops };
    oyentes.forEach((f) => { try { f(ultimo); } catch (e) { /* nada */ } });
    try { w.dispatchEvent(new CustomEvent('cfx-cola', { detail: ultimo })); } catch (e) { /* nada */ }
    pintar();
    revisarRed();
    return ultimo;
  }

  // ---------- Escribir ----------
  async function poner(rpc, args, o) {
    o = o || {};
    const op = { op_id: o.op_id || uuid(), app: o.app || appDef, uid: o.uid || uidDef, rpc: String(rpc), args: Object.assign({}, args || {}), conOpId: o.opId !== false, etiqueta: o.etiqueta || '', creado: Date.now(), intentos: 0, estado: 'pendiente', motivo: '' };
    await poner_('ops', op);  // 1º queda guardado en el teléfono: pase lo que pase, no se pierde
    await avisar();
    if (!cliente || !enLinea()) return { op_id: op.op_id, estado: 'pendiente' };
    const r = await enviarUna(op);
    if (r.estado !== 'pendiente') await avisar();
    return r;
  }

  async function enviarUna(op) {
    if (!cliente) return { op_id: op.op_id, estado: 'pendiente' };
    const args = Object.assign({}, op.args);
    let res;
    op.intentos = (op.intentos || 0) + 1; op.ultimo = Date.now();
    const directo = async () => { try { return await cliente.rpc(op.rpc, args); } catch (e) { return { error: e, status: 0 }; } };
    if (op.conOpId && !sinCfxOp) {
      try { res = await cliente.rpc('cfx_op', { p_op_id: op.op_id, p_rpc: op.rpc, p_args: args }); } catch (e) { res = { error: e, status: 0 }; }
      // Base vieja sin cfx_op (PostgREST: PGRST202 / 404) → como hoy, directo
      const e0 = res && res.error;
      if (e0 && e0.code === 'PGRST202' && /cfx_op/.test(String(e0.message || ''))) { sinCfxOp = true; res = await directo(); }
    } else res = await directo();
    const error = res && res.error, status = res && res.status, data = res && res.data;
    if (!error && !(data && typeof data === 'object' && !Array.isArray(data) && data.error)) {
      // La app puede marcar como rechazo una respuesta "ok" (ej.: { ok: false, limite } = supera el límite de fiado) → ⚠️ con motivo.
      let malo = null; try { malo = revisores[op.rpc] ? revisores[op.rpc](data, op) : null; } catch (e) { malo = null; }
      if (malo) {
        op.estado = 'error'; op.motivo = String(malo).slice(0, 300); op.resultado = data; await poner_('ops', op);
        return { op_id: op.op_id, estado: 'error', motivo: op.motivo, resultado: data };
      }
      await quitar('ops', op.op_id);
      return { op_id: op.op_id, estado: 'hecho', resultado: data };
    }
    if (error && deSesion(error, status)) {
      await renovar();
      op.estado = 'pendiente'; op.motivo = 'Renovando la sesión…'; await poner_('ops', op);
      return { op_id: op.op_id, estado: 'pendiente' };
    }
    if (error && deRed(error, status)) {
      op.estado = 'pendiente'; op.motivo = ''; await poner_('ops', op);
      return { op_id: op.op_id, estado: 'pendiente' };
    }
    op.estado = 'error';
    op.motivo = String((error && (error.message || error)) || (data && data.error) || 'El servidor no lo aceptó').slice(0, 300);
    await poner_('ops', op);
    return { op_id: op.op_id, estado: 'error', motivo: op.motivo, error };
  }

  // Envía en orden todo lo pendiente (una sola vez a la vez; entre pestañas, navigator.locks).
  function enviar() {
    if (enviando) return enviando;
    const correr = async () => {
      if (!cliente || !enLinea()) return avisar();
      await renovar();
      const ops = (await todos('ops')).filter((o) => o.estado === 'pendiente').sort((a, b) => a.creado - b.creado);
      for (const op of ops) {
        if (!enLinea()) break;
        if (op.app && appDef && op.app !== appDef) continue;
        if (op.uid && uidDef && op.uid !== uidDef) continue;  // de otra cuenta en este teléfono: espera a que esa cuenta vuelva a entrar
        const r = await enviarUna(op);
        if (r.estado === 'pendiente') break;  // se cortó la red: el resto espera su turno (mantiene el orden)
      }
      return avisar();
    };
    const lock = navigator.locks && navigator.locks.request ? () => navigator.locks.request('cfx-cola', correr) : correr;
    enviando = Promise.resolve().then(lock).catch(() => avisar()).finally(() => { enviando = null; });
    return enviando;
  }

  async function reintentar(id) {
    const op = await uno('ops', id); if (!op) return null;
    op.estado = 'pendiente'; op.motivo = ''; await poner_('ops', op); await avisar();
    if (!enLinea() || !cliente) return { op_id: id, estado: 'pendiente' };
    const r = await enviarUna(op); await avisar(); return r;
  }
  async function descartar(id, sinPreguntar) {
    const op = await uno('ops', id); if (!op) return false;
    if (!sinPreguntar) {
      const t = '¿Descartar "' + (op.etiqueta || op.rpc) + '"? No se subirá y se pierde lo anotado.';
      const ok = w.CFX_DIALOGO ? await w.CFX_DIALOGO.confirmar(t, { si: 'Descartar', no: 'No', peligro: true }) : false;
      if (!ok) return false;
    }
    await quitar('ops', id); await avisar(); return true;
  }
  async function pendientes(app) { return (await todos('ops')).filter((o) => !app || o.app === app).sort((a, b) => a.creado - b.creado); }

  // ---------- Lecturas guardadas ----------
  async function guardar(k, datos) { await poner_('lecturas', { k: String(k), datos, ts: Date.now() }); }
  async function recuperar(k) { const r = await uno('lecturas', String(k)); return r ? { datos: r.datos, ts: r.ts, hace: hace(r.ts) } : null; }
  async function leer(k, fn) {
    if (enLinea()) {
      try {
        let r = await fn();
        const conError = r && typeof r === 'object' && 'error' in r && ('data' in r || 'status' in r);
        if (conError && r.error) { if (!deRed(r.error, r.status)) throw r.error; }
        else { const datos = conError ? r.data : r; await guardar(k, datos); return { datos, viejo: false }; }
      } catch (e) { if (enLinea() && !deRed(e, e && e.status)) throw e; }
    }
    const g = await recuperar(k);
    return g ? { datos: g.datos, viejo: true, ts: g.ts, hace: g.hace } : { datos: null, viejo: true };
  }

  // ---------- 🔴 Necesita red ----------
  const conRed = new Set();
  function necesitaRed(el, nota) {
    if (!el) return;
    el.dataset.cfxNota = nota || 'Necesita internet';
    conRed.add(el); revisarRed();
  }
  function revisarRed() {
    const sin = !enLinea();
    conRed.forEach((el) => {
      if (!el.isConnected) { conRed.delete(el); return; }
      if (sin) {
        if (!el.dataset.cfxSinRed) { el.dataset.cfxSinRed = el.disabled ? 'ya' : '1'; el.disabled = true; el.setAttribute('aria-disabled', 'true'); el.title = '📴 ' + el.dataset.cfxNota; }
      } else if (el.dataset.cfxSinRed) {
        if (el.dataset.cfxSinRed === '1') { el.disabled = false; el.removeAttribute('aria-disabled'); }
        delete el.dataset.cfxSinRed; el.title = '';
      }
    });
  }

  // ---------- Indicador + bandeja ----------
  let pil = null, css = null;
  function estilo() {
    if (css) return; css = d.createElement('style'); css.id = 'cfx-cola-css';
    css.textContent = '.cfx-cola-pil{position:fixed;left:50%;transform:translateX(-50%);z-index:2147482000;display:flex;align-items:center;gap:6px;max-width:calc(100vw - 24px);box-sizing:border-box;' +
      'padding:6px 12px;border-radius:999px;border:1px solid var(--cfx-borde,#dce3ea);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font:600 13px/1.2 var(--cfx-letra,system-ui,sans-serif);' +
      'box-shadow:0 6px 20px -8px rgba(0,0,0,.45);cursor:pointer;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.cfx-cola-pil[hidden]{display:none}.cfx-cola-pil.err{border-color:var(--cfx-rojo,#dc2626)}' +
      '.cfx-cola-b{position:fixed;inset:0;z-index:2147483000;display:flex;align-items:flex-end;justify-content:center;background:rgba(8,12,24,.55);border:0;margin:0;padding:0;width:auto;height:auto;max-width:none;max-height:none}' +
      '.cfx-cola-b::backdrop{background:transparent}.cfx-cola-c{box-sizing:border-box;width:100%;max-width:520px;max-height:80vh;overflow:auto;padding:16px;border-radius:20px 20px 0 0;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);' +
      'border:1px solid var(--cfx-borde,#dce3ea);font-family:var(--cfx-letra,system-ui,sans-serif)}.cfx-cola-c h3{margin:0 0 4px;font-size:17px}.cfx-cola-c>p{margin:0 0 12px;font-size:13px;opacity:.8}' +
      '.cfx-cola-l{list-style:none;margin:0 0 12px;padding:0;display:flex;flex-direction:column;gap:6px}.cfx-cola-l li{padding:10px 12px;border-radius:14px;background:var(--cfx-campo,#f1f4f7);border:1px solid var(--cfx-borde,#dce3ea);font-size:14px;overflow-wrap:anywhere}' +
      '.cfx-cola-l li small{display:block;opacity:.75;margin-top:2px}.cfx-cola-l li.err small{color:var(--cfx-rojo,#dc2626);opacity:1}.cfx-cola-l .cfx-cola-a{display:flex;gap:6px;margin-top:8px}' +
      '.cfx-cola-c button{min-height:40px;border-radius:12px;border:1px solid var(--cfx-borde,#dce3ea);background:var(--cfx-campo,#f1f4f7);color:inherit;font:inherit;font-weight:700;padding:0 12px;cursor:pointer;flex:1}' +
      '.cfx-cola-c button.si{background:var(--brand,#2563eb);color:var(--brand-ink,#fff);border:0}.cfx-cola-c button.no{color:var(--cfx-rojo,#dc2626)}' +
      '@media (min-width:700px){.cfx-cola-b{align-items:center}.cfx-cola-c{border-radius:20px}}';
    (d.head || d.documentElement).appendChild(css);
  }
  function pintar() {
    if (!d.body) return;
    estilo();
    if (!pil) {
      pil = d.createElement('button'); pil.type = 'button'; pil.className = 'cfx-cola-pil'; pil.id = 'cfxCola'; pil.hidden = true;
      pil.setAttribute('aria-live', 'polite'); pil.onclick = () => bandeja();
      d.body.appendChild(pil);
    }
    const { pendientes: n, errores: e } = ultimo, sin = !enLinea();
    if (!sin && !n && !e) { pil.hidden = true; return; }
    const partes = [];
    if (sin) partes.push('📴 Sin conexión');
    if (n) partes.push('⏳ ' + n + (n === 1 ? ' pendiente' : ' pendientes'));
    if (e) partes.push('⚠️ ' + e + (e === 1 ? ' rechazado' : ' rechazados'));
    if (!sin && n && !e) partes.unshift('🔄 Subiendo');
    pil.textContent = partes.join(' · ');
    pil.classList.toggle('err', !!e);
    pil.style.top = (Math.max(0, (w.CFX_FIJO && w.CFX_FIJO.arriba && w.CFX_FIJO.arriba()) || 0) + 6) + 'px';
    pil.hidden = false;
  }
  let abierta = null;
  async function bandeja() {
    estilo();
    if (abierta) abierta.remove();
    const v = abierta = d.createElement('dialog'); v.className = 'cfx-cola-b';
    const c = d.createElement('div'); c.className = 'cfx-cola-c'; v.appendChild(c);
    const cerrar = () => { try { v.close(); } catch (e) { /* nada */ } v.remove(); if (abierta === v) abierta = null; };
    v.addEventListener('click', (ev) => { if (ev.target === v) cerrar(); });
    v.addEventListener('cancel', (ev) => { ev.preventDefault(); cerrar(); });
    const llenar = async () => {
      const ops = await pendientes();
      const sin = !enLinea();
      c.innerHTML = '<h3>📤 Bandeja de salida</h3><p>' + (sin ? '📴 Sin conexión. Lo anotado queda guardado en este teléfono y se sube solo cuando vuelva la señal.' : ops.some((o) => o.estado === 'pendiente') ? 'Hay conexión: lo pendiente se está subiendo.' : 'Hay conexión.') + '</p>' +
        (ops.length ? '<ul class="cfx-cola-l">' + ops.map((o) => '<li class="' + (o.estado === 'error' ? 'err' : '') + '"><b>' + (o.estado === 'error' ? '⚠️ ' : '⏳ ') + esc(o.etiqueta || o.rpc) + '</b>' +
          '<small>' + esc(hace(o.creado)) + (o.estado === 'error' ? ' · ' + esc(o.motivo) : (o.motivo ? ' · ' + esc(o.motivo) : '')) + '</small>' +
          (o.estado === 'error' ? '<div class="cfx-cola-a"><button type="button" data-r="' + esc(o.op_id) + '">Reintentar</button><button type="button" class="no" data-x="' + esc(o.op_id) + '">Descartar</button></div>' : '') + '</li>').join('') + '</ul>'
          : '<p>✅ Todo está subido.</p>') +
        '<div class="cfx-cola-a" style="display:flex;gap:8px">' + (ops.some((o) => o.estado === 'pendiente') && !sin ? '<button type="button" class="si" data-e>Subir ahora</button>' : '') + '<button type="button" data-c>Cerrar</button></div>';
      c.querySelectorAll('[data-r]').forEach((b) => { b.onclick = async () => { await reintentar(b.dataset.r); llenar(); }; });
      c.querySelectorAll('[data-x]').forEach((b) => { b.onclick = async () => { if (await descartar(b.dataset.x)) llenar(); }; });
      const e = c.querySelector('[data-e]'); if (e) e.onclick = async () => { await enviar(); llenar(); };
      c.querySelector('[data-c]').onclick = cerrar;
    };
    await llenar();
    d.body.appendChild(v);
    try { v.showModal(); } catch (e) { v.setAttribute('open', ''); }
    return v;
  }

  // ---------- Arranque ----------
  function usar(sb, o) {
    cliente = sb || null; appDef = (o && o.app) || appDef; uidDef = (o && o.uid) || uidDef;
    enviar();
  }
  w.addEventListener('online', () => { enviar(); });
  w.addEventListener('offline', () => { avisar(); });
  d.addEventListener('visibilitychange', () => { if (d.visibilityState === 'visible') enviar(); });
  setInterval(() => { if (ultimo.pendientes && enLinea()) enviar(); }, CADA);
  if (d.readyState === 'loading') d.addEventListener('DOMContentLoaded', () => avisar()); else avisar();

  // La app marca respuestas que en verdad son un rechazo: CFX_COLA.revisar('mi_rpc', (data, op) => data.ok === false ? 'motivo' : null)
  function revisar(rpc, fn) { if (typeof fn === 'function') revisores[String(rpc)] = fn; else delete revisores[String(rpc)]; }

  w.CFX_COLA = { usar, poner, revisar, enviar, reintentar, descartar, pendientes, leer, guardar, recuperar, bandeja, necesitaRed, enLinea, hace,
    al(fn) { if (typeof fn === 'function') { oyentes.push(fn); try { fn(ultimo); } catch (e) { /* nada */ } } return () => { const i = oyentes.indexOf(fn); if (i >= 0) oyentes.splice(i, 1); }; },
    estado: () => ultimo };
})();
