/* CodeFix · Íconos modernos para todas las apps (mismo archivo en cada repositorio).
   Cambia el emoji del inicio de menús, botones, títulos, etiquetas y avisos por un ícono de línea (SVG),
   en cualquier parte del texto (inicio, medio o final: "Hola 👋") y también en lo que se dibuja después.
   Los emojis que son contenido no se tocan: selector de íconos o avatares, logos del negocio, mensajes de chat,
   campos de texto y listas desplegables (option no admite íconos).
   Para que un elemento conserve su emoji: class="no-ico" o data-emoji.
   QA 1.1 · Íconos escritos directo en el código (sin emoji, sin parpadeo): el catálogo se pone en la página como
   <symbol id="ic-NOMBRE"> y se usa así:
     HTML: <span class="ic-e"><svg><use href="#ic-carro"/></svg></span>Carro     (clases extra: solo · en · verde · rojo · ambar · oro · azul · gris)
     JS:   CodeFixIconos.ic('carro') → el mismo HTML;  CodeFixIconos.ic('ok', 'verde solo')
   Mismo dibujo (24×24, línea 2) y tamaño (1,12 em) que el cambio automático, que queda solo de respaldo. */
(function () {
  'use strict';
  if (window.CodeFixIconos) return;

  const P = {
    estrella: '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z"/>',
    ok: '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l2.7 2.7L16.5 9.5"/>',
    no: '<circle cx="12" cy="12" r="9"/><path d="M9 9l6 6M15 9l-6 6"/>',
    prohibido: '<circle cx="12" cy="12" r="9"/><path d="M5.6 5.6l12.8 12.8"/>',
    alerta: '<path d="M12 3.5l9.5 16.5h-19z"/><path d="M12 10v4.5M12 17.5v.01"/>',
    chat: '<path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.7A8 8 0 1 1 21 12z"/>',
    campana: '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9M10 21a2 2 0 0 0 4 0"/>',
    campanaNo: '<path d="M8.7 3.6A6 6 0 0 1 18 8c0 3 .6 5 1.3 6.4M17 17H3s3-2 3-9c0-.8.1-1.5.4-2.2M10 21a2 2 0 0 0 4 0M3 3l18 18"/>',
    recibo: '<path d="M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6M9 16h3"/>',
    tarjeta: '<rect x="2.5" y="5" width="19" height="14" rx="2"/><path d="M2.5 10h19M6 15h4"/>',
    tijeras: '<circle cx="6" cy="6" r="3"/><circle cx="6" cy="18" r="3"/><path d="M8.1 8.1L20 20M8.1 15.9L20 4"/>',
    calendario: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
    usuario: '<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4 4-6 8-6s8 2 8 6"/>',
    usuarios: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.5 3-5.5 6.5-5.5s6.5 2 6.5 5.5M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.7c2 .6 3.5 2.3 3.5 5.3"/>',
    celular: '<rect x="6" y="2.5" width="12" height="19" rx="2.5"/><path d="M11 18h2"/>',
    arena: '<path d="M6 3h12M6 21h12M7 3c0 5 5 6 5 9s-5 4-5 9M17 3c0 5-5 6-5 9s5 4 5 9"/>',
    portapapeles: '<rect x="6" y="4" width="12" height="17" rx="2"/><path d="M9 4V3h6v1M9 10h6M9 14h6"/>',
    megafono: '<path d="M3 10v4a1 1 0 0 0 1 1h2l5 4V5L6 9H4a1 1 0 0 0-1 1zM15 9a4 4 0 0 1 0 6M18 6a8 8 0 0 1 0 12"/>',
    etiqueta: '<path d="M3 12V4h8l10 10-8 8z"/><circle cx="7.5" cy="8.5" r="1.5"/>',
    candado: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    abierto: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 7.5-2"/>',
    camara: '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>',
    refrescar: '<path d="M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5"/>',
    repetir: '<path d="M17 2l3 3-3 3M4 11V9a4 4 0 0 1 4-4h12M7 22l-3-3 3-3M20 13v2a4 4 0 0 1-4 4H4"/>',
    bici: '<circle cx="6" cy="16" r="4"/><circle cx="18" cy="16" r="4"/><path d="M6 16l4-8h5l3 8M10 8l2 8M14 5h3"/>',
    basura: '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>',
    billete: '<rect x="2.5" y="6" width="19" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/><path d="M6 9v.01M18 15v.01"/>',
    regalo: '<rect x="3" y="8" width="18" height="5" rx="1"/><path d="M5 13v8h14v-8M12 8v13M12 8C10 4 6.5 4 6.5 6.5S10 8 12 8zM12 8c2-4 5.5-4 5.5-1.5S14 8 12 8z"/>',
    lapiz: '<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M13.5 6.5l4 4"/>',
    conexion: '<path d="M8 3L4 7l4 4"/><path d="M4 7h16"/><path d="M16 21l4-4-4-4"/><path d="M20 17H4"/>',
    llave: '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M17 6l3 3M15 8l2 2"/>',
    carro: '<circle cx="9" cy="20" r="1.4"/><circle cx="18" cy="20" r="1.4"/><path d="M2.5 3.5h3l2.6 12h11l2-8H7"/>',
    guardar: '<path d="M5 3h11l3 3v15H5z"/><path d="M8 3v5h7V3M8 21v-7h8v7"/>',
    paleta: '<path d="M12 3a9 9 0 1 0 0 18c1.1 0 1.5-.8 1.5-1.5 0-1.3-1-1.5-1-2.7 0-1 .8-1.8 1.8-1.8H17a4 4 0 0 0 4-4C21 6.6 17 3 12 3z"/><circle cx="7.5" cy="11" r="1"/><circle cx="10" cy="7" r="1"/><circle cx="15" cy="7" r="1"/>',
    tienda: '<path d="M3 9l1.5-5h15L21 9M3 9v11h18V9M3 9h18M9 20v-6h6v6"/>',
    enlace: '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
    escoba: '<path d="M14 3l-4 9M7 12h8l2 9H5z"/><path d="M9 16v5M13 16v5"/>',
    subir: '<path d="M12 16V4M7 9l5-5 5 5M5 20h14"/>',
    bajar: '<path d="M12 4v12M7 11l5 5 5-5M5 20h14"/>',
    chispa: '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM19 16l.8 2.2L22 19l-2.2.8L19 22l-.8-2.2L16 19l2.2-.8z"/>',
    herramienta: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
    fuego: '<path d="M12 22c4 0 7-2.8 7-7 0-3.5-2.4-5.6-4-8-.5 2-1.8 3-3 3 0-3-1.5-5-3-6-.5 4-4 6.5-4 11 0 4.2 3 7 7 7z"/>',
    banco: '<path d="M3 10l9-6 9 6M5 10v8M9.5 10v8M14.5 10v8M19 10v8M3 21h18"/>',
    grafico: '<path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/>',
    tendencia: '<path d="M3 17l6-6 4 4 8-8M15 7h6v6"/>',
    baja: '<path d="M3 7l6 6 4-4 8 8M15 17h6v-6"/>',
    mas: '<path d="M12 5v14M5 12h14"/>',
    cohete: '<path d="M5 15c-1.5 1.5-2 5-2 5s3.5-.5 5-2M14 4c3-1 6-1 6-1s0 3-1 6l-7 7-5-5zM9 11l-3-1-2 2 4 1M13 15l1 3-2 2-1-4"/>',
    ajustes: '<path d="M4 6h9M17 6h3M4 12h3M11 12h9M4 18h11M19 18h1"/><circle cx="15" cy="6" r="2"/><circle cx="9" cy="12" r="2"/><circle cx="17" cy="18" r="2"/>',
    rayo: '<path d="M13 2L4 14h7l-1 8 9-12h-7z"/>',
    reloj: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    diana: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>',
    ojo: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    diamante: '<path d="M6 3h12l3 6-9 12L3 9zM3 9h18M9 3l3 6 3-6M12 21L9 9M12 21l3-12"/>',
    pin: '<path d="M12 21s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12z"/><circle cx="12" cy="9" r="2.5"/>',
    qr: '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><path d="M14 14h3v3h-3zM20 14v.01M14 20h.01M17 20h4v-3"/>',
    balanza: '<path d="M12 3v18M7 21h10M5 7h14M5 7l-3 7a3 3 0 0 0 6 0zM19 7l-3 7a3 3 0 0 0 6 0z"/>',
    casa: '<path d="M4 11l8-7 8 7v9a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z"/>',
    camion: '<path d="M2 6h12v10H2zM14 10h4l3 3v3h-7"/><circle cx="6" cy="18" r="2"/><circle cx="17" cy="18" r="2"/>',
    caja: '<path d="M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10"/>',
    puerta: '<path d="M15 4h4a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-4M10 16l4-4-4-4M14 12H4"/>',
    ampolleta: '<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2V16h5v-.1c0-.8.4-1.5 1-2A6 6 0 0 0 12 3z"/>',
    lupa: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
    documento: '<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4M9 12h6M9 16h6"/>',
    libro: '<path d="M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 19a2 2 0 0 1 2-2h13"/>',
    corazon: '<path d="M12 20s-8-4.8-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 9c0 6.2-8 11-8 11z"/>',
    microfono: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>',  // G144 c
    casilla: '<rect x="4.5" y="4.5" width="15" height="15" rx="3"/>',  // G144 c: ⬜ ◻️ de las listas por hacer
    mapa: '<path d="M9 4L3 6v14l6-2 6 2 6-2V4l-6 2zM9 4v14M15 6v14"/>',
    brujula: '<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5l-2 5-5 2 2-5z"/>',
    escudo: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
    trofeo: '<path d="M8 4h8v5a4 4 0 0 1-8 0zM8 6H4v2a3 3 0 0 0 4 3M16 6h4v2a3 3 0 0 1-4 3M12 13v4M8 21h8M9 17h6"/>',
    bandera: '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
    imagen: '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="9" cy="10" r="2"/><path d="M21 16l-5-5-9 9"/>',
    pulso: '<path d="M3 12h4l3-7 4 14 3-7h4"/>',
    auto: '<path d="M19 17h2c.6 0 1-.4 1-1v-3c0-.9-.7-1.7-1.5-1.9C18.7 10.6 16 10 16 10s-1.3-1.4-2.2-2.3c-.5-.4-1.1-.7-1.8-.7H5c-.6 0-1.1.4-1.4.9l-1.4 2.9A3.7 3.7 0 0 0 2 12v4c0 .6.4 1 1 1h2"/><circle cx="7" cy="17" r="2"/><path d="M9 17h6"/><circle cx="17" cy="17" r="2"/>',
    infinito: '<path d="M6 9a3 3 0 1 0 0 6c3 0 9-6 12-6a3 3 0 1 1 0 6c-3 0-9-6-12-6z"/>',
    clip: '<path d="M20 11l-8.5 8.5a5 5 0 0 1-7-7L13 4a3.5 3.5 0 0 1 5 5l-8.5 8.5a2 2 0 0 1-3-3L14 7"/>',
    nube: '<path d="M7 18a4 4 0 0 1-.6-8A6 6 0 0 1 18 9a4.5 4.5 0 0 1-.5 9z"/>',
    correo: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>',
    carnet: '<rect x="2.5" y="5" width="19" height="14" rx="2"/><circle cx="8.5" cy="11" r="2"/><path d="M5.5 16c.5-1.5 1.7-2.2 3-2.2s2.5.7 3 2.2M14 10h4M14 13.5h4"/>',
    luna: '<path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z"/>',
    sol: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    contraste: '<circle cx="12" cy="12" r="9"/><path d="M12 3v18" /><path d="M12 3a9 9 0 0 1 0 18z" fill="currentColor"/>',
    pausa: '<rect x="6" y="5" width="4" height="14" rx="1"/><rect x="14" y="5" width="4" height="14" rx="1"/>',
    play: '<circle cx="12" cy="12" r="9"/><path d="M10 8.5v7l5.5-3.5z"/>',
    mundo: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18"/>',
    ayuda: '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6V14M12 17.5v.01"/>',
    salvavidas: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="4"/><path d="M5.6 5.6l3.6 3.6M14.8 14.8l3.6 3.6M18.4 5.6l-3.6 3.6M9.2 14.8l-3.6 3.6"/>',
    servidor: '<rect x="3" y="4" width="18" height="7" rx="1.5"/><rect x="3" y="13" width="18" height="7" rx="1.5"/><path d="M7 7.5h.01M7 16.5h.01"/>',
    pantalla: '<rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/>',
    corona: '<path d="M3 8l4 4 5-7 5 7 4-4-2 11H5z"/>',
    calculadora: '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M8 7h8M8 12h.01M12 12h.01M16 12h.01M8 16h.01M12 16h.01M16 16h.01"/>',
    impresora: '<path d="M7 9V3h10v6M7 18H4v-7h16v7h-3M7 14h10v7H7z"/>',
    telefono: '<path d="M5 3h4l2 5-2.5 1.5a11 11 0 0 0 6 6L16 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 5a2 2 0 0 1 2-2z"/>',
    flecha: '<path d="M7 17L17 7M8 7h9v9"/>',
    mano: '<path d="M7 11V5.5a1.5 1.5 0 0 1 3 0V11M10 10V4a1.5 1.5 0 0 1 3 0v6M13 10V5a1.5 1.5 0 0 1 3 0v6M16 11V8a1.5 1.5 0 0 1 3 0v6c0 4-3 7-7 7-3 0-4.5-1.5-6-4l-2-3.5a1.5 1.5 0 0 1 2.5-1.5L7 14"/>',
    musculo: '<path d="M6.5 6.5l11 11"/><path d="M21 21l-1-1"/><path d="M3 3l1 1"/><path d="M18 22l4-4"/><path d="M2 6l4-4"/><path d="M3 10l7-7"/><path d="M14 21l7-7"/>',
    punto: '<circle cx="12" cy="12" r="6" fill="currentColor" stroke="none"/>',
    cara: '<circle cx="12" cy="12" r="9"/><path d="M8.5 14.5a4.5 4.5 0 0 0 7 0M9 9.5v.01M15 9.5v.01"/>',
    apps: '<rect x="4" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5"/>',
    cerebro: '<path d="M12 5a3 3 0 0 0-5.6-1.5A3 3 0 0 0 4 8a3 3 0 0 0 0 5 3.5 3.5 0 0 0 4 5.5A3 3 0 0 0 12 20zM12 5a3 3 0 0 1 5.6-1.5A3 3 0 0 1 20 8a3 3 0 0 1 0 5 3.5 3.5 0 0 1-4 5.5A3 3 0 0 1 12 20zM12 5v15"/>',
    pulgar: '<path d="M7 11v9H4v-9zM7 11l4-8c1.5 0 2.5 1 2.5 2.5V9h5a2 2 0 0 1 2 2.3l-1.2 7A2 2 0 0 1 17.3 20H7"/>',
    derecha: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    abajo: '<path d="M12 5v14M6 13l6 6 6-6"/>',
    arriba: '<path d="M12 19V5M6 11l6-6 6 6"/>',
    torta: '<path d="M4 21h16v-8H4zM4 16c2 1.5 4 1.5 5.3 0 1.4 1.5 4 1.5 5.4 0 1.3 1.5 3.3 1.5 5.3 0M8 13V9M12 13V9M16 13V9M8 6v.01M12 6v.01M16 6v.01"/>',
    comida: '<path d="M7 3v8M5 3v5a2 2 0 0 0 4 0V3M7 11v10M17 21V3c-2 1-3 4-3 8h3"/>',
    ropa: '<path d="M8 3l-5 3 2 5 3-1v11h8V10l3 1 2-5-5-3c-.5 1.5-2 2.5-4 2.5S8.5 4.5 8 3z"/>',
    belleza: '<path d="M10 3h4v5h-4zM8 10a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2h-4a2 2 0 0 1-2-2z"/>',
    huella: '<circle cx="12" cy="16" r="3.5"/><circle cx="5.5" cy="10.5" r="2"/><circle cx="9.5" cy="6" r="2"/><circle cx="14.5" cy="6" r="2"/><circle cx="18.5" cy="10.5" r="2"/>',
    planta: '<path d="M12 21v-9M12 12c0-4-3-6-7-6 0 4 3 6 7 6zM12 12c0-5 3-8 8-8 0 5-3 8-8 8z"/>',
    taza: '<path d="M4 9h12v6a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5zM16 11h1.5a2.5 2.5 0 0 1 0 5H16M8 3v3M12 3v3"/>',
    sueno: '<path d="M4 10h6l-6 7h6M13 4h5l-5 6h5"/>',
    carpeta: '<path d="M3 6a1 1 0 0 1 1-1h5l2 2h9a1 1 0 0 1 1 1v11a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/>',
    enchufe: '<path d="M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0zM12 17v4"/>',
    senal: '<path d="M5 20v-3M10 20v-7M15 20V9M20 20V4"/>',
    bateria: '<rect x="2" y="7" width="17" height="10" rx="2"/><path d="M22 11v2M6 10v4M10 10v4M14 10v4"/>',
    bateriaBaja: '<rect x="2" y="7" width="17" height="10" rx="2"/><path d="M22 11v2M6 10v4"/>',
    video: '<rect x="3" y="6" width="13" height="12" rx="2"/><path d="M16 10l5-3v10l-5-3z"/>',
    bot: '<rect x="4" y="8" width="16" height="12" rx="3"/><path d="M12 8V4M9 13v.01M15 13v.01M9 17h6"/>',
    ojoNo: '<path d="M3 3l18 18M10.6 5.1A9.7 9.7 0 0 1 12 5c6 0 10 7 10 7a17 17 0 0 1-3.2 3.9M6.6 6.6C3.8 8.4 2 12 2 12s4 7 10 7c1.9 0 3.6-.7 5-1.6M9.9 9.9a3 3 0 0 0 4.2 4.2"/>',
    medalla: '<circle cx="12" cy="15" r="6"/><path d="M8.5 10L6 3h4l2 5M15.5 10L18 3h-4l-1 3"/>',
    triste: '<circle cx="12" cy="12" r="9"/><path d="M15.5 16a4.5 4.5 0 0 0-7 0M9 9.5v.01M15 9.5v.01"/>',
    control: '<path d="M7 7h10a5 5 0 0 1 5 5v1a4 4 0 0 1-7.2 2.4L14 14h-4l-.8 1.4A4 4 0 0 1 2 13v-1a5 5 0 0 1 5-5zM7 10v4M5 12h4M15.5 11v.01M17.5 13v.01"/>',
    audifonos: '<path d="M4 15v-3a8 8 0 0 1 16 0v3M4 15h3v5H5a1 1 0 0 1-1-1zM20 15h-3v5h2a1 1 0 0 0 1-1z"/>',
    numeros: '<path d="M4 9h16M4 15h16M10 3L8 21M16 3l-2 18"/>',
    pelota: '<circle cx="12" cy="12" r="9"/><path d="M12 7l4 3-1.5 4.5h-5L8 10zM12 7V3M16 10l4-1M14.5 14.5l2.5 3.5M9.5 14.5L7 18M8 10L4 9"/>',
    dado: '<rect x="4" y="4" width="16" height="16" rx="3"/><path d="M9 9v.01M15 15v.01M12 12v.01"/>',
    compartir: '<circle cx="18" cy="5" r="3"/><circle cx="6" cy="12" r="3"/><circle cx="18" cy="19" r="3"/><path d="M8.6 13.5l6.8 4M15.4 6.5l-6.8 4"/>',
    enviar: '<path d="M22 2L11 13M22 2l-7 20-4-9-9-4z"/>',
    // QA 1.1 · los que faltaban (★ ✓ ✕ y emojis sin ícono)
    cerrar: '<path d="M6 6l12 12M18 6L6 18"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    estrellaLlena: '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z" fill="currentColor"/>',
    menos: '<path d="M5 12h14"/>',
    pesos: '<path d="M12 3v18M16.5 7.5c-.8-1.3-2.4-2-4.5-2-2.8 0-4.5 1.4-4.5 3.3 0 4.4 9 2.4 9 6.9 0 1.9-1.8 3.3-4.5 3.3-2.2 0-3.9-.8-4.8-2.2"/>',
    matraz: '<path d="M9 3h6M10 3v6l-5.5 9.5A1.7 1.7 0 0 0 6 21h12a1.7 1.7 0 0 0 1.5-2.5L14 9V3M7.5 15h9"/>',
    bola: '<circle cx="12" cy="10.5" r="7"/><path d="M7 20.5h10M8.5 17l-1 3.5M15.5 17l1 3.5M9.5 8a3 3 0 0 1 2.5-1.5"/>',
    letras: '<path d="M3 18l4-11 4 11M4.5 14h5M14 11.5a2.5 2.5 0 0 1 5 0V18M19 14.5h-2.5a2 2 0 1 0 0 4c1.4 0 2.5-1 2.5-2.5"/>',
    chincheta: '<path d="M9 3h6l-1 6 3 3v2H7v-2l3-3zM12 14v7"/>',
    marcador: '<path d="M6 3h12v18l-6-4-6 4z"/>',
    anzuelo: '<circle cx="14" cy="4" r="1.5"/><path d="M14 5.5V14a4 4 0 0 1-8 0v-3l2.5 2"/>',
    ventana: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18M6 6.5h.01M8.5 6.5h.01"/>',
    pelicula: '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M7 3v18M17 3v18M3 7.5h4M3 12h18M3 16.5h4M17 7.5h4M17 16.5h4"/>',
    izquierda: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
    volver: '<path d="M9 14l-5-5 5-5"/><path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11"/>',
    siguiente: '<path d="M5 5l9 7-9 7zM19 5v14"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5.5M12 7.5v.01"/>',
    bolsa: '<path d="M6 2.5L3 6.5v13a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-13l-3-4zM3 6.5h18M16 10.5a4 4 0 0 1-8 0"/>',  // QA 1.2 · Productos / tienda del cliente
    ticket: '<path d="M2.5 9a3 3 0 0 1 0 6v2a2 2 0 0 0 2 2h15a2 2 0 0 0 2-2v-2a3 3 0 0 1 0-6V7a2 2 0 0 0-2-2h-15a2 2 0 0 0-2 2zM13 5v2M13 17v2M13 11v2"/>',  // QA 1.2 · cupones
    semaforo: '<rect x="7.5" y="2.5" width="9" height="19" rx="3"/><circle cx="12" cy="7" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="12" cy="17" r="1.5"/>',
    bicho: '<rect x="7" y="7" width="10" height="13" rx="5"/><path d="M9 7.5a3 3 0 0 1 6 0M12 11v9M7 11H3.5M17 11h3.5M7 15H3M17 15h4M7.5 18.5L4.5 21M16.5 18.5l3 2.5M9.5 4.5L8 2.5M14.5 4.5L16 2.5"/>',
    // G186 · emojis de color que aún salían en el admin y paneles (👛 Billetera, 🅿️ Estaciona…): ahora con su ícono de línea
    billetera: '<rect x="3" y="6" width="18" height="14" rx="2"/><path d="M3 10h18M16 15h2M7 6V4.5A1.5 1.5 0 0 1 8.5 3H17"/>',
    estacionamiento: '<rect x="3" y="3" width="18" height="18" rx="4"/><path d="M9.5 17V7h3.5a3 3 0 0 1 0 6H9.5"/>',
    detener: '<circle cx="12" cy="12" r="9"/><rect x="9" y="9" width="6" height="6" rx="1"/>',
    mochila: '<path d="M6 9a6 6 0 0 1 12 0v10a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2z"/><path d="M9 4.5V4a3 3 0 0 1 6 0v.5M9 21v-5h6v5M9 11h6"/>',
    edificios: '<path d="M3 21h18M4 21V9h7v12M11 21V3h9v18M14 7h1M17 7h.5M14 11h1M17 11h.5M14 15h1M17 15h.5M6.5 13h2M6.5 17h2"/>',
    maletin: '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="M9 7V5a2 2 0 0 1 2-2h2a2 2 0 0 1 2 2v2M3 13h18"/>',
    rueda: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2"/><path d="M12 3v7M12 14v7M3 12h7M14 12h7"/>',
    sillin: '<path d="M4 7.5C4 6 6 5 10 5c5 0 10 1.5 10 3.5S17 11 13 11H8c-2.5 0-4-1.5-4-3.5z"/><path d="M12 11v10M9 21h6"/>',
    fabrica: '<path d="M3 21V10l5 3v-3l5 3v-3l5 3V4h3v17z"/><path d="M7 17h2M12 17h2"/>'
  };
  // emoji (sin variante) → [ícono, color]
  const M = {};
  const asignar = (lista, ic, color) => lista.split(' ').forEach((e) => { M[e] = [ic, color || '']; });
  asignar('⭐ 🌟', 'estrella', 'oro'); asignar('✅ ✔', 'ok', 'verde'); asignar('❌ ✖', 'no', 'rojo'); asignar('⛔ 🚫 🛑 📵', 'prohibido', 'rojo');
  asignar('🐞 🐛 🪲', 'bicho'); asignar('⚠', 'alerta', 'ambar'); asignar('💬 🗨 📨', 'chat'); asignar('🔔', 'campana'); asignar('🔕', 'campanaNo'); asignar('🧾', 'recibo');
  asignar('💳', 'tarjeta'); asignar('💈 ✂ 🪒', 'tijeras'); asignar('📅 📆 🗓', 'calendario'); asignar('👤 🧑 🙍', 'usuario'); asignar('👥 🧑‍🍳 👨‍🍳 👩‍🍳', 'usuarios');
  asignar('📲 📱', 'celular'); asignar('⏳ ⌛', 'arena'); asignar('📋', 'portapapeles'); asignar('📣 📢', 'megafono'); asignar('🏷 🎟 🎫', 'etiqueta');
  asignar('🔒 🔐', 'candado'); asignar('🔓', 'abierto'); asignar('📷 📸', 'camara'); asignar('🔄', 'refrescar'); asignar('🔁 ♻', 'repetir');
  asignar('🚲 🚴 🚵', 'bici'); asignar('🗑', 'basura'); asignar('💸 💵 💰 🪙', 'billete'); asignar('🎁', 'regalo'); asignar('✏ 📝 ✍ 🖊', 'lapiz');
  asignar('🤝', 'conexion'); asignar('🔑 🗝', 'llave'); asignar('🛒 🛍', 'carro'); asignar('💾', 'guardar'); asignar('🎨', 'paleta');
  asignar('🏪 🏢 🏬', 'tienda'); asignar('🔗', 'enlace'); asignar('🧹', 'escoba'); asignar('📤 ⬆', 'subir'); asignar('📥 ⬇', 'bajar');
  asignar('🎉 ✨ 🎊', 'chispa'); asignar('🔧 🛠 🔩', 'herramienta'); asignar('🔥', 'fuego'); asignar('🏦', 'banco'); asignar('📊', 'grafico');
  asignar('📈', 'tendencia'); asignar('📉', 'baja'); asignar('➕', 'mas'); asignar('🚀', 'cohete'); asignar('⚙', 'ajustes'); asignar('⚡', 'rayo');
  asignar('🕐 🕒 ⏰ ⏱ 🕑 🕓 🕔 🕕 🔜', 'reloj'); asignar('🎯', 'diana'); asignar('👁 👀', 'ojo'); asignar('💎', 'diamante'); asignar('📍', 'pin');
  asignar('🔳', 'qr'); asignar('⚖', 'balanza'); asignar('🏠 🏡', 'casa'); asignar('🚚', 'camion'); asignar('📦', 'caja'); asignar('🚪', 'puerta');
  asignar('💡', 'ampolleta'); asignar('🔎 🔍', 'lupa'); asignar('📜 📄 📃 📑', 'documento'); asignar('📒 📗 📚 📖 📓', 'libro'); asignar('❤ 💚 🤍 💙 💛 🧡 💜', 'corazon', 'rojo');
  asignar('🗺', 'mapa'); asignar('🧭', 'brujula'); asignar('🛡', 'escudo'); asignar('🏆 🥇', 'trofeo', 'oro'); asignar('🚩 🏁', 'bandera');
  asignar('🖼', 'imagen'); asignar('🩺', 'pulso'); asignar('🚗 🚙 🚕 🛻 🏍 🛵', 'auto'); asignar('♾', 'infinito'); asignar('📎', 'clip');
  asignar('☁', 'nube'); asignar('📧 ✉ 📩', 'correo'); asignar('🪪 📇', 'carnet'); asignar('🌙', 'luna'); asignar('☀', 'sol'); asignar('🌓', 'contraste');
  asignar('⏸', 'pausa'); asignar('▶ ⏯', 'play'); asignar('🌐 📡 🛰', 'mundo'); asignar('❓', 'ayuda'); asignar('🛟', 'salvavidas'); asignar('🗄 💻', 'servidor');
  asignar('🖥', 'pantalla'); asignar('👑', 'corona', 'oro'); asignar('🧮', 'calculadora'); asignar('🖨', 'impresora'); asignar('📞 ☎', 'telefono');
  asignar('↗', 'flecha'); asignar('👋 ✋ 🖐 🙌 🙏 👏', 'mano'); asignar('💪', 'musculo'); asignar('🟢', 'punto', 'verde'); asignar('🔴', 'punto', 'rojo');
  asignar('🟡 🟠', 'punto', 'ambar'); asignar('🔵', 'punto', 'azul'); asignar('⚪', 'punto', 'gris');
  asignar('🙂 😊 😀 😃 🥰 😌 😄 😁 😎 😉', 'cara'); asignar('🧩 🔲', 'apps'); asignar('🧠', 'cerebro');
  asignar('👍', 'pulgar'); asignar('👉 ➡', 'derecha'); asignar('👇', 'abajo'); asignar('👆', 'arriba'); asignar('🍰 🎂 🧁 🍩', 'torta');
  asignar('🍔 🍕 🌭 🥖 🍳 🍽 🥑 🍎 🍓', 'comida'); asignar('👗 👕 👚 👖', 'ropa'); asignar('💅 💄', 'belleza'); asignar('🐾', 'huella');
  asignar('🌱 🌿 🪴 🌵 🌸 🌷 🌴 🌻', 'planta', 'verde'); asignar('☕', 'taza'); asignar('💤 😴', 'sueno'); asignar('🗂 📁 📂', 'carpeta');
  asignar('🔌', 'enchufe'); asignar('📶', 'senal'); asignar('🔋', 'bateria', 'verde'); asignar('🪫', 'bateriaBaja', 'rojo'); asignar('🎬 🎥 📹', 'video');
  asignar('🤖', 'bot'); asignar('🙈', 'ojoNo'); asignar('🥈 🥉 🏅 🎖', 'medalla', 'oro'); asignar('😕 😞 😩 😐 😬 🙁 😢', 'triste'); asignar('🤔', 'ayuda');
  asignar('🎤 🎙', 'microfono'); asignar('⬜ ◻ ◽ ☐ ▫', 'casilla'); asignar('🎮', 'control'); asignar('🎧', 'audifonos'); asignar('🔢', 'numeros'); asignar('⚽ 🏀', 'pelota'); asignar('🎲', 'dado');
  // QA 1.1 · emojis que no tenían ícono (los avatares 🐱 🐶 🦁 🦊 y © quedan como están: son contenido)
  asignar('➖', 'menos'); asignar('💲', 'pesos'); asignar('🧪', 'matraz'); asignar('🔮', 'bola'); asignar('🔤', 'letras');
  asignar('📌', 'chincheta'); asignar('🔖', 'marcador'); asignar('🎣', 'anzuelo'); asignar('🪟', 'ventana'); asignar('🎞', 'pelicula');
  asignar('⬅ ◀', 'izquierda'); asignar('↩', 'volver'); asignar('⏭', 'siguiente'); asignar('🆕', 'chispa'); asignar('ℹ', 'info', 'azul');
  asignar('🚦', 'semaforo'); asignar('🚨', 'alerta', 'rojo'); asignar('👩 👨 🙋', 'usuario'); asignar('🚐', 'camion'); asignar('🌈', 'paleta');
  asignar('🦶', 'huella'); asignar('🧴', 'belleza'); asignar('😟 😠', 'triste'); asignar('⛓', 'enlace');
  // G186 · los que faltaban (salían a color): 👛 billetera, 🅿️ estacionamiento y otros de los paneles
  asignar('👛 👝', 'billetera'); asignar('🅿', 'estacionamiento'); asignar('⏹', 'detener'); asignar('🎒', 'mochila'); asignar('🏙', 'edificios'); asignar('🏭', 'fabrica');
  asignar('💼', 'maletin'); asignar('🛞', 'rueda'); asignar('🪑', 'sillin'); asignar('🧑‍🔧 👨‍🔧 👩‍🔧', 'herramienta'); asignar('🕵', 'ojo');
  asignar('🛸', 'cohete'); asignar('🆓', 'etiqueta'); asignar('🔠', 'letras'); asignar('🔀', 'repetir'); asignar('⚫', 'punto');
  asignar('🟥', 'punto', 'rojo'); asignar('🟩', 'punto', 'verde'); asignar('🟨 🟧', 'punto', 'ambar'); asignar('🟦', 'punto', 'azul');

  // G81 b · El ícono sigue al CONTEXTO: si la palabra que va justo después del emoji es una acción conocida,
  // manda la palabra (ej. "📣 Compartir" ya no sale con parlante, "⚙️ Imprimir" sale con impresora).
  const W = {};
  const palabra = (lista, ic) => lista.split(' ').forEach((w) => { W[w] = ic; });
  palabra('compartir compartido compartida comparte', 'compartir'); palabra('enviar enviado enviada envía', 'enviar');
  palabra('imprimir impresora', 'impresora'); palabra('editar', 'lapiz'); palabra('descargar exportar', 'bajar');
  palabra('actualizar', 'refrescar'); palabra('buscar', 'lupa'); palabra('copiar copiado', 'portapapeles');
  palabra('eliminar borrar', 'basura'); palabra('salir', 'puerta'); palabra('contraseña', 'llave');
  palabra('notificaciones', 'campana'); palabra('ajustes configuración', 'ajustes'); palabra('calendario agendar', 'calendario');
  const LETRA = /^\s*([\p{L}]+)/u, ESTADO = new Set(['ok', 'no', 'alerta', 'punto', 'prohibido', 'arena']);

  // Bloque al que pertenece un texto (para saber si el ícono va al inicio, en medio o solo).
  const BLOQUE = 'button, a, li, label, h1, h2, h3, h4, h5, h6, p, td, th, summary, dt, dd, legend, div, section, article, header, footer, nav';
  const FUERA = '.no-ico, [data-emoji], textarea, input, select, option, optgroup, title, code, pre, [contenteditable], .logo-mini, .logo, .avatar, .app-ico, .emoji, .chat, .mensajes, .burbuja, .msg, .lp-tel, svg, script, style, noscript';
  const EMO = /\p{Extended_Pictographic}(?:️|[\u{1F3FB}-\u{1F3FF}]|‍\p{Extended_Pictographic}️?)*️?/gu;
  const RX = /^(\s*)(\p{Extended_Pictographic}(?:️|‍\p{Extended_Pictographic}️?)*)️?(\s*)/u;
  const clave = (e) => e.replace(/[️\u{1F3FB}-\u{1F3FF}]/gu, '');
  const css = document.createElement('style');
  css.textContent = '.ic-e{display:inline-flex;align-items:center;justify-content:center;vertical-align:-.17em;margin-right:.4em;flex:none;line-height:1}' +
    '.ic-e.solo,.ic-e.en{margin-right:0}.ic-e svg{width:1.12em;height:1.12em;display:block;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}.ic-e.verde{color:#16a34a}.ic-e.rojo{color:#dc2626}' +
    '.ic-e.ambar{color:#d97706}.ic-e.oro{color:#f59e0b}.ic-e.azul{color:#2563eb}.ic-e.gris{color:#94a3b8}';
  document.head.appendChild(css);

  function svg(n) {
    return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + P[n] + '</svg>';
  }
  // Un grupo de botones que son solo un emoji (selector de íconos o avatares) es contenido: se deja igual.
  function esSelector(el) {
    const p = el.parentElement; if (!p) return false;
    if (p.dataset.esSel !== undefined) return p.dataset.esSel === '1';
    let n = 0; for (const h of p.children) if (/^\s*\p{Extended_Pictographic}[️‍\p{Extended_Pictographic}]*\s*$/u.test(h.textContent)) n++;
    p.dataset.esSel = n >= 6 ? '1' : '0';
    return n >= 6;
  }
  function primerTexto(el) {
    const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT, null);
    let t; while ((t = w.nextNode())) if (t.data.trim()) return t;
    return null;
  }
  // Cambia cada emoji conocido de un texto (al inicio, en medio o al final) por su ícono de línea.
  function convertirTexto(t) {
    const pe = t.parentElement;
    if (!pe || !t.data || pe.closest(FUERA)) return;
    EMO.lastIndex = 0; if (!EMO.test(t.data)) return;
    const bl = pe.closest(BLOQUE) || pe;
    const solo = !bl.textContent.replace(EMO, '').trim();
    if (solo) { const b = pe.closest('button, .btn'); if (b && esSelector(b)) return; }
    const inicio = primerTexto(bl) === t;
    const frag = document.createDocumentFragment();
    let ult = 0, cambio = false, m;
    EMO.lastIndex = 0;
    while ((m = EMO.exec(t.data))) {
      let d = M[clave(m[0])]; if (!d) continue;
      if (!ESTADO.has(d[0])) {
        const resto = t.data.slice(m.index + m[0].length), w = LETRA.exec(resto.trim() ? resto : bl.textContent.split(m[0]).slice(1).join(' ')), ic = w && W[w[1].toLowerCase()];
        if (ic && ic !== d[0]) d = [ic, ''];
      }
      const antes = t.data.slice(ult, m.index), alInicio = inicio && !antes.trim() && !cambio;
      if (antes && !alInicio) frag.appendChild(document.createTextNode(antes));
      const s = document.createElement('span');
      s.className = 'ic-e' + (d[1] ? ' ' + d[1] : '') + (solo ? ' solo' : alInicio ? '' : ' en');
      s.innerHTML = svg(d[0]);
      frag.appendChild(s);
      ult = m.index + m[0].length;
      if (alInicio) { const sp = /^\s*/.exec(t.data.slice(ult))[0].length; ult += sp; } // como antes: el margen reemplaza el espacio
      cambio = true;
    }
    if (!cambio) return;
    if (ult < t.data.length) frag.appendChild(document.createTextNode(t.data.slice(ult)));
    t.parentNode.replaceChild(frag, t);
  }
  let pendiente = new Set(), programado = false, obs = null;
  // G144 b · Contador (insignia con 1-2 cifras) = círculo perfecto: se marca .cfx-num (tema.css) en las 7 apps.
  const NUM = '.pill, .cfx-fila-dato, .badge, .cfx-badge';
  function contadores(raiz) {
    const L = raiz.matches(NUM) ? [raiz] : []; raiz.querySelectorAll(NUM).forEach((e) => L.push(e));
    L.forEach((e) => e.classList.toggle('cfx-num', /^\d{1,2}$/.test(e.textContent.trim())));
  }
  function procesar(raiz) {
    if (!raiz) return;
    if (raiz.nodeType === 3) return convertirTexto(raiz);
    if (raiz.nodeType === 1) contadores(raiz);
    if (raiz.nodeType !== 1 || raiz.closest(FUERA)) return;
    const w = document.createTreeWalker(raiz, NodeFilter.SHOW_TEXT, null), lista = [];
    let t; while ((t = w.nextNode())) { EMO.lastIndex = 0; if (EMO.test(t.data)) lista.push(t); }
    lista.forEach(convertirTexto);
  }
  function correr() {
    programado = false;
    const lista = Array.from(pendiente); pendiente = new Set();
    if (obs) obs.disconnect();
    lista.forEach((n) => { if (n.isConnected) procesar(n); });
    if (obs) obs.observe(document.body, { childList: true, subtree: true, characterData: true });
  }
  function anotar(n) {
    if (!n) return;
    const e = n.nodeType === 1 ? n : n.parentElement; if (!e) return;
    pendiente.add(e.closest(BLOQUE) || e); // el bloque entero: así sabe si el ícono va al inicio
    if (!programado) { programado = true; requestAnimationFrame(correr); }
  }
  // QA 1.1 · Catálogo en la página (<symbol id="ic-NOMBRE">) para <svg><use href="#ic-NOMBRE"/></svg> escrito en el código.
  function catalogo() {
    if (document.getElementById('cfx-iconos')) return true;
    const d = document.createElement('div');
    d.innerHTML = '<svg id="cfx-iconos" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" style="position:absolute;width:0;height:0;overflow:hidden">' +
      Object.keys(P).map((n) => '<symbol id="ic-' + n + '" viewBox="0 0 24 24">' + P[n] + '</symbol>').join('') + '</svg>';
    document.documentElement.appendChild(d.firstChild); // fuera del <body>: aunque la app reemplace el <body>, el catálogo sigue
    return true;
  }
  const ic = (n, clase) => (catalogo(), P[n] ? '<span class="ic-e' + (clase ? ' ' + clase : '') + '"><svg aria-hidden="true"><use href="#ic-' + n + '"/></svg></span>' : '');
  function iniciar() {
    procesar(document.body);
    obs = new MutationObserver((ms) => ms.forEach((m) => { if (m.type === 'characterData') anotar(m.target); else m.addedNodes.forEach(anotar); }));
    obs.observe(document.body, { childList: true, subtree: true, characterData: true });
  }
  // QA 1.7 · Texto que llega como DATO con emojis (estados, medios de pago, tipos): HTML escapado con cada emoji ya como ícono escrito
  // (mismo nombre/color de M, palabra de W y lugar: al inicio se come el espacio, en medio "en", solo "solo"). Lo que no está en M queda igual.
  const escH = (x) => x.replace(/[&<>"']/g, (c) => '&#' + c.charCodeAt(0) + ';');
  function txt(s) {
    s = String(s == null ? '' : s);
    const solo = !s.replace(EMO, '').trim();
    let out = '', ult = 0, prim = true, m;
    EMO.lastIndex = 0;
    while ((m = EMO.exec(s))) {
      let d = M[clave(m[0])]; if (!d) continue;
      if (!ESTADO.has(d[0])) { const w = LETRA.exec(s.slice(m.index + m[0].length)), o = w && W[w[1].toLowerCase()]; if (o && o !== d[0]) d = [o, '']; }
      const antes = s.slice(ult, m.index), alInicio = prim && !antes.trim();
      if (antes && !alInicio) out += escH(antes);
      out += ic(d[0], [d[1], solo ? 'solo' : alInicio ? '' : 'en'].filter(Boolean).join(' '));
      ult = m.index + m[0].length; prim = false;
      if (alInicio) ult += /^\s*/.exec(s.slice(ult))[0].length;
    }
    return out + escH(s.slice(ult));
  }
  // Para el núcleo: svg('usuario') dibuja un ícono por nombre; deEmoji('👤') da el nombre del ícono de ese emoji (o null).
  const deEmoji = (e) => { const m = RX.exec(String(e || '')); const d = m && M[m[2].replace(/️/g, '')]; return d ? d[0] : null; };
  window.CodeFixIconos = { procesar, iconos: Object.keys(P), svg: (n) => (P[n] ? svg(n) : ''), ic, deEmoji, txt };
  catalogo(); // ya, sin esperar el <body>: los íconos escritos en el código se ven apenas se dibujan
  if (document.body) iniciar(); else document.addEventListener('DOMContentLoaded', iniciar);
})();
