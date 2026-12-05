# Pruebas en el navegador (desarrollo)

Simulan Supabase sobre un PostgreSQL local y recorren la app completa con Playwright.

```bash
cd supabase/pruebas/navegador && npm install
./preparar.sh            # base local limpia (stub.sql + instalar.sql + claves simuladas; admin: admin123)
node server.js &         # sirve la app en http://localhost:8787 y simula /auth (entrar y crear cuenta), /rest/v1/rpc y /functions/v1/enviar
node flujo6.js           # v2.0 completo: reserva sin cuenta, comprobante, aprobar, saldo, reagendar, calificaciones, lista negra, cuenta desde el link, barbero sin montos; admin → CM (pago Premium, reglas, planes, precios)
node flujo7.js           # v2.1 (base limpia): socio (en admin/), barbería registrada sola y referida, duración real, devolución sin verificar, recordatorio, resumen del mes
node flujo_spa.js        # 🌿 rubro spa (base limpia): login con pestañas, registro "¿Qué tienes?", cliente desde /b/ hereda el rubro
node g_dominio.js        # 🌐 paso 6 (después de flujo_spa.js): Tu dominio, /b/ y login desde reservas.armonia.cl (host simulado), host desconocido = CodeFix.cl
node g_spa.js            # 🌿 paso 4 (después de flujo_spa.js): /b/ por categorías plegables, 🎁 gift cards, «Nuestros trabajos», 🩺 observaciones, membresía en sesiones
# Recorridos encadenados (sobre la misma base, en orden): node flujo.js && node flujo2.js && node flujo3.js && node flujo4.js && node flujo5.js
```

Las capturas quedan en `./capturas`. Para repetir `flujo6.js` o la cadena, vuelve a correr `./preparar.sh` (con el servidor detenido).

**Admin = Centro de Mando (G34).** El admin que entra va al CM (`admin/` redirige; los socios siguen en `admin/`). `flujo6.js` y `flujo7.js` comprueban esa
redirección (el CM se simula con una página vacía) y hacen lo del admin con las mismas RPC / función `enviar` que usa el CM, por HTTP contra `server.js`
(`adminApi`). Las secciones de Más se abren por su ruta (`#servicios`, `#links`…) y se cierran las hojas del núcleo (`.cfx-hoja-m`); la ventana de Términos
se salta con `CFX_SIN_HOLA`.
