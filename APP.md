# APP.md · 💈 Barbería

Leer esto antes que el código (G42j). Repo Barberia · id `barberia` · Supabase gxlabxuttnxvzkucckef.
Reservas con abono para barberías: agenda, caja, clientes, link/QR para reservar. Free / Premium / 🧩 módulos (G53: Premium trae solo los 3 primeros; los nuevos se compran aparte, Premium -20 %). Clientes NO pagan.

## Quién usa qué
- **Dueño** (`owner`) y **barbero** (`barber`): `/equipo/` (Inicio · Agenda · Clientes · Mensajes · Más).
- **Cliente** (`client`, con cuenta): `/cliente/`.
- **Público** (sin cuenta): `/b/?b=<codigo>` reservar con nombre + WhatsApp · `/r/?t=<token>` su reserva (abono, comprobante, cancelar, calificar).
- **Admin**: el panel vive en CM → Apps → 💈 Barbería (`admin/` redirige; socios siguen en `admin/`).

## Pantallas
| URL | Qué es |
|---|---|
| `/` | Entrar (correo/clave, QR en PC; 🌿 pestañas Barbería \| Spa, `?rubro=spa`) → manda a equipo/ o cliente/ según rol |
| `/registro/` | Crear barbería o spa (registro.js: 1.º "¿Qué tienes?", `?rubro=` lo salta) |
| `/equipo/` `#hoy` `#agenda` `#clientes` `#chat` `#mas` | Panel (equipo.js). `#agenda?r=<id>` abre una hora |
| `/equipo/#negocio` `#horario` `#tiempos` `#servicios` `#links` `#ofertas` `#equipo` `#enlace` | Más → Tu barbería |
| `/equipo/#caja` `#estadisticas` `#resumen` `#volver` `#calificaciones` | Más → Ventas y clientes (caja: tocar un corte → 🧾 Comprobante) |
| `/equipo/#portafolio` `#redes` `#productos` `#giftcards` `#membresias` | G53b 🧩 módulos (sin el módulo abren la demo ▶️). Barbero: los ve si la barbería los tiene (vender, canjear, marcar corte, subir fotos) |
| `/equipo/#plan` `#modulos` `#invitar` `#respaldo` `#perfil` | Más → Tu plan / Configuración. 🧩 Módulos sale con la venta prendida (Free y Premium: incluidos ✅ + nuevos -20 %) |
| `/cliente/` | Inicio del cliente: horas, sellos, cumpleaños. Perfil → 📣 Recomienda tu barbería (link /b/ + QR). Sin Premium de cliente (G53) |
| `/b/?b=` · `/r/?t=` · `/legal.html` | Vista pública · reserva por link · términos (en un dominio propio, `/b/` sin `?b=` abre esa tienda) |

## Archivos clave
- `shared/core.js` (VERSION l.11), `shared/rubro.js` (🌿 textos por rubro: `K.t('clave')`, `K.rubro`), `shared/cuenta.js` (sesión, planes `tiene/limite`, `barberiaTiene` + `MODULO_DE`), `shared/perfil.js` (Mi plan, `upsell(que, mod)`, `bloquear(el, que, mod)`, compartir), `shared/config.js` (⚠️ correo: solo Edit).
- Propios: rubro.js, agenda.js, avisos.js, chat.js (tabla messages), dictado.js (🎤), perfil.js, cuenta.js, core.js/core.css.
- Del núcleo (NO editar aquí: SaaS/nucleo): auto, ayuda, barra, carga, comprobante, datos, fotos, humano, iconos, impresora, instalar, modulos, pagos, premium, qr, respaldo, seguro, tema.css, ui, verificar, vitrina, voz.
- `supabase/instalar.sql` (~7.300 l; db_version() l.21; notas_version l.25 = solo categorías) · `supabase/functions/enviar` (push y QR, 1.1).
- Pruebas: `supabase/pruebas/correr.sh` (SQL completa), SaaS/pruebas `g53b_barberia.js`, `g53_barberia.js`, `g39_barberia.js`, `bar_ui.js`, `bar_pagos.js`, `node celular.js barberia`, central.js.

