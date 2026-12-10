/* CodeFix · Núcleo · Sensación Premium (mismo archivo en cada repositorio).
   CFX_PREMIUM.marcar({ premium, id, hasta, beneficios })  → con Premium la app se ve dorada (cinta dorada bajo la cabecera, pestaña activa y botón + dorados)
   y la primera vez muestra "¡Ya eres Premium!" con lo que incluye. Sin Premium no cambia nada.
   G198 ⭐ CFX_PLAN.pintar(el, o) → "Mi plan" IGUAL en las apps (maqueta BiciTaller/Billetera): 1) tu plan (Free · Premium activo · Prueba) con
        hasta cuándo y 📊 Tu uso (barras) · 2) Planes: Gratis y Premium lado a lado (precio, beneficios, "✓ Tu plan", botón pagar/renovar)
        + tabla Free/Premium opcional · 3) 🧩 Módulos: packs y cada módulo suelto (CFX_MODULOS_TIENDA, solo el dueño). Cada app pone SUS datos:
        o = { rpc, plan: 'free'|'premium'|'prueba', hasta, nota (reemplaza el 'Hasta el…'), nombre ('Premium'|'Pro'), uso: [{ t, n, de }] (de vacío = sin límite), usoNota,
              free: { nombre, descripcion, beneficios[] }, premium: { nombre, descripcion, beneficios[], mensual, anual }, comparar: [[t, free, pro]],
              dueno, noDueno, pagar() (por defecto CFX_PAGOS.abrir), alPagar, extra: nodo|html (debajo de los planes), pie,
              modulos: { alCambiar } | false }.  Precios y comprobante en revisión salen solos de cfx_pago_estado si no vienen.
        Ningún texto se corta letra a letra (corta por palabras) de 320 px a PC. */
