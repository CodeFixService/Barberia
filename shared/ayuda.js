/* CodeFix · Núcleo · Cabecera, Ayuda y Ajustes (mismo archivo en cada repositorio).
   CFX_AYUDA.iniciar({ rpc, app, admin, premium, nombre, foto, cuenta, panel… })  → al entrar con sesión: cabecera común [campana][FREE/PRO][foto]; la foto abre el menú con
       · Guía para partir: lo que le falta configurar al negocio (cfx_guia). No se marca como listo hasta que lo hace de verdad,
         y se le muestra en el Resumen 1 vez por inicio de sesión (✕ = hasta el próximo inicio; "No mostrar más" = nunca). Cada paso lleva directo al campo (G43).
       · Chat con soporte: escribe y le respondes desde el Centro de Mando → Mensajes (cfx_chat_*). El globo muestra lo no leído.
       · Términos y condiciones según el tipo de negocio (ley chilena: 19.496 del consumidor y 19.628 modificada por la 21.719 de datos personales).
       · Política de privacidad y aceptación con versión (CFX_LEGAL; cfx_legal_* en sql/legal.sql).
       · Mis datos y privacidad: consentimientos, copia de los datos y solicitudes de derechos (CFX_LEGAL.misDatos; cfx_consent_*, cfx_derecho_* en sql/legal.sql).
   CFX_AYUDA.chat({ rpc }) · CFX_AYUDA.terminos(app) · CFX_AYUDA.guia()  (también se pueden abrir sueltos).
   CFX_AJUSTES.montar(el, secciones) → Ajustes en cuadrícula de tarjetas (igual en las 7 apps).
   CFX_MODULOS.activo(clave, rpc) → si el módulo (chat, calificaciones, cupones, sellos) está prendido desde el Centro de Mando. */
(function () {
  'use strict';
  if (window.CFX_AYUDA) return;
  const esc = (s) => window.CFX_ESC(s);  // seguro.js (núcleo)
  const yo = document.currentScript && document.currentScript.src;
  const RAIZ = yo ? yo.replace(/(shared|js)\/ayuda\.js.*$/, '') : location.origin + '/';
  const color = () => getComputedStyle(document.documentElement).getPropertyValue('--brand').trim() || getComputedStyle(document.documentElement).getPropertyValue('--marca').trim() || (document.querySelector('meta[name="theme-color"]') || {}).content || '#2563eb';
  // Dirección de cada app y del Centro de Mando según dónde se abre (un solo lugar para las 7):
  //  · Cloudflare Workers (<worker>.<cuenta>.workers.dev) → <worker>.<cuenta>.workers.dev
  //  · dominio propio (mando.codefix.app)                → <sub>.codefix.app
  //  · pruebas, GitHub Pages o Pages.dev                 → los Workers de la cuenta
  const CUENTA_WORKERS = 'juanjosuecastilloloyola.workers.dev';
  // G33 · Dominio de CodeFix ✅ (cfx_sitio, lo guarda el CM): los links entre apps, QR y "compartir" usan https://<sub>.<dominio>/.
  const SUBS = { saas: 'cm', aplicaciones: 'despega', barberia: 'barberia', emprendedor: 'billetera', taller: 'bicitaller', estacionamiento: 'estaciona' };
  function dom() { try { const s = JSON.parse(localStorage.getItem('cfx:sitio') || 'null'); return s && s.activo && /^[a-z0-9.-]+\.[a-z]{2,24}$/.test(s.dominio || '') ? s.dominio : ''; } catch (e) { return ''; } }
  function web(worker, sub) {
    const h = location.hostname, p = h.split('.'), d = dom();
    if (d && SUBS[worker]) return 'https://' + SUBS[worker] + '.' + d + '/';
    if (window.CFX_HOST_AJENO) return 'https://' + worker + '.' + CUENTA_WORKERS + '/';  // dominio propio de una tienda (la app lo marca): no es un subdominio de CodeFix
    if (/\.workers\.dev$/.test(h) && p.length >= 4) return 'https://' + worker + '.' + p.slice(1).join('.') + '/';
    if (/^(localhost|127\.|\d+\.\d+\.\d+\.\d+$)|github\.io$|pages\.dev$/.test(h) || p.length < 2) return 'https://' + worker + '.' + CUENTA_WORKERS + '/';
    return 'https://' + sub + '.' + (p.length >= 3 ? p.slice(1).join('.') : h) + '/';
  }
  const panelCM = () => web('saas', 'cm') + 'admin/';
  const css = document.createElement('style');
  css.textContent =
    // Cabecera común: [campana][FREE/PRO][foto] a la derecha del encabezado de cada app.
    '.cfx-oc{display:none!important}.cfx-cab{display:flex;align-items:center;gap:8px;margin-left:auto;flex:none;position:relative;z-index:1}' +
    '.cfx-cab.cfx-fija{position:fixed;top:calc(8px + env(safe-area-inset-top));right:10px;z-index:2147481000}' +
    '.cfx-cab>[data-cfx-campana]{margin:0!important;flex:none}' +
    '.cfx-atajo{display:inline-flex;align-items:center;gap:5px;height:32px;padding:0 11px;border-radius:99px;text-decoration:none;flex:none;font:800 12.5px/1 var(--cfx-letra,system-ui,sans-serif);' +
    'color:var(--brand,var(--marca,#2563eb));background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 13%,transparent);box-shadow:inset 0 0 0 1px color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 35%,transparent)}' +
    '.cfx-atajo svg{flex:none}' +
    '.cfx-cab>.cfx-atajo{display:inline-flex!important;flex-direction:row!important;align-items:center!important;justify-content:center;gap:5px!important;width:auto!important;height:32px!important;min-width:0!important;min-height:0!important;padding:0 11px!important;margin:0!important;' +
    'font:800 12.5px/1 var(--cfx-letra,system-ui,sans-serif)!important;border:0!important;border-radius:99px!important;background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 13%,transparent)!important;color:var(--brand,var(--marca,#2563eb))!important;box-shadow:none!important}' +
    '.cfx-cab>.cfx-atajo.cfx-oc,.cfx-cab>.cfx-atajo[hidden]{display:none!important}' +
    '.cfx-cab>.cfx-atajo svg{width:16px!important;height:16px!important;margin:0!important}.cfx-cab>.cfx-atajo span{font-size:12.5px!important;line-height:1!important}' +
    '@media(max-width:600px){.cfx-atajo span{display:none}.cfx-cab>.cfx-atajo{width:36px!important;height:36px!important;padding:0!important;gap:0;justify-content:center;border-radius:50%!important}.cfx-cab>.cfx-atajo svg{width:18px!important;height:18px!important}}' +
    // Campana del mismo tamaño que la foto: redonda, con borde suave y el dibujo al centro.
    '.cfx-cab>[data-cfx-campana]{width:36px!important;height:36px!important;min-width:0!important;min-height:0!important;padding:0!important;border-radius:50%!important;display:grid!important;place-items:center!important;position:relative;' +
    'background:var(--cfx-tarjeta,#fff)!important;border:1px solid var(--cfx-borde,#e2e7ec)!important;box-shadow:0 1px 3px rgba(15,23,42,.08)!important;color:var(--cfx-texto,#111827)!important}' +
    '.cfx-cab>[data-cfx-campana]>svg{width:20px!important;height:20px!important;margin:0!important;display:block}' +
    '.cfx-sel-btn{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:40px;padding:0 12px;border-radius:12px;border:1px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-campo,#f3f5f8);color:var(--cfx-texto,#111827);font:700 14px/1 var(--cfx-letra,system-ui,sans-serif);cursor:pointer;white-space:nowrap}' +
    '.cfx-sel-btn svg{flex:none;opacity:.7}.cfx-ayuda .ca-op.ca-mal b{color:var(--cfx-mal,#dc2626)}' +
    '.cfx-cuenta-g{margin:16px 0 8px}.cfx-cg-t{font:800 12px/1 var(--cfx-letra,system-ui,sans-serif);letter-spacing:.08em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472);margin:0 2px 10px}' +
    '.cfx-srv{margin:0 0 14px}.cfx-srv-pista{display:flex;align-items:flex-start;gap:10px;overflow-x:auto;scroll-snap-type:x mandatory;scrollbar-width:none;padding:2px 2px 6px}.cfx-srv-pista::-webkit-scrollbar{display:none}' +
    '.cfx-srv-c{flex:0 0 calc(100% - 28px);scroll-snap-align:start;box-sizing:border-box;border-radius:18px;border:1px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-tarjeta,#fff);box-shadow:var(--cfx-sombra,none);padding:12px 14px;transition:transform .2s cubic-bezier(.2,.8,.2,1)}' +
    '@media(min-width:700px){.cfx-srv-c{flex-basis:calc(50% - 10px)}}' +
    '.cfx-srv-cab{display:flex;align-items:center;gap:8px;width:100%;min-height:36px;padding:0;border:0;background:none;color:inherit;font:700 15px/1.2 var(--cfx-letra,system-ui,sans-serif);cursor:pointer;text-align:left}.cfx-srv-cab b{flex:1;min-width:0}' +
    '.cfx-srv-cab svg{flex:none;transition:transform .22s cubic-bezier(.2,.8,.2,1);opacity:.6}.cfx-srv.abierto .cfx-srv-cab svg{transform:rotate(180deg)}' +
    '.cfx-srv-pt{width:10px;height:10px;border-radius:50%;flex:none;background:#94a3b8}.cfx-srv-c.ok .cfx-srv-pt{background:var(--cfx-ok,#16a34a);box-shadow:0 0 0 4px color-mix(in srgb,var(--cfx-ok,#16a34a) 20%,transparent)}.cfx-srv-c.warn .cfx-srv-pt{background:var(--cfx-aviso,#ea580c)}' +
    '.cfx-srv-pc{font-size:13px;color:var(--cfx-texto-2,#5b6472)}.cfx-srv-barra{height:6px;border-radius:3px;background:var(--cfx-campo,#eef2f6);overflow:hidden;margin:8px 0 0}.cfx-srv-barra i{display:block;height:100%;width:0;border-radius:3px;background:var(--brand,var(--marca,#2563eb));transition:width .5s cubic-bezier(.2,.8,.2,1)}' +
    '.cfx-srv-det{display:grid;grid-template-rows:0fr;transition:grid-template-rows .25s cubic-bezier(.2,.8,.2,1)}.cfx-srv-det>div{overflow:hidden;min-height:0}.cfx-srv.abierto .cfx-srv-det{grid-template-rows:1fr}' +
    '.cfx-srv-det h4{margin:12px 0 4px;font-size:12px;letter-spacing:.06em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472)}.cfx-srv-res{margin:10px 0 0;font-size:13px;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-srv-f{display:flex;justify-content:space-between;gap:8px;font-size:13.5px;padding:4px 0;border-top:1px dashed var(--cfx-borde,#e2e7ec)}.cfx-srv-f span{min-width:0;overflow-wrap:anywhere}.cfx-srv-f small{color:var(--cfx-texto-2,#5b6472);flex:none}.cfx-srv-err{display:block;color:var(--cfx-aviso,#ea580c);font-size:12px;margin:2px 0 4px}' +
    '.cfx-srv-puntos{display:flex;justify-content:center;gap:6px}.cfx-srv-puntos i{width:7px;height:7px;border-radius:4px;background:var(--cfx-borde,#d4dae1);cursor:pointer;transition:width .2s,background .2s}.cfx-srv-puntos i.on{width:18px;background:var(--brand,var(--marca,#2563eb))}' +
    '.cfx-av-vacio,.cfx-av-pista{margin:6px 0 12px;color:var(--cfx-texto-2,#5b6472);font-size:14px}.cfx-av-lista{display:flex;flex-direction:column;gap:8px}' +
    '.cfx-av-f{position:relative;display:flex;flex-direction:column;gap:2px;padding:12px 14px;border-radius:14px;background:var(--cfx-campo,#f3f5f8);border:1px solid var(--cfx-borde,#e2e7ec);cursor:pointer;min-width:0}' +
    '.cfx-av-f.nuevo{border-left:4px solid var(--brand,var(--marca,#2563eb))}.cfx-av-f b{font-size:15px;overflow-wrap:anywhere}.cfx-av-f small{color:var(--cfx-texto-2,#5b6472);font-size:12px}.cfx-av-f span{font-size:14px;color:var(--cfx-texto-2,#5b6472);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cfx-av-todos{width:100%;margin:14px 0 4px;min-height:44px;border-radius:12px;border:1.5px solid var(--cfx-borde,#e2e7ec);background:transparent;color:#dc2626;font:700 15px/1 inherit;cursor:pointer}' +
    '.cfx-av-tit{margin:0 0 4px;font-size:18px;line-height:1.3;overflow-wrap:anywhere}.cfx-av-de{margin:0 0 8px;color:var(--cfx-texto-2,#5b6472);font-size:13px}.cfx-av-txt{margin:0 0 12px;font-size:16px;line-height:1.45;white-space:pre-wrap;overflow-wrap:anywhere}.cfx-av-img{display:block;max-width:100%;border-radius:12px;margin:0 0 12px}' +
    '.cfx-av-ir{display:flex;align-items:center;justify-content:center;min-height:44px;border-radius:12px;background:var(--brand,var(--marca,#2563eb));color:#fff!important;font-weight:700;text-decoration:none;margin:0 0 12px}' +
    '.cfx-av-nav{display:flex;align-items:center;justify-content:space-between;gap:8px;margin-top:6px}.cfx-av-nav button{min-height:44px;padding:0 14px;border-radius:12px;border:1.5px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-campo,#f3f5f8);color:var(--cfx-texto,#111827);font:700 14px/1 inherit;cursor:pointer;white-space:nowrap}.cfx-av-nav button:disabled{opacity:.4}.cfx-av-nav small{color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-x-oculta{display:none!important}.cfx-aviso-desl{touch-action:pan-y;user-select:none;-webkit-user-select:none;-webkit-user-drag:none;will-change:transform}.cfx-aviso-desl *{-webkit-user-drag:none}' +
    '@keyframes cfxPista{0%,100%{transform:none}35%{transform:translateX(-42px)}60%{transform:translateX(-42px)}}.cfx-pista{animation:cfxPista 1.1s cubic-bezier(.2,.8,.2,1)}' +
    '.cfx-emerg{position:fixed;inset:auto;width:auto;height:fit-content;box-sizing:border-box;top:calc(10px + env(safe-area-inset-top));left:12px;right:12px;margin:0 auto;max-width:460px;z-index:2147483600;display:flex;gap:12px;align-items:center;padding:12px 14px;border-radius:18px;border:1px solid var(--cfx-borde,#e2e7ec);' +
    'background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);box-shadow:0 18px 44px -12px rgba(15,23,42,.45);font-family:var(--cfx-letra,system-ui,sans-serif);cursor:pointer;touch-action:none;animation:cfxBaja .26s cubic-bezier(.2,.8,.2,1)}' +
    '@keyframes cfxBaja{from{transform:translateY(-120%);opacity:0}}.cfx-emerg b{display:block;font-size:15px;line-height:1.25}.cfx-emerg small{display:block;color:var(--cfx-texto-2,#5b6472);font-size:13px;line-height:1.3;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}.cfx-emerg>div{min-width:0}' +
    '.cfx-emerg-ico{flex:none;width:38px;height:38px;border-radius:50%;display:grid;place-items:center;color:#fff;background:var(--brand,var(--marca,#2563eb))}.cfx-emerg-ico svg{width:20px;height:20px}' +
    // Cabecera más liviana (núcleo 2.31): arriba solo campana + foto (32 px). El plan (PRO/FREE) va en ☰ y en el menú de la foto, no repetido arriba.
    // Teléfono: lo demás de la cabecera (atajos, chips, botones propios) pasa al botón ☰; el nombre de la empresa queda con espacio. PC: todo a la vista.
    '.cfx-cab>[data-cfx-campana],.cfx-cab>.cfx-av,.cfx-cab>.cfx-ham{width:32px!important;height:32px!important;min-width:32px!important;max-height:32px}.cfx-cab>[data-cfx-campana]>svg{width:18px!important;height:18px!important}.cfx-cab>.cfx-av{font-size:12.5px}' +
    '.cfx-cab>.cfx-plan:not(.rol){display:none!important}.cfx-ham{display:none}' +
    '.cfx-cab>.cfx-ham{place-items:center;padding:0!important;margin:0!important;border-radius:50%!important;cursor:pointer;flex:none;background:var(--cfx-tarjeta,#fff)!important;border:1px solid var(--cfx-borde,#e2e7ec)!important;color:var(--cfx-texto,#111827)!important;box-shadow:0 1px 3px rgba(15,23,42,.08)!important}.cfx-cab>.cfx-ham svg{width:18px;height:18px;display:block}' +
    '@media(max-width:600px){.cfx-cab>.cfx-ham{display:grid}.cfx-cab>.cfx-plan,.cfx-cab>.cfx-atajo,.cfx-cab-extra{display:none!important}.cfx-cab{gap:7px}}' +
    '.cfx-cab>a,.cfx-cab>button{transition:transform .12s ease}.cfx-cab>a:active,.cfx-cab>button:active{transform:scale(.92)}' +
    // U7-U9 (núcleo 2.33): arriba solo campana; la foto, el plan, el atajo y ☰ pasan al panel que baja con la pestañita. Sin logo en teléfono.
    // Flecha de volver en su propio cuadrado limpio. PRO = cinta dorada delgada bajo la cabecera.
    '.cfx-cab>.cfx-av,.cfx-cab>.cfx-ham,.cfx-cab>.cfx-plan,.cfx-cab>.cfx-atajo{display:none!important}' +
    '@media(max-width:600px){.cfx-sin-logo{display:none!important}.cfx-cab-h h1::before{display:none!important}}' +
    '.cfx-cab-h .cfx-volver{display:inline-grid;place-items:center!important;width:38px!important;height:38px!important;min-width:38px!important;min-height:0!important;padding:0!important;margin:0 4px 0 0!important;border-radius:12px!important;flex:none;' +
    'background:var(--cfx-tarjeta,#fff)!important;border:1px solid var(--cfx-borde,#e2e7ec)!important;box-shadow:0 2px 10px rgba(15,23,42,.10)!important;color:var(--cfx-texto,#111827)!important;font-size:22px!important;line-height:1!important;text-decoration:none!important}' +
    '.cfx-cab-h .cfx-volver svg{width:20px!important;height:20px!important}.cfx-cab-h .cfx-volver:active{transform:scale(.92)}' +
    '.cfx-cinta{display:none!important}' +
    // Espacio entre la cabecera y lo que sigue (tira de pestañas): la pestañita no la pisa.
    '.cfx-cab-h+:not(dialog):not([hidden]){margin-top:16px!important}' +
    // Pestañita delgada a la orilla derecha, justo bajo la campana (a mano del pulgar derecho); el área para tocar es más grande que el dibujo.
    // Medidas con !important: algunas apps dan estilo a todo botón de la cabecera (alto mínimo, relleno, fondo) y la deformaban.
    '.cfx-pest{position:absolute!important;left:auto!important;right:var(--cfx-pest-d,12px)!important;top:100%;z-index:3;width:34px!important;height:12px!important;min-width:0!important;min-height:0!important;max-height:12px!important;padding:0!important;margin:0!important;' +
    'border:1px solid var(--cfx-borde,#e2e7ec)!important;border-top:0!important;border-radius:0 0 10px 10px!important;font-size:0!important;line-height:0!important;' +
    'background:var(--cfx-tarjeta,#fff)!important;color:var(--cfx-texto-2,#5b6472)!important;display:grid!important;place-items:center;cursor:pointer;box-shadow:0 4px 10px rgba(15,23,42,.10)!important;-webkit-tap-highlight-color:transparent}' +
    '.cfx-pest::before{content:"";position:absolute;inset:-6px -8px -18px}header:has(+nav.tabs.sub) .cfx-pest::before,.cfx-cab:has(+nav.tabs.sub) .cfx-pest::before{bottom:0}.cfx-pest svg{width:12px;height:12px;display:block}.cfx-pest:focus:not(:focus-visible){outline:0}' +
    'html.cfx-premium .cfx-pest{color:#b07a00}.cfx-cab.cfx-fija .cfx-pest{right:1px}' +
    '[data-cfx-campana]{position:relative}[data-cfx-n]::after{content:attr(data-cfx-n);position:absolute;top:-4px;right:-4px;min-width:16px;height:16px;border-radius:8px;background:#dc2626;color:#fff;font:700 10px/16px system-ui,sans-serif;font-style:normal;text-align:center;padding:0 4px;box-sizing:border-box;pointer-events:none;z-index:1}[data-cfx-n-izq]::after{right:auto;left:-4px}' +
    '.cfx-pnl-velo{position:fixed;inset:0;z-index:2147481500;background:rgba(15,23,42,.35);opacity:0;transition:opacity .22s}.cfx-pnl-velo.on{opacity:1}' +
    '.cfx-pnl{position:fixed;top:0;left:50%;width:100%;max-width:520px;z-index:2147481600;box-sizing:border-box;padding:calc(18px + env(safe-area-inset-top)) 14px 6px;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);' +
    'border-radius:0 0 22px 22px;box-shadow:0 12px 32px rgba(15,23,42,.22);font-family:var(--cfx-letra,system-ui,sans-serif);transform:translate(-50%,-105%);transition:transform .26s cubic-bezier(.2,.8,.2,1);touch-action:pan-x}' +
    '.cfx-pnl.on{transform:translate(-50%,0)}html.cfx-premium .cfx-pnl{border-bottom:3px solid #d9a21b}' +
    '.cfx-pnl-yo{display:flex;align-items:center;gap:12px;padding:0 4px 14px;border-bottom:1px solid var(--cfx-borde,#e2e7ec);margin-bottom:6px}.cfx-pnl-yo>div{min-width:0}' +
    '.cfx-pnl-yo .cfx-av{width:56px!important;height:56px!important;min-width:56px!important;max-height:56px;font-size:20px;cursor:default}.cfx-pnl-yo b,.cfx-pnl-yo small{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cfx-pnl-yo b{font-size:17px}.cfx-pnl-yo small{font-size:13px;color:var(--cfx-texto-2,#5b6472);margin-top:2px}.cfx-pnl-yo small.pro{color:#b07a00;font-weight:800}' +
    '.cfx-pnl-op{display:flex;align-items:center;gap:12px;width:100%;min-height:50px;padding:6px 4px;border:0;background:none;color:inherit;font:600 15.5px/1.2 var(--cfx-letra,system-ui,sans-serif);text-align:left;cursor:pointer;border-radius:12px}' +
    '.cfx-pnl-op:active{background:color-mix(in srgb,var(--cfx-texto,#111827) 6%,transparent)}.cfx-pnl-op>span{flex:none;display:grid;place-items:center;width:36px;height:36px;border-radius:11px;background:color-mix(in srgb,var(--brand,#2563eb) 12%,transparent);color:var(--brand,#2563eb)}' +
    '.cfx-pnl-op>span svg{width:19px;height:19px}.cfx-pnl-op b{flex:1;min-width:0;font-weight:650}.cfx-pnl-op small{display:block;font-weight:500;font-size:12.5px;color:var(--cfx-texto-2,#5b6472);margin-top:2px}' +
    '.cfx-pnl-op.rojo{color:#dc2626}.cfx-pnl-op.rojo>span{background:color-mix(in srgb,#dc2626 10%,transparent);color:#dc2626}' +
    '.cfx-pnl-cerrar{display:grid;place-items:center;width:64px;height:24px;margin:4px auto 0;padding:0;border:0;background:none;color:var(--cfx-texto-2,#5b6472);cursor:pointer}.cfx-pnl-cerrar svg{width:18px;height:18px}' +
    // Título de la cabecera: más chico en celular y hasta 2 líneas antes de cortar con "…".
    ':is(button,a):has(> .cfx-titulo){justify-content:flex-start!important}.cfx-titulo{text-align:left;white-space:nowrap!important;display:block!important;overflow:hidden!important;text-overflow:ellipsis;line-height:1.2!important;min-width:0}' +
    '@media(max-width:600px){.cfx-titulo{font-size:clamp(14px,4vw,18px)!important}}' +
    '.cfx-plan{height:24px;min-height:0;padding:0 9px;border-radius:99px;border:0;cursor:pointer;font:800 11px/24px var(--cfx-letra,system-ui,sans-serif);letter-spacing:.06em;' +
    'background:var(--cfx-campo,#eef2f6);color:var(--cfx-texto-2,#5b6472);box-shadow:inset 0 0 0 1px var(--cfx-borde,#e2e7ec)}' +
    '.cfx-plan.pro{background:linear-gradient(135deg,#f7d774,#d9a21b);color:#3b2a00;box-shadow:none}' +
    '.cfx-plan.rol{background:linear-gradient(135deg,#334155,#0f172a);color:#fff;box-shadow:none}' +
    '.cfx-av{width:36px!important;height:36px!important;min-width:36px!important;min-height:0!important;max-height:36px;aspect-ratio:1;border-radius:50%!important;border:0;padding:0!important;cursor:pointer;position:relative;flex:none;display:grid;place-items:center;' +
    'background:var(--brand,var(--marca,#2563eb));color:#fff;font:800 14px/1 var(--cfx-letra,system-ui,sans-serif);box-shadow:0 0 0 2px var(--cfx-tarjeta,#fff),0 0 0 3px var(--cfx-borde,#e2e7ec)}' +
    '.cfx-av img{width:100%!important;height:100%!important;max-width:none!important;border-radius:50%;object-fit:cover;object-position:center;display:block}html.cfx-premium .cfx-av{box-shadow:0 0 0 2px var(--cfx-tarjeta,#fff),0 0 0 4px #d9a21b}' +
    '.cfx-av i{position:absolute;top:-5px;right:-6px;min-width:18px;height:18px;border-radius:9px;background:#dc2626;color:#fff;font:700 11px/18px system-ui,sans-serif;font-style:normal;padding:0 4px;box-sizing:border-box}' +
    '@media(max-width:420px){.cfx-cab{gap:6px}.cfx-plan{padding:0 7px;font-size:10px;letter-spacing:.04em}}' +
    '.cfx-ayuda .ca-yo{display:flex;align-items:center;gap:12px;padding:2px 0 12px;border-bottom:1px solid var(--cfx-borde,#e2e7ec);margin-bottom:6px}.cfx-ayuda .ca-yo .cfx-av{width:46px!important;height:46px!important;max-height:46px;min-width:46px!important;font-size:17px;cursor:default}' +
    '.cfx-ayuda .ca-yo b{display:block;font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.cfx-ayuda .ca-yo small{display:block;color:var(--cfx-texto-2,#5b6472);font-size:12.5px;overflow-wrap:anywhere}.cfx-ayuda .ca-yo>div{min-width:0}' +
    // Núcleo 2.20: ✕ y hoja sin anillo doble al abrir, título repetido escondido, botón propio para subir archivos, ícono del título de la hoja.
    '.cfx-hm-x:focus:not(:focus-visible),.cfx-hm-c:focus{outline:none!important;box-shadow:none!important}.cfx-hm-x:focus-visible{outline:2px solid var(--pf)!important;outline-offset:2px;box-shadow:none!important}' +
    '.cfx-tit-rep{display:none!important}.cfx-hm-cab h2{display:flex;align-items:center;gap:8px}.cfx-hm-ic{flex:none;display:grid;place-items:center;width:30px;height:30px;border-radius:10px;background:color-mix(in srgb,var(--pf) 14%,transparent);color:var(--pf)}.cfx-hm-ic svg{width:18px;height:18px}' +
    '.cfx-hm-cab h2 .cfx-hm-tx{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cfx-arch-in{position:absolute!important;width:1px!important;height:1px!important;opacity:0!important;pointer-events:none!important;overflow:hidden!important;clip:rect(0 0 0 0)!important;margin:0!important;padding:0!important;border:0!important}' +
    '.cfx-arch{display:flex;align-items:center;gap:12px;margin:6px 0 10px;min-width:0}.cfx-arch-b{display:inline-flex!important;align-items:center;justify-content:center;gap:8px;min-height:44px!important;padding:0 16px!important;margin:0!important;border-radius:12px!important;flex:none;' +
    'border:1.5px dashed color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 55%,var(--cfx-borde,#e2e7ec))!important;background:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 8%,var(--cfx-tarjeta,#fff))!important;color:var(--brand,var(--marca,#2563eb))!important;font:700 14px/1 var(--cfx-letra,system-ui,sans-serif)!important;cursor:pointer;width:auto!important}' +
    '.cfx-arch-b svg{width:18px;height:18px;flex:none}.cfx-arch-n{min-width:0;flex:1;font:500 13px/1.3 var(--cfx-letra,system-ui,sans-serif);color:var(--cfx-texto-2,#5b6472);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}' +
    '.cfx-arch-v{flex:none;width:56px;height:56px;border-radius:12px;object-fit:cover;object-position:center;border:1px solid var(--cfx-borde,#e2e7ec);display:block}' +
    // Menú en lista (CFX_AJUSTES / CFX_MENU): filas con ícono, nombre, detalle, dato y ›; igual en las 7 apps.
    '.cfx-aj-w{--pf:var(--brand,var(--marca,#2563eb))}.cfx-aj-g{margin:20px 6px 8px;font:800 12px/1.2 var(--cfx-letra,system-ui,sans-serif);letter-spacing:.06em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-aj-w>.cfx-aj-g:first-child,.cfx-aj-w>.cfx-aj-sec:first-child>.cfx-aj-g{margin-top:4px}' +
    // G113 d · Más en páginas que se deslizan de lado (una categoría por página) + pestañas con el nombre + ⇅ ordenar.
    '.cfx-mm-cab{display:flex;align-items:center;gap:6px;margin:10px 0 6px}.cfx-mm-tabs{flex:1;min-width:0;display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;overscroll-behavior-x:contain;padding:2px}.cfx-mm-tabs::-webkit-scrollbar{display:none}' +
    '.cfx-mm-tab{flex:none;min-height:38px;padding:6px 14px;border-radius:999px;border:1px solid var(--cfx-borde,#dce3ea);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font:700 14px/1.2 var(--cfx-letra,system-ui,sans-serif);cursor:pointer;white-space:nowrap}' +
    '.cfx-mm-tab.on{background:var(--pf);border-color:var(--pf);color:var(--brand-ink,#fff)}' +
    '.cfx-mm-ord{flex:none;width:40px;height:40px;border-radius:12px;border:1px solid var(--cfx-borde,#dce3ea);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font-size:18px;cursor:pointer;padding:0}' +
    '.cfx-mm-pags{display:flex;overflow-x:auto;overflow-y:hidden;scroll-snap-type:x mandatory;scrollbar-width:none;overscroll-behavior-x:contain;align-items:flex-start;-webkit-overflow-scrolling:touch}.cfx-mm-pags::-webkit-scrollbar{display:none}' +
    '.cfx-mm-pags>.cfx-mm-pag{flex:0 0 100%;min-width:0;box-sizing:border-box;scroll-snap-align:start;scroll-snap-stop:always;padding:0 1px}' +
    '.cfx-mm-pag>.cfx-aj-g{margin-top:4px;display:flex;align-items:baseline;gap:8px}.cfx-mm-pag>.cfx-aj-g small{font-weight:600;letter-spacing:0;opacity:.7}' +
    '.cfx-mm-pts{display:flex;justify-content:center;gap:6px;margin:8px 0 4px}.cfx-mm-pts i{width:7px;height:7px;border-radius:50%;background:var(--cfx-borde,#dce3ea)}.cfx-mm-pts i.on{background:var(--pf);width:18px;border-radius:4px}' +
    '.cfx-mm-ol{display:flex;flex-direction:column;gap:8px;margin:0 0 12px}.cfx-mm-ayuda{margin:0 0 4px;color:var(--cfx-texto-2,#5b6472);font-size:14px}' +
    '.cfx-mm-of{display:flex;align-items:center;gap:6px;padding:8px 8px 8px 14px;border-radius:14px;background:var(--cfx-campo,#f1f4f7);border:1px solid var(--cfx-borde,#dce3ea)}.cfx-mm-of b{flex:1;min-width:0;overflow-wrap:anywhere}' +
    '.cfx-mm-of button{flex:none;width:40px;height:40px;border-radius:10px;border:1px solid var(--cfx-borde,#dce3ea);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font-size:17px;cursor:pointer;padding:0}.cfx-mm-of button:disabled{opacity:.35;cursor:default}' +
    '.cfx-mm-fab{align-self:flex-start;margin-top:4px;min-height:40px;padding:0 14px;border-radius:12px;border:1px solid var(--cfx-borde,#dce3ea);background:transparent;color:var(--cfx-texto-2,#5b6472);font:600 14px var(--cfx-letra,system-ui,sans-serif);cursor:pointer}' +
    '@media (prefers-reduced-motion:reduce){.cfx-mm-pags{scroll-behavior:auto}}' +
    // G126: en celular el vertical lo hace siempre el navegador (antes el menú "se pegaba"); el de lado lo maneja deslizarPags.
    '@media (hover:none),(pointer:coarse){.cfx-mm-pags{overflow-x:hidden;scroll-snap-type:none;touch-action:pan-y}}' +
    '.cfx-lista{display:flex!important;flex-direction:column;gap:0!important;margin:0 0 6px!important;padding:0!important;border-radius:20px;overflow:hidden;background:var(--cfx-tarjeta,#fff);' +
    'border:1.5px solid color-mix(in srgb,var(--pf) 18%,var(--cfx-borde,#e2e7ec));box-shadow:0 1px 2px rgba(15,23,42,.05),0 8px 24px -12px rgba(15,23,42,.18)}' +
    '.cfx-lista>.cfx-fila{display:flex!important;align-items:center;gap:12px;width:100%!important;min-height:62px!important;margin:0!important;padding:10px 14px!important;border:0!important;border-radius:0!important;' +
    'border-bottom:1px solid var(--cfx-borde,#e2e7ec)!important;background:transparent!important;color:var(--cfx-texto,#111827)!important;text-align:left!important;justify-content:flex-start!important;box-shadow:none!important;cursor:pointer;font:inherit;transform:none!important;animation:none!important}' +
    '.cfx-lista>.cfx-fila:last-child{border-bottom:0!important}.cfx-lista>.cfx-fila:active{background:color-mix(in srgb,var(--pf) 8%,transparent)!important}' +
    // G113 e · 🖥️ Computador (≥ 900 px): las opciones del menú van una al lado de la otra, TODAS del mismo ancho y alto (grilla pareja),
    //   cada una en su tarjeta (sin la línea de abajo que se ajustaba a cada opción). En las hojas (ventanas) siguen en lista.
    '@media (min-width:900px){.cfx-aj.cfx-lista:not(.cfx-hoja-m .cfx-lista){display:grid!important;grid-template-columns:repeat(auto-fill,minmax(var(--cfx-mm-col,260px),1fr));grid-auto-rows:1fr;gap:10px!important;' +
      'background:none!important;border:0!important;box-shadow:none!important;border-radius:0!important;overflow:visible!important;margin-bottom:10px!important}' +
      '.cfx-aj.cfx-lista:not(.cfx-hoja-m .cfx-lista)>.cfx-fila{height:100%;box-sizing:border-box;border:1.5px solid color-mix(in srgb,var(--pf) 18%,var(--cfx-borde,#e2e7ec))!important;border-radius:16px!important;' +
      'background:var(--cfx-tarjeta,#fff)!important;box-shadow:0 1px 2px rgba(15,23,42,.05),0 6px 18px -12px rgba(15,23,42,.18)!important}' +
      '.cfx-aj.cfx-lista:not(.cfx-hoja-m .cfx-lista)>.cfx-fila:hover{border-color:var(--pf)!important}}' +
    '.cfx-fila-ic{flex:none;width:40px;height:40px;border-radius:13px;display:grid;place-items:center;font-size:20px;line-height:1;background:color-mix(in srgb,var(--pf) 14%,transparent);color:var(--pf)}.cfx-fila-ic svg{width:21px;height:21px}' +
    '.cfx-fila-t{flex:1;min-width:0;display:flex;flex-direction:column;align-items:flex-start;gap:2px;text-align:left!important}.cfx-fila-t b{font:700 15.5px/1.25 var(--cfx-letra,system-ui,sans-serif)}.cfx-fila-t small{font:500 12.5px/1.3 var(--cfx-letra,system-ui,sans-serif);color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-fila-dato{flex:none;max-width:40%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;padding:3px 9px;border-radius:999px;font:800 12px/1.4 var(--cfx-letra,system-ui,sans-serif);background:color-mix(in srgb,var(--pf) 14%,transparent);color:var(--pf)}' +
    '.cfx-fila-chev{flex:none;color:var(--cfx-texto-2,#5b6472);opacity:.7}.cfx-fila-rojo .cfx-fila-t b{color:var(--cfx-mal,#dc2626)}.cfx-fila-rojo .cfx-fila-ic{background:color-mix(in srgb,var(--cfx-mal,#dc2626) 12%,transparent);color:var(--cfx-mal,#dc2626)}' +
    // Perfil compacto arriba del menú (toca y abre Foto y nombre).
    '.cfx-mmas [data-pf-cab]{display:block;margin:0 0 4px;padding:14px;border-radius:20px;background:linear-gradient(135deg,color-mix(in srgb,var(--pf) 14%,var(--cfx-tarjeta,#fff)),var(--cfx-tarjeta,#fff));' +
    'border:1.5px solid color-mix(in srgb,var(--pf) 22%,var(--cfx-borde,#e2e7ec));cursor:pointer;position:relative}.cfx-mmas [data-pf-cab] .cfx-pf-yo{border:0;margin:0;padding:0 26px 0 0}' +
    '.cfx-mmas [data-pf-cab]>.cfx-fila-chev{position:absolute;right:14px;top:50%;translate:0 -50%}' +
    // Hoja desde abajo (encima de la página, que no se mueve).
    '.cfx-hoja-m{position:fixed;inset:0;z-index:45;display:flex;align-items:flex-end;justify-content:center;margin:0!important;padding:0;background:rgba(8,12,24,.55);backdrop-filter:blur(2px);-webkit-backdrop-filter:blur(2px);' +
    'font-family:var(--cfx-letra,system-ui,sans-serif);animation:cfxFundido .18s ease both}.cfx-hoja-m.cfx-hm-sale{opacity:0;transition:opacity .17s}html.cfx-hoja-on{overflow:hidden}' +
    '.cfx-hoja-m>.cfx-hm-c{width:100%;max-width:640px}' +
    '.cfx-hm-c{display:flex;flex-direction:column;max-height:92dvh;border-radius:24px 24px 0 0;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);box-shadow:0 -12px 40px rgba(0,0,0,.28);animation:cfxSube .22s cubic-bezier(.2,.8,.2,1) both;touch-action:pan-y}' +
    '.cfx-hm-cab{position:relative;display:flex;align-items:center;gap:10px;padding:18px 16px 12px;border-bottom:1px solid var(--cfx-borde,#e2e7ec);cursor:grab;flex:none}' +
    '.cfx-hm-tir{position:absolute;left:50%;top:7px;translate:-50% 0;width:42px;height:5px;border-radius:3px;background:var(--cfx-borde,#d6dbe3)}' +
    '.cfx-hm-cab h2{flex:1;min-width:0;margin:0;font:800 18px/1.25 var(--cfx-letra,system-ui,sans-serif);white-space:normal;overflow-wrap:anywhere}' +
    '.cfx-hm-x{flex:none;width:40px!important;height:40px!important;min-height:0!important;padding:0!important;margin:0!important;display:grid!important;place-items:center;border-radius:12px!important;border:1.5px solid var(--cfx-borde,#e2e7ec)!important;background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;cursor:pointer}' +
    '.cfx-hm-zona{overflow:auto;overscroll-behavior:contain;padding:16px 16px calc(28px + env(safe-area-inset-bottom));-webkit-overflow-scrolling:touch}.cfx-hm-zona>.card:first-child,.cfx-hm-zona>.tarjeta:first-child{margin-top:0}' +
    // G42b 🪟 Ventana principal: ✕ arriba + Cerrar abajo. Subventana: tapa a la principal y muestra ← Volver.
    '.cfx-hoja-m.cfx-hm-tapada{display:none!important}.cfx-hm-x.cfx-hm-volver{width:auto!important;display:inline-flex!important;align-items:center;gap:4px;padding:0 12px 0 8px!important;font:700 14px/1 var(--cfx-letra,system-ui,sans-serif)!important}.cfx-hm-volver svg{width:18px;height:18px}' +
    '.cfx-hm-pie{display:flex;justify-content:center;margin:20px 0 0}.cfx-hm-cerrar{min-width:150px!important;min-height:46px!important;margin:0!important;padding:0 22px!important;border-radius:14px!important;border:1.5px solid var(--cfx-borde,#e2e7ec)!important;background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;font:700 15px/1 var(--cfx-letra,system-ui,sans-serif)!important;box-shadow:none!important;cursor:pointer;width:auto!important}' +
    '@media (min-width:700px){.cfx-hoja-m{align-items:center}.cfx-hm-c{border-radius:24px;max-height:86vh}}' +
    '.cfx-reg-b{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 12px}.cfx-reg-b button{flex:1 1 180px;min-height:44px;border-radius:12px;border:1px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font:700 14px var(--cfx-letra,system-ui,sans-serif);cursor:pointer}' +
    '.cfx-reg-b .cfx-reg-todo{color:#dc2626}.cfx-reg-f{padding:10px 12px;border-radius:12px;background:var(--cfx-tarjeta,#fff);border:1px solid var(--cfx-borde,#e2e7ec);margin:0 0 8px;overflow-wrap:anywhere}' +
    '.cfx-reg-f b{display:block}.cfx-reg-f span{display:block;font-size:13.5px;color:var(--cfx-texto-2,#5b6472)}.cfx-reg-f small{font-size:12px;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-toast{position:fixed;left:50%;bottom:calc(96px + env(safe-area-inset-bottom));transform:translate(-50%,20px);opacity:0;transition:.25s;z-index:2147483200;background:#111827;color:#fff;padding:10px 16px;border-radius:12px;font:600 14px var(--cfx-letra,system-ui,sans-serif);max-width:90vw}.cfx-toast.on{opacity:1;transform:translate(-50%,0)}' +
    '.cfx-flecha{display:inline-grid!important;place-items:center;line-height:1!important}.cfx-aj-cab{display:flex;align-items:center;gap:10px;margin:0 0 12px}.cfx-aj-cab h2{margin:0;font-size:19px;line-height:1.2}' +
    '.cfx-aj-volver{flex:none;width:40px;height:40px;min-height:0;padding:0;display:grid;place-items:center;line-height:1;border-radius:12px;border:1px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);font-size:20px;cursor:pointer}' +
    'dialog.cfx-ayuda{position:fixed;inset:0;width:100%;height:100%;max-width:none;max-height:none;margin:0;padding:0;border:0;z-index:2147483100;background:rgba(15,23,42,.55);display:flex;align-items:flex-end;justify-content:center;font-family:var(--cfx-letra,system-ui,sans-serif)}' +
    'dialog.cfx-ayuda::backdrop{background:transparent}@media(min-width:600px){dialog.cfx-ayuda{align-items:center}}' +
    '.cfx-ayuda>div{background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);width:100%;max-width:520px;max-height:92%;display:flex;flex-direction:column;border-radius:20px 20px 0 0;box-sizing:border-box;padding:16px 16px calc(14px + env(safe-area-inset-bottom))}' +
    '@media(min-width:600px){.cfx-ayuda>div{border-radius:20px}}.cfx-ayuda h2{margin:0 0 6px;font-size:19px}.cfx-ayuda h3{font-size:15px;margin:14px 0 4px}.cfx-ayuda p,.cfx-ayuda li{font-size:14px;line-height:1.45;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-ayuda .ca-cuerpo{overflow:auto;flex:1;min-height:0;padding:2px 4px;margin:0 -4px}.cfx-ayuda>div:focus{outline:none}.cfx-ayuda button{min-height:44px;border-radius:12px;border:0;font:inherit;font-weight:700;cursor:pointer;padding:0 12px;background:var(--cfx-campo,#eef2f6);color:var(--cfx-texto,#111827)}' +
    '.cfx-ayuda button.ca-si{background:var(--ca-color);color:#fff}.cfx-ayuda .ca-op{display:flex;align-items:center;gap:10px;width:100%;text-align:left;margin:6px 0;background:var(--cfx-campo,#f3f5f8)}.cfx-ayuda .ca-op b{flex:1}' +
    '.cfx-ayuda .ca-op i{font-style:normal;background:#dc2626;color:#fff;border-radius:10px;padding:1px 7px;font-size:12px}' +
    '.cfx-ayuda .ca-it{display:flex;gap:10px;align-items:flex-start;padding:9px 0;border-top:1px solid var(--cfx-borde,#e2e7ec)}.cfx-ayuda .ca-it:first-child{border-top:0}.cfx-ayuda .ca-it span{font-size:20px;line-height:1}' +
    '.cfx-ayuda .ca-it div{flex:1}.cfx-ayuda .ca-it b{display:block;font-size:14.5px}.cfx-ayuda .ca-it p{margin:2px 0 0;font-size:13px}.cfx-ayuda .ca-it button{min-height:36px;font-size:13px;flex:none}' +
    '.cfx-ayuda .ca-it.ok b{text-decoration:line-through;opacity:.6}.cfx-ayuda .ca-barra{height:8px;border-radius:4px;background:var(--cfx-campo,#eef2f6);overflow:hidden;margin:6px 0 10px}.cfx-ayuda .ca-barra>div{height:100%;background:var(--ca-color)}' +
    '.cfx-ayuda .ca-msjs{display:flex;flex-direction:column;gap:6px;padding:6px 0}.cfx-ayuda .ca-m{max-width:82%;padding:8px 11px;border-radius:14px;font-size:14px;line-height:1.35;white-space:pre-wrap;word-break:break-word}' +
    '.cfx-ayuda .ca-m.yo{align-self:flex-end;background:var(--ca-color);color:#fff;border-bottom-right-radius:4px}.cfx-ayuda .ca-m.el{align-self:flex-start;background:var(--cfx-campo,#eef2f6);border-bottom-left-radius:4px}' +
    '.cfx-ayuda .ca-m small{display:block;opacity:.7;font-size:11px;margin-top:2px}.cfx-ayuda .ca-escribir{display:flex;gap:8px;padding-top:8px}.cfx-ayuda textarea{flex:1;min-height:44px;max-height:120px;border-radius:12px;border:1px solid var(--cfx-borde,#e2e7ec);background:var(--cfx-campo,#f7f9fb);color:inherit;font:inherit;padding:10px 12px;resize:none;box-sizing:border-box}' +
    '.cfx-ayuda .ca-pie{display:flex;gap:8px;margin-top:10px}.cfx-ayuda .ca-pie button{flex:1}' +
    '.cfx-btns-auto{display:flex;flex-wrap:wrap;align-items:center;gap:10px;margin:10px 0}.cfx-btns-auto>*{margin:0!important}' +
    '.cfx-pf-w{margin-bottom:16px}.cfx-pf .cfx-pf-modos{margin-bottom:4px}' +
    // Perfil común (CFX_PERFIL): diseño propio, igual en las 7 apps (no hereda botones ni campos de la app). --pf = color de la app.
    '.cfx-pf-w{--pf:var(--brand,var(--marca,#2563eb));--pf2:color-mix(in srgb,var(--pf) 80%,#000);--pf-borde:color-mix(in srgb,var(--pf) 22%,var(--cfx-borde,#e2e7ec))}' +
    '.cfx-pf{display:flex;flex-direction:column;gap:14px}.cfx-pf label{display:flex;flex-direction:column;gap:6px;font:700 12.5px/1.2 inherit;letter-spacing:.04em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472);margin:0}' +
    '.cfx-pf label small{text-transform:none;letter-spacing:0;font-weight:500}' +
    '.cfx-pf input:not([type=color]),.cfx-pf textarea{width:100%!important;box-sizing:border-box;margin:0!important;min-height:48px;padding:12px 14px!important;border-radius:14px!important;border:1.5px solid var(--pf-borde)!important;' +
    'background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;font:500 16px/1.3 inherit!important;text-transform:none;letter-spacing:0;box-shadow:none!important;outline:0;transition:border-color .15s,box-shadow .15s}' +
    '.cfx-pf textarea{min-height:90px;resize:vertical}.cfx-pf input:focus,.cfx-pf textarea:focus{border-color:var(--pf)!important;box-shadow:0 0 0 4px color-mix(in srgb,var(--pf) 18%,transparent)!important}.cfx-pf input[readonly]{opacity:.7}' +
    // Botones: mismo alto, borde y radio; el principal con degradado y brillo.
    '.cfx-pf button:not([data-c]):not([data-ico]):not([data-m]):not(.cfx-ojo){min-height:48px!important;padding:0 18px!important;margin:0!important;border-radius:14px!important;border:1.5px solid var(--pf-borde)!important;' +
    'background:var(--cfx-tarjeta,#fff)!important;color:var(--cfx-texto,#111827)!important;font:700 15px/1.2 inherit!important;box-shadow:0 1px 2px rgba(15,23,42,.06)!important;cursor:pointer;width:auto;transition:transform .12s,box-shadow .15s}' +
    '.cfx-pf button:not(.cfx-ojo):active{transform:scale(.97)}.cfx-pf button:disabled{opacity:.55}' +
    '.cfx-pf .cfx-pf-si{width:100%!important;border:0!important;color:#fff!important;background:linear-gradient(135deg,var(--pf),var(--pf2))!important;box-shadow:0 8px 22px color-mix(in srgb,var(--pf) 38%,transparent),inset 0 1px 0 rgba(255,255,255,.25)!important}' +
    '.cfx-pf-foto{display:flex;flex-direction:column;align-items:center;gap:14px;padding:4px 0 6px}.cfx-pf-foto .cfx-pf-btns{flex:none;justify-content:center}.cfx-pf-foto .cfx-pf-av{width:96px;height:96px;font-size:30px}' +
    '.cfx-pf-fila{display:flex;align-items:center;gap:12px;flex-wrap:wrap}.cfx-pf-fila>span:first-child{flex:1;min-width:0}.cfx-pf-btns{display:flex;gap:8px;flex-wrap:wrap;flex:1;min-width:0}' +
    // Foto: anillo con el color de la app.
    '.cfx-pf-av{width:72px;height:72px;font-size:24px;font-weight:800;border-radius:50%;flex:none;display:grid;place-items:center;overflow:hidden;color:#fff;' +
    'background:linear-gradient(135deg,var(--pf,#2563eb),var(--pf2,#7c3aed));box-shadow:0 0 0 3px var(--cfx-tarjeta,#fff),0 0 0 5px var(--pf,#2563eb),0 8px 24px color-mix(in srgb,var(--pf,#2563eb) 35%,transparent)}' +
    '.cfx-pf-av img{width:100%;height:100%;object-fit:cover;display:block}.cfx-pf-av b{font-size:1.3em;line-height:1}' +
    '.cfx-pf-yo{display:flex;align-items:center;gap:14px;padding:6px 4px 16px;margin-bottom:12px;border-bottom:1px solid var(--cfx-borde,#e2e7ec)}.cfx-pf-yo>div{min-width:0;flex:1}.cfx-pf-yo .cfx-pf-av{width:58px;height:58px;font-size:20px}' +
    '.cfx-pf-yo b{display:block;font-size:17px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.cfx-pf-yo small{display:block;color:var(--cfx-texto-2,#5b6472);font-size:13px;overflow-wrap:anywhere}' +
    // Íconos, colores y modos.
    '.cfx-pf-icos,.cfx-pf-cols{display:flex;flex-wrap:wrap;gap:10px}' +
    '.cfx-pf .cfx-pf-icos button{width:46px!important;height:46px!important;flex:none;margin:0!important;padding:0!important;min-height:0!important;display:grid;place-items:center;border-radius:14px!important;font-size:22px;' +
    'background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;border:1.5px solid var(--pf-borde)!important;box-shadow:none!important}' +
    '.cfx-pf .cfx-pf-icos button.on{border-color:var(--pf)!important;box-shadow:0 0 0 3px color-mix(in srgb,var(--pf) 30%,transparent)!important}' +
    '.cfx-pf .cfx-pf-cols button{width:40px!important;height:40px!important;flex:none;margin:0!important;padding:0!important;min-height:0!important;border-radius:50%!important;border:3px solid var(--cfx-tarjeta,#fff)!important;box-shadow:0 0 0 1.5px var(--cfx-borde,#e2e7ec)!important}' +
    '.cfx-pf .cfx-pf-cols button.on{box-shadow:0 0 0 3px var(--cfx-texto,#111827),0 6px 16px rgba(0,0,0,.25)!important;transform:scale(1.08)}.cfx-pf .cfx-pf-cols button.cfx-pf-lock{opacity:.4}' +
    '.cfx-pf-libre{flex-direction:row!important;align-items:center;gap:10px!important;text-transform:none!important;letter-spacing:0!important;font-size:14px!important;color:var(--cfx-texto,#111827)!important}' +
    '.cfx-pf-libre input{width:48px;height:40px;padding:0;border:0;background:none;flex:none;cursor:pointer}.cfx-pf-libre i{font-style:normal}' +
    '.cfx-pf .cfx-pf-rueda{display:flex!important;align-items:center;gap:12px;width:100%;min-height:58px;margin:12px 0 0!important;padding:8px 12px!important;border-radius:14px!important;text-align:left;cursor:pointer;' +
    'background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;border:1.5px solid var(--cfx-borde,#dce3ea)!important;box-shadow:none!important;font:inherit!important}' +
    '.cfx-pf-rueda>span:nth-child(2){flex:1;min-width:0}.cfx-pf-rueda b{display:block;font-weight:700}.cfx-pf-rueda small{display:block;font-size:12.5px;color:var(--cfx-texto-2,#5b6472)}.cfx-pf-rueda i{font-style:normal}' +
    '.cfx-pf-rmu{flex:none;width:38px;height:38px;border-radius:50%;box-shadow:0 0 0 3px var(--cfx-tarjeta,#fff),0 0 0 4.5px var(--cfx-borde,#dce3ea)}' +
    // G48 🎨 Colores a tu gusto (fondo, texto, íconos).
    '.cfx-pf-mc{display:flex;flex-direction:column;gap:8px}.cfx-pf .cfx-pf-mcf{display:flex!important;flex-direction:row!important;align-items:center;gap:12px!important;min-height:54px;padding:6px 10px;margin:0!important;border-radius:14px;' +
    'border:1.5px solid var(--pf-borde);background:var(--cfx-campo,#f3f5f8);text-transform:none!important;letter-spacing:0!important;font-size:15px!important;color:var(--cfx-texto,#111827)!important;cursor:pointer;position:relative}' +
    '.cfx-pf-mcf>span:nth-child(2){flex:1;min-width:0}.cfx-pf-mcf b{display:block;font-weight:700}.cfx-pf-mcf small{display:block;font-size:12.5px;font-weight:500;color:var(--cfx-texto-2,#5b6472)}' +
    '.cfx-pf-mcm{flex:none;width:34px;height:34px;border-radius:10px;box-shadow:inset 0 0 0 1.5px color-mix(in srgb,var(--cfx-texto,#111827) 25%,transparent);background:repeating-conic-gradient(#cbd5e1 0 25%,#fff 0 50%) 0 0/10px 10px}' +
    '.cfx-pf-mcf input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:pointer;border:0;padding:0}.cfx-pf-mcf i{font-style:normal}' +
    '.cfx-pf-nota{margin:2px 2px 0;font-size:12.5px;color:var(--cfx-texto-2,#5b6472)}.cfx-pf .cfx-pf-mcr{min-height:44px;border-radius:12px!important}' +
    'html.cfx-col-ico .cfx-fila:not(.cfx-fila-rojo) .cfx-fila-ic,html.cfx-col-ico .cfx-pnl-op:not(.rojo)>span,html.cfx-col-ico .cfx-hm-ic{color:var(--cfx-icono)!important;background:color-mix(in srgb,var(--cfx-icono) 14%,transparent)!important}' +
    'html.cfx-col-ico nav.cfx-barra>:not(.cfx-mas):not(.on):not(.activo):not([aria-current]) :is(svg,.cfx-ico),html.cfx-col-ico :is(.cfx-ham,[data-cfx-campana]) svg{color:var(--cfx-icono)!important}html.cfx-col-ico nav.cfx-barra>.cfx-mas svg{color:var(--cfx-mas-ink)!important}html.cfx-col-ico [data-menu]{color:var(--cfx-icono)!important}' +
    // G61 f: barra de abajo a gusto (sus textos e íconos se ajustan para leerse) · degradado de 2 colores.
    'html.cfx-col-barra nav.cfx-barra{background:var(--cfx-barra)!important;border-color:color-mix(in srgb,var(--cfx-barra-ink) 18%,transparent)!important}' +
    'html.cfx-col-barra nav.cfx-barra>:not(.cfx-mas):not(.on):not(.activo):not([aria-current]),html.cfx-col-barra nav.cfx-barra>:not(.cfx-mas):not(.on):not(.activo):not([aria-current]) :is(svg,.cfx-ico){color:var(--cfx-barra-ink)!important}' +
    'html.cfx-col-barra nav.cfx-barra>:is(.on,.activo,[aria-current="page"]):not(.cfx-mas){color:var(--cfx-barra-on)!important}' +
    'html.cfx-col-barra nav.cfx-barra>.cfx-mas>:first-child{box-shadow:0 6px 16px color-mix(in srgb,var(--brand,#2563eb) 45%,transparent),0 0 0 4px var(--cfx-barra)!important}' +
    '.cfx-pf .cfx-pf-modos{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}' +
    '.cfx-pf-lt{display:flex;align-items:center;gap:12px;margin:2px 0 8px;padding:8px 14px;border:1px solid var(--cfx-borde,#dce3ea);border-radius:16px;background:var(--cfx-tarjeta,#fff)}.cfx-pf-lt>span{font-size:14px;font-weight:600;line-height:1}.cfx-pf-lt>.cfx-pf-ltg{font-size:22px}' +
    '.cfx-pf-lt input{flex:1;min-width:0;min-height:36px;accent-color:var(--pf,var(--brand,#2563eb))}.cfx-pf .cfx-pf-gros button{min-height:64px!important}.cfx-pf .cfx-pf-fam{grid-template-columns:repeat(3,minmax(0,1fr))!important}.cfx-pf .cfx-pf-fam button{min-height:58px!important;font-size:12px!important}.cfx-pf-fam span{font-size:20px;font-weight:600;line-height:1}.cfx-pf-g-delgada{font-weight:300}.cfx-pf-g-normal{font-weight:500}.cfx-pf-g-gruesa{font-weight:800}' +
    '.cfx-pf .cfx-pf-modos button{display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:6px;min-height:74px!important;width:100%;min-width:0;margin:0!important;padding:10px 4px!important;border-radius:16px!important;' +
    'background:var(--cfx-campo,#f3f5f8)!important;color:var(--cfx-texto,#111827)!important;border:1.5px solid var(--pf-borde)!important;box-shadow:none!important;font:700 13.5px/1.2 inherit!important;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}' +
    '.cfx-pf .cfx-pf-modos button>span{font-size:22px;line-height:1;display:grid;place-items:center}.cfx-pf .cfx-pf-modos button svg{width:24px;height:24px}' +
    '.cfx-pf .cfx-pf-modos button.on{border-color:transparent!important;color:#fff!important;background:linear-gradient(135deg,var(--pf),var(--pf2))!important;box-shadow:0 8px 22px color-mix(in srgb,var(--pf) 38%,transparent)!important}' +
    // Cajas de Avanzado.
    '.cfx-pf-caja{display:flex;flex-direction:column;gap:10px;padding:16px;border:1.5px solid var(--pf-borde);border-radius:18px;background:linear-gradient(180deg,color-mix(in srgb,var(--pf) 6%,var(--cfx-tarjeta,#fff)),var(--cfx-tarjeta,#fff))}' +
    '.cfx-pf-caja>b{font-size:15.5px}.cfx-pf-caja small{color:var(--cfx-texto-2,#5b6472);font-size:13px}.cfx-pf-caja .cfx-pf-fila>span{font-weight:600}' +
    '.cfx-pf .cfx-pf-peligro{border-color:color-mix(in srgb,var(--cfx-mal,#dc2626) 35%,transparent);background:color-mix(in srgb,var(--cfx-mal,#dc2626) 5%,var(--cfx-tarjeta,#fff))}' +
    '.cfx-pf .cfx-pf-peligro button{color:var(--cfx-mal,#dc2626)!important;border-color:color-mix(in srgb,var(--cfx-mal,#dc2626) 45%,transparent)!important}' +
    '@media (max-width:360px){.cfx-pf .cfx-pf-modos button{font-size:12.5px!important}.cfx-pf-av{width:64px;height:64px}}' +
    '.cfx-ayuda .cfx-pf-d{min-height:200px}' +
    // G43: campo marcado por la guía + "💡 Cómo se hace" + tarjeta del Resumen (claro/oscuro: todo sobre transparente).
    '.cfx-guia-foco{outline:3px solid var(--brand,var(--marca,#2563eb))!important;outline-offset:3px;border-radius:12px;animation:cfxGuiaLat 1.2s ease-in-out 4}' +
    '@keyframes cfxGuiaLat{50%{outline-offset:8px;outline-color:color-mix(in srgb,var(--brand,var(--marca,#2563eb)) 35%,transparent)}}' +
    '.cfx-guia-tip{margin:10px 0 14px;padding:12px 14px;border-radius:14px;background:color-mix(in srgb,var(--cfx-g) 12%,transparent);border:1.5px solid color-mix(in srgb,var(--cfx-g) 40%,transparent);' +
    'color:inherit;font-size:14px;line-height:1.45;text-align:left;animation:cfxGuiaIn .3s ease}.cfx-guia-tip b{display:block;margin-bottom:4px}.cfx-guia-tip p{margin:0 0 6px}' +
    '.cfx-guia-tip small{display:block;opacity:.85;margin-bottom:8px}.cfx-guia-tip small:empty{display:none}' +
    '.cfx-guia-tip button,.cfx-gt-p,.cfx-gt-pie button,.cfx-gt-x{font:inherit;cursor:pointer;color:inherit;background:transparent}' +
    '.cfx-guia-tip button{min-height:40px;padding:0 16px;border-radius:12px;border:0;background:var(--cfx-g);color:#fff;font-weight:700}' +
    '@keyframes cfxGuiaIn{from{opacity:0;transform:translateY(-6px)}}' +
    '.cfx-gt{margin:12px 0;padding:14px;border-radius:18px;border:1.5px solid color-mix(in srgb,var(--cfx-g) 35%,transparent);background:color-mix(in srgb,var(--cfx-g) 9%,transparent);' +
    'color:inherit;box-sizing:border-box;max-width:100%;animation:cfxGuiaIn .35s ease}' +
    '.cfx-gt-c{display:flex;align-items:center;gap:8px}.cfx-gt-c b{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-size:16px}' +
    '.cfx-gt-x{flex:none;width:36px;height:36px;border-radius:50%;border:0;font-size:16px;opacity:.7}.cfx-gt>small{display:block;opacity:.85;margin:4px 0 8px;font-size:13.5px}' +
    '.cfx-gt-b{height:8px;border-radius:4px;background:color-mix(in srgb,var(--cfx-g) 18%,transparent);overflow:hidden}.cfx-gt-b i{display:block;height:100%;background:var(--cfx-g);border-radius:4px;transition:width .5s}' +
    '.cfx-gt>.cfx-gt-n{margin:4px 0 8px;font-size:12.5px}' +
    '.cfx-gt-p{display:flex;align-items:center;gap:8px;width:100%;min-height:48px;margin:6px 0 0;padding:8px 12px;border-radius:14px;text-align:left;' +
    'border:1.5px solid color-mix(in srgb,var(--cfx-g) 25%,transparent);background:color-mix(in srgb,var(--cfx-g) 6%,transparent)}' +
    '.cfx-gt-t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-weight:600}.cfx-gt-h{flex:none;font-weight:700;color:var(--cfx-g);font-size:13.5px}' +
    '.cfx-gt-pie{display:flex;flex-wrap:wrap;justify-content:space-between;gap:6px;margin-top:8px}.cfx-gt-pie button{min-height:40px;padding:0 6px;border:0;font-size:13.5px;opacity:.8;text-decoration:underline}' +
    '@media (prefers-reduced-motion:reduce){.cfx-guia-foco,.cfx-guia-tip,.cfx-gt{animation:none}}';
  document.head.appendChild(css);

  let R = null, APP = '', estado = { items: [], sin_leer: 0 }, boya = null, campanaN = null, pest = null, cinta = null, abierta = null;
  const CFG = {};
  const pend = () => estado.items.filter((x) => !x.ok);

  function dialogo(html, alCerrar, fijo) {
    cerrar();
    const d = document.createElement('dialog'); d.className = 'cfx-ayuda'; d.style.setProperty('--ca-color', color());
    d.innerHTML = '<div>' + html + '</div>';
    document.body.appendChild(d); abierta = d;
    try { d.showModal(); } catch (e) { d.setAttribute('open', ''); }
    d.firstChild.tabIndex = -1; try { d.firstChild.focus({ preventScroll: true }); } catch (e) { /* nada */ }
    if (fijo) d.addEventListener('cancel', (ev) => ev.preventDefault());  // fijo: no se cierra con Escape ni tocando afuera
    d.addEventListener('click', (ev) => { if ((ev.target === d && !fijo) || ev.target.closest('[data-cerrar]')) cerrar(); });
    // iPhone: el teclado no achica la página; la ventana se ajusta a lo visible para que el chat quede sobre el teclado.
    const vv = window.visualViewport, ajustar = () => { d.style.height = vv.height + 'px'; d.style.top = vv.offsetTop + 'px'; d.style.bottom = 'auto'; };
    if (vv) { vv.addEventListener('resize', ajustar); vv.addEventListener('scroll', ajustar); ajustar(); }
    d.addEventListener('close', () => { if (vv) { vv.removeEventListener('resize', ajustar); vv.removeEventListener('scroll', ajustar); } if (alCerrar) alCerrar(); d.remove(); if (abierta === d) abierta = null; });
    return d.firstChild;
  }
  function cerrar() { if (abierta) { try { abierta.close(); } catch (e) { abierta.remove(); } abierta = null; } }

  // ---------- Cabecera común (arriba a la derecha, igual en las 7 apps): [🔔 campana] [FREE/PRO] [foto] ----------
  // La campana es la de la app (una sola: las repetidas se esconden). La foto abre el menú: inicio, mi cuenta, panel, ayuda, Premium y cerrar sesión.
  // Lo que ya está en el menú (casa, chat, persona, ADMIN, cerrar sesión…) se esconde con CFG.quitar (selector de cada app).
  const SVG_CAMPANA = '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/></svg>';
  const SVG_CAMBIO = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7 4 3 8l4 4"/><path d="M3 8h14"/><path d="m17 20 4-4-4-4"/><path d="M21 16H7"/></svg>';
  const SVG_HAM = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>';
  const CHEV_ABAJO = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>';
  const CAMPANA = '#bCampana, #campana, #btnAvisos, [aria-label="Avisos"], [aria-label="Notificaciones"], a[href$="#avisos"], [data-cfx-campana]';
  function encabezado() {
    return [...document.querySelectorAll('header.top, header.cab, .cab, header, .topbar, .top')].find((h) => {
      const r = h.getBoundingClientRect(); return r.width > 200 && r.height >= 36 && r.height <= 130 && r.top <= 8 && getComputedStyle(h).display !== 'none';
    }) || null;
  }
  const iniciales = () => {
    const n = String(CFG.nombre || CFG.email || '').replace(/@.*/, '').trim().split(/[\s._-]+/).filter(Boolean);
    return esc((n[0] || '?')[0].toUpperCase());  // G148: solo la letra del nombre (sin íconos)
  };
  const esPro = () => !!(CFG.admin || ('pro' in CFG ? CFG.pro : CFG.premium));  // pro: la insignia (p. ej. en prueba Pro); premium: la app dorada
  function pintarBoya() {
    if (!R) return;
    if (!boya) {
      boya = document.createElement('div'); boya.className = 'cfx-cab';
      boya.innerHTML = '<a class="cfx-atajo cfx-oc"></a><button type="button" class="cfx-plan"></button><button type="button" class="cfx-av" aria-label="Mi cuenta y menú"></button>' +
        '<button type="button" class="cfx-ham" aria-label="Abrir menú">' + SVG_HAM + '</button>';
      boya.querySelector('.cfx-av').onclick = menu;
      boya.querySelector('.cfx-ham').onclick = hamburguesa;
      boya.querySelector('.cfx-plan').onclick = () => (CFG.admin || !window.CFX_PAGOS ? menu() : window.CFX_PAGOS.abrir({ rpc: R }));
      pest = document.createElement('button'); pest.type = 'button'; pest.className = 'cfx-pest'; pest.setAttribute('aria-label', 'Abrir menú de la cuenta'); pest.setAttribute('aria-expanded', 'false');
      pest.onclick = hamburguesa;
      cinta = document.createElement('i'); cinta.className = 'cfx-cinta'; cinta.setAttribute('aria-hidden', 'true');
    }
    const h = encabezado();
    if (h) {
      if (boya.parentNode !== h) h.appendChild(boya);
      boya.classList.remove('cfx-fija');
      h.classList.add('cfx-cab-h'); document.documentElement.classList.add('cfx-con-cinta');
      if (getComputedStyle(h).position === 'static') h.style.position = 'relative';
      if (getComputedStyle(h).overflowY === 'hidden') h.style.overflow = 'visible';
      if (cinta.parentNode !== h) h.appendChild(cinta);
      if (pest.parentNode !== h) h.appendChild(pest);
      requestAnimationFrame(() => { const c = boya.querySelector('[data-cfx-campana]'); if (!c || !c.getClientRects().length) return; const a = c.getBoundingClientRect(), b = h.getBoundingClientRect();
        h.style.setProperty('--cfx-pest-d', Math.max(4, Math.round(b.right - a.right + (a.width - 34) / 2)) + 'px'); });
      // Sin logo ni foto del negocio arriba (teléfono): imágenes y cuadritos de logo (texto de hasta 3 letras o un emoji).
      h.querySelectorAll('img, [class*=logo]').forEach((x) => { if (boya.contains(x) || x === pest) return; if (x.tagName === 'IMG' || (!x.querySelector('h1, h2, b, strong') && [...(x.textContent || '').trim()].length <= 3)) x.classList.add('cfx-sin-logo'); });
      if (CFG.quitar) h.querySelectorAll(CFG.quitar).forEach((x) => x.classList.add('cfx-oc'));
      // El nombre de la cabecera que se cortaba con "…" pasa a 2 líneas (y letra más chica en celular).
      h.querySelectorAll('h1, h2, b, strong, span, div').forEach((x) => { if (!boya.contains(x) && !x.classList.contains('cfx-titulo') && x.childElementCount === 0 && (x.textContent || '').trim() && getComputedStyle(x).textOverflow === 'ellipsis') x.classList.add('cfx-titulo'); });
      const campanas = [...h.querySelectorAll(CAMPANA)].map((x) => x.closest('button, a') || x).filter((x, i, l) => l.indexOf(x) === i && !x.classList.contains('cfx-plan'));
      const una = campanas.find((x) => x.dataset.cfxCampana) || campanas.find((x) => !x.classList.contains('cfx-oc')) || campanas[0];
      campanas.forEach((x) => { if (x !== una) x.classList.add('cfx-oc'); });
      if (una && una.parentNode !== boya) { una.dataset.cfxCampana = '1'; boya.insertBefore(una, boya.querySelector('.cfx-plan')); }
      if (una && una !== campanaN && campanaN) { campanaN.remove(); campanaN = null; }
      // Mismo ícono de campana en todas las apps (las que usan el emoji 🔔 pasan al dibujo de línea).
      if (una) [...una.childNodes].forEach((x) => { if (x.nodeType === 3 && /🔔/.test(x.textContent)) { const t = document.createElement('span'); t.innerHTML = SVG_CAMPANA; x.replaceWith(t.firstChild); } });
      marcarExtras(h);
    } else if (!boya.isConnected) { document.body.appendChild(boya); boya.classList.add('cfx-fija'); document.documentElement.classList.remove('cfx-con-cinta'); }
    if (boya.classList.contains('cfx-fija') && pest.parentNode !== boya) boya.appendChild(pest);
    // Pantallas sin campana propia (p. ej. paneles de administración): el núcleo pone la suya, así arriba siempre está igual.
    if (!boya.querySelector('[data-cfx-campana]')) {
      campanaN = document.createElement('button'); campanaN.type = 'button'; campanaN.className = 'cfx-campana-n'; campanaN.dataset.cfxCampana = '1';
      campanaN.setAttribute('aria-label', 'Avisos'); campanaN.innerHTML = SVG_CAMPANA; campanaN.onclick = avisosNucleo;
      boya.insertBefore(campanaN, boya.querySelector('.cfx-plan'));
    }
    const plan = boya.querySelector('.cfx-plan'), av = boya.querySelector('.cfx-av'), at = boya.querySelector('.cfx-atajo');
    // Atajo fijo { ir, t }: el Centro de Mando pasa el suyo (Panel ⇄ App); en las otras apps solo el administrador (no socios, negocios ni clientes) va al panel del Centro de Mando.
    const atajo = 'atajo' in CFG ? CFG.atajo : CFG.admin && !CFG.socio && CFG.app !== 'mando' ? { ir: panelCM(), t: 'Panel' } : null;
    at.classList.toggle('cfx-oc', !atajo);
    if (atajo) { at.href = atajo.ir; at.setAttribute('aria-label', 'Ir a ' + atajo.t); at.innerHTML = SVG_CAMBIO + '<span>' + esc(atajo.t) + '</span>'; }
    // Administrador y socios: en vez del plan se ve su rol (ADMIN / SOCIO), así se nota que es una cuenta para administrar.
    const rol = CFG.admin ? (CFG.socio ? 'SOCIO' : 'ADMIN') : '';
    plan.textContent = rol || (esPro() ? 'PRO' : 'FREE'); plan.classList.toggle('pro', !rol && esPro()); plan.classList.toggle('rol', !!rol);
    plan.setAttribute('aria-label', rol ? (rol === 'ADMIN' ? 'Administrador' : 'Socio') : esPro() ? 'Plan PRO' : 'Plan FREE: ver Premium');
    // Globito de la campana (G20): solo avisos sin leer + chat de soporte. Antes sumaba también "Lo que me falta" (tareas de la guía),
    // por eso seguía marcando aunque se borraran todos los avisos; esas tareas se ven en la guía, no en la campana.
    const n = CFG.admin && !CFG.avisos ? 0 : (avN || 0) + (CFG.admin ? 0 : estado.sin_leer || 0);
    av.innerHTML = (CFG.foto ? '<img src="' + esc(CFG.foto) + '" alt="">' : iniciales()) + (n ? '<i>' + n + '</i>' : '');
    pest.innerHTML = CHEV_ABAJO;
    // El número va solo en la campana (no junto a la flechita), como atributo: la app puede rehacer el contenido de su campana sin borrarlo.
    // Si la campana ya trae su propio número visible, el del núcleo va a la izquierda.
    const camp = boya.querySelector('[data-cfx-campana]');
    boya.querySelectorAll('[data-cfx-n]').forEach((x) => { if (!n || x !== camp) { x.removeAttribute('data-cfx-n'); x.removeAttribute('data-cfx-n-izq'); } });
    if (camp && n) {
      camp.setAttribute('data-cfx-n', n > 99 ? '99+' : n);
      camp.toggleAttribute('data-cfx-n-izq', [...camp.querySelectorAll('*')].some((x) => x.offsetParent && /^\s*\d+\+?\s*$/.test(x.textContent)));
    }
  }
  // ☰ (teléfono): los botones propios de la cabecera (no la flecha de volver, ni el logo/nombre, ni campana/foto) se esconden
  // con .cfx-cab-extra y se ofrecen en una lista; al tocar uno se toca el original (no cambia lo que hace).
  const ES_VOLVER = /volver|atr[aá]s|regresar|back|^\s*[‹<←◀]\s*$/i;
  function marcarExtras(h) {
    h.querySelectorAll('button, a, [role=button]').forEach((x) => {
      if (boya.contains(x) || x === pest || x.classList.contains('cfx-cab-extra') || x.closest('.cfx-cab-extra') || x.parentElement.closest('button, a') || x.closest('nav, .cfx-barra')) return;
      if (x.matches(CAMPANA) || x.querySelector('h1, h2, h3, img, .cfx-titulo, [class*=logo], [class*=marca], [class*=brand]') || x.matches('[class*=logo], [class*=marca], [class*=brand]')) return;
      if (ES_VOLVER.test([x.getAttribute('aria-label'), x.title, x.className, x.textContent].join(' ')) || x.classList.contains('cfx-flecha')) { x.classList.add('cfx-volver'); return; }
      if (x.dataset.cfxQueda !== undefined || x.closest('[data-cfx-queda]')) return;  // la app puede pedir que un botón se quede arriba
      x.classList.add('cfx-cab-extra');
    });
  }
  // Panel de la cuenta (núcleo 2.33): baja desde arriba al tocar la pestañita. Foto, nombre y plan; los botones propios de la cabecera (teléfono),
  // ⇄ cambiar de app/cuenta (admin), Premium, Mi perfil y Cerrar sesión. Se cierra tocando afuera, con Escape, deslizando hacia arriba o con la flecha.
  let pnl = null;
  function cerrarPanel() {
    if (!pnl) return; const [v, c] = pnl; pnl = null; if (pest) pest.setAttribute('aria-expanded', 'false');
    v.classList.remove('on'); c.classList.remove('on'); document.removeEventListener('keydown', escPanel);
    setTimeout(() => { v.remove(); c.remove(); }, 280);
  }
  function escPanel(e) { if (e.key === 'Escape') cerrarPanel(); }
  function hamburguesa() {
    if (pnl) return cerrarPanel();
    const h = boya.parentNode, L = [];
    const vis = (x) => { x.classList.remove('cfx-cab-extra'); const v = !x.classList.contains('cfx-oc') && !x.hidden && x.getClientRects().length > 0; x.classList.add('cfx-cab-extra'); return v; };
    const telefono = matchMedia('(max-width:600px)').matches;
    if (telefono && h && h !== document.body) h.querySelectorAll('.cfx-cab-extra').forEach((x) => { if (vis(x)) L.push({ t: (x.getAttribute('aria-label') || x.title || x.textContent || '').replace(/\s+/g, ' ').trim() || 'Opción', el: x }); });
    const at = boya.querySelector('.cfx-atajo');
    const rol = CFG.admin ? (CFG.socio ? 'Socio' : 'Administrador') : '';
    const op = (a, ic, t, d, rojo) => '<button type="button" class="cfx-pnl-op' + (rojo ? ' rojo' : '') + '" ' + a + '><span>' + ic + '</span><b>' + esc(t) + (d ? '<small>' + esc(d) + '</small>' : '') + '</b></button>';
    const v = document.createElement('div'); v.className = 'cfx-pnl-velo';
    const c = document.createElement('div'); c.className = 'cfx-pnl'; c.setAttribute('role', 'dialog'); c.setAttribute('aria-label', 'Menú de la cuenta');
    c.innerHTML = '<div class="cfx-pnl-yo"><span class="cfx-av">' + (CFG.foto ? '<img src="' + esc(CFG.foto) + '" alt="">' : iniciales()) + '</span><div><b>' + esc(CFG.nombre || rol || CFG.email || 'Mi cuenta') + '</b>' +
      (CFG.email && (CFG.nombre || rol) ? '<small>' + esc(CFG.email) + '</small>' : '') + '<small' + (!rol && esPro() ? ' class="pro"' : '') + '>' + (rol || 'Plan ' + (esPro() ? 'PRO' : 'FREE')) + '</small></div></div>' +
      L.map((x, i) => op('data-i="' + i + '"', icono({ t: x.t, ico: (x.t.match(/^\p{Extended_Pictographic}/u) || [''])[0] }), x.t.replace(/^\p{Extended_Pictographic}️?\s*/u, '').slice(0, 40))).join('') +
      (at && !at.classList.contains('cfx-oc') ? op('data-a="atajo"', SVG_CAMBIO, at.textContent || 'Panel', 'Cambiar de app/cuenta') : '') +
      (!CFG.admin && window.CFX_PAGOS ? op('data-a="premium"', icono({ k: 'premium' }), esPro() ? 'Mi plan PRO' : 'Pasar a PRO') : '') +
      (R ? op('data-a="perfil"', icono({ k: 'perfil' }), 'Mi perfil') : '') +
      op('data-a="salir"', icono({ k: 'salir' }), 'Cerrar sesión', '', true) +
      '<button type="button" class="cfx-pnl-cerrar" aria-label="Cerrar menú"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 15 6-6 6 6"/></svg></button>';
    document.body.append(v, c); pnl = [v, c]; pest.setAttribute('aria-expanded', 'true');
    requestAnimationFrame(() => requestAnimationFrame(() => { v.classList.add('on'); c.classList.add('on'); }));
    document.addEventListener('keydown', escPanel);
    v.onclick = cerrarPanel;
    let y0 = null;
    c.addEventListener('pointerdown', (e) => { y0 = e.clientY; });
    c.addEventListener('pointerup', (e) => { if (y0 !== null && y0 - e.clientY > 50) cerrarPanel(); y0 = null; });
    c.onclick = (ev) => {
      if (ev.target.closest('.cfx-pnl-cerrar')) return cerrarPanel();
      const b = ev.target.closest('[data-i], [data-a]'); if (!b) return;
      cerrarPanel();
      if (b.dataset.i !== undefined) { const x = L[+b.dataset.i]; if (x && x.el.isConnected) x.el.click(); return; }
      const a = b.dataset.a;
      if (a === 'atajo') location.href = at.href; else if (a === 'salir') confirmarSalir(); else if (a === 'perfil') abrirPerfil(); else accion(a);
    };
  }
  // ---------- 🔔 Ventana de avisos (G20) ----------
  // CFX_AYUDA.iniciar({ …, avisos: { lista, borrar, leer, limpiar } }): la campana abre una hoja con los avisos (deslizar = borrar);
  // tocar uno abre otra hoja con el texto completo y ‹ › para pasar uno por uno. lista() → [{ id, titulo, cuerpo, de, fecha, leido, url, imagen }].
  let avN = 0, avL = [];
  const fechaAv = (f) => { try { return f ? new Date(f).toLocaleString('es', { dateStyle: 'short', timeStyle: 'short' }) : ''; } catch (e) { return ''; } };
  async function contarAvisos() {
    if (!CFG.avisos || typeof CFG.avisos.lista !== 'function') return;
    try { avL = (await CFG.avisos.lista()) || []; avN = avL.filter((x) => !x.leido).length; pintarBoya(); } catch (e) { /* sin red */ }
  }
  async function ventanaAvisos() {
    const A = CFG.avisos, h = hoja('<span class="cfx-hm-ic no-ico">' + SVG_CAMPANA + '</span><span class="cfx-hm-tx">Avisos</span>', contarAvisos);
    h.zona.innerHTML = '<p class="cfx-av-vacio">Cargando…</p>';
    try { avL = (await A.lista()) || []; } catch (e) { h.zona.innerHTML = '<p class="cfx-av-vacio">Sin conexión.</p>'; return; }
    const pintar = () => {
      avN = avL.filter((x) => !x.leido).length; pintarBoya();
      if (!avL.length) { h.zona.innerHTML = '<p class="cfx-av-vacio">Sin avisos por ahora.</p>'; return; }
      h.zona.innerHTML = '<p class="cfx-av-pista">Desliza un aviso hacia el lado para borrarlo.</p><div class="cfx-av-lista">' + avL.map((x, i) =>
        '<div class="cfx-av-f' + (x.leido ? '' : ' nuevo') + '" data-i="' + i + '" role="button" tabindex="0"><b>' + esc(x.titulo || 'Aviso') + '</b>' +
        '<small>' + esc([x.de, fechaAv(x.fecha)].filter(Boolean).join(' · ')) + '</small><span>' + esc(String(x.cuerpo || '').slice(0, 90)) + '</span>' +
        '<button type="button" aria-label="Borrar aviso" data-b="' + i + '"></button></div>').join('') + '</div>' +
        (A.limpiar ? '<button type="button" class="cfx-av-todos">Borrar todos</button>' : '');
      avisosDeslizar();
    };
    pintar();
    h.zona.onclick = async (ev) => {
      const b = ev.target.closest('[data-b]');
      if (b) { const x = avL[+b.dataset.b]; avL = avL.filter((y) => y !== x); try { await A.borrar(x.id); } catch (e) { /* se reintenta al abrir */ } return pintar(); }
      if (ev.target.closest('.cfx-av-todos')) {
        const T = '¿Borrar todos tus avisos? Solo verás los que lleguen desde ahora.';
        if (!(await (window.CFX_DIALOGO ? CFX_DIALOGO.confirmar(T, { si: 'Borrar' }) : confirm(T)))) return;
        await salirTodos(); try { await A.limpiar(); avL = []; } catch (e) { aviso((e && e.message) || 'No se pudo borrar.'); } return pintar();
      }
      const f = ev.target.closest('.cfx-av-f'); if (f) abrirAviso(+f.dataset.i, pintar);
    };
    h.zona.onkeydown = (ev) => { const f = ev.target.closest && ev.target.closest('.cfx-av-f'); if (f && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); abrirAviso(+f.dataset.i, pintar); } };
  }
  // G151 🔔 Enlace interno del aviso → URL completa desde la raíz de la app (antes quedaba relativo a la pantalla actual: /apps/x/apps/x/).
  function urlAviso(u) {
    u = String(u || ''); if (!u || /^https?:\/\//i.test(u)) return u;
    const s = document.querySelector('script[src*="ayuda.js"]'), raiz = s ? s.src.replace(/[^/]*\/ayuda\.js.*$/, '') : location.origin + '/';
    try { return /^[#?]/.test(u) ? new URL(u, location.href).href : new URL(u.replace(/^\//, ''), raiz).href; } catch (e) { return ''; }
  }
  // G151 🔔 Tocar un aviso con destino dentro de la app lleva directo a él (lo marca leído); sin destino, muestra el texto completo.
  function abrirAviso(i, repintar) {
    const x = avL[i], u = x && String(x.url || '');
    if (x && tipoAviso(x)) { if (!x.leido) { x.leido = true; if (CFG.avisos.leer) Promise.resolve(CFG.avisos.leer(x.id)).catch(() => {}); } return avisoEspecial(x, () => unAviso(i, repintar)); }
    if (!x || !u || /^https?:\/\//i.test(u) || !/^(\/?[a-z][a-z0-9_-]*\/|\.\/|#|\?)/.test(u)) return unAviso(i, repintar);
    const d = urlAviso(u); if (!d || esInicio(d)) return unAviso(i, repintar);  // G154: destino genérico (el inicio) → se lee aquí, no recarga
    if (!x.leido) { x.leido = true; if (CFG.avisos.leer) Promise.resolve(CFG.avisos.leer(x.id)).catch(() => {}); }
    location.href = d;
  }
  // G154 🔔 Cada aviso lleva a SU lugar según de qué es, aunque la base le haya puesto un destino genérico (el inicio, Mi plan…):
  //   🔄 versión → ventana con la versión · 💬 soporte → el chat de soporte · ⭐/🔑 plan activado → Mi plan.
  function tipoAviso(x) {
    const t = String((x && x.titulo) || '');
    if (/nueva versión|versión nueva|versión [0-9][0-9.]* lista/i.test(t)) return 'version';
    if (/soporte te (respondió|escribió)/i.test(t)) return 'soporte';
    if (!CFG.admin && /(premium|pro) activado|^\W*🔑 .* activado/i.test(t)) return 'plan';
    return '';
  }
  function avisoEspecial(x, texto) {
    const k = tipoAviso(x);
    if (k === 'soporte' && R) { cerrarPanel(); return chat({ rpc: R }); }
    if (k === 'plan' && window.CFX_PAGOS && R) return window.CFX_PAGOS.abrir({ rpc: R });
    return texto();
  }
  function esInicio(d) {
    try { const a = new URL(d, location.href), r = new URL(RAIZ, location.href); return !a.hash.replace('#', '') && !a.search && a.pathname.replace(/index\.html$/, '') === r.pathname.replace(/index\.html$/, ''); } catch (e) { return false; }
  }
  // G154: para las apps con campana propia (CM, Billetera, BiciTaller, Estaciona): CFX_AYUDA.tocarAviso({ titulo, cuerpo, fecha, url })
  //   → true si el núcleo lo abrió (versión/soporte/plan, o sin destino propio: muestra el texto). false = la app sigue a su url.
  function tocarAviso(x) {
    if (!x) return false;
    const u = String(x.url || ''), d = /^https?:\/\//i.test(u) ? '' : u && urlAviso(u.replace(/^#?\/?$/, ''));
    if (!tipoAviso(x) && u && !/^#?\/?$/.test(u) && !(d && esInicio(d))) return false;
    const ver = () => { avL = [Object.assign({ leido: true }, x, { url: tipoAviso(x) || (d && esInicio(d)) ? '' : u })]; unAviso(0, null); };
    avisoEspecial(x, ver); return true;
  }
  function unAviso(i, repintar) {
    const A = CFG.avisos || {}, h = hoja('<span class="cfx-hm-tx">Aviso</span>', repintar);
    const ver = (j) => {
      i = j; const x = avL[i]; if (!x) return h.cerrar();
      if (!x.leido) { x.leido = true; if (A.leer) Promise.resolve(A.leer(x.id)).catch(() => {}); avN = avL.filter((y) => !y.leido).length; pintarBoya(); }
      const url0 = String(x.url || ''), ext = /^https?:\/\//i.test(url0), url = /^(\/?[a-z][a-z0-9_-]*\/|\.\/|#|\?)/.test(url0) ? urlAviso(url0) : url0;
      const int = !ext && !!url && url !== url0 && !tipoAviso(x) && !esInicio(url);  // G154: sin "Abrir" que solo recargaría el inicio
      h.zona.innerHTML = '<h3 class="cfx-av-tit"></h3><p class="cfx-av-de">' + esc([x.de, fechaAv(x.fecha)].filter(Boolean).join(' · ')) + '</p><p class="cfx-av-txt"></p>' +
        (/^https?:\/\//i.test(x.imagen || '') ? '<img class="cfx-av-img" src="' + esc(x.imagen) + '" alt="" loading="lazy">' : '') +
        (ext || int ? '<a class="cfx-av-ir" href="' + esc(url) + '"' + (ext ? ' target="_blank" rel="noopener"' : '') + '>' + (ext ? 'Ver más' : 'Abrir') + '</a>' : '') +
        (avL.length > 1 ? '<div class="cfx-av-nav"><button type="button" data-n="-1" aria-label="Aviso anterior"' + (i ? '' : ' disabled') + '>‹ Anterior</button><small>' + (i + 1) + ' de ' + avL.length + '</small>' +
          '<button type="button" data-n="1" aria-label="Aviso siguiente"' + (i < avL.length - 1 ? '' : ' disabled') + '>Siguiente ›</button></div>' : '');
      h.zona.querySelector('.cfx-av-txt').textContent = x.cuerpo || '';
      // G154 🔄 Aviso de versión: dice cuál tienes ahora (se actualiza sola al abrir la app).
      if (tipoAviso(x) === 'version' && version()) { const v = document.createElement('p'); v.className = 'cfx-av-de cfx-av-ver'; v.textContent = 'Tu versión ahora: v' + version().replace(/^v/i, ''); h.zona.querySelector('.cfx-av-txt').after(v); }
      h.zona.querySelector('.cfx-av-tit').textContent = x.titulo || 'Aviso';
    };
    h.zona.onclick = (ev) => { const b = ev.target.closest('[data-n]'); if (b) ver(i + +b.dataset.n); else if (ev.target.closest('.cfx-av-ir')) h.cerrar(); };
    // Deslizar de lado sobre el texto también pasa al siguiente/anterior.
    let x0 = null; h.zona.addEventListener('pointerdown', (e) => { x0 = e.clientX; });
    h.zona.addEventListener('pointerup', (e) => { if (x0 === null) return; const dx = e.clientX - x0; x0 = null; if (Math.abs(dx) > 60) { const j = i + (dx < 0 ? 1 : -1); if (avL[j]) ver(j); } });
    ver(i);
  }
  // La campana de la app (link o botón) abre la ventana del núcleo cuando la app le pasa sus avisos.
  document.addEventListener('click', (ev) => {
    if (!CFG.avisos || !boya) return;
    const c = ev.target.closest && ev.target.closest('[data-cfx-campana]'); if (!c || !boya.contains(c)) return;
    ev.preventDefault(); ev.stopPropagation(); ventanaAvisos();
  }, true);
  // Campana del núcleo (cuando la pantalla no trae una): muestra si los avisos al teléfono están activos y permite activarlos.
  async function avisosNucleo() {
    const I = window.CodeFixInstalar, h = hoja('<span class="cfx-hm-ic no-ico">' + SVG_CAMPANA + '</span><span class="cfx-hm-tx">Avisos</span>');
    const on = I && I.pushActiva ? await I.pushActiva() : false;
    h.zona.innerHTML = '<p style="margin:4px 0 14px">' + (on ? 'Los avisos están activos: te llegan al teléfono aunque la app esté cerrada.' : 'Activa los avisos para enterarte al tiro, aunque la app esté cerrada.') + '</p>' +
      (!on && I && I.activarPush ? '<button type="button" class="cfx-pf-si" style="width:100%">Activar avisos</button><p class="cfx-av-err" style="color:#dc2626;margin:8px 0 0"></p>' : '');
    const b = h.zona.querySelector('button'); if (!b) return;
    b.onclick = async () => { b.disabled = true; try { await I.activarPush(); h.zona.querySelector('p').textContent = 'Listo: los avisos quedaron activos.'; b.remove(); } catch (e) { b.disabled = false; h.zona.querySelector('.cfx-av-err').textContent = (e && e.message) || 'No se pudo activar.'; } };
  }
  // Inicio: la primera pantalla de la app en esta sesión. Cerrar sesión: la función de la app, su botón, o se borra la sesión guardada.
  function inicio() { cerrar(); let u = ''; try { u = sessionStorage.getItem('cfx-inicio') || ''; } catch (e) { /* nada */ } location.href = u || RAIZ; }
  function salir() {
    cerrar();
    if (typeof CFG.salir === 'function') return CFG.salir();
    const b = [...document.querySelectorAll('button, a')].find((x) => /^\s*(🚪\s*)?(cerrar sesión|salir)\s*$/i.test(x.textContent || '') && !boya.contains(x));
    if (b) return b.click();
    try { Object.keys(localStorage).filter((k) => /-auth$|^sb-/.test(k)).forEach((k) => localStorage.removeItem(k)); } catch (e) { /* nada */ }
    location.href = RAIZ;
  }
  function confirmarSalir() {
    const caja = dialogo('<h2>¿Cerrar sesión?</h2><p>Para volver a entrar necesitarás tu correo y tu clave.</p>' +
      '<div class="ca-pie"><button type="button" data-cerrar>Cancelar</button><button type="button" class="ca-si" data-salir>Cerrar sesión</button></div>');
    caja.querySelector('[data-salir]').onclick = salir;
  }
  // "Reparar la app" (igual en las 7 apps): borra lo guardado sin conexión (caché y service worker) y vuelve a abrir con la última versión.
  // No toca la sesión, el PIN ni los datos: solo lo que el teléfono guardó de la app.
  function reparar() {
    const caja = dialogo('<h2>🛠️ Reparar la app</h2><p>Si algo se ve raro, no carga o quedó en una versión antigua, esto la deja como nueva: borra lo que el teléfono guardó de la app y la vuelve a abrir con la última versión.</p>' +
      '<p><b>No se pierde nada:</b> tus datos y tu sesión quedan igual.</p><div class="ca-pie"><button type="button" data-cerrar>Cancelar</button><button type="button" class="ca-si" data-rep>Reparar ahora</button></div>');
    const b = caja.querySelector('[data-rep]');
    b.onclick = async () => {
      b.disabled = true; b.textContent = 'Reparando…';
      try { if (window.caches) await Promise.all((await caches.keys()).map((k) => caches.delete(k))); } catch (e) { /* nada */ }
      try { if (navigator.serviceWorker) await Promise.all((await navigator.serviceWorker.getRegistrations()).map((r) => r.unregister())); } catch (e) { /* nada */ }
      try { localStorage.setItem('cfx-reparada', Date.now()); } catch (e) { /* nada */ }
      const u = new URL(location.href); u.searchParams.set('cfx', Date.now().toString(36));
      location.replace(u.toString());
    };
  }
  function irA(dest) { cerrar(); if (typeof dest === 'function') return dest(); ir(dest); }
  // La foto de arriba solo cierra sesión (en todas las apps). Lo demás (cuenta, guía, soporte, términos, plan, invitar)
  // va en "Cuenta y ayuda", que el núcleo agrega al final de Más / Ajustes / Cuenta de cada app.
  function menu() {
    dialogo('<div class="ca-yo"><span class="cfx-av">' + (CFG.foto ? '<img src="' + esc(CFG.foto) + '" alt="">' : iniciales()) + '</span><div><b>' + esc(CFG.nombre || (CFG.admin ? 'Administrador' : CFG.email) || 'Mi cuenta') + '</b>' +
      (CFG.email && (CFG.nombre || CFG.admin) ? '<small>' + esc(CFG.email) + '</small>' : '') + '<small>' + (CFG.admin ? (CFG.socio ? 'Socio' : 'Administrador') : 'Plan ' + (esPro() ? 'PRO' : 'FREE')) + '</small></div></div>' +
      '<div class="ca-cuerpo">' + (R ? '<button type="button" class="ca-op" data-a="perfil"><span>👤</span><b>Mi perfil</b></button>' : '') +
      '<button type="button" class="ca-op" data-a="salir"><span>🚪</span><b>Cerrar sesión</b></button></div>').onclick = (ev) => { if (ev.target.closest('[data-a=salir]')) confirmarSalir(); if (ev.target.closest('[data-a=perfil]')) abrirPerfil(); };
  }
  let EQUIPO_REDES = false;
  // G142 c 📱 Mis redes personales (las de la persona, no las del negocio): salen junto a su nombre en la página pública.
  function misRedesPersona() {
    const h = hoja('📱 Mis redes personales');
    if (!(window.CodeFixVitrina && window.CodeFixVitrina.redes)) { h.zona.innerHTML = '<p class="cfx-av-vacio">Actualiza la app para usar esto.</p>'; return; }
    h.zona.innerHTML = '<p class="muted" style="margin:0 0 8px">Tu Instagram o TikTok de trabajo: salen junto a tu nombre en la página del negocio (como en Booksy). Las del negocio van en Más → Mis redes.</p><div></div>';
    window.CodeFixVitrina.redes.editor(h.zona.lastElementChild, { rpc: R, persona: true });
  }
  function accion(a) {
    if (a === 'cuenta' || a === 'panel') return irA(CFG[a]);
    // G198 🤝 Una sola invitación: si la app tiene la suya (CFX_INVITAR), Invita y gana abre esa (devuelve false = usar la común).
    if (a === 'invitar') return typeof window.CFX_INVITAR === 'function' && window.CFX_INVITAR() !== false ? undefined : invitar();
    if (a === 'guia') return guia();
    if (a === 'chat') return chat({ rpc: R });
    if (a === 'falla') return falla();
    if (a === 'terminos') return terminos();
    if (a === 'privacidad') return privacidad();
    if (a === 'misdatos') return misDatos();
    if (a === 'misredes_p') return misRedesPersona();
    if (a === 'premium' && window.CFX_PAGOS) return window.CFX_PAGOS.abrir({ rpc: R });
  }
  // Núcleo 2.53: nunca se pega a <main> si hay una vista abierta (quedaba abajo de TODAS las pantallas, p. ej. Hoy del CM),
  // y se quita sola al salir de Más o cuando aparece el menú común (CFX_MENU), que ya trae "Cuenta y ayuda".
  let MENU_USADO = false;  // G130: la app usa el menú común → "Cuenta y ayuda" vive en ⚙️ Ajustes, nunca suelta
  function cuentaEnMas() {
    if (!R || (CFG.admin && !CFG.socio)) return;
    const vis = (x) => x.offsetParent && !x.closest('.cfx-cuenta-g, dialog, .cfx-oc, [hidden]');
    const quitar = () => document.querySelectorAll('.cfx-cuenta-g').forEach((x) => x.remove());
    const on = document.querySelector('nav.cfx-barra > .on, nav.cfx-barra > .activo, nav.cfx-barra > [aria-current]');
    const MAS = /^(más|mas|ajustes|cuenta|perfil)$/i;
    const h = location.hash.replace(/^#\/?/, '').split(/[/?]/)[0];
    // G52c: si la dirección nombra OTRA pantalla (ej. #clientes abierta desde Más), no va: antes salía abajo de Clientes en Barbería.
    if (h && !MAS.test(h) && document.getElementById('v-' + h)) return quitar();
    // G130: con el menú común (CFX_MENU) todo esto ya está en ⚙️ Ajustes; y nunca se pega bajo otra pantalla abierta desde Más
    //   (Billetera: salía abajo de Billeteras conectadas, Comprobantes, Reportes…).
    if (MENU_USADO || (h && !MAS.test(h))) return quitar();
    // G138: la barra marca "Cuenta" también en páginas que se abren desde ahí (Despega → Mi Caja): si el botón marcado lleva a OTRA página, aquí no va.
    if (on && on.tagName === 'A' && on.getAttribute('href')) { try { if (new URL(on.href, location.href).pathname !== location.pathname) return quitar(); } catch (e) { /* href raro: sigue */ } }
    if (!(on && MAS.test((on.getAttribute('aria-label') || on.textContent || '').replace(/[0-9+]/g, '').trim())) && !MAS.test(h)) return quitar();
    // Si la pantalla ya tiene el menú común (CFX_MENU), "Cuenta y ayuda" ya viene adentro.
    if ([...document.querySelectorAll('.cfx-mmas')].some(vis)) return quitar();
    const gs = [...document.querySelectorAll('.cfx-grilla')].filter(vis);
    const vistas = [...document.querySelectorAll('.view.on, .vista.on, section.on')].filter(vis);
    const ancla = gs[gs.length - 1] || vistas[vistas.length - 1] || [...document.querySelectorAll('main')].find(vis);
    if (!ancla) return;
    // Vista abierta pero todavía vacía (cargando): se espera a que pinte, para no adelantarse al menú de la app.
    if (!gs.length && !ancla.textContent.trim()) return;
    if (ancla.querySelector('[data-cfx-menu]')) return;  // la app va a montar ahí el menú común (CFX_MENU): se espera
    const caja = gs.length ? ancla.parentElement : ancla;
    if ([...caja.querySelectorAll(':scope > .cfx-cuenta-g')].length) return;
    document.querySelectorAll('.cfx-cuenta-g').forEach((x) => { if (x.parentElement !== caja) x.remove(); });
    const ya = [...document.querySelectorAll('[data-k]')].filter(vis).map((x) => x.dataset.k);
    const d = document.createElement('div'); d.className = 'cfx-cuenta-g';
    const L = cuentaItems(ya, true);
    d.innerHTML = '<div class="cfx-aj-g">Cuenta y ayuda</div><div class="cfx-aj cfx-lista">' + L.map(fila).join('') + '</div>';
    d.onclick = (ev) => { const b = ev.target.closest('[data-k]'); const x = b && L.find((y) => y.k === b.dataset.k); if (x) x.accion(); };
    if (gs.length) ancla.after(d); else ancla.appendChild(d);
  }

  // ---------- Menú de opciones en lista (igual en las 7 apps; cada app entrega SU lista) ----------
  // CFX_AJUSTES.montar(el, [{ k, ico, t, d, dato, grupo, abrir(zona, k) | nodo | ir | accion, rojo }], { arriba, abajo })
  //   Filas (ícono, nombre, detalle, dato a la derecha y ›) agrupadas por "grupo" (en el orden en que aparecen; Configuración y Cuenta y ayuda al final).
  //   Al tocar una fila: abrir/nodo → hoja desde abajo encima de la página (la página no se mueve ni se recarga);
  //   ir → navega (url o #ruta); accion → función (p. ej. abre su propia ventana).
  //   nodo: una sección que ya está en la página; se muestra dentro de la hoja y vuelve a su lugar (escondida) al cerrar.
  // Devuelve { abrir(k), grilla(), cerrar() }: abrir(k) abre esa opción directo (p. ej. desde un link #ajustes/textos).
  // Tocar una opción no mueve la pantalla aunque la app vuelva a dibujar lo de abajo o arriba (guarda y repone la posición).
  async function quieto(el, fn) {
    const caja = el.closest('.cfx-hm-zona') || el.closest('dialog > div') || el.closest('dialog'), y = scrollY, yc = caja ? caja.scrollTop : 0;
    try { return await fn(); } finally {
      const reponer = () => { if (Math.abs(scrollY - y) > 1) scrollTo(0, y); if (caja && Math.abs(caja.scrollTop - yc) > 1) caja.scrollTop = yc; };
      reponer(); requestAnimationFrame(reponer); setTimeout(reponer, 350);
    }
  }
  const CHEV_D = '<svg class="cfx-fila-chev" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>';
  const SVG_X = '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M18 6 6 18M6 6l12 12"/></svg>';
  // Íconos comunes: lo mismo se ve igual en las 7 apps. La app puede pasar una clave (ico: 'perfil') o un emoji; el núcleo reconoce
  // además las opciones conocidas por su nombre ("Mi perfil", "Cerrar sesión"…). Sin clave conocida → ícono genérico, nunca vacío.
  const ICO_CLAVE = { perfil: 'usuario', cuenta: 'carnet', estilo: 'paleta', avanzado: 'ajustes', ajustes: 'ajustes', guia: 'brujula', chat: 'chat', plan: 'estrella', premium: 'estrella',
    invitar: 'regalo', terminos: 'documento', privacidad: 'candado', misdatos: 'carpeta', salir: 'puerta', respaldo: 'bajar', equipo: 'usuarios', qr: 'qr', link: 'enlace', pagos: 'tarjeta', avisos: 'campana', empresa: 'tienda',
    agregar: 'mas', tienda: 'tienda', reglas: 'balanza', socios: 'conexion', registro: 'portapapeles', calificaciones: 'corazon', panel: 'escudo', horario: 'reloj', limpieza: 'escoba',
    instalar: 'celular', compartir: 'compartir', imprimir: 'impresora', reparar: 'herramienta', animo: 'cara', datos: 'bajar', textos: 'lapiz', versiones: 'cohete', servidor: 'servidor' };
  const ICO_TITULO = [[/^mi perfil|^foto y nombre/, 'perfil'], [/^mi cuenta$|^cuenta$|^datos de (la )?cuenta/, 'cuenta'], [/^color y modo|^personalizar|^apariencia|^estilo/, 'estilo'], [/^avanzado/, 'avanzado'],
    [/^gu[ií]a/, 'guia'], [/^chat con soporte|^soporte/, 'chat'], [/^mi plan|^pasar a pro|^premium\b|^plan\b/, 'plan'], [/^invita/, 'invitar'], [/^t[ée]rminos/, 'terminos'], [/^pol[ií]tica de privacidad|^privacidad/, 'privacidad'], [/^mis datos/, 'misdatos'],
    [/^cerrar sesi[oó]n/, 'salir'], [/^respaldo/, 'respaldo'], [/^(mi )?equipo\b|^trabajadores/, 'equipo'], [/^enlace y qr|^qr\b|^c[oó]digo qr|^mi qr/, 'qr'], [/^links? de pago/, 'pagos'],
    [/^notificaciones|^avisos/, 'avisos'], [/^otra empresa|^agregar|^nueva empresa/, 'agregar'], [/^(mi )?empresa/, 'empresa'], [/^(mi )?tienda/, 'tienda'], [/^reglas/, 'reglas'],
    [/^socios/, 'socios'], [/^registro\b/, 'registro'], [/calificaciones|^rese[ñn]as/, 'calificaciones'], [/^panel de administraci/, 'panel'], [/^horario/, 'horario'], [/^limpieza/, 'limpieza'],
    [/^instalar/, 'instalar'], [/^compartir/, 'compartir'], [/^imprimir|^impresora/, 'imprimir'], [/^reparar/, 'reparar'], [/^registros de [áa]nimo/, 'animo'], [/^mis datos/, 'datos']];
  function icono(s) {
    const I = window.CodeFixIconos, ico = s.ico == null ? '' : String(s.ico).trim();
    if (!I || !I.svg) return ico || '•';
    if (/^</.test(ico)) return ico;  // la app ya trae su propio dibujo (svg)
    const t = String(s.t || '').toLowerCase().trim(), porT = ICO_TITULO.find((x) => x[0].test(t));
    const clave = ICO_CLAVE[ico] ? ico : porT ? porT[1] : ICO_CLAVE[s.k] ? s.k : '';
    const nombre = clave ? ICO_CLAVE[clave] : I.deEmoji(ico) || (I.iconos.includes(ico) ? ico : 'apps');
    return I.svg(nombre) || ico || '•';
  }
  const fila = (s) => '<button type="button" class="cfx-fila' + (s.rojo ? ' cfx-fila-rojo' : '') + '" data-k="' + esc(s.k) + '" data-tipo="' + (s.ir ? 'ir' : s.accion ? 'accion' : 'hoja') + '"><span class="cfx-fila-ic no-ico">' + icono(s) + '</span>' +
    '<span class="cfx-fila-t"><b>' + esc(s.t) + '</b>' + (s.d ? '<small>' + esc(s.d) + '</small>' : '') + '</span>' +
    (s.dato !== undefined && s.dato !== null && s.dato !== '' ? '<span class="cfx-fila-dato">' + esc(s.dato) + '</span>' : '') + (s.rojo ? '' : CHEV_D) + '</button>';
  // Hoja desde abajo: se apilan (una encima de otra), cada una se cierra con ✕, deslizando hacia abajo, tocando afuera o con "atrás" del celular.
  // Es una capa normal (z-index 45: sobre la página y la barra de abajo, bajo las ventanas y avisos de cada app), no una ventana del sistema:
  // así las confirmaciones y avisos propios de la app siguen apareciendo encima.
  // Si lo primero de la hoja es un título igual al de la hoja ("Mi tienda" dentro de "Mi tienda"), se esconde (también si la app lo dibuja después).
  const normal = (x) => String(x || '').replace(/[\p{Extended_Pictographic}️‍]/gu, '').replace(/[^\p{L}\p{N} ]/gu, ' ').replace(/\s+/g, ' ').trim().toLowerCase();
  function sinTituloRepetido(z, titulo) {
    const T = normal(titulo); if (!T || !z) return;
    const rev = () => {
      const h = z.querySelector('h1:not(.cfx-tit-rep), h2:not(.cfx-tit-rep), h3:not(.cfx-tit-rep)'); if (!h || normal(h.textContent) !== T) return;
      const r = document.createRange(); r.setStart(z, 0); r.setEndBefore(h);
      if (!r.toString().trim()) h.classList.add('cfx-tit-rep');
    };
    rev(); const mo = new MutationObserver(rev); mo.observe(z, { childList: true, subtree: true, characterData: true }); setTimeout(() => mo.disconnect(), 5000);
  }
  const hojas = []; let popPropio = 0;
  // G42b 🪟 Si ya hay una abierta, la nueva es subventana: la tapa (no se apilan a la vista) y muestra "← Volver" en vez de ✕/Cerrar.
  const SVG_VOLVER = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 18l-6-6 6-6"/></svg>';
  function hoja(titulo, alCerrar) {
    const padre = hojas[hojas.length - 1] || null;
    const d = document.createElement('div'); d.className = 'cfx-hoja-m cfx-pf-w' + (padre ? ' cfx-hm-sub' : ''); d.setAttribute('role', 'dialog'); d.setAttribute('aria-modal', 'true');
    d.innerHTML = '<div class="cfx-hm-c"><div class="cfx-hm-cab"><i class="cfx-hm-tir" aria-hidden="true"></i>' +
      (padre ? '<button type="button" class="cfx-hm-x cfx-hm-volver" aria-label="Volver">' + SVG_VOLVER + '<span>Volver</span></button><h2></h2>'
        : '<h2></h2><button type="button" class="cfx-hm-x" aria-label="Cerrar">' + SVG_X + '</button>') + '</div><div class="cfx-hm-zona"></div></div>';
    d.querySelector('h2').innerHTML = titulo;
    if (padre) { d._padre = padre; padre.classList.add('cfx-hm-tapada'); }
    else {
      // "Cerrar" abajo: siempre queda al final aunque la app agregue cosas después.
      const zp = d.querySelector('.cfx-hm-zona'), pie = document.createElement('div'); pie.className = 'cfx-hm-pie';
      pie.innerHTML = '<button type="button" class="cfx-hm-cerrar">Cerrar</button>'; zp.appendChild(pie);
      new MutationObserver(() => { if (zp.lastElementChild !== pie) zp.appendChild(pie); }).observe(zp, { childList: true });
    }
    document.body.appendChild(d); document.documentElement.classList.add('cfx-hoja-on');
    hojas.push(d); d._t = performance.now();
    // El foco va a la hoja (no a la ✕: en algunas apps se veía con un anillo doble apenas se abría).
    d.firstChild.tabIndex = -1;
    setTimeout(() => { try { d.firstChild.focus({ preventScroll: true }); } catch (e) { /* nada */ } }, 30);
    sinTituloRepetido(d.querySelector('.cfx-hm-zona'), d.querySelector('h2').textContent);
    try { history.pushState(Object.assign({}, history.state, { cfxHoja: hojas.length }), ''); } catch (e) { /* nada */ }
    let ido = false;
    const fuera = (porAtras) => {
      if (ido) return; ido = true;
      const i = hojas.indexOf(d); if (i >= 0) hojas.splice(i, 1);
      if (d._padre) d._padre.classList.remove('cfx-hm-tapada');
      if (!porAtras) { popPropio++; try { history.back(); } catch (e) { popPropio--; } }
      const c = d.firstChild; c.style.transition = 'transform .18s ease-in'; c.style.transform = 'translateY(105%)';
      d.classList.add('cfx-hm-sale'); setTimeout(() => { d.remove(); if (!hojas.length) document.documentElement.classList.remove('cfx-hoja-on'); }, 170);
      if (alCerrar) alCerrar();
    };
    d._fuera = fuera;
    d.addEventListener('click', (ev) => { if (ev.target === d || ev.target.closest('.cfx-hm-x, .cfx-hm-cerrar')) fuera(); });
    // Deslizar hacia abajo desde la barra de arriba (o desde el contenido si ya está arriba de todo) la cierra.
    const c = d.firstChild, z = d.querySelector('.cfx-hm-zona'); let y0 = null, dy = 0;
    // G116: una lista con su propio scroll adentro (comunas, ciudades…) sube y baja sola: no arrastra la hoja.
    const cajaPropia = (el) => { for (let x = el; x && x !== z && x !== c; x = x.parentElement) { if (x.scrollHeight > x.clientHeight + 2 && /auto|scroll/.test(getComputedStyle(x).overflowY)) return true; } return false; };
    c.addEventListener('pointerdown', (e) => { if (e.target.closest('input, textarea, select, datalist') || (!e.target.closest('.cfx-hm-cab') && (z.scrollTop > 0 || cajaPropia(e.target)))) return; y0 = e.clientY; dy = 0; c.style.transition = 'none'; });
    c.addEventListener('pointermove', (e) => { if (y0 === null) return; if (document.documentElement.classList.contains('cfx-ordenando')) { y0 = null; c.style.transform = ''; return; } dy = Math.max(0, e.clientY - y0); if (dy > 6) c.style.transform = 'translateY(' + dy + 'px)'; });
    const soltar = () => { if (y0 === null) return; y0 = null; c.style.transition = 'transform .2s cubic-bezier(.2,.8,.2,1)'; if (dy > 110) fuera(); else c.style.transform = ''; };
    c.addEventListener('pointerup', soltar); c.addEventListener('pointercancel', soltar);
    return { zona: z, cerrar: () => fuera(), d };
  }
  addEventListener('popstate', () => { if (popPropio) { popPropio--; return; } const d = hojas[hojas.length - 1]; if (d) d._fuera(true); });
  // Un link dentro de la hoja que cambia de pantalla (#ruta): la hoja se cierra sola (sin volver atrás, para no deshacer el cambio).
  // (Solo las que ya estaban abiertas: si la app abre una hoja por esa misma ruta, esa se queda.)
  addEventListener('hashchange', (e) => { hojas.filter((d) => d._t < e.timeStamp).reverse().forEach((d) => d._fuera(true)); });
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && hojas.length && !document.querySelector('dialog[open]')) hojas[hojas.length - 1]._fuera(); });
  const cerrarHojas = () => { while (hojas.length) hojas[hojas.length - 1]._fuera(); };
  // U6 (núcleo 2.35): el menú Más no repite lo que ya está a la vista en la barra de abajo o en el + (mismo destino, misma clave o mismo nombre).
  // No cuenta el botón que abre este mismo menú (Más/Ajustes/Perfil/Cuenta) ni los que la barra mandó a su hoja de sobrantes.
  // G116: con ?v=… es otra opción (Cupones ≠ Pedidos).
  const destino = (u) => { try { const x = new URL(u, location.href); return x.origin + x.pathname.replace(/index\.html$/, '').replace(/\/?$/, '/') + x.search + (x.hash.length > 1 ? x.hash : ''); } catch (e) { return ''; } };
  function enBarra() {
    const n = document.querySelector('nav.cfx-barra'); if (!n) return null;
    const B = [...n.children].filter((b) => !b.classList.contains('cfx-oculto') && b.getClientRects().length).map((b) => {
      const k = b.dataset.v || b.dataset.r || b.dataset.k || b.dataset.tab || (b.getAttribute('href') || '').replace(/^#\/?/, '');
      return { k, d: b.getAttribute('href') && !/^#?$/.test(b.getAttribute('href')) ? destino(b.getAttribute('href')) : '', t: normal(b.getAttribute('aria-label') || b.textContent).replace(/\d+/g, '').trim() };
    }).filter((b) => !/^(mas|ajustes|perfil|cuenta)$/.test(b.k) && !/^(m[aá]s|men[uú]|ajustes)$/.test(b.t));
    return (s) => B.some((b) => (s.k && b.k && s.k === b.k) || (s.ir && b.d && destino(s.ir) === b.d) || (b.t && normal(s.t) === b.t));
  }
  function ajustes(el, L, o) {
    o = o || {};
    L = L.filter(Boolean);
    let w = el.querySelector(':scope > .cfx-aj-w');
    if (!w) { w = document.createElement('div'); w.className = 'cfx-aj-w'; el.prepend(w); }
    if (o.menu) w.classList.add('cfx-mmas');
    const nodos = L.map((s) => s.nodo).filter(Boolean);
    const grilla = () => {
      nodos.forEach((n) => { if (!n.closest('.cfx-hm-zona')) n.classList.add('cfx-oc'); });
      if (o.menu) deBarra(L);
      const grupos = [];
      const rep = o.menu && enBarra();
      // G130: el Más termina SOLO en ⚙️ Ajustes: lo de "Cuenta y ayuda" (soporte, guía, falla, términos, cerrar sesión) va dentro, al final.
      //   Lo del núcleo nunca se esconde por parecerse a un botón de la barra (Barbería/Estaciona perdían 💬 Chat con soporte).
      L.forEach((s) => { if (rep && !s.cfxNucleo && rep(s)) return; const g = o.menu && s.grupo === 'Cuenta y ayuda' ? 'Configuración' : s.grupo || ''; let x = grupos.find((y) => y.g === g); if (!x) grupos.push(x = { g, l: [] }); x.l.push(s); });
      ['Configuración', 'Cuenta y ayuda'].forEach((g) => { const i = grupos.findIndex((x) => x.g === g); if (i >= 0) grupos.push(grupos.splice(i, 1)[0]); });
      if (o.menu) { const c = grupos.find((x) => x.g === 'Configuración'); if (c) { const fin = c.l.filter((s) => s.k === 'salir'); c.l = c.l.filter((s) => s.k !== 'salir').concat(fin); } }  // 🚪 siempre al final
      // G42c ✋ Cada sección y cada opción se ordena manteniendo presionado (núcleo ui.js: data-cfx-orden / data-cfx-oi, se guarda por usuario).
      const ck = 'aj:' + (o.clave || (o.menu ? 'menu' : el.id || 'ajustes'));
      if (o.menu && grupos.length > 1) { paginas(grupos, ck); return anchoPar(); }
      w.dataset.cfxOrden = ck;
      w.innerHTML = (o.arriba || '') + grupos.map((x) => '<div class="cfx-aj-sec" data-cfx-oi="' + esc(x.g || '-') + '">' + (x.g ? '<div class="cfx-aj-g">' + esc(x.g) + '</div>' : '') +
        '<div class="cfx-aj cfx-lista" data-cfx-orden="' + esc(ck + ':' + (x.g || '-')) + '">' + x.l.map(fila).join('') + '</div></div>').join('') + (o.abajo || '');
      w.querySelectorAll('.cfx-aj > [data-k]').forEach((b) => { b.onclick = () => abrir(b.dataset.k); });
      filtrarEn(grupos.map((x) => x.g));
      if (o.alPintar) o.alPintar(w);
      anchoPar();
    };
    // G202 · Despega #25 🔎 o.buscarEn: ['Configuración'] → barra CFX_FILTRO arriba de esa sección (solo donde se pide; busca solo ahí).
    const filtrarEn = (gs) => { if (!o.buscarEn || !window.CFX_FILTRO) return;
      w.querySelectorAll('.cfx-aj-sec').forEach((sec, i) => { const g = gs[i] || ''; if (!o.buscarEn.includes(g)) return; const lst = sec.querySelector(':scope > .cfx-aj'); if (!lst || sec.querySelector('.cfx-fx')) return;
        const b = document.createElement('div'); lst.before(b); window.CFX_FILTRO.montar(b, { en: lst, buscar: g === 'Configuración' ? 'Buscar en ajustes…' : 'Buscar…', vacio: 'Nada coincide' }); }); };
    // G113 e: en computador todas las tarjetas del ancho del nombre más largo (entre 220 y 360 px).
    const anchoPar = () => { if (innerWidth < 900) return; requestAnimationFrame(() => {
      let m = 0; w.querySelectorAll('.cfx-aj > .cfx-fila .cfx-fila-t b').forEach((b) => { const r = document.createRange(); r.selectNodeContents(b); m = Math.max(m, r.getBoundingClientRect().width); });
      if (m) w.style.setProperty('--cfx-mm-col', Math.round(Math.min(360, Math.max(220, m + 120))) + 'px'); }); };
    // G113 d · ☰ Más en PÁGINAS: cada categoría es una página que se desliza de lado (pestañas arriba con su nombre).
    //   ⇅ Ordenar → hoja con ↑ ↓ por categoría y ✏️ para cambiarle el nombre (solo para esta persona; misma llave que el orden con el dedo).
    let pag = 0;
    const OR = () => window.CFX_ORDEN;
    const nomG = (g, N) => (N && N[g || '-']) || (g === 'Configuración' ? '⚙️ Ajustes' : g) || 'General';  // G130
    function paginas(grupos, ck) {
      delete w.dataset.cfxOrden;
      const ord = (OR() && OR().leer(ck)) || [], N = (OR() && OR().leer(ck + ':nombres')) || {};
      if (Array.isArray(ord) && ord.length) { const pos = (x) => { const i = ord.indexOf(x.g || '-'); return i < 0 ? 1e6 + grupos.indexOf(x) : i; }; grupos.sort((a, b) => pos(a) - pos(b)); }
      if (pag >= grupos.length) pag = 0;
      w.innerHTML = (o.arriba || '') +
        '<div class="cfx-mm-cab"><div class="cfx-mm-tabs" data-cfx-sin-deslizar>' + grupos.map((x, i) => '<button type="button" class="cfx-mm-tab' + (i === pag ? ' on' : '') + '" data-mm-i="' + i + '" aria-pressed="' + (i === pag) + '">' + esc(nomG(x.g, N)) + '</button>').join('') + '</div>' +
          '<button type="button" class="cfx-mm-ord" data-mm-ord aria-label="Ordenar categorías" title="Ordenar">⇅</button></div>' +
        '<div class="cfx-mm-pags" data-sin-fijo>' + grupos.map((x, i) => '<div class="cfx-aj-sec cfx-mm-pag" data-cfx-oi="' + esc(x.g || '-') + '" data-mm-p="' + i + '"><div class="cfx-aj-g">' + esc(nomG(x.g, N)) + ' <small>' + (i + 1) + '/' + grupos.length + '</small></div>' +
          '<div class="cfx-aj cfx-lista" data-cfx-orden="' + esc(ck + ':' + (x.g || '-')) + '">' + x.l.map(fila).join('') + '</div></div>').join('') + '</div>' +
        '<div class="cfx-mm-pts" aria-hidden="true">' + grupos.map((x, i) => '<i' + (i === pag ? ' class="on"' : '') + '></i>').join('') + '</div>' + (o.abajo || '');
      const P = w.querySelector('.cfx-mm-pags'), T = w.querySelector('.cfx-mm-tabs');
      const marcar = (i) => { pag = i; T.querySelectorAll('.cfx-mm-tab').forEach((b, j) => { b.classList.toggle('on', j === i); b.setAttribute('aria-pressed', j === i); });
        w.querySelectorAll('.cfx-mm-pts i').forEach((b, j) => b.classList.toggle('on', j === i));
        const b = T.children[i]; if (b) { const r = b.getBoundingClientRect(), rg = T.getBoundingClientRect(); if (r.left < rg.left) T.scrollLeft -= rg.left - r.left + 12; else if (r.right > rg.right) T.scrollLeft += r.right - rg.right + 12; } };
      // G116: con la pantalla escondida la página mide 0 → sin alto fijo (antes quedaba en 0 px y el menú no se veía).
      let corriendo = false;
      const alto = () => { const pg = P.children[pag]; if (!pg) return; const h = pg.offsetHeight; P.style.height = h ? h + 'px' : ''; if (P.scrollTop) P.scrollTop = 0; };
      // G126: las páginas más altas de al lado quedan recortadas (overflow-y:hidden): antes el dedo vertical se "pegaba" a ese sobrante y la pantalla no bajaba.
      if (window.ResizeObserver) { const ro = new ResizeObserver(() => { if (!corriendo) alto(); }); [...P.children].forEach((x) => ro.observe(x)); }
      const marcar0 = marcar; const marcar2 = (i) => { marcar0(i); alto(); };
      const ir = (i, suave) => { P.scrollTo({ left: i * P.clientWidth, behavior: suave ? 'smooth' : 'auto' }); marcar2(i); };
      requestAnimationFrame(() => { if (pag) P.scrollLeft = pag * P.clientWidth; alto(); });
      let tm = 0; P.addEventListener('scroll', () => { corriendo = true; P.style.height = ''; clearTimeout(tm); tm = setTimeout(() => { corriendo = false; const i = Math.round(P.scrollLeft / Math.max(1, P.clientWidth)); marcar2(i); }, 80); }, { passive: true });
      T.onclick = (e) => { const b = e.target.closest('[data-mm-i]'); if (b) ir(+b.dataset.mmI, true); };
      w.querySelector('[data-mm-ord]').onclick = () => ordenar(grupos, ck);
      w._mm = { P, ir, n: grupos.length, ini: () => { corriendo = true; P.style.height = ''; } };
      if (!w._mmDesl) { w._mmDesl = 1; deslizarPags(w); }
      w.querySelectorAll('.cfx-aj > [data-k]').forEach((b) => { b.onclick = () => abrir(b.dataset.k); });
      buscarArriba();
      if (o.alPintar) o.alPintar(w);
    }
    // G203 · Despega #25 ↩️ 🔎 Menú en páginas (Más/Ajustes): UNA sola barra, arriba de las pestañas (nunca dentro de cada página u hoja).
    //   o.buscar: nodo de la app (ej. su buscador universal del inicio) que se mueve aquí; solo o.buscarEn → barra CFX_BUSCAR propia.
    function buscarArriba() {
      if (!o.buscar && !o.buscarEn) return; const cab = w.querySelector('.cfx-mm-cab'); if (!cab) return;
      let n = o.buscar && o.buscar.nodeType === 1 ? o.buscar : w._cfxBusN;
      if (!n) { if (!window.CFX_BUSCAR) return; n = w._cfxBusN = document.createElement('div'); window.CFX_BUSCAR.montar(n, { texto: 'Buscar en ajustes…' }); }
      n.classList.add('cfx-mm-bus'); cab.before(n);
    }
    // G126 · 👆 Deslizar de lado cambia de página: sobre el menú Y en el espacio vacío bajo los puntitos hasta la barra de abajo
    //   (aunque la página sea corta). El dedo arrastra la página; al soltar va a la vecina. El vertical nunca se traba.
    function deslizarPags(w) {
      let d = null;
      const corre = (el, hasta) => { for (let e = el; e && e !== hasta && e !== document.body; e = e.parentElement) if (e.scrollWidth > e.clientWidth + 4 && /auto|scroll/.test(getComputedStyle(e).overflowX)) return true; return false; };
      const zona = (e) => {
        const m = w._mm, t = e.touches[0], el = e.target;
        if (!m || !w.isConnected || !m.P.isConnected || !w.offsetParent || m.n < 2 || !el || !el.closest) return false;
        if (el.closest('input, textarea, select, [contenteditable], .cfx-mm-cab, nav.cfx-barra, header, .cfx-cab')) return false;
        if (t.clientX < 18 || t.clientX > innerWidth - 18) return false;
        const caja = w.closest('.cfx-hoja-m, dialog');
        if (caja ? !caja.contains(el) : (el.closest('.cfx-hoja-m, dialog, .cfx-hm-zona') || document.documentElement.classList.contains('cfx-hoja-on'))) return false;
        if (el.closest('.cfx-mm-pags, .cfx-mm-pts')) return !corre(el, m.P);
        const pts = w.querySelector('.cfx-mm-pts'), r = pts && pts.getBoundingClientRect(); if (!r || !r.height) return false;
        const b = document.querySelector('nav.cfx-barra'), rb = b && b.getClientRects().length ? b.getBoundingClientRect() : null;  // es fija: offsetParent es null
        const fin = caja ? caja.getBoundingClientRect().bottom : (rb && rb.top > innerHeight / 2 ? rb.top : innerHeight);
        return t.clientY > r.top - 6 && t.clientY < fin && !corre(el);
      };
      document.addEventListener('touchstart', (e) => {
        d = null; if (e.touches.length !== 1 || !zona(e)) return;
        e.cfxPropio = true;  // barra.js no cambia de pantalla con este gesto
        const t = e.touches[0]; d = { x: t.clientX, y: t.clientY, sl: w._mm.P.scrollLeft, t: Date.now(), eje: null };
      }, { capture: true, passive: true });
      document.addEventListener('touchmove', (e) => {
        if (!d) return; const t = e.touches[0], dx = t.clientX - d.x, dy = t.clientY - d.y, P = w._mm.P;
        if (!d.eje) { if (Math.hypot(dx, dy) < 10) return; d.eje = Math.abs(dx) > Math.abs(dy) * 1.2 ? 'x' : 'y'; if (d.eje === 'y') { d = null; return; } w._mm.ini(); }
        P.scrollLeft = Math.max(0, Math.min(P.scrollWidth - P.clientWidth, d.sl - dx));
      }, { capture: true, passive: true });
      const soltar = (e) => {
        if (!d) return; const x = d; d = null; if (x.eje !== 'x') return;
        const m = w._mm, cw = Math.max(1, m.P.clientWidth), t = e.changedTouches && e.changedTouches[0], dx = t ? t.clientX - x.x : 0;
        let i = Math.round(x.sl / cw); if (Math.abs(dx) > cw * 0.18 || Math.abs(dx) / Math.max(1, Date.now() - x.t) > 0.35) i += dx < 0 ? 1 : -1;
        m.ir(Math.max(0, Math.min(m.n - 1, i)), true);
      };
      document.addEventListener('touchend', soltar, { capture: true, passive: true });
      document.addEventListener('touchcancel', soltar, { capture: true, passive: true });
    }
    function ordenar(grupos, ck) {
      const N = (OR() && OR().leer(ck + ':nombres')) || {};
      const H = hoja('⇅ Ordenar categorías', () => grilla());
      const pintar = () => {
        H.zona.querySelectorAll('.cfx-mm-ol').forEach((x) => x.remove());
        const ul = document.createElement('div'); ul.className = 'cfx-mm-ol';
        ul.innerHTML = '<p class="cfx-mm-ayuda">Sube o baja cada categoría. ✏️ le cambia el nombre (solo para ti).</p>' + grupos.map((x, i) => '<div class="cfx-mm-of"><b>' + esc(nomG(x.g, N)) + '</b>' +
          '<button type="button" data-mm-sube="' + i + '" aria-label="Subir"' + (i ? '' : ' disabled') + '>↑</button><button type="button" data-mm-baja="' + i + '" aria-label="Bajar"' + (i < grupos.length - 1 ? '' : ' disabled') + '>↓</button>' +
          '<button type="button" data-mm-nom="' + i + '" aria-label="Cambiar nombre">✏️</button></div>').join('') +
          '<button type="button" class="cfx-mm-fab" data-mm-fab>Volver al orden de fábrica</button>';
        H.zona.prepend(ul);
      };
      const guardarOrden = () => { if (OR()) OR().guardar(ck, grupos.map((x) => x.g || '-')); };
      H.zona.addEventListener('click', async (e) => {
        const b = e.target.closest('button'); if (!b || b.disabled) return;
        const mover = (i, j) => { const [x] = grupos.splice(i, 1); grupos.splice(j, 0, x); if (pag === i) pag = j; guardarOrden(); pintar(); };
        if (b.dataset.mmSube) return mover(+b.dataset.mmSube, +b.dataset.mmSube - 1);
        if (b.dataset.mmBaja) return mover(+b.dataset.mmBaja, +b.dataset.mmBaja + 1);
        if (b.dataset.mmNom) { const x = grupos[+b.dataset.mmNom], k = x.g || '-';
          const v = window.CFX_DIALOGO ? await window.CFX_DIALOGO.pedir('Nombre de la categoría', nomG(x.g, N), { si: 'Guardar' }) : null;
          if (v == null) return; const t = String(v).trim().slice(0, 40); if (!t || t === (x.g || 'General')) delete N[k]; else N[k] = t;
          if (OR()) OR().guardar(ck + ':nombres', N); return pintar(); }
        if (b.hasAttribute('data-mm-fab')) { if (OR()) { OR().borrar(ck); OR().borrar(ck + ':nombres'); } Object.keys(N).forEach((k) => delete N[k]); pag = 0; cerrarHojas(); }
      });
      pintar();
    }
    const abrir = (k) => {
      const s = L.find((x) => x.k === k); if (!s) return undefined;
      if (s.ir) { if (/^#/.test(s.ir)) location.hash = s.ir; else location.href = s.ir; return undefined; }
      if (s.accion) return s.accion();
      let lugar = null;
      const h = hoja('<span class="cfx-hm-ic no-ico">' + icono(s) + '</span><span class="cfx-hm-tx">' + esc(s.t) + '</span>', () => {
        if (s.nodo && lugar) { s.nodo.classList.add('cfx-oc'); lugar.replaceWith(s.nodo); }
        if (s.alCerrar) s.alCerrar();
      });
      if (s.nodo) { lugar = document.createComment('cfx-nodo'); s.nodo.before(lugar); h.zona.appendChild(s.nodo); s.nodo.classList.remove('cfx-oc', 'hidden'); s.nodo.hidden = false; }
      return s.abrir ? s.abrir(h.zona, k, h) : undefined;
    };
    grilla();
    // G189 🔎 Buscador universal (buscar.js): cada menú/ajustes armado se puede buscar desde el inicio.
    { const RB = window.CFX_BUSCAR_REG = window.CFX_BUSCAR_REG || [], i = RB.findIndex((r) => r.el === w || !r.el.isConnected); if (i >= 0) RB.splice(i, 1); RB.push({ el: w, menu: !!o.menu, L: () => L, abrir }); }
    if (o.menu) document.dispatchEvent(new CustomEvent('cfx-buscar-menu'));
    // G116: si la barra de abajo se arma después, sus botones que no caben se suman al menú.
    if (o.menu) document.addEventListener('cfx-barra-lista', () => { if (w.isConnected) grilla(); });
    return { abrir, grilla, cerrar: cerrarHojas };
  }
  // G116 · ⋯ Más va directo a este menú: los botones de la barra que no caben (barra.js → nav.cfxExtras) se agregan
  //   como filas (al primer grupo), salvo que la app ya tenga esa opción. Al tocarlas hacen lo mismo que en la barra.
  function deBarra(L) {
    const n = document.querySelector('nav.cfx-barra'), X = (n && n.cfxExtras) || [];
    const g0 = (L.find((s) => s && s.grupo) || {}).grupo || '';
    X.forEach((b, i) => {
      if (b.classList.contains('cfx-menu-app') || b.classList.contains('cfx-mas')) return;
      const t = (b.getAttribute('aria-label') || b.textContent || '').replace(/\d+/g, '').trim(); if (!t) return;
      const k = 'cfx-barra-' + (b.dataset.v || b.dataset.r || b.dataset.k || b.dataset.tab || i);
      if (L.some((s) => s.k === k || normal(s.t) === normal(t) || (s.ir && b.getAttribute('href') && destino(s.ir) === destino(b.getAttribute('href'))))) return;
      const ic = b.querySelector('.cfx-ico, svg');
      L.unshift({ k, t, ico: ic ? (ic.tagName.toLowerCase() === 'svg' ? ic.outerHTML : ic.innerHTML) : '', grupo: g0, accion: () => b.click() });
    });
  }
  // Lo común de "Cuenta y ayuda" (plan, chat, guía, términos, invita, panel y cerrar sesión), como filas del menú.
  // Las que la app ya tiene en su lista (mismo k) no se repiten.
  function cuentaItems(yaEstan, suelto) {
    const p = pend().length, adm = !!CFG.admin, g = 'Cuenta y ayuda', a = (k) => () => accion(k);
    return [
      suelto && CFG.cuenta && { k: 'cuenta', ico: '👤', t: 'Mi cuenta', accion: a('cuenta') },
      // G144 a: sin fila "Panel de administración" (el admin va al CM con el atajo de arriba).
      !adm && estado.items.length && { k: 'guia', ico: '🧭', t: 'Guía para partir', dato: p || '', accion: a('guia') },
      !adm && { k: 'chat', ico: '💬', t: 'Chat con soporte', dato: estado.sin_leer || '', accion: a('chat') },
      !adm && { k: 'falla', ico: '🐞', t: 'Reportar una falla', accion: a('falla') },
      !adm && window.CFX_PAGOS && { k: 'premium', ico: '⭐', t: esPro() ? 'Mi plan PRO' : 'Pasar a PRO', accion: a('premium') },
      !adm && !PERSONALES.includes(APP) && { k: 'invitar', ico: '🎁', t: 'Invita y gana', accion: a('invitar') },
      suelto && { k: 'reparar', ico: '🛠️', t: 'Reparar la app', accion: reparar },
      { k: 'terminos', ico: '📄', t: 'Términos y condiciones', accion: a('terminos') },
      { k: 'privacidad', ico: '🔒', t: 'Política de privacidad', accion: a('privacidad') },
      !adm && EQUIPO_REDES && { k: 'misredes_p', ico: '📱', t: 'Mis redes personales', accion: a('misredes_p') },
      !adm && { k: 'misdatos', ico: '🗂️', t: 'Mis datos y privacidad', accion: a('misdatos') },
      // G32 d · 🔑 Celular con sesión → aprueba el QR del computador (núcleo qr.js, si la app lo activó).
      window.CFX_QR && CFX_QR.listo() && !matchMedia('(pointer:fine)').matches && { k: 'computador', ico: 'qr', t: 'Entrar en un computador', accion: () => CFX_QR.celular() },
      { k: 'salir', ico: '🚪', t: 'Cerrar sesión', rojo: true, accion: confirmarSalir }
    ].filter((x) => x && !(yaEstan || []).includes(x.k)).map((x) => Object.assign(x, { grupo: g, cfxNucleo: true }));
  }

  // ---------- Registro de cambios: botones para borrarlo (igual en las 7 apps) ----------
  // CFX_AJUSTES.registro(el, rpc, { lista: true, recargar }) → arriba de el pone "Borrar lo de más de 30 días" y "Borrar todo" (pide confirmar).
  //   lista: además muestra el registro común (cfx_registro_lista) para las apps que no tienen uno propio.
  async function registro(el, rpc, o) {
    o = o || {};
    const caja = document.createElement('div'); caja.className = 'cfx-reg';
    caja.innerHTML = '<div class="cfx-reg-b"><button type="button" data-d="30">🧹 Borrar lo de más de 30 días</button><button type="button" data-d="0" class="cfx-reg-todo">🗑️ Borrar todo</button></div><div class="cfx-reg-l"></div>';
    el.prepend(caja);
    const pintar = async () => {
      if (!o.lista) return;
      const l = caja.querySelector('.cfx-reg-l');
      try {
        const L = await rpc('cfx_registro_lista', { p_limite: 300 });
        l.innerHTML = L.length ? L.map((x) => '<div class="cfx-reg-f"><b>' + esc(x.accion) + '</b><span>' + esc(x.detalle || '') + '</span><small>' + esc(x.quien || '') + ' · ' + new Date(x.creado).toLocaleString('es-CL', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }) + '</small></div>').join('')
          : '<p style="margin:8px 0;color:var(--cfx-texto-2,#5b6472)">Sin cambios registrados.</p>';
      } catch (x) { l.innerHTML = '<p>' + esc(x.message || x) + '</p>'; }
    };
    caja.querySelector('.cfx-reg-b').onclick = (ev) => {
      const b = ev.target.closest('[data-d]'); if (!b) return;
      const d = +b.dataset.d;
      const c = dialogo('<h2>' + (d ? '🧹 Borrar lo antiguo' : '🗑️ Borrar todo el registro') + '</h2><p>' + (d ? 'Se borran los cambios de hace más de 30 días.' : 'Se borra todo el registro de cambios. No se puede deshacer.') + '</p>' +
        '<div class="ca-pie"><button type="button" data-cerrar>Cancelar</button><button type="button" class="ca-si" data-si>Borrar</button></div>');
      c.querySelector('[data-si]').onclick = async (e) => {
        e.target.disabled = true;
        try { const n = await rpc('cfx_registro_borrar', { p_dias: d }); cerrar(); aviso('🧹 Registro borrado (' + n + ')'); pintar(); if (o.recargar) o.recargar(); }
        catch (x) { e.target.disabled = false; aviso(x.message || String(x)); }
      };
    };
    pintar();
  }
  function aviso(t) {
    // Dentro de la ventana u hoja abierta (si no, quedaría detrás y no se vería).
    const d = document.createElement('div'); d.className = 'cfx-toast'; d.textContent = t; (hojas[hojas.length - 1] || abierta || document.body).appendChild(d);
    setTimeout(() => d.classList.add('on'), 10); setTimeout(() => { d.classList.remove('on'); setTimeout(() => d.remove(), 300); }, 2600);
  }

  // ---------- Guía ----------
  // G43 · Cada paso lleva DIRECTO al campo que hay que llenar: lo marca, lo deja al centro y abajo pone "💡 Cómo se hace".
  //   Paso = { k, t, d, ir, campo (selector, opcional), como (texto, opcional) }. La app puede afinar sin tocar la base:
  //   CFX_AYUDA.iniciar({ guiaPasos: { perfil: { ir: '#tienda', campo: '#tNombre', como: 'Escribe…' } } }). Sin campo, se busca por el tema del paso.
  //   Si hay que cambiar de página, el paso queda anotado (sessionStorage, 20 s) y se marca al llegar.
  const COMO = {
    perfil: 'Escribe el nombre como quieres que te vean tus clientes, sube tu logo y toca Guardar.',
    nombre: 'Escribe el nombre de tu negocio como quieres que te vean y toca Guardar.',
    logo: 'Toca aquí y elige la imagen de tu logo en la galería. Se ve en tu tienda y en tus diseños.',
    whatsapp: 'Escribe tu número con el 9 (ej: 912345678) y guarda. Ahí te llegan los pedidos.',
    horario: 'Escribe tus días y horas (ej: Lun a Vie 9:00 a 19:00) y guarda.',
    rubro: 'Elige a qué se dedica tu negocio: así te damos ejemplos y plantillas listas.',
    cobro: 'Pega tu link de pago (Mercado Pago u otro) o tus datos de transferencia y guarda.',
    abono: 'Escribe cuánto pides de abono y tus datos de transferencia, y guarda.',
    politicas: 'Escribe tu política de cambios y devoluciones y guarda. Da confianza para comprar.',
    despacho: 'Marca si tienes retiro y agrega tus comunas con su precio. Luego guarda.',
    servicios: 'Toca Agregar, escribe el nombre, el precio y la duración, y guarda.',
    productos: 'Escribe nombre y precio, súmale una foto y guarda. Con 3 productos ya puedes vender.',
    link: 'Copia tu link y compártelo por WhatsApp o Instagram: así llegan tus clientes.',
    publicar: 'Completa los datos y toca Publicar.',
    cliente: 'Escribe el nombre y el teléfono de tu cliente y guarda.'
  };
  const BUSCA = { perfil: /nombre|empresa|negocio/i, nombre: /nombre|empresa/i, logo: /logo/i, whatsapp: /whats|tel[eé]fono|celular/i, horario: /horario/i, rubro: /rubro|dedica/i,
    cobro: /link de pago|transferencia|banco|cobr/i, abono: /abono|transferencia|banco/i, politicas: /pol[ií]tica|cambios|devoluc/i, despacho: /despacho|retiro|env[ií]o/i,
    servicios: /servicio/i, productos: /producto/i, link: /link|enlace|compartir/i, publicar: /publicar/i, cliente: /nombre|cliente/i };
  const paso = (x) => Object.assign({}, x, ((CFG.guiaPasos || {})[x.k]) || {});
  const seVe = (e) => !!(e && e.getClientRects().length && getComputedStyle(e).visibility !== 'hidden');
  function ir(dest) {
    cerrar();
    const p = dest && typeof dest === 'object' ? dest : { ir: dest }, d = p.ir;
    if (d === 'verificar' && window.CFX_VERIFICAR) return window.CFX_VERIFICAR.abrir({ rpc: R });
    if (d === 'pagar' && window.CFX_PAGOS) return window.CFX_PAGOS.abrir({ rpc: R });
    if (!d) return;
    const u = new URL(d, RAIZ);
    if (!/^https?:$/.test(u.protocol)) return;  // nunca javascript: ni data:
    if (p.k || p.campo) { try { sessionStorage.setItem('cfx-guia-foco', JSON.stringify({ k: p.k || '', campo: p.campo || '', como: p.como || '', d: p.d || '', hasta: Date.now() + 20000 })); } catch (e) { /* nada */ } }
    if (u.origin === location.origin && u.pathname === location.pathname && u.search === location.search) {
      if (u.hash && location.hash !== u.hash) location.hash = u.hash; else dispatchEvent(new HashChangeEvent('hashchange'));
      enfocar();
    } else location.href = u.href;
  }
  function abrirDetalles(el) { for (let d = el.closest('details:not([open])'); d; d = d.parentElement && d.parentElement.closest('details:not([open])')) d.open = true; }
  function buscarCampo(p) {
    const capas = [...document.querySelectorAll('.cfx-hoja-m, dialog[open]')].filter(seVe), raiz = capas[capas.length - 1] || document;
    if (p.campo) {
      let el = null; try { el = raiz.querySelector(p.campo) || document.querySelector(p.campo); } catch (e) { /* selector malo */ }
      if (el) { abrirDetalles(el); if (seVe(el) || (el.id && seVe(document.querySelector('label[for="' + CSS.escape(el.id) + '"]')))) return el; }
      return null;
    }
    const re = BUSCA[p.k]; if (!re) return null;
    const txt = (e) => [e.getAttribute('aria-label'), e.getAttribute('placeholder'), e.name, e.id, e.matches('button, summary, a, label') ? e.textContent : '',
      e.id ? (document.querySelector('label[for="' + CSS.escape(e.id) + '"]') || {}).textContent : '', (e.closest('label') || {}).textContent].join(' ');
    return [...raiz.querySelectorAll('input:not([type=hidden]), select, textarea, summary, button, a.btn')]
      .find((e) => !e.closest('.cfx-gt, .cfx-cab, nav, header') && re.test(txt(e)) && (seVe(e) || (e.id && seVe(document.querySelector('label[for="' + CSS.escape(e.id) + '"]'))))) || null;
  }
  let enfoque = 0;
  function enfocar() {
    let p = null; try { p = JSON.parse(sessionStorage.getItem('cfx-guia-foco') || 'null'); } catch (e) { /* nada */ }
    if (!p) return;
    const fin = () => { clearInterval(enfoque); try { sessionStorage.removeItem('cfx-guia-foco'); } catch (e) { /* nada */ } };
    if (!(p.hasta > Date.now())) return fin();
    clearInterval(enfoque); const t0 = Date.now();
    enfoque = setInterval(() => {
      if (Date.now() - t0 < 500) return;  // deja que la app termine de abrir su pantalla u hoja
      const el = buscarCampo(p);
      if (el) { fin(); marcarCampo(el, p); }
      else if (Date.now() - t0 > 9000) { fin(); const t = p.como || COMO[p.k] || p.d; if (t) aviso('💡 ' + t); }
    }, 250);
  }
  function marcarCampo(el, p) {
    document.querySelectorAll('.cfx-guia-tip').forEach((x) => x.remove());
    document.querySelectorAll('.cfx-guia-foco').forEach((x) => x.classList.remove('cfx-guia-foco'));
    const foco = seVe(el) ? el : (el.id && document.querySelector('label[for="' + CSS.escape(el.id) + '"]')) || el.closest('label') || el.parentElement;
    foco.classList.add('cfx-guia-foco');
    const tip = document.createElement('div'); tip.className = 'cfx-guia-tip'; tip.setAttribute('role', 'note'); tip.style.setProperty('--cfx-g', color());
    tip.innerHTML = '<b>💡 Cómo se hace</b><p></p><small></small><button type="button">Entendido</button>';
    tip.querySelector('p').textContent = p.como || COMO[p.k] || p.d || 'Completa lo marcado y toca Guardar.';
    tip.querySelector('small').textContent = '🚀 ¡Vas muy bien! Cada paso te acerca a tu próxima venta.';
    const quitar = () => { tip.remove(); foco.classList.remove('cfx-guia-foco'); };
    tip.querySelector('button').onclick = quitar;
    (foco.closest('.row, .btns, .impBtns') || foco).after(tip);
    el.addEventListener('change', () => { const s = tip.querySelector('small'); if (s) s.textContent = '✅ ¡Bien! Ahora toca Guardar.'; foco.classList.remove('cfx-guia-foco'); }, { once: true });
    setTimeout(() => foco.scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth', block: 'center' }), 60);
  }
  function guia() {
    const L = estado.items.map(paso), ok = L.filter((x) => x.ok).length;
    const caja = dialogo('<h2>🧭 Guía para partir</h2><p>' + (ok === L.length ? '¡Todo listo! Tu negocio está configurado.' : 'Te faltan ' + (L.length - ok) + ' de ' + L.length + ' pasos. Cada uno se marca solo cuando lo haces.') + '</p>' +
      '<div class="ca-barra"><div style="width:' + Math.round(ok * 100 / Math.max(1, L.length)) + '%"></div></div><div class="ca-cuerpo">' +
      L.map((x, i) => '<div class="ca-it' + (x.ok ? ' ok' : '') + '"><span>' + (x.ok ? '✅' : '⬜') + '</span><div><b>' + esc(x.t) + '</b>' + (x.d && !x.ok ? '<p>' + esc(x.d) + '</p>' : '') + '</div>' +
        (!x.ok && x.ir ? '<button type="button" class="ca-si" data-i="' + i + '">Hacerlo</button>' : '') + '</div>').join('') +
      '</div><div class="ca-pie"><button type="button" data-cerrar>' + (ok === L.length ? 'Cerrar' : 'Después') + '</button></div>');
    caja.onclick = (ev) => { const b = ev.target.closest('[data-i]'); if (b) ir(L[+b.dataset.i]); };
  }

  // G43 · Tarjeta "🚀 Termina de armar tu negocio" en el inicio (Resumen), después de lo principal: no es una ventana encima.
  //   · Sale 1 vez por inicio de sesión: ✕ la esconde hasta cerrar sesión y volver a entrar (recargar la página no la vuelve a sacar).
  //   · "No mostrar más" → nunca más para esa cuenta en ese equipo (la guía sigue en el menú → 🧭 Guía para partir).
  //   · Lugar: [data-cfx-guia] si la app lo marca; si no, la primera pantalla de la sesión, después de sus 2 primeros bloques.
  //   · La app con tarjeta propia la marca [data-cfx-guia-propia] y usa CFX_AYUDA.guiaEstado() / guiaOcultar(nunca) / ir(paso).
  function sesion() {
    try {
      for (const k of Object.keys(localStorage)) {
        const v = localStorage.getItem(k) || ''; if (v.indexOf('access_token') < 0) continue;
        const o = JSON.parse(v), t = (o && (o.access_token || (o.currentSession || {}).access_token)) || '', pl = t.split('.')[1]; if (!pl) continue;
        const j = JSON.parse(atob(pl.replace(/-/g, '+').replace(/_/g, '/')));
        if (j.sub) return { sid: String(j.session_id || ''), sub: String(j.sub) };
      }
    } catch (e) { /* sin sesión guardada */ }
    return { sid: '', sub: '' };
  }
  const ssGuia = (k, v) => { try { if (v === undefined) return sessionStorage.getItem(k) || ''; sessionStorage.setItem(k, v); } catch (e) { /* nada */ } return ''; };
  const lsGuia = (k, v) => { try { if (v === undefined) return localStorage.getItem(k) || ''; localStorage.setItem(k, v); } catch (e) { /* nada */ } return ''; };
  function guiaEstado() {
    const s = sesion();
    if (lsGuia('cfx:guia:nunca:' + s.sub)) return 'nunca';
    if (s.sid ? lsGuia('cfx:guia:cerrada') === s.sid : ssGuia('cfx:guia:cerrada')) return 'cerrada';
    return 'ver';
  }
  function guiaOcultar(nunca) {
    const s = sesion();
    if (nunca) lsGuia('cfx:guia:nunca:' + s.sub, '1');
    if (s.sid) lsGuia('cfx:guia:cerrada', s.sid);
    ssGuia('cfx:guia:cerrada', '1');
    document.querySelectorAll('.cfx-gt').forEach((x) => x.remove());
  }
  function lugarGuia() {
    const a = [...document.querySelectorAll('[data-cfx-guia]')].find(seVe); if (a) return { el: a, dentro: true };
    if (document.querySelector('[data-cfx-guia-propia]')) return null;
    if (location.hash.length > 1 || (ssGuia('cfx-inicio') && ssGuia('cfx-inicio') !== location.pathname + location.search)) return null;  // solo en el inicio
    const L = [...document.querySelectorAll('main .view.on, main .view.activa, main .vista.on, main section.on, main > section, main, #app, .app')]
      .filter((e) => seVe(e) && !e.closest('dialog, .cfx-hoja-m, header, nav'));
    const z = L.find((e) => !L.some((o) => o !== e && e.contains(o))); if (!z) return null;
    const h = [...z.children].filter((c) => seVe(c) && !c.matches('.cfx-av-tarj, .cfx-gt, script, style'));
    return h.length ? { el: h[Math.min(1, h.length - 1)], dentro: false } : { el: z, dentro: true };
  }
  function tarjetaGuia() {
    const viejas = [...document.querySelectorAll('.cfx-gt')], P = estado.items.filter((x) => !x.ok).map(paso);
    if (CFG.admin || window.CFX_SIN_HOLA || !P.length || guiaEstado() !== 'ver') { viejas.forEach((x) => x.remove()); return; }
    let c = viejas.find((x) => x.isConnected);
    if (!c) {
      const l = lugarGuia(); if (!l) return;
      c = document.createElement('section'); c.className = 'cfx-gt'; c.setAttribute('aria-label', 'Termina de armar tu negocio');
      if (l.dentro) l.el.prepend(c); else l.el.after(c);
    }
    const L = estado.items, ok = L.length - P.length, pct = Math.round(ok * 100 / Math.max(1, L.length));
    const msg = !ok ? '¡Bienvenido! En pocos minutos dejas tu negocio listo para vender.' : pct >= 70 ? '¡Ya casi! Te queda muy poco para vender.' : '¡Vas muy bien! Cada paso te acerca a tu primera venta.';
    c.style.setProperty('--cfx-g', color());
    c.innerHTML = '<div class="cfx-gt-c"><b>🚀 Termina de armar tu negocio</b><button type="button" class="cfx-gt-x" data-x aria-label="Ocultar hasta tu próximo inicio de sesión">✕</button></div>' +
      '<small>' + esc(msg) + '</small><div class="cfx-gt-b"><i style="width:' + pct + '%"></i></div><small class="cfx-gt-n">' + ok + ' de ' + L.length + ' listos</small>' +
      P.slice(0, 3).map((x, i) => '<button type="button" class="cfx-gt-p" data-p="' + i + '"><span aria-hidden="true">⬜</span><span class="cfx-gt-t">' + esc(x.t) + '</span><span class="cfx-gt-h">Hacerlo ›</span></button>').join('') +
      '<div class="cfx-gt-pie">' + (P.length > 3 ? '<button type="button" data-todo>Ver los ' + P.length + ' pasos</button>' : '') + '<button type="button" data-nunca>No mostrar más</button></div>';
    c.onclick = (ev) => {
      const b = ev.target.closest('button'); if (!b) return;
      if (b.hasAttribute('data-x')) return guiaOcultar(false);
      if (b.hasAttribute('data-nunca')) { guiaOcultar(true); return aviso('Listo. La guía sigue en tu menú → 🧭 Guía para partir.'); }
      if (b.hasAttribute('data-todo')) return guia();
      const x = P[+b.dataset.p]; if (x) { if (x.ir) ir(x); else guia(); }
    };
  }
  addEventListener('hashchange', () => { document.querySelectorAll('.cfx-gt').forEach((x) => { if (!x.closest('[data-cfx-guia]')) x.remove(); }); if (estado.items.length) setTimeout(tarjetaGuia, 300); });
  const alAbrir = () => setTimeout(enfocar, 300);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', alAbrir); else alAbrir();

  // ---------- Chat ----------
  async function chat(o) {
    const rpc = (o && o.rpc) || R; if (!rpc) return;
    let vigia = null;
    const caja = dialogo('<h2>💬 Soporte</h2><p style="margin:0 0 4px">Escríbenos lo que necesites. Te avisamos cuando respondamos.</p><div class="ca-cuerpo"><div class="ca-msjs"><p>Cargando…</p></div></div>' +
      '<div class="ca-escribir"><textarea maxlength="1000" rows="1" placeholder="Escribe tu mensaje…"></textarea><button type="button" class="ca-si" data-enviar>Enviar</button></div>' +
      '<p class="ca-err" style="color:#dc2626;margin:4px 0 0;min-height:1em"></p><div class="ca-pie"><button type="button" data-cerrar>Cerrar</button></div>', () => clearInterval(vigia));
    const lista = caja.querySelector('.ca-msjs'), cuerpo = caja.querySelector('.ca-cuerpo'), ta = caja.querySelector('textarea'), err = caja.querySelector('.ca-err');
    async function cargar() {
      try {
        const m = await rpc('cfx_chat_mio');
        lista.innerHTML = m.length ? m.map((x) => '<div class="ca-m ' + (x.de === 'persona' ? 'yo' : 'el') + '">' + esc(x.texto) + '<small>' + new Date(x.creado).toLocaleString('es-CL', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }) + '</small></div>').join('')
          : '<p>Aún no hay mensajes. ¡Cuéntanos en qué te ayudamos!</p>';
        cuerpo.scrollTop = cuerpo.scrollHeight;
        if (estado.sin_leer) { estado.sin_leer = 0; pintarBoya(); }
      } catch (x) { lista.innerHTML = '<p>' + esc(x.message || x) + '</p>'; }
    }
    caja.querySelector('[data-enviar]').onclick = async (ev) => {
      const t = ta.value.trim(); if (!t) return;
      ev.target.disabled = true; err.textContent = '';
      try { await rpc('cfx_chat_enviar', { p_texto: t }); ta.value = ''; await cargar(); } catch (x) { err.textContent = (x && x.message) || String(x); }
      ev.target.disabled = false;
    };
    await cargar();
    vigia = setInterval(() => { if (!document.hidden) cargar(); }, 10000);
    ta.focus();
  }

  // ---------- G55 🐞 Reportar una falla (con premio) ----------
  // Qué pasó (texto o 🎤, el micrófono sale solo en el campo) + foto opcional. Se adjunta solo: app, versión, pantallas recién vistas,
  // celular y los últimos errores de esta sesión (CFX_CARGA.ultimos). Llega al Centro de Mando → Mensajes → 🐞 Fallas.
  const pasos = [];
  const anotarPaso = () => { const h = (location.pathname + location.hash.split('?')[0]).slice(0, 80); if (pasos[pasos.length - 1] !== h) { pasos.push(h); if (pasos.length > 6) pasos.shift(); } };
  anotarPaso(); addEventListener('hashchange', anotarPaso);
  function version() {
    try { for (const k of Object.keys(window)) if (/_CONFIG$/.test(k) && window[k] && window[k].VERSION) return String(window[k].VERSION); } catch (e) { /* nada */ }
    return String(window.APP_VERSION || (window.Core && (window.Core.version || window.Core.APP_VERSION)) || (window.LC && window.LC.VERSION) || '');  // G154: LC = Billetera
  }
  const ESTADO_FALLA = { nuevo: '⏳ Recibido', revisando: '🔎 Revisando', real: '✅ Era real', no: '💬 Respondido' };
  async function falla() {
    if (!R) return;
    let foto = null;
    const caja = dialogo('<h2>🐞 Reportar una falla</h2><div class="ca-cuerpo">' +
      '<p data-premio style="margin:0 0 8px;padding:10px 12px;border-radius:12px;background:color-mix(in srgb,var(--ca-color) 12%,transparent)">🙌 Cuéntanos qué falló y lo arreglamos.</p>' +
      '<label style="display:block;font-weight:700;margin:4px 0">¿Qué pasó?<textarea data-t maxlength="1500" rows="4" style="display:block;width:100%;box-sizing:border-box;min-height:110px;margin-top:4px" placeholder="Ej.: toqué Guardar y no pasó nada"></textarea></label>' +
      '<input type="file" accept="image/*" data-file hidden><div data-fv></div><button type="button" data-foto style="width:100%;margin:6px 0">📷 Agregar foto o captura</button>' +
      '<p style="margin:2px 0 8px"><small>Se envía sola la versión, la pantalla y tu celular, para encontrar la falla rápido.</small></p>' +
      '<p class="ca-err" style="color:#dc2626;margin:4px 0 0;min-height:1em"></p><div data-mias></div></div>' +
      '<div class="ca-pie"><button type="button" data-cerrar>Cerrar</button><button type="button" class="ca-si" data-enviar>Enviar reporte</button></div>');
    const ta = caja.querySelector('[data-t]'), err = caja.querySelector('.ca-err'), fi = caja.querySelector('[data-file]'), fv = caja.querySelector('[data-fv]');
    const pintarFoto = () => { fv.innerHTML = foto ? '<div style="position:relative;display:inline-block;margin:4px 0"><img src="' + esc(foto) + '" alt="Foto adjunta" style="max-height:120px;max-width:100%;border-radius:10px;display:block">' +
      '<button type="button" data-quitar aria-label="Quitar foto" style="position:absolute;top:4px;right:4px;min-height:32px;width:32px;padding:0;border-radius:50%">✕</button></div>' : '';
      caja.querySelector('[data-foto]').hidden = !!foto; };
    caja.querySelector('[data-foto]').onclick = () => fi.click();
    fv.onclick = (ev) => { if (ev.target.closest('[data-quitar]')) { foto = null; fi.value = ''; pintarFoto(); } };
    fi.onchange = async () => {
      const f = fi.files && fi.files[0]; if (!f) return; err.textContent = '';
      try { foto = window.CFX_ACHICAR ? await CFX_ACHICAR(f, 'comprobante') : await new Promise((ok, mal) => { if (f.size > 280000) return mal(new Error('La foto es muy pesada')); const r = new FileReader(); r.onload = () => ok(r.result); r.onerror = mal; r.readAsDataURL(f); }); }
      catch (x) { foto = null; err.textContent = (x && x.message) || 'No se pudo leer la foto'; }
      pintarFoto();
    };
    async function mias() {
      try {
        const m = await R('cfx_fallas_mias');
        const zp = caja.querySelector('[data-premio]'); if (m && m.premio && zp) zp.textContent = '🎁 Si es una falla real, te regalamos 15 días Premium.';
        const L = (m && m.lista) || [];
        caja.querySelector('[data-mias]').innerHTML = L.length ? '<h3 style="margin:10px 0 4px;font-size:15px">Tus reportes</h3>' + L.map((x) => '<p style="margin:4px 0"><small><b>' + esc(ESTADO_FALLA[x.estado] || x.estado) +
          (x.dias ? ' · 🎁 +' + x.dias + ' días' : '') + '</b> · ' + esc(x.texto) + '</small></p>').join('') : '';
      } catch (x) { /* base sin actualizar: igual se puede escribir (al enviar dirá qué falta) */ }
    }
    caja.querySelector('[data-enviar]').onclick = async (ev) => {
      const t = ta.value.trim(); err.textContent = '';
      if (t.length < 5) { err.textContent = 'Cuéntanos qué pasó (mínimo 5 letras)'; ta.focus(); return; }
      const ua = navigator.userAgent, datos = { app: APP, version: version(), pantalla: pasos[pasos.length - 1] || '', recorrido: pasos.slice(), titulo: document.title.slice(0, 80),
        celular: ((ua.match(/(Android [\d.]+|iPhone OS [\d_]+|iPad|Windows NT [\d.]+|Mac OS X [\d_]+|Linux)/) || [''])[0] + ' · ' + ((ua.match(/(SamsungBrowser|Edg|Firefox|Chrome|Version)\/[\d]+/) || [''])[0])).replace('Version/', 'Safari/'),
        tamano: innerWidth + '×' + innerHeight, oscuro: matchMedia('(prefers-color-scheme: dark)').matches, instalada: matchMedia('(display-mode: standalone)').matches,
        errores: (window.CFX_CARGA && CFX_CARGA.ultimos) ? CFX_CARGA.ultimos() : [] };
      ev.target.disabled = true;
      try {
        await R('cfx_falla_enviar', { p_texto: t, p_foto: foto, p_datos: datos });
        caja.querySelector('.ca-cuerpo').innerHTML = '<p style="font-size:40px;text-align:center;margin:10px 0">✅</p><h3 style="text-align:center;margin:0 0 6px">¡Gracias por avisarnos!</h3>' +
          '<p style="text-align:center;margin:0">Lo revisamos y te llega un aviso con la respuesta.</p><div data-mias></div>';
        ev.target.remove(); mias();
      } catch (x) { err.textContent = /Could not find|does not exist|PGRST202/i.test((x && x.message) || '') ? 'Esta opción llega con la próxima actualización de la app (máx. 10 minutos).' : (x && x.message) || String(x); ev.target.disabled = false; }
    };
    mias();
    ta.focus();
  }

  // ---------- Términos y condiciones ----------
  function detectar() {
    if (APP) return APP;
    const w = window, t = document.title || '';
    if (w.LC) return 'billetera';
    if (w.Api && w.U) return 'estaciona';
    if (/BiciTaller/i.test(t)) return 'taller';
    if (/Barber|Reservaki/i.test(t)) return 'barberia';  // 3.92: la app de reservas se llama Reservaki
    if (/Despega|Órbita|Orbita/i.test(t)) return 'orbita';
    if (/Mando/i.test(t)) return 'mando';
    return '';
  }
  const NOMBRE = { billetera: 'Libreta de Cobros', orbita: 'Despega Pyme', barberia: 'Reservaki', taller: 'BiciTaller', estaciona: 'Estaciona', mando: 'Centro de Mando' };
  // Spa-rubro: la app puede pasar su nombre visible (tienda del dominio propio, «Spa», Reservaki…) en CFX_AYUDA_PEND.nombre.
  let NOMBRE_APP = '';
  const nombreDe = (a) => (NOMBRE_APP && (!APP || a === APP) ? NOMBRE_APP : NOMBRE[a]);
  // Lo propio de cada tipo de negocio (va como sección 5).
  const PROPIO = {
    barberia: ['Reservas y abono previo',
      'Las horas se reservan en la app. Cada barbería puede pedir un abono previo para confirmar la hora; el monto y su política de cancelación se muestran antes de pagar. ' +
      'Si cancelas con la anticipación que indica la barbería, el abono se te devuelve o se abona a tu próxima hora. Si no llegas sin avisar, la barbería puede quedarse con el abono como compensación. ' +
      'El abono se descuenta del precio final del servicio. Los precios los fija cada barbería y deben incluir IVA cuando corresponda.'],
    taller: ['Reservas, abono previo y reparaciones',
      'Reservas tu hora en la app y el taller puede pedir un abono previo para confirmarla (el monto y la política de cancelación se muestran antes de pagar); el abono se descuenta del total. ' +
      'Antes de reparar, el taller te informa el presupuesto y no puede cobrar trabajos que no aprobaste. Las reparaciones tienen la garantía legal de 3 meses desde la entrega (art. 41 de la Ley 19.496). ' +
      'Si no retiras tu bicicleta dentro del plazo informado por el taller, este puede cobrar bodegaje según lo publicado.'],
    orbita: ['Compras en tiendas: pago, despacho, retracto y garantía',
      'Cada tienda publica sus productos y precios (con IVA incluido cuando corresponda). El pedido se paga completo antes del despacho; el costo de despacho depende de tu comuna y se muestra antes de pagar. ' +
      'En compras a distancia tienes derecho a retracto dentro de 10 días desde que recibes el producto, salvo que la tienda lo haya excluido de forma visible antes de la compra (art. 3 bis de la Ley 19.496). ' +
      'Los productos tienen garantía legal de 6 meses por fallas (cambio, reparación o devolución del dinero, a tu elección). La tienda entrega la boleta o factura.'],
    billetera: ['Fiado, cuotas y cobranza',
      'La Libreta registra ventas al fiado, cuotas y abonos entre un negocio y sus clientes; no es un banco ni presta dinero. Los intereses, si se pactan, no pueden superar el máximo convencional (Ley 18.010). ' +
      'Los recordatorios de cobro deben respetar la ley: sin amenazas, sin avisar a terceros (familia, trabajo), en días hábiles y horario razonable, y sin cobrar gastos de cobranza no permitidos (art. 37 de la Ley 19.496). ' +
      'El cliente puede ver su saldo y pedir corrección de cualquier error.'],
    estaciona: ['Arriendo de estacionamientos entre personas',
      'Estaciona conecta a quienes publican un estacionamiento con quienes lo arriendan. El precio, las reglas del lugar y la forma de pago las define quien publica, y se muestran antes de arrendar. ' +
      'Quien publica declara tener derecho a arrendar ese espacio (dueño o autorizado por la comunidad). Quien arrienda usa el espacio según lo acordado y responde por los daños que cause. ' +
      'Estaciona no custodia vehículos ni responde por robos o daños dentro del estacionamiento. Pedimos verificar identidad para dar más seguridad.'],
    mando: ['Uso personal',
      'El Centro de Mando organiza tus tareas, metas, ideas y descanso. Lo que anotas es privado y solo tú lo ves.']
  };
  // ---------- Legal (Ley 19.496 del consumidor y Ley 19.628 modificada por la Ley 21.719, vigente desde el 1-dic-2026) ----------
  // CFX_LEGAL.version sube cada vez que cambian los términos o la privacidad: al entrar, quien no aceptó la versión nueva la ve y la acepta
  // (cfx_legal_aceptar guarda quién, qué versión y cuándo). El admin no la ve. Si la base aún no tiene cfx_legal_*, no se pide nada.
  const LEGAL = { version: 3, desde: '5 de diciembre de 2026',  // v3 (G190): IVA incluido, renovación automática y cómo quitarla, datos de la empresa
    ley: 'Ley 19.628 sobre protección de datos personales, modificada por la Ley 21.719' };
  // Lo propio de cada app en la privacidad: [quién responde por los datos de los clientes, datos especiales].
  const PRIV = {
    orbita: 'Cada tienda es responsable de los datos de sus clientes (pedidos, despacho, contacto) y CodeFix los trata por encargo de ella, solo para que la tienda funcione.',
    barberia: 'Cada barbería es responsable de los datos de sus clientes (reservas, contacto, historial) y CodeFix los trata por encargo de ella, solo para que la agenda funcione.',
    taller: 'Cada taller es responsable de los datos de sus clientes (reservas, bicicletas, presupuestos) y CodeFix los trata por encargo de él, solo para que el taller funcione. ' +
      'Rastreo de bici robada: solo si el dueño reporta su bici como robada, quien escanea el QR del cuadro puede compartir su ubicación, y solo si toca el botón y su teléfono lo permite (nunca sin su permiso). Al compartirla se le envía al dueño de esa bici y a su taller, solo para recuperarla; no se guarda su nombre ni su teléfono, y la ubicación se borra a los 30 días.',
    billetera: 'Cada negocio es responsable de los datos de sus clientes (saldos, abonos, contacto) y CodeFix los trata por encargo de él. El cliente puede pedir al negocio, o a nosotros, corregir un saldo mal anotado.',
    estaciona: 'Para verificar identidad pedimos foto de la cédula y una selfie: son datos sensibles (biométricos) y solo se usan con tu consentimiento expreso, para esa revisión, y se borran apenas se revisan. Tu RUT, documento, correo y teléfono nunca se muestran a otros usuarios; la dirección exacta solo la ve quien tiene un arriendo aceptado.',
    mando: 'Lo que anotas (tareas, metas, ideas, diario) es privado: solo tú lo ves. No lo usamos para nada más que mostrártelo.',
    contenido: 'Las ideas, guiones y datos de tus empresas son tuyos: solo los ves tú y quienes invites.'
  };
  // G190 🏢 Quién presta el servicio: nucleo/empresa.js (razón social, RUT, domicilio, correo). Vacío = "CodeFix (Chile)" como antes.
  const EMP = () => window.CFX_EMPRESA || { lista: () => false, texto: () => 'CodeFix (Chile)', correo: '' };
  const contacto = () => 'el chat de soporte de la app' + (EMP().correo ? ' o el correo ' + EMP().correo : '');
  function textoTerminos(a) {
    const n = nombreDe(a) || 'esta app', p = PROPIO[a];
    return [
      ['1. Quiénes somos', n + ' es una aplicación de ' + EMP().texto() + '. Puedes escribirnos por ' + contacto() + '. Estos términos siguen la Ley 19.496 sobre Protección de los Derechos de los Consumidores y la ' + LEGAL.ley + '.'],
      ['2. Tu cuenta', 'Para crear una cuenta de negocio debes ser mayor de 18 años y dar datos verdaderos. Cuida tu contraseña: lo que se haga con tu cuenta es tu responsabilidad. Puedes borrar tu cuenta cuando quieras desde la app o pidiéndolo por el chat.'],
      ['3. Planes y pagos', 'Hay una versión gratis y una Premium (mensual, por varios meses o anual), con precios en pesos chilenos publicados en la app, con IVA incluido. ' +
        'Por transferencia pagas el precio exacto. Con link de pago o tarjeta se suma un cargo por pago online que se muestra en una línea aparte antes de pagar. ' +
        'El Premium se activa al validar tu comprobante (normalmente en 5 a 10 minutos en horario hábil) y dura los días comprados (30 por mes, 365 por año). Nada se renueva solo, salvo que tú elijas la renovación automática con Mercado Pago al pagar: en ese caso se cobra el mismo monto cada mes (o cada año) y te avisamos de cada cobro. ' +
        'Puedes quitarla cuando quieras, en el mismo lugar donde pagas (Mi plan), con un toque; lo ya pagado sigue activo hasta que venza. ' +
        (EMP().lista() ? 'Por cada pago a ' + EMP().razon + ' emitimos boleta electrónica. ' : '') +
        'Si eres un negocio nuevo, el primer pago activa tu cuenta; al terminar ese período sigues en la versión gratis si no renuevas.'],
      ['4. Retracto y devoluciones', 'Puedes retractarte dentro de 10 días desde tu pago si aún no usaste las funciones Premium, y te devolvemos el monto por transferencia. ' +
        'Si el servicio falla por causa nuestra y no lo solucionamos, te devolvemos la parte proporcional de los días no usados.'],
      p ? ['5. ' + p[0], p[1]] : null,
      [(p ? '6' : '5') + '. Responsabilidad de cada negocio', 'Cada negocio que usa la app es el proveedor frente a sus propios clientes: fija sus precios, cobra con sus propios medios de pago (los abonos y pagos de sus clientes le llegan directo a él, no a CodeFix), entrega boleta y responde por sus productos y servicios según la ley. CodeFix entrega la herramienta.'],
      [(p ? '7' : '6') + '. Tus datos', 'Tratamos tus datos según la Política de privacidad de esta app (está en el mismo menú): para qué los usamos, con quién se comparten, cuánto tiempo se guardan y cómo ejercer tus derechos de acceso, rectificación, supresión, oposición, portabilidad y bloqueo. No vendemos tus datos.'],
      [(p ? '8' : '7') + '. Buen uso', 'No está permitido publicar contenido falso, ilegal u ofensivo, suplantar a otras personas ni usar la app para estafas. Podemos suspender cuentas que lo hagan, avisándote el motivo.'],
      [(p ? '9' : '8') + '. Disponibilidad', 'Trabajamos para que la app esté siempre disponible y respaldamos la información, pero pueden ocurrir cortes por mantención o fallas de terceros (internet, servidores). Te recomendamos descargar tus respaldos.'],
      [(p ? '10' : '9') + '. Cambios', 'Si cambiamos estos términos, la privacidad o los precios, te avisamos en la app con al menos 15 días de anticipación y te pedimos aceptar la versión nueva. Los días Premium que ya pagaste se respetan.'],
      [(p ? '11' : '10') + '. Reclamos', 'Escríbenos primero por el chat: respondemos lo antes posible. Siempre puedes acudir al SERNAC (sernac.cl), a la Agencia de Protección de Datos Personales (en temas de datos) o al Juzgado de Policía Local de tu comuna. Se aplica la ley chilena.']
    ].filter(Boolean);
  }
  function textoPrivacidad(a) {
    const n = nombreDe(a) || 'esta app', propio = PRIV[a];
    return [
      ['1. Quién es el responsable', EMP().texto() + ' es responsable de los datos de tu cuenta en ' + n + '. Contacto para todo lo de datos personales: ' + contacto() + '. Esta política sigue la ' + LEGAL.ley + '.'],
      ['2. Qué datos usamos', 'Los de tu cuenta (nombre, correo, teléfono, foto si la subes), lo que haces en la app (reservas, pedidos, pagos, mensajes, avisos), los comprobantes de pago que subes y datos técnicos mínimos (tipo de dispositivo y suscripción a notificaciones). Si un negocio lo pide para cobrar o facturar, también tu RUT.'],
      ['3. Para qué y con qué base legal', 'Para darte el servicio que pediste (ejecución del contrato): cuenta, reservas o pedidos, pagos, avisos y soporte. Para cumplir la ley (por ejemplo, obligaciones tributarias o de consumidor). ' +
        'Por interés legítimo, para la seguridad de la app y evitar fraudes (verificación humana, límites de intentos). Con tu consentimiento, que puedes retirar cuando quieras: publicidad, ofertas y lo que la app te pida aparte.'],
      propio ? ['4. Lo propio de ' + n, propio] : null,
      [(propio ? '5' : '4') + '. Con quién se comparten', 'Con el negocio con el que reservas o compras (solo lo necesario para atenderte). Con proveedores que nos ayudan a operar y tratan los datos por encargo nuestro: Supabase (base de datos), Cloudflare (publicación y seguridad) y el servicio de notificaciones de tu teléfono. ' +
        'Algunos de estos servidores están fuera de Chile; usamos proveedores con medidas de seguridad y contratos que protegen tus datos. No vendemos ni arrendamos tus datos, y no los compartimos con fines publicitarios de terceros.'],
      [(propio ? '6' : '5') + '. Cuánto tiempo se guardan', 'Mientras tengas la cuenta. Avisos y mensajes entre usuarios: 30 días. Chat de soporte: hasta 1 año. Comprobantes y fotos de identidad: se borran apenas se revisan. ' +
        'Lo que la ley exige guardar (por ejemplo, registros de pagos) se guarda el plazo legal y luego se borra. Las fotos que solo ves tú quedan en tu teléfono.'],
      [(propio ? '7' : '6') + '. Tus derechos', 'Puedes pedir acceso a tus datos, rectificarlos, suprimirlos, oponerte a su uso, pedir una copia para llevarla a otro servicio (portabilidad) y el bloqueo temporal mientras revisamos una solicitud. ' +
        'También a no quedar sujeto a decisiones tomadas solo de forma automática. Pídelo en Más → ⚙️ Ajustes → Mis datos y privacidad (ahí también descargas tu copia al instante) o por el chat de soporte: respondemos dentro de 30 días corridos (prorrogables una vez por otros 30, avisándote). Es gratis. Si eres cliente de un negocio, también puedes pedírselo a él.'],
      [(propio ? '8' : '7') + '. Seguridad', 'Los datos viajan cifrados, cada cuenta solo ve lo suyo (reglas de acceso en la base de datos) y respaldamos la información. Si ocurre una vulneración que pueda afectarte, la informamos a la Agencia de Protección de Datos Personales y te avisamos sin demora.'],
      [(propio ? '9' : '8') + '. Menores de edad', 'Las cuentas de negocio son para mayores de 18 años. Los datos de menores de 14 años solo se tratan con autorización de su madre, padre o representante legal.'],
      [(propio ? '10' : '9') + '. Almacenamiento en tu teléfono', 'La app guarda en tu teléfono solo lo necesario para funcionar (sesión, preferencias, fotos propias y la app para usarla sin internet). No usamos cookies de publicidad ni rastreadores de terceros.'],
      [(propio ? '11' : '10') + '. Cambios y reclamos', 'Si cambiamos esta política te avisamos en la app y te pedimos aceptarla de nuevo. Si no quedas conforme con nuestra respuesta, puedes reclamar ante la Agencia de Protección de Datos Personales.']
    ].filter(Boolean);
  }
  const secciones = (S) => S.map((x) => '<h3>' + esc(x[0]) + '</h3><p>' + esc(x[1]) + '</p>').join('');
  const vigencia = (n) => esc(n) + ' · versión ' + LEGAL.version + ' · vigente desde el ' + LEGAL.desde;
  function terminos(app) {
    const a = app || detectar();
    const caja = dialogo('<h2>📄 Términos y condiciones</h2><p style="margin:0">' + vigencia(nombreDe(a) || 'esta app') + '</p><div class="ca-cuerpo">' + secciones(textoTerminos(a)) +
      '</div><div class="ca-pie"><button type="button" data-priv>🔒 Privacidad</button><button type="button" data-cerrar>Entendido</button></div>');
    caja.querySelector('[data-priv]').onclick = () => privacidad(a);
  }
  function privacidad(app) {
    const a = app || detectar();
    const caja = dialogo('<h2>🔒 Política de privacidad</h2><p style="margin:0">' + vigencia(nombreDe(a) || 'esta app') + '</p><div class="ca-cuerpo">' + secciones(textoPrivacidad(a)) +
      '</div><div class="ca-pie"><button type="button" data-term>📄 Términos</button><button type="button" data-cerrar>Entendido</button></div>');
    caja.querySelector('[data-term]').onclick = () => terminos(a);
  }

  // ---------- Mis datos y privacidad (A2 consentimientos + A3 derechos del titular; sql/legal.sql) ----------
  // Consentimientos aparte de los términos (ofertas de CodeFix y de los negocios), copia de los datos al instante (acceso y portabilidad)
  // y solicitudes de rectificación, oposición, bloqueo y supresión con su plazo (30 días, +30 una vez). Todo queda registrado.
  const DER = { rectificacion: ['✏️', 'Corregir un dato', '¿Qué dato está mal y cuál es el correcto?'], oposicion: ['✋', 'Oponerme a un uso', '¿Qué uso de tus datos no quieres?'],
    bloqueo: ['⏸️', 'Bloquear mis datos', 'Mientras revisamos, tus datos no se usan para nada más que guardarlos. ¿Por qué? (opcional)'],
    supresion: ['🗑️', 'Borrar mi cuenta y mis datos', 'Se borra todo lo que la ley no obliga a guardar. ¿Algo que debamos saber? (opcional)'],
    acceso: ['📄', 'Acceso'], portabilidad: ['📥', 'Copia de mis datos'] };
  const ESTADO_D = { pendiente: 'En revisión', prorrogada: 'En revisión (prorrogada)', respondida: 'Respondida', rechazada: 'No acogida' };
  // Apps donde el negocio manda ofertas a sus clientes (respetan cfx_acepta(cuenta, 'negocios')). Al sumar otra, filtrar su envío igual.
  const CON_NEGOCIOS = ['barberia'];
  const fechaC = (x) => x ? new Date(x).toLocaleDateString('es-CL', { day: 'numeric', month: 'short', year: 'numeric' }) : '';
  async function misDatos() {
    const a = detectar(), caja = dialogo('<h2>🗂️ Mis datos y privacidad</h2><div class="ca-cuerpo" data-md><p>Cargando…</p></div>' +
      '<div class="ca-pie"><button type="button" data-priv>🔒 Política</button><button type="button" data-cerrar>Cerrar</button></div>');
    caja.querySelector('[data-priv]').onclick = () => privacidad(a);
    const z = caja.querySelector('[data-md]');
    let c, L;
    try { [c, L] = await Promise.all([R('cfx_consent_estado'), R('cfx_derechos_mios')]); }
    catch (e) { z.innerHTML = '<p>Esta opción llega con la próxima actualización de la app (se actualiza sola en máx. 10 minutos). Mientras, pídelo por el chat de soporte.</p>'; return; }
    const sw = (k, t, d) => '<label class="cfx-md-sw" style="display:flex;gap:10px;align-items:flex-start;margin:8px 0"><input type="checkbox" data-c="' + k + '"' + (c[k] ? ' checked' : '') +
      ' style="width:22px;height:22px;flex:none;margin:0"><span><b>' + t + '</b><br><small>' + d + (c.cambiado && c.cambiado[k] ? ' · cambiado el ' + fechaC(c.cambiado[k]) : '') + '</small></span></label>';
    z.innerHTML = '<h3>Lo que aceptas</h3><p style="margin:0"><small>Aparte de los términos. Puedes cambiarlo cuando quieras y se respeta al tiro.</small></p>' +
      sw('ofertas', 'Ofertas y novedades de CodeFix', 'Avisos con promociones de la app.') +
      (CON_NEGOCIOS.includes(a) ? sw('negocios', 'Ofertas de los negocios', 'Promociones de los negocios donde eres cliente.') : '') +
      '<h3>Tus derechos</h3><button type="button" class="cfx-md-b" data-bajar style="width:100%;margin:4px 0">📥 Descargar mis datos</button>' +
      '<p style="margin:2px 0 8px"><small>Copia de todo lo de tu cuenta en un archivo (acceso y portabilidad). Es gratis y al instante.</small></p>' +
      Object.keys(DER).filter((k) => DER[k][2]).map((k) => '<button type="button" class="cfx-md-b" data-t="' + k + '" style="width:100%;margin:4px 0;text-align:left">' + DER[k][0] + ' ' + DER[k][1] + '</button>').join('') +
      '<div data-form hidden style="margin:8px 0"><p data-preg style="margin:0 0 6px"></p><textarea data-txt rows="3" maxlength="600" style="width:100%;box-sizing:border-box"></textarea>' +
      '<button type="button" class="ca-si" data-enviar style="width:100%;margin-top:6px;background:var(--ca-color);color:#fff">Enviar solicitud</button></div>' +
      '<p style="margin:6px 0"><small>Respondemos dentro de 30 días corridos (prorrogables una vez por otros 30, avisándote).</small></p>' +
      '<h3>Mis solicitudes</h3><div data-lista></div>';
    const lista = () => { z.querySelector('[data-lista]').innerHTML = L.length ? L.map((x) => '<div class="cfx-md-sol" style="padding:6px 0;border-top:1px solid rgba(127,127,127,.25)"><b>' + (DER[x.tipo] || ['', x.tipo])[0] + ' ' + esc((DER[x.tipo] || ['', x.tipo])[1]) + '</b> · ' + esc(ESTADO_D[x.estado] || x.estado) +
      '<br><small>' + fechaC(x.creado) + (/pendiente|prorrogada/.test(x.estado) ? ' · respondemos antes del ' + fechaC(x.vence) : '') + '</small>' + (x.respuesta ? '<br><small>' + esc(x.respuesta) + '</small>' : '') + '</div>').join('')
      : '<p style="margin:0"><small>No has hecho solicitudes.</small></p>'; };
    lista();
    let tipo = '';
    z.onchange = async (ev) => {
      const i = ev.target.closest('[data-c]'); if (!i) return;
      i.disabled = true;
      try { c = await R('cfx_consent_guardar', { p_tipo: i.dataset.c, p_si: i.checked }); aviso(i.checked ? '✓ Aceptado' : '✓ Ya no te llegan'); } catch (e) { i.checked = !i.checked; aviso((e && e.message) || 'No se pudo guardar.'); }
      i.disabled = false;
    };
    z.onclick = async (ev) => {
      const b = ev.target.closest('[data-bajar],[data-t],[data-enviar]'); if (!b) return;
      if (b.dataset.t) { tipo = b.dataset.t; const f = z.querySelector('[data-form]'); f.hidden = false; f.querySelector('[data-preg]').textContent = DER[tipo][0] + ' ' + DER[tipo][1] + ': ' + DER[tipo][2]; f.querySelector('[data-txt]').focus(); return; }
      b.disabled = true;
      try {
        if (b.hasAttribute('data-bajar')) {
          const d = await R('cfx_mis_datos');
          const u = URL.createObjectURL(new Blob([JSON.stringify(Object.assign({ app: nombreDe(a) || a }, d), null, 2)], { type: 'application/json' }));
          const l = document.createElement('a'); l.href = u; l.download = 'mis-datos-' + (a || 'app') + '-' + new Date().toISOString().slice(0, 10) + '.json'; document.body.appendChild(l); l.click(); l.remove();
          setTimeout(() => URL.revokeObjectURL(u), 5000); aviso('📥 Listo: se descargó tu copia');
        } else {
          await R('cfx_derecho_pedir', { p_tipo: tipo, p_detalle: z.querySelector('[data-txt]').value });
          z.querySelector('[data-form]').hidden = true; z.querySelector('[data-txt]').value = ''; aviso('✓ Solicitud enviada');
        }
        L = await R('cfx_derechos_mios'); lista();
      } catch (e) { aviso((e && e.message) || 'No se pudo. Revisa tu internet.'); }
      b.disabled = false;
    };
  }
  // Al entrar: si la cuenta no aceptó la versión vigente, se le muestra (no se puede cerrar sin aceptar o salir).
  const legalKey = () => 'cfx-legal-' + (CFG.id || CFG.email || '') + '-' + APP;
  async function legal() {
    if (!R || CFG.admin || window.CFX_SIN_HOLA) return;  // CFX_SIN_HOLA: pruebas (legal_ui.js la prueba con conHola)
    try { if (+localStorage.getItem(legalKey()) >= LEGAL.version) return; } catch (e) { /* nada */ }
    let v; try { v = await R('cfx_legal_estado'); } catch (e) { return; }  // base sin actualizar: no se pide nada
    v = +v || 0;
    if (v >= LEGAL.version) { try { localStorage.setItem(legalKey(), String(v)); } catch (e) { /* nada */ } return; }
    const a = detectar(), n = nombreDe(a) || 'la app';
    await new Promise((listo) => {
      const caja = dialogo('<h2>' + (v ? '📄 Actualizamos los términos' : '📄 Términos y privacidad') + '</h2>' +
        '<p style="margin:0 0 6px">' + (v ? 'Pusimos al día los Términos y la Política de privacidad de ' + esc(n) + ' con la nueva ley de datos personales (Ley 21.719). Léelos y acéptalos para seguir.'
          : 'Para usar ' + esc(n) + ' lee y acepta los Términos y la Política de privacidad (al día con la Ley 21.719 de datos personales).') + '</p>' +
        '<div class="ca-cuerpo"><details><summary><b>📄 Términos y condiciones</b></summary>' + secciones(textoTerminos(a)) + '</details>' +
        '<details><summary><b>🔒 Política de privacidad</b></summary>' + secciones(textoPrivacidad(a)) + '</details>' +
        '<p style="margin-top:10px"><small>' + vigencia(n) + '</small></p>' +
        '<label style="display:flex;gap:10px;align-items:flex-start;margin:12px 0 4px;font-size:14px"><input type="checkbox" data-ok style="width:22px;height:22px;flex:none;margin:0"> <span>Leí y acepto los Términos y la Política de privacidad.</span></label>' +
        '<p class="ca-err" style="color:var(--cfx-mal,#dc2626);margin:4px 0 0"></p></div>' +
        '<div class="ca-pie"><button type="button" data-salir>Salir</button><button type="button" data-acepto style="background:var(--ca-color);color:#fff">Aceptar</button></div>', listo, true);
      const err = caja.querySelector('.ca-err');
      caja.querySelector('[data-salir]').onclick = () => { cerrar(); salir(); };
      caja.querySelector('[data-acepto]').onclick = async (ev) => {
        if (!caja.querySelector('[data-ok]').checked) { err.textContent = 'Marca la casilla para aceptar.'; return; }
        ev.target.disabled = true; err.textContent = '';
        try { await R('cfx_legal_aceptar', { p_version: LEGAL.version }); } catch (e) { ev.target.disabled = false; err.textContent = 'No se pudo guardar. Revisa tu internet e intenta de nuevo.'; return; }
        try { localStorage.setItem(legalKey(), String(LEGAL.version)); } catch (e) { /* nada */ }
        cerrar();
      };
    });
  }

  // ---------- Inicio ----------
  async function revisar() {
    if (!R) return;
    contarAvisos();
    try { estado = await R('cfx_guia') || estado; } catch (e) { return; }
    estado.items = estado.items || [];
    pintarBoya();
    tarjetaGuia();  // G43: tarjeta en el Resumen (ya no una ventana cada 1 hora)
  }
  // CFX_AYUDA.iniciar({ rpc, app, admin, premium, id, hasta, beneficios, nombre, email, foto, cuenta, panel, quitar, salir })
  //   una sola llamada al tener la cuenta (también para el admin): cabecera común, ayuda y sensación Premium (CFX_PREMIUM, nunca al admin).
  //   cuenta / panel: dirección (#… o url) o función para "Mi cuenta" y "Panel de administración". Se puede volver a llamar (p. ej. al cambiar la foto).
  // ---------- Referidos: ?ref=CODIGO en el link queda guardado y se asocia al crear/entrar a la cuenta nueva ----------
  const PANEL_EN_CM = ['orbita', 'barberia', 'billetera', 'taller', 'estaciona'];  // G34/G35: apps con su panel en el CM (Cerebro no)
  const PERSONALES = ['mando', 'contenido'], SOCIOS_NUCLEO = ['billetera', 'orbita', 'estaciona'];
  try { const rf = new URLSearchParams(location.search).get('ref'); if (rf && /^[A-Za-z0-9]{4,12}$/.test(rf)) localStorage.setItem('cfx-ref', rf.toUpperCase()); } catch (e) { /* nada */ }
  async function refRegistrar() {
    let c = null; try { c = localStorage.getItem('cfx-ref'); } catch (e) { return; }
    if (!c || PERSONALES.includes(APP)) return;
    try { await R('cfx_ref_registrar', { p_codigo: c }); localStorage.removeItem('cfx-ref'); } catch (e) { /* base sin referidos todavía: se intenta otra vez */ }
  }
  // G187 · 🎁 QR del link de invitar: usa vendor/qrcode.js de la app (se carga solo al abrir Invita y gana). CFX_AYUDA.qr(texto) → <canvas>.
  let qrCarga = null;
  function qrLib() {
    if (window.qrcode) return Promise.resolve();
    const rutas = /\/js\/ayuda\.js/.test(yo || '') ? ['vendor/qrcode.js', 'shared/vendor/qrcode.js'] : ['shared/vendor/qrcode.js', 'vendor/qrcode.js'];
    const una = (r) => new Promise((ok, mal) => { const s = document.createElement('script'); s.src = RAIZ + r; s.onload = () => (window.qrcode ? ok() : mal(new Error('Sin QR'))); s.onerror = () => { s.remove(); mal(new Error('No se pudo cargar el QR')); }; document.head.appendChild(s); });
    return qrCarga || (qrCarga = una(rutas[0]).catch(() => una(rutas[1])).catch((e) => { qrCarga = null; throw e; }));
  }
  async function qrLienzo(texto) {
    await qrLib();
    const q = window.qrcode(0, 'M'); q.addData(String(texto)); q.make();
    const n = q.getModuleCount(), m = 4, k = 8, c = document.createElement('canvas');
    c.width = c.height = k * (n + 2 * m);
    const g = c.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, c.width, c.height); g.fillStyle = '#000';
    for (let r = 0; r < n; r++) for (let j = 0; j < n; j++) if (q.isDark(r, j)) g.fillRect((j + m) * k, (r + m) * k, k, k);
    c.setAttribute('role', 'img'); c.setAttribute('aria-label', 'Código QR de ' + texto);
    c.style.cssText = 'width:200px;height:200px;max-width:100%;border-radius:12px;background:#fff;display:block;margin:8px auto;image-rendering:pixelated';
    return c;
  }
  function qrGuardar(c, nombre) {
    c.toBlob(async (b) => {
      if (!b) return;
      const f = window.File ? new File([b], nombre, { type: 'image/png' }) : null;
      if (f && navigator.canShare && navigator.canShare({ files: [f] })) { try { await navigator.share({ files: [f] }); return; } catch (e) { if (e && e.name === 'AbortError') return; } }
      const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = nombre; document.body.appendChild(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 4000);
    }, 'image/png');
  }
  async function invitar() {
    const caja = dialogo('<h2>🎁 Invita y gana</h2><p>Comparte tu link: quien se registre con él queda asociado a tu cuenta y te ganas días de Premium.</p><div class="ca-cuerpo" id="caRef"><p>Cargando…</p></div>' +
      '<div class="ca-pie"><button type="button" data-cerrar>Cerrar</button></div>');
    try {
      const r = await R('cfx_ref_mio'); if (!r || !r.codigo) throw new Error('Tu cuenta no tiene código.');
      // G25: CFX_REF_RUTA (config de la app, ej. 'n/') = página donde el invitado SÍ puede crear su cuenta (la raíz solo deja ingresar).
      const link = RAIZ + (/^[a-z0-9/_-]*$/i.test(window.CFX_REF_RUTA || '') ? window.CFX_REF_RUTA || '' : '') + '?ref=' + r.codigo, z = caja.querySelector('#caRef');
      z.innerHTML = '<p style="text-align:center;margin:6px 0"><b style="font-size:24px;letter-spacing:.06em">' + esc(r.codigo) + '</b></p><div class="ca-qr" style="text-align:center"></div><p style="word-break:break-all;font-size:13px;opacity:.8;text-align:center">' + esc(link) + '</p>' +
        '<p>Invitaste a <b>' + r.invitados + '</b> persona' + (r.invitados === 1 ? '' : 's') + (r.pagaron ? ' · ' + r.pagaron + ' ya pagaron' : '') + (r.invitados >= 3 ? ' 🏆' : '') + '</p>' +
        '<button type="button" class="ca-op" data-a="share"><span>📤</span><b>Compartir mi link</b></button><button type="button" class="ca-op" data-a="copiar"><span>📋</span><b>Copiar link</b></button><button type="button" class="ca-op" data-a="qr" hidden><span>🔳</span><b>Guardar QR (para imprimir o mostrar)</b></button>';
      let lienzo = null;
      qrLienzo(link).then((c) => { lienzo = c; z.querySelector('.ca-qr').appendChild(c); z.querySelector('[data-a="qr"]').hidden = false; }).catch(() => { /* sin librería QR: queda el link */ });
      z.onclick = async (ev) => {
        const b = ev.target.closest('[data-a]'); if (!b) return;
        const txt = 'Te recomiendo esta app 👉 ' + link;
        if (b.dataset.a === 'qr') { if (lienzo) qrGuardar(lienzo, 'invita-' + r.codigo + '.png'); return; }
        if (b.dataset.a === 'share' && navigator.share) { try { await navigator.share({ text: txt, url: link }); } catch (e) { /* cancelado */ } }
        else { try { await navigator.clipboard.writeText(link); b.querySelector('b').textContent = '¡Copiado!'; } catch (e) { /* sin permiso */ } }
      };
    } catch (e) { caja.querySelector('#caRef').innerHTML = '<p>' + esc(e.message) + '</p>'; }
  }
  // ---------- Bloqueo con PIN (si la cuenta tiene uno): al abrir la app y después de 5 min en segundo plano ----------
  let pinFuera = 0;
  // G61 c 👆 Huella: desbloqueo con el sensor del celular (WebAuthn, queda en este celular). El PIN sigue de respaldo.
  const HU = {
    llave: () => 'cfx-huella:' + colQuien(),
    id: () => { try { return localStorage.getItem(HU.llave()) || ''; } catch (e) { return ''; } },
    puede: async () => { try { return !!(window.PublicKeyCredential && PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable && await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable()); } catch (e) { return false; } },
    b64: (b) => btoa(String.fromCharCode(...new Uint8Array(b))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''),
    bin: (t) => Uint8Array.from(atob(t.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0)),
    reto: () => crypto.getRandomValues(new Uint8Array(32)),
    async activar() {
      const u = colQuien(), c = await navigator.credentials.create({ publicKey: { challenge: HU.reto(), rp: { name: document.title || 'App' },
        user: { id: new TextEncoder().encode(u).slice(0, 64), name: CFG.email || u, displayName: CFG.nombre || CFG.email || 'Yo' },
        pubKeyCredParams: [{ type: 'public-key', alg: -7 }, { type: 'public-key', alg: -257 }],
        authenticatorSelection: { authenticatorAttachment: 'platform', userVerification: 'required', residentKey: 'discouraged' }, timeout: 60000, attestation: 'none' } });
      if (!c) throw new Error('No se activó la huella');
      localStorage.setItem(HU.llave(), HU.b64(c.rawId));
    },
    quitar: () => { try { localStorage.removeItem(HU.llave()); } catch (e) { /* nada */ } },
    async probar() {
      const id = HU.id(); if (!id) return false;
      return !!(await navigator.credentials.get({ publicKey: { challenge: HU.reto(), allowCredentials: [{ type: 'public-key', id: HU.bin(id), transports: ['internal'] }], userVerification: 'required', timeout: 60000 } }));
    }
  };
  window.CFX_HUELLA = HU;
  const pinOk = () => { try { sessionStorage.setItem('cfx-pin-ok', '1'); } catch (e) { /* nada */ } };
  async function pinRevisar() {
    if (!R || document.querySelector('.cfx-pin')) return;
    // Recuperar: tras "¿Olvidaste tu PIN?" y entrar con correo y contraseña, el PIN se borra y se crea uno nuevo en Mi perfil → Avanzado.
    try { if (localStorage.getItem('cfx-pin-reset')) { localStorage.removeItem('cfx-pin-reset'); await R('cfx_pin_guardar', { p_pin: '' }); pinOk(); aviso('🔓 PIN borrado: crea uno nuevo en Mi perfil → Avanzado'); return; } } catch (e) { /* nada */ }
    try { if (sessionStorage.getItem('cfx-pin-ok')) return; } catch (e) { /* nada */ }
    let tiene = false; try { tiene = await R('cfx_pin_estado'); } catch (e) { return; }
    if (!tiene) { pinOk(); return; }
    const w = document.createElement('div'); w.className = 'cfx-pin'; w.setAttribute('role', 'dialog'); w.setAttribute('aria-label', 'Ingresa tu PIN');
    w.innerHTML = '<style>.cfx-pin{position:fixed;inset:0;z-index:2147483500;display:grid;place-items:center;background:radial-gradient(circle at 50% 20%,color-mix(in srgb,var(--brand,#3d63ff) 30%,#0a0e17),#0a0e17 70%);color:#fff;font-family:var(--cfx-letra,system-ui,sans-serif);padding:20px;animation:cfxPinIn .3s ease}' +
      '@keyframes cfxPinIn{from{opacity:0}}.cfx-pin-c{width:100%;max-width:340px;text-align:center;padding:26px 22px;border-radius:28px;background:rgba(255,255,255,.06);border:1px solid rgba(255,255,255,.12);box-shadow:0 20px 60px rgba(0,0,0,.45);backdrop-filter:blur(14px)}.cfx-pin h2{margin:6px 0 4px;font-size:20px}.cfx-pin p{margin:0 0 16px;opacity:.75;font-size:14px;min-height:20px}' +
      '.cfx-pin-d{display:flex;justify-content:center;gap:12px;margin:0 0 20px}.cfx-pin-d i{width:14px;height:14px;border-radius:50%;border:2px solid rgba(255,255,255,.6);transition:background .15s,transform .15s}.cfx-pin-d i.on{background:#fff;transform:scale(1.1)}' +
      '.cfx-pin-t{display:grid;grid-template-columns:repeat(3,72px);justify-content:center;gap:16px 22px}.cfx-pin-t button{width:72px;height:72px;min-height:0;min-width:0;padding:0;border-radius:50%!important;aspect-ratio:1;display:grid;place-items:center;box-shadow:inset 0 1px 0 rgba(255,255,255,.12);border:1px solid rgba(255,255,255,.18);background:rgba(255,255,255,.08);color:#fff;font:600 24px inherit;cursor:pointer;transition:transform .1s,background .15s}' +
      '.cfx-pin-t button:active{transform:scale(.92);background:rgba(255,255,255,.2)}.cfx-pin-t .x{border:0!important;background:none!important;box-shadow:none!important;font-size:15px;font-weight:600;opacity:.9}.cfx-pin-t [data-b]{font-size:24px}.cfx-pin-mal{animation:cfxPinMal .35s}@keyframes cfxPinMal{25%{transform:translateX(-8px)}75%{transform:translateX(8px)}}' +
      '.cfx-pin .cfx-pin-h{margin:18px auto 0;display:flex;align-items:center;justify-content:center;gap:8px;min-height:48px;padding:0 22px;border-radius:24px;border:1px solid rgba(255,255,255,.25);background:rgba(255,255,255,.12);color:#fff;font:700 15px inherit;cursor:pointer}' +
      '.cfx-pin-o{margin-top:18px;background:none;border:0;color:#fff;opacity:.8;text-decoration:underline;font:inherit;font-size:13px;cursor:pointer}</style>' +
      '<div class="cfx-pin-c"><div style="font-size:30px">🔒</div><h2>Ingresa tu PIN</h2><p data-m>Para abrir la app</p><div class="cfx-pin-d" data-d></div>' +
      '<div class="cfx-pin-t">' + [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => '<button type="button" data-n="' + n + '">' + n + '</button>').join('') +
      '<button type="button" class="x" data-ok>Entrar</button><button type="button" data-n="0">0</button><button type="button" class="x" data-b aria-label="Borrar">⌫</button></div>' +
      (HU.id() ? '<button type="button" class="cfx-pin-h" data-hu>👆 Entrar con huella</button>' : '') +
      '<button type="button" class="cfx-pin-o" data-olv>¿Olvidaste tu PIN? Entra con tu correo y contraseña</button></div>';
    document.body.appendChild(w);
    let v = '', ocupado = false; const m = w.querySelector('[data-m]'), d = w.querySelector('[data-d]');
    const entrar = () => { pinOk(); w.style.transition = 'opacity .25s'; w.style.opacity = '0'; setTimeout(() => w.remove(), 250); };
    const huella = async () => { if (ocupado) return; ocupado = true; try { if (await HU.probar()) { ocupado = false; return entrar(); } } catch (e) { m.textContent = 'Toca 👆 o usa tu PIN'; } ocupado = false; };
    const pintar = () => { d.innerHTML = Array.from({ length: Math.max(4, v.length) }, (_, i) => '<i' + (i < v.length ? ' class="on"' : '') + '></i>').join(''); };
    const probar = async () => {
      if (ocupado || v.length < 4) return; ocupado = true;
      let r = null; try { r = await R('cfx_pin_verificar', { p_pin: v }); } catch (e) { m.textContent = 'Sin conexión: inténtalo de nuevo'; }
      ocupado = false;
      if (r && r.ok) { try { localStorage.setItem('cfx-pin-n', v.length); } catch (x) { /* nada */ } return entrar(); }
      if (r) { v = ''; pintar(); const c = w.querySelector('.cfx-pin-c'); c.classList.remove('cfx-pin-mal'); void c.offsetWidth; c.classList.add('cfx-pin-mal');
        m.textContent = r.espera > 0 ? 'Demasiados intentos: espera ' + Math.ceil(r.espera / 60) + ' min' : 'PIN incorrecto' + (r.quedan != null ? ' · te quedan ' + r.quedan : ''); }
    };
    w.onclick = (e) => {
      const n = e.target.closest('[data-n]');
      if (n && v.length < 6) { v += n.dataset.n; pintar(); let L = 6; try { L = +localStorage.getItem('cfx-pin-n') || 6; } catch (x) { /* nada */ } if (v.length === L) probar(); }
      if (e.target.closest('[data-b]')) { v = v.slice(0, -1); pintar(); }
      if (e.target.closest('[data-ok]')) probar();
      if (e.target.closest('[data-hu]')) huella();
      if (e.target.closest('[data-olv]')) { try { localStorage.setItem('cfx-pin-reset', '1'); } catch (x) { /* nada */ } pinOk(); salir(); }
    };
    pintar();
    if (HU.id()) setTimeout(huella, 350);  // la huella se pide sola al abrir; si no, queda el botón 👆
  }
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { pinFuera = Date.now(); return; }
    if (pinFuera && Date.now() - pinFuera > 5 * 60 * 1000) { try { sessionStorage.removeItem('cfx-pin-ok'); } catch (e) { /* nada */ } pinRevisar(); }
  });

  // Dirección para compartir de esta app: la del dominio si está ✅, si no la de siempre.
  function sitio() { try { const s = JSON.parse(localStorage.getItem('cfx:sitio') || 'null'); if (s && s.activo && /^https:\/\/[a-z0-9.-]+\/$/.test(s.url || '')) return s.url; } catch (e) { /* nada */ } return RAIZ; }
  // G61 a 📲 Abrir la app = ya viste tus avisos: el servidor deja de reenviar los pendientes a este celular.
  function pushAbri() {
    try { if (!R || !navigator.serviceWorker) return;
      navigator.serviceWorker.getRegistration().then((g) => g && g.pushManager && g.pushManager.getSubscription())
        .then((sub) => { if (sub && sub.endpoint) return Promise.resolve().then(() => R('cfx_push_abri', { p_endpoint: sub.endpoint })); }).catch(() => {});
    } catch (e) { /* sin push */ }
  }
  function iniciar(o) {
    if (!o || !o.rpc) return;
    const primera = !R;
    R = o.rpc; APP = o.app || APP; NOMBRE_APP = o.nombre || NOMBRE_APP;
    if ('equipo_redes' in o) EQUIPO_REDES = !!o.equipo_redes;  // G142 c: la app dice si esta cuenta atiende en un negocio (barbero, mecánico…)
    if (primera) R('cfx_sitio').then((s) => { try { if (s && typeof s === 'object') localStorage.setItem('cfx:sitio', JSON.stringify({ dominio: s.dominio || '', url: s.url || '', activo: !!s.activo })); } catch (e) { /* nada */ } }).catch(() => { /* base sin la función todavía */ });
    // G203 🏢 Datos de la empresa escritos en CM → Pagos (base vieja sin cfx_empresa → queda empresa.js).
    if (primera && window.CFX_EMPRESA && window.CFX_EMPRESA.usar) Promise.resolve().then(() => R('cfx_empresa')).then((b) => window.CFX_EMPRESA.usar(b)).catch(() => { /* base vieja */ });
    if (primera) { pinRevisar(); pushAbri(); setTimeout(peTraer, 0); if (window.CFX_PAGOS && window.CFX_PAGOS.mpVolver) window.CFX_PAGOS.mpVolver(R);  // G85 vuelta de Mercado Pago
      document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible') pushAbri(); }); }
    Object.assign(CFG, o);
    // G34 · 🧭 Panel universal: las apps con su panel ya en el Centro de Mando no se usan como administrador (public.admin_email()):
    // el admin que entra va directo al CM (su usuario y clave siguen sirviendo allí). Socios, negocios y clientes, normal.
    if (CFG.admin && !CFG.socio && PANEL_EN_CM.includes(APP)) {
      // Socios del núcleo (cfx_socios) entran como admin en algunas apps: se confirma en la base antes de mandarlos al CM (ellos siguen en su panel).
      if (!SOCIOS_NUCLEO.includes(APP)) { location.replace(panelCM()); return; }
      R('cfx_es_socio').then((s) => { if (!s) location.replace(panelCM()); }).catch(() => { /* base sin socios: se queda */ });
    }
    contarAvisos();
    if (!CFG.foto && !(window.CFX_PERFIL_APP || {}).foto) CFG.foto = lsL(fotoKey()) || null;  // foto guardada por BASE (este celular)
    try { if (!sessionStorage.getItem('cfx-inicio')) sessionStorage.setItem('cfx-inicio', location.pathname + location.search); } catch (e) { /* nada */ }
    if (window.CFX_PREMIUM && 'premium' in o) window.CFX_PREMIUM.marcar({ premium: !CFG.admin && !!CFG.premium, id: CFG.id, hasta: CFG.hasta, beneficios: CFG.beneficios });
    pintarBoya();
    // Socios comunes (Billetera, Órbita y Estaciona): la app no lo sabe; se pregunta una vez para mostrar SOCIO y no el atajo del CM.
    if (CFG.admin && CFG.socio === undefined && SOCIOS_NUCLEO.includes(APP)) R('cfx_es_socio').then((v) => { CFG.socio = !!v; pintarBoya(); }).catch(() => { CFG.socio = false; });
    if (CFG.admin) return;
    refRegistrar();
    legal().then(revisar);  // primero los términos (si hay versión nueva) y después la guía
    if (primera && window.CFX_NUBE && window.CFX_NUBE_SB) setTimeout(() => window.CFX_NUBE.pasarViejas(R).catch(() => 0).then(() => window.CFX_NUBE.limpiar && window.CFX_NUBE.limpiar(R)), 9000);  // G122 🖼️ fotos viejas → Storage · G122 b 🧹 huérfanas
    if (primera) setTimeout(anuncios, 4000);  // G93 📣 promos propias de CodeFix (con ✕)
    if (primera) {
      setInterval(revisar, 5 * 60 * 1000);
      document.addEventListener('visibilitychange', () => { if (!document.hidden) revisar(); });
    }
  }

  // ---------- G93 📣 Anuncios (CM → Control → 📣 Anuncios): solo promos propias, una tarjeta con ✕ abajo; ✕ = no vuelve a salir ----------
  async function anuncios(intento) {
    if (!R || CFG.admin || document.querySelector('.cfx-anuncio')) return;
    // Nunca encima de una ventana abierta (guía, términos, pago…): espera a que se cierre.
    if (document.querySelector('dialog[open], .cfx-hoja, .cfx-hoja-m')) { if ((intento || 0) < 24) setTimeout(() => anuncios((intento || 0) + 1), 5000); return; }
    let L; try { L = await R('cfx_anuncios_ver'); } catch (e) { return; }  // base sin anuncios: nada
    let vistos = []; try { vistos = JSON.parse(sessionStorage.getItem('cfx-anun') || '[]'); } catch (e) { /* nada */ }
    const a = (L || []).find((x) => !vistos.includes(x.id)); if (!a) return;
    try { sessionStorage.setItem('cfx-anun', JSON.stringify(vistos.concat(a.id).slice(-20))); } catch (e) { /* nada */ }
    if (!document.getElementById('cfx-anun-css')) {
      const st = document.createElement('style'); st.id = 'cfx-anun-css';
      st.textContent = '.cfx-anuncio{position:fixed;left:12px;right:12px;bottom:calc(env(safe-area-inset-bottom,0px) + 92px);z-index:60;max-width:420px;margin:0 auto;display:flex;gap:12px;align-items:center;padding:12px 40px 12px 12px;' +
        'background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111);border:1px solid var(--cfx-borde,#dce3ea);border-radius:var(--cfx-radio,14px);box-shadow:var(--cfx-sombra);animation:cfxAnun .35s ease both}' +
        '@keyframes cfxAnun{from{opacity:0;transform:translateY(16px)}}@media(min-width:900px){.cfx-anuncio{left:auto;right:20px;bottom:20px;width:380px}}' +
        '.cfx-anuncio .cfx-an-img{flex:none;width:64px;height:64px;border-radius:var(--cfx-radio-chico,12px);background:var(--cfx-campo,#f3f5f7);object-fit:cover}' +
        '.cfx-anuncio .cfx-an-t{flex:1;min-width:0}.cfx-anuncio b{display:block;font-size:15px;line-height:1.25}.cfx-anuncio p{margin:3px 0 0;font-size:13px;color:var(--cfx-texto-2,#5b6472);line-height:1.35}' +
        '.cfx-anuncio .cfx-an-btn{margin-top:8px;min-height:34px;padding:6px 14px;font-size:13px}.cfx-anuncio .cfx-an-x{position:absolute;top:6px;right:6px;width:30px;height:30px;min-height:0;padding:0;border:0;border-radius:50%;' +
        'background:var(--cfx-campo,#f3f5f7);color:var(--cfx-texto,#111);display:grid;place-items:center;font-size:15px;line-height:1;box-shadow:none}.cfx-anuncio .cfx-an-tag{font-size:11px;color:var(--cfx-texto-2,#5b6472)}';
      document.head.appendChild(st);
    }
    const d = document.createElement('aside'); d.className = 'cfx-anuncio'; d.setAttribute('role', 'complementary'); d.setAttribute('aria-label', a.de ? 'Promo de ' + a.de : 'Novedad de CodeFix'); d.dataset.id = a.id;
    d.innerHTML = (a.imagen ? '<img class="cfx-an-img" alt="" src="' + esc(window.CFX_URL(a.imagen)) + '">' : '') +
      '<div class="cfx-an-t"><span class="cfx-an-tag">📣 ' + (a.de ? esc(a.de) : 'Novedad') + '</span><b>' + esc(a.titulo) + '</b>' + (a.texto ? '<p>' + esc(a.texto) + '</p>' : '') +
      (a.boton && a.link ? '<button type="button" class="cfx-an-btn">' + esc(a.boton) + '</button>' : '') + '</div><button type="button" class="cfx-an-x" aria-label="Cerrar anuncio" data-sin-atras>✕</button>';
    const img = d.querySelector('img'); if (img) img.onerror = () => { img.removeAttribute('src'); };  // no carga → cuadro neutro
    document.body.appendChild(d);
    R('cfx_anuncio_marcar', { p_id: a.id, p_que: 'vista' }).catch(() => {});
    const fuera = () => { d.style.transition = 'opacity .25s, transform .25s'; d.style.opacity = '0'; d.style.transform = 'translateY(16px)'; setTimeout(() => d.remove(), 260); };
    d.querySelector('.cfx-an-x').onclick = () => { R('cfx_anuncio_marcar', { p_id: a.id, p_que: 'cierre' }).catch(() => {}); fuera(); };
    const b = d.querySelector('.cfx-an-btn');
    if (b) b.onclick = async () => {
      try { await R('cfx_anuncio_marcar', { p_id: a.id, p_que: 'clic' }); } catch (e) { /* sigue */ }
      const u = window.CFX_URL(a.link); fuera();
      if (/^https?:/i.test(u)) window.open(u, '_blank', 'noopener'); else if (u !== '#' || a.link === '#') location.href = u;
    };
  }
    // ---------- G96 b 📣 Promos del negocio a SUS clientes (módulo 'promos'): el dueño las arma aquí; salen con la misma tarjeta de arriba ----------
  // Uso: CFX_ANUNCIOS.promos(zona, { rpc: (f, a) => ..., probar: (k) => ... }). Sin el módulo: qué hace + ▶️ Probar (sus promos siguen a la vista).
  function achicarPromo(file) {
    return new Promise((ok, no) => {
      const r = new FileReader();
      r.onload = () => { const im = new Image(); im.onload = () => {
        const k = Math.min(1, 480 / Math.max(im.width, im.height)), c = document.createElement('canvas');
        c.width = Math.round(im.width * k); c.height = Math.round(im.height * k); c.getContext('2d').drawImage(im, 0, 0, c.width, c.height);
        for (const q of [0.82, 0.7, 0.55, 0.4]) { const u = c.toDataURL('image/jpeg', q); if (u.length <= 88000) return ok(u); }
        no(new Error('La imagen es muy pesada: usa una más chica'));
      }; im.onerror = () => no(new Error('No se pudo leer la imagen')); im.src = r.result; };
      r.onerror = () => no(new Error('No se pudo leer la imagen')); r.readAsDataURL(file);
    });
  }
  async function promos(z, o) {
    const rpc = o.rpc, fecha = (x) => x ? new Date(x + 'T12:00:00').toLocaleDateString('es-CL') : '';
    if (!document.getElementById('cfx-promo-css')) {
      const st = document.createElement('style'); st.id = 'cfx-promo-css';
      st.textContent = '.cfx-promo p{margin:4px 0}.cfx-promo label{display:block;margin-top:8px}.cfx-promo input,.cfx-promo textarea{width:100%;box-sizing:border-box}' +
        '.cfx-promo .cfx-pr-f{display:flex;gap:10px;align-items:center;padding:10px 0;border-bottom:1px solid var(--cfx-borde,#8883)}.cfx-promo .cfx-pr-f>div{flex:1;min-width:0;overflow-wrap:anywhere}' +
        '.cfx-promo .cfx-pr-img{flex:none;width:52px;height:52px;border-radius:var(--cfx-radio-chico,12px);background:var(--cfx-campo,#f3f5f7);object-fit:cover}' +
        '.cfx-promo .cfx-pr-b{display:flex;gap:6px;flex-wrap:wrap;margin-top:6px}.cfx-promo .cfx-pr-2{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}' +
        '.cfx-promo .cfx-pr-msg{min-height:1.2em;color:var(--cfx-texto-2,#5b6472)}.cfx-promo .cfx-pr-foto{max-width:120px;max-height:120px;border-radius:var(--cfx-radio-chico,12px);display:block;margin-top:6px}';
      document.head.appendChild(st);
    }
    let d; try { d = await rpc('cfx_promos_mias'); } catch (e) { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; return; }
    let ed = null, foto = '';
    const hoy = new Date().toISOString().slice(0, 10);
    const estado = (x) => !x.activo ? '⏸️ Pausada' : x.hasta && x.hasta < hoy ? '⌛ Terminó' : x.desde && x.desde > hoy ? '📅 Desde el ' + fecha(x.desde) : '🟢 Al aire';
    const fila = (x) => '<div class="cfx-pr-f">' + (x.imagen ? '<img class="cfx-pr-img" alt="" src="' + esc(window.CFX_URL(x.imagen)) + '">' : '<span class="cfx-pr-img"></span>') +
      '<div><b>' + esc(x.titulo) + '</b><br><small class="muted">' + estado(x) + (x.hasta ? ' · hasta el ' + fecha(x.hasta) : '') + '</small><br>' +
      '<small>👁️ ' + x.vistas + ' la vieron · 👆 ' + x.clics + ' la tocaron</small>' +
      (d.puede ? '<div class="cfx-pr-b"><button type="button" class="small alt" data-pr-act="' + esc(x.id) + '">' + (x.activo ? '⏸️ Pausar' : '▶️ Activar') + '</button>' +
        '<button type="button" class="small alt" data-pr-ed="' + esc(x.id) + '">✏️ Editar</button>' +
        '<button type="button" class="small alt" data-pr-del="' + esc(x.id) + '" aria-label="Borrar promo">🗑️</button></div>' : '') + '</div></div>';
    const form = () => '<h3>' + (ed ? '✏️ Editar promo' : '➕ Nueva promo') + '</h3>' +
      '<label for="cfxPrT">Título</label><input id="cfxPrT" maxlength="80" placeholder="2x1 en cortes este jueves" value="' + esc(ed ? ed.titulo : '') + '">' +
      '<label for="cfxPrX">Texto (opcional)</label><textarea id="cfxPrX" maxlength="240" rows="2" placeholder="Solo en la tarde, con reserva">' + esc(ed ? ed.texto : '') + '</textarea>' +
      '<label for="cfxPrF">Foto (opcional)</label><input id="cfxPrF" type="file" accept="image/*"><div id="cfxPrFv"></div>' +
      '<div class="cfx-pr-2"><div><label for="cfxPrB">Botón</label><input id="cfxPrB" maxlength="30" placeholder="Reservar" value="' + esc(ed ? ed.boton : '') + '"></div>' +
      '<div><label for="cfxPrL">Link (https://)</label><input id="cfxPrL" inputmode="url" maxlength="500" placeholder="https://…" value="' + esc(ed ? ed.link : '') + '"></div></div>' +
      '<div class="cfx-pr-2"><div><label for="cfxPrD">Desde</label><input id="cfxPrD" type="date" value="' + esc(ed && ed.desde || '') + '"></div>' +
      '<div><label for="cfxPrH">Hasta</label><input id="cfxPrH" type="date" value="' + esc(ed && ed.hasta || '') + '"></div></div>' +
      '<button type="button" class="ok" data-pr="guardar" style="width:100%;margin-top:10px">📣 ' + (ed ? 'Guardar cambios' : 'Publicar promo') + '</button>' +
      (ed ? '<button type="button" class="alt" data-pr="cancelar" style="width:100%;margin-top:6px">Cancelar</button>' : '') + '<p class="cfx-pr-msg" role="status"></p>';
    function pintar() {
      z.innerHTML = '<div class="cfx-promo"><p class="muted">Tu promo destacada aparece como tarjeta al abrir la app de tus clientes (además de tus ofertas). Máx. 3 al aire; cada cliente la ve hasta que la cierra.</p>' +
        (d.puede ? form() : '<p>🧩 Es un módulo: pruébalo gratis o actívalo.</p><button type="button" class="ok" data-pr="probar">▶️ Probar módulo</button>') +
        '<h3>Tus promos</h3>' + (d.lista.length ? d.lista.map(fila).join('') : '<p class="muted">Aún no publicas promos.</p>') + '</div>';
      const v = z.querySelector('#cfxPrFv'), msg = (t) => { const m = z.querySelector('.cfx-pr-msg'); if (m) m.textContent = t; };
      if (v && foto) v.innerHTML = '<img class="cfx-pr-foto" alt="Foto de la promo" src="' + esc(window.CFX_URL(foto)) + '"> <button type="button" class="small alt" data-pr="sinfoto">Quitar foto</button>';
      const fi = z.querySelector('#cfxPrF');
      if (fi) fi.onchange = async () => { const f = fi.files && fi.files[0]; if (!f) return; try { foto = await achicarPromo(f); pintar(); } catch (e) { msg('⚠️ ' + e.message); } };
      z.querySelector('.cfx-promo').onclick = async (ev) => {
        const b = ev.target.closest('button'); if (!b) return;
        const q = (s) => (z.querySelector(s) || {}).value || '';
        try {
          if (b.dataset.pr === 'probar') return o.probar && o.probar('promos');
          if (b.dataset.pr === 'sinfoto') { foto = ''; return pintar(); }
          if (b.dataset.pr === 'cancelar') { ed = null; foto = ''; return pintar(); }
          if (b.dataset.pr === 'guardar') {
            if (!q('#cfxPrT').trim()) return msg('Escribe el título de la promo');
            b.disabled = true;
            await rpc('cfx_promo_guardar', { p: { id: ed ? ed.id : null, titulo: q('#cfxPrT'), texto: q('#cfxPrX'), imagen: foto, boton: q('#cfxPrB'), link: q('#cfxPrL').trim(),
              desde: q('#cfxPrD'), hasta: q('#cfxPrH'), activo: ed ? ed.activo : true } });
            ed = null; foto = ''; d = await rpc('cfx_promos_mias'); pintar(); return msg('✅ Promo guardada: tus clientes la verán al abrir la app');
          }
          const x = d.lista.find((y) => y.id === (b.dataset.prAct || b.dataset.prEd || b.dataset.prDel)); if (!x) return;
          if (b.dataset.prEd) { ed = x; foto = x.imagen || ''; pintar(); const t = z.querySelector('#cfxPrT'); if (t) t.focus(); return; }
          if (b.dataset.prDel) {
            const T = '¿Borrar la promo "' + x.titulo + '"? Se pierden sus números.';
            if (!(await (window.CFX_DIALOGO ? CFX_DIALOGO.confirmar(T, { si: 'Borrar' }) : Promise.resolve(false)))) return;
            await rpc('cfx_promo_borrar', { p_id: x.id });
          } else await rpc('cfx_promo_guardar', { p: Object.assign({}, x, { activo: !x.activo }) });
          d = await rpc('cfx_promos_mias'); pintar();
        } catch (e) { b.disabled = false; msg('⚠️ ' + (e.message || e)); }
      };
    }
    pintar();
  }
  window.CFX_ANUNCIOS = { revisar: anuncios, promos };
  // G112 d 🎬 Estudio de contenido (módulo 'estudio'): estudio.js + motor se cargan recién al abrirlo (misma carpeta que ayuda.js).
  // Uso: CFX_ESTUDIO.montar(zona, { rpc: (f, a) => ..., probar: (k) => ..., nombre: 'Mi negocio' }).
  if (!window.CFX_ESTUDIO) {
    let cargaEst = null;
    window.CFX_ESTUDIO = { montar(z, o) {
      cargaEst = cargaEst || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'estudio.js';
        s.onload = () => (window.CFX_ESTUDIO.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaEst = null; no(new Error('No se pudo cargar el Estudio. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaEst.then(() => window.CFX_ESTUDIO.montar(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    }, cargador: true };
  }
  // G162 🔁 Compras recurrentes (módulo 'suscripciones'): recurrente.js se carga recién al abrirlo (misma carpeta que ayuda.js).
  // Uso: CFX_RECURRENTE.montar(zona, { rpc, probar, clientes, productos, conClave, despacho }) · CFX_RECURRENTE.mias(zona, { rpc }).
  if (!window.CFX_RECURRENTE) {
    let cargaRec = null;
    const usar = (k) => (z, o) => {
      cargaRec = cargaRec || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'recurrente.js';
        s.onload = () => (window.CFX_RECURRENTE.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaRec = null; no(new Error('No se pudo cargar. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaRec.then(() => window.CFX_RECURRENTE[k](z, o)).catch((e) => { if (k === 'montar') z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    };
    window.CFX_RECURRENTE = { montar: usar('montar'), mias: usar('mias'), cargador: true };
  }
  // G198 #20 💵 Caja: abrir y cerrar (módulo 'cierre_caja'): cierre.js se carga recién al abrirlo (misma carpeta que ayuda.js).
  // Uso: CFX_CIERRE.montar(zona, { rpc, efectivo?(desde, hasta), verDia?(dia), alCambiar?(estado) }).
  if (!window.CFX_CIERRE) {
    let cargaCie = null;
    window.CFX_CIERRE = { montar(z, o) {
      cargaCie = cargaCie || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'cierre.js';
        s.onload = () => (window.CFX_CIERRE.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaCie = null; no(new Error('No se pudo cargar la caja. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaCie.then(() => window.CFX_CIERRE.montar(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    }, cargador: true };
  }
  // G205 b 🧮 Link para el contador (módulo 'contador'): contador.js se carga recién al abrirlo. La página pública es <raíz>/contador/?t=…
  // Uso: CFX_CONTADOR.panel(zona, { rpc, probar?(k) }).
  if (!window.CFX_CONTADOR) {
    let cargaCt = null;
    window.CFX_CONTADOR = { panel(z, o) {
      o = Object.assign({ base: RAIZ + 'contador/' }, o);
      cargaCt = cargaCt || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'contador.js';
        s.onload = () => (window.CFX_CONTADOR.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaCt = null; no(new Error('No se pudo cargar. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaCt.then(() => window.CFX_CONTADOR.panel(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    }, cargador: true };
  }
  // G205 c ⭐ Reseñas en Google (módulo 'resenas'): resenas.js se carga recién al usarlo (Despega, Barbería, BiciTaller).
  // Uso: CFX_RESENAS.pedir(link, { nombre? }) al cliente feliz · CFX_RESENAS.panel(zona, { rpc, probar?(k) }) para el dueño.
  if (!window.CFX_RESENAS) {
    let cargaRs = null;
    const cargarRs = () => (cargaRs = cargaRs || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'resenas.js';
      s.onload = () => (window.CFX_RESENAS.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaRs = null; no(new Error('No se pudo cargar. Revisa tu conexión.')); }; document.head.appendChild(s); }));
    window.CFX_RESENAS = {
      pedir(link, o) { if (!/^https:\/\//.test(String(link || '').trim())) return false; cargarRs().then(() => window.CFX_RESENAS.pedir(link, o)).catch(() => {}); return true; },
      panel(z, o) { return cargarRs().then(() => window.CFX_RESENAS.panel(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; }); },
      cargador: true };
  }
  // G205 d 🎁 Gift cards (módulo 'giftcards'): giftcards.js se carga recién al abrirlo (Despega, Barbería, BiciTaller).
  // Uso: CFX_GIFTCARDS.panel(zona, { rpc, probar?(k), dueno? }).
  if (!window.CFX_GIFTCARDS) {
    let cargaGc = null;
    window.CFX_GIFTCARDS = { panel(z, o) {
      cargaGc = cargaGc || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'giftcards.js';
        s.onload = () => (window.CFX_GIFTCARDS.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaGc = null; no(new Error('No se pudo cargar. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaGc.then(() => window.CFX_GIFTCARDS.panel(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    }, cargador: true };
  }
  // G205 e 🏷️ Cupones del negocio (módulo 'cupones'): cupones.js se carga recién al abrirlo (Barbería; sirve a cualquier app).
  // Uso: CFX_CUPONES.panel(zona, { rpc, probar?(k) }).
  if (!window.CFX_CUPONES) {
    let cargaCu = null;
    window.CFX_CUPONES = { panel(z, o) {
      cargaCu = cargaCu || new Promise((ok, no) => { const s = document.createElement('script'); s.src = String(yo || '').replace(/[^/]*$/, '') + 'cupones.js';
        s.onload = () => (window.CFX_CUPONES.cargador ? no(new Error('Actualiza la app')) : ok()); s.onerror = () => { cargaCu = null; no(new Error('No se pudo cargar. Revisa tu conexión.')); }; document.head.appendChild(s); });
      return cargaCu.then(() => window.CFX_CUPONES.panel(z, o)).catch((e) => { z.innerHTML = '<p class="muted">⚠️ ' + esc(e.message || e) + '</p>'; });
    }, cargador: true };
  }

  // ---------- Flechas siempre al centro de su cuadro ----------
  // Los botones que solo tienen una flecha de texto (‹ › ← →) pasan a un dibujo: así queda centrada en todas las letras y celulares.
  const FLECHA = { '‹': 'M15 18l-6-6 6-6', '›': 'M9 18l6-6-6-6', '←': 'M19 12H5M12 19l-7-7 7-7', '→': 'M5 12h14M12 5l7 7-7 7' };
  // El signo + queda solo en el botón principal (el + del centro): "+ Cuenta" → "Cuenta". No toca botones que son solo "+" ni "+ 2 libres".
  const MAS_TXT = /^(\s*)[+＋]\s*(?=\p{L})/u;
  function sinMas(b) {
    if (b.matches('.cfx-mas, .nuevo, .nav-mas, .mas-grande, [data-cfx-nuevo]') || b.closest('nav, .no-ico, [data-emoji]')) return;
    const w = document.createTreeWalker(b, NodeFilter.SHOW_TEXT, null); let t;
    while ((t = w.nextNode()) && !t.data.trim()) { /* primer texto */ }
    if (t && MAS_TXT.test(t.data)) t.data = t.data.replace(MAS_TXT, '$1');
    // Ícono "+" (SVG) delante de un texto: se quita; un botón que es solo el + se deja.
    const sv = b.querySelector('svg'); if (!sv || !(b.textContent || '').trim()) return;
    const d = [...sv.querySelectorAll('path')].map((x) => x.getAttribute('d')).join(' ').replace(/\s+/g, '');
    if (/^M12[ ,]?5v14M5[ ,]?12h14$/.test(d) || d === 'M12 5v14M5 12h14'.replace(/\s+/g, '')) { const c = sv.parentElement !== b && !sv.parentElement.textContent.trim() ? sv.parentElement : sv; c.remove(); }
  }
  function flechas(raiz) {
    (raiz.querySelectorAll ? raiz.querySelectorAll('button, a') : []).forEach((b) => {
      sinMas(b);
      if (b.children.length || b.dataset.cfxFlecha) return;
      const t = (b.textContent || '').trim(); if (!FLECHA[t]) return;
      b.dataset.cfxFlecha = '1';
      b.innerHTML = '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="display:block;margin:auto"><path d="' + FLECHA[t] + '"/></svg>';
      if (!b.getAttribute('aria-label')) b.setAttribute('aria-label', t === '←' ? 'Volver' : t === '‹' ? 'Anterior' : 'Siguiente');
      b.style.display = b.style.display || ''; b.classList.add('cfx-flecha');
    });
  }
  new MutationObserver((ms) => { for (const m of ms) m.addedNodes.forEach((n) => { const e = n.nodeType === 1 ? n : n.parentElement; if (e) flechas(e.parentNode || e); }); })
    .observe(document.documentElement, { childList: true, subtree: true });
  if (document.readyState !== 'loading') flechas(document); else document.addEventListener('DOMContentLoaded', () => flechas(document));

  // ---------- Otras apps CodeFix (debajo del ingreso de cada app) ----------
  // Bajo el formulario de ingreso se muestran las otras apps: al tocar una se abre su registro. El CM y Cerebro (personales) no se muestran
  // ni la llevan; un formulario con data-sin-apps tampoco. La app donde estás no sale.
  const OTRAS = [['emprendedor', 'billetera', 'Billetera', 'Cobros y deudas', '#0f8a5f', '#crear'], ['aplicaciones', 'apps', 'Despega Pyme', 'Tienda y pedidos', '#2563eb', ''],
    ['barberia', 'barberia', 'Reservaki', 'Reservas de hora', '#0f766e', 'registro/'], ['taller', 'bicitaller', 'BiciTaller', 'Taller de bicis', '#16a34a', 'n/'],
    ['estacionamiento', 'estaciona', 'Estaciona', 'Arrienda o publica', '#1d4ed8', '']];
  const h0 = location.hostname.split('.')[0];
  const PROPIA = /^(saas|mando|contenido|cerebro)$/.test(h0) || /\/admin\//.test(location.pathname);
  function otrasApps() {
    if (PROPIA || window.CFX_MARCA_BLANCA) return;  // en el dominio propio de una tienda no se ofrecen otras apps
    document.querySelectorAll('input[type="password"][autocomplete="current-password"]').forEach((c) => {
      const f = c.closest('form'); if (!f || f.dataset.cfxApps || f.hasAttribute('data-sin-apps') || f.closest('dialog.cfx-ayuda')) return;
      f.dataset.cfxApps = '1';
      const L = OTRAS.filter((a) => a[0] !== h0 && a[1] !== h0);
      const d = document.createElement('div'); d.className = 'cfx-otras';
      d.innerHTML = '<p>¿Conoces las otras apps de CodeFix? Crea tu cuenta gratis</p><div>' + L.map((a) => '<a href="' + web(a[0], a[1]) + a[5] + '" target="_blank" rel="noopener" style="--c:' + a[4] + '">' +
        '<i aria-hidden="true">' + a[2][0] + '<img src="' + web(a[0], a[1]) + 'icons/icon-192.png" alt="" loading="lazy" onerror="this.remove()"></i><b>' + a[2] + '</b><small>' + a[3] + '</small></a>').join('') + '</div>';  // ícono real de cada app (la letra queda debajo si no carga)
      f.after(d);
    });
  }
  const cssO = document.createElement('style');
  cssO.textContent = '.cfx-otras{margin:18px 0 4px}.cfx-otras>p{margin:0 0 8px;font-size:13px;opacity:.75;text-align:center}' +
    '.cfx-otras>div{display:flex;gap:8px;overflow-x:auto;padding:2px 2px 6px;scrollbar-width:none}.cfx-otras>div::-webkit-scrollbar{display:none}' +
    '.cfx-otras a{flex:1 0 96px;display:flex;flex-direction:column;align-items:center;gap:2px;padding:10px 6px;border-radius:14px;border:1px solid rgba(127,127,127,.22);background:rgba(127,127,127,.06);color:inherit;text-decoration:none;text-align:center}' +
    '.cfx-otras i{width:34px;height:34px;border-radius:11px;display:grid;place-items:center;font-style:normal;font-weight:800;color:#fff;background:linear-gradient(135deg,var(--c),color-mix(in srgb,var(--c) 60%,#000));box-shadow:0 4px 12px color-mix(in srgb,var(--c) 35%,transparent);margin-bottom:2px;position:relative;overflow:hidden}.cfx-otras i img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}' +
    '.cfx-otras b{font-size:13px}.cfx-otras small{font-size:11px;opacity:.7;line-height:1.2}';
  document.head.appendChild(cssO);
  new MutationObserver(() => { clearTimeout(otrasApps.t); otrasApps.t = setTimeout(otrasApps, 120); }).observe(document.documentElement, { childList: true, subtree: true });
  if (document.readyState !== 'loading') otrasApps(); else document.addEventListener('DOMContentLoaded', otrasApps);

  // ---------- "Volver" vuelve a la pantalla anterior (no al inicio) ----------
  // Se guarda el recorrido de la sesión; los botones "Volver"/"‹" de cualquier app hacen history.back() si hay una pantalla anterior.
  function pila() { try { return JSON.parse(sessionStorage.getItem('cfx-pila') || '[]'); } catch (e) { return []; } }
  function anotar() {
    const l = pila(), u = location.pathname + location.search + location.hash;
    if (l[l.length - 1] === u) return;
    if (l[l.length - 2] === u) l.pop(); else l.push(u);
    try { sessionStorage.setItem('cfx-pila', JSON.stringify(l.slice(-40))); } catch (e) { /* nada */ }
  }
  anotar(); addEventListener('hashchange', anotar); addEventListener('popstate', anotar);
  const VOLVER = /^\s*(‹|←|⬅️?|<)?\s*(volver|atrás|atras)?\s*$/i;
  document.addEventListener('click', (e) => {
    const b = e.target.closest && e.target.closest('button, a'); if (!b || b.closest('dialog, .modal, .sheet, .cfx-mv')) return;
    const t = (b.textContent || '').trim(), al = b.getAttribute('aria-label') || '';
    // G114: solo si el nombre EMPIEZA con volver/atrás ("Volver al inicio" sí; "Mover atrás" del Tablero no).
    if (!(/^\s*(volver|atrás|atras|regresar)(\s|$)/i.test(al) || (t && t.length <= 12 && VOLVER.test(t) && /[‹←⬅<]|volver|atr/i.test(t)))) return;
    const l = pila();
    // Solo en pantallas con dirección propia (#…): las vistas internas sin dirección usan su propio Volver.
    if (location.hash.length > 1 && l.length > 1 && !b.hasAttribute('data-sin-atras')) { e.preventDefault(); e.stopImmediatePropagation(); history.back(); }
  }, true);

  // La cabecera se vuelve a poner si la app redibuja su encabezado.
  setInterval(() => { if (R && (!boya || !boya.isConnected || (boya.classList.contains('cfx-fija') && encabezado()))) { if (boya && boya.classList.contains('cfx-fija')) boya.remove(); pintarBoya(); } else if (boya && boya.parentNode && boya.parentNode !== document.body) marcarExtras(boya.parentNode); }, 1500);

  window.CFX_AYUDA = { iniciar, chat, terminos, privacidad, guia, revisar, ir, guiaEstado, guiaOcultar, menu, web, panelCM, sitio, avisos: contarAvisos, ventanaAvisos, tocarAviso, falla, reparar, salir: confirmarSalir, esAdmin: () => !!CFG.admin, app: () => APP, qr: qrLienzo, qrGuardar };  // G141: app → Estudio (ideas de fábrica por rubro)  // G36: esAdmin lo usa auto.js
  window.CFX_LEGAL = { version: LEGAL.version, desde: LEGAL.desde, revisar: legal, terminos, privacidad, misDatos };
  // ---------- Tiras de filtros/pestañas que no caben: se deslizan de lado y se desvanecen en la orilla ----------
  function marcarTira(x) {
    x.classList.toggle('cfx-d-izq', x.scrollLeft > 4);
    x.classList.toggle('cfx-d-der', x.scrollLeft + x.clientWidth < x.scrollWidth - 4);
  }
  // Botones seguidos dentro de una tarjeta (p. ej. "Descargar mis datos" + "Limpiar antiguos"): se agrupan con espacio parejo
  // entre ellos y, si no caben, bajan a la línea siguiente con el mismo espacio (antes quedaban pegados).
  const ES_BOTON = (n) => n && n.nodeType === 1 && (n.tagName === 'BUTTON' || (n.tagName === 'A' && /\b(btn|button)\b/.test(n.className))) && !n.hidden;
  function separarBotones() {
    document.querySelectorAll('.card, .tarjeta').forEach((c) => {
      if (c.closest('.cfx-barra, .cfx-cab, header') || /flex|grid/.test(getComputedStyle(c).display)) return;
      let n = c.firstChild;
      while (n) {
        if (!ES_BOTON(n)) { n = n.nextSibling; continue; }
        const grupo = [n]; let m = n.nextSibling;
        while (m && (ES_BOTON(m) || (m.nodeType === 3 && !m.textContent.trim()))) { if (m.nodeType === 1) grupo.push(m); m = m.nextSibling; }
        if (grupo.length >= 2) { const g = document.createElement('div'); g.className = 'cfx-btns-auto'; c.insertBefore(g, n); grupo.forEach((b) => g.appendChild(b)); }
        n = m;
      }
    });
  }
  // G87 A: con mouse (computador) la tira no tenía cómo correrse (la barra va escondida): rueda del mouse + arrastrar.
  // Con el dedo sigue igual (lo corre el navegador). Si se arrastró, ese gesto no cuenta como toque.
  function tiraMouse(x) {
    x.addEventListener('wheel', (e) => {
      if (e.ctrlKey || Math.abs(e.deltaX) > Math.abs(e.deltaY)) return;
      const antes = x.scrollLeft; x.scrollLeft += e.deltaY;
      if (x.scrollLeft !== antes) e.preventDefault();
    }, { passive: false });
    let m = null, arrastro = false;
    x.addEventListener('pointerdown', (e) => { arrastro = false; m = e.pointerType === 'mouse' && e.button === 0 ? { x: e.clientX, s: x.scrollLeft } : null; });
    x.addEventListener('pointermove', (e) => {
      if (!m) return; const d = e.clientX - m.x;
      if (!arrastro && Math.abs(d) < 6) return;
      arrastro = true; x.style.scrollSnapType = 'none'; x.scrollLeft = m.s - d;
    });
    const soltar = () => { if (m) { m = null; x.style.scrollSnapType = ''; } };
    x.addEventListener('pointerup', soltar); x.addEventListener('pointerleave', soltar); x.addEventListener('pointercancel', soltar);
    x.addEventListener('click', (e) => { if (arrastro) { arrastro = false; e.preventDefault(); e.stopPropagation(); } }, true);
  }
  function tiras() {
    const padres = new Set(); document.querySelectorAll('button, a, .chip').forEach((b) => { if (b.parentElement) padres.add(b.parentElement); });
    padres.forEach((x) => {
      if (x.classList.contains('cfx-desliza')) { pestTira(x); return marcarTira(x); }
      if (x.childElementCount < 2 || x.scrollWidth <= x.clientWidth + 4 || !x.clientWidth || x.closest('.cfx-barra, .cfx-cab, header, dialog, .cfx-hoja-m, .cfx-el, .cfx-dlg')) return;
      const hijos = [...x.children], botones = hijos.filter((h) => /^(BUTTON|A)$/.test(h.tagName) || h.classList.contains('chip'));
      if (botones.length < hijos.length * 0.7 || getComputedStyle(x).display.indexOf('flex') < 0 || getComputedStyle(x).flexWrap === 'wrap') return; // una fila que baja de línea no es tira (p. ej. Agregar / Preguntar en la vitrina)
      x.classList.add('cfx-desliza'); x.addEventListener('scroll', () => marcarTira(x), { passive: true }); marcarTira(x); pestTira(x); tiraMouse(x);
    });
  }
  // G85: las tiras vuelven a verse como antes de G82 (Josué: "quedó feo"). Solo queda que la opción elegida
  // se vea siempre (al volver a armarse la tira, partía de nuevo en la primera). Se corre la tira, nunca la página.
  const PEST_ON = '.on, .active, .activo, .sel, [aria-selected=true], [aria-current=page], [aria-current=true]';
  function pestTira(x) {
    if (x.dataset.cfxVista === '1' || x.classList.contains('cfx-chips')) return;
    const on = [...x.children].find((h) => h.matches(PEST_ON));
    if (!on) return;
    x.dataset.cfxVista = '1';
    const r = on.getBoundingClientRect(), rx = x.getBoundingClientRect();
    x.scrollLeft += r.left - rx.left - (rx.width - r.width) / 2; marcarTira(x);  // G181: la elegida parte al medio
  }
  // G180 (QA 0.2) · La pestaña que tocas queda ENTERA a la vista, fuera del difuminado de la orilla (antes "Esperan…" seguía cortada).
  //   Si la tira se volvió a dibujar al tocar, se muestra la elegida de cada tira visible. Solo se corre la tira, nunca la página.
  const DIFU = 44;
  function verEntera(x, b, suave) {
    const r = b.getBoundingClientRect(), rx = x.getBoundingClientRect();
    if (!rx.width || x.scrollWidth <= x.clientWidth + 4) return;
    // G181 (Josué): la opción que tocas queda SIEMPRE al medio de la tira (antes solo se asomaba si estaba cortada).
    const d = (r.left + r.width / 2) - (rx.left + rx.width / 2);
    if (Math.abs(d) < 2) return marcarTira(x);
    x.scrollTo({ left: x.scrollLeft + d, behavior: suave ? 'smooth' : 'auto' });
    setTimeout(() => marcarTira(x), suave ? 400 : 0);
  }
  document.addEventListener('click', (e) => {
    // composedPath: la app pudo redibujar la tira en su onclick (el botón ya no está en la página, p. ej. Caja → categorías).
    const ruta = e.composedPath ? e.composedPath() : [], i = ruta.findIndex((n) => n.classList && n.classList.contains('cfx-desliza'));
    if (i < 1) return;
    const x = ruta[i], b = ruta[i - 1];
    setTimeout(() => {
      if (b.isConnected && b.parentElement === x && b.offsetParent) return verEntera(x, b, true);
      (x.isConnected ? [x] : document.querySelectorAll('.cfx-desliza')).forEach((t) => { if (!t.offsetParent) return; const on = [...t.children].find((h) => h.matches(PEST_ON)); if (on) verEntera(t, on, true); });
    }, 60);
  });
  // ---------- Avisos: se borran deslizando hacia el lado (sin ✕) y se juntan los de abajo ----------
  // Cada app deja su botón "Borrar aviso" (aria-label) con su propia lógica: aquí se esconde y el deslizar lo toca.
  // Así cada persona sigue viendo y borrando solo SUS avisos, igual que antes.
  const XAV = '[aria-label="Borrar aviso"]';
  const filaAviso = (b) => b.closest('.notif, .item, li, .aviso') || b.parentElement;
  function irse(f, dir) {
    return new Promise((ok) => {
      if (matchMedia('(prefers-reduced-motion: reduce)').matches) return ok();
      f.style.transition = 'transform .18s ease-in, opacity .18s ease-in'; f.style.transform = 'translateX(' + (dir * 110) + '%)'; f.style.opacity = '0';
      setTimeout(() => { const h = f.offsetHeight; f.style.overflow = 'hidden'; f.style.height = h + 'px'; void f.offsetHeight;
        f.style.transition = 'height .18s ease, margin .18s ease, padding .18s ease'; f.style.height = '0px'; f.style.marginTop = f.style.marginBottom = '0px'; f.style.paddingTop = f.style.paddingBottom = '0px';
        setTimeout(ok, 190); }, 170);
    });
  }
  function deslizable(b) {
    if (b.dataset.cfxDesl) return; b.dataset.cfxDesl = '1';
    const f = filaAviso(b); if (!f || f === document.body) return;
    b.classList.add('cfx-x-oculta'); f.classList.add('cfx-aviso-desl');
    f.setAttribute('draggable', 'false'); f.addEventListener('dragstart', (e) => e.preventDefault());
    let x0 = 0, y0 = 0, dx = 0, mov = false, id = null;
    f.addEventListener('pointerdown', (e) => { if (e.button) return; x0 = e.clientX; y0 = e.clientY; dx = 0; mov = false; id = e.pointerId; f.style.transition = 'none'; });
    f.addEventListener('pointermove', (e) => {
      if (id !== e.pointerId) return;
      const ddx = e.clientX - x0, ddy = e.clientY - y0;
      if (!mov && (Math.abs(ddy) > 12 && Math.abs(ddy) > Math.abs(ddx))) { id = null; return; }
      if (!mov && Math.abs(ddx) > 10) { mov = true; try { f.setPointerCapture(e.pointerId); } catch (er) { /* nada */ } }
      if (mov) { dx = ddx; f.style.transform = 'translateX(' + dx + 'px)'; f.style.opacity = String(Math.max(.25, 1 - Math.abs(dx) / f.offsetWidth)); }
    });
    const soltar = async (e) => {
      if (id !== e.pointerId) return; id = null;
      if (!mov) return;
      if (Math.abs(dx) > f.offsetWidth * .3) { await irse(f, dx > 0 ? 1 : -1); f.classList.add('cfx-oc'); mov = false; b.click(); }
      else { f.style.transition = 'transform .2s cubic-bezier(.2,.8,.2,1), opacity .2s'; f.style.transform = ''; f.style.opacity = ''; }
    };
    f.addEventListener('pointerup', soltar); f.addEventListener('pointercancel', soltar);
    // Si se deslizó, no cuenta como toque (no abre el aviso).
    f.addEventListener('click', (e) => { if (mov) { e.preventDefault(); e.stopPropagation(); mov = false; } }, true);
    // La pista animada ("Desliza el aviso…") la pone barra.js (G43), 2 veces por equipo.
  }
  function avisosDeslizar() { document.querySelectorAll(XAV + ':not([data-cfx-desl])').forEach(deslizable); }
  // "Borrar todos": los avisos salen hacia el lado en cascada (la app lo llama después de confirmar).
  async function salirTodos() {
    const fs = [...document.querySelectorAll('.cfx-aviso-desl:not(.cfx-oc)')].filter((f) => f.offsetParent);
    await Promise.all(fs.map((f, i) => new Promise((ok) => setTimeout(() => irse(f, 1).then(ok), Math.min(i, 8) * 45))));
  }
  // ---------- Aviso emergente: llega un aviso con la app abierta → baja justo bajo la barra de arriba (G149), encima del contenido ----------
  let emerg = null;
  function emergente(o) {
    o = o || {};
    if (emerg) emerg.remove();
    const d = document.createElement('div'); d.className = 'cfx-emerg'; d.setAttribute('role', 'status');
    d.innerHTML = '<span class="cfx-emerg-ico">' + SVG_CAMPANA + '</span><div><b></b><small></small></div>';
    d.querySelector('b').textContent = String(o.titulo || 'Nuevo aviso').replace(/^🔔\s*/, ''); d.querySelector('small').textContent = o.cuerpo || '';
    // G149: baja DEBAJO de la barra de arriba (cabecera + pestañas fijas), no encima de ella.
    let bajo = 0;
    try { bajo = window.CFX_FIJO ? window.CFX_FIJO.arriba() : 0; } catch (e) { bajo = 0; }
    if (!bajo) { const h = document.querySelector('.cfx-cab') ? document.querySelector('.cfx-cab').closest('header') || document.querySelector('.cfx-cab') : document.querySelector('header'); const r = h && h.getClientRects().length ? h.getBoundingClientRect() : null; if (r && r.top < 40 && r.bottom > 0) bajo = Math.round(r.bottom); }
    if (bajo > 0 && bajo < innerHeight * 0.5) d.style.top = (bajo + 8) + 'px';
    document.body.appendChild(d); emerg = d;
    try { d.setAttribute('popover', 'manual'); d.showPopover(); } catch (e) { /* sin popover: igual queda arriba */ }
    const fuera = (dir) => { if (!d.isConnected) return; d.style.transition = 'transform .2s ease-in, opacity .2s'; d.style.transform = dir ? 'translateX(' + dir * 110 + '%)' : 'translateY(-130%)'; d.style.opacity = '0'; setTimeout(() => { d.remove(); if (emerg === d) emerg = null; }, 210); };
    const t = setTimeout(() => fuera(0), 5000);
    let x0 = null, y0 = 0, dx = 0, dy = 0;
    d.addEventListener('pointerdown', (e) => { x0 = e.clientX; y0 = e.clientY; dx = dy = 0; d.style.transition = 'none'; });
    d.addEventListener('pointermove', (e) => { if (x0 == null) return; dx = e.clientX - x0; dy = Math.min(0, e.clientY - y0); d.style.transform = 'translate(' + dx + 'px,' + dy + 'px)'; });
    d.addEventListener('pointerup', () => {
      if (x0 == null) return; x0 = null;
      if (Math.abs(dx) > 70 || dy < -30) { clearTimeout(t); return fuera(Math.abs(dx) > 70 ? Math.sign(dx) : 0); }
      d.style.transition = 'transform .2s'; d.style.transform = '';
      if (Math.abs(dx) < 6 && dy > -6) { clearTimeout(t); fuera(0); if (typeof o.abrir === 'function') o.abrir(); else { const c = document.querySelector('.cfx-cab [data-cfx-campana]'); if (c) c.click(); } }
    });
  }
  // ---------- Selectores de acción ("⭐ Premium…", "Acción…"): botón con flecha al centro que abre una hoja ----------
  // Elegir una opción cambia el <select> escondido y avisa "change": la app hace lo mismo que antes.
  const CHEV = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>';
  function selAccion() {
    document.querySelectorAll('select:not([data-cfx-sel])').forEach((sel) => {
      const o0 = sel.options[0];
      if (!o0 || sel.id || sel.name || o0.value !== '' || !/…\s*$/.test(o0.text) || sel.options.length < 2) return;  // solo selectores de acción, no campos de formulario
      sel.dataset.cfxSel = '1'; sel.classList.add('cfx-oc');
      const b = document.createElement('button'); b.type = 'button'; b.className = 'cfx-sel-btn';
      const t = o0.text.replace(/…\s*$/, '').trim();
      b.innerHTML = '<span></span>' + CHEV; b.querySelector('span').textContent = t; b.setAttribute('aria-label', t);
      sel.after(b);
      // G159: si lo elegido queda puesto (campo de un formulario), el botón lo muestra; si la app lo vuelve a "…", vuelve el título.
      const rotular = () => setTimeout(() => { const o = sel.selectedOptions[0]; b.querySelector('span').textContent = sel.value && o ? o.text : t; b.classList.toggle('on', !!sel.value); }, 0);
      sel.addEventListener('change', rotular);
      b.onclick = () => {
        const caja = dialogo('<h2></h2><div class="ca-cuerpo">' + [...sel.options].slice(1).map((o, i) => '<button type="button" class="ca-op' + (/quitar|eliminar|borrar|suspend/i.test(o.text) ? ' ca-mal' : '') + '" data-i="' + (i + 1) + '"><b></b></button>').join('') +
          '</div><div class="ca-pie"><button type="button" data-cerrar>Cancelar</button></div>');
        caja.querySelector('h2').textContent = t;
        caja.querySelectorAll('[data-i]').forEach((x) => { x.querySelector('b').textContent = sel.options[+x.dataset.i].text; x.onclick = () => { cerrar(); sel.value = sel.options[+x.dataset.i].value; sel.dispatchEvent(new Event('change', { bubbles: true })); rotular(); }; });
      };
    });
  }
  // ---------- Servidores en carrusel (Centro de Mando): una tarjeta por app, de lado, con el detalle que se despliega ----------
  // CFX_SERVIDORES.montar(el, [{ nombre, cargar: () => Promise<cfx_servidor()> }]). Abierto/cerrado vale para todas:
  // si deslizas con el detalle abierto, la siguiente ya viene abierta; si lo cierras, siguen chicas.
  function servidores(el, L) {
    const MB = (b) => (b / 1048576).toFixed(1).replace('.', ',') + ' MB';
    const hace = (f) => { if (!f) return 'nunca'; const m = Math.round((Date.now() - new Date(f)) / 60000); return m < 1 ? 'recién' : m < 60 ? 'hace ' + m + ' min' : m < 1440 ? 'hace ' + Math.round(m / 60) + ' h' : 'hace ' + Math.round(m / 1440) + ' d'; };
    let abierto = false;
    try { abierto = localStorage.getItem('cfx-srv-abierto') === '1'; } catch (e) { /* nada */ }
    el.innerHTML = '<div class="cfx-srv' + (abierto ? ' abierto' : '') + '"><div class="cfx-srv-pista">' + L.map((x, i) => '<div class="cfx-srv-c" data-i="' + i + '"><button type="button" class="cfx-srv-cab"><span class="cfx-srv-pt"></span><b></b><span class="cfx-srv-pc">…</span>' + CHEV + '</button>' +
      '<div class="cfx-srv-barra"><i></i></div><div class="cfx-srv-det"><div><p class="cfx-srv-res">Revisando…</p></div></div></div>').join('') + '</div><div class="cfx-srv-puntos">' + L.map((x, i) => '<i data-i="' + i + '"></i>').join('') + '</div></div>';
    const raiz = el.firstChild, pista = raiz.firstChild, puntos = [...raiz.querySelectorAll('.cfx-srv-puntos i')];
    L.forEach((x, i) => {
      const c = pista.children[i]; c.querySelector('b').textContent = x.nombre;
      Promise.resolve().then(x.cargar).then((u) => {
        const pc = Math.min(100, Math.round(u.db_bytes / u.limite_bytes * 100)), push = (u.tareas || []).filter((t) => /push|enviar|cola/i.test(t.nombre));
        const mal = push.some((t) => !t.activa || t.ok === false) || (u.tareas && u.tareas.length && !push.length);
        c.classList.add(pc > 80 || mal ? 'warn' : 'ok');
        c.querySelector('.cfx-srv-pc').textContent = pc + '%';
        c.querySelector('.cfx-srv-barra i').style.width = Math.max(2, pc) + '%';
        c.querySelector('.cfx-srv-det > div').innerHTML = '<p class="cfx-srv-res">' + MB(u.db_bytes) + ' de ' + MB(u.limite_bytes) + ' · ' + u.cuentas + ' cuentas</p>' +
          '<h4>Tareas automáticas</h4>' + ((u.tareas || []).length ? u.tareas.map((t) => '<div class="cfx-srv-f"><span>' + (t.activa && t.ok !== false ? '✅' : '⚠️') + ' ' + esc(t.nombre) + '</span><small>' + esc(t.activa ? hace(t.ultima) : 'pausada') + '</small></div>' +
            (t.ok === false && t.error ? '<small class="cfx-srv-err">' + esc(t.error) + '</small>' : '')).join('') : '<p class="cfx-srv-res">Sin tareas automáticas.</p>') +
          (u.tareas && !push.length ? '<small class="cfx-srv-err">No hay tarea de envío push: las notificaciones no salen al teléfono.</small>' : '') +
          '<h4>Lo que más pesa</h4>' + (u.tablas || []).map((t) => '<div class="cfx-srv-f"><span>' + esc(t.tabla) + '</span><small>' + MB(t.bytes) + ' · ' + t.filas + ' filas</small></div>').join('');
      }).catch((e) => {
        c.classList.add('warn'); c.querySelector('.cfx-srv-pc').textContent = '—';
        // Se muestra la causa real (antes todo error que nombraba cfx_servidor decía "se está actualizando" y escondía el problema).
        const m = (e && e.message) || '';
        const txt = /JWT|expired|permission denied|not authorized|sesi[oó]n|Solo el/i.test(m) ? 'Sin permiso: vuelve a conectar esta app en Apps (con tu cuenta de administrador).'
          : /PGRST202|Could not find the function|function public\.cfx_servidor.*does not exist/i.test(m) ? 'Su base aún no tiene esta función: se actualiza sola (máx. 10 min).'
          : m ? 'No respondió.' : 'Sin conexión.';
        c.querySelector('.cfx-srv-det > div').innerHTML = '<p class="cfx-srv-res">' + esc(txt) + '</p>' + (m ? '<small class="cfx-srv-err">' + esc(m.slice(0, 200)) + '</small>' : '');
      });
    });
    raiz.addEventListener('click', (ev) => {
      if (ev.target.closest('.cfx-srv-cab')) { abierto = !abierto; raiz.classList.toggle('abierto', abierto); try { localStorage.setItem('cfx-srv-abierto', abierto ? '1' : '0'); } catch (e) { /* nada */ } return; }
      const d = ev.target.closest('.cfx-srv-puntos i'); if (d) pista.children[+d.dataset.i].scrollIntoView({ behavior: 'smooth', inline: 'start', block: 'nearest' });
    });
    const marcar = () => { const i = Math.round(pista.scrollLeft / Math.max(1, pista.children[0].offsetWidth + 10)); puntos.forEach((p, j) => p.classList.toggle('on', j === i)); };
    pista.addEventListener('scroll', () => requestAnimationFrame(marcar), { passive: true }); marcar();
  }
  window.CFX_SERVIDORES = { montar: servidores };
  window.CFX_ANIM = { emergente, salirTodos, deslizar: avisosDeslizar };

  // ---------- Subir archivo: botón propio en español ("Subir foto") con vista previa cuadrada, en vez de "Choose File / No file chosen" ----------
  // El campo original sigue ahí (escondido): la app lo lee igual. data-nativo lo deja como estaba.
  const SVG_SUBIR = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 16V4M7 9l5-5 5 5M5 20h14"/></svg>';
  const SVG_CAM = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/></svg>';
  function archivos() {
    document.querySelectorAll('input[type=file]:not([data-cfx-arch]):not([data-nativo])').forEach((i) => {
      if (!i.offsetParent && getComputedStyle(i).position !== 'fixed') {
        // escondido por la app (tiene su propio botón) → no se toca; escondido porque su sección aún no se ve → se revisa después
        const cs = getComputedStyle(i); if (i.hidden || cs.display === 'none') i.dataset.cfxArch = '0';
        return;
      }
      const cs = getComputedStyle(i);
      if (+cs.opacity < 0.1 || cs.visibility === 'hidden' || i.offsetWidth < 20 || i.offsetHeight < 8) { i.dataset.cfxArch = '0'; return; }
      i.dataset.cfxArch = '1';
      const foto = /image/.test(i.accept || ''), cam = i.hasAttribute('capture');
      const w = document.createElement('div'); w.className = 'cfx-arch';
      w.innerHTML = '<button type="button" class="cfx-arch-b no-ico">' + (foto ? SVG_CAM : SVG_SUBIR) + '<span></span></button><span class="cfx-arch-n"></span>';
      w.querySelector('button span').textContent = cam ? 'Tomar foto' : foto ? (i.multiple ? 'Subir fotos' : 'Subir foto') : (i.multiple ? 'Subir archivos' : 'Subir archivo');
      i.after(w); i.classList.add('cfx-arch-in'); i.tabIndex = -1;
      w.querySelector('button').onclick = () => { if (!i.disabled) i.click(); };
      const n = w.querySelector('.cfx-arch-n');
      const pintar = () => {
        const L = [...(i.files || [])], v = w.querySelector('.cfx-arch-v'); if (v) { URL.revokeObjectURL(v.src); v.remove(); }
        n.textContent = L.length ? (L.length > 1 ? L.length + ' archivos' : L[0].name) : 'Ningún archivo elegido';
        if (L[0] && /^image\//.test(L[0].type)) { const img = document.createElement('img'); img.className = 'cfx-arch-v'; img.alt = ''; img.src = URL.createObjectURL(L[0]); w.insertBefore(img, n); }
      };
      i.addEventListener('change', pintar, true); pintar();
    });
  }
  // ---------- Letra mínima: nada de textos de 10–11 px (pills, "sin cuenta", pies) → 12 px ----------
  function letraMinima() {
    document.querySelectorAll('.pill, .tag, .chip, .badge, .etiqueta, small, footer, .pie, .hint, .nota, .sub, .muted, .meta, label, p, span').forEach((e) => {
      if (e.dataset.cfxL || !e.offsetParent || e.closest('nav.cfx-barra, .cfx-cab, svg, .cfx-av, .ic-e, [data-sin-letra]')) return;
      e.dataset.cfxL = '1';
      if (!e.textContent.trim() || e.children.length > 3) return;
      const f = parseFloat(getComputedStyle(e).fontSize); if (f && f < 12) e.style.setProperty('font-size', '12px', 'important');
    });
  }
  // Fechas y textos del navegador en español de Chile (el selector de fecha muestra dd-mm-aaaa).
  if (!/^es-CL$/i.test(document.documentElement.lang)) document.documentElement.lang = 'es-CL';
  let tTiras = 0;
  // G20: botones de un solo ícono (sin palabras) y casi cuadrados → redondos (.cfx-redondo en tema.css). La barra de abajo y el + no se tocan.
  const SOLO_IC = /^[\p{Extended_Pictographic}\u{FE0F}\u{200D}\s‹›←→✕×+−]*$/u;
  function redondos() {
    document.querySelectorAll('button:not(.cfx-redondo):not([data-cfx-cuadrado]), a.icon-btn:not(.cfx-redondo), header a:not(.cfx-redondo)').forEach((b) => {
      if (b.closest('.cfx-barra, nav.tabs, .cfx-pnl, .prods, .cfx-mh-grid') || b.classList.contains('cfx-mas') || !b.offsetParent) return;
      const t = (b.textContent || '').trim(); if (!SOLO_IC.test(t) || (!t && !b.querySelector('svg, img, .ico-svg'))) return;
      const w = b.offsetWidth, h = b.offsetHeight; if (!w || w > 56 || Math.abs(w - h) > 6) return;
      b.style.setProperty('--cfx-r', Math.max(w, h) + 'px'); b.classList.add('cfx-redondo'); // tamaño fijo: sin relleno no queda óvalo
    });
  }
  const pedirTiras = () => { clearTimeout(tTiras); tTiras = setTimeout(() => { separarBotones(); tiras(); avisosDeslizar(); selAccion(); cuentaEnMas(); archivos(); letraMinima(); redondos(); }, 120); };
  new MutationObserver(pedirTiras).observe(document.documentElement, { childList: true, subtree: true });
  addEventListener('resize', pedirTiras); addEventListener('hashchange', pedirTiras); pedirTiras();

  // ---------- Perfil común (igual en las 7 apps): foto y nombre · color y modo · avanzado (+ secciones propias) ----------
  // La app solo entrega cómo guarda (adaptador), igual que CFX_AJUSTES: window.CFX_PERFIL_APP = { guardar, clave, eliminar, … }.
  // Lo que la app no entrega lo pone BASE (este celular): foto local, color, modo, notificaciones (instalar.js).
  // Adaptador (todo opcional):
  //   nombre(), tituloNombre(), nombreFijo (texto: no se edita aquí), correo(), sub() · foto() (url o promesa) · guardarFoto(File | '' = quitar) · iconos [] · icono() · campos [{ k, t, v, tipo, ph, max }]
  //   guardar({ nombre, icono, ...campos }) (sin guardar: el nombre no se edita) · colores [hex | [nombre, hex]] · color() · guardarColor(c) · probarColor(c) · libre (color a gusto)
  //   modo() 'auto'|'claro'|'oscuro' · guardarModo(m) · pushActiva() · activarPush() · desactivarPush() · clave(nueva) · eliminar() (pide su propia confirmación) · puedeEliminar()
  //   bloqueo(que, valor) → texto si es Premium ('foto', 'icono', 'color', 'libre') · mejorar(texto) · arriba (html) · secciones [{ k, ico, t, d, abrir(zona) }]
  //   alGuardar() → después de cada cambio (p. ej. refrescar la cuenta)
  const PF = 'cfx-pf:';
  const lsL = (k) => { try { return localStorage.getItem(PF + k) || ''; } catch (e) { return ''; } };
  const lsG = (k, v) => { try { if (v) localStorage.setItem(PF + k, v); else localStorage.removeItem(PF + k); } catch (e) { /* lleno */ } };
  const HEX = /^#[0-9a-f]{6}$/i;
  function pintarModo(m) { const r = document.documentElement; if (m === 'claro' || m === 'oscuro') r.dataset.theme = m === 'claro' ? 'light' : 'dark'; else delete r.dataset.theme; }
  // ⚡ G185 d: al cambiar colores todo cambia AL TIRO (2 cuadros sin las transiciones de 0,2 s de cada botón). Si la rueda está abierta, ya está así.
  let yaT = 0;
  function alTiro() {
    const r = document.documentElement; if (document.querySelector('dialog.cfx-rd')) return;
    r.setAttribute('data-cfx-ya', ''); cancelAnimationFrame(yaT);
    yaT = requestAnimationFrame(() => { yaT = requestAnimationFrame(() => { if (!document.querySelector('dialog.cfx-rd')) r.removeAttribute('data-cfx-ya'); }); });
  }
  function pintarColor(c) {
    if (!HEX.test(c || '')) return;
    alTiro();
    const n = parseInt(c.slice(1), 16), l = (0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255)) / 255, r = document.documentElement.style;
    r.setProperty('--brand', c); r.setProperty('--marca', c); r.setProperty('--brand-ink', l > 0.62 ? '#0f172a' : '#ffffff');
    // G172: la barra del celular sigue el color real de arriba (pintarBarraCel), no el color de la app.
    pintarCols();  // G48: el + vuelve a quedar legible sobre el color nuevo
  }
  // ---------- G48 🎨 Colores a tu gusto: fondo, texto e íconos (también el + del centro) ----------
  // Por usuario, por app y por modo (claro y oscuro guardan los suyos). Siempre se ajustan solos para que se lean:
  // texto 4,5:1 sobre el fondo y las tarjetas; íconos 3:1 sobre las tarjetas; el + 3:1 sobre el color de la app.
  const COL_BASE = { claro: { fondo: '#f3f5f7', tarjeta: '#ffffff', texto: '#111827', mas: '#111827' }, oscuro: { fondo: '#0e1318', tarjeta: '#161d25', texto: '#e8edf2', mas: '#111827' } };
  const COL_PROPS = ['--cfx-fondo', '--cfx-tarjeta', '--cfx-campo', '--cfx-borde', '--cfx-texto', '--cfx-texto-2', '--cfx-icono', '--cfx-mas-ink', '--cfx-barra', '--cfx-barra-ink', '--cfx-barra-on', '--cfx-marca2'];
  const rgbDe = (c) => { const n = parseInt(c.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; };
  const hexDe = (a) => '#' + a.map((x) => Math.round(Math.max(0, Math.min(255, x))).toString(16).padStart(2, '0')).join('');
  const mezcla = (a, b, t) => { const x = rgbDe(a), y = rgbDe(b); return hexDe(x.map((v, i) => v + (y[i] - v) * t)); };
  const luz = (c) => { const [r, g, b] = rgbDe(c).map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
  const contraste = (a, b) => { const x = luz(a), y = luz(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
  // Acerca el color a negro o a blanco (lo que más se lea) hasta que se lea sobre todos los fondos dados.
  function legible(c, fondos, min) {
    const peor = (x) => Math.min(...fondos.map((f) => contraste(x, f)));
    if (peor(c) >= min) return c;
    const meta = peor('#000000') >= peor('#ffffff') ? '#000000' : '#ffffff';
    for (let t = 0.1; t < 1; t += 0.1) { const x = mezcla(c, meta, t); if (peor(x) >= min) return x; }
    return meta;
  }
  const esOscuro = () => {
    const r = document.documentElement, t = r.dataset.theme, k = r.className + ' ' + (document.body ? document.body.className : '');
    if (t === 'dark' || /(^|\s)(dark|oscuro)(\s|$)/.test(k)) return true;
    if (t === 'light' || /(^|\s)(light|claro)(\s|$)/.test(r.className)) return false;
    return matchMedia('(prefers-color-scheme: dark)').matches;
  };
  const colQuien = () => {
    try { for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i); if (/^sb-.*-auth-token$/.test(k)) { const u = (JSON.parse(localStorage.getItem(k)) || {}).user; if (u && u.id) return u.id; } } } catch (e) { /* sin almacenamiento */ }
    return 'yo';
  };
  const colLlave = (m) => 'cfx-col:' + location.pathname.replace(/index\.html$/, '') + ':' + colQuien() + ':' + m;
  const colLeer = (m) => { try { const g = JSON.parse(localStorage.getItem(colLlave(m)) || '{}') || {}; Object.keys(g).forEach((k) => { if (!HEX.test(g[k])) delete g[k]; }); return g; } catch (e) { return {}; } };
  const colGuardar = (m, g, quieto) => { try { if (Object.keys(g).length) localStorage.setItem(colLlave(m), JSON.stringify(g)); else localStorage.removeItem(colLlave(m)); } catch (e) { /* lleno */ } if (!quieto) peCambio(); };
  let colFirma = '';
  // Pinta los colores guardados del modo que se ve (o los de prueba mientras se elige). Devuelve true si alguno se ajustó para que se lea.
  function pintarCols(prueba) {
    const r = document.documentElement, st = r.style, m = esOscuro() ? 'oscuro' : 'claro', B = COL_BASE[m], g = prueba || colLeer(m);
    const marca = (st.getPropertyValue('--brand') || st.getPropertyValue('--marca') || getComputedStyle(r).getPropertyValue('--brand') || '#2563eb').trim();
    const firma = m + JSON.stringify(g) + marca;
    if (!prueba && firma === colFirma) return false;
    colFirma = prueba ? '' : firma; alTiro();
    let ajuste = false;
    // ⚡ G185 d: se arma lo nuevo y solo se escribe lo que cambió (cada cambio obliga a recalcular toda la página).
    const N = {}, pon = (k, v) => { N[k] = v; };
    const fondo = g.fondo || B.fondo, osc = luz(fondo) < 0.18, tarjeta = g.tarjeta || (g.fondo ? mezcla(fondo, '#ffffff', osc ? 0.07 : 0.72) : B.tarjeta);
    if (g.fondo || g.tarjeta) pon('--cfx-tarjeta', tarjeta);
    if (g.fondo) {
      pon('--cfx-fondo', fondo);
      pon('--cfx-campo', mezcla(fondo, '#ffffff', osc ? 0.11 : 0.45)); pon('--cfx-borde', osc ? mezcla(fondo, '#ffffff', 0.18) : mezcla(fondo, '#000000', 0.1));
    }
    if (g.fondo || g.texto || g.tarjeta) {
      const t0 = g.texto || COL_BASE[osc ? 'oscuro' : 'claro'].texto, t = legible(t0, [fondo, tarjeta], 4.5); if (g.texto && t !== t0) ajuste = true;
      pon('--cfx-texto', t); pon('--cfx-texto-2', legible(mezcla(t, tarjeta, 0.35), [fondo, tarjeta], 4.5));
    }
    if (g.icono) {
      const i = legible(g.icono, [tarjeta], 3); if (i !== g.icono) ajuste = true;
      pon('--cfx-icono', i);
    }
    // G61 f: 2º color (degradado) para botones de color y el +; se ajusta para que la letra del botón se lea.
    const tinta = (st.getPropertyValue('--brand-ink') || (HEX.test(marca) ? (luz(marca) > 0.36 ? '#0f172a' : '#ffffff') : '')).trim(), m2 = g.marca2 ? legible(g.marca2, [HEX.test(tinta) ? tinta : '#ffffff'], 3) : '';
    if (m2) { if (m2 !== g.marca2) ajuste = true; pon('--cfx-marca2', m2); }
    // G61 e: el + se calcula SIEMPRE al cargar (y cada vez que cambia el color de la app), no al primer toque.
    const bMas = HEX.test(marca) ? (m2 ? [marca, m2] : [marca]) : [];  // CM #9 (G203): el + va siempre del color de la app (también con Premium)
    // Despega #28 (G204): el color que ELIGES para el + se respeta. Antes se exigía 3:1 contra los DOS extremos del degradado
    // y cualquier color (hasta el blanco) terminaba plomo. Ahora se mide contra el centro del botón y solo se corrige si casi no se ve.
    const centro = bMas.length ? (bMas[1] ? mezcla(bMas[0], bMas[1], 0.5) : bMas[0]) : '';
    const masInk = !bMas.length ? g.icono || '#111827' : g.icono ? legible(g.icono, [centro], 1.6) : legible('#111827', bMas, 3);
    if (g.icono && masInk !== g.icono) ajuste = true;
    pon('--cfx-mas-ink', masInk);
    if (g.barra) {
      const ob = luz(g.barra) < 0.18, bi = legible(g.icono || (ob ? '#c4cdd6' : '#5b6472'), [g.barra], 4.5);
      pon('--cfx-barra', g.barra); pon('--cfx-barra-ink', bi); pon('--cfx-barra-on', HEX.test(marca) ? legible(marca, [g.barra], 3) : bi);
    }
    r.classList.toggle('cfx-col-fondo', !!g.fondo);  // G185: con fondo propio (o tema) se apaga el brillo del color de la app detrás
    r.classList.toggle('cfx-col-ico', !!g.icono); r.classList.toggle('cfx-col-barra', !!g.barra); r.classList.toggle('cfx-col-deg', !!m2);
    COL_PROPS.forEach((p) => { const v = N[p] || ''; if (st.getPropertyValue(p).trim() !== v) { if (v) st.setProperty(p, v); else st.removeProperty(p); } });
    if (document.body) degradar(); else pedirDeg();  // G198 #21: color y degradado en el MISMO cuadro
    return ajuste;
  }
  // Al cambiar de modo (claro/oscuro) o de color de la app, se pintan los colores de ese modo.
  // (Con la rueda abierta no: ella prueba los colores y al cerrar se pintan los guardados.)
  new MutationObserver(() => { if (!document.querySelector('dialog.cfx-rd')) pintarCols(); }).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme', 'class', 'style'] });
  // ⚡ G185 d: el degradado se revisa en el próximo cuadro (junto con el repintado del navegador: un solo cálculo de estilos).
  var degR = 0;  // var + function: se puede llamar antes de esta línea (pintarCols al cargar)
  function pedirDeg() { if (!degR) degR = requestAnimationFrame(() => { degR = 0; degradar(); }); }
  // G61 f: los botones pintados con el color de la app (y el +) llevan el degradado. Se revisa al cambiar la pantalla.
  // G198 #21: degradar(lista) revisa solo esos elementos (y lo de adentro): lo nuevo se pinta ANTES del primer cuadro, sin parpadeo.
  function degradar(lista) {
    const r = document.documentElement, on = r.classList.contains('cfx-col-deg');
    if (!on && !document.querySelector('[data-cfx-deg]')) return;  // ⚡ sin degradado y nada pintado: no hay nada que revisar
    const sel = on ? 'button,.btn,[role=button],header,.topbar,nav.cfx-barra>.cfx-mas>:first-child,[data-cfx-deg]' : '[data-cfx-deg]';
    let els;
    if (Array.isArray(lista)) {
      const U = new Set();
      lista.forEach((n) => { if (!n || n.nodeType !== 1 || !n.isConnected) return; if (n.matches(sel)) U.add(n); n.querySelectorAll(sel).forEach((x) => U.add(x)); });
      if (!U.size) return; els = [...U];
    } else els = [...document.querySelectorAll(sel)];
    const cs = getComputedStyle(r);
    const marcas = new Set(['--brand', '--marca'].map((v) => cs.getPropertyValue(v).trim()).filter((h) => HEX.test(h)).map((h) => 'rgb(' + rgbDe(h).join(', ') + ')'));
    // G181: se mira SIEMPRE el color de fondo real (background-color no lo tapa el degradado). Antes, una vez pintado quedaba
    //   pintado para siempre: al cambiar de pestaña/filtro todas las que tocaste seguían marcadas. Se lee sin la transición
    //   (si no, justo al tocar el color todavía va a medio camino y se pinta la opción anterior).
    const ya = document.documentElement.hasAttribute('data-cfx-ya');  // ⚡ G185 d: ya sin transiciones → no se toca cada botón
    const tr = ya || !on ? null : els.map((e) => { const v = e.style.transition; e.style.transition = 'none'; return v; });
    const fondos = on ? els.map((e) => getComputedStyle(e).backgroundColor) : [];
    if (tr) els.forEach((e, i) => { e.style.transition = tr[i]; });
    els.forEach((e, i) => {
      const si = on && marcas.has(fondos[i]);
      if (si && !e.dataset.cfxDeg) { e.dataset.cfxDeg = '1'; e.style.setProperty('background-image', 'linear-gradient(135deg,var(--brand,var(--marca,#2563eb)),var(--cfx-marca2))', 'important'); }
      else if (!si && e.dataset.cfxDeg) { delete e.dataset.cfxDeg; e.style.removeProperty('background-image'); }
    });
  }
  // G172 📱 La barra del celular (hora/batería) toma el color REAL de lo que está arriba en la pantalla (la cabecera o el fondo),
  // así no queda una franja de otro color al elegir colores o modo. (Reemplaza G61 b: antes quedaba fijo el color de cada app.)
  const rgbaDe = (t) => {
    let m = /^rgba?\(\s*([\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)(?:\s*[,/]\s*([\d.]+%?))?/.exec(t || '');
    if (m) return [+m[1], +m[2], +m[3], m[4] == null ? 1 : /%$/.test(m[4]) ? parseFloat(m[4]) / 100 : +m[4]];
    m = /^color\(srgb\s+([\d.e-]+)\s+([\d.e-]+)\s+([\d.e-]+)(?:\s*\/\s*([\d.]+%?))?/.exec(t || '');
    if (m) return [m[1] * 255, m[2] * 255, m[3] * 255, m[4] == null ? 1 : /%$/.test(m[4]) ? parseFloat(m[4]) / 100 : +m[4]];
    return null;
  };
  // Color de un elemento ya mezclado con lo que tiene detrás (cabeceras semitransparentes).
  function colorVisto(e) {
    const capas = [];
    for (let x = e; x && x.nodeType === 1; x = x.parentElement) { const c = rgbaDe(getComputedStyle(x).backgroundColor); if (c && c[3] > 0) { capas.push(c); if (c[3] >= 1) break; } }
    let r = [255, 255, 255];
    if (!capas.length || capas[capas.length - 1][3] < 1) { const b = rgbaDe(getComputedStyle(document.body || document.documentElement).backgroundColor); if (b && b[3] > 0) r = b.slice(0, 3); else if (esOscuro()) r = [14, 19, 24]; }
    for (let i = capas.length - 1; i >= 0; i--) { const c = capas[i]; r = r.map((v, j) => v + (c[j] - v) * c[3]); }
    return hexDe(r);
  }
  function pintarBarraCel() {
    const m = document.querySelector('meta[name="theme-color"]'); if (!m || !document.body) return;
    const cab = [...document.querySelectorAll('.cfx-cab-h')].find((h) => { if (h.closest('[hidden]')) return false; const q = h.getBoundingClientRect(); return q.height > 0 && q.top <= 4 && q.bottom > 4; });
    const c = colorVisto(cab || document.body);
    if (m.content !== c) m.content = c;
  }
  let celT = 0;
  const pedirBarraCel = () => { clearTimeout(celT); celT = setTimeout(pintarBarraCel, 120); };
  new MutationObserver(pedirBarraCel).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme', 'class', 'style'], childList: true, subtree: true });
  addEventListener('scroll', pedirBarraCel, { passive: true }); addEventListener('hashchange', pedirBarraCel); addEventListener('pageshow', pedirBarraCel);
  try { matchMedia('(prefers-color-scheme: dark)').addEventListener('change', pedirBarraCel); } catch (e) { /* navegador viejo */ }
  pedirBarraCel();
  // G181: también cuando un botón cambia de clase (on/alt al elegir pestaña), para que el degradado se mueva a la elegida.
  // G198 #21: al tiro (el observador corre antes de pintar) y solo sobre lo que cambió: navegar o tocar un menú ya no
  //   muestra primero el color liso y después el degradado.
  new MutationObserver((ms) => {
    if (!document.documentElement.classList.contains('cfx-col-deg')) return;
    const L = [];
    ms.forEach((m) => { if (m.type === 'attributes') L.push(m.target); else m.addedNodes.forEach((n) => { if (n.nodeType === 1) L.push(n); }); });
    if (L.length) degradar(L);
  }).observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ['class'] });
  if (document.body) new MutationObserver(() => pintarCols()).observe(document.body, { attributes: true, attributeFilter: ['class'] });
  try { matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => pintarCols()); } catch (e) { /* navegador viejo */ }
  window.CFX_COLORES = { pintar: pintarCols, leer: colLeer, guardar: colGuardar, oscuro: esOscuro, legible, contraste, degradar };
  // ---------- G185 🎨 Rueda de colores PROPIA (reemplaza el selector de Google/Chrome en las 6 apps) ----------
  // CFX_RUEDA.abrir({ color, titulo, deg, alProbar(color, deg) }) → { color, deg } o null (cancelar).
  //   deg: undefined = sin opción de degradado · '' = degradado apagado · '#hex' = degradado con ese 2º color (se elige ABAJO).
  // Además, cualquier <input type="color"> de las apps abre esta rueda en vez del selector del navegador (data-cfx-nativo = el del navegador).
  const RD_REC = 'cfx-rueda-rec';
  const RD_LISTOS = [
    ['vivos', 'Vivos', ['#dc2626', '#ea580c', '#d97706', '#ca8a04', '#65a30d', '#16a34a', '#059669', '#0d9488', '#0891b2', '#0284c7', '#2563eb', '#4f46e5', '#7c3aed', '#9333ea', '#c026d3', '#db2777', '#e11d48', '#f43f5e']],
    ['pastel', 'Pastel', ['#fca5a5', '#fdba74', '#fcd34d', '#fde68a', '#bef264', '#86efac', '#6ee7b7', '#5eead4', '#67e8f9', '#7dd3fc', '#93c5fd', '#a5b4fc', '#c4b5fd', '#d8b4fe', '#f0abfc', '#f9a8d4', '#fda4af', '#e9d5ff']],
    ['oscuros', 'Oscuros', ['#7f1d1d', '#7c2d12', '#78350f', '#713f12', '#365314', '#14532d', '#064e3b', '#134e4a', '#164e63', '#0c4a6e', '#1e3a8a', '#312e81', '#4c1d95', '#581c87', '#701a75', '#831843', '#881337', '#0f172a']],
    ['neutros', 'Neutros', ['#000000', '#111827', '#1f2937', '#374151', '#4b5563', '#6b7280', '#9ca3af', '#d1d5db', '#334155', '#475569', '#64748b', '#94a3b8', '#3f3f46', '#52525b', '#78716c', '#a8a29e', '#e5e7eb', '#ffffff']],
    ['tierra', 'Tierra', ['#78350f', '#92400e', '#a16207', '#b45309', '#c2410c', '#9a3412', '#854d0e', '#a3a3a3', '#57534e', '#6b4f3a', '#8b5e3c', '#a0522d', '#c08457', '#d2b48c', '#556b2f', '#6b8e23', '#808000', '#2f4f4f']]];
  const hsvDe = (c) => { const [r, g, b] = rgbDe(c).map((x) => x / 255), M = Math.max(r, g, b), c2 = M - Math.min(r, g, b);
    let h = 0; if (c2) h = M === r ? ((g - b) / c2) % 6 : M === g ? (b - r) / c2 + 2 : (r - g) / c2 + 4;
    return [(h * 60 + 360) % 360, M ? c2 / M : 0, M]; };
  const hexHsv = (h, s, v) => { const f = (n) => { const k = (n + h / 60) % 6; return (v - v * s * Math.max(0, Math.min(k, 4 - k, 1))) * 255; }; return hexDe([f(5), f(3), f(1)]); };
  let rdCss = null;
  function rdEstilo() {
    if (rdCss) return; rdCss = document.createElement('style');
    rdCss.textContent = 'dialog.cfx-rd{position:fixed;inset:0;z-index:2147483000;display:flex;align-items:flex-end;justify-content:center;border:0;margin:0;padding:0 0 env(safe-area-inset-bottom);width:auto;height:auto;max-width:none;max-height:none;' +
      'background:rgba(8,12,24,.55);color:inherit;overflow:visible;font-family:var(--cfx-letra,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif)}dialog.cfx-rd::backdrop{background:transparent}' +
      '.cfx-rd-c{box-sizing:border-box;width:100%;max-width:440px;max-height:calc(100dvh - 12px);overflow:auto;padding:14px 16px 16px;border-radius:22px 22px 0 0;background:var(--cfx-tarjeta,#fff);color:var(--cfx-texto,#111827);' +
      'border:1px solid var(--cfx-borde,#dce3ea);border-bottom:0;box-shadow:0 -12px 40px -12px rgba(0,0,0,.45);display:flex;flex-direction:column;gap:12px}' +
      '.cfx-rd-c>b{font-size:16px}.cfx-rd-c label{font-size:12px;font-weight:700;letter-spacing:.05em;text-transform:uppercase;color:var(--cfx-texto-2,#5b6472);margin:0}' +
      '.cfx-rd-w{position:relative;width:min(260px,72vw);aspect-ratio:1;margin:0 auto;touch-action:none;cursor:crosshair}.cfx-rd-w canvas{width:100%;height:100%;display:block;border-radius:50%;box-shadow:0 6px 22px rgba(0,0,0,.18)}' +
      '.cfx-rd-osc{position:absolute;inset:0;border-radius:50%;background:#000;opacity:0;pointer-events:none}' +
      '.cfx-rd-pin{position:absolute;width:26px;height:26px;margin:-13px 0 0 -13px;border-radius:50%;border:3px solid #fff;box-shadow:0 0 0 1.5px rgba(0,0,0,.45),0 3px 10px rgba(0,0,0,.35);pointer-events:none}' +
      '.cfx-rd-v{width:100%;height:28px;margin:0;-webkit-appearance:none;appearance:none;border-radius:99px;outline:none;box-shadow:inset 0 0 0 1px rgba(127,127,127,.35)}' +
      '.cfx-rd-v::-webkit-slider-thumb{-webkit-appearance:none;width:28px;height:28px;border-radius:50%;background:#fff;border:3px solid #fff;box-shadow:0 0 0 1.5px rgba(0,0,0,.45),0 2px 8px rgba(0,0,0,.3)}' +
      '.cfx-rd-v::-moz-range-thumb{width:22px;height:22px;border-radius:50%;background:#fff;border:3px solid #fff;box-shadow:0 0 0 1.5px rgba(0,0,0,.45)}' +
      '.cfx-rd-f{display:flex;align-items:center;gap:12px}.cfx-rd-mu{flex:none;width:52px;height:52px;border-radius:50%;box-shadow:0 0 0 3px var(--cfx-tarjeta,#fff),0 0 0 4.5px var(--cfx-borde,#dce3ea)}' +
      '.cfx-rd-hex{flex:1;min-width:0;box-sizing:border-box;padding:12px;border-radius:12px;border:1.5px solid var(--cfx-borde,#dce3ea);background:var(--cfx-campo,#f7f9fb);color:inherit;font:600 16px ui-monospace,monospace;text-transform:uppercase}' +
      '.cfx-rd-fil{display:flex;gap:6px;overflow-x:auto;margin:0 0 8px;padding:2px 0 4px;scrollbar-width:none}.cfx-rd-fil::-webkit-scrollbar{display:none}' +
      '.cfx-rd-fil button{flex:0 0 auto;min-height:34px;padding:0 12px;border-radius:99px;border:1.5px solid var(--cfx-borde,#dce3ea);background:transparent;color:inherit;font:inherit;font-size:13px;font-weight:600;cursor:pointer}' +
      '.cfx-rd-fil button.on{background:var(--brand,var(--marca,#2563eb));border-color:transparent;color:#fff}.cfx-rd-lis{gap:8px}' +
      '.cfx-rd-rec{display:flex;flex-wrap:wrap;gap:10px}.cfx-rd-rec button{box-sizing:border-box!important;width:40px!important;height:40px!important;min-width:0!important;min-height:0!important;max-width:40px!important;max-height:40px!important;flex:0 0 40px!important;align-self:center;aspect-ratio:1;margin:0!important;padding:0!important;font-size:0!important;line-height:0!important;border-radius:50%!important;border:3px solid var(--cfx-tarjeta,#fff)!important;box-shadow:0 0 0 1.5px var(--cfx-borde,#dce3ea);cursor:pointer}' +
      '.cfx-rd-2{display:grid;grid-template-columns:1fr 1fr;gap:8px}.cfx-rd-2 button{display:flex;align-items:center;justify-content:center;gap:8px;min-height:46px;padding:6px 8px;border-radius:14px;cursor:pointer;' +
      'background:var(--cfx-campo,#f1f4f7);color:var(--cfx-texto,#111827);border:1.5px solid var(--cfx-borde,#dce3ea);font:700 13.5px/1.2 inherit}' +
      '.cfx-rd-2 button.on{border-color:var(--cfx-texto,#111827);box-shadow:0 0 0 1.5px var(--cfx-texto,#111827)}.cfx-rd-2 i{flex:none;width:20px;height:20px;border-radius:50%;box-shadow:inset 0 0 0 1px rgba(0,0,0,.2)}' +
      '.cfx-rd-b{display:flex;gap:10px}.cfx-rd-b button{flex:1;min-height:48px;border-radius:14px;border:0;font:inherit;font-weight:700;font-size:15px;cursor:pointer}' +
      '.cfx-rd-no{background:var(--cfx-campo,#f1f4f7);color:var(--cfx-texto,#111827);border:1px solid var(--cfx-borde,#dce3ea)!important}.cfx-rd-si{color:#fff}' +
      '[hidden].cfx-rd-2{display:none}@media (min-width:700px){dialog.cfx-rd{align-items:center}.cfx-rd-c{border-radius:22px;border-bottom:1px solid var(--cfx-borde,#dce3ea)}}';
    (document.head || document.documentElement).appendChild(rdCss);
  }
  const rdRecLeer = () => { try { return (JSON.parse(localStorage.getItem(RD_REC) || '[]') || []).filter((c) => HEX.test(c)).slice(0, 10); } catch (e) { return []; } };
  const rdRecSumar = (c) => { try { localStorage.setItem(RD_REC, JSON.stringify([c].concat(rdRecLeer().filter((x) => x !== c)).slice(0, 10))); } catch (e) { /* lleno */ } };
  // La rueda a brillo completo, dibujada una sola vez por sesión (sin pasar por texto: mucho más rápido).
  let rdCache = null;
  function rdRueda() {
    if (rdCache) return rdCache;
    const S = Math.round(260 * Math.min(2, window.devicePixelRatio || 1)), R = S / 2, c = document.createElement('canvas'); c.width = c.height = S;
    const x2 = c.getContext('2d'), im = x2.createImageData(S, S), d = im.data, K = 6 / (2 * Math.PI);
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
      const dx = x - R + 0.5, dy = y - R + 0.5, r = Math.sqrt(dx * dx + dy * dy); if (r > R) continue;
      const sa = Math.min(1, r / (R - 1)), h = ((Math.atan2(dy, dx) + 2 * Math.PI) % (2 * Math.PI)) * K, o = (y * S + x) * 4;
      for (let j = 0; j < 3; j++) { const k = ((5 - 2 * j) + h) % 6; d[o + j] = 255 * (1 - sa * Math.max(0, Math.min(k, 4 - k, 1))); }
      d[o + 3] = r > R - 1 ? Math.round(255 * (R - r)) : 255;
    }
    x2.putImageData(im, 0, 0); rdCache = c; return c;
  }
  // Mientras la rueda está abierta, la app de atrás cambia de color al tiro (sin las transiciones de 0,2 s de cada botón).
  const vivo = (on) => { const r = document.documentElement; if (on) r.setAttribute('data-cfx-ya', ''); else r.removeAttribute('data-cfx-ya'); };
  function rueda(op) {
    op = op || {}; rdEstilo();
    const conDeg = op.deg !== undefined && op.deg !== null;
    const cols = [HEX.test(op.color || '') ? op.color.toLowerCase() : '#2563eb', HEX.test(op.deg || '') ? op.deg.toLowerCase() : ''];
    let degOn = conDeg && !!cols[1], idx = 0, hsv = hsvDe(cols[0]);
    if (!cols[1]) cols[1] = hexHsv((hsv[0] + 40) % 360, Math.max(0.45, hsv[1]), Math.max(0.55, hsv[2]));
    return new Promise((fin) => {
      const antes = document.activeElement, v = document.createElement('dialog'); v.className = 'cfx-rd';
      v.innerHTML = '<div class="cfx-rd-c" role="dialog" aria-modal="true" aria-label="' + esc(op.titulo || 'Elige un color') + '"><b>🎨 ' + esc(op.titulo || 'Elige un color') + '</b>' +
        (conDeg ? '<div class="cfx-rd-2" data-rd-tabs' + (degOn ? '' : ' hidden') + '><button type="button" data-rd-t="0" class="on"><i></i>Principal</button><button type="button" data-rd-t="1"><i></i>2º color</button></div>' : '') +
        '<div class="cfx-rd-w"><canvas aria-label="Rueda de colores: toca o arrastra"></canvas><span class="cfx-rd-osc"></span><span class="cfx-rd-pin"></span></div>' +
        '<label for="cfxRdV">Brillo</label><input id="cfxRdV" class="cfx-rd-v" type="range" min="0" max="100" step="1">' +
        '<div class="cfx-rd-f"><span class="cfx-rd-mu"></span><input class="cfx-rd-hex" maxlength="7" spellcheck="false" autocomplete="off" aria-label="Código del color (#RRGGBB)"></div>' +
        '<div data-rd-rec></div><div data-rd-listos></div>' +
        (conDeg ? '<label>Degradado</label><div class="cfx-rd-2" data-rd-deg><button type="button" data-rd-d="0">▬ Sin degradado</button><button type="button" data-rd-d="1">🌈 Con degradado</button></div>' : '') +
        '<div class="cfx-rd-b"><button type="button" class="cfx-rd-no">Cancelar</button><button type="button" class="cfx-rd-si">✅ Usar este color</button></div></div>';
      const q = (s) => v.querySelector(s), cv = q('canvas'), pin = q('.cfx-rd-pin'), vr = q('.cfx-rd-v'), hx = q('.cfx-rd-hex'), mu = q('.cfx-rd-mu'), si = q('.cfx-rd-si');
      // ⚡ G185 d: la rueda se dibuja UNA vez (queda guardada para las próximas) y el brillo es una capa negra encima: mover el brillo no redibuja nada.
      const S = rdRueda(), osc = q('.cfx-rd-osc'); cv.width = cv.height = S.width; cv.getContext('2d').drawImage(S, 0, 0);
      let pend = 0, ult = 0, cola = 0;
      // La app de atrás se prueba como máximo cada 120 ms (y siempre al soltar): el dedo y la rueda van a 60 cuadros por segundo.
      const probarYa = () => { clearTimeout(cola); cola = 0; ult = performance.now(); try { op.alProbar(cols[0], degOn ? cols[1] : ''); } catch (e) { /* la app no pudo probar */ } };
      const probarLuego = (ahora) => { if (!op.alProbar) return; if (ahora) return probarYa(); const f = 120 - (performance.now() - ult); if (f <= 0) probarYa(); else if (!cola) cola = setTimeout(probarYa, f); };
      function pintar(probar) {
        const c = hexHsv(hsv[0], hsv[1], hsv[2]); cols[idx] = c; osc.style.opacity = String(1 - hsv[2]);
        const a = hsv[0] * Math.PI / 180; pin.style.left = (50 + Math.cos(a) * hsv[1] * 50) + '%'; pin.style.top = (50 + Math.sin(a) * hsv[1] * 50) + '%'; pin.style.background = c;
        vr.value = Math.round(hsv[2] * 100); vr.style.background = 'linear-gradient(90deg,#000,' + hexHsv(hsv[0], hsv[1], 1) + ')';
        if (document.activeElement !== hx) hx.value = c.toUpperCase();
        const fondo = degOn ? 'linear-gradient(135deg,' + cols[0] + ',' + cols[1] + ')' : cols[0];
        mu.style.background = fondo; si.style.background = fondo; si.style.color = legible('#ffffff', [cols[0]].concat(degOn ? [cols[1]] : []), 3);
        v.querySelectorAll('[data-rd-t] i').forEach((i, k) => { i.style.background = cols[k]; });
        if (probar !== false) probarLuego(probar === true);
      }
      const rec = () => { const L = rdRecLeer(), c = q('[data-rd-rec]'); c.innerHTML = L.length ? '<label>Últimos que usaste</label><div class="cfx-rd-rec">' + L.map((x) => '<button type="button" data-rd-c="' + esc(x) + '" style="background:' + esc(x) + '" aria-label="' + esc(x) + '"></button>').join('') + '</div>' : ''; };
      // G196 · BiciTaller #15 🎨 Colores listos con filtros (vivos, pastel, oscuros, neutros, tierra): un toque y queda puesto.
      let fil = 'vivos';
      const listos = () => { const c = q('[data-rd-listos]'); c.innerHTML = '<label>Colores listos</label><div class="cfx-rd-fil" role="group" aria-label="Filtrar colores">' +
        RD_LISTOS.map(([k, t]) => '<button type="button" data-rd-f="' + k + '" aria-pressed="' + (k === fil) + '" class="' + (k === fil ? 'on' : '') + '">' + t + '</button>').join('') + '</div>' +
        '<div class="cfx-rd-rec cfx-rd-lis">' + RD_LISTOS.find((x) => x[0] === fil)[2].map((x) => '<button type="button" data-rd-c="' + x + '" style="background:' + x + '" aria-label="' + x + '"></button>').join('') + '</div>'; };
      const tab = (k) => { idx = k; hsv = hsvDe(cols[k]); v.querySelectorAll('[data-rd-t]').forEach((b) => b.classList.toggle('on', +b.dataset.rdT === k)); pintar(false); };
      const degPoner = (on) => { degOn = on; const t = q('[data-rd-tabs]'); if (t) t.hidden = !on; v.querySelectorAll('[data-rd-d]').forEach((b) => b.classList.toggle('on', (b.dataset.rdD === '1') === on)); if (!on && idx) { tab(0); probarLuego(true); } else pintar(true); };
      // Al arrastrar se junta todo en un cuadro (requestAnimationFrame): nunca más de un repintado por cuadro.
      let ev0 = null, caja = null;
      const tocar = (e) => { ev0 = e; if (!pend) pend = requestAnimationFrame(() => { pend = 0; const x = ev0; if (!x) return; const b = caja || cv.getBoundingClientRect(), dx = x.clientX - b.left - b.width / 2, dy = x.clientY - b.top - b.height / 2, R = b.width / 2;
        hsv[0] = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360; hsv[1] = Math.min(1, Math.sqrt(dx * dx + dy * dy) / R); if (hsv[2] < 0.15) { hsv[2] = 0.85; } pintar(); }); };
      const w = q('.cfx-rd-w');
      let arr = false;
      w.addEventListener('pointerdown', (e) => { e.preventDefault(); arr = true; caja = cv.getBoundingClientRect(); try { w.setPointerCapture(e.pointerId); } catch (x) { /* nada */ } tocar(e); });
      w.addEventListener('pointermove', (e) => { if (arr) tocar(e); });
      ['pointerup', 'pointercancel', 'lostpointercapture'].forEach((t) => w.addEventListener(t, () => { if (arr) { arr = false; caja = null; setTimeout(() => probarLuego(true), 20); } }));
      vr.oninput = () => { hsv[2] = +vr.value / 100; pintar(); };
      vr.onchange = () => probarLuego(true);
      hx.oninput = () => { let t = hx.value.trim(); if (t[0] !== '#') t = '#' + t; if (HEX.test(t)) { hsv = hsvDe(t.toLowerCase()); pintar(true); } };
      hx.onblur = () => { hx.value = cols[idx].toUpperCase(); };
      function cerrar(r) { document.removeEventListener('keydown', tecla, true); cancelAnimationFrame(pend); clearTimeout(cola); vivo(false); try { v.close(); } catch (e) { /* nada */ } v.remove(); try { if (antes && antes.focus) antes.focus({ preventScroll: true }); } catch (e) { /* nada */ } fin(r); }
      function tecla(e) { if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); cerrar(null); } else if (e.key === 'Enter' && document.activeElement === hx) { e.preventDefault(); si.click(); } }
      v.addEventListener('click', (e) => {
        if (e.target === v) return cerrar(null);
        const b = e.target.closest('button'); if (!b) return; e.preventDefault(); e.stopPropagation();
        if (b === si) { rdRecSumar(cols[0]); if (degOn) rdRecSumar(cols[1]); return cerrar({ color: cols[0], deg: conDeg ? (degOn ? cols[1] : '') : undefined }); }
        if (b.classList.contains('cfx-rd-no')) return cerrar(null);
        if (b.dataset.rdF) { fil = b.dataset.rdF; return listos(); }
        if (b.dataset.rdC) { hsv = hsvDe(b.dataset.rdC); return pintar(true); }
        if (b.dataset.rdT) return tab(+b.dataset.rdT);
        if (b.dataset.rdD) { degPoner(b.dataset.rdD === '1'); if (degOn) tab(1); }
      });
      v.addEventListener('cancel', (e) => { e.preventDefault(); cerrar(null); });
      document.addEventListener('keydown', tecla, true);
      document.body.appendChild(v); try { v.showModal(); } catch (e) { v.setAttribute('open', ''); }
      vivo(true); rec(); listos(); if (conDeg) degPoner(degOn); pintar(false);
    });
  }
  // Toda caja de color de las apps (Perfil del taller, fichas, etc.) abre la rueda propia, no la de Google.
  document.addEventListener('click', (ev) => {
    const i = ev.target && ev.target.closest ? ev.target.closest('input[type=color]') : null;
    if (!i || ev.defaultPrevented || i.disabled || i.hasAttribute('data-cfx-nativo')) return;
    ev.preventDefault();
    const antes = i.value, avisar = (t) => i.dispatchEvent(new Event(t, { bubbles: true }));
    rueda({ color: antes, titulo: i.getAttribute('aria-label') || i.title || 'Elige un color', alProbar: (c) => { i.value = c; avisar('input'); } })
      .then((r) => { if (r) { i.value = r.color; avisar('input'); avisar('change'); } else if (i.value !== antes) { i.value = antes; avisar('input'); } colFirma = ''; pintarCols(); });
  });
  window.CFX_RUEDA = { abrir: rueda, hsv: hsvDe, hex: hexHsv };
  // ---------- G87 G 🔤 Letra a tu gusto: tamaño (rango leve) y grosor. Por usuario y por app, en este celular ----------
  // Tamaño: zoom de toda la pantalla (íconos y cajas crecen juntos: todo sigue cuadrado y centrado). 112 % máx → en 360 px queda ≥ 320 px.
  // Grosor (de fábrica: delgada, más legible): se reescriben los pesos de las hojas de estilo (delgada: 800/900→700, 700→600 · gruesa: +100). "Aprende": si la persona
  // agranda con los dedos varias veces, sugiere subir la letra (una sola vez).
  // G143: el tamaño agranda SOLO EL TEXTO (se reescriben los font-size de las hojas), ya no toda la pantalla con zoom. El grosor se nota de verdad
  // porque la letra es variable (todos los grosores): delgada −100, gruesa +100. 🔤 Tipo de letra: 5 modernas + la del celular, iguales en las 7 apps.
  const LT_TAM = [90, 95, 100, 106, 112, 118, 125], LT_GROS = [['delgada', 'Aa', 'Delgada'], ['normal', 'Aa', 'Normal'], ['gruesa', 'Aa', 'Gruesa']];
  const LT_SIS = 'system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif';
  const LT_FAM = [['inter', 'Inter', '"CFX Inter"'], ['roboto', 'Roboto', '"CFX Roboto"'], ['opensans', 'Open Sans', '"CFX Open Sans"'], ['montserrat', 'Montserrat', '"CFX Montserrat"'], ['nunito', 'Nunito', '"CFX Nunito"'], ['sistema', 'Del celular', '']];
  const ltFam = (k) => LT_FAM.find((x) => x[0] === k) || LT_FAM[0];
  const ltLlave = () => 'cfx-letra:' + location.pathname.replace(/index\.html$/, '') + ':' + colQuien();
  const ltLeer = () => { let g; try { g = JSON.parse(localStorage.getItem(ltLlave()) || '{}') || {}; } catch (e) { g = {}; } return { t: LT_TAM.includes(+g.t) ? +g.t : 100, g: ['normal', 'gruesa'].includes(g.g) ? g.g : 'delgada', f: ltFam(g.f)[0], s: g.s || 0 }; };
  const ltGuardar = (n, quieto) => { try { localStorage.setItem(ltLlave(), JSON.stringify(n)); } catch (e) { /* lleno */ } if (!quieto) peCambio(); };
  let ltFirma = '';
  function ltPeso(w, g) {
    const n = w === 'bold' ? 700 : w === 'normal' ? 400 : parseInt(w, 10); if (!n || g === 'normal') return 0;
    if (g === 'delgada') return n >= 500 ? n - 100 : 0;  // el texto común (400) no baja: se sigue leyendo bien
    return n >= 400 && n < 900 ? n + 100 : 0;
  }
  const LT_FS = /^\s*(?:(?:italic|oblique|small-caps|normal|bold|bolder|lighter|\d00)\s+)*([\d.]+)px\b/;
  function ltReglas(lista, L, out) {
    const f = L.t / 100, g = L.g;
    for (const r of lista) {
      if (r.cssRules && r.media) { const d = []; ltReglas(r.cssRules, L, d); if (d.length) out.push('@media ' + r.media.mediaText + '{' + d.join('') + '}'); continue; }
      if (!r.selectorText || !r.style) continue;
      // "font: 800 11px var(--x)" (con var) deja fontWeight y fontSize vacíos: se leen del atajo.
      const atajo = r.style.getPropertyValue('font') || '', pr = (k) => r.style.getPropertyPriority(k) || r.style.getPropertyPriority('font') ? '!important' : '';
      const fw = r.style.fontWeight || ((/^\s*(?:(?:italic|oblique|small-caps|normal)\s+)*(\d00|bold)\b/.exec(atajo) || [])[1]);
      const w = fw && ltPeso(fw, g);
      const px = f !== 1 && (parseFloat((/^([\d.]+)px$/.exec(r.style.fontSize || '') || [])[1]) || parseFloat((LT_FS.exec(atajo) || [])[1]));
      const d = (w ? 'font-weight:' + w + pr('font-weight') + ';' : '') + (px ? 'font-size:' + Math.round(px * f * 10) / 10 + 'px' + pr('font-size') + ';' : '');
      if (d) out.push(':is(' + r.selectorText + '):where(:root.cfx-lt *){' + d + '}');
    }
  }
  function ltGrosor(L) {
    let st = document.getElementById('cfx-grosor');
    if (L.g === 'normal' && L.t === 100) { if (st) st.textContent = ''; return; }
    const out = [];
    for (const s of document.styleSheets) { if (s.ownerNode && s.ownerNode.id === 'cfx-grosor') continue; try { ltReglas(s.cssRules, L, out); } catch (e) { /* hoja de otro sitio */ } }
    const raiz = ':root.cfx-lt', g = L.g;
    if (L.t !== 100) out.push(raiz + '{font-size:' + L.t + '%}' + raiz + ' body{font-size:' + Math.round(16 * L.t) / 100 + 'px}');
    if (g !== 'normal') {
      const P = g === 'delgada' ? [[9, 800], [8, 700], [7, 600], [6, 500], [5, 400]] : [[8, 900], [7, 800], [6, 700], [5, 600], [4, 500]];
      out.push(P.map(([d, w]) => raiz + ' [style*="font-weight:' + d + '00"],' + raiz + ' [style*="font-weight: ' + d + '00"]{font-weight:' + w + '!important}').join(''));
      out.push(g === 'gruesa' ? raiz + ' body{font-weight:500}' + raiz + ' :is(b,strong,th,h1,h2,h3,h4,h5,h6){font-weight:800}' : raiz + ' :is(b,strong,th,h1,h2,h3,h4,h5,h6){font-weight:600}');
    }
    if (!st) { st = document.createElement('style'); st.id = 'cfx-grosor'; }
    st.textContent = out.join('\n');
    (document.head || document.documentElement).appendChild(st);  // siempre al final: gana a lo de la app
  }
  function pintarLetra(prueba) {
    const L = prueba || ltLeer(), r = document.documentElement, fam = ltFam(L.f)[2];
    r.style.removeProperty('zoom');  // G87 G usaba zoom: ya no
    r.style.setProperty('--cfx-letra', fam ? fam + ', ' + LT_SIS : LT_SIS);
    if (L.g === 'normal') delete r.dataset.cfxGrosor; else r.dataset.cfxGrosor = L.g;
    r.classList.toggle('cfx-lt', !(L.g === 'normal' && L.t === 100));
    const n = document.styleSheets.length + ':' + L.g + ':' + L.t;
    if (n !== ltFirma) { ltFirma = n; ltGrosor(L); }
  }
  // Las apps cargan estilos después (pantallas nuevas): se reescriben al aparecer hojas nuevas.
  let ltT = 0;
  new MutationObserver((ms) => {
    if (!ms.some((m) => [...m.addedNodes].some((x) => (x.tagName === 'STYLE' && x.id !== 'cfx-grosor') || x.tagName === 'LINK'))) return;
    clearTimeout(ltT); ltT = setTimeout(() => { if (document.documentElement.classList.contains('cfx-lt')) { ltFirma = ''; pintarLetra(); } }, 120);
  }).observe(document.documentElement, { childList: true, subtree: true });
  // Aprende: 3 veces agrandando con los dedos (en días o pantallas distintas) → sugiere una letra más grande, una sola vez.
  try {
    const vv = window.visualViewport; let visto = false;
    if (vv) vv.addEventListener('resize', () => {
      if (visto || vv.scale < 1.25) return; visto = true;
      const L = ltLeer(); if (L.s < 0 || L.t >= LT_TAM[LT_TAM.length - 1]) return;
      L.s = (L.s || 0) + 1; ltGuardar(L, true);
      if (L.s >= 3) {
        L.s = -1; ltGuardar(L, true);
        setTimeout(async () => {
          const si = window.CFX_DIALOGO && await window.CFX_DIALOGO.confirmar('🔤 Vi que agrandas la pantalla con los dedos. ¿Subo un poco la letra? (se cambia en Mi perfil → 🎨 Personalizar)', { si: 'Sí, más grande', no: 'No, gracias' });
          if (si) { const n = ltLeer(); n.t = LT_TAM[Math.min(LT_TAM.length - 1, LT_TAM.indexOf(n.t) + 1)]; ltGuardar(n); pintarLetra(); aviso('🔤 Letra más grande'); }
        }, 900);
      }
    });
  } catch (e) { /* sin visualViewport */ }
  window.CFX_LETRA = { leer: ltLeer, guardar: ltGuardar, pintar: pintarLetra, TAM: LT_TAM, FAM: LT_FAM };
  // ---------- G140 🎨 Personalizar: barra de abajo (tipo, tamaño, nombres), temas listos y guardado en la base ----------
  // Todo es por usuario y por app. Se guarda en este celular (se ve al tiro, sin internet) y en la base (cfx_personal): en otro celular queda igual.
  const BAR = () => (window.CodeFixBarra || {}).personal;
  const btLlave = () => 'cfx-barra:' + location.pathname.replace(/index\.html$/, '') + ':' + colQuien();
  const peLlaveV = () => 'cfx-pe-v:' + location.pathname.replace(/index\.html$/, '') + ':' + colQuien();
  const BT_TIPOS = ['clasica', 'flotante', 'iconos', 'etiquetas', 'pildora'], BT_TAMS = ['chica', 'normal', 'grande'];
  function btLimpio(g) {
    g = g && typeof g === 'object' ? g : {};
    const tx = {}; Object.keys(g.textos || {}).slice(0, 12).forEach((k) => { const t = String(g.textos[k] || '').replace(/[<>]/g, '').trim().slice(0, 14); if (t && /^[\w+-]{1,40}$/.test(k)) tx[k] = t; });
    // G168 · 📌 accesos directos: 3 claves distintas (los botones al lado del +) o ninguno (= los de la app).
    const ac = Array.isArray(g.accesos) ? g.accesos.filter((k) => typeof k === 'string' && /^[\w+-]{1,40}$/.test(k) && k !== '+').slice(0, 3) : [];
    return { tipo: BT_TIPOS.includes(g.tipo) ? g.tipo : 'clasica', tam: BT_TAMS.includes(g.tam) ? g.tam : 'normal', textos: tx, accesos: ac.length === 3 && new Set(ac).size === 3 ? ac : [] };
  }
  const btLeer = () => { try { return btLimpio(JSON.parse(localStorage.getItem(btLlave()) || '{}')); } catch (e) { return btLimpio({}); } };
  const btGuardar = (g, quieto) => { g = btLimpio(g); try { if (g.tipo === 'clasica' && g.tam === 'normal' && !Object.keys(g.textos).length && !g.accesos.length) localStorage.removeItem(btLlave()); else localStorage.setItem(btLlave(), JSON.stringify(g)); } catch (e) { /* lleno */ } if (BAR()) BAR().pintar(g); if (!quieto) peCambio(); };
  const peV = () => { try { return +localStorage.getItem(peLlaveV()) || 0; } catch (e) { return 0; } };
  const colLimpio = (g) => { const o = {}; if (g && typeof g === 'object') Object.keys(g).forEach((k) => { if (/^(fondo|tarjeta|texto|icono|barra|marca2)$/.test(k) && HEX.test(g[k])) o[k] = g[k].toLowerCase(); }); return o; };
  const peFoto = () => { const L = ltLeer(); return { v: peV(), col: { claro: colLeer('claro'), oscuro: colLeer('oscuro') }, letra: { t: L.t, g: L.g, f: L.f }, barra: btLeer() }; };
  let peT = 0;
  function peSubir() { if (!R) return; R('cfx_personal_guardar', { p_datos: peFoto() }).catch(() => { /* base sin cfx_personal todavía: queda en este celular */ }); }
  function peCambio() { try { localStorage.setItem(peLlaveV(), String(Date.now())); } catch (e) { /* lleno */ } clearTimeout(peT); peT = setTimeout(peSubir, 1200); }
  // Lo de la base manda si es más nuevo que lo de este celular; si este celular tiene algo más nuevo (p. ej. sin internet), se sube.
  function peTraer() {
    if (!R) return;
    R('cfx_personal').then((d) => {
      if (!d || typeof d !== 'object' || !(+d.v > 0)) { if (peV()) peSubir(); return; }
      if (+d.v <= peV()) { if (peV() > +d.v) peSubir(); return; }
      const c = d.col || {};
      colGuardar('claro', colLimpio(c.claro), true); colGuardar('oscuro', colLimpio(c.oscuro), true);
      const L = ltLeer(), l = d.letra || {}; L.t = LT_TAM.includes(+l.t) ? +l.t : 100; L.g = ['normal', 'gruesa'].includes(l.g) ? l.g : 'delgada'; L.f = ltFam(l.f)[0]; ltGuardar(L, true);
      btGuardar(d.barra, true);
      try { localStorage.setItem(peLlaveV(), String(+d.v)); } catch (e) { /* lleno */ }
      colFirma = ''; ltFirma = ''; pintarCols(); pintarLetra();
    }).catch(() => { /* base sin cfx_personal todavía */ });
  }
  // Temas listos: fondo, tarjetas, texto y barra para claro y oscuro (el color de la app y los íconos no cambian). 'contraste' es libre (se lee mejor).
  const TEMAS = [
    ['fabrica', 'De fábrica', null],
    ['contraste', 'Alto contraste', { claro: { fondo: '#ffffff', tarjeta: '#ffffff', texto: '#000000', barra: '#ffffff' }, oscuro: { fondo: '#000000', tarjeta: '#0d0d0d', texto: '#ffffff', barra: '#000000' } }],
    ['oceano', 'Océano', { claro: { fondo: '#eaf4fb', tarjeta: '#ffffff', texto: '#0c2a3e', barra: '#ffffff' }, oscuro: { fondo: '#071824', tarjeta: '#0f2536', texto: '#e2f0fa', barra: '#0f2536' } }],
    ['bosque', 'Bosque', { claro: { fondo: '#edf6ef', tarjeta: '#ffffff', texto: '#12301c', barra: '#f7fbf8' }, oscuro: { fondo: '#0a1a10', tarjeta: '#13261a', texto: '#e3f3e8', barra: '#13261a' } }],
    ['arena', 'Arena', { claro: { fondo: '#f7f1e6', tarjeta: '#fffdf8', texto: '#3a2a14', barra: '#fffdf8' }, oscuro: { fondo: '#1c160d', tarjeta: '#2a2114', texto: '#f4ead8', barra: '#2a2114' } }],
    ['rosa', 'Rosa', { claro: { fondo: '#fbeff4', tarjeta: '#ffffff', texto: '#3d1027', barra: '#ffffff' }, oscuro: { fondo: '#1d0d15', tarjeta: '#2b1420', texto: '#f9e6ef', barra: '#2b1420' } }],
    ['noche', 'Noche', { claro: { fondo: '#eef0fb', tarjeta: '#ffffff', texto: '#161a3a', barra: '#ffffff' }, oscuro: { fondo: '#0b0c1d', tarjeta: '#15172e', texto: '#e6e8fb', barra: '#15172e' } }]
  ];
  const TEMA_K = ['fondo', 'tarjeta', 'texto', 'barra'];
  function temaPoner(k) {
    const T = (TEMAS.find((x) => x[0] === k) || [])[2];
    ['claro', 'oscuro'].forEach((mo) => { const g = colLeer(mo); TEMA_K.forEach((c) => { if (T) g[c] = T[mo][c]; else delete g[c]; }); colGuardar(mo, g, true); });
    peCambio(); colFirma = ''; pintarCols();
  }
  const temaActual = () => { const g = colLeer('claro'); const t = TEMAS.find((x) => x[2] && TEMA_K.every((c) => g[c] === x[2].claro[c])); return t ? t[0] : TEMA_K.some((c) => g[c]) ? '' : 'fabrica'; };
  // ↩️ Todo de fábrica: colores a tu gusto (claro y oscuro), letra y barra. El color y el modo de la app quedan (son de cada app).
  function peFabrica() { colGuardar('claro', {}, true); colGuardar('oscuro', {}, true); ltGuardar({ t: 100, g: 'delgada', f: 'inter', s: ltLeer().s }, true); btGuardar({}, true); peCambio(); colFirma = ''; ltFirma = ''; pintarCols(); pintarLetra(); }
  window.CFX_PERSONAL = { leer: peFoto, traer: peTraer, subir: peSubir, barra: { leer: btLeer, guardar: btGuardar }, TEMAS, tema: temaPoner, temaActual, fabrica: peFabrica };
  if (BAR()) BAR().pintar(btLeer());
  pintarLetra();
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => { ltFirma = ''; pintarLetra(); });
  // Lo guardado por BASE se aplica apenas carga (solo existe en las apps que usan BASE).
  if (lsL('modo')) pintarModo(lsL('modo'));
  if (lsL('color')) pintarColor(lsL('color'));
  pintarCols();
  const fotoKey = () => 'foto:' + (CFG.id || CFG.email || '');
  function achicar(f, lado) {
    return new Promise((ok, mal) => {
      const img = new Image(); img.onerror = () => mal(new Error('No se pudo leer la imagen'));
      img.onload = () => { const s = Math.min(1, lado / Math.max(img.width, img.height)), c = document.createElement('canvas'); c.width = Math.round(img.width * s); c.height = Math.round(img.height * s);
        c.getContext('2d').drawImage(img, 0, 0, c.width, c.height); URL.revokeObjectURL(img.src); ok(c.toDataURL('image/jpeg', 0.8)); };
      img.src = URL.createObjectURL(f);
    });
  }
  // Foto de perfil: recorte cuadrado al centro (640 px, JPEG) para que en el círculo no quede corrida ni estirada.
  function cuadrada(f) {
    return new Promise((ok, mal) => {
      const img = new Image(); img.onerror = () => mal(new Error('No se pudo leer la imagen'));
      img.onload = () => {
        const l = Math.min(img.naturalWidth, img.naturalHeight), t = Math.min(640, l), c = document.createElement('canvas'); c.width = c.height = t;
        c.getContext('2d').drawImage(img, (img.naturalWidth - l) / 2, (img.naturalHeight - l) / 2, l, l, 0, 0, t, t); URL.revokeObjectURL(img.src);
        c.toBlob((b) => (b ? ok(new File([b], 'foto.jpg', { type: 'image/jpeg' })) : mal(new Error('No se pudo leer la imagen'))), 'image/jpeg', 0.88);
      };
      img.src = URL.createObjectURL(f);
    });
  }
  const INST = () => window.CodeFixInstalar || {};
  const BASE = {
    nombre: () => CFG.nombre || '', correo: () => CFG.email || '', sub: () => (CFG.admin ? (CFG.socio ? 'Socio' : 'Administrador') : 'Plan ' + (esPro() ? 'PRO' : 'FREE')),
    foto: () => lsL(fotoKey()) || CFG.foto || '',
    guardarFoto: async (f) => { lsG(fotoKey(), f ? await achicar(f, (window.CFX_FOTO && window.CFX_FOTO.perfil.lado) || 400) : ''); },
    colores: ['#2563eb', '#4f46e5', '#7c3aed', '#db2777', '#dc2626', '#ea580c', '#d97706', '#16a34a', '#059669', '#0891b2', '#334155', '#111827'],
    color: () => lsL('color') || getComputedStyle(document.documentElement).getPropertyValue('--brand').trim(),
    guardarColor: (c) => { lsG('color', c); pintarColor(c); }, probarColor: pintarColor, libre: true,
    modo: () => lsL('modo') || 'auto', guardarModo: (m) => { lsG('modo', m === 'auto' ? '' : m); pintarModo(m); },
    pushActiva: () => (INST().pushActiva ? INST().pushActiva() : Promise.resolve(false)),
    activarPush: () => { if (!INST().activarPush) throw new Error('Este navegador no permite notificaciones'); return INST().activarPush(); },
    bloqueo: () => '', mejorar: (t) => { aviso('⭐ ' + t + ' es Premium'); if (window.CFX_PAGOS && R) window.CFX_PAGOS.abrir({ rpc: R }); }
  };
  // Herencia: lo que la app define (también lo heredado de su adaptador base: { __proto__: base, … }) reemplaza a BASE; lo demás queda de BASE.
  // Página sin adaptador (p. ej. un panel): solo foto, notificaciones y lo de este celular; el nombre no se edita.
  const SOLO_BASE = { guardar: null, guardarColor: null, guardarModo: null };
  const perfilApp = () => { const A = window.CFX_PERFIL_APP || SOLO_BASE, P = Object.assign({}, BASE); for (const k in A) P[k] = A[k]; return P; };
  const valor = (x) => (typeof x === 'function' ? x() : x);
  const errTxt = (e) => (e && (e.message || e.error_description)) || String(e || 'Error');
  const MODOS = [['auto', '📱', 'Automático'], ['claro', '☀️', 'Claro'], ['oscuro', '🌙', 'Oscuro']];

  // perfil(el, extra, { items, menu }): con menu, la página entera es el menú Más (perfil arriba, opciones de la app, Configuración y Cuenta y ayuda).
  function perfil(el, extraAd, op) {
    op = op || {};
    const P = Object.assign(perfilApp(), extraAd || {});
    // G185 c 🎨 Colores GRATIS para todos (negocios y clientes, FREE y Premium): color de la app, rueda, degradado, temas y colores a tu gusto.
    //   Es un plus para que guste usar la app; nunca se vende. Lo demás (foto, íconos…) sigue lo que diga cada app.
    { const bq = P.bloqueo; P.bloqueo = (que, v) => (que === 'color' || que === 'libre' ? '' : bq(que, v)); }
    let foto = '', zAct = el;
    const listo = (fn, ok, btn) => quieto(zAct, async () => {
      if (btn) btn.disabled = true;
      try { await fn(); if (ok) aviso(ok); if (P.alGuardar) await P.alGuardar(); return true; } catch (e) { aviso('⚠️ ' + errTxt(e)); return false; } finally { if (btn) btn.disabled = false; }
    });
    // G148: el perfil muestra la foto o la letra del nombre; el ícono guardado se conserva, pero ya no se muestra ni se elige.
    const av = (f) => '<span class="cfx-pf-av">' + (f ? '<img src="' + esc(f) + '" alt="">' : iniciales()) + '</span>';
    const cabeza = () => '<div class="ca-yo cfx-pf-yo">' + av(foto, valor(P.icono)) + '<div><b>' + esc(valor(P.nombre) || 'Mi cuenta') + '</b>' + (valor(P.correo) ? '<small>' + esc(valor(P.correo)) + '</small>' : '') + '<small>' + esc(valor(P.sub) || '') + '</small></div></div>';
    const pide = (que, v) => { const t = P.bloqueo(que, v); if (t) { P.mejorar(t); return true; } return false; };
    const refrescarFoto = async () => { foto = (await valor(P.foto)) || ''; CFG.foto = foto || null; if (boya) pintarBoya(); };

    function verYo(z) {
      zAct = z;
      let nueva, ico = valor(P.icono);
      const iconos = [], campos = valor(P.campos) || [];
      z.innerHTML = '<div class="cfx-pf">' + '<div class="cfx-pf-foto"><span data-pf-av>' + av(foto, ico) + '</span><div class="cfx-pf-btns">' +
        (P.guardarFoto ? '<button type="button" data-pf="foto">📷 ' + (foto ? 'Cambiar foto' : 'Poner foto') + '</button>' + (foto ? '<button type="button" data-pf="sinfoto">Quitar foto</button>' : '') + '<input type="file" accept="image/*" hidden>' : '') + '</div></div>' +
        (iconos.length ? '<label>Tu ícono</label><div class="cfx-pf-icos">' + iconos.map((i) => '<button type="button" data-ico="' + esc(i) + '" class="' + (i === ico ? 'on' : '') + '">' + (esc(i) || iniciales()) + '</button>').join('') + '</div>' : '') +
        '<label>' + esc(valor(P.tituloNombre) || 'Nombre') + '<input data-k="nombre" maxlength="80" value="' + esc(valor(P.nombre) || '') + '"' + (valor(P.nombreFijo) || !P.guardar ? ' readonly' : '') + '>' + (valor(P.nombreFijo) ? '<small>' + esc(valor(P.nombreFijo)) + '</small>' : '') + '</label>' +
        campos.map((c) => '<label>' + esc(c.t) + (c.tipo === 'area' ? '<textarea data-k="' + esc(c.k) + '" maxlength="' + (c.max || 300) + '" placeholder="' + esc(c.ph || '') + '">' + esc(c.v || '') + '</textarea>'
          : '<input data-k="' + esc(c.k) + '" type="' + (c.tipo || 'text') + '" maxlength="' + (c.max || 120) + '" placeholder="' + esc(c.ph || '') + '" value="' + esc(c.v || '') + '"' + (c.tipo === 'tel' ? ' inputmode="tel"' : '') + '>') + '</label>').join('') +
        '<button type="button" class="cfx-pf-si" data-pf="guardar">Guardar</button></div>';
      const q = (s) => z.querySelector(s), previa = () => { q('[data-pf-av]').innerHTML = av(nueva === undefined ? foto : nueva ? URL.createObjectURL(nueva) : '', ico); };
      const inp = q('input[type=file]');
      // La foto se recorta cuadrada al centro antes de guardarla (así queda bien en el círculo, en todas las apps).
      if (inp) inp.onchange = async () => { if (!inp.files[0]) return; try { nueva = await cuadrada(inp.files[0]); previa(); } catch (e) { aviso('⚠️ ' + errTxt(e)); } inp.value = ''; };
      z.onclick = async (ev) => {
        const b = ev.target.closest('[data-pf], [data-ico]'); if (!b) return;
        if (b.dataset.ico !== undefined) { if (pide('icono', b.dataset.ico)) return; ico = b.dataset.ico; z.querySelectorAll('[data-ico]').forEach((x) => x.classList.toggle('on', x === b)); if (P.guardarFoto && nueva === undefined && foto && P.iconoQuitaFoto) nueva = ''; return previa(); }
        const a = b.dataset.pf;
        if (a === 'foto') { if (!pide('foto')) inp.click(); return; }
        if (a === 'sinfoto') { nueva = ''; return previa(); }
        if (a === 'guardar') {
          const d = { icono: ico }; z.querySelectorAll('[data-k]').forEach((i) => { d[i.dataset.k] = i.value.trim(); });
          if (await listo(async () => { if (nueva !== undefined) await P.guardarFoto(nueva); if (P.guardar) await P.guardar(d); }, '✅ Perfil guardado', b)) { if (d.nombre) CFG.nombre = d.nombre; await refrescarFoto(); verYo(z); pintarCabeza(); }
        }
      };
    }
    // 🔤 Letra (G87 G): tamaño en rango leve + grosor. Es de este celular (como los colores a tu gusto).
    function letraHtml() {
      const L = ltLeer();
      return '<label>🔤 Tamaño de letra · <span data-lt-v>' + L.t + ' %</span></label><div class="cfx-pf-lt"><span aria-hidden="true">A</span>' +
        '<input type="range" data-lt min="0" max="' + (LT_TAM.length - 1) + '" step="1" value="' + LT_TAM.indexOf(L.t) + '" aria-label="Tamaño de letra"><span aria-hidden="true" class="cfx-pf-ltg">A</span></div>' +
        '<label>Tipo de letra</label><div class="cfx-pf-modos cfx-pf-fam">' + LT_FAM.map(([k, t, ff]) => '<button type="button" data-lf="' + k + '" aria-pressed="' + (k === L.f) + '" class="' + (k === L.f ? 'on' : '') + '" style="font-family:' + (ff ? ff.replace(/"/g, "'") + ',' : '') + 'system-ui,sans-serif"><span>Aa</span>' + t + '</button>').join('') + '</div>' +
        '<label>Grosor de letra</label><div class="cfx-pf-modos cfx-pf-gros">' + LT_GROS.map(([k, i, t]) => '<button type="button" data-lg="' + k + '" aria-pressed="' + (k === L.g) + '" class="' + (k === L.g ? 'on' : '') + '"><span class="cfx-pf-g-' + k + '">' + i + '</span>' + t + '</button>').join('') + '</div>';
    }
    // G140 🎨 Temas listos (los colores a tu gusto de un toque). Alto contraste y De fábrica, para todos; el resto, como los colores a tu gusto.
    function temasHtml() {
      const a = temaActual(), lock = P.bloqueo('libre');
      return '<label>Temas listos</label><div class="cfx-pe-temas">' + TEMAS.map(([k, t, T]) => {
        const c = T ? T[esOscuro() ? 'oscuro' : 'claro'] : COL_BASE[esOscuro() ? 'oscuro' : 'claro'];
        return '<button type="button" data-pe-tema="' + k + '" class="' + (k === a ? 'on' : '') + '" aria-pressed="' + (k === a) + '"><span class="cfx-pe-mu" style="background:linear-gradient(90deg,' + esc(c.fondo) + ' 0 55%,' + esc(c.tarjeta) + ' 55% 100%)"></span><b>' +
          esc(t) + '</b>' + (lock && T && k !== 'contraste' ? ' <i>⭐</i>' : '') + '</button>';
      }).join('') + '</div>';
    }
    // G140 📍 Barra de abajo: vista previa en vivo, tipo, tamaño y el nombre de cada botón (con ↺ para volver al de la app).
    const BT_NOM = { clasica: ['▁', 'Clásica'], flotante: ['▢', 'Flotante'], iconos: ['◉', 'Solo íconos'], etiquetas: ['Aa', 'Letra grande'], pildora: ['⬭', 'Píldora'] };
    const BT_TNOM = { chica: 'Chica', normal: 'Normal', grande: 'Grande' };
    function pintarBarraPe(z) {
      const c = z.querySelector('[data-pe-barra]'); if (!c) return;
      const B = BAR(), bs = B ? B.botones() : [];
      if (!bs.length) { c.innerHTML = ''; return; }  // página sin barra de abajo
      const g = btLeer();
      // G168 · Despega #10: 📌 Accesos directos: eliges los 3 botones al lado del + (de todos los que tiene la app). El + y el Más quedan fijos.
      const accHtml = () => {
        const cs = B.candidatos ? B.candidatos() : []; if (cs.length < 3) return '';
        const ahora = g.accesos.length === 3 ? g.accesos : cs.filter((x) => x.on).map((x) => x.k).concat(cs.filter((x) => !x.on).map((x) => x.k)).slice(0, 3);
        const nom = ['1.º (izquierda)', '2.º (junto al +)', '3.º (después del +)'];
        return '<details class="cfx-pe-nombres cfx-pe-acc"' + (g.accesos.length ? ' open' : '') + '><summary>📌 Accesos directos</summary>' +
          '<p class="cfx-pf-nota">Elige qué botones van al lado del +. El + y el Más no se cambian.</p>' +
          ahora.map((k, i) => '<label>' + nom[i] + '</label><select data-pe-acc="' + i + '">' + cs.map((x) => '<option value="' + esc(x.k) + '"' + (x.k === k ? ' selected' : '') + '>' + esc(g.textos[x.k] || x.t0) + '</option>').join('') + '</select>').join('') +
          (g.accesos.length ? '<button type="button" class="cfx-pe-acc-r" data-pe-acc-r>↺ Los de la app</button>' : '') + '</details>';
      };
      const prev = () => { const L = bs.map((b) => '<span class="' + (b === bs[0] ? 'on' : '') + '"><i>' + b.ico + '</i>' + esc(g.textos[b.k] || b.t0) + '</span>'); L.splice(Math.min(2, L.length), 0, '<b>+</b>');
        return '<div class="cfx-pe-prev" data-tipo="' + g.tipo + '" data-tam="' + g.tam + '" style="--n:' + L.length + '" aria-hidden="true">' + L.join('') + '</div>'; };
      c.innerHTML = '<label>Barra de abajo</label>' + prev() +
        '<div class="cfx-pf-modos cfx-pe-tipos">' + BT_TIPOS.map((k) => '<button type="button" data-pe-tipo="' + k + '" aria-pressed="' + (k === g.tipo) + '" class="' + (k === g.tipo ? 'on' : '') + '"><span>' + BT_NOM[k][0] + '</span>' + BT_NOM[k][1] + '</button>').join('') + '</div>' +
        '<label>Tamaño de la barra</label><div class="cfx-pf-modos">' + BT_TAMS.map((k) => '<button type="button" data-pe-tam="' + k + '" aria-pressed="' + (k === g.tam) + '" class="' + (k === g.tam ? 'on' : '') + '">' + BT_TNOM[k] + '</button>').join('') + '</div>' +
        '<details class="cfx-pe-nombres"><summary>✏️ Nombre de cada botón</summary>' + bs.map((b) => '<div class="cfx-pe-txt"><i>' + b.ico + '</i><input data-pe-txt="' + esc(b.k) + '" maxlength="14" placeholder="' + esc(b.t0) + '" value="' + esc(g.textos[b.k] || '') + '" aria-label="Nombre de ' + esc(b.t0) + '">' +
          '<button type="button" data-pe-r="' + esc(b.k) + '" aria-label="Volver a ' + esc(b.t0) + '" title="Volver al nombre de la app">↺</button></div>').join('') +
          '<p class="cfx-pf-nota">Máx. 14 letras. Vacío = el nombre de la app. En el computador el menú del lado también los usa.</p></details>' + accHtml();
      c.querySelectorAll('[data-pe-acc]').forEach((x) => { x.onchange = (ev) => {
        ev.stopPropagation();
        const v = [...c.querySelectorAll('[data-pe-acc]')].map((y) => y.value);
        if (new Set(v).size < 3) { aviso('📌 Elige 3 botones distintos'); return; }
        const n = btLeer(); n.accesos = v; btGuardar(n); aviso('📌 Accesos directos guardados'); pintarBarraPe(z);
      }; });
      const accR = c.querySelector('[data-pe-acc-r]');
      if (accR) accR.onclick = (ev) => { ev.preventDefault(); ev.stopPropagation(); const n = btLeer(); n.accesos = []; btGuardar(n); aviso('↺ Accesos de la app'); pintarBarraPe(z); };
      const vivo = (n) => { const nv = document.createElement('div'); g.tipo = n.tipo; g.tam = n.tam; g.textos = n.textos; nv.innerHTML = prev(); c.querySelector('.cfx-pe-prev').replaceWith(nv.firstChild); };
      c.oninput = (ev) => { const i = ev.target.closest('[data-pe-txt]'); if (!i) return; const n = btLeer(); n.textos[i.dataset.peTxt] = i.value; vivo(btLimpio(n)); };
      c.onchange = (ev) => { const i = ev.target.closest('[data-pe-txt]'); if (!i) return; const n = btLeer(); n.textos[i.dataset.peTxt] = i.value; btGuardar(n); aviso('✏️ Nombre guardado'); };
      c.onclick = (ev) => {
        const t = ev.target.closest('[data-pe-tipo], [data-pe-tam], [data-pe-r]'); if (!t) return;
        ev.preventDefault(); ev.stopPropagation();
        const n = btLeer();
        if (t.dataset.peTipo) n.tipo = t.dataset.peTipo; else if (t.dataset.peTam) n.tam = t.dataset.peTam;
        else { delete n.textos[t.dataset.peR]; const i = c.querySelector('[data-pe-txt="' + t.dataset.peR + '"]'); if (i) i.value = ''; }
        btGuardar(n);
        const sel = t.dataset.peTipo ? '[data-pe-tipo]' : t.dataset.peTam ? '[data-pe-tam]' : '';
        if (sel) c.querySelectorAll(sel).forEach((x) => { x.classList.toggle('on', x === t); x.setAttribute('aria-pressed', String(x === t)); });
        vivo(btLeer());
        aviso(t.dataset.peR ? '↺ Nombre de la app' : '📍 Barra guardada');
      };
    }
    function verEstilo(z) {
      zAct = z;
      const cols = (valor(P.colores) || []).map((c) => (Array.isArray(c) ? c : [c, c])), act = String(valor(P.color) || '').toLowerCase(), m = valor(P.modo) || 'auto';
      const libre = valor(P.libre) && P.guardarColor;
      z.innerHTML = '<div class="cfx-pf">' + temasHtml() + (P.guardarColor ? '<label>Color de la app</label><div class="cfx-pf-cols">' + cols.map(([n, c]) => '<button type="button" data-c="' + esc(c) + '" title="' + esc(n) + '" aria-label="' + esc(n) + '" style="background:' + esc(c) + '" class="' +
        (c.toLowerCase() === act ? 'on' : '') + (P.bloqueo('color', c) ? ' cfx-pf-lock' : '') + '"></button>').join('') + '</div>' +
        (libre ? '<button type="button" class="cfx-pf-rueda" data-pe-rueda><span class="cfx-pf-rmu" style="background:' + esc(HEX.test(act) ? act : '#2563eb') + '"></span><span><b>🎨 Rueda de colores' + (P.bloqueo('libre') ? ' <i>⭐</i>' : '') + '</b><small>Cualquier color, con o sin degradado</small></span><span aria-hidden="true">›</span></button>' : '') : '') +
        (P.guardarModo ? '<label>Modo de pantalla</label><div class="cfx-pf-modos">' + MODOS.map(([k, i, t]) => '<button type="button" data-m="' + k + '" aria-pressed="' + (k === m) + '" class="' + (k === m ? 'on' : '') + '"><span>' + i + '</span>' + t + '</button>').join('') + '</div>' : '') + letraHtml() + '<div data-pe-barra></div><div data-pf-mc></div><button type="button" class="cfx-pe-fab" data-pe-fab>↺ Volver todo a lo de fábrica</button></div>';
      pintarBarraPe(z);
      // ⚡ G185 d: la rueda se deja dibujada mientras miras (así abre al tiro).
      if (z.querySelector('[data-pe-rueda]')) (window.requestIdleCallback || ((f) => setTimeout(f, 300)))(() => { try { rdRueda(); } catch (e) { /* sin canvas */ } });
      // G48 🎨 Colores a tu gusto: fondo, texto e íconos (con el + del centro). Se guardan para el modo que se está viendo.
      const MC = [['fondo', '🖼️', 'Fondo', 'Detrás de todo'], ['tarjeta', '🗂️', 'Tarjetas', 'Cajas y menús'], ['texto', '📝', 'Texto', 'Letras y títulos'], ['icono', '✨', 'Íconos y botón +', 'Menú, ⋯, barra de abajo y el +'],
        ['barra', '📍', 'Barra de abajo', 'Fondo de la barra'], ['marca2', '🌈', 'Degradado', '2º color de botones y el +']];
      const MCB = (mo, k) => (k === 'icono' ? COL_BASE[mo].texto : k === 'barra' ? COL_BASE[mo].tarjeta : k === 'marca2' ? (HEX.test(String(valor(P.color) || '')) ? valor(P.color) : '#7c3aed') : COL_BASE[mo][k]);
      const pintarMC = () => {
        const c = z.querySelector('[data-pf-mc]'); if (!c) return;
        const mo = esOscuro() ? 'oscuro' : 'claro', g = colLeer(mo), lock = P.bloqueo('libre');
        c.innerHTML = '<label>Colores a tu gusto · modo ' + mo + '</label><div class="cfx-pf-mc">' + MC.map(([k, i, t, d]) => '<label class="cfx-pf-mcf"><span class="cfx-pf-mcm"' + (g[k] ? ' style="background:' + esc(g[k]) + '"' : '') + '></span>' +
          '<span><b>' + i + ' ' + t + (lock ? ' <i>⭐</i>' : '') + '</b><small>' + (g[k] ? d : 'Normal · toca para elegir') + '</small></span>' +
          '<input type="color" data-col="' + k + '" value="' + esc(g[k] || MCB(mo, k)) + '" aria-label="' + esc(t) + '"></label>').join('') + '</div>' +
          '<p class="cfx-pf-nota">Si un color no se lee, la app lo ajusta sola. El modo ' + (mo === 'oscuro' ? 'claro' : 'oscuro') + ' guarda los suyos.</p>';
        c.querySelectorAll('[data-col]').forEach((i) => {
          i.onclick = (ev) => { if (pide('libre')) ev.preventDefault(); };
          i.oninput = () => pintarCols(Object.assign(colLeer(mo), { [i.dataset.col]: i.value }));
          i.onchange = () => {
            const n = Object.assign(colLeer(mo), { [i.dataset.col]: i.value.toLowerCase() });
            colGuardar(mo, n); colFirma = ''; const aj = pintarCols(); pintarMC();
            aviso(aj ? '🎨 Guardado (lo ajusté un poco para que se lea)' : '🎨 Color guardado');
          };
        });
      };
      pintarMC();
      // Se marca la opción en su lugar (sin volver a dibujar la sección).
      const marcar = (sel, b) => z.querySelectorAll(sel).forEach((x) => x.classList.toggle('on', x === b));
      z.onclick = async (ev) => {
        const tm = ev.target.closest('[data-pe-tema]');
        if (tm) { ev.preventDefault(); const k = tm.dataset.peTema; if (k !== 'fabrica' && k !== 'contraste' && pide('libre')) return; temaPoner(k); marcar('[data-pe-tema]', tm); pintarMC(); aviso('🎨 Tema guardado'); return; }
        if (ev.target.closest('[data-pe-fab]')) {
          ev.preventDefault();
          if (!(await window.CFX_DIALOGO.confirmar('↺ ¿Volver los colores, la letra y la barra a lo de fábrica? (el color de la app y el modo quedan)', { si: 'Sí, de fábrica', no: 'Cancelar' }))) return;
          peFabrica(); verEstilo(z); aviso('↺ Todo de fábrica'); return;
        }
        const lf = ev.target.closest('[data-lf]');
        if (lf) { ev.preventDefault(); marcar('[data-lf]', lf); const n = ltLeer(); n.f = ltFam(lf.dataset.lf)[0]; ltGuardar(n); pintarLetra(); aviso('🔤 Letra guardada'); return; }
        const lg = ev.target.closest('[data-lg]');
        if (lg) { ev.preventDefault(); marcar('[data-lg]', lg); const n = ltLeer(); n.g = lg.dataset.lg; ltGuardar(n); ltFirma = ''; pintarLetra(); aviso('🔤 Grosor guardado'); return; }
      const b = ev.target.closest('[data-c], [data-m]'); if (!b) return;
        ev.preventDefault();
        if (b.dataset.m) { marcar('[data-m]', b); return listo(() => P.guardarModo(b.dataset.m)).then((ok) => { if (!ok) marcar('[data-m]', z.querySelector('[data-m="' + (valor(P.modo) || 'auto') + '"]')); setTimeout(pintarMC, 60); }); }
        if (pide('color', b.dataset.c)) return;
        marcar('[data-c]', b);
        listo(() => P.guardarColor(b.dataset.c), '🎨 Color guardado');
      };
      // 🔤 Tamaño: se ve al mover; se guarda al soltar.
      const lt = z.querySelector('[data-lt]');
      if (lt) {
        const val = () => LT_TAM[Math.max(0, Math.min(LT_TAM.length - 1, +lt.value))], txt = z.querySelector('[data-lt-v]');
        lt.oninput = () => { const n = ltLeer(); n.t = val(); pintarLetra(n); if (txt) txt.textContent = n.t + ' %'; };
        lt.onchange = () => { const n = ltLeer(); n.t = val(); if (n.s > 0) n.s = -1; ltGuardar(n); pintarLetra(); aviso('🔤 Tamaño guardado'); };
      }
      // G185 🎨 Rueda de colores propia: color principal arriba; con o sin degradado ABAJO (2º color = marca2, en claro y oscuro).
      const rb = z.querySelector('[data-pe-rueda]');
      if (rb) rb.onclick = async (ev) => {
        ev.preventDefault(); ev.stopPropagation(); if (pide('libre')) return;
        const mo = esOscuro() ? 'oscuro' : 'claro', c0 = String(valor(P.color) || '').toLowerCase(), d0 = colLeer(mo).marca2 || '';
        const probar = (c, d) => { if (P.probarColor) P.probarColor(c); pintarCols(Object.assign(colLeer(mo), { marca2: d || '' })); };
        const r = await rueda({ titulo: 'Color de la app', color: HEX.test(c0) ? c0 : '#2563eb', deg: d0, alProbar: probar });
        if (!r) { if (P.probarColor && HEX.test(c0)) P.probarColor(c0); colFirma = ''; pintarCols(); return; }
        ['claro', 'oscuro'].forEach((m2) => { const g = colLeer(m2); if (r.deg) g.marca2 = r.deg; else delete g.marca2; colGuardar(m2, g, true); });
        peCambio(); colFirma = '';
        z.querySelectorAll('[data-c]').forEach((x) => x.classList.toggle('on', x.dataset.c.toLowerCase() === r.color));
        const mu = rb.querySelector('.cfx-pf-rmu'); if (mu) mu.style.background = r.deg ? 'linear-gradient(135deg,' + r.color + ',' + r.deg + ')' : r.color;
        await listo(() => P.guardarColor(r.color), r.deg ? '🎨 Color y degradado guardados' : '🎨 Color guardado');
        pintarCols(); pintarMC();
      };
    }
    function verAvanzado(z) {
      zAct = z;
      z.innerHTML = '<div class="cfx-pf">' +
        '<div class="cfx-pf-caja"><b>🔔 Notificaciones en este celular</b><div class="cfx-pf-fila"><span data-push>Revisando…</span><button type="button" data-pf="push">Activar</button></div>' +
          '<button type="button" data-pf="probar" hidden>🔔 Probar aviso</button></div>' +
        (R ? '<div class="cfx-pf-caja" data-eq-caja><b>📱 Mis equipos</b><small data-eq-txt>Revisando…</small><div data-eq-l></div><div data-eq-venta hidden></div></div>' : '') +
        (P.clave ? '<div class="cfx-pf-caja"><b>🔑 Cambiar contraseña</b><input data-c1 type="password" autocomplete="new-password" placeholder="Contraseña nueva (mín. 6)"><input data-c2 type="password" autocomplete="new-password" placeholder="Repítela">' +
          '<button type="button" data-pf="clave">Cambiar contraseña</button></div>' : '') +
        (R ? '<div class="cfx-pf-caja"><b>🔒 PIN de la app</b><small data-pin-txt>Pide 4 a 6 números al abrir la app.</small><div style="position:relative"><input data-pin type="password" inputmode="numeric" autocomplete="off" maxlength="6" placeholder="PIN nuevo (4 a 6 números)"></div>' +
          '<div class="cfx-pf-fila"><button type="button" data-pf="pin">Guardar PIN</button><button type="button" data-pf="sinpin" hidden>Quitar PIN</button><button type="button" data-pf="huella" hidden>👆 Usar huella</button></div></div>' : '') +
        (P.eliminar && valor(P.puedeEliminar) !== false ? '<div class="cfx-pf-caja cfx-pf-peligro"><b>🗑️ Eliminar mi cuenta</b><small>' + esc(valor(P.eliminarTexto) || 'Se borran tu cuenta y tus datos. No se puede deshacer.') + '</small><button type="button" data-pf="eliminar">Eliminar mi cuenta</button></div>' : '') + '</div>';
      const q = (s) => z.querySelector(s);
      let on = false;
      const estado = async () => { on = await Promise.resolve(P.pushActiva()).catch(() => false); q('[data-push]').textContent = on ? '✅ Activas' : 'Apagadas'; q('[data-pf=push]').textContent = on ? (P.desactivarPush ? 'Desactivar' : 'Reactivar') : 'Activar'; q('[data-pf=probar]').hidden = !on; };
      estado();
      const pinEst = () => R && R('cfx_pin_estado').then((t) => { const x = q('[data-pf=sinpin]'); if (x) x.hidden = !t; const m = q('[data-pin-txt]'); if (m) m.textContent = t ? '✅ Activo: se pide al abrir la app.' + (HU.id() ? ' 👆 Con huella.' : '') : 'Pide 4 a 6 números al abrir la app.';
        const h = q('[data-pf=huella]'); if (h) { if (!t) h.hidden = true; else HU.puede().then((si) => { h.hidden = !si; h.textContent = HU.id() ? 'Quitar huella' : '👆 Usar huella'; }); } }).catch(() => {});
      pinEst();
      // G164 📱 Equipos abiertos con esta cuenta (núcleo equipos.js/.sql): el de ahora primero; los otros se cierran desde aquí.
      const eqPintar = () => R && Promise.resolve(R('cfx_equipos_mios')).then((r) => {
        const L = (r && r.equipos) || [], t = q('[data-eq-txt]'), l = q('[data-eq-l]'); if (!t || !l) return;
        const H = window.CFX_EQUIPOS ? window.CFX_EQUIPOS.hace : () => '';
        t.textContent = r && r.error ? r.error : (r && r.tope ? L.length + ' de ' + r.tope + ' equipos abiertos. Si no reconoces uno, ciérralo y cambia tu contraseña.' : L.length + ' equipos abiertos (sin tope).');
        // G164 b ✏️: cada equipo con su nombre ("Caja del local"); abajo, el automático ("Chrome · Android").
        l.innerHTML = L.map((x) => '<div class="cfx-pf-fila"><span><b>' + esc(x.nombre) + '</b><br><small>' + (x.este ? '✅ Este equipo' : 'Último uso: ' + esc(H(x.visto))) + (x.propio && x.tipo ? ' · ' + esc(x.tipo) : '') + '</small></span>' +
          '<button type="button" data-pf="eqnombre" data-s="' + esc(x.sesion) + '" data-n="' + esc(x.propio || '') + '" aria-label="Ponerle nombre">✏️</button>' +
          (x.este ? '' : '<button type="button" data-pf="eqcerrar" data-s="' + esc(x.sesion) + '">Cerrar</button>') + '</div>').join('') +
          (L.some((x) => x.este && !x.propio) ? '<small>✏️ Ponle nombre a este equipo (ej. "Caja del local") para reconocerlo fácil.</small>' : '');
      }).catch(() => { const c = q('[data-eq-caja]'); if (c) c.hidden = true; });
      eqPintar();
      // G164 b 📱 Más equipos a la venta (núcleo equipos.js): solo se ve si esta cuenta es de un negocio y la app los vende.
      if (R && window.CFX_EQUIPOS && window.CFX_EQUIPOS.tienda && q('[data-eq-venta]')) window.CFX_EQUIPOS.tienda(q('[data-eq-venta]'), { rpc: R, alCambiar: () => eqPintar() }).cargar();
      z.onclick = async (ev) => {
        const b = ev.target.closest('[data-pf]'); if (!b) return; const a = b.dataset.pf;
        if (a === 'eqnombre') {  // G164 b ✏️
          const v = window.CFX_DIALOGO ? await window.CFX_DIALOGO.pedir('✏️ Nombre de este equipo (ej. "Caja del local", "Celular de Ana"). Vacío = el automático.', b.dataset.n || '', { si: 'Guardar' }) : null;
          if (v === null || v === undefined) return;
          if (await listo(async () => { const r = await R('cfx_equipo_nombrar', { p_sesion: b.dataset.s, p_nombre: String(v).slice(0, 40) }); if (r && r.error) throw new Error(r.error); }, '✏️ Nombre guardado', b)) eqPintar(); return; }
        if (a === 'eqcerrar') { const nom = b.closest('.cfx-pf-fila').querySelector('b').textContent;
          if (!(await (window.CFX_DIALOGO ? window.CFX_DIALOGO.confirmar('¿Cerrar la sesión en ' + nom + '? Ese equipo vuelve al ingreso.', { si: 'Cerrar sesión', peligro: true }) : true))) return;
          if (await listo(async () => { const r = await R('cfx_equipo_cerrar', { p_sesion: b.dataset.s }); if (r && r.error) throw new Error(r.error); }, '📱 Equipo cerrado', b)) eqPintar(); return; }
        if (a === 'pin') { const v = q('[data-pin]').value.trim(); if (!/^\d{4,6}$/.test(v)) return aviso('El PIN debe tener de 4 a 6 números');
          if (await listo(() => R('cfx_pin_guardar', { p_pin: v }), '🔒 PIN guardado', b)) { try { localStorage.setItem('cfx-pin-n', v.length); } catch (x) { /* nada */ } q('[data-pin]').value = ''; pinOk(); pinEst(); } }
        if (a === 'verpin') { const i = q('[data-pin]'); i.type = i.type === 'password' ? 'text' : 'password'; b.textContent = i.type === 'password' ? '👁️' : '🙈'; return; }
        if (a === 'sinpin' && await listo(() => R('cfx_pin_guardar', { p_pin: '' }), 'PIN quitado', b)) { HU.quitar(); pinEst(); }
        if (a === 'huella') { if (HU.id()) { HU.quitar(); aviso('Huella quitada: queda el PIN'); } else await listo(() => HU.activar(), '👆 Huella activada: el PIN queda de respaldo', b); pinEst(); }
        // Aviso de prueba: lo muestra el service worker del celular, igual que uno real (sonido, vibración y queda a la vista).
        if (a === 'probar') await listo(async () => {
          const reg = navigator.serviceWorker && await navigator.serviceWorker.getRegistration();
          if (!reg || Notification.permission !== 'granted') throw new Error('Activa las notificaciones primero');
          await reg.showNotification('🔔 Aviso de prueba', { body: 'Así te llegarán los avisos importantes (pedidos, reservas, mensajes).', tag: 'cfx-prueba',
            renotify: true, vibrate: [200, 100, 200], icon: reg.scope + 'icons/icon-192.png', badge: reg.scope + 'icons/badge.png', data: { url: location.href } });
        }, '🔔 Aviso enviado: revisa la barra del celular', b);
        if (a === 'push') await (on && P.desactivarPush ? listo(() => P.desactivarPush(), 'Notificaciones desactivadas', b) : listo(() => P.activarPush(), '🔔 Notificaciones activadas', b)).then(estado);
        if (a === 'clave') {
          const c1 = q('[data-c1]').value, c2 = q('[data-c2]').value;
          if (c1.length < 6) return aviso('La contraseña debe tener al menos 6 caracteres');
          if (c1 !== c2) return aviso('Las contraseñas no coinciden');
          if (await listo(() => P.clave(c1), '🔑 Contraseña cambiada', b)) q('[data-c1]').value = q('[data-c2]').value = '';
        }
        if (a === 'eliminar') { cerrar(); cerrarHojas(); try { await P.eliminar(); } catch (e) { aviso('⚠️ ' + errTxt(e)); } }
      };
    }
    let pintarCabeza = () => {};
    const conf = op.menu ? 'Configuración' : '';
    const propias = valor(P.secciones) || [];
    let L = [{ k: 'yo', ico: '👤', t: 'Foto y nombre', d: 'Cómo te ven', abrir: verYo, grupo: conf }, { k: 'estilo', ico: '🎨', t: 'Personalizar', d: 'Temas, colores, letra, barra de abajo y modo', abrir: verEstilo, grupo: conf },
      { k: 'avanzado', ico: '⚙️', t: 'Avanzado', d: 'Contraseña, avisos, equipos y cuenta', abrir: verAvanzado, grupo: conf }].concat(propias.map((x) => Object.assign({ grupo: conf }, x)));
    // Menú: primero las opciones de la app; en Configuración van primero las del perfil y después las propias de la app.
    // Menú: una sola fila "Mi perfil" arriba de Configuración que abre la misma ventana en las 7 apps (foto y nombre, color y modo, avanzado).
    if (op.menu) L = [{ k: 'perfil', ico: '👤', t: 'Mi perfil', d: 'Foto, nombre, personalizar y contraseña', accion: () => abrirPerfil(), grupo: conf }].concat(propias.map((x) => Object.assign({ grupo: conf }, x)));
    const PROPIO = /^(mi perfil|perfil|foto y nombre|color y modo|personalizar|apariencia|estilo)$/i;
    if (op.menu) op.items = (op.items || []).filter((x) => x && !['perfil', 'yo', 'estilo'].includes(x.k) && !PROPIO.test(String(x.t || '').trim()));
    if (op.menu) { const app = (op.items || []).filter(Boolean), esConf = (x) => x.grupo === 'Configuración'; L = app.filter((x) => !esConf(x)).concat(L, app.filter(esConf), app.some((x) => x.k === 'reparar') ? [] : [{ k: 'reparar', ico: '🛠️', t: 'Reparar la app', d: 'Si algo falla o no se actualiza', accion: reparar, grupo: conf }]); L = L.concat(cuentaItems(L.map((x) => x.k))); }
    el.classList.add('cfx-pf-w');
    const h = ajustes(el, L, { menu: op.menu, buscarEn: op.buscarEn, buscar: op.buscar, arriba: '<div data-pf-cab' + (op.menu ? ' role="button" tabindex="0" aria-label="Mi perfil"' : '') + '></div>' + (valor(P.arriba) || ''),
      alPintar: (w) => { pintarCabeza(); const c = w.querySelector('[data-pf-cab]'); if (c && op.menu) c.onclick = () => abrirPerfil(); } });
    pintarCabeza = () => { const c = el.querySelector('[data-pf-cab]'); if (c) c.innerHTML = cabeza() + (op.menu ? CHEV_D : ''); };
    pintarCabeza();
    const c0 = el.querySelector('[data-pf-cab]'); if (c0 && op.menu) c0.onclick = () => abrirPerfil();
    Promise.resolve(valor(P.foto)).then((f) => { foto = f || ''; pintarCabeza(); });
    return h;
  }
  function abrirPerfil(k) {
    cerrar();
    const H = hoja('👤 Mi perfil'), h = perfil(H.zona);
    if (k) h.abrir(k);
    return h;
  }
  window.CFX_PERFIL = { montar: perfil, abrir: abrirPerfil, BASE, pintarModo, pintarColor };
  // Menú "Más" común: CFX_MENU.montar(el, [opciones de la app con grupo], { perfil: extra del adaptador }) → perfil compacto arriba (toca y abre Foto y nombre),
  // las opciones de la app por grupo, Configuración (Foto y nombre, Color y modo, Avanzado y las propias) y Cuenta y ayuda (sin repetidos).
  window.CFX_MENU = { montar: (el, items, o) => { MENU_USADO = true; return perfil(el, (o || {}).perfil, { items, menu: true, buscarEn: (o || {}).buscarEn, buscar: (o || {}).buscar }); }, hoja, cerrar: cerrarHojas };

  window.CFX_AJUSTES = { montar: ajustes, registro };
  // 🧩 Módulos que el Centro de Mando tiene prendidos en esta app (cfx_modulos). Si la base aún no lo tiene, todo queda prendido.
  //    CFX_MODULOS.cargar(rpc) → { chat: true, … } · await CFX_MODULOS.activo('chat', rpc) → true/false
  let MOD = null;
  window.CFX_MODULOS = {
    cargar(rpc) { if (!MOD) MOD = Promise.resolve().then(() => (rpc || R)('cfx_modulos')).then((m) => m || {}).catch(() => { MOD = null; return {}; }); return MOD; },
    async activo(k, rpc) { return (await window.CFX_MODULOS.cargar(rpc))[k] !== false; }
  };
  // La app pudo pedirlo antes de que este archivo cargara (CFX_AYUDA_PEND = { rpc, app }).
  if (window.CFX_AYUDA_PEND) iniciar(window.CFX_AYUDA_PEND);
})();