## 🏭 G65 De fábrica (3.02 · bd 2.86) — prueba SaaS/pruebas/g65_barberia.js
- bar_fabrica_agregar(b): 31 servicios con categoría (Cortes, Barba, Combos, Niños, Color, Extras) · trigger barberias_fabrica · RPC servicios_fabrica() (dueño, botón #bFabSer en #servicios) · productos_fabrica() (módulo productos, #bPrFab, 15 con stock 0) · FREE servicios 40. prueba.sql borra los de fábrica al inicio (parte limpia).

## Planes y módulos (G39)
- Planes en tabla `planes` (grupo barberia/cliente; límites y opciones sí/no) → SQL `tiene()/limite()`, JS `K.tiene/K.barberiaTiene`.
- FREE: agenda, servicios, link de reservas, caja de cortes, 🧾 comprobante. PREMIUM: más barberos/clientes, estadísticas, colores, reportes de caja, comisiones…
- 🧩 Módulos (`cfx_modulos_app()` = recordatorios, sellos, campanas): `bar_tiene(clave, barberia)` = Premium **o** módulo comprado (`bar_modulo_clave`: recordatorios/recordar_wsp → recordatorios · sellos → sellos · recuperar/cumpleanos → campanas). `mi_cuenta().barberia.modulos` = {módulo: activo} solo con la venta prendida (si no, null y todo es como antes).
- Negocio = el dueño (`cfx_negocio_de_cuenta`: dueño → él, barbero → su dueño, cliente → null). Packs propios (Básico 1.490 · Completo 1.990), solo si seguían los de fábrica.
- G53 (2.97 · bd 2.82): módulos NUEVOS `bar_nuevos()` = espera, resenas (luego: antifalta, portafolio, giftcards, membresia, productos, agenda_redes; ya están en el catálogo del núcleo con demo). NO vienen en Premium; venta apagada = gratis (como el núcleo). `bar_sueltos(bid)` → `mi_cuenta().barberia.sueltos`; JS `K.NUEVOS` + `barberiaTiene`. `cfx_modulo_plan_app` = los 3 primeros incluidos en Premium (tienda: "✅ Incluido en tu Premium", sin packs que ya trae). Candado de un módulo nuevo → demo ▶️ directa (perfil.js upsell).
- G53b (3.00 · bd 2.84): los otros 6 nuevos. 💳 antifalta (`barberias.antifalta_abono/_faltas`, `bar_antifalta` en `reservar` y `reservar_invitado`; Más → Links de pago) · 🖼️ portafolio (`bar_portafolio`, máx. 24; sale en `vista_publica` → /b/ "Nuestros cortes") · 🎁 giftcards (`bar_giftcards` + usos; vender = dueño, entra a Caja; canjear = equipo) · 🔁 membresia (`bar_membresias` + usos; cortes/mes, cobrar suma meses y entra a Caja; cliente ve `mi_membresia` en Inicio) · 🛍️ productos (`bar_productos`; `producto_vender` baja stock y entra a Caja; el barbero no ve precios; botón en Caja) · 🤖 agenda_redes (solo pantalla: respuestas listas WhatsApp/Instagram). ⏳ `espera_resumen` → tarjeta en Inicio.
- G109 (3.36 · bd 3.14): 🔁⚡ membresía que se paga sola. Cliente: Inicio → Tu membresía → ⚡ Pagar sola cada mes (pide correo de MP) → suscripción preapproval con el MP del DUEÑO (negocio = owner_id; motor G106, ref `memb:<id>`). `membresia_mp_auto(id, correo, volver)` (solo el cliente de esa membresía, por cuenta o teléfono → la enlaza; activa, precio > 0, módulo y MP; 1.er cobro 1 día antes de vencer) · `membresia_mp_auto_revisar` (?mpm=<id> al volver; cliente o equipo) · `membresia_mp_auto_quitar` (cliente o dueño) · gancho `cfx_mp_neg_sub_app`: cobro → +1 mes + Caja (transferencia, nota '⚡ Pago automático Mercado Pago') + avisos; pausada o sin módulo → no suma, se apaga y aviso "revísalo". `membresia_guardar` apaga la suscripción si cambia el precio o se pausa. `mi_membresia` trae `mp` y `auto`; `membresia_lista` trae `auto` (dueño: "⚡ Se paga sola con tarjeta" + Editar → Quitar).
- ⏳ espera: `unirse_espera` exige `bar_tiene('espera')` (o Premium de cliente antiguo hasta que venza); el botón solo sale si la barbería lo tiene. ⭐ resenas: `barberias.google_resenas` (Más → Perfil de la barbería), tras 4-5 ★ en cliente/ y /r/ se pide reseña en Google (`Perfil.pedirGoogle`).
- 👤 Clientes sin Premium (G53): colores, favorito y ofertas VIP gratis; sin prioridad de viernes/sábado; límites del cliente = los Free (anti-abuso). Quien pagó Premium de cliente lo conserva hasta que venza.
- R1: trigger `profiles_vence` → todo Premium con fecha (30 días si viene sin fecha; admin no).

## Tablas propias (además de las cfx_* del núcleo)
planes, planes_info, profiles, barberias, bar_portafolio, bar_giftcards, bar_giftcard_usos, bar_membresias, bar_membresia_usos, bar_productos, user_invites, app_settings, textos, auditoria, app_secrets, push_subscriptions, avisos, licenses, requests, pagos, servicios, bloqueos, ofertas, reservas, calificaciones, lista_negra, lista_espera, caja, messages, blocks, reports, actualizaciones.

## Versiones
`shared/core.js` l.11 + `version.json` (version, bd, notas = SOLO categorías) + `db_version()` en instalar.sql. Ahora: 4.08 · bd 3.39 (antes 3.97 · bd 3.35) · enviar 1.4 (rama spa-rubro; main va en 3.92 · bd 3.32, ver «Merge»).
Auto-actualizar compara con `bd` de version.json (antes con `version` → se reinstalaba cada 10 min; arreglado en 2.79).

- G95 (3.22 · bd 3.01): la barbería parte FREE (sin dias_regalo) · probar_premium → núcleo cfx_pro_probar (barbería y cliente, 1 vez por correo) · mi_cuenta.prueba_pro → botón 🎁 en Mi plan (shared/perfil.js) · trial_used de antes → cfx_pruebas_usadas. Prueba: SaaS/pruebas/g95.js.

## 🧠 Del núcleo: falta aplicar aquí
- ✅ G37 (2.94): comprobante.js + impresora.js en OPCIONAL; Caja → tocar un corte → 🧾 Comprobante (logo con CFX_COMPROBANTE_DATOS; sin RUT sale igual, G31). Boleta SII: ✅ G92 (3.19 · bd 2.98) núcleo boleta.js/boleta.sql · gancho cfx_boleta_negocio_app = barbería del dueño · bar_caja_boleta(p_id, p_folio) + bar_caja_boleta_ver · Más → 🧾 Boleta SII (secBoleta) · Caja → corte → [data-bolsii].
- ✅ G39 + R1 (2.94 · bd 2.79): ver "Planes y módulos". Josué prende la venta en CM → Apps → 🧩.
- ✅ G42 🔐: links de pago del negocio con CFX_URL (cliente/, r/).
- ✅ G42e: utilidades Bootstrap ya enlazadas por el sincronizador.
- ✅ Núcleo 2.79 (2.95 · bd 2.80): ▶️ con SVG, 📣 Campañas genérico, 💬 avisos propios (CFX_DIALOGO), "Cuenta y ayuda" ya no sale bajo Clientes.
- G43: la tarjeta "🚀 Termina de armar tu negocio" ya sale en Inicio; afinar guiaPasos con campo exacto si Josué lo pide.
- G96 b (3.24 · bd 3.03): 📣 Promo destacada (módulo 'promos' en bar_nuevos; núcleo CFX_ANUNCIOS.promos; Más → 📣, ruta #promos) · gancho cfx_promo_negocios_app = quienes reservaron o tienen barberia_id. Prueba: SaaS/pruebas/g96b.js.
- G99 a (3.26 · bd 3.05 · enviar 1.3): ⚡ aviso instantáneo de Mercado Pago (núcleo): cfx_mp_aviso_url_app = app_settings url_enviar · enviar atiende ?cfx_mp=. Prueba: SaaS/pruebas/g99.js.
- G98 (3.25 · bd 3.04): ⚡ abono con el Mercado Pago de la barbería (núcleo mp_negocio.sql): reserva_mp_pagar/reserva_mp_revisar(token) · gancho cfx_mp_neg_pagado_app → agendada (pagado_con 'link', mp_pago) · liberar_vencidas pregunta a MP antes · /r/ y cliente.js botón ⚡ (mis_horas trae token) · dueño: Más → 💳 Links de pago (#cMpNeg, CFX_PAGOS.mpNegocio). Prueba: SaaS/pruebas/g98.js.
- G107 (3.34 · bd 3.12): 💳 abono con el Flow (Webpay) de la barbería: reserva_mp_pagar(token, volver, p_medio) · reserva_ver/mi panel .medios {mp, flow} · avisos dicen Webpay si mp_pago empieza con flow: · /r/ y cliente.js: botones [data-mp="mp"|"flow"] (CFX_PAGOS.botonesNegocio) · dueño: la tarjeta 💳 Tu Webpay con Flow aparece sola debajo de ⚡ (#cMpNeg). Prueba: SaaS/pruebas/g107.js.

- 🧩 G112 b · Packs 🌱 Básico · ⭐ Normal (clave `crecer`, destacado) · 💎 Completo, iguales en las 6; precios y módulos: SaaS/LANZAMIENTO.md (Módulos, paso 3). Solo cambian si siguen de fábrica.
- 🎬 G112 d · Estudio de contenido = 🧩 módulo 'estudio' (núcleo estudio.sql/estudio.js; ayuda.js lo carga al abrir: CFX_ESTUDIO.montar(zona, { rpc, probar, nombre })). Datos en cfx_estudio (solo el dueño por funciones). Entra en ⭐ Normal (si sigue de fábrica) y 💎 Completo. Dónde: equipo → Más → 🎬 Estudio de contenido (sección 'estudio').
- G113 (núcleo 3.21): ☰ Más en páginas que se deslizan de lado (pestañas + ⇅ ordenar/renombrar por persona), ≥ 900 px opciones en grilla pareja, 🗂️ CFX_CAJA y CFX_DIALOGO { lista } disponibles para elegir entre muchas opciones / mostrar listas.
- 🗂️ G117 (3.45): Más → 💳 Links → datos de transferencia por campos (núcleo CodeFixVitrina.transferencia sobre #tTransf; se guarda el mismo texto barberias.datos_transferencia).
- 📊 G118 (3.46): Más → Servicios → 📊 Cargar o actualizar muchos (núcleo CFX_RESPALDO.planilla; guardar_servicio por fila; conserva foto y barberos).
- 🖼️ G122 (3.47 · bd 3.18): Core.elegirImagen('vitrina'/'portada') sube a Storage (núcleo CFX_NUBE); img_ok (plpgsql) acepta la URL; Core.fondo/esFoto y b.js la muestran. Viejas (portada, servicios, ofertas, portafolio) pasan solas al entrar el equipo (cfx_fotos_viejas/cfx_foto_pasar).
- ⚠️ G128 b (3.51): Inicio del dueño → aviso CFX_COBRO.sinMedios si abono > 0 y sin link/🏦/⚡/💳 (equipo.js #sinMedio; la base bloquea reservar en ese caso). Checklist cuenta MP/Flow. Chat de la reserva = 💬 Escribir (el propio). Prueba: SaaS/pruebas/g128b.js.
- G140 (núcleo 3.36): Mi perfil → 🎨 Personalizar (ex Color y modo): temas listos, barra de abajo (tipo/tamaño/nombres), ↩️ de fábrica; se guarda en public.cfx_personal (nucleo/sql/personal.sql). Prueba: SaaS/pruebas/g140.js.
- 📱 G141 (núcleo 3.37): 🔗 Mis redes (CodeFixVitrina.redes + nucleo/sql/redes.sql, gancho cfx_redes_llave_app en instalar/schema) y 🎬 Estudio por link + 📸 pantallazo + 📊 gráficos + 💡 ideas sin base (nucleo/est-links.js). Pruebas: SaaS/pruebas/g141.js, g141b.js.
- 🎁📱 G142 (3.58 · bd 3.25 · núcleo 3.38): candado ⭐ de módulo con 🎁 Probar (CFX_MODULOS_TIENDA.prueba en perfil.js upsell) · redes por barbero: Cuenta y ayuda → 📱 Mis redes personales (equipo_redes en cuenta.js) y /b/ "Nuestro equipo" con íconos (CodeFixVitrina.redes.equipo). Pruebas: SaaS/pruebas/g142a.js, g142c.js.
- 🛡️ G144 (núcleo 3.40): sin fila "Panel de administración" ni limpieza/respaldo dentro de la app (todo en CM → Apps) · .cfx-num/.cfx-redondo (círculo perfecto) · 🎤/⬜ = íconos de línea · 💬 WhatsApp del registro → Mis redes (cfx_redes_con_wa; gancho cfx_whatsapp_app donde aplica; uno solo, el botón antiguo se oculta con redes.unWa) · .assetsignore: notas, SQL y pruebas NO se publican.
- G146 (3.61): #carroBarra (b/ y cliente/) con data-cfx-sobre-menu y bottom var(--cfx-carro-b, 76px): sigue al menú (núcleo ui.js) y ↑ va encima.
- G147 (3.62): 📱 "Síguenos" bajo el QR: perfil.js compartir({ redes: { rpc, persona } }) en 🔳 Mi link + equipo.js 🔗 Enlace y QR (núcleo redes.bajoQR).
- 🙂 G148 (3.63, núcleo 3.43): perfiles sin ícono → foto o la letra del nombre (el ícono guardado se conserva, no se muestra).
- 🔁 G162 (3.76 · bd 3.29, núcleo 3.56): módulo 'suscripciones' (bar_nuevos) = 🔁 Compras recurrentes del NÚCLEO (recurrente.js): Más (dueño) con clientes (mis_clientes) + servicios + productos; cliente: "Tus compras recurrentes" en el inicio (#recurrentes). Ganchos cfx_negocio_nombre_app / cfx_recurrente_cliente_app. Prueba g162b.js.

## 📱 G164 b (3.92 · bd 3.32, núcleo 3.83)
- ✏️ Nombre propio de cada equipo (⚙️ Mi cuenta → Avanzado → 📱 Mis equipos → ✏️). 📱 Equipos extra a la venta: tarjeta **Más equipos conectados** arriba de 🧩 Módulos y en Mis equipos (+1/+3/+5, precio por equipo desde el CM, $500 por defecto). Todo en el núcleo (equipos.js, equipos.sql); la app no tiene código propio.

## 📱 G164 (3.82 · bd 3.31, núcleo 3.62)
- Máx. equipos por cuenta (tope del CM → Control → 📱 Equipos, por defecto 3): núcleo equipos.js en el <head> + sql/equipos.sql (bloque núcleo de instalar.sql). Sin código propio de la app. Mi perfil → Avanzado → 📱 Mis equipos. Prueba SaaS/pruebas/g164.js.

## 🌿 Rubro spa (rama spa-rubro · 6 pasos ✅ · 3.91 → 3.97 · bd 3.32 → 3.35)
Una sola app y una sola base para barberías y spas: el negocio elige su rubro al crearse y la app habla, se ve y parte con el catálogo de ese rubro.
1. **Rubro en la base** (bd 3.32): `barberias.rubro` 'barberia'|'spa' (default 'barberia', no se puede cambiar: trigger `barberias_rubro_fijo`). Se fija en el registro (`raw_user_meta_data.rubro`) o con `preparar_invitacion(…, p_rubro)`. Sale en `mi_cuenta`, `vista_publica`, `barberia_publica`, `reserva_ver`. De fábrica: spa = 35 servicios en 10 categorías + 15 productos.
2. **Textos por rubro** (bd 3.33): `shared/rubro.js` → `K.t('clave')`, `K.rubro`, `data-t="clave"` en HTML (barbería/barbero/corte/💈 ↔ spa/terapeuta/sesión/🌿; mayúscula inicial en la clave = resultado con mayúscula). Con barbería el texto queda idéntico al de antes.
3. **Login y registro**: pestañas 💈 Barbería | 🌿 Spa (`?rubro=spa`), registro con «¿Qué tienes?» (`?rubro=` lo salta). El cliente de /b/ hereda el rubro del negocio; con tienda conocida no hay pestañas.
4. **Lo propio del spa** (bd 3.34, sin tablas nuevas): 🩺 observaciones del cliente (`profiles.notas`, solo el equipo), 🔁 membresía en sesiones/mes, 🎁 gift cards destacadas en /b/, «Nuestros trabajos», servicios por categoría plegables en /b/ y cliente/ (`Rubro.servicios`), textos globales adaptados (`Rubro.adaptar`).
5. **Ícono universal** 📅 «reserva con abono» (`icons/reserva.svg` + PNG 192/512/maskable + badge) en manifest, favicon, sw, login, registro y cabecera sin logo.
6. **Dominio propio por tienda** (bd 3.35): `barberias.dominio`, `dominio_valido`, `guardar_dominio`, `tienda_por_dominio` (anon). Más → 💳 Links → 🌐 Tu dominio (CNAME a `tiendas.codefix.cl`). En un dominio propio: /b/ sin `?b=`, título, marca, manifest y notificaciones con el nombre de la tienda; en el resto la marca es **CodeFix.cl**.

3.98: ícono «Reserva», Términos con nombre, enviar 1.5, ✂️ → `K.t('tijera')` (🌿 en spa) en equipo/cliente/b. Pruebas OK: rubro.js, flujo_spa, g_spa, g_dominio, flujo6.

Cierre (3.97, sin cambios de BD): todas las pruebas pasan. `correr.sh` (SQL) ✅ · `node supabase/pruebas/rubro.js` ✅ · navegador `flujo_spa.js` → `g_spa.js` → `g_dominio.js` ✅ · `flujo6.js` ✅ y `flujo7.js` ✅ con base limpia, adaptados: el admin va al CM (se comprueba la redirección y lo suyo se hace con las mismas RPC por HTTP), Más por rutas y hojas del núcleo, transferencia por campos (G117), Clientes en Más, G53 sin Premium de cliente, G95 sin días de regalo (ver navegador/LEEME.md). SaaS/pruebas: `g53b_barberia.js`, `g65_barberia.js`, `g53_barberia.js`, `g39_barberia.js` ✅. Migración probada: base de main (bd 3.32 de main, con datos) + `instalar.sql` de spa-rubro dos veces → 3.35, mismos conteos, todas quedan `rubro = 'barberia'` y sin dominio.

**⏳ Pendiente del núcleo / fuera de esta app**
- ✅ **Términos** (3.98 · núcleo 3.85): `ayuda.js` acepta `CFX_AYUDA_PEND.nombre` (cuenta.js manda `C.marcaNombre()` = tienda del dominio o «CodeFix.cl»). Además `CFX_HOST_AJENO` (host que no es de CodeFix → links entre apps a los Workers) y `CFX_MARCA_BLANCA` (tienda del dominio → sin franja «otras apps de CodeFix»), los pone core.js. El cambio está en SaaS/nucleo (rama spa-rubro) y copiado igual en shared/ayuda.js; al hacer merge, sincronizar.py lo trae.
- ✅ **enviar 1.5**: `crear_usuario` pasa `p_rubro` (body.rubro: 'spa' | 'barberia') a `preparar_invitacion`; `K.crearUsuario` manda `d.rubro`. ⚠️ Hay que **desplegar la función** (`supabase functions deploy enviar`) y que el CM mande `rubro` al crear un spa.
- ✅ **Ícono nuevo «Reserva»** (3.98): check de cinta menta → oro con destellos + palabra «Reserva», fondo turquesa → índigo (reemplaza al calendario con moneda). `icons/reserva.svg` + icon-192/512/maskable-512 + badge.png (check blanco). También en SaaS/nucleo/icons (rama spa-rubro de SaaS; falta llevarlo a main de SaaS).
- **Cloudflare Custom Hostnames** (lo hace Josué; no se tocaron DNS ni credenciales): 1) zona codefix.cl → SSL/TLS → Custom Hostnames (Cloudflare for SaaS) → *Fallback origin* `tiendas.codefix.cl` (registro proxied) · 2) ruta del Worker `barberia` en esa zona (`wrangler.jsonc`: `"routes": [{ "pattern": "*/*", "zone_name": "codefix.cl" }]` o panel → Domains & Routes) · 3) por tienda: *Add* `reservas.tienda.cl` (validación HTTP/TXT) → el cliente pone el CNAME que muestra 🌐 Tu dominio → *Active*. Otro destino: `BARB_CONFIG.DOMINIO_DESTINO` (config.js, solo Edit). Supabase → Auth → Redirect URLs: `https://reservas.tienda.cl/**` si se usan enlaces de correo desde ese dominio.
- SaaS/pruebas que fallan **igual en main** (no por spa-rubro): `bar_ui.js` (`#bCampana` oculto por el núcleo), `bar_pagos.js` («plan con precio central o premium») y `g28_bd_barberia.js` (prueba el aviso de base en admin/, que ahora redirige al CM). Hay que actualizarlas en SaaS.

## 🔀 Merge spa-rubro → main
**Qué cambia para las barberías que ya existen** (todas quedan `rubro = 'barberia'`; textos, catálogo y pantallas iguales que antes salvo esto):
- 📲 **Nombre de la app instalada / manifest**: «CodeFix.cl · Reserva tu hora» (short_name **CodeFix.cl**) en vez de «Barbería · Reserva tu hora». Android puede tardar en renombrar el acceso directo; iOS conserva el nombre con que se instaló.
- 📅 **Ícono nuevo** (calendario con ✓ y $) en favicon, ícono de la app, notificaciones (badge) y cabecera/portada de /b/ cuando no tienen logo propio (con logo se sigue viendo el logo).
- Pie de página: «💈 App de reservas por **CodeFix.cl**» (antes «CodeFix»). Notificaciones sin título: «🔔 CodeFix.cl · Nuevo aviso».
- **Login**: pestañas 💈 Barbería | 🌿 Spa (solo si no se conoce la tienda; con su link `?b=…&entrar=1` o ya usada en ese celular, no salen). **Registro**: primero «¿Qué tienes?».
- /b/ y cliente/: servicios agrupados por categoría (en barbería con los mismos títulos de siempre).
- Más → 💳 Links: nueva tarjeta 🌐 **Tu dominio** (opcional; sin Cloudflare listo, el dominio se guarda pero no llega a la app).
- El dueño puede ver «Observaciones» en la ficha del cliente solo en spa; en barbería sigue «Notas».

**Base de datos (bd 3.35)** — se aplica sola con `instalar.sql` (idempotente; probado dos veces sobre la base de main):
`barberias.rubro` (default 'barberia' + check + trigger fijo) · `barberias.dominio` (+ único y check) · `rubro_valido`, `dominio_valido`, `guardar_dominio`, `tienda_por_dominio` · `mi_cuenta`, `vista_publica`, `barberia_publica`, `reserva_ver`, `ocupacion` (trae `cliente_notas` al equipo), `preparar_invitacion(…, p_rubro)`, `bar_fabrica_agregar` y `productos_fabrica` por rubro, membresía en sesiones (motivo/caja). Sin tablas nuevas ni datos borrados.

**Checklist**
1. `git fetch && git checkout spa-rubro && git merge origin/main`. Main avanzó (QA 1.8 🔎, G164 b 📱, núcleo 3.83 → 3.92 · bd 3.32) con números que chocan con los de spa-rubro. Conflictos (4 trozos): `version.json` y `shared/core.js` l.11 → versión **3.98** (mayor que 3.96/3.97 y 3.92), bd **3.36**, notas = categorías de ambos · `supabase/instalar.sql` `db_version()` → '3.36' (el resto se une solo; revisar que queden las funciones de G164 b y las del rubro) · `equipo/equipo.js` lista de servicios: dejar el filtro de main (`fxSer`/`lSer`/`fxA`) con los textos por rubro de spa-rubro (`K.rubro === 'spa' ? 'los servicios' : 'los cortes'` y el ejemplo «masaje, facial, manicure…»).
2. `python3 SaaS/nucleo/sincronizar.py /home/user` si el núcleo cambió (no editar a mano los archivos del núcleo).
3. Pruebas: `supabase/pruebas/correr.sh` · `node supabase/pruebas/rubro.js` · navegador (`./preparar.sh`, `node server.js &`): `flujo_spa.js && g_spa.js && g_dominio.js`, luego `flujo6.js` y `flujo7.js` con base limpia · SaaS/pruebas `g53b/g65/g53/g39_barberia.js` · migración: base de main + `instalar.sql` dos veces (mismos conteos, rubro 'barberia').
4. Push a main → la base se actualiza sola a 3.36; probar en producción: login, /b/ de una barbería real, Más → Links (🌐 Tu dominio), registro de un spa de prueba (y borrarlo).
5. Avisar a las barberías del nuevo nombre/ícono («CodeFix.cl») si alguna pregunta por el acceso directo.
6. Después: pendientes del núcleo (Términos con nombre, `enviar` con rubro, ícono en SaaS main) y Cloudflare Custom Hostnames antes de ofrecer dominios propios.

## ✓ 4.08 · Marca universal «Reservaki» + un solo ícono
- La app ya no se llama «Barbería» ni «CodeFix.cl»: se llama **Reservaki** (manifest «Reservaki · Reserva tu hora», short_name Reservaki; `MARCA` en core.js; sw.js; títulos). Motivo: se crea UNA cuenta y el negocio (barbería, spa…) es un módulo que se compra; el nombre no puede ser de un rubro. «Reservaki» no aparecía en búsquedas web (dic. 2026); falta revisar dominio (.cl/.com) y marca en INAPI antes de publicitarla.
- Un solo ícono para todos: `icons/reserva.svg` (✓ «Reserva», menta → oro) + `icon-192/512/maskable-512.png` + `badge.png`. Se borraron `reserva-barberia.svg`, `reserva-spa.svg` e `icon-barberia-*` / `icon-spa-*`; core.css ya no cambia el logo por `data-rubro`. `Core.aplicarIcono()` solo rehace el manifest si hay tienda con dominio propio (su nombre, mismo ícono).
- Lo que sigue por rubro: textos, emoji y color (`Rubro`). Con logo propio se ve el logo del negocio.
- 4.10 · núcleo 3.93: el nombre «Barbería» también salió del núcleo (franja «otras apps» = «Reservaki» en color #0f766e, Términos, `detectar()` reconoce /Barber|Reservaki/), del CM (apps.js con ícono `check`, control.js, Estudio) y de docs/catalogo.html.

## 🔑 4.00 · Ícono por rubro y login sin pestañas (⚠️ el ícono por rubro se quitó en 4.08)
- Íconos: `icons/reserva-barberia.svg` (negro y dorado, poste de barbero) · `icons/reserva-spa.svg` (salvia, hoja) · `icons/reserva.svg` neutro (CodeFix.cl). PNG: `icon-<rubro>-192/512/maskable-512.png`. CSS en core.css por `html[data-rubro]` y `html[data-marca="neutra"]`; `Core.aplicarIcono()` (lo llama `Rubro.aplicar`) cambia favicon, apple-touch-icon y el manifest (blob con los íconos del rubro; nombre de la tienda si hay dominio propio).
- Login (`index.html`): sin pestañas. Tienda conocida → su rubro. Si no, el correo escrito decide con `barb:correos` = { correo: rubro } (lo guarda `aplicarMarca` en cuenta.js al entrar; solo en ese celular, nunca se pregunta al servidor). Correo desconocido → marca neutra (ícono neutro, textos «tu negocio», color #0f766e). `?rubro=spa|barberia` lo fuerza.
- Un correo = una cuenta (Supabase Auth): para probar un spa con el mismo Gmail usar un alias `tucorreo+spa@gmail.com`.
- Pruebas: flujo_spa.js (login neutro, ?rubro=spa, correo reconocido → ícono/favicon/manifest del spa), g_spa, g_dominio, flujo6 ✅.

## 🔀 4.02 · bd 3.38 · Un correo, barbería y spa
- Un dueño puede tener **un negocio por rubro** (barbería + spa) con el mismo correo y clave. `barberias.owner_id` ya no es único: índice único `barberias_owner_rubro_uq (owner_id, rubro)`.
- `profiles.barberia_id` = negocio ACTIVO. `del_equipo(perfil, negocio)`: el dueño es equipo de todos sus negocios (agenda, /b/, reservar, bloqueos, favoritos…). `horario_de(barbero, negocio)` y `validar_hora(…, p_barberia)` usan el horario y los bloqueos del negocio de la reserva.
- RPC: `crear_negocio(p_nombre, p_rubro)` (solo dueño; queda activo; servicios de fábrica del rubro; WhatsApp del activo) · `cambiar_negocio(p_id)` · `mi_cuenta().negocios` [{id, nombre, rubro, codigo, logo, activo}].
- **Compartido** (es del dueño): plan Premium, módulos, Mercado Pago/Flow, cupones y sellos del núcleo. **Por negocio**: servicios, agenda, caja, equipo, clientes, horario, links, dominio.
- App: Más → 🔀 **Mis negocios** (`secNegocios`: entrar a otro, abrir el que falta). Login: si la cuenta tiene 2 negocios, pregunta «¿A dónde quieres entrar?». Registro con un correo que ya existe → «ábrelo en Más → 🔀 Mis negocios».
- Seguridad de datos: trigger `barberias_antes_borrar` (si se borra un negocio, el dueño pasa al otro antes de la cascada). Eliminar la cuenta del dueño borra equipo y clientes de **todos** sus negocios.
- Pruebas: prueba.sql (bloque 🏪) · navegador `g_negocios.js` (después de flujo_spa.js). El simulador (server.js) ahora responde «User already registered» como Supabase.

## 🔀 4.07 · bd 3.39 · núcleo 3.91 · G188 Barbería + Spa se compra
- Módulo 🧩 `otro_negocio` («🔀 Barbería + Spa», en `bar_nuevos`; catálogo del núcleo). Precio de fábrica **$2.990/mes** (`cfx_config.modulos_venta.precios.otro_negocio`, no se pisa; CM → Apps → 🧩 lo cambia). Premium -20 %. **No entra en el pack «*» (Completo)**. Venta de módulos apagada = gratis (como todos).
- `crear_negocio` lo exige · `bar_negocio_ok(bid)`: el primer negocio del dueño siempre; los otros, con el módulo · `cambiar_negocio` lo exige · `mi_cuenta`: si venció, el dueño vuelve solo a su primer negocio; `negocios[].bloqueado` (🔒 en login y Mis negocios). Nada se borra; clientes y equipo del otro siguen reservando.
- Plan y módulos son del dueño: se pagan una vez y sirven para los dos.
- Registro (4.06): correo ya existente → aviso (antes «Revisa tu correo» sin correo) + 📧 Reenviar correo + `emailRedirectTo` a la app.
- Pruebas: prueba.sql (bloque 🔀 G188) ✅.

- G189 (4.09 · núcleo 3.92): 🔎 buscador universal (CFX_BUSCAR) en el Inicio del equipo (equipo.js buscadorInicio, un solo nodo BUS): clientes → ficha, horas (ocupacion) → #agenda?r=, servicios; preparar = mas() para buscar el Más sin abrirlo. Prueba: SaaS/pruebas/g189.js barberia.

## 🛒 G194 (4.15, núcleo 3.99)
- Caja → 🛒 Nueva venta (equipo.js ventaNueva) = venta universal del núcleo (CFX_VENTA, igual a Despega): servicios por categoría + 🛍️ productos con stock en un cajón, Otro, − cantidad +, precio con 🧮, efectivo/transferencia, vuelto, cliente/propina/barbero/nota. Cada servicio = 1 corte (anotar_corte, comisiones igual); Otro = 1 fila con su total; producto = producto_vender. Si algo falla a medias, lo ya anotado sale de la venta (no se cobra 2 veces). El barbero la usa sin montos. "✏️ Anotar a mano (con dictado)" abre el formulario de antes; tocar un movimiento lo edita como siempre. Prueba g194.js.

## 🧩 G195 (núcleo 4.00) módulos = derechos de uso
Fichas en cfx_modulos_registro (bloque G195 al final de instalar.sql: cfx_modulos_fichas(lista, premium) + cfx_modulos_app lee el registro). Módulo nuevo → agregarlo a esa lista (llega APAGADO al precio general). Acceso SOLO con cfx_modulo_de. Precios/ofertas/cupones/regalos: CM → Control → 🧩 Módulos. ⭐ Premium de fábrica: recordatorios, sellos, campanas (15 fichas). cfx_modulo_plan_app → false (Premium sale de la ficha; bar_tiene sigue para planes).

## 📴 G199 Sin internet (CADENA G199 parte 6; aún en rama)
`shared/cuenta.js` rpc() central: con sesión, las escrituras 🟢/🟡 del inventario (lista ESCRIBE) van por `CFX_COLA.poner` (cfx_op: nunca duplica) y las lecturas clave (LEE: agenda/ocupacion, caja, clientes, pendientes…) por `CFX_COLA.leer` (sin red "📴 datos de hace X"). Con red = igual que antes. Sin red → Error `.cola` "Guardado sin internet ⏳" (C.accion lo muestra sin ⚠️ y cierra la hoja). Reservas/horas 🟡: si al volver el servidor rechaza (hora ocupada) → ⚠️ en la bandeja del núcleo con el motivo. 🔴 directo: pagos, chat, fotos, admin, /b/ y /r/ (invitado). Prueba SaaS/pruebas/g199f.js.