(function () {
  'use strict';
  const IC = (e, n, c) => (window.CodeFixIconos ? window.CodeFixIconos.ic(n, c) : e);  // QA 1.7: ícono escrito en el código (emoji si iconos.js aún no cargó)
  if (window.CFX_PREMIUM) return;
  const css = document.createElement('style');
  css.textContent =
    'html.cfx-premium:not(.cfx-con-cinta) body::before{content:"";position:fixed;top:0;left:0;right:0;height:3px;z-index:2147482000;background:linear-gradient(90deg,#f7d774,#d9a21b,#f7d774);pointer-events:none}' +
    'html.cfx-premium nav.cfx-barra>.on,html.cfx-premium nav.cfx-barra>.activo,html.cfx-premium nav.cfx-barra>[aria-current="page"]{color:#c58b00!important}' +
    'html.cfx-premium nav.cfx-barra .cfx-mas>:first-child,html.cfx-premium nav.cfx-barra .cfx-mas .cfx-ico,html.cfx-premium nav.cfx-barra .nuevo span:first-child{background:linear-gradient(135deg,#f7d774,#d9a21b)!important;color:#3b2a00!important}' +
    '@media(min-width:900px){html.cfx-premium nav.cfx-barra>.cfx-mas{background:linear-gradient(135deg,#f7d774,#d9a21b)!important;color:#3b2a00!important;box-shadow:none!important}html.cfx-premium nav.cfx-barra>.cfx-mas *,html.cfx-premium nav.cfx-barra>.cfx-mas .cfx-ico{background:none!important;box-shadow:none!important}}' +  // G178: en PC el + vuelve dorado, sin sombra
    'dialog.cfx-hola{border:0;padding:0;margin:auto auto 0;width:100%;max-width:520px;background:transparent}dialog.cfx-hola::backdrop{background:rgba(15,23,42,.55)}' +
    '@media(min-width:600px){dialog.cfx-hola{margin:auto}}' +
    '.cfx-hola>div{background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);border-radius:20px 20px 0 0;padding:20px 16px calc(18px + env(safe-area-inset-bottom));font-family:var(--cfx-letra,system-ui,sans-serif);text-align:center}' +
    '@media(min-width:600px){.cfx-hola>div{border-radius:20px}}.cfx-hola h2{margin:4px 0}.cfx-hola p{color:var(--cfx-texto-2,#5b6472);margin:6px 0}' +
    '.cfx-hola ul{text-align:left;margin:10px 0;padding-left:20px}.cfx-hola button{width:100%;min-height:46px;border:0;border-radius:12px;font:inherit;font-weight:800;margin-top:8px;cursor:pointer;background:linear-gradient(135deg,#f7d774,#d9a21b);color:#3b2a00}' +
    // G198 ⭐ Mi plan universal
    '.cfxp{display:grid;gap:12px;min-width:0}.cfxp.cfxp *{box-sizing:border-box;overflow-wrap:break-word;word-break:normal;hyphens:manual;min-width:0}' +
    '.cfxp p{margin:4px 0}.cfxp .cfxp-sub{color:var(--cfx-texto-2,#5b6472);font-size:13px;line-height:1.4}' +
    '.cfxp-caja{border:1px solid var(--cfx-borde,rgba(100,116,139,.3));border-radius:16px;padding:14px;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,inherit)}' +
    '.cfxp-caja.cfxp-oro{border:2px solid #d9a21b;background:color-mix(in srgb,#d9a21b 7%,var(--cfx-tarjeta,#fff))}' +
    '.cfxp h3{margin:0;font-size:17px;line-height:1.25;display:flex;flex-wrap:wrap;align-items:baseline;gap:4px 8px}.cfxp h4{margin:12px 0 4px;font-size:15px}' +
    '.cfxp-sec{margin:8px 0 0;font-size:18px}.cfxp-tag{display:inline-block;font-size:12px;font-weight:800;padding:2px 10px;border-radius:99px;white-space:nowrap;background:var(--cfx-fondo-2,rgba(100,116,139,.14))}' +
    '.cfxp-tag.cfxp-t-oro{background:linear-gradient(135deg,#f7d774,#d9a21b);color:#3b2a00}.cfxp-tag.cfxp-t-rev{background:rgba(217,162,27,.2)}' +
    '.cfxp-uso{margin-top:8px}.cfxp-uso .cfxp-f{display:flex;flex-wrap:wrap;justify-content:space-between;gap:2px 10px;font-size:13px}.cfxp-uso .cfxp-f b{white-space:nowrap}' +
    '.cfxp-barra{height:8px;border-radius:99px;background:var(--cfx-fondo-2,rgba(100,116,139,.18));overflow:hidden;margin-top:4px}.cfxp-barra i{display:block;height:100%;border-radius:99px;background:var(--brand,var(--cfx-primario,#2563eb))}' +
    '.cfxp-barra.cfxp-b-alto i{background:#d9a21b}.cfxp-barra.cfxp-b-lleno i{background:#dc2626}' +
    '.cfxp-planes{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr));align-items:stretch}' +
    '.cfxp-plan{display:flex;flex-direction:column;gap:2px}.cfxp-plan.cfxp-on{box-shadow:0 0 0 2px var(--brand,var(--cfx-primario,#2563eb)) inset}.cfxp-plan.cfxp-oro.cfxp-on{box-shadow:0 6px 18px rgba(217,162,27,.25)}' +
    '.cfxp-precio{font-size:20px;font-weight:800;margin:4px 0 0}.cfxp-precio small{font-size:13px;font-weight:600;color:var(--cfx-texto-2,#5b6472);white-space:nowrap}' +
    '.cfxp-plan ul{margin:8px 0 0;padding-left:20px;display:grid;gap:4px;font-size:14px;line-height:1.35}.cfxp-plan .cfxp-btn{margin-top:auto;padding-top:10px}' +
    '.cfxp-btn button{width:100%;min-height:46px;border-radius:12px;font:inherit;font-weight:800;cursor:pointer;border:0;white-space:normal;line-height:1.2;padding:6px 12px;background:linear-gradient(135deg,#f7d774,#d9a21b);color:#3b2a00}' +
    '.cfxp-btn button:disabled{opacity:.6}.cfxp-comp{width:100%;border-collapse:collapse;font-size:13px}.cfxp-comp th,.cfxp-comp td{padding:6px 4px;border-bottom:1px solid var(--cfx-borde,rgba(100,116,139,.2));text-align:center;vertical-align:top}' +
    '.cfxp-comp th:first-child,.cfxp-comp td:first-child{text-align:left;width:55%}.cfxp-comp summary{cursor:pointer;font-weight:700}' +
    '.cfxp-como{margin:4px 0 0;padding-left:20px;display:grid;gap:6px;font-size:14px;line-height:1.4}' +
    '.cfxp-aviso{border-radius:12px;padding:10px 12px;background:rgba(217,162,27,.14);font-size:14px}.cfxp-aviso.cfxp-mal{background:rgba(220,38,38,.12)}';
  document.head.appendChild(css);
  const esc = (s) => window.CFX_ESC(s);  // seguro.js (núcleo)
  function hola(o) {
    if (window.CFX_SIN_HOLA || document.querySelector('dialog.cfx-pago')) return;  // primero va la pantalla de pago/activación (CFX_SIN_HOLA: pruebas)
    const k = 'cfx-premium-hola-' + o.id + '-' + String(o.hasta || '').slice(0, 10);
    try { if (localStorage.getItem(k)) return; localStorage.setItem(k, '1'); } catch (e) { return; }
    const d = document.createElement('dialog');
    d.className = 'cfx-hola';
    d.innerHTML = '<div><div style="font-size:52px">' + IC('⭐', 'estrella', 'oro solo') + '</div><h2>¡Ya eres Premium!</h2><p>Gracias por apoyar. Esto es lo que tienes ahora:</p>' +
      ((o.beneficios || []).length ? '<ul>' + o.beneficios.map((b) => '<li>' + esc(b) + '</li>').join('') + '</ul>' : '') +
      (o.hasta && !/infinity/i.test(String(o.hasta)) ? '<p>Activo hasta el <b>' + new Date(o.hasta).toLocaleDateString('es-CL') + '</b>.</p>' : '') +
      '<button type="button">¡Vamos!</button></div>';
    document.body.appendChild(d);
    try { d.showModal(); } catch (e) { d.setAttribute('open', ''); }
    d.querySelector('button').onclick = () => { d.close(); d.remove(); };
  }
  function marcar(o) {
    o = o || {};
    document.documentElement.classList.toggle('cfx-premium', !!o.premium);
    try { if (o.premium) localStorage.setItem('cfx-premium', '1'); else localStorage.removeItem('cfx-premium'); } catch (e) { /* lleno */ }
    if (o.premium && o.id) setTimeout(() => hola(o), 2500);
  }
  window.CFX_PREMIUM = { marcar };

  // G198 ⭐ Mi plan universal (ver arriba). Devuelve la caja montada.
  const pesos = (n) => '$' + Math.round(Number(n) || 0).toLocaleString('es-CL');
  const fechaL = (d) => new Date(/^\d{4}-\d{2}-\d{2}$/.test(String(d)) ? d + 'T12:00' : d).toLocaleDateString('es-CL', { day: 'numeric', month: 'long', year: 'numeric' });
  function pintarPlan(el, o) {
    o = o || {};
    if (!el) return null;
    const nom = o.nombre || 'Premium', plan = o.plan === 'premium' || o.plan === 'prueba' ? o.plan : 'free';
    const fr = o.free || {}, pr = o.premium || {}, dueno = o.dueno !== false;
    const caja = document.createElement('div');
    caja.className = 'cfxp';
    const lista = (l) => (l || []).filter(Boolean).length ? '<ul>' + l.filter(Boolean).map((b) => '<li>' + esc(b) + '</li>').join('') + '</ul>' : '';
    const barra = (u) => {
      const sin = u.de == null || u.de === '' || !isFinite(Number(u.de)), pct = sin ? 0 : Math.min(100, Math.round(100 * (Number(u.n) || 0) / Math.max(Number(u.de) || 0, 1)));
      return '<div class="cfxp-uso"><div class="cfxp-f"><span>' + esc(u.t) + '</span><b>' + esc(sin ? (u.n == null ? '' : u.n + ' · ') + 'sin límite' : (Number(u.n) || 0) + ' de ' + u.de) + '</b></div>' +
        (sin ? '' : '<div class="cfxp-barra' + (pct >= 100 ? ' cfxp-b-lleno' : pct >= 80 ? ' cfxp-b-alto' : '') + '"><i style="width:' + pct + '%"></i></div>') + '</div>';
    };
    let T = null, cxU = null;  // G198 #6: T = cfx_modulos_tienda (qué módulos usa y paga) · cxU = último cfx_pago_estado
    const conMods = !!(o.modulos && dueno && window.CFX_MODULOS_TIENDA && o.rpc);
    function resMods() {  // 🧩 lo que usa y lo que paga (debajo de "Tu plan")
      if (!T || !(T.modulos || []).length) return '';
      const L = T.modulos;
      if (!T.activo) return '<p class="cfxp-sub" data-cfxp-modres>' + IC('🧩 ', 'apps') + '<b>Módulos:</b> ' + L.length + ' en tu app, gratis por ahora.</p>';
      const uso = L.filter((m) => m.activo), pag = uso.filter((m) => m.origen === 'pago' && !m.plan), inc = uso.filter((m) => m.plan || !m.vende), otro = uso.length - pag.length - inc.length;
      return '<p class="cfxp-sub" data-cfxp-modres>' + IC('🧩 ', 'apps') + '<b>Módulos:</b> ' + uso.length + ' en uso' +
        (uso.length ? ' (' + [pag.length ? pag.length + ' pagado' + (pag.length === 1 ? '' : 's') : '', inc.length ? inc.length + ' incluido' + (inc.length === 1 ? '' : 's') : '', otro > 0 ? otro + ' de regalo o prueba' : ''].filter(Boolean).join(' · ') + ')' : '') + '.</p>';
    }
    function como() {  // ℹ️ Cómo funciona: todos parten Free · Premium · módulos (gratis por ahora o al mes) · pack con todo = Premium gratis
      if (!conMods) return '';
      const d = T ? (T.premium ? T.descuento : T.descuento_pro) : 0, pk = T && (T.packs || []).some((p) => p.premium);
      const l = [IC('🌱 ', 'planta') + 'Todos parten en <b>' + esc(fr.nombre || 'Gratis') + '</b>: la app funciona completa, sin plazo.',
        IC('⭐ ', 'estrella', 'oro') + '<b>' + esc(pr.nombre || nom) + '</b>: suma lo avanzado' + (d ? ' y pagas ' + d + '% menos en módulos' : '') + '.',
        IC('🧩 ', 'apps') + '<b>Módulos</b>: ' + (T && T.activo ? 'pagas solo los que usas, al mes o al año (cada uno o en pack).' : 'por ahora son gratis. Más adelante se pagarán al mes; te avisamos antes.')];
      if (pk) l.push(IC('💎 ', 'diamante') + 'El <b>pack con todos los módulos</b> trae ' + esc(pr.nombre || nom) + ' gratis.');
      return '<section class="cfxp-caja" data-cfxp-como><h4 style="margin-top:0">' + IC('ℹ️ ', 'info') + 'Cómo funciona</h4><ul class="cfxp-como">' + l.map((x) => '<li>' + x + '</li>').join('') + '</ul></section>';
    }
    function html(cx) {
      const n = (cx && cx.config && cx.config.negocio) || {}, u = cx && cx.ultimo;
      const mensual = pr.mensual != null ? pr.mensual : n.mensual, anual = pr.anual != null ? pr.anual : n.anual;
      const pend = !!(o.pendiente || (u && u.estado === 'pendiente' && !u.producto));
      const titulo = plan === 'premium' ? IC('⭐ ', 'estrella', 'oro') + esc(nom) + ' activo' : plan === 'prueba' ? IC('🎁 ', 'regalo') + 'Prueba ' + esc(nom) : 'Plan ' + esc(fr.nombre || 'Gratis');
      const hasta = o.nota ? o.nota : o.hasta && !/infinity/i.test(String(o.hasta)) ? (plan === 'prueba' ? 'Gratis hasta el ' : 'Hasta el ') + fechaL(o.hasta) + '.' : plan === 'free' ? 'Funciona gratis para siempre. No se borra nada.' : '';
      const uso = (o.uso || []).filter((x) => x && x.t);
      const pagar = o.pagar || (window.CFX_PAGOS && o.rpc ? () => window.CFX_PAGOS.abrir({ rpc: o.rpc, alPagar: o.alPagar }) : null);
      const btn = !dueno ? '<p class="cfxp-sub">' + esc(o.noDueno || 'Pídele al dueño del negocio que active ' + nom + '.') + '</p>'
        : pagar ? '<div class="cfxp-btn"><button type="button" data-cfxp-pagar' + (pend ? ' disabled' : '') + '>' + (pend ? IC('⏳ ', 'arena') + 'Pago en revisión' : plan === 'premium' ? IC('🔁 ', 'repetir') + 'Renovar ' + esc(nom) : IC('⭐ ', 'estrella', 'oro') + 'Pasar a ' + esc(nom)) + '</button></div>' : '';
      const comp = (o.comparar || []).length ? '<details class="cfxp-caja cfxp-comp"><summary>' + esc(fr.nombre || 'Gratis') + ' y ' + esc(pr.nombre || nom) + ': todo lado a lado</summary><table class="cfxp-comp"><tr><th></th><th>' + esc(fr.nombre || 'Gratis') + '</th><th>' + esc(pr.nombre || nom) + '</th></tr>' +
        o.comparar.map((r) => '<tr><td>' + esc(r[0]) + '</td><td>' + esc(String(r[1] == null ? '' : r[1])) + '</td><td>' + esc(String(r[2] == null ? '' : r[2])) + '</td></tr>').join('') + '</table></details>' : '';
      return '<section class="cfxp-caja' + (plan === 'free' ? '' : ' cfxp-oro') + '" data-cfxp-yo><p class="cfxp-sub" style="margin:0">Tu plan</p><h3>' + titulo + (pend ? ' <span class="cfxp-tag cfxp-t-rev">' + IC('⏳ ', 'arena') + 'Pago en revisión</span>' : '') + '</h3>' +
          (hasta ? '<p class="cfxp-sub">' + esc(hasta) + '</p>' : '') +
          (u && u.estado === 'rechazado' && !u.producto ? '<p class="cfxp-aviso cfxp-mal">Tu último comprobante fue rechazado' + (u.motivo ? ': ' + esc(u.motivo) : '') + '.</p>' : '') +
          (uso.length ? '<h4>' + IC('📊 ', 'grafico') + 'Tu uso</h4>' + uso.map(barra).join('') : '') + (o.usoNota ? '<p class="cfxp-sub">' + esc(o.usoNota) + '</p>' : '') + resMods() + '</section>' + como() +
        '<h3 class="cfxp-sec">Planes</h3><div class="cfxp-planes">' +
          '<div class="cfxp-caja cfxp-plan' + (plan === 'free' ? ' cfxp-on' : '') + '">' + (plan === 'free' ? '<span class="cfxp-tag" style="align-self:flex-start">' + IC('✓ ', 'check') + 'Tu plan</span>' : '') +
            '<h3>' + esc(fr.nombre || 'Gratis') + '</h3><p class="cfxp-precio">Gratis <small>para siempre</small></p>' + (fr.descripcion ? '<p class="cfxp-sub">' + esc(fr.descripcion) + '</p>' : '') + lista(fr.beneficios) + '</div>' +
          '<div class="cfxp-caja cfxp-plan cfxp-oro' + (plan !== 'free' ? ' cfxp-on' : '') + '">' + (plan !== 'free' ? '<span class="cfxp-tag cfxp-t-oro" style="align-self:flex-start">' + IC('✓ ', 'check') + (plan === 'prueba' ? 'En prueba' : 'Tu plan') + '</span>' : '') +
            '<h3>' + IC('⭐ ', 'estrella', 'oro') + esc(pr.nombre || nom) + '</h3>' +
            (mensual ? '<p class="cfxp-precio">' + pesos(mensual) + '<small>/mes</small>' + (anual ? ' <small>· ' + pesos(anual) + '/año' + (anual < mensual * 12 ? ' (ahorras ' + Math.round(100 - anual * 100 / (mensual * 12)) + '%)' : '') + '</small>' : '') + '</p>' : '') +
            (pr.descripcion ? '<p class="cfxp-sub">' + esc(pr.descripcion) + '</p>' : '') + lista(pr.beneficios) + btn + '</div>' +
        '</div>' + comp + '<div data-cfxp-extra></div>' +
        (o.pie ? '<p class="cfxp-sub">' + esc(o.pie) + '</p>' : '');
    }
    const arriba = document.createElement('div');
    arriba.style.cssText = 'display:grid;gap:12px;min-width:0';
    caja.appendChild(arriba);
    function montar(cx) {
      if (cx) cxU = cx; else cx = cxU;
      arriba.innerHTML = html(cx);
      const b = arriba.querySelector('[data-cfxp-pagar]'), pagar = o.pagar || (window.CFX_PAGOS && o.rpc ? () => window.CFX_PAGOS.abrir({ rpc: o.rpc, alPagar: o.alPagar }) : null);
      if (b && pagar) b.onclick = () => pagar();
      const ex = arriba.querySelector('[data-cfxp-extra]');
      if (o.extra) { if (typeof o.extra === 'string') ex.innerHTML = o.extra; else ex.appendChild(o.extra); } else ex.remove();
    }
    el.innerHTML = '';
    el.appendChild(caja);
    montar(null);
    // 🧩 Módulos: packs + cada módulo suelto, una sola vez (solo el dueño).
    if (conMods) {
      const m = document.createElement('section');
      m.setAttribute('data-cfxp-mods', '');
      m.innerHTML = '<h3 class="cfxp-sec">' + IC('🧩 ', 'apps') + 'Módulos</h3><p class="cfxp-sub">Packs y módulos sueltos: sumas solo lo que tu negocio usa.</p><div></div>';
      caja.appendChild(m);
      const t = window.CFX_MODULOS_TIENDA.montar(m.lastChild, { rpc: o.rpc, alCambiar: (o.modulos && o.modulos.alCambiar) || (() => setTimeout(() => location.reload(), 1500)) });
      if (t && t.cargar) Promise.resolve(t.cargar()).then((D) => { if (D && caja.isConnected) { T = D; montar(null); } }).catch(() => { /* sin tienda: queda igual */ });
    }
    if (o.rpc) Promise.resolve().then(() => o.rpc('cfx_pago_estado')).then((cx) => { if (cx && caja.isConnected) montar(cx); }).catch(() => { /* sin precios: queda igual */ });
    return caja;
  }
  window.CFX_PLAN = { pintar: pintarPlan };
})();
