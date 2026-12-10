-- =====================================================================
--  Barbería · CodeFix — Servidor (Supabase)
--  Pega este archivo (o instalar-corto.sql) en Supabase → SQL Editor → Run.
--  Se puede volver a ejecutar sin perder datos.
--  Todas las reglas están aquí: la app solo llama a estas funciones.
-- =====================================================================

create schema if not exists extensions;
create extension if not exists btree_gist with schema extensions;

-- ---------------------------------------------------------------------
-- Constantes
-- ---------------------------------------------------------------------
create or replace function public.admin_email() returns text
language sql immutable as $$ select 'juanjosuecastilloloyola@gmail.com'::text $$;

create or replace function public.tz() returns text
language sql immutable as $$ select 'America/Santiago'::text $$;

create or replace function public.db_version() returns text
language sql immutable as $$ select '3.45'::text $$;

-- Lo nuevo de esta versión (llega en el push a todos al actualizar).
create or replace function public.notas_version() returns text
language sql immutable as $$ select '🎁 Premios/novedades · ⚙️ Funcionamiento · ✏️ Mejoras'::text $$;

-- Planes Free / Premium (v1.4): el admin los edita desde su panel. Estos son los valores de partida.
create table if not exists public.planes (
  grupo    text not null check (grupo in ('barberia', 'cliente')),
  clave    text not null,
  free     int not null default 0,
  premium  int not null default 0,
  primary key (grupo, clave)
);
alter table public.planes enable row level security;
insert into public.planes (grupo, clave, free, premium) values
  ('barberia', 'barberos', 3, 10),      -- contando al dueño
  ('barberia', 'clientes', 40, 500),
  ('barberia', 'servicios', 8, 100),
  ('barberia', 'ofertas', 1, 50),
  ('barberia', 'precio', 0, 4900),      -- precio mensual de Premium
  ('barberia', 'prueba_dias', 0, 7),    -- días de prueba gratis (0 = sin prueba)
  ('cliente', 'activas', 1, 3),         -- horas activas a la vez
  ('cliente', 'dias', 14, 45),          -- días hacia adelante para reservar
  ('cliente', 'mensajes', 3, 0),        -- mensajes seguidos sin respuesta (0 = sin límite)
  ('cliente', 'precio', 0, 4900),
  ('cliente', 'prueba_dias', 0, 7)
on conflict (grupo, clave) do nothing;

-- v2.0: opciones sí/no de cada plan (1 = incluido, 0 = no). Parten igual que antes: todo esto es Premium.
insert into public.planes (grupo, clave, free, premium) values
  ('barberia', 'estadisticas', 0, 1),
  ('barberia', 'recordatorios', 0, 1),
  ('barberia', 'caja_reportes', 0, 1),
  ('barberia', 'colores', 0, 1),
  ('barberia', 'ofertas_vip', 0, 1),
  ('barberia', 'sellos', 0, 1),
  ('barberia', 'horario_barbero', 0, 1),
  ('barberia', 'vista_todos', 0, 1),
  ('cliente', 'lista_espera', 0, 1),
  ('cliente', 'favorito', 0, 1),
  ('cliente', 'recordatorios', 0, 1),
  ('cliente', 'ofertas_vip', 0, 1),
  ('cliente', 'colores', 0, 1)
on conflict (grupo, clave) do nothing;

-- v2.1: más opciones sí/no (antes fijas como Premium) y las nuevas ventajas.
insert into public.planes (grupo, clave, free, premium) values
  ('barberia', 'fotos_servicios', 0, 1),
  ('barberia', 'servicios_barbero', 0, 1),
  ('barberia', 'editar_barberos', 0, 1),
  ('barberia', 'comisiones', 0, 1),
  ('barberia', 'resumen_mes', 0, 1),
  ('barberia', 'recuperar', 0, 1),
  ('barberia', 'recordar_wsp', 0, 1),
  ('barberia', 'cumpleanos', 0, 1),
  ('cliente', 'prioridad', 0, 1)
on conflict (grupo, clave) do nothing;

-- Claves de los planes que son opciones sí/no (0 o 1).
create or replace function public.planes_sino() returns text[]
language sql immutable as $$
  select array['estadisticas', 'recordatorios', 'caja_reportes', 'colores', 'ofertas_vip', 'sellos', 'horario_barbero', 'vista_todos',
    'lista_espera', 'favorito', 'fotos_servicios', 'servicios_barbero', 'editar_barberos', 'comisiones', 'resumen_mes', 'recuperar',
    'recordar_wsp', 'cumpleanos', 'prioridad']
$$;

-- v2.0: nombre, descripción, beneficios y duración de cada plan (los edita el admin).
create table if not exists public.planes_info (
  grupo          text not null check (grupo in ('barberia', 'cliente')),
  nivel          text not null check (nivel in ('free', 'premium')),
  nombre         text not null default '',
  descripcion    text not null default '',
  beneficios     jsonb not null default '[]'::jsonb,
  duracion_dias  int not null default 30 check (duracion_dias between 1 and 3650),
  primary key (grupo, nivel)
);
alter table public.planes_info enable row level security;
insert into public.planes_info (grupo, nivel, nombre, descripcion) values
  ('barberia', 'free', 'Free', 'Lo básico para recibir reservas con abono.'),
  ('barberia', 'premium', 'Premium', 'Todo para hacer crecer tu barbería.'),
  ('cliente', 'free', 'Free', 'Reserva tu hora y sigue tus reservas.'),
  ('cliente', 'premium', 'Premium', 'Para clientes que no quieren esperar.')
on conflict (grupo, nivel) do nothing;

create or replace function public.plan_valor(p_grupo text, p_clave text, p_premium boolean) returns int
language sql stable security definer set search_path = '' as $$
  select case when p_premium then premium else free end from public.planes where grupo = p_grupo and clave = p_clave
$$;

-- ¿El plan incluye esta opción sí/no?
create or replace function public.tiene(p_grupo text, p_clave text, p_premium boolean) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(public.plan_valor(p_grupo, p_clave, p_premium), 0) > 0
$$;

-- G39 🧩 (2.79): una barbería Free puede comprar sueltas algunas opciones del Premium (módulos: ⏰ recordatorios, 🎟️ sellos,
-- 📣 campañas = clientes que no vuelven + cumpleaños). Premium las sigue teniendo incluidas. Con la venta de módulos apagada
-- (Centro de Mando → Apps → 🧩) todo sigue como antes: solo Premium.
-- G53 (2.82): módulos NUEVOS. NO vienen en Premium (Premium paga -20 %). Venta apagada = gratis para todos (como el núcleo).
create or replace function public.bar_nuevos() returns text[]
language sql immutable as $$ select array['espera', 'resenas', 'antifalta', 'portafolio', 'giftcards', 'membresia', 'productos', 'agenda_redes', 'promos', 'estudio', 'suscripciones', 'otro_negocio'] $$;  -- G188: + 🔀 otro_negocio  -- G96 b: + 📣 promos · G112 d: + 🎬 estudio
create or replace function public.bar_modulo_clave(p_clave text) returns text
language sql immutable as $$
  select case when p_clave in ('recordatorios', 'recordar_wsp') then 'recordatorios' when p_clave = 'sellos' then 'sellos'
              when p_clave in ('recuperar', 'cumpleanos') then 'campanas'
              when p_clave = any(public.bar_nuevos()) then p_clave end
$$;
create or replace function public.bar_modulo(p_modulo text, bid uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare o uuid;
begin
  if p_modulo is null or bid is null or to_regprocedure('public.cfx_venta_activa(text)') is null then return false; end if;
  select owner_id into o from public.barberias where id = bid;
  if o is not null and p_modulo = any(public.bar_nuevos()) then return public.cfx_modulo_de(p_modulo, o); end if;
  return o is not null and public.cfx_venta_activa(p_modulo) and public.cfx_modulo_de(p_modulo, o);
end $$;
-- Para la app (dueño, barbero y cliente): {"espera": true, ...} de los módulos nuevos que puede usar la barbería.
create or replace function public.bar_sueltos(bid uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(k, public.bar_modulo(k, bid)), '{}') from unnest(public.bar_nuevos()) k
$$;
create or replace function public.bar_tiene(p_clave text, bid uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  return public.tiene('barberia', p_clave, public.barberia_premium(bid)) or public.bar_modulo(public.bar_modulo_clave(p_clave), bid);
end $$;
-- Para la app: {"recordatorios": false, ...} de los módulos que se venden (null si la venta está apagada).
create or replace function public.bar_modulos(bid uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if bid is null or to_regprocedure('public.cfx_venta_on()') is null or not public.cfx_venta_on() then return null; end if;
  return (select jsonb_object_agg(k, public.bar_modulo(k, bid)) from unnest(public.cfx_modulos_app()) k where public.cfx_venta_activa(k));
end $$;
revoke all on function public.bar_sueltos(uuid) from public, anon, authenticated;
revoke all on function public.bar_modulo_clave(text), public.bar_modulo(text, uuid), public.bar_tiene(text, uuid), public.bar_modulos(uuid) from public, anon, authenticated;

-- Duración (días) de un mes de Premium.
create or replace function public.duracion_plan(p_grupo text) returns int
language sql stable security definer set search_path = '' as $$
  select coalesce((select duracion_dias from public.planes_info where grupo = p_grupo and nivel = 'premium'), 30)
$$;

-- Límites Free / Premium (se leen de la tabla de planes).
create or replace function public.limite(p_que text, p_premium boolean) returns int
language sql stable security definer set search_path = '' as $$
  select public.plan_valor(case when p_que in ('activas', 'dias', 'mensajes') then 'cliente' else 'barberia' end, p_que, p_premium)
$$;

-- ---------------------------------------------------------------------
-- Perfiles y barberías
-- Roles: admin (Josué) · owner (dueño de una barbería) · barber · client
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id              uuid primary key references auth.users (id) on delete cascade,
  email           text not null,
  nombre          text not null default '',
  role            text not null default 'client' check (role in ('admin', 'owner', 'barber', 'client')),
  barberia_id     uuid,
  plan            text not null default 'free' check (plan in ('free', 'premium')),
  premium_until   timestamptz,
  trial_used      boolean not null default false,
  suspended       boolean not null default false,
  telefono        text,
  avatar          text not null default '🙂',
  foto            text,
  color           text,
  cumple          date,
  descripcion     text,
  horario         jsonb,
  activo          boolean not null default true,
  agenda_abierta  boolean not null default true,
  saldo           int not null default 0 check (saldo >= 0),
  bloqueado       boolean not null default false,
  notas           text,
  favorito        uuid,
  clave_temporal  boolean not null default false,
  tour_visto      boolean not null default false,
  aviso_vence_at  timestamptz,
  failed_redeems  int not null default 0,
  last_failed_at  timestamptz,
  created_by      uuid,
  last_seen       timestamptz,
  created_at      timestamptz not null default now()
);
create index if not exists profiles_barberia_idx on public.profiles (barberia_id, role);
-- v2.0: tiempos de cada barbero (los ajusta él mismo en su perfil): descanso entre citas, cada cuánto parten sus horas
-- y cuánto le dura cada servicio ({ "<id del servicio>": minutos }; si no lo pone, usa la duración del servicio).
alter table public.profiles add column if not exists descanso_min int not null default 0;
alter table public.profiles add column if not exists paso_min int not null default 15;
alter table public.profiles add column if not exists duraciones jsonb not null default '{}'::jsonb;
alter table public.profiles drop constraint if exists profiles_descanso_check;
alter table public.profiles add constraint profiles_descanso_check check (descanso_min between 0 and 180);
alter table public.profiles drop constraint if exists profiles_paso_check;
alter table public.profiles add constraint profiles_paso_check check (paso_min in (5, 10, 15, 20, 30, 45, 60, 75, 90, 120));
alter table public.profiles enable row level security;

create table if not exists public.barberias (
  id                   uuid primary key default gen_random_uuid(),
  codigo               text not null unique,
  nombre               text not null default 'Mi barbería',
  owner_id             uuid unique references public.profiles (id) on delete cascade,
  logo                 text,
  color                text,
  portada              text,
  direccion            text,
  whatsapp             text,
  abono                int not null default 4000 check (abono between 0 and 100000),
  link_pago            text,
  datos_transferencia  text,
  bienvenida           text,
  horario              jsonb not null default '[
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"15:00"},
    {"e":"x","i":"10:00","f":"15:00"}]'::jsonb,
  comision             int not null default 50 check (comision between 0 and 100),
  sellos_meta          int not null default 10 check (sellos_meta between 3 and 30),
  created_at           timestamptz not null default now()
);
alter table public.barberias enable row level security;
-- v1.1: el dueño decide si sus barberos pueden crear clientes.
alter table public.barberias add column if not exists barberos_crean_clientes boolean not null default true;
-- v1.4: dos links de pago para el abono (monto + link). El activo define el abono y el link que ven los clientes.
alter table public.barberias add column if not exists pago1_monto int;
alter table public.barberias add column if not exists pago1_link text;
alter table public.barberias add column if not exists pago2_monto int;
alter table public.barberias add column if not exists pago2_link text;
alter table public.barberias add column if not exists pago_activo smallint not null default 1;
alter table public.barberias alter column pago1_monto set default 4000;
update public.barberias set pago1_monto = abono, pago1_link = coalesce(pago1_link, link_pago) where pago1_monto is null;
-- v2.0: un texto por link (ej. "Abono normal", "Abono fin de semana").
alter table public.barberias add column if not exists pago1_texto text;
alter table public.barberias add column if not exists pago2_texto text;
-- v2.0: horario de partida para barberías nuevas: lunes a sábado abierto, domingo cerrado.
alter table public.barberias alter column horario set default '[
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"20:00","ci":"14:00","cf":"15:00"},
    {"e":"a","i":"10:00","f":"15:00"},
    {"e":"x","i":"10:00","f":"15:00"}]'::jsonb;
-- v2.0: "Días a consultar" ya no existe: cada día está abierto o cerrado (los "a consultar" pasan a abiertos).
update public.barberias set horario = (select jsonb_agg(case when d ->> 'e' = 'c' then jsonb_set(d, '{e}', '"a"') else d end order by n)
                                       from jsonb_array_elements(horario) with ordinality x(d, n))
where horario::text like '%"e": "c"%';
update public.profiles set horario = (select jsonb_agg(case when d ->> 'e' = 'c' then jsonb_set(d, '{e}', '"a"') else d end order by n)
                                      from jsonb_array_elements(horario) with ordinality x(d, n))
where horario is not null and horario::text like '%"e": "c"%';

do $$ begin
  alter table public.profiles add constraint profiles_barberia_fk
    foreign key (barberia_id) references public.barberias (id) on delete cascade;
exception when duplicate_object then null; end $$;
do $$ begin
  alter table public.profiles add constraint profiles_favorito_fk
    foreign key (favorito) references public.profiles (id) on delete set null;
exception when duplicate_object then null; end $$;

-- Invitaciones: el servidor las prepara antes de crear la cuenta (registro cerrado).
create table if not exists public.user_invites (
  email        text primary key,
  nombre       text not null default '',
  role         text not null check (role in ('owner', 'barber', 'client')),
  barberia_id  uuid references public.barberias (id) on delete cascade,
  telefono     text,
  extra        jsonb not null default '{}'::jsonb,
  created_by   uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now()
);
alter table public.user_invites enable row level security;

-- v2.1: socios de CodeFix (ven y gestionan como el admin, pero no crean ni borran) y registro abierto de barberías.
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check check (role in ('admin', 'socio', 'owner', 'barber', 'client'));
alter table public.user_invites drop constraint if exists user_invites_role_check;
alter table public.user_invites add constraint user_invites_role_check check (role in ('socio', 'owner', 'barber', 'client'));
alter table public.profiles add column if not exists permisos jsonb;           -- socio: qué puede hacer (pagos, premium, cuentas, ajustes, avisos)
alter table public.profiles add column if not exists ref_codigo text;          -- socio: su código para el link de registro de barberías
create unique index if not exists profiles_ref_idx on public.profiles (ref_codigo) where ref_codigo is not null;
alter table public.profiles add column if not exists cumple_avisado int;       -- año en que se le envió el regalo de cumpleaños
-- v2.2: los socios también crean barberías y eliminan (todo queda en el registro de cambios). Los que ya existían parten con ambos permisos.
update public.profiles set permisos = coalesce(permisos, '{}'::jsonb) || '{"crear": true, "eliminar": true}'::jsonb
where role = 'socio' and not (coalesce(permisos, '{}'::jsonb) ? 'eliminar');
-- Quién trajo a cada barbería (otra barbería o un socio) y si ya se pagó el premio del referido.
alter table public.barberias add column if not exists referida_por uuid references public.barberias (id) on delete set null;
alter table public.barberias add column if not exists socio_id uuid references public.profiles (id) on delete set null;
alter table public.barberias add column if not exists registro_solo boolean not null default false;
alter table public.barberias add column if not exists referido_pagado boolean not null default false;
-- Abono para clientes Premium (null = el mismo; 0 = sin abono), regalo de cumpleaños, mensaje para los que no vuelven y último resumen enviado.
alter table public.barberias add column if not exists abono_premium int;
alter table public.barberias drop constraint if exists barberias_abono_premium_check;
alter table public.barberias add constraint barberias_abono_premium_check check (abono_premium is null or abono_premium between 0 and 100000);
alter table public.barberias add column if not exists regalo_cumple text;
alter table public.barberias add column if not exists mensaje_volver text;
alter table public.barberias add column if not exists google_resenas text;  -- G53 ⭐ link para dejar reseña en Google (https://)
alter table public.barberias add column if not exists resumen_enviado text;
-- 🌿 Rubro: la misma app sirve a barberías y spas (textos, servicios y productos de fábrica). Se elige al crear y no cambia.
alter table public.barberias add column if not exists rubro text not null default 'barberia';
do $$ begin
  alter table public.barberias add constraint barberias_rubro_ck check (rubro in ('barberia', 'spa'));
exception when duplicate_object then null; end $$;
create or replace function public.barberias_rubro_fijo_tg() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.rubro is distinct from old.rubro then raise exception 'El rubro del negocio no se puede cambiar una vez creado'; end if;
  return new;
end $$;
drop trigger if exists barberias_rubro_fijo on public.barberias;
create trigger barberias_rubro_fijo before update of rubro on public.barberias for each row execute function public.barberias_rubro_fijo_tg();
-- 'barberia' | 'spa' (cualquier otra cosa → 'barberia').
create or replace function public.rubro_valido(p text) returns text
language sql immutable set search_path = '' as $$ select case when lower(trim(coalesce(p, ''))) = 'spa' then 'spa' else 'barberia' end $$;
-- 🏪 Un dueño puede tener varios negocios (máx. uno por rubro: barbería y spa) con el mismo correo. Su perfil apunta al
-- negocio ACTIVO (barberia_id), pero es equipo de todos los suyos: atiende y recibe reservas en cada uno.
create or replace function public.del_equipo(p public.profiles, b uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p.role in ('owner', 'barber') and (p.barberia_id = b
    or (p.role = 'owner' and exists (select 1 from public.barberias x where x.id = b and x.owner_id = p.id)))
$$;

create or replace function public.nuevo_codigo() returns text
language plpgsql volatile set search_path = '' as $$
declare c text; abc text := 'abcdefghjkmnpqrstuvwxyz23456789';
begin
  loop
    c := '';
    for i in 1..6 loop c := c || substr(abc, 1 + floor(random() * length(abc))::int, 1); end loop;
    exit when not exists (select 1 from public.barberias where codigo = c);
  end loop;
  return c;
end $$;

-- Teléfono normalizado (últimos 9 dígitos) para reconocer a un cliente aunque no tenga cuenta.
create or replace function public.tel_norm(t text) returns text
language sql immutable as $$ select right(regexp_replace(coalesce(t, ''), '\D', '', 'g'), 9) $$;

-- v2.1: código de socio para su link de registro de barberías ("s-" + 5 letras).
create or replace function public.nuevo_ref() returns text
language plpgsql volatile set search_path = '' as $$
declare c text; abc text := 'abcdefghjkmnpqrstuvwxyz23456789';
begin
  loop
    c := 's-';
    for i in 1..5 loop c := c || substr(abc, 1 + floor(random() * length(abc))::int, 1); end loop;
    exit when not exists (select 1 from public.profiles where ref_codigo = c);
  end loop;
  return c;
end $$;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  inv public.user_invites;
  es_admin boolean := lower(new.email) = public.admin_email();
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  b uuid;
  bb public.barberias;
  rol text;
  bid uuid;
  v_tel text;
  v_bnom text;
  v_nom text;
  solo boolean := false;
  ref text;
  rb public.barberias;
  rs public.profiles;
  dias int;
  v_rubro text;
begin
  select * into inv from public.user_invites
  where email = lower(new.email) and created_at > now() - interval '1 hour';
  if es_admin then
    insert into public.profiles (id, email, nombre, role) values (new.id, lower(new.email), 'Administrador', 'admin')
    on conflict (id) do nothing;
    return new;
  end if;
  if inv.email is not null then
    rol := inv.role; bid := inv.barberia_id; v_tel := inv.telefono;
    v_nom := left(coalesce(inv.nombre, ''), 80);
    v_bnom := left(coalesce(nullif(inv.extra ->> 'barberia', ''), inv.nombre), 80);
    insert into public.profiles (id, email, nombre, role, barberia_id, telefono, created_by)
    values (new.id, lower(new.email), v_nom, rol, bid, v_tel, inv.created_by)
    on conflict (id) do nothing;
    if rol = 'socio' then
      update public.profiles set ref_codigo = public.nuevo_ref(),
        permisos = '{"pagos": true, "premium": true, "cuentas": true, "ajustes": true, "avisos": true, "crear": true, "eliminar": true}'::jsonb where id = new.id;
    end if;
  elsif meta ->> 'rol' = 'barberia' then
    -- v2.1: cualquiera crea su barbería desde el link o QR de registro (de CodeFix, de un socio o de otra barbería).
    if public.regla('registro_barberias') <= 0 then raise exception 'El registro de barberías está cerrado por ahora. Escríbele a CodeFix.'; end if;
    if (select count(*) from public.barberias where registro_solo and created_at > now() - interval '1 hour') >= 30 then
      raise exception 'Hay muchos registros en este momento. Intenta en unos minutos 🙏';
    end if;
    v_bnom := left(trim(coalesce(meta ->> 'barberia', '')), 80);
    v_nom := left(trim(coalesce(meta ->> 'nombre', '')), 80);
    if length(v_bnom) < 2 or length(v_nom) < 2 or length(public.tel_norm(meta ->> 'telefono')) < 8 then
      raise exception 'Escribe el nombre de la barbería, tu nombre y tu WhatsApp';
    end if;
    rol := 'owner'; solo := true; v_tel := nullif(regexp_replace(meta ->> 'telefono', '[^0-9+]', '', 'g'), '');
    insert into public.profiles (id, email, nombre, role, telefono)
    values (new.id, lower(new.email), v_nom, 'owner', v_tel)
    on conflict (id) do nothing;
  elsif meta ->> 'rol' = 'cliente' and coalesce(meta ->> 'barberia', '') <> '' then
    -- v2.0: el cliente se crea su cuenta desde el link o QR de su barbería (solo así; lo demás sigue cerrado).
    select * into bb from public.barberias where codigo = lower(trim(meta ->> 'barberia'));
    if bb.id is null or exists (select 1 from public.profiles o where o.id = bb.owner_id and o.suspended) then
      raise exception 'Esta barbería no está recibiendo clientes nuevos';
    end if;
    if (select count(*) from public.profiles where barberia_id = bb.id and role = 'client')
       >= public.limite('clientes', public.barberia_premium(bb.id)) then
      raise exception 'Esta barbería llegó a su máximo de clientes con cuenta. Puedes reservar sin cuenta.';
    end if;
    if coalesce(trim(meta ->> 'nombre'), '') = '' or length(public.tel_norm(meta ->> 'telefono')) < 8 then
      raise exception 'Escribe tu nombre y tu WhatsApp';
    end if;
    rol := 'client'; bid := bb.id; v_tel := nullif(regexp_replace(meta ->> 'telefono', '[^0-9+]', '', 'g'), '');
    insert into public.profiles (id, email, nombre, role, barberia_id, telefono)
    values (new.id, lower(new.email), left(trim(meta ->> 'nombre'), 80), 'client', bid, v_tel)
    on conflict (id) do nothing;
    perform public.avisar(new.id, bb.owner_id, 'aviso', '👤 Nuevo cliente con cuenta',
      left(trim(meta ->> 'nombre'), 80) || ' se registró desde tu link.', 'clientes');
  else
    raise exception 'El registro está cerrado. Entra con el link o QR de tu barbería.';
  end if;
  if rol = 'owner' then
    dias := 0;  -- G95: todas parten FREE; la prueba Premium es con el botón 🎁 (núcleo cfx_pro_probar, una vez por correo). Antes: public.regla('dias_regalo')
    -- 🌿 Rubro: desde el registro (meta.rubro) o la invitación del admin/socio (extra.rubro).
    v_rubro := public.rubro_valido(coalesce(meta ->> 'rubro', inv.extra ->> 'rubro'));
    insert into public.barberias (codigo, nombre, owner_id, whatsapp, registro_solo, rubro)
    values (public.nuevo_codigo(), v_bnom, new.id, v_tel, solo, v_rubro)
    returning id into b;
    -- v2.0: la barbería partía con días de Premium de regalo (G95: ya no; dias = 0).
    update public.profiles set barberia_id = b,
      plan = case when dias > 0 then 'premium' else plan end,
      premium_until = case when dias > 0 then now() + make_interval(days => dias) else premium_until end
    where id = new.id;
    -- v2.2: la barbería que crea un socio desde el panel queda a su nombre.
    if inv.created_by is not null and exists (select 1 from public.profiles where id = inv.created_by and role = 'socio') then
      update public.barberias set socio_id = inv.created_by where id = b;
    end if;
    if dias > 0 then
      insert into public.licenses (key, tipo, para_nombre, meses, dias, precio, origen, redeemed_by, redeemed_at, inicio, termino, nota)
      values (public.nueva_key(), 'barberia', v_bnom, 1, dias, 0, 'regalo',
              new.id, now(), now(), now() + make_interval(days => dias), 'Regalo de bienvenida');
    end if;
    -- v2.1: ¿quién la trajo? (código de otra barbería o de un socio, en el link de registro).
    if solo then
      ref := lower(trim(coalesce(meta ->> 'ref', '')));
      if ref like 's-%' then
        select * into rs from public.profiles where ref_codigo = ref and role = 'socio' and not suspended;
        if rs.id is not null then update public.barberias set socio_id = rs.id where id = b; end if;
      elsif ref <> '' then
        select * into rb from public.barberias where codigo = ref and id <> b;
        if rb.id is not null then
          update public.barberias set referida_por = rb.id, socio_id = rb.socio_id where id = b;
          perform public.avisar(null, rb.owner_id, 'aviso', '🤝 ' || v_bnom || ' se registró con tu link',
            'Cuando pague su primer mes de Premium, ganas ' || public.regla('dias_referido') || ' días de Premium gratis.', 'invitar');
        end if;
      end if;
      perform public.avisar_gestores(null, null, '💈 Barbería nueva: ' || v_bnom,
        v_nom || ' · ' || coalesce(v_tel, '') || ' se registró sola' ||
        coalesce(' · invitada por ' || rb.nombre, '') || coalesce(' · socio ' || public.nombre_de(rs), '') || '.', 'barberias');
    end if;
  end if;
  -- v2.0: si ya había reservado sin cuenta con este WhatsApp, sus horas y calificaciones pasan a su cuenta.
  if rol = 'client' and length(public.tel_norm(v_tel)) >= 8 then
    update public.reservas set cliente_id = new.id
    where barberia_id = bid and cliente_id is null and cliente_tel = public.tel_norm(v_tel);
    update public.calificaciones set cliente_id = new.id
    where barberia_id = bid and cliente_id is null and cliente_tel = public.tel_norm(v_tel);
    update public.lista_negra set cliente_id = new.id
    where barberia_id = bid and cliente_id is null and tel = public.tel_norm(v_tel);
  end if;
  delete from public.user_invites where email = lower(new.email);
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users for each row execute function public.handle_new_user();

-- Si la cuenta de Josué ya existía antes de instalar.
insert into public.profiles (id, email, nombre, role)
select u.id, lower(u.email), 'Administrador', 'admin' from auth.users u
where lower(u.email) = public.admin_email()
on conflict (id) do nothing;

-- ---------------------------------------------------------------------
-- Quién es quién
-- ---------------------------------------------------------------------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p join auth.users u on u.id = p.id
    where p.id = auth.uid() and p.role = 'admin' and lower(u.email) = public.admin_email()
  )
$$;

-- v2.1: socio de CodeFix activo. Gestor = el admin o un socio con ese permiso (ver, aprobar, ajustar; nunca crear ni borrar).
create or replace function public.is_socio() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'socio' and not p.suspended)
$$;

create or replace function public.es_gestor(p_permiso text default null) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.is_admin() or exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'socio' and not p.suspended
    and (p_permiso is null or coalesce((p.permisos ->> p_permiso)::boolean, false)))
$$;

create or replace function public.admin_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.profiles where role = 'admin' and email = public.admin_email() limit 1
$$;

create or replace function public.is_premium(uid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p where p.id = uid and not p.suspended
    and (p.role = 'admin' or (p.plan = 'premium' and (p.premium_until is null or p.premium_until > now()))))
$$;

-- La barbería es Premium si su dueño lo es.
create or replace function public.barberia_premium(bid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select public.is_premium(b.owner_id) from public.barberias b where b.id = bid), false)
$$;

create or replace function public.yo() returns public.profiles
language sql stable security definer set search_path = '' as $$
  select * from public.profiles where id = auth.uid()
$$;

-- Perfil del usuario actual; error si no hay sesión o está suspendido.
create or replace function public.yo_activo() returns public.profiles
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null then raise exception 'Inicia sesión primero'; end if;
  if me.suspended then raise exception 'Tu cuenta está suspendida'; end if;
  if me.role <> 'admin' and me.barberia_id is not null and exists (
       select 1 from public.barberias b join public.profiles o on o.id = b.owner_id
       where b.id = me.barberia_id and o.suspended) then
    raise exception 'Esta barbería está suspendida. Contacta a CodeFix.';
  end if;
  return me;
end $$;

create or replace function public.es_staff(p public.profiles) returns boolean
language sql immutable as $$ select p.role in ('owner', 'barber') $$;

create or replace function public.rango(p_role text) returns int
language sql immutable as $$
  select case p_role when 'admin' then 4 when 'socio' then 4 when 'owner' then 3 when 'barber' then 2 else 1 end
$$;

-- Nombre visible.
create or replace function public.nombre_de(p public.profiles) returns text
language sql immutable as $$
  select case when p.role = 'admin' then 'CodeFix (soporte)'
              when p.role = 'socio' then coalesce(nullif(p.nombre, ''), split_part(p.email, '@', 1)) || ' · CodeFix'
              else coalesce(nullif(p.nombre, ''), split_part(p.email, '@', 1)) end
$$;

create or replace function public.mi_cuenta() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; b public.barberias; o public.profiles;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null then return null; end if;
  update public.profiles set last_seen = now() where id = me.id and (last_seen is null or last_seen < now() - interval '5 minutes');
  -- G188 🔀 sin el módulo otro_negocio, el dueño vuelve a su primer negocio (el otro queda guardado, sin borrar nada).
  if me.role = 'owner' and not public.bar_negocio_ok(me.barberia_id) then
    update public.profiles set barberia_id = (select id from public.barberias where owner_id = me.id order by created_at limit 1) where id = me.id
    returning * into me;
  end if;
  select * into b from public.barberias where id = me.barberia_id;
  select * into o from public.profiles where id = b.owner_id;
  return jsonb_build_object(
    -- 🏪 negocios del dueño con el mismo correo (barbería y spa); el activo es barberia_id.
    'negocios', case when me.role = 'owner' then (select jsonb_agg(jsonb_build_object('id', x.id, 'nombre', x.nombre, 'rubro', x.rubro, 'codigo', x.codigo, 'logo', x.logo, 'activo', x.id = me.barberia_id, 'bloqueado', not public.bar_negocio_ok(x.id)) order by x.created_at)
      from public.barberias x where x.owner_id = me.id) end,
    'id', me.id, 'email', me.email, 'nombre', me.nombre, 'role', me.role, 'plan', me.plan,
    'premium_until', me.premium_until, 'is_premium', public.is_premium(me.id), 'trial_used', me.trial_used,
    'prueba_pro', public.cfx_pro_prueba(public.cfx_yo()),  -- G95
    'suspended', me.suspended or coalesce(o.suspended and me.role <> 'admin', false),
    'telefono', me.telefono, 'avatar', me.avatar, 'foto', me.foto, 'color', me.color, 'cumple', me.cumple,
    'descripcion', me.descripcion, 'saldo', me.saldo, 'bloqueado', me.bloqueado, 'favorito', me.favorito,
    'clave_temporal', me.clave_temporal, 'tour_visto', me.tour_visto, 'agenda_abierta', me.agenda_abierta,
    'descanso_min', me.descanso_min, 'paso_min', me.paso_min, 'duraciones', me.duraciones,
    'is_admin', public.is_admin(), 'is_socio', me.role = 'socio',
    'permisos', case when me.role = 'socio' then coalesce(me.permisos, '{}'::jsonb) end, 'ref_codigo', me.ref_codigo,
    'barberia', case when b.id is null then null else jsonb_build_object(
      'id', b.id, 'codigo', b.codigo, 'nombre', b.nombre, 'logo', b.logo, 'color', b.color, 'portada', b.portada,
      'direccion', b.direccion, 'whatsapp', b.whatsapp, 'rubro', b.rubro, 'dominio', b.dominio,
      -- v2.0: el barbero no ve montos ni links de pago (solo el dueño y los clientes).
      'abono', case when me.role <> 'barber' then b.abono end, 'link_pago', case when me.role <> 'barber' then b.link_pago end,
      'mp', me.role <> 'barber' and public.cfx_mp_neg_activo(b.owner_id),  -- G98 ⚡
      'medios', case when me.role <> 'barber' then public.cfx_mp_neg_medios(b.owner_id) end,  -- G107 ⚡ MP / 💳 Flow
      'abono_texto', case when me.role <> 'barber' then case when b.pago_activo = 2 then b.pago2_texto else b.pago1_texto end end,
      'datos_transferencia', case when me.role <> 'barber' then b.datos_transferencia end, 'bienvenida', b.bienvenida, 'horario', b.horario,
      'calificacion', public.nota_barberia(b.id),
      'comision', b.comision, 'sellos_meta', b.sellos_meta, 'barberos_crean_clientes', b.barberos_crean_clientes,
      'pagos', case when me.role = 'owner' then jsonb_build_object('activo', b.pago_activo,
        'p1', jsonb_build_object('monto', coalesce(b.pago1_monto, b.abono), 'link', coalesce(b.pago1_link, b.link_pago), 'texto', b.pago1_texto),
        'p2', jsonb_build_object('monto', b.pago2_monto, 'link', b.pago2_link, 'texto', b.pago2_texto)) end,
      -- v2.1: abono para clientes Premium, regalo de cumpleaños y mensaje para los que no vuelven.
      'abono_premium', case when me.role <> 'barber' then b.abono_premium end, 'regalo_cumple', b.regalo_cumple, 'mensaje_volver', b.mensaje_volver,
      'premium', public.is_premium(b.owner_id), 'premium_until', o.premium_until, 'owner_id', b.owner_id,
      'modulos', public.bar_modulos(b.id), 'sueltos', public.bar_sueltos(b.id),
      -- G53 ⭐: link de reseñas en Google (el dueño lo ve siempre para editarlo; los demás solo si la barbería tiene el módulo).
      'google_resenas', case when me.role = 'owner' or public.bar_tiene('resenas', b.id) then b.google_resenas end,
      -- G53b 💳 Anti-falta (solo el dueño lo configura).
      'antifalta', case when me.role = 'owner' then jsonb_build_object('abono', b.antifalta_abono, 'faltas', b.antifalta_faltas) end) end);
end $$;

-- Datos mínimos para la pantalla de inicio de sesión (sin cuenta): logo, nombre y WhatsApp.
create or replace function public.barberia_publica(p_codigo text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('codigo', b.codigo, 'nombre', b.nombre, 'logo', b.logo, 'color', b.color, 'whatsapp', b.whatsapp, 'rubro', b.rubro)
  from public.barberias b where b.codigo = lower(trim(p_codigo))
$$;

-- ---------------------------------------------------------------------
-- Ajustes del admin y secretos
-- ---------------------------------------------------------------------
create table if not exists public.app_settings (
  key    text primary key,
  value  text not null
);
alter table public.app_settings enable row level security;
insert into public.app_settings (key, value) values ('precio_premium', '4900') on conflict do nothing;

-- Reglas que el admin ajusta (minutos, horas, días). Si falta una, usa el valor de partida.
create or replace function public.regla(p_clave text) returns int
language sql stable security definer set search_path = '' as $$
  select coalesce((select nullif(value, '')::int from public.app_settings where key = 'regla_' || p_clave and value ~ '^-?\d+$'),
    case p_clave
      when 'minutos_pago' then 10 when 'minutos_devolucion' then 10 when 'horas_cancelacion' then 24
      when 'dias_saldo' then 90 when 'dias_regalo' then 30 when 'dias_aviso' then 3 when 'dias_comprobantes' then 30
      when 'dias_anuladas' then 30 when 'estrellas_lista_negra' then 2 when 'minutos_recordar_revision' then 15
      when 'activas_invitado' then 1 when 'apartadas_max' then 10 when 'dias_prioridad' then 3 when 'dias_sin_volver' then 45
      when 'descuento_3meses' then 15 when 'dias_referido' then 30 when 'registro_barberias' then 1 else 0 end)
$$;

-- v1.4: si ya habías cambiado el precio, los dos planes parten con ese precio (solo la primera vez).
do $$ begin
  if not exists (select 1 from public.app_settings where key = 'planes_v14') then
    update public.planes set premium = coalesce((select value::int from public.app_settings where key = 'precio_premium'), premium)
    where clave = 'precio';
    insert into public.app_settings (key, value) values ('planes_v14', '1');
  end if;
end $$;

-- v2.0: textos de la app que el admin edita.
create table if not exists public.textos (
  clave  text primary key,
  valor  text not null default ''
);
alter table public.textos enable row level security;
insert into public.textos (clave, valor) values
  ('app_lema', 'Reserva tu hora en segundos 💈'),
  ('vista_bienvenida', 'Elige tu corte, tu barbero y tu hora. No necesitas crear cuenta.'),
  ('reserva_pago', 'Tienes {minutos} minutos para pagar el abono y subir la foto del comprobante. Si no, la hora se libera.'),
  ('reserva_revision', 'Recibimos tu comprobante. Tu barbero está verificando la transferencia: apenas la apruebe, tu hora queda agendada.'),
  ('reserva_politica', 'Si cancelas dentro de los primeros {devolucion} minutos, se te devuelve el abono. Después, con {horas} horas o más de anticipación, el abono queda como saldo a favor para reagendar. Con menos de {horas} horas o si no llegas, se pierde. El abono se descuenta del total.'),
  ('premium_barberia_texto', 'Más barberos y clientes, estadísticas, recordatorios automáticos y tu barbería con tus colores.'),
  ('premium_cliente_texto', 'Reserva con más anticipación, más horas a la vez, mensajes sin límite y ofertas VIP.'),
  ('pago_instrucciones', 'Toca "Pagar", paga con Mercado Pago, toma una captura del comprobante y súbela aquí. Te avisamos apenas se apruebe.'),
  ('bienvenida_barberia', '¡Bienvenido! Completa tu perfil, tu horario, tus servicios y el link del abono para empezar a recibir reservas.'),
  ('terminos', 'Al reservar aceptas que tu nombre y WhatsApp se usen solo para gestionar tus horas con la barbería.')
on conflict (clave) do nothing;

-- v2.0: registro de cambios del admin.
create table if not exists public.auditoria (
  id          uuid primary key default gen_random_uuid(),
  quien       uuid,
  accion      text not null,
  detalle     text not null default '',
  created_at  timestamptz not null default now()
);
create index if not exists auditoria_fecha_idx on public.auditoria (created_at desc);
alter table public.auditoria enable row level security;

-- v2.2: drop por el cambio de lenguaje (sql → plpgsql). Si lo hace un socio y es algo que borra o corta, al admin le llega un aviso.
drop function if exists public.auditar(text, text);
create or replace function public.auditar(p_accion text, p_detalle text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.auditoria (quien, accion, detalle) values (auth.uid(), left(p_accion, 80), left(coalesce(p_detalle, ''), 400));
  if p_accion in ('Eliminar cuenta', 'Eliminar barbería', 'Limpieza', 'Calificación borrada', 'Quitar Premium', 'Suspender')
     and exists (select 1 from public.profiles where id = auth.uid() and role = 'socio') then
    perform public.avisar(auth.uid(), public.admin_id(), 'aviso', '📜 ' || (select public.nombre_de(p) from public.profiles p where p.id = auth.uid()) || ': ' || p_accion,
      left(coalesce(p_detalle, ''), 300), 'registro');
  end if;
end $$;

-- v2.0: links de pago de Premium (2 por plan, uno activo). El precio publicado es el del link activo.
insert into public.app_settings (key, value)
select 'links_premium', jsonb_build_object(
  'barberia', jsonb_build_object('activo', 1,
    's1', jsonb_build_object('monto', (select premium from public.planes where grupo = 'barberia' and clave = 'precio'),
                             'url', coalesce((select value from public.app_settings where key = 'link_pago_barberia'), (select value from public.app_settings where key = 'link_pago'), ''), 'texto', ''),
    's2', jsonb_build_object('monto', null, 'url', '', 'texto', '')),
  'cliente', jsonb_build_object('activo', 1,
    's1', jsonb_build_object('monto', (select premium from public.planes where grupo = 'cliente' and clave = 'precio'),
                             'url', coalesce((select value from public.app_settings where key = 'link_pago_cliente'), (select value from public.app_settings where key = 'link_pago'), ''), 'texto', ''),
    's2', jsonb_build_object('monto', null, 'url', '', 'texto', '')))::text
on conflict (key) do nothing;

create or replace function public.reglas() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_object_agg(k, public.regla(k)) from unnest(array['minutos_pago', 'minutos_devolucion', 'horas_cancelacion', 'dias_saldo',
    'dias_regalo', 'dias_aviso', 'dias_comprobantes', 'dias_anuladas', 'estrellas_lista_negra', 'minutos_recordar_revision', 'activas_invitado',
    'apartadas_max', 'dias_prioridad', 'dias_sin_volver', 'descuento_3meses', 'dias_referido', 'registro_barberias']) k
$$;

create or replace function public.ajustes_publicos() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
    || jsonb_build_object('planes', (select jsonb_object_agg(g.grupo, g.v) from (
         select grupo, jsonb_object_agg(clave, jsonb_build_object('free', free, 'premium', premium)) as v
         from public.planes group by grupo) g))
    || jsonb_build_object('planes_info', (select jsonb_object_agg(g.grupo, g.v) from (
         select grupo, jsonb_object_agg(nivel, jsonb_build_object('nombre', nombre, 'descripcion', descripcion, 'beneficios', beneficios,
           'duracion_dias', duracion_dias)) as v from public.planes_info group by grupo) g))
    || jsonb_build_object('reglas', public.reglas(), 'textos', (select coalesce(jsonb_object_agg(clave, valor), '{}'::jsonb) from public.textos),
         'links_premium', (select value::jsonb from public.app_settings where key = 'links_premium'))
  from public.app_settings where key not in ('url_enviar', 'planes_v14', 'links_premium') and key not like 'regla\_%' and key not like '\_%'
$$;

-- El admin guarda los planes: { "barberia": { "clientes": { "free": 40, "premium": 500 }, ... }, "cliente": { ... } }
create or replace function public.admin_guardar_planes(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; f int; pr int;
begin
  if not public.es_gestor('ajustes') then raise exception 'Sin permiso'; end if;
  for r in select * from public.planes loop
    if p -> r.grupo -> r.clave is null then continue; end if;
    f := coalesce((p -> r.grupo -> r.clave ->> 'free')::int, r.free);
    pr := coalesce((p -> r.grupo -> r.clave ->> 'premium')::int, r.premium);
    if f < 0 or pr < 0 or f > 10000000 or pr > 10000000 then raise exception 'Valor no válido en %', r.clave; end if;
    if r.clave in ('barberos', 'dias') and (f < 1 or pr < 1) then raise exception '% debe ser al menos 1', r.clave; end if;
    -- v2.0: el precio se toma del link de pago activo (Ajustes → Precios y links).
    if r.clave = 'precio' then continue; end if;
    if r.clave = any(public.planes_sino()) then f := least(f, 1); pr := least(pr, 1); end if;
    update public.planes set free = f, premium = pr where grupo = r.grupo and clave = r.clave;
  end loop;
  -- Nombre, descripción, beneficios (uno por línea) y duración de cada plan.
  if jsonb_typeof(p -> 'info') = 'object' then
    for r in select * from public.planes_info loop
      if p -> 'info' -> r.grupo -> r.nivel is null then continue; end if;
      update public.planes_info set
        nombre = coalesce(left(nullif(trim(p -> 'info' -> r.grupo -> r.nivel ->> 'nombre'), ''), 40), nombre),
        descripcion = coalesce(left(p -> 'info' -> r.grupo -> r.nivel ->> 'descripcion', 300), descripcion),
        beneficios = case when jsonb_typeof(p -> 'info' -> r.grupo -> r.nivel -> 'beneficios') = 'array'
          then (select coalesce(jsonb_agg(left(trim(x), 160)), '[]'::jsonb) from jsonb_array_elements_text(p -> 'info' -> r.grupo -> r.nivel -> 'beneficios') x
                where trim(x) <> '') else beneficios end,
        duracion_dias = greatest(1, least(3650, coalesce((p -> 'info' -> r.grupo -> r.nivel ->> 'duracion_dias')::int, duracion_dias)))
      where grupo = r.grupo and nivel = r.nivel;
    end loop;
  end if;
  perform public.auditar('Planes', 'Cambió los planes Free / Premium');
  return public.ajustes_publicos();
end $$;

-- v2.0: links de pago de Premium. p = { barberia: { activo: 1, s1: { monto, url, texto }, s2: {…} }, cliente: {…} }
create or replace function public.admin_guardar_links(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g text; n int; act int; x jsonb; nuevo jsonb := '{}'::jsonb; m int;
begin
  if not public.es_gestor('ajustes') then raise exception 'Sin permiso'; end if;
  foreach g in array array['barberia', 'cliente'] loop
    act := coalesce((p -> g ->> 'activo')::int, 1);
    if act not in (1, 2) then raise exception 'Elige el espacio 1 o el 2'; end if;
    x := jsonb_build_object('activo', act);
    for n in 1..2 loop
      m := nullif(p -> g -> ('s' || n) ->> 'monto', '')::int;
      if m is not null and (m < 0 or m > 10000000) then raise exception 'Monto no válido'; end if;
      if coalesce(p -> g -> ('s' || n) ->> 'url', '') <> '' and p -> g -> ('s' || n) ->> 'url' !~* '^https://' then
        raise exception 'El link debe empezar con https://';
      end if;
      x := x || jsonb_build_object('s' || n, jsonb_build_object('monto', m, 'url', left(trim(coalesce(p -> g -> ('s' || n) ->> 'url', '')), 300),
             'texto', left(trim(coalesce(p -> g -> ('s' || n) ->> 'texto', '')), 300)));
    end loop;
    -- v2.1: link opcional para pagar 3 meses por adelantado (con descuento).
    if coalesce(p -> g -> 'trimestral' ->> 'url', '') <> '' and p -> g -> 'trimestral' ->> 'url' !~* '^https://' then
      raise exception 'El link de 3 meses debe empezar con https://';
    end if;
    x := x || jsonb_build_object('trimestral', jsonb_build_object('url', left(trim(coalesce(p -> g -> 'trimestral' ->> 'url', '')), 300),
           'texto', left(trim(coalesce(p -> g -> 'trimestral' ->> 'texto', '')), 300)));
    if (x -> ('s' || act) ->> 'monto') is null then raise exception 'Pon el precio del espacio % antes de activarlo', act; end if;
    nuevo := nuevo || jsonb_build_object(g, x);
    update public.planes set premium = (x -> ('s' || act) ->> 'monto')::int where grupo = g and clave = 'precio';
    insert into public.app_settings (key, value) values ('link_pago_' || g, x -> ('s' || act) ->> 'url')
    on conflict (key) do update set value = excluded.value;
  end loop;
  insert into public.app_settings (key, value) values ('links_premium', nuevo::text) on conflict (key) do update set value = excluded.value;
  update public.app_settings set value = (select premium::text from public.planes where grupo = 'barberia' and clave = 'precio') where key = 'precio_premium';
  perform public.auditar('Precios y links', 'Barbería ' || (nuevo -> 'barberia' -> ('s' || (nuevo -> 'barberia' ->> 'activo')) ->> 'monto') ||
    ' · Cliente ' || (nuevo -> 'cliente' -> ('s' || (nuevo -> 'cliente' ->> 'activo')) ->> 'monto'));
  return public.ajustes_publicos();
end $$;

-- v2.0: reglas (minutos, horas y días).
create or replace function public.admin_guardar_reglas(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k text; v int; lim int[];
begin
  if not public.es_gestor('ajustes') then raise exception 'Sin permiso'; end if;
  for k in select jsonb_object_keys(p) loop
    lim := case k
      when 'minutos_pago' then array[3, 240] when 'minutos_devolucion' then array[0, 1440] when 'horas_cancelacion' then array[0, 720]
      when 'dias_saldo' then array[1, 3650] when 'dias_regalo' then array[0, 365] when 'dias_aviso' then array[1, 60]
      when 'dias_comprobantes' then array[1, 3650] when 'dias_anuladas' then array[7, 3650] when 'estrellas_lista_negra' then array[0, 4]
      when 'minutos_recordar_revision' then array[5, 720] when 'activas_invitado' then array[1, 10]
      when 'apartadas_max' then array[1, 100] when 'dias_prioridad' then array[0, 60] when 'dias_sin_volver' then array[14, 365]
      when 'descuento_3meses' then array[0, 60] when 'dias_referido' then array[0, 365] when 'registro_barberias' then array[0, 1] end;
    if lim is null then raise exception 'Regla desconocida: %', k; end if;
    v := nullif(p ->> k, '')::int;
    if v is null or v < lim[1] or v > lim[2] then raise exception 'El valor de % debe estar entre % y %', k, lim[1], lim[2]; end if;
    insert into public.app_settings (key, value) values ('regla_' || k, v::text) on conflict (key) do update set value = excluded.value;
  end loop;
  perform public.auditar('Reglas', p::text);
  return public.reglas();
end $$;

create or replace function public.admin_guardar_textos(p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k text;
begin
  if not public.es_gestor('ajustes') then raise exception 'Sin permiso'; end if;
  for k in select jsonb_object_keys(p) loop
    update public.textos set valor = left(coalesce(p ->> k, ''), 1000) where clave = k;
  end loop;
  perform public.auditar('Textos', 'Editó ' || (select string_agg(x, ', ') from jsonb_object_keys(p) x));
end $$;

create or replace function public.admin_ajuste(p_key text, p_value text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.es_gestor('ajustes') then raise exception 'Sin permiso'; end if;
  if p_key = 'version_liberada' and not public.is_admin() then raise exception 'Solo el administrador libera versiones'; end if;
  if p_key not in ('precio_premium', 'link_pago', 'link_pago_barberia', 'link_pago_cliente', 'whatsapp_admin', 'version_liberada', 'datos_transferencia') then
    raise exception 'Ajuste no permitido';
  end if;
  if p_key like 'link_pago%' and coalesce(p_value, '') <> '' and p_value !~* '^https://' then
    raise exception 'El link debe empezar con https://';
  end if;
  if coalesce(trim(p_value), '') = '' then delete from public.app_settings where key = p_key;
  else insert into public.app_settings (key, value) values (p_key, left(trim(p_value), 300))
       on conflict (key) do update set value = excluded.value; end if;
  perform public.auditar('Ajuste', p_key || ' = ' || coalesce(nullif(trim(p_value), ''), '(vacío)'));
end $$;

create table if not exists public.app_secrets (
  name   text primary key,
  value  text not null
);
alter table public.app_secrets enable row level security;

create or replace function public.admin_secreto(p_name text, p_value text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  if p_name not in ('vapid_public', 'vapid_private') then raise exception 'Nombre no permitido'; end if;
  insert into public.app_secrets (name, value) values (p_name, p_value)
  on conflict (name) do update set value = excluded.value;
end $$;

create or replace function public.admin_secretos_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  return (select coalesce(jsonb_object_agg(name, true), '{}'::jsonb) from public.app_secrets);
end $$;

create or replace function public.config_publica() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('vapid_public', (select value from public.app_secrets where name = 'vapid_public'))
$$;

create or replace function public.secretos() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(name, value), '{}'::jsonb) from public.app_secrets
$$;

-- ---------------------------------------------------------------------
-- Push: dispositivos de cada cuenta
-- ---------------------------------------------------------------------
create table if not exists public.push_subscriptions (
  endpoint    text primary key,
  user_id     uuid not null references public.profiles (id) on delete cascade,
  p256dh      text not null,
  auth        text not null,
  created_at  timestamptz not null default now()
);
create index if not exists push_user_idx on public.push_subscriptions (user_id);
alter table public.push_subscriptions enable row level security;

create or replace function public.guardar_push(p_endpoint text, p_p256dh text, p_auth text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Inicia sesión primero'; end if;
  insert into public.push_subscriptions (endpoint, user_id, p256dh, auth)
  values (p_endpoint, auth.uid(), p_p256dh, p_auth)
  on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth;
end $$;

create or replace function public.quitar_push(p_endpoint text) returns void
language sql security definer set search_path = '' as $$
  delete from public.push_subscriptions where endpoint = p_endpoint and user_id = auth.uid()
$$;

create or replace function public.tengo_push() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.push_subscriptions where user_id = auth.uid())
$$;

-- ---------------------------------------------------------------------
-- Avisos (notificaciones): uno por destinatario, con estado
--   ✓ Enviado (creado) · ✓✓ Recibido (push entregado o abierto en la app) · Visto (lo tocó)
-- ---------------------------------------------------------------------
create table if not exists public.avisos (
  id            uuid primary key default gen_random_uuid(),
  de            uuid references public.profiles (id) on delete set null,
  para          uuid not null references public.profiles (id) on delete cascade,
  tipo          text not null default 'aviso' check (tipo in ('aviso', 'chat', 'reserva', 'plan', 'oferta', 'difusion')),
  titulo        text not null,
  cuerpo        text not null default '',
  url           text,
  reserva_id    uuid,
  difusion      uuid,
  push          text not null default 'pendiente' check (push in ('pendiente', 'enviando', 'enviado', 'sin_push', 'fallo')),
  push_at       timestamptz,
  entregado_at  timestamptz,
  visto_at      timestamptz,
  created_at    timestamptz not null default now()
);
create index if not exists avisos_para_idx on public.avisos (para, created_at desc);
create index if not exists avisos_de_idx on public.avisos (de, created_at desc);
create index if not exists avisos_push_idx on public.avisos (push) where push = 'pendiente';
create index if not exists avisos_reserva_idx on public.avisos (reserva_id);
create index if not exists avisos_difusion_idx on public.avisos (difusion);
-- v1.3: "Limpiar" solo los quita de mi campanita (quien los envió conserva su ✓✓ visto). Se borran solos a los 7 días.
alter table public.avisos add column if not exists oculto boolean not null default false;
alter table public.avisos enable row level security;

create or replace function public.avisar(p_de uuid, p_para uuid, p_tipo text, p_titulo text, p_cuerpo text,
                                         p_url text, p_reserva uuid default null, p_difusion uuid default null)
returns void language sql security definer set search_path = '' as $$
  insert into public.avisos (de, para, tipo, titulo, cuerpo, url, reserva_id, difusion)
  select p_de, p_para, p_tipo, left(p_titulo, 90), left(coalesce(p_cuerpo, ''), 300), p_url, p_reserva, p_difusion
  where p_para is not null and p_para is distinct from p_de
$$;

-- v2.1: aviso al admin y a los socios (con el permiso indicado; null = todos).
create or replace function public.avisar_gestores(p_de uuid, p_permiso text, p_titulo text, p_cuerpo text, p_url text) returns void
language plpgsql security definer set search_path = '' as $$
declare g record;
begin
  for g in select id from public.profiles where not suspended and ((role = 'admin' and email = public.admin_email())
             or (role = 'socio' and (p_permiso is null or coalesce((permisos ->> p_permiso)::boolean, false)))) loop
    perform public.avisar(p_de, g.id, 'aviso', p_titulo, p_cuerpo, p_url);
  end loop;
end $$;

-- Despierta al enviador de push al tiro (si pg_net está disponible). Si no, lo hace el cron cada minuto.
create or replace function public.despertar_enviador() returns trigger
language plpgsql security definer set search_path = '' as $$
declare url text := (select value from public.app_settings where key = 'url_enviar');
begin
  -- Una sola llamada por transacción aunque se creen muchos avisos.
  if url is not null and coalesce(current_setting('barberia.desperto', true), '') = '' then
    perform set_config('barberia.desperto', '1', true);
    begin
      execute 'select net.http_post(url := $1, headers := ''{"Content-Type":"application/json"}''::jsonb, body := ''{}''::jsonb)' using url;
    exception when others then null;
    end;
  end if;
  return null;
end $$;
drop trigger if exists avisos_despertar on public.avisos;
create trigger avisos_despertar after insert on public.avisos
  for each statement execute function public.despertar_enviador();

-- Mi campanita (sin los avisos de chat, que se ven en Mensajes).
create or replace function public.mis_avisos() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  if auth.uid() is null then return '[]'::jsonb; end if;
  update public.avisos set entregado_at = now() where para = auth.uid() and entregado_at is null;
  select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb) into r from (
    select a.id, a.tipo, a.titulo, a.cuerpo, a.url, a.created_at, a.visto_at, a.reserva_id,
           case when a.de is null then 'Sistema' else public.nombre_de(p) end as de
    from public.avisos a left join public.profiles p on p.id = a.de
    where a.para = auth.uid() and a.tipo <> 'chat' and not a.oculto and a.created_at > now() - interval '7 days'
    order by a.created_at desc limit 80) x;
  return r;
end $$;

create or replace function public.marcar_vistos(p_ids uuid[] default null) returns void
language sql security definer set search_path = '' as $$
  update public.avisos set visto_at = now(), entregado_at = coalesce(entregado_at, now())
  where para = auth.uid() and visto_at is null and (p_ids is null or id = any(p_ids))
$$;

-- Limpiar mi campanita (como borrar el caché): los marca vistos y los oculta solo para mí.
create or replace function public.limpiar_avisos() returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  if auth.uid() is null then raise exception 'Inicia sesión primero'; end if;
  update public.avisos set oculto = true, visto_at = coalesce(visto_at, now()), entregado_at = coalesce(entregado_at, now())
  where para = auth.uid() and tipo <> 'chat' and not oculto;
  get diagnostics n = row_count;
  return n;
end $$;

-- Avisos que yo envié (para ver ✓ / ✓✓ / Visto).
create or replace function public.avisos_enviados() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb) from (
    select a.id, a.titulo, a.cuerpo, a.created_at, a.visto_at, a.reserva_id, a.difusion,
           (a.push = 'enviado' or a.entregado_at is not null) as recibido, public.nombre_de(p) as para
    from public.avisos a join public.profiles p on p.id = a.para
    where a.de = auth.uid() and a.tipo not in ('chat', 'difusion') and a.created_at > now() - interval '7 days'
    order by a.created_at desc limit 100) x
$$;

-- Contadores para la barra (se consulta cada ~30 s). Marca como recibidos mis mensajes y avisos.
create or replace function public.resumen() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; pend int := 0;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null then return null; end if;
  -- v1.3: "en línea" / "visto hace…" se actualiza mientras la app está abierta.
  if me.last_seen is null or me.last_seen < now() - interval '1 minute' then
    update public.profiles set last_seen = now() where id = me.id;
  end if;
  update public.messages set delivered_at = now() where recipient = me.id and delivered_at is null;
  update public.avisos set entregado_at = now() where para = me.id and entregado_at is null;
  -- v2.0: pendientes = comprobantes por revisar (y devoluciones, para el dueño); admin = pagos por revisar.
  if me.role = 'owner' then
    select count(*) into pend from public.reservas r
    where r.barberia_id = me.barberia_id and (r.estado in ('en_revision', 'por_aprobar') or r.devolucion = 'pendiente');
  elsif me.role = 'barber' then
    select count(*) into pend from public.reservas r
    where r.barbero_id = me.id and r.estado in ('en_revision', 'por_aprobar');
  elsif me.role = 'admin' or (me.role = 'socio' and coalesce((me.permisos ->> 'pagos')::boolean, false)) then
    select count(*) into pend from public.pagos where estado = 'en_revision';
  end if;
  return jsonb_build_object(
    'avisos', (select count(*) from public.avisos where para = me.id and visto_at is null and tipo <> 'chat' and not oculto),
    'mensajes', (select count(*) from public.messages where recipient = me.id and read_at is null),
    'pendientes', pend);
end $$;

-- Aviso de prueba a mí mismo (para revisar que el push llegue a este celular).
create or replace function public.aviso_prueba() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Inicia sesión primero'; end if;
  if (select count(*) from public.avisos where para = auth.uid() and titulo = '🔔 Prueba' and created_at > now() - interval '1 hour') >= 5 then
    raise exception 'Máximo 5 pruebas por hora';
  end if;
  perform public.avisar(null, auth.uid(), 'aviso', '🔔 Prueba', 'Si ves esto, las notificaciones funcionan ✅', 'avisos');
end $$;

-- ---------------------------------------------------------------------
-- Funciones SOLO del enviador de push (Edge Function "enviar")
-- ---------------------------------------------------------------------
create or replace function public.tomar_push() returns jsonb
language sql security definer set search_path = '' as $$
  with t as (
    update public.avisos set push = 'enviando'
    where id in (select id from public.avisos where push = 'pendiente' order by created_at limit 200 for update skip locked)
    returning id, para, titulo, cuerpo, url, tipo, de
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', t.id, 'titulo', t.titulo, 'cuerpo', t.cuerpo, 'url', t.url, 'tipo', t.tipo,
    'icono', (select b.logo from public.profiles p join public.barberias b on b.id = p.barberia_id where p.id = t.para),
    'subs', (select coalesce(jsonb_agg(jsonb_build_object('endpoint', s.endpoint, 'p256dh', s.p256dh, 'auth', s.auth)), '[]'::jsonb)
             from public.push_subscriptions s where s.user_id = t.para))), '[]'::jsonb)
  from t
$$;

create or replace function public.terminar_push(p_ok uuid[], p_sin uuid[], p_fallo uuid[]) returns void
language sql security definer set search_path = '' as $$
  update public.avisos set push = case when id = any(p_ok) then 'enviado' when id = any(p_sin) then 'sin_push' else 'fallo' end,
         push_at = now()
  where id = any(p_ok || p_sin || p_fallo)
$$;

create or replace function public.quitar_endpoint(p_endpoint text) returns void
language sql security definer set search_path = '' as $$
  delete from public.push_subscriptions where endpoint = p_endpoint
$$;

-- ---------------------------------------------------------------------
-- Crear cuentas (lo llama la Edge Function con la clave de servidor)
--   admin → dueño (y su barbería) · dueño → barberos y clientes de su barbería
-- ---------------------------------------------------------------------
drop function if exists public.preparar_invitacion(uuid, text, text, text, text, text);
create or replace function public.preparar_invitacion(p_caller uuid, p_email text, p_nombre text, p_rol text,
                                                      p_telefono text, p_barberia text, p_rubro text default 'barberia') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  c public.profiles;
  em text := lower(trim(coalesce(p_email, '')));
  prem boolean;
  n int;
begin
  select * into c from public.profiles where id = p_caller;
  if c.id is null or c.suspended then return jsonb_build_object('ok', false, 'error', 'Sin permiso'); end if;
  if em !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then return jsonb_build_object('ok', false, 'error', 'Correo no válido'); end if;
  if coalesce(trim(p_nombre), '') = '' then return jsonb_build_object('ok', false, 'error', 'Falta el nombre'); end if;
  if exists (select 1 from public.profiles where email = em) then
    return jsonb_build_object('ok', false, 'error', 'Ese correo ya tiene cuenta');
  end if;
  if c.role = 'admin' and lower(c.email) = public.admin_email() then
    if p_rol not in ('owner', 'socio') then return jsonb_build_object('ok', false, 'error', 'El administrador crea barberías y socios'); end if;
  elsif c.role = 'socio' then
    -- v2.2: el socio con permiso "crear" crea barberías (no socios).
    if not coalesce((c.permisos ->> 'crear')::boolean, false) then return jsonb_build_object('ok', false, 'error', 'Sin permiso para crear cuentas'); end if;
    if p_rol <> 'owner' then return jsonb_build_object('ok', false, 'error', 'El socio crea barberías'); end if;
    if (select count(*) from public.profiles where created_by = c.id and created_at > now() - interval '1 day') >= 30 then
      return jsonb_build_object('ok', false, 'error', 'Máximo 30 barberías nuevas por día');
    end if;
  elsif c.role = 'owner' then
    if p_rol not in ('barber', 'client') then return jsonb_build_object('ok', false, 'error', 'Solo puedes crear barberos y clientes'); end if;
    prem := public.is_premium(c.id);
    if p_rol = 'barber' then
      select count(*) + 1 into n from public.profiles where barberia_id = c.barberia_id and role = 'barber';
      if n >= public.limite('barberos', prem) then
        return jsonb_build_object('ok', false, 'error', 'Llegaste al máximo de ' || public.limite('barberos', prem) ||
          ' barberos (contándote)' || case when prem then '' else '. Con Premium puedes tener hasta ' || public.limite('barberos', true) || '.' end);
      end if;
    else
      select count(*) into n from public.profiles where barberia_id = c.barberia_id and role = 'client';
      if n >= public.limite('clientes', prem) then
        return jsonb_build_object('ok', false, 'error', 'Llegaste al máximo de ' || public.limite('clientes', prem) ||
          ' clientes' || case when prem then '' else '. Con Premium puedes tener hasta ' || public.limite('clientes', true) || '.' end);
      end if;
    end if;
    if (select count(*) from public.profiles where created_by = c.id and created_at > now() - interval '1 day') >= 60 then
      return jsonb_build_object('ok', false, 'error', 'Máximo 60 cuentas nuevas por día');
    end if;
  elsif c.role = 'barber' then
    -- v1.1: los barberos también crean clientes (de toda la barbería), si el dueño lo permite.
    if p_rol <> 'client' then return jsonb_build_object('ok', false, 'error', 'Solo puedes crear clientes'); end if;
    if not c.activo or not coalesce((select barberos_crean_clientes from public.barberias where id = c.barberia_id), false) then
      return jsonb_build_object('ok', false, 'error', 'El dueño no tiene activado que los barberos creen clientes');
    end if;
    prem := public.barberia_premium(c.barberia_id);
    select count(*) into n from public.profiles where barberia_id = c.barberia_id and role = 'client';
    if n >= public.limite('clientes', prem) then
      return jsonb_build_object('ok', false, 'error', 'La barbería llegó al máximo de ' || public.limite('clientes', prem) || ' clientes');
    end if;
    if (select count(*) from public.profiles where created_by = c.id and created_at > now() - interval '1 day') >= 30 then
      return jsonb_build_object('ok', false, 'error', 'Máximo 30 cuentas nuevas por día');
    end if;
  else
    return jsonb_build_object('ok', false, 'error', 'Sin permiso para crear cuentas');
  end if;
  insert into public.user_invites (email, nombre, role, barberia_id, telefono, extra, created_by)
  values (em, left(trim(p_nombre), 80), p_rol, case when p_rol = 'owner' then null else c.barberia_id end,
          nullif(regexp_replace(coalesce(p_telefono, ''), '[^0-9+]', '', 'g'), ''),
          jsonb_build_object('barberia', left(trim(coalesce(p_barberia, '')), 80), 'rubro', public.rubro_valido(p_rubro)), c.id)
  on conflict (email) do update set nombre = excluded.nombre, role = excluded.role, barberia_id = excluded.barberia_id,
    telefono = excluded.telefono, extra = excluded.extra, created_by = excluded.created_by, created_at = now();
  if c.role in ('admin', 'socio') then
    insert into public.auditoria (quien, accion, detalle)
    values (c.id, 'Crear cuenta', case p_rol when 'owner' then 'Barbería ' || coalesce(nullif(trim(p_barberia), ''), trim(p_nombre)) when 'socio' then 'Socio ' || trim(p_nombre) else trim(p_nombre) end || ' · ' || em);
  end if;
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.cancelar_invitacion(p_email text) returns void
language sql security definer set search_path = '' as $$
  delete from public.user_invites where email = lower(trim(p_email))
$$;

-- Después de crear la cuenta: si el dueño crea su primer barbero, su agenda se cierra a clientes (la puede abrir).
create or replace function public.cuenta_creada(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.profiles; b public.barberias;
begin
  select * into p from public.profiles where id = p_id;
  select * into b from public.barberias where id = p.barberia_id;
  if p.role = 'barber' and (select count(*) from public.profiles where barberia_id = p.barberia_id and role = 'barber') = 1 then
    update public.profiles set agenda_abierta = false where id = b.owner_id;
  end if;
  return jsonb_build_object('id', p.id, 'codigo', b.codigo, 'barberia', b.nombre);
end $$;

-- ¿Quién puede restablecer la clave de quién? admin → cualquiera; dueño → su gente.
-- v2.2: si el admin o un socio restablece una clave, queda en el registro de cambios.
create or replace function public.puede_restablecer(p_caller uuid, p_target uuid) returns boolean
language plpgsql security definer set search_path = '' as $$
declare ok boolean; quien public.profiles;
begin
  select exists (
    select 1 from public.profiles c, public.profiles t
    where c.id = p_caller and t.id = p_target and c.id <> t.id and not c.suspended and t.role <> 'admin'
      and ((c.role = 'admin' and lower(c.email) = public.admin_email())
           or (c.role = 'socio' and coalesce((c.permisos ->> 'cuentas')::boolean, false) and t.role in ('owner', 'barber', 'client'))
           or (c.role = 'owner' and t.barberia_id = c.barberia_id and t.role in ('barber', 'client')))) into ok;
  select * into quien from public.profiles where id = p_caller;
  if ok and quien.role in ('admin', 'socio') then
    insert into public.auditoria (quien, accion, detalle)
    select p_caller, 'Restablecer clave', public.nombre_de(t) || ' · ' || t.email from public.profiles t where t.id = p_target;
  end if;
  return ok;
end $$;

create or replace function public.marcar_clave_temporal(p_id uuid) returns void
language sql security definer set search_path = '' as $$
  update public.profiles set clave_temporal = true where id = p_id
$$;

create or replace function public.clave_cambiada() returns void
language sql security definer set search_path = '' as $$
  update public.profiles set clave_temporal = false where id = auth.uid()
$$;

-- ---------------------------------------------------------------------
-- Premium: keys mensuales, activación directa, solicitudes y prueba
-- ---------------------------------------------------------------------
create table if not exists public.licenses (
  id           uuid primary key default gen_random_uuid(),
  key          text not null unique,
  tipo         text not null check (tipo in ('barberia', 'cliente')),
  para_nombre  text not null default '',
  meses        int not null default 1 check (meses between 1 and 12),
  precio       int not null default 0,
  nota         text,
  origen       text not null default 'key' check (origen in ('key', 'directo', 'solicitud')),
  created_at   timestamptz not null default now(),
  redeemed_by  uuid references public.profiles (id) on delete set null,
  redeemed_at  timestamptz,
  inicio       timestamptz,
  termino      timestamptz,
  revoked      boolean not null default false
);
alter table public.licenses enable row level security;
-- v2.0: Premium por días (pagos con comprobante, regalos) y nuevos orígenes en el historial.
alter table public.licenses add column if not exists dias int;
alter table public.licenses drop constraint if exists licenses_origen_check;
alter table public.licenses add constraint licenses_origen_check check (origen in ('key', 'directo', 'solicitud', 'pago', 'regalo'));
-- v2.0: las keys sin usar se desactivan (el Premium se paga con comprobante).
update public.licenses set revoked = true, nota = coalesce(nota || ' · ', '') || 'Desactivada en v2.0 (sin usar)'
where origen = 'key' and redeemed_by is null and not revoked;

create or replace function public.nueva_key() returns text
language sql volatile as $$
  select 'BARB-' || string_agg(substr(k, i, 4), '-')
  from (select upper(replace(gen_random_uuid()::text, '-', '')) as k) s, generate_series(1, 9, 4) as i
$$;

create or replace function public.admin_crear_key(p_tipo text, p_para text, p_meses int default 1, p_precio int default null,
                                                  p_nota text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare l public.licenses;
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  raise exception 'Las keys ya no se usan: el Premium se paga con comprobante (pestaña Pagos) o se activa directo.';
  if p_tipo not in ('barberia', 'cliente') then raise exception 'Tipo no válido'; end if;
  insert into public.licenses (key, tipo, para_nombre, meses, precio, nota)
  values (public.nueva_key(), p_tipo, left(coalesce(trim(p_para), ''), 80), greatest(1, least(12, coalesce(p_meses, 1))),
          coalesce(p_precio, public.plan_valor(p_tipo, 'precio', true), 4900) * greatest(1, least(12, coalesce(p_meses, 1))),
          p_nota)
  returning * into l;
  return to_jsonb(l);
end $$;

-- Suma meses al Premium de una cuenta y deja el registro en la key.
create or replace function public.extender_premium(p_user uuid, p_lic uuid) returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare l public.licenses; p public.profiles; ini timestamptz; fin timestamptz;
begin
  select * into l from public.licenses where id = p_lic;
  select * into p from public.profiles where id = p_user for update;
  ini := greatest(coalesce(case when p.plan = 'premium' then p.premium_until end, now()), now());
  fin := ini + make_interval(months => l.meses);
  update public.profiles set plan = 'premium', premium_until = fin, failed_redeems = 0, aviso_vence_at = null where id = p_user;
  update public.licenses set redeemed_by = p_user, redeemed_at = now(), inicio = ini, termino = fin,
    para_nombre = case when para_nombre = '' then public.nombre_de(p) else para_nombre end
  where id = p_lic;
  perform public.avisar(public.admin_id(), p_user, 'plan', '⭐ ¡Premium activado!',
    'Tu Premium dura hasta el ' || to_char(fin at time zone public.tz(), 'DD/MM/YYYY') || '.', 'plan');
  return fin;
end $$;

create or replace function public.canjear_key(p_key text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; l public.licenses; k text := upper(regexp_replace(coalesce(p_key, ''), '\s', '', 'g'));
begin
  me := public.yo_activo();
  if me.role not in ('owner', 'client') then raise exception 'Esta cuenta no usa keys'; end if;
  -- v2.0: solo se aceptan las keys que ya estaban entregadas (las sin usar se desactivaron).
  if me.failed_redeems >= 10 and me.last_failed_at > now() - interval '1 hour' then
    raise exception 'Demasiados intentos. Espera una hora.';
  end if;
  select * into l from public.licenses where key = k for update;
  if l.id is null or l.revoked or l.redeemed_by is not null
     or (l.tipo = 'barberia' and me.role <> 'owner') or (l.tipo = 'cliente' and me.role <> 'client') then
    update public.profiles set failed_redeems = case when last_failed_at > now() - interval '1 hour' then failed_redeems + 1 else 1 end,
      last_failed_at = now() where id = me.id;
    raise exception 'Key no válida, ya usada o de otro tipo';
  end if;
  perform public.extender_premium(me.id, l.id);
  perform public.avisar(me.id, public.admin_id(), 'plan', '🔑 Key activada', public.nombre_de(me) || ' activó ' || l.key, 'admin');
  return public.mi_cuenta();
end $$;

-- Activación directa (sin key): queda igual registrada en el historial.
create or replace function public.admin_activar(p_user uuid, p_meses int default 1, p_precio int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.profiles; l public.licenses;
begin
  if not public.es_gestor('premium') then raise exception 'Sin permiso'; end if;
  select * into p from public.profiles where id = p_user;
  if p.role not in ('owner', 'client') then raise exception 'Solo barberías (dueños) y clientes tienen Premium'; end if;
  insert into public.licenses (key, tipo, para_nombre, meses, precio, origen)
  values (public.nueva_key(), case when p.role = 'owner' then 'barberia' else 'cliente' end, public.nombre_de(p),
          greatest(1, least(12, coalesce(p_meses, 1))),
          coalesce(p_precio, public.plan_valor(case when p.role = 'owner' then 'barberia' else 'cliente' end, 'precio', true), 4900) * greatest(1, least(12, coalesce(p_meses, 1))),
          'directo')
  returning * into l;
  perform public.auditar('Activar Premium', p_meses || ' mes(es) a ' || public.nombre_de(p));
  return jsonb_build_object('hasta', public.extender_premium(p_user, l.id), 'key', l.key);
end $$;

-- v2.0: suma (o regala) días de Premium. Queda en el historial con su precio (0 = regalo).
create or replace function public.dar_premium(p_user uuid, p_dias int, p_precio int, p_origen text, p_nota text) returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare p public.profiles; ini timestamptz; fin timestamptz;
begin
  select * into p from public.profiles where id = p_user for update;
  if p.role not in ('owner', 'client') then raise exception 'Solo barberías (dueños) y clientes tienen Premium'; end if;
  ini := greatest(coalesce(case when p.plan = 'premium' then p.premium_until end, now()), now());
  fin := ini + make_interval(days => p_dias);
  update public.profiles set plan = 'premium', premium_until = fin, aviso_vence_at = null where id = p_user;
  insert into public.licenses (key, tipo, para_nombre, meses, dias, precio, origen, redeemed_by, redeemed_at, inicio, termino, nota)
  values (public.nueva_key(), case when p.role = 'owner' then 'barberia' else 'cliente' end, public.nombre_de(p),
          greatest(1, least(12, round(p_dias / 30.0)::int)), p_dias, greatest(0, coalesce(p_precio, 0)), p_origen, p_user, now(), ini, fin, p_nota);
  perform public.avisar(public.admin_id(), p_user, 'plan', '⭐ ¡Premium activado!',
    'Tu Premium dura hasta el ' || to_char(fin at time zone public.tz(), 'DD/MM/YYYY') || '.', 'plan');
  return fin;
end $$;

create or replace function public.admin_dias(p_user uuid, p_dias int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare fin timestamptz;
begin
  if not public.es_gestor('premium') then raise exception 'Sin permiso'; end if;
  if coalesce(p_dias, 0) not between 1 and 3650 then raise exception 'Días entre 1 y 3650'; end if;
  fin := public.dar_premium(p_user, p_dias, 0, 'regalo', 'Días de regalo del admin');
  perform public.auditar('Días de regalo', p_dias || ' días a ' || (select public.nombre_de(x) from public.profiles x where x.id = p_user));
  return jsonb_build_object('hasta', fin);
end $$;

create or replace function public.admin_revocar_key(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare uid uuid;
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  update public.licenses set revoked = true where id = p_id returning redeemed_by into uid;
  if uid is not null then
    update public.profiles set premium_until = now() where id = uid and plan = 'premium';
  end if;
end $$;

create or replace function public.admin_quitar_premium(p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.es_gestor('eliminar') then raise exception 'Sin permiso'; end if;
  update public.profiles set plan = 'free', premium_until = null where id = p_user and role <> 'admin';
  perform public.auditar('Quitar Premium', (select public.nombre_de(x) from public.profiles x where x.id = p_user));
end $$;

create or replace function public.admin_suspender(p_user uuid, p_suspender boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.es_gestor('cuentas') then raise exception 'Sin permiso'; end if;
  update public.profiles set suspended = coalesce(p_suspender, false) where id = p_user and role <> 'admin' and (role <> 'socio' or public.is_admin());
  perform public.auditar(case when p_suspender then 'Suspender' else 'Reactivar' end, (select public.nombre_de(x) from public.profiles x where x.id = p_user));
end $$;

create table if not exists public.requests (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles (id) on delete cascade,
  kind        text not null check (kind in ('pago', 'prueba')),
  note        text,
  status      text not null default 'pendiente' check (status in ('pendiente', 'aprobada', 'rechazada')),
  created_at  timestamptz not null default now(),
  resolved_at timestamptz
);
alter table public.requests enable row level security;

-- Prueba de 7 días: se activa sola, una vez por cuenta.
create or replace function public.probar_premium() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; dias int; r jsonb;
begin
  me := public.yo_activo();
  if me.role not in ('owner', 'client') then raise exception 'Esta cuenta no tiene plan'; end if;
  if me.trial_used then raise exception 'Ya usaste tu prueba gratis'; end if;
  if public.is_premium(me.id) then raise exception 'Ya eres Premium'; end if;
  -- G95: barbería y cliente usan la prueba del núcleo (una vez por CORREO, aunque borre la cuenta y vuelva).
  r := public.cfx_pro_probar();
  dias := (r ->> 'dias')::int;
  update public.profiles set trial_used = true where id = me.id;
  insert into public.requests (user_id, kind, status, resolved_at) values (me.id, 'prueba', 'aprobada', now());
  perform public.avisar(me.id, public.admin_id(), 'plan', '🎁 Prueba Premium',
    public.nombre_de(me) || ' (' || case when me.role = 'owner' then 'barbería' else 'cliente' end || ') activó sus ' || dias || ' días gratis', 'admin');
  return public.mi_cuenta();
end $$;

-- v2.0: pagos de Premium con foto del comprobante (barbería o cliente → Josué), se aprueban en el panel.
create table if not exists public.pagos (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles (id) on delete cascade,
  tipo         text not null check (tipo in ('barberia', 'cliente')),
  monto        int not null default 0,
  dias         int not null default 30,
  comprobante  text,
  estado       text not null default 'en_revision' check (estado in ('en_revision', 'aprobado', 'rechazado')),
  nota         text,
  motivo       text,
  created_at   timestamptz not null default now(),
  resuelto_at  timestamptz
);
create index if not exists pagos_estado_idx on public.pagos (estado, created_at desc);
create index if not exists pagos_user_idx on public.pagos (user_id, created_at desc);
alter table public.pagos enable row level security;
-- Los "Ya pagué" antiguos (sin comprobante) pasan a Pagos para que se resuelvan ahí.
alter table public.requests add column if not exists migrado boolean not null default false;
with x as (
  update public.requests r set migrado = true where r.kind = 'pago' and r.status = 'pendiente' and not r.migrado returning r.*)
insert into public.pagos (user_id, tipo, monto, dias, nota, created_at)
select x.user_id, case when p.role = 'owner' then 'barberia' else 'cliente' end,
       coalesce(public.plan_valor(case when p.role = 'owner' then 'barberia' else 'cliente' end, 'precio', true), 0), 30,
       'Aviso "Ya pagué" antiguo, sin comprobante' || coalesce(' · ' || nullif(trim(x.note), ''), ''), x.created_at
from x join public.profiles p on p.id = x.user_id;

-- v2.1: se puede pagar 1 mes o 3 meses por adelantado (con descuento, Reglas → descuento 3 meses).
drop function if exists public.premium_pagar(text, text);
create or replace function public.premium_pagar(p_imagen text, p_nota text default null, p_meses int default 1) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; g text; m int; pg public.pagos; b text; meses int := case when p_meses = 3 then 3 else 1 end; d int;
begin
  me := public.yo_activo();
  if me.role not in ('owner', 'client') then raise exception 'Esta cuenta no tiene plan'; end if;
  if not public.img_ok(p_imagen, 600000) or coalesce(p_imagen, '') = '' then raise exception 'Sube la foto del comprobante'; end if;
  if exists (select 1 from public.pagos where user_id = me.id and estado = 'en_revision') then
    raise exception 'Ya tienes un comprobante en revisión. Te avisamos apenas se apruebe.';
  end if;
  d := public.regla('descuento_3meses');
  if meses = 3 and d <= 0 then raise exception 'El pago por 3 meses no está disponible por ahora'; end if;
  g := case when me.role = 'owner' then 'barberia' else 'cliente' end;
  m := coalesce(public.plan_valor(g, 'precio', true), 0);
  if meses = 3 then m := round(m * 3 * (100 - d) / 100.0)::int; end if;
  insert into public.pagos (user_id, tipo, monto, dias, comprobante, nota)
  values (me.id, g, m, public.duracion_plan(g) * meses, p_imagen,
          left(nullif(trim(coalesce(case when meses = 3 then '3 meses (-' || d || '%) · ' else '' end, '') || coalesce(p_nota, '')), ''), 200)) returning * into pg;
  select nombre into b from public.barberias where id = me.barberia_id;
  perform public.avisar_gestores(me.id, 'pagos', '💰 Pago Premium por revisar',
    public.nombre_de(me) || ' · ' || case when g = 'barberia' then 'barbería ' else 'cliente de ' end || coalesce(b, '') || ' · ' || public.pesos(m) ||
    case when meses = 3 then ' · 3 meses' else '' end, 'pagos');
  return jsonb_build_object('id', pg.id, 'estado', pg.estado);
end $$;

create or replace function public.mi_pago() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', id, 'monto', monto, 'estado', estado, 'motivo', motivo, 'created_at', created_at, 'resuelto_at', resuelto_at)
  from public.pagos where user_id = auth.uid() order by created_at desc limit 1
$$;

create or replace function public.admin_pagos(p_estado text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor('pagos') then raise exception 'Sin permiso'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'tipo', g.tipo, 'monto', g.monto, 'dias', g.dias, 'estado', g.estado,
      'nota', g.nota, 'motivo', g.motivo, 'created_at', g.created_at, 'resuelto_at', g.resuelto_at, 'tiene_comprobante', g.comprobante is not null,
      'user_id', p.id, 'nombre', p.nombre, 'email', p.email, 'telefono', coalesce(p.telefono, b.whatsapp), 'rol', p.role, 'barberia', b.nombre,
      'premium_until', p.premium_until, 'premium', public.is_premium(p.id))
      order by g.created_at desc), '[]'::jsonb)
    from (select * from public.pagos where estado = coalesce(p_estado, estado) order by created_at desc limit 300) g
    join public.profiles p on p.id = g.user_id left join public.barberias b on b.id = p.barberia_id);
end $$;

create or replace function public.admin_pago_comprobante(p_id uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor('pagos') then raise exception 'Sin permiso'; end if;
  return (select comprobante from public.pagos where id = p_id);
end $$;

create or replace function public.admin_pago_resolver(p_id uuid, p_aprobar boolean, p_motivo text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g public.pagos; fin timestamptz;
begin
  if not public.es_gestor('pagos') then raise exception 'Sin permiso'; end if;
  select * into g from public.pagos where id = p_id and estado = 'en_revision' for update;
  if g.id is null then raise exception 'Este pago ya fue revisado'; end if;
  if not p_aprobar and coalesce(trim(p_motivo), '') = '' then raise exception 'Escribe el motivo del rechazo'; end if;
  update public.pagos set estado = case when p_aprobar then 'aprobado' else 'rechazado' end, resuelto_at = now(),
    motivo = left(nullif(trim(p_motivo), ''), 300) where id = g.id;
  if p_aprobar then
    fin := public.dar_premium(g.user_id, g.dias, g.monto, 'pago', 'Pago con comprobante');
    -- v2.1: referidos. La barbería que trajo a esta gana días de Premium cuando paga su primer mes (una sola vez).
    if g.tipo = 'barberia' and public.regla('dias_referido') > 0 then
      declare nb public.barberias; rb public.barberias;
      begin
        select * into nb from public.barberias where owner_id = g.user_id order by created_at limit 1;  -- 🏪 el primer negocio
        if nb.referida_por is not null and not nb.referido_pagado then
          select * into rb from public.barberias where id = nb.referida_por;
          update public.barberias set referido_pagado = true where id = nb.id;
          if rb.id is not null then
            perform public.dar_premium(rb.owner_id, public.regla('dias_referido'), 0, 'regalo', 'Referido: ' || nb.nombre);
            perform public.avisar(null, rb.owner_id, 'plan', '🤝 ¡Ganaste ' || public.regla('dias_referido') || ' días de Premium!',
              nb.nombre || ' pagó su primer mes. Gracias por recomendarnos.', 'plan');
          end if;
        end if;
      end;
    end if;
  else
    perform public.avisar(public.admin_id(), g.user_id, 'plan', 'Pago Premium rechazado',
      trim(p_motivo) || '. Puedes volver a subir el comprobante en Mi plan.', 'plan');
  end if;
  perform public.auditar(case when p_aprobar then 'Pago aprobado' else 'Pago rechazado' end,
    (select public.nombre_de(x) from public.profiles x where x.id = g.user_id) || ' · ' || public.pesos(g.monto) || coalesce(' · ' || nullif(trim(p_motivo), ''), ''));
  return jsonb_build_object('hasta', fin);
end $$;

-- "Ya pagué" (v1.x): desde v2.0 se paga subiendo el comprobante.
create or replace function public.ya_pague(p_nota text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; b text;
begin
  me := public.yo_activo();
  raise exception 'Actualiza la app: ahora el pago se envía con la foto del comprobante en Mi plan.';
  if me.role not in ('owner', 'client') then raise exception 'Esta cuenta no tiene plan'; end if;
  if exists (select 1 from public.requests where user_id = me.id and kind = 'pago' and status = 'pendiente') then
    raise exception 'Ya avisaste tu pago. Lo revisaremos pronto.';
  end if;
  insert into public.requests (user_id, kind, note) values (me.id, 'pago', left(p_nota, 200));
  select nombre into b from public.barberias where id = me.barberia_id;
  perform public.avisar(me.id, public.admin_id(), 'plan', '💰 Ya pagué · ' || public.nombre_de(me),
    case when me.role = 'owner' then 'Barbería ' else 'Cliente de ' end || coalesce(b, '') ||
    coalesce(' · ' || nullif(trim(p_nota), ''), ''), 'admin');
end $$;

create or replace function public.admin_resolver(p_id uuid, p_aprobar boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.requests;
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  select * into r from public.requests where id = p_id and status = 'pendiente' for update;
  if r.id is null then raise exception 'La solicitud ya fue atendida'; end if;
  update public.requests set status = case when p_aprobar then 'aprobada' else 'rechazada' end, resolved_at = now() where id = p_id;
  if p_aprobar then perform public.admin_activar(r.user_id, 1, null);
  else perform public.avisar(public.admin_id(), r.user_id, 'plan', 'Pago no encontrado',
         'No encontramos tu pago. Escríbele a CodeFix por el chat.', 'plan'); end if;
end $$;

-- Cada día: avisa N días antes de que venza el Premium (con botón para pagar) y cuando vence.
create or replace function public.avisar_vencimientos() returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0; p record; d int := public.regla('dias_aviso');
begin
  for p in select * from public.profiles
           where plan = 'premium' and role in ('owner', 'client') and premium_until between now() and now() + make_interval(days => d)
             and (aviso_vence_at is null or aviso_vence_at < premium_until - make_interval(days => d + 1)) loop
    perform public.avisar(public.admin_id(), p.id, 'plan', '⏳ Tu Premium vence pronto',
      'Vence el ' || to_char(p.premium_until at time zone public.tz(), 'DD/MM/YYYY') || '. Toca para pagar y subir tu comprobante.', 'plan');
    update public.profiles set aviso_vence_at = now() where id = p.id;
    n := n + 1;
  end loop;
  -- Venció: vuelve a Free sin perder nada (se avisa una vez).
  for p in select * from public.profiles
           where plan = 'premium' and role in ('owner', 'client') and premium_until < now() and premium_until > now() - interval '2 days'
             and (aviso_vence_at is null or aviso_vence_at < premium_until) loop
    perform public.avisar(public.admin_id(), p.id, 'plan', 'Tu Premium venció',
      'Volviste a Free: no pierdes nada, solo no puedes agregar más de lo que permite el plan. Renueva cuando quieras.', 'plan');
    update public.profiles set aviso_vence_at = now() where id = p.id;
  end loop;
  return n;
end $$;

-- ---------------------------------------------------------------------
-- Servicios, bloqueos y ofertas
-- ---------------------------------------------------------------------
create table if not exists public.servicios (
  id           uuid primary key default gen_random_uuid(),
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  nombre       text not null,
  precio       int not null default 0 check (precio between 0 and 10000000),
  duracion     int not null default 30 check (duracion between 5 and 480),
  categoria    text,
  descripcion  text,
  foto         text,
  visible      boolean not null default true,
  orden        int not null default 0,
  barberos     uuid[],
  created_at   timestamptz not null default now()
);
create index if not exists servicios_barberia_idx on public.servicios (barberia_id, orden);
alter table public.servicios enable row level security;

create table if not exists public.bloqueos (
  id           uuid primary key default gen_random_uuid(),
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  barbero_id   uuid references public.profiles (id) on delete cascade,
  desde        timestamptz not null,
  hasta        timestamptz not null check (hasta > desde),
  motivo       text,
  created_by   uuid,
  created_at   timestamptz not null default now()
);
create index if not exists bloqueos_idx on public.bloqueos (barberia_id, desde);
alter table public.bloqueos enable row level security;

create table if not exists public.ofertas (
  id           uuid primary key default gen_random_uuid(),
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  titulo       text not null,
  detalle      text,
  precio       text,
  imagen       text,
  vip          boolean not null default false,
  activa       boolean not null default true,
  hasta        date,
  created_at   timestamptz not null default now()
);
alter table public.ofertas enable row level security;

-- ---------------------------------------------------------------------
-- Reservas: una hora de un barbero. El servidor impide tomar dos veces la misma hora.
-- Estados: esperando_abono (15 min) · por_aprobar · agendada · confirmada · atendida · no_vino · anulada
-- ---------------------------------------------------------------------
create table if not exists public.reservas (
  id              uuid primary key default gen_random_uuid(),
  barberia_id     uuid not null references public.barberias (id) on delete cascade,
  barbero_id      uuid not null references public.profiles (id) on delete cascade,
  cliente_id      uuid references public.profiles (id) on delete set null,
  cliente_nombre  text,
  inicio          timestamptz not null,
  fin             timestamptz not null check (fin > inicio),
  servicios       jsonb not null default '[]'::jsonb,
  total           int not null default 0,
  abono           int not null default 0,
  pagado_con      text check (pagado_con in ('link', 'transferencia', 'saldo', 'interno')),
  estado          text not null check (estado in ('esperando_abono', 'por_aprobar', 'agendada', 'confirmada',
                                                  'atendida', 'no_vino', 'anulada')),
  consultar       boolean not null default false,
  expira_at       timestamptz,
  comprobante     text,
  comprobante_at  timestamptz,
  nota            text,
  creada_por      uuid,
  confirmada_at   timestamptz,
  anulada_at      timestamptz,
  anulada_por     uuid,
  motivo          text,
  abono_destino   text check (abono_destino in ('saldo', 'perdido')),
  recordado24     boolean not null default false,
  recordado2      boolean not null default false,
  created_at      timestamptz not null default now()
);
create index if not exists reservas_barberia_idx on public.reservas (barberia_id, inicio);
create index if not exists reservas_barbero_idx on public.reservas (barbero_id, inicio);
create index if not exists reservas_cliente_idx on public.reservas (cliente_id, inicio desc);
create index if not exists reservas_vence_idx on public.reservas (expira_at) where estado in ('esperando_abono', 'por_aprobar');
alter table public.reservas enable row level security;

-- v2.0: reservas sin cuenta (invitados), link personal, abono "en revisión", devoluciones y reagendar.
alter table public.reservas add column if not exists token text;
alter table public.reservas add column if not exists cliente_tel text;
alter table public.reservas add column if not exists reagendada int not null default 0;
alter table public.reservas add column if not exists saldo_hasta timestamptz;
alter table public.reservas add column if not exists devolucion text;
alter table public.reservas add column if not exists devuelta_at timestamptz;
alter table public.reservas add column if not exists aprobada_por uuid;
alter table public.reservas add column if not exists revision_paso int not null default 0;
alter table public.reservas add column if not exists revision_previa boolean not null default false;
update public.reservas set token = replace(gen_random_uuid()::text, '-', '') || substr(md5(random()::text), 1, 8) where token is null;
alter table public.reservas alter column token set default replace(gen_random_uuid()::text, '-', '') || substr(md5(random()::text), 1, 8);
alter table public.reservas alter column token set not null;
create unique index if not exists reservas_token_idx on public.reservas (token);
create index if not exists reservas_tel_idx on public.reservas (barberia_id, cliente_tel);
create index if not exists reservas_revision_idx on public.reservas (comprobante_at) where estado = 'en_revision';
alter table public.reservas drop constraint if exists reservas_estado_check;
alter table public.reservas add constraint reservas_estado_check check (estado in ('esperando_abono', 'en_revision', 'por_aprobar',
  'agendada', 'confirmada', 'atendida', 'no_vino', 'anulada'));
alter table public.reservas drop constraint if exists reservas_abono_destino_check;
alter table public.reservas add constraint reservas_abono_destino_check check (abono_destino in ('saldo', 'perdido', 'devolucion'));
alter table public.reservas drop constraint if exists reservas_devolucion_check;
alter table public.reservas add constraint reservas_devolucion_check check (devolucion in ('pendiente', 'devuelta', 'no_llego'));
-- v2.1: devolución de un abono que nadie alcanzó a verificar (se canceló mientras estaba en revisión).
alter table public.reservas add column if not exists sin_verificar boolean not null default false;
-- G98 ⚡ abono con el Mercado Pago de la barbería (núcleo mp_negocio.sql).
alter table public.reservas add column if not exists mp_desde timestamptz;
alter table public.reservas add column if not exists mp_pago text;

-- Una misma hora no se puede tomar dos veces (también mientras espera el abono o está en revisión).
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'reservas_sin_choque' and pg_get_constraintdef(oid) like '%en_revision%') then
    alter table public.reservas drop constraint if exists reservas_sin_choque;
    -- Las horas que esperaban confirmación pasan a "en revisión"; las confirmadas quedan como "agendada" (un solo paso).
    update public.reservas set estado = 'en_revision', expira_at = null, comprobante_at = coalesce(comprobante_at, created_at)
    where estado = 'por_aprobar' or (estado = 'agendada' and confirmada_at is null and coalesce(pagado_con, '') in ('link', 'transferencia'));
    update public.reservas set estado = 'agendada', expira_at = null where estado = 'confirmada';
    update public.reservas set estado = 'agendada', expira_at = null where estado = 'agendada' and expira_at is not null;
    alter table public.reservas add constraint reservas_sin_choque
      exclude using gist (barbero_id with =, tstzrange(inicio, fin, '[)') with &&)
      where (estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada'));
  end if;
end $$;
-- El teléfono del cliente con cuenta también queda en sus horas (lista negra y fichas por WhatsApp).
update public.reservas r set cliente_tel = public.tel_norm(p.telefono)
from public.profiles p where p.id = r.cliente_id and r.cliente_tel is null and coalesce(p.telefono, '') <> '';

create or replace function public.pesos(n int) returns text
language sql immutable as $$ select '$' || replace(to_char(coalesce(n, 0), 'FM999,999,999'), ',', '.') $$;

create or replace function public.fecha_txt(t timestamptz) returns text
language sql stable as $$
  select (array['lun','mar','mié','jue','vie','sáb','dom'])[extract(isodow from t at time zone public.tz())::int]
         || ' ' || to_char(t at time zone public.tz(), 'DD/MM HH24:MI')
$$;

-- Horario que rige para un barbero (el suyo si la barbería es Premium y lo tiene; si no, el de la barbería).
create or replace function public.horario_de(p_barbero uuid, p_barberia uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select case when p.horario is not null and public.tiene('barberia', 'horario_barbero', public.barberia_premium(b.id)) then p.horario else b.horario end
  from public.profiles p join public.barberias b on b.id = coalesce(p_barberia, p.barberia_id) where p.id = p_barbero
$$;
-- 🏪 Sin negocio: el activo del perfil (como siempre).
create or replace function public.horario_de(p_barbero uuid) returns jsonb
language sql stable security definer set search_path = '' as $$ select public.horario_de(p_barbero, null::uuid) $$;

-- Valida que la hora calce con el horario y bloqueos. v2.0: cada día está abierto o cerrado ('c' antiguo = abierto).
drop function if exists public.validar_hora(uuid, timestamptz, timestamptz);
create or replace function public.validar_hora(p_barbero uuid, p_inicio timestamptz, p_fin timestamptz, p_barberia uuid default null) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  h jsonb := public.horario_de(p_barbero, p_barberia);
  li timestamp := p_inicio at time zone public.tz();
  lf timestamp := p_fin at time zone public.tz();
  d jsonb;
  bid uuid := coalesce(p_barberia, (select barberia_id from public.profiles where id = p_barbero));
begin
  if h is null then raise exception 'Barbero no encontrado'; end if;
  d := h -> (extract(isodow from li)::int - 1);
  if d is null or coalesce(d ->> 'e', 'x') = 'x' then raise exception 'Ese día no se atiende'; end if;
  if li::date <> (lf - interval '1 second')::date then raise exception 'La hora debe terminar el mismo día'; end if;
  if li::time < (d ->> 'i')::time or lf::time > (d ->> 'f')::time or lf::time = '00:00'::time then
    raise exception 'Fuera del horario (% a %)', d ->> 'i', d ->> 'f';
  end if;
  if coalesce(d ->> 'ci', '') <> '' and coalesce(d ->> 'cf', '') <> ''
     and li::time < (d ->> 'cf')::time and lf::time > (d ->> 'ci')::time then
    raise exception 'Ese horario choca con la colación (% a %)', d ->> 'ci', d ->> 'cf';
  end if;
  if exists (select 1 from public.bloqueos k where k.barberia_id = bid and (k.barbero_id is null or k.barbero_id = p_barbero)
             and tstzrange(k.desde, k.hasta) && tstzrange(p_inicio, p_fin)) then
    raise exception 'Ese horario está bloqueado';
  end if;
  return 'a';
end $$;

-- ¿Este barbero recibe reservas de clientes? Cada barbero (y el dueño) tiene su interruptor "agenda abierta".
create or replace function public.reservable(p public.profiles) returns boolean
language sql immutable as $$
  select not p.suspended and p.activo and p.role in ('owner', 'barber') and p.agenda_abierta
$$;

-- Libera las horas apartadas sin abono (pasado el tiempo de Reglas → minutos para pagar).
-- v2.0: una hora "en revisión" (con comprobante) NO se libera sola: espera que el barbero la revise.
create or replace function public.liberar_vencidas() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0;
begin
  -- G98 ⚡ antes de liberar: si abrió Mercado Pago, se pregunta una última vez si pagó.
  for r in select id from public.reservas where estado = 'esperando_abono' and expira_at < now() and mp_desde is not null loop
    perform public.cfx_mp_neg_revisar('reserva:' || r.id);
  end loop;
  for r in update public.reservas set estado = 'anulada', anulada_at = now(), motivo = 'No se abonó a tiempo'
           where estado = 'esperando_abono' and expira_at < now() returning * loop
    n := n + 1;
    perform public.avisar(null, r.cliente_id, 'reserva', '⌛ Hora liberada',
      'No alcanzaste a subir el comprobante a tiempo. La hora del ' || public.fecha_txt(r.inicio) || ' quedó libre.', 'horas', r.id);
  end loop;
  return n;
end $$;

-- ---------------------------------------------------------------------
-- v2.0: Calificaciones (una por visita, en ambos sentidos) y lista negra
-- ---------------------------------------------------------------------
create table if not exists public.calificaciones (
  id           uuid primary key default gen_random_uuid(),
  reserva_id   uuid references public.reservas (id) on delete set null,
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  autor        text not null check (autor in ('cliente', 'barberia')),
  cliente_id   uuid references public.profiles (id) on delete set null,
  cliente_tel  text,
  cliente_nombre text,
  estrellas    int not null check (estrellas between 1 and 5),
  motivo       text,
  comentario   text,
  created_by   uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now()
);
create unique index if not exists calificaciones_uni on public.calificaciones (reserva_id, autor) where reserva_id is not null;
create index if not exists calificaciones_barberia_idx on public.calificaciones (barberia_id, autor, created_at desc);
create index if not exists calificaciones_tel_idx on public.calificaciones (barberia_id, cliente_tel);
alter table public.calificaciones enable row level security;

create table if not exists public.lista_negra (
  id           uuid primary key default gen_random_uuid(),
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  cliente_id   uuid references public.profiles (id) on delete set null,
  tel          text,
  nombre       text,
  motivo       text,
  activo       boolean not null default true,
  agregado_por uuid references public.profiles (id) on delete set null,
  quitado_por  uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now(),
  quitado_at   timestamptz
);
create index if not exists lista_negra_idx on public.lista_negra (barberia_id, activo);
alter table public.lista_negra enable row level security;

-- Promedio de estrellas que los clientes le dan a la barbería (lo ven todos).
create or replace function public.nota_barberia(p_barberia uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('promedio', round(avg(estrellas)::numeric, 1), 'total', count(*))
  from public.calificaciones where barberia_id = p_barberia and autor = 'cliente'
$$;

-- Promedio que la barbería le dio a un cliente (lo ve solo la barbería).
create or replace function public.nota_cliente(p_barberia uuid, p_cliente uuid, p_tel text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select case when count(*) = 0 then null else jsonb_build_object('promedio', round(avg(estrellas)::numeric, 1), 'total', count(*)) end
  from public.calificaciones where barberia_id = p_barberia and autor = 'barberia'
    and ((p_cliente is not null and cliente_id = p_cliente) or (coalesce(p_tel, '') <> '' and cliente_tel = public.tel_norm(p_tel)))
$$;

create or replace function public.en_lista_negra(p_barberia uuid, p_cliente uuid, p_tel text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', id, 'motivo', motivo, 'desde', created_at) from public.lista_negra
  where barberia_id = p_barberia and activo
    and ((p_cliente is not null and cliente_id = p_cliente) or (length(public.tel_norm(p_tel)) >= 8 and tel = public.tel_norm(p_tel)))
  order by created_at desc limit 1
$$;

-- Política de cancelación de una hora en este momento:
--   libre (no hay abono) · devolucion (primeros N minutos) · saldo (con X horas) · pierde · null (ya no se puede)
create or replace function public.politica(r public.reservas) returns text
language sql stable security definer set search_path = '' as $$
  select case
    when r.estado = 'esperando_abono' then 'libre'
    when r.estado not in ('en_revision', 'por_aprobar', 'agendada', 'confirmada') or r.inicio <= now() then null
    when r.abono = 0 or coalesce(r.pagado_con, '') not in ('link', 'transferencia', 'saldo') then 'libre'
    when r.pagado_con <> 'saldo' and r.reagendada = 0
         and now() - coalesce(r.comprobante_at, r.created_at) <= make_interval(mins => public.regla('minutos_devolucion')) then 'devolucion'
    when r.inicio - now() >= make_interval(hours => public.regla('horas_cancelacion')) then 'saldo'
    else 'pierde' end
$$;

-- ¿Se puede reagendar ahora? (agendada con X horas de anticipación, o anulada con saldo vigente si no tiene cuenta)
create or replace function public.reagendable(r public.reservas) returns boolean
language sql stable security definer set search_path = '' as $$
  select (r.estado in ('agendada', 'confirmada') and r.inicio - now() >= make_interval(hours => public.regla('horas_cancelacion')))
      or (r.estado = 'anulada' and r.abono_destino = 'saldo' and r.cliente_id is null and r.saldo_hasta > now())
$$;

-- ---------------------------------------------------------------------
-- Lista de espera (cliente Premium): avisa cuando se libera una hora ese día
-- ---------------------------------------------------------------------
create table if not exists public.lista_espera (
  id           uuid primary key default gen_random_uuid(),
  barberia_id  uuid not null references public.barberias (id) on delete cascade,
  barbero_id   uuid references public.profiles (id) on delete cascade,
  cliente_id   uuid not null references public.profiles (id) on delete cascade,
  fecha        date not null,
  avisado      boolean not null default false,
  created_at   timestamptz not null default now()
);
create unique index if not exists lista_espera_uni on public.lista_espera (cliente_id, fecha, coalesce(barbero_id, '00000000-0000-0000-0000-000000000000'::uuid));
alter table public.lista_espera enable row level security;

create or replace function public.avisar_espera(p_barberia uuid, p_barbero uuid, p_inicio timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare e record; f date := (p_inicio at time zone public.tz())::date;
begin
  if p_inicio < now() then return; end if;
  for e in update public.lista_espera set avisado = true
           where barberia_id = p_barberia and fecha = f and not avisado and (barbero_id is null or barbero_id = p_barbero)
           returning * loop
    perform public.avisar(null, e.cliente_id, 'reserva', '🔔 Se liberó una hora',
      'Hay una hora libre el ' || public.fecha_txt(p_inicio) || '. ¡Tómala antes que otro!', 'agendar');
  end loop;
end $$;

create or replace function public.unirse_espera(p_fecha date, p_barbero uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'client' then raise exception 'Solo clientes'; end if;
  -- G53: módulo ⏳ de la barbería (el cliente no paga). Quien ya pagó Premium de cliente la sigue teniendo hasta que venza.
  if not (public.bar_tiene('espera', me.barberia_id) or public.tiene('cliente', 'lista_espera', public.is_premium(me.id))) then
    raise exception 'Tu barbería no tiene la lista de espera'; end if;
  if p_fecha < (now() at time zone public.tz())::date then raise exception 'Esa fecha ya pasó'; end if;
  if (select count(*) from public.lista_espera where cliente_id = me.id and not avisado and fecha >= current_date) >= 5 then
    raise exception 'Máximo 5 días en lista de espera';
  end if;
  insert into public.lista_espera (barberia_id, barbero_id, cliente_id, fecha)
  values (me.barberia_id, p_barbero, me.id, p_fecha) on conflict do nothing;
end $$;

-- ---------------------------------------------------------------------
-- Ver la barbería (cliente y equipo): barberos, servicios, ofertas
-- ---------------------------------------------------------------------
create or replace function public.ver_barberia() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem_cli boolean; staff boolean; ve_vip boolean;
begin
  me := public.yo_activo();
  if me.barberia_id is null then raise exception 'Sin barbería'; end if;
  prem_cli := public.is_premium(me.id);
  staff := public.es_staff(me);
  ve_vip := true;  -- G53: los clientes no pagan: ven también las ofertas VIP (crearlas sigue siendo Premium de la barbería)
  return jsonb_build_object(
    'barberos', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', p.id, 'nombre', public.nombre_de(p), 'avatar', p.avatar, 'foto', p.foto, 'descripcion', p.descripcion,
        'es_dueno', p.role = 'owner', 'reservable', public.reservable(p), 'activo', p.activo, 'agenda_abierta', p.agenda_abierta,
        'last_seen', case when staff then p.last_seen end,
        'horario', public.horario_de(p.id, me.barberia_id), 'telefono', case when staff then p.telefono end,
        'descanso', p.descanso_min, 'paso', p.paso_min, 'duraciones', p.duraciones)
        order by (p.role = 'owner') desc, p.nombre), '[]'::jsonb)
      from public.profiles p where public.del_equipo(p, me.barberia_id)
        and (staff or p.activo)),
    -- v2.0: el barbero no ve precios.
    'servicios', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', s.id, 'nombre', s.nombre, 'precio', case when me.role <> 'barber' then s.precio end, 'duracion', s.duracion, 'categoria', s.categoria,
        'descripcion', s.descripcion, 'foto', s.foto, 'visible', s.visible, 'orden', s.orden, 'barberos', s.barberos)
        order by s.orden, s.nombre), '[]'::jsonb)
      from public.servicios s where s.barberia_id = me.barberia_id and (staff or s.visible)),
    'ofertas', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', o.id, 'titulo', o.titulo, 'vip', o.vip, 'activa', o.activa, 'hasta', o.hasta, 'created_at', o.created_at,
        'bloqueada', o.vip and not ve_vip,
        'detalle', case when o.vip and not ve_vip then null else o.detalle end,
        'precio', case when o.vip and not ve_vip then null else o.precio end,
        'imagen', case when o.vip and not ve_vip then null else o.imagen end)
        order by o.created_at desc), '[]'::jsonb)
      from public.ofertas o where o.barberia_id = me.barberia_id
        and (staff or (o.activa and (o.hasta is null or o.hasta >= (now() at time zone public.tz())::date)))),
    'calificacion', public.nota_barberia(me.barberia_id));
end $$;

-- ---------------------------------------------------------------------
-- Calendario: horas ocupadas en un rango (cada uno ve el detalle que le corresponde)
--   dueño: todo con detalle · barbero: el detalle de las suyas (sin montos) · cliente: solo las suyas
-- ---------------------------------------------------------------------
create or replace function public.ocupacion(p_desde date, p_hasta date, p_barberia uuid default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  bid uuid;
  t0 timestamptz;
  t1 timestamptz;
  plata boolean;
begin
  perform public.liberar_vencidas();
  if public.es_gestor() and p_barberia is not null then
    select * into me from public.profiles where id = auth.uid();
    bid := p_barberia;
  else
    me := public.yo_activo();
    bid := me.barberia_id;
  end if;
  if bid is null then raise exception 'Sin barbería'; end if;
  if p_hasta < p_desde or p_hasta - p_desde > 400 then raise exception 'Rango no válido'; end if;
  t0 := (p_desde::timestamp) at time zone public.tz();
  t1 := ((p_hasta + 1)::timestamp) at time zone public.tz();
  plata := me.role <> 'barber';
  return jsonb_build_object(
    'reservas', (select coalesce(jsonb_agg(
      case when me.role in ('owner', 'admin', 'socio') or (me.role = 'barber' and r.barbero_id = me.id) or r.cliente_id = me.id then
        jsonb_build_object('id', r.id, 'barbero_id', r.barbero_id, 'inicio', r.inicio, 'fin', r.fin,
          'estado', case when r.estado = 'confirmada' then 'agendada' when r.estado = 'por_aprobar' then 'en_revision' else r.estado end,
          'mia', r.cliente_id = me.id, 'detalle', true, 'cliente_id', r.cliente_id,
          'cliente', coalesce(c.nombre, r.cliente_nombre, 'Cliente'), 'cliente_avatar', c.avatar,
          'cliente_tel', case when me.role <> 'client' then coalesce(c.telefono, r.cliente_tel) end,
          'cliente_notas', case when me.role <> 'client' then c.notas end,  -- 🌿 spa: observaciones (alergias, contraindicaciones) a la vista de la terapeuta
          'invitado', r.cliente_id is null and r.creada_por is null,
          'cliente_premium', public.is_premium(c.id),
          'servicios', case when plata then r.servicios else (select coalesce(jsonb_agg(x - 'precio'), '[]'::jsonb) from jsonb_array_elements(r.servicios) x) end,
          'total', case when plata then r.total end, 'abono', case when plata then r.abono end, 'pagado_con', r.pagado_con,
          'expira_at', r.expira_at, 'tiene_comprobante', r.comprobante is not null, 'comprobante_at', r.comprobante_at,
          'token', case when me.role <> 'client' then r.token end, 'sin_verificar', r.sin_verificar,
          'nota', r.nota, 'confirmada_at', r.confirmada_at, 'motivo', r.motivo, 'abono_destino', r.abono_destino,
          'devolucion', r.devolucion, 'reagendada', r.reagendada, 'created_at', r.created_at,
          'lista_negra', case when me.role <> 'client' then public.en_lista_negra(r.barberia_id, r.cliente_id, coalesce(c.telefono, r.cliente_tel)) end,
          'nota_cliente', case when me.role <> 'client' then public.nota_cliente(r.barberia_id, r.cliente_id, coalesce(c.telefono, r.cliente_tel)) end,
          'calificado', case when me.role <> 'client' then exists (select 1 from public.calificaciones q where q.reserva_id = r.id and q.autor = 'barberia') end)
      else jsonb_build_object('id', null, 'barbero_id', r.barbero_id, 'inicio', r.inicio, 'fin', r.fin,
          'estado', 'ocupado', 'mia', false, 'detalle', false) end order by r.inicio), '[]'::jsonb)
      from public.reservas r left join public.profiles c on c.id = r.cliente_id
      where r.barberia_id = bid and r.inicio < t1 and r.fin > t0
        and (r.estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada', 'atendida', 'no_vino')
             or (r.estado = 'anulada' and (me.role in ('owner', 'admin', 'socio') or r.barbero_id = me.id or r.cliente_id = me.id)))
        and (me.role in ('owner', 'admin', 'socio', 'barber') or r.estado not in ('atendida', 'no_vino') or r.cliente_id = me.id)),
    'bloqueos', (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'barbero_id', k.barbero_id, 'desde', k.desde,
        'hasta', k.hasta, 'motivo', case when me.role <> 'client' then k.motivo end) order by k.desde), '[]'::jsonb)
      from public.bloqueos k where k.barberia_id = bid and k.desde < t1 and k.hasta > t0));
end $$;

-- ---------------------------------------------------------------------
-- Reservar
-- ---------------------------------------------------------------------
-- Lo que le dura un servicio a un barbero (su tiempo propio o la duración del servicio).
create or replace function public.duracion_con(b public.profiles, s public.servicios) returns int
language sql immutable as $$
  select coalesce(case when (b.duraciones ->> s.id::text) ~ '^\d+$' then (b.duraciones ->> s.id::text)::int end, s.duracion)
$$;

-- El barbero (o el dueño, para sí mismo) ajusta sus tiempos desde su perfil.
create or replace function public.guardar_tiempos(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; d jsonb := '{}'::jsonb; k text; v int;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if p ? 'descanso_min' and coalesce((p ->> 'descanso_min')::int, -1) not between 0 and 180 then raise exception 'El descanso va de 0 a 180 minutos'; end if;
  if p ? 'paso_min' and coalesce((p ->> 'paso_min')::int, 0) not in (5, 10, 15, 20, 30, 45, 60, 75, 90, 120) then raise exception 'Elige cada cuánto parten tus horas'; end if;
  if jsonb_typeof(p -> 'duraciones') = 'object' then
    for k in select jsonb_object_keys(p -> 'duraciones') loop
      if nullif(p -> 'duraciones' ->> k, '') is null then continue; end if;
      v := (p -> 'duraciones' ->> k)::int;
      if v not between 5 and 480 then raise exception 'Cada servicio debe durar entre 5 y 480 minutos'; end if;
      if exists (select 1 from public.servicios where id = k::uuid and barberia_id = me.barberia_id) then d := d || jsonb_build_object(k, v); end if;
    end loop;
  end if;
  update public.profiles set
    descanso_min = case when p ? 'descanso_min' then (p ->> 'descanso_min')::int else descanso_min end,
    paso_min = case when p ? 'paso_min' then (p ->> 'paso_min')::int else paso_min end,
    duraciones = case when p ? 'duraciones' then d else duraciones end
  where id = me.id;
  return public.mi_cuenta();
end $$;

-- Valida barbero, servicios y hora; devuelve duración, total y los servicios elegidos.
create or replace function public.armar_reserva(p_barberia uuid, p_barbero uuid, p_inicio timestamptz, p_servicios uuid[], p_premium boolean)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare bar public.profiles; dur int; tot int; items jsonb;
begin
  select * into bar from public.profiles where id = p_barbero and public.del_equipo(profiles, p_barberia);
  if bar.id is null then raise exception 'Barbero no encontrado'; end if;
  if not public.reservable(bar) then
    raise exception '% no tiene la agenda abierta. Elige otro barbero o escríbele para coordinar.', public.nombre_de(bar);
  end if;
  if coalesce(cardinality(p_servicios), 0) = 0 then raise exception 'Agrega al menos un servicio'; end if;
  if cardinality(p_servicios) > 10 then raise exception 'Máximo 10 servicios'; end if;
  -- Cada barbero tiene sus tiempos: lo que le dura cada servicio (o la duración del servicio) + su descanso entre citas.
  select coalesce(sum(public.duracion_con(bar, s)), 0), coalesce(sum(s.precio), 0),
         coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'nombre', s.nombre, 'precio', s.precio, 'duracion', public.duracion_con(bar, s))), '[]'::jsonb)
    into dur, tot, items
  from unnest(p_servicios) as u(id) join public.servicios s on s.id = u.id
  where s.barberia_id = p_barberia and s.visible and (s.barberos is null or p_barbero = any(s.barberos));
  if jsonb_array_length(items) <> cardinality(p_servicios) then
    raise exception 'Algún servicio no está disponible con este barbero';
  end if;
  dur := dur + coalesce(bar.descanso_min, 0);
  if extract(epoch from p_inicio)::bigint % 300 <> 0 then raise exception 'Elige una hora del calendario'; end if;
  if p_inicio < now() + interval '1 hour' then raise exception 'Reserva con al menos 1 hora de anticipación'; end if;
  if p_inicio > now() + make_interval(days => public.limite('dias', p_premium)) then
    raise exception 'Puedes reservar hasta % días adelante%', public.limite('dias', p_premium),
      '';  -- G53: sin ofrecer Premium al cliente
  end if;
  -- v2.1: prioridad Premium. Los viernes y sábados con más de N días de anticipación son para clientes Premium (0 = sin prioridad).
  -- G53: sin Premium de cliente ya no hay prioridad (nadie queda fuera de los viernes y sábados).
  if false and public.regla('dias_prioridad') > 0 and not public.tiene('cliente', 'prioridad', p_premium)
     and extract(isodow from p_inicio at time zone public.tz()) in (5, 6)
     and (p_inicio at time zone public.tz())::date > (now() at time zone public.tz())::date + public.regla('dias_prioridad') then
    raise exception 'Los viernes y sábados con más de % días de anticipación son para clientes Premium ⭐. Elige un día más cercano.', public.regla('dias_prioridad');
  end if;
  perform public.validar_hora(p_barbero, p_inicio, p_inicio + make_interval(mins => dur), p_barberia);
  return jsonb_build_object('dur', dur, 'tot', tot, 'items', items);
end $$;

-- Reservar (cliente con cuenta).
create or replace function public.reservar(p_barbero uuid, p_inicio timestamptz, p_servicios uuid[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  b public.barberias;
  prem boolean;
  x jsonb;
  r public.reservas;
  usa_saldo boolean;
  af jsonb;
begin
  me := public.yo_activo();
  if me.role <> 'client' then raise exception 'Solo los clientes reservan desde aquí'; end if;
  if me.bloqueado then raise exception 'Tu cuenta no puede reservar. Escríbele a tu barbería.'; end if;
  select * into b from public.barberias where id = me.barberia_id;
  prem := public.is_premium(me.id);
  x := public.armar_reserva(b.id, p_barbero, p_inicio, p_servicios, prem);
  if (select count(*) from public.reservas where cliente_id = me.id and fin > now()
      and estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada')) >= public.limite('activas', prem) then
    raise exception 'Ya tienes % hora(s) activa(s)%', public.limite('activas', prem),
      case when prem then '' else '. Con Premium puedes tener hasta ' || public.limite('activas', true) || '.' end;
  end if;
  if (select count(*) from public.reservas where cliente_id = me.id and created_at > now() - interval '1 day') >= 5 then
    raise exception 'Máximo 5 reservas por día';
  end if;
  perform public.liberar_vencidas();
  -- v2.1: la barbería puede rebajar (o quitar) el abono a los clientes Premium.
  if prem and b.abono_premium is not null then b.abono := least(b.abono, b.abono_premium); end if;
  -- G53b 💳 Anti-falta: quien ya faltó paga abono (aunque sea Premium o no haya abono) y tras N faltas no reserva solo.
  af := public.bar_antifalta(b.id, me.id, me.telefono);
  if coalesce((af ->> 'bloqueado')::boolean, false) then
    raise exception 'Tienes % falta(s) sin avisar. Para reservar, escríbele a la barbería por WhatsApp.', af ->> 'faltas';
  end if;
  if (af ->> 'abono')::int > b.abono then b.abono := (af ->> 'abono')::int; end if;
  usa_saldo := b.abono = 0 or me.saldo >= b.abono;
  begin
    insert into public.reservas (barberia_id, barbero_id, cliente_id, cliente_tel, inicio, fin, servicios, total, abono, pagado_con, estado,
                                 expira_at, creada_por)
    values (b.id, p_barbero, me.id, nullif(public.tel_norm(me.telefono), ''), p_inicio, p_inicio + make_interval(mins => (x ->> 'dur')::int),
            x -> 'items', (x ->> 'tot')::int, b.abono,
            case when usa_saldo then 'saldo' end,
            case when usa_saldo then 'agendada' else 'esperando_abono' end,
            case when not usa_saldo then now() + make_interval(mins => public.regla('minutos_pago')) end,
            me.id)
    returning * into r;
  exception when exclusion_violation then
    raise exception 'Esa hora se acaba de ocupar. Elige otra 🙏';
  end;
  if usa_saldo then
    update public.profiles set saldo = saldo - b.abono where id = me.id;
    update public.reservas set confirmada_at = now() where id = r.id returning * into r;
    perform public.notificar_reserva(r);
  end if;
  return to_jsonb(r) - 'comprobante';
end $$;

-- v2.0: reservar SIN cuenta, desde el link o QR de la barbería (nombre + WhatsApp). Devuelve el link personal (token).
create or replace function public.reservar_invitado(p_codigo text, p_barbero uuid, p_inicio timestamptz, p_servicios uuid[],
                                                    p_nombre text, p_telefono text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  b public.barberias;
  x jsonb;
  r public.reservas;
  af jsonb;
  tel text := public.tel_norm(p_telefono);
  nom text := left(trim(coalesce(p_nombre, '')), 60);
begin
  select * into b from public.barberias where codigo = lower(trim(coalesce(p_codigo, '')));
  if b.id is null or exists (select 1 from public.profiles o where o.id = b.owner_id and o.suspended) then
    raise exception 'Esta barbería no está recibiendo reservas';
  end if;
  if length(nom) < 2 then raise exception 'Escribe tu nombre'; end if;
  if length(tel) < 8 then raise exception 'Escribe tu WhatsApp (ej. +56 9 1234 5678)'; end if;
  -- G53b 💳 Anti-falta (por WhatsApp): abono obligatorio para quien ya faltó; bloqueo tras N faltas.
  af := public.bar_antifalta(b.id, null, tel);
  if coalesce((af ->> 'bloqueado')::boolean, false) then
    raise exception 'Tienes % falta(s) sin avisar. Para reservar, escríbele a la barbería por WhatsApp.', af ->> 'faltas';
  end if;
  if (af ->> 'abono')::int > b.abono then b.abono := (af ->> 'abono')::int; end if;
  if b.abono > 0 and b.link_pago is null and b.datos_transferencia is null and not public.cfx_mp_neg_activo(b.owner_id) then
    raise exception 'La barbería aún no configura cómo recibir el abono. Escríbele por WhatsApp.';
  end if;
  perform public.liberar_vencidas();
  x := public.armar_reserva(b.id, p_barbero, p_inicio, p_servicios, false);
  -- Antiabuso: una hora apartada a la vez por WhatsApp, horas activas según Reglas y máximo 5 al día.
  if exists (select 1 from public.reservas where barberia_id = b.id and cliente_tel = tel and estado = 'esperando_abono' and expira_at > now()) then
    raise exception 'Ya tienes una hora esperando el abono. Termina ese pago o espera que se libere.';
  end if;
  if (select count(*) from public.reservas where barberia_id = b.id and cliente_tel = tel and fin > now()
      and estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada')) >= public.regla('activas_invitado') then
    raise exception 'Ya tienes % hora(s) activa(s) en esta barbería. Para tener más, crea tu cuenta.', public.regla('activas_invitado');
  end if;
  if (select count(*) from public.reservas where barberia_id = b.id and cliente_tel = tel and created_at > now() - interval '1 day') >= 5 then
    raise exception 'Máximo 5 reservas por día';
  end if;
  if (select count(*) from public.reservas where barberia_id = b.id and cliente_id is null and estado = 'esperando_abono' and expira_at > now()) >= public.regla('apartadas_max') then
    raise exception 'Hay muchas reservas en proceso. Intenta en unos minutos 🙏';
  end if;
  begin
    insert into public.reservas (barberia_id, barbero_id, cliente_nombre, cliente_tel, inicio, fin, servicios, total, abono, estado, expira_at,
                                 comprobante_at)
    values (b.id, p_barbero, nom, tel, p_inicio, p_inicio + make_interval(mins => (x ->> 'dur')::int), x -> 'items', (x ->> 'tot')::int, b.abono,
            case when b.abono > 0 then 'esperando_abono' else 'en_revision' end,
            case when b.abono > 0 then now() + make_interval(mins => public.regla('minutos_pago')) end,
            case when b.abono > 0 then null else now() end)
    returning * into r;
  exception when exclusion_violation then
    raise exception 'Esa hora se acaba de ocupar. Elige otra 🙏';
  end;
  if r.estado = 'en_revision' then perform public.notificar_reserva(r); end if;
  return jsonb_build_object('token', r.token, 'estado', r.estado, 'expira_at', r.expira_at);
end $$;

-- Aviso al barbero de la hora y al dueño (con alerta si el cliente está en la lista negra).
create or replace function public.notificar_reserva(r public.reservas) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.profiles; own uuid; t text; cu text; ln jsonb;
begin
  select * into c from public.profiles where id = r.cliente_id;
  select owner_id into own from public.barberias where id = r.barberia_id;
  ln := public.en_lista_negra(r.barberia_id, r.cliente_id, coalesce(c.telefono, r.cliente_tel));
  t := case when r.estado = 'en_revision' then '🧾 Revisa el abono para aceptar la hora' else '📅 Nueva reserva' end;
  cu := coalesce(public.nombre_de(c), coalesce(r.cliente_nombre, 'Cliente') || ' (sin cuenta)') || ' · ' || public.fecha_txt(r.inicio) || ' · ' ||
        coalesce((select string_agg(x ->> 'nombre', ' + ') from jsonb_array_elements(r.servicios) x), '') ||
        case when r.pagado_con = 'saldo' then ' · abono con saldo a favor' when r.mp_pago like 'flow:%' then ' · 💳 abono pagado con Webpay' when r.mp_pago is not null then ' · ⚡ abono pagado con Mercado Pago' when r.comprobante is not null then ' · 🧾 con comprobante' else '' end ||
        case when ln is not null then ' · ⚠️ LISTA NEGRA' else '' end;
  perform public.avisar(r.cliente_id, r.barbero_id, 'reserva', t, cu, 'agenda?r=' || r.id, r.id);
  if own <> r.barbero_id then perform public.avisar(r.cliente_id, own, 'reserva', t, cu, 'agenda?r=' || r.id, r.id); end if;
end $$;

-- Guarda el comprobante: el reloj se detiene y la hora queda "en revisión" (retenida) hasta que el barbero la revise.
create or replace function public.subir_comprobante(p_id uuid, p_comprobante text, p_medio text) returns public.reservas
language plpgsql security definer set search_path = '' as $$
declare r public.reservas;
begin
  select * into r from public.reservas where id = p_id for update;
  if r.estado <> 'esperando_abono' then raise exception 'Esta reserva ya no espera abono'; end if;
  if r.expira_at < now() then
    perform public.liberar_vencidas();
    raise exception 'Se pasó el tiempo y la hora se liberó. Vuelve a reservar.';
  end if;
  if coalesce(p_comprobante, '') !~ '^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$' or length(p_comprobante) > 600000 then
    raise exception 'Adjunta la foto del comprobante';
  end if;
  update public.reservas set estado = 'en_revision', pagado_con = case when p_medio = 'link' then 'link' else 'transferencia' end,
    comprobante = p_comprobante, comprobante_at = now(), expira_at = null, revision_paso = 0, revision_previa = false
  where id = r.id returning * into r;
  perform public.notificar_reserva(r);
  return r;
end $$;

-- "Ya aboné" (cliente con cuenta): con la foto del comprobante, que también llega al chat del barbero.
create or replace function public.ya_abone(p_reserva uuid, p_comprobante text, p_medio text default 'transferencia') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva and cliente_id = me.id;
  if r.id is null then raise exception 'Reserva no encontrada'; end if;
  r := public.subir_comprobante(r.id, p_comprobante, p_medio);
  insert into public.messages (sender, recipient, body, imagen, reserva_id, sistema)
  values (me.id, r.barbero_id, '🧾 Comprobante de abono (' || public.pesos(r.abono) || ') · ' || public.fecha_txt(r.inicio), p_comprobante, r.id, true);
  return to_jsonb(r) - 'comprobante';
end $$;

create or replace function public.ver_comprobante(p_reserva uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva;
  if r.id is null or not (r.cliente_id = me.id or r.barbero_id = me.id or (me.role = 'owner' and r.barberia_id = me.barberia_id)) then
    raise exception 'Sin permiso';
  end if;
  return r.comprobante;
end $$;

-- Mis horas (cliente): próximas e historial, con si el barbero vio el aviso y qué puede hacer con cada una.
create or replace function public.mis_horas() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  perform public.liberar_vencidas();
  me := public.yo_activo();
  return (select coalesce(jsonb_agg(x order by x.inicio desc), '[]'::jsonb) from (
    select r.id, r.inicio, r.fin, case when r.estado = 'confirmada' then 'agendada' when r.estado = 'por_aprobar' then 'en_revision' else r.estado end as estado,
           r.servicios, r.total, r.abono, r.pagado_con, r.expira_at, r.consultar, r.token,
           r.motivo, r.abono_destino, r.devolucion, r.sin_verificar, r.created_at, r.confirmada_at, r.comprobante_at, r.reagendada, r.barbero_id,
           public.nombre_de(p) as barbero, p.avatar as barbero_avatar, p.foto as barbero_foto,
           public.politica(r) as politica, public.reagendable(r) as reagendable,
           exists (select 1 from public.calificaciones q where q.reserva_id = r.id and q.autor = 'cliente') as calificada,
           (select max(a.visto_at) from public.avisos a where a.reserva_id = r.id and a.para = r.barbero_id) as visto_barbero
    from public.reservas r join public.profiles p on p.id = r.barbero_id
    where r.cliente_id = me.id and r.inicio > now() - interval '365 days'
    order by r.inicio desc limit 100) x);
end $$;

-- Cancelar según las reglas: devolución (primeros N min) · saldo a favor (con X horas) · pierde el abono.
create or replace function public.cancelar_reserva(r public.reservas, p_por uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare pol text := public.politica(r); dest text; own uuid; quien text;
begin
  if pol is null then raise exception 'Esta hora ya no se puede anular'; end if;
  dest := case pol when 'devolucion' then 'devolucion' when 'saldo' then 'saldo' when 'pierde' then 'perdido' end;
  update public.reservas set estado = 'anulada', anulada_at = now(), anulada_por = p_por, motivo = 'Anulada por el cliente', expira_at = null,
    abono_destino = dest, devolucion = case when dest = 'devolucion' then 'pendiente' end,
    sin_verificar = dest = 'devolucion' and r.estado in ('en_revision', 'por_aprobar'),
    saldo_hasta = case when dest = 'saldo' and r.cliente_id is null then now() + make_interval(days => public.regla('dias_saldo')) end
  where id = r.id;
  if dest = 'saldo' and r.cliente_id is not null then update public.profiles set saldo = saldo + r.abono where id = r.cliente_id; end if;
  if r.estado <> 'esperando_abono' then
    select owner_id into own from public.barberias where id = r.barberia_id;
    quien := coalesce((select public.nombre_de(p) from public.profiles p where p.id = r.cliente_id), r.cliente_nombre || ' (sin cuenta)');
    perform public.avisar(r.cliente_id, r.barbero_id, 'reserva', '❌ Hora anulada',
      quien || ' anuló su hora del ' || public.fecha_txt(r.inicio), 'agenda?r=' || r.id, r.id);
    if dest = 'devolucion' then
      -- v2.1: si el abono aún estaba en revisión, nadie confirmó que llegó: se devuelve solo si la transferencia llegó.
      perform public.avisar(r.cliente_id, own, 'reserva', '💸 Devolver abono',
        case when r.estado in ('en_revision', 'por_aprobar')
          then quien || coalesce(' (' || r.cliente_tel || ')', '') || ' anuló antes de que se aprobara su abono de ' || public.pesos(r.abono) ||
               '. Revisa tu cuenta: devuélvelo solo si la transferencia llegó. Lo marcas en Inicio.'
          else 'Devuelve ' || public.pesos(r.abono) || ' a ' || quien || coalesce(' (' || r.cliente_tel || ')', '') ||
               ': anuló dentro de los primeros ' || public.regla('minutos_devolucion') || ' minutos. Márcalo como devuelto en Inicio.' end, 'hoy', r.id);
    elsif own <> r.barbero_id then
      perform public.avisar(r.cliente_id, own, 'reserva', '❌ Hora anulada',
        quien || ' anuló su hora del ' || public.fecha_txt(r.inicio), 'agenda?r=' || r.id, r.id);
    end if;
    perform public.avisar_espera(r.barberia_id, r.barbero_id, r.inicio);
  end if;
  return jsonb_build_object('abono_destino', dest, 'abono', r.abono, 'politica', pol);
end $$;

-- Reagendar a otra hora con el mismo barbero (también una hora anulada con saldo a favor, si no tiene cuenta).
create or replace function public.reagendar_reserva(r public.reservas, p_inicio timestamptz) returns public.reservas
language plpgsql security definer set search_path = '' as $$
declare dur int := (extract(epoch from (r.fin - r.inicio)) / 60)::int; bar public.profiles; prem boolean; own uuid; quien text;
begin
  if not public.reagendable(r) then
    raise exception 'Ya no se puede reagendar (faltan menos de % horas o venció el saldo)', public.regla('horas_cancelacion');
  end if;
  select * into bar from public.profiles where id = r.barbero_id;
  if not public.reservable(bar) then raise exception '% no tiene la agenda abierta. Escríbele para coordinar.', public.nombre_de(bar); end if;
  prem := r.cliente_id is not null and public.is_premium(r.cliente_id);
  if extract(epoch from p_inicio)::bigint % 300 <> 0 then raise exception 'Elige una hora del calendario'; end if;
  if p_inicio < now() + interval '1 hour' then raise exception 'Reserva con al menos 1 hora de anticipación'; end if;
  if p_inicio > now() + make_interval(days => public.limite('dias', prem)) then
    raise exception 'Puedes reservar hasta % días adelante', public.limite('dias', prem);
  end if;
  perform public.validar_hora(r.barbero_id, p_inicio, p_inicio + make_interval(mins => dur), r.barberia_id);
  begin
    update public.reservas set inicio = p_inicio, fin = p_inicio + make_interval(mins => dur), estado = 'agendada',
      abono_destino = null, saldo_hasta = null, anulada_at = null, anulada_por = null, motivo = null,
      reagendada = reagendada + 1, recordado24 = false, recordado2 = false, confirmada_at = coalesce(confirmada_at, now())
    where id = r.id returning * into r;
  exception when exclusion_violation then raise exception 'Esa hora ya está ocupada. Elige otra 🙏';
  end;
  select owner_id into own from public.barberias where id = r.barberia_id;
  quien := coalesce((select public.nombre_de(p) from public.profiles p where p.id = r.cliente_id), r.cliente_nombre || ' (sin cuenta)');
  perform public.avisar(r.cliente_id, r.barbero_id, 'reserva', '🔁 Hora reagendada', quien || ' · ahora el ' || public.fecha_txt(p_inicio), 'agenda?r=' || r.id, r.id);
  if own <> r.barbero_id then
    perform public.avisar(r.cliente_id, own, 'reserva', '🔁 Hora reagendada', quien || ' · ahora el ' || public.fecha_txt(p_inicio), 'agenda?r=' || r.id, r.id);
  end if;
  return r;
end $$;

-- Anular (cliente con cuenta).
create or replace function public.anular_mia(p_reserva uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva and cliente_id = me.id for update;
  if r.id is null then raise exception 'Reserva no encontrada'; end if;
  return public.cancelar_reserva(r, me.id);
end $$;

create or replace function public.reagendar_mia(p_reserva uuid, p_inicio timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva and cliente_id = me.id for update;
  if r.id is null then raise exception 'Reserva no encontrada'; end if;
  r := public.reagendar_reserva(r, p_inicio);
  return to_jsonb(r) - 'comprobante';
end $$;

-- ---------------------------------------------------------------------
-- v2.0: Página de la reserva SIN cuenta (link personal r/?t=…): ver, pagar, cancelar, reagendar y calificar.
-- ---------------------------------------------------------------------
create or replace function public.reserva_por_token(p_token text) returns public.reservas
language plpgsql security definer set search_path = '' as $$
declare r public.reservas;
begin
  if length(coalesce(p_token, '')) < 30 then raise exception 'Reserva no encontrada'; end if;
  select * into r from public.reservas where token = p_token for update;
  if r.id is null then raise exception 'Reserva no encontrada'; end if;
  return r;
end $$;

create or replace function public.reserva_ver(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; b public.barberias; bar public.profiles; c public.profiles;
begin
  perform public.liberar_vencidas();
  select * into r from public.reservas where token = p_token and length(coalesce(p_token, '')) >= 30;
  if r.id is null then return null; end if;
  select * into b from public.barberias where id = r.barberia_id;
  select * into bar from public.profiles where id = r.barbero_id;
  select * into c from public.profiles where id = r.cliente_id;
  return jsonb_build_object(
    'token', r.token, 'estado', case when r.estado = 'confirmada' then 'agendada' when r.estado = 'por_aprobar' then 'en_revision' else r.estado end,
    'inicio', r.inicio, 'fin', r.fin, 'servicios', r.servicios, 'total', r.total, 'abono', r.abono, 'pagado_con', r.pagado_con,
    'expira_at', r.expira_at, 'comprobante_at', r.comprobante_at, 'motivo', r.motivo, 'abono_destino', r.abono_destino,
    'devolucion', r.devolucion, 'sin_verificar', r.sin_verificar, 'saldo_hasta', r.saldo_hasta, 'reagendada', r.reagendada, 'created_at', r.created_at,
    'nombre', coalesce(c.nombre, r.cliente_nombre), 'con_cuenta', r.cliente_id is not null,
    'politica', public.politica(r), 'reagendable', public.reagendable(r) and r.cliente_id is null,
    'calificada', exists (select 1 from public.calificaciones q where q.reserva_id = r.id and q.autor = 'cliente'),
    'google_resenas', (select b2.google_resenas from public.barberias b2 where b2.id = r.barberia_id and public.bar_tiene('resenas', b2.id)),  -- G53 ⭐
    'barbero', jsonb_build_object('id', bar.id, 'nombre', public.nombre_de(bar), 'avatar', bar.avatar, 'foto', bar.foto,
      'horario', public.horario_de(bar.id, r.barberia_id), 'reservable', public.reservable(bar), 'paso', bar.paso_min),
    'barberia', jsonb_build_object('codigo', b.codigo, 'nombre', b.nombre, 'logo', b.logo, 'color', b.color,  -- G185 c: el color del negocio sale siempre (gratis)
     
      'direccion', b.direccion, 'whatsapp', b.whatsapp, 'rubro', b.rubro,  -- 🌿 /r/ habla según el rubro
      'link_pago', case when r.estado = 'esperando_abono' then b.link_pago end,
      'mp', r.estado = 'esperando_abono' and public.cfx_mp_neg_activo(b.owner_id),
      'medios', case when r.estado = 'esperando_abono' then public.cfx_mp_neg_medios(b.owner_id) end,  -- G107
      'abono_texto', case when r.estado = 'esperando_abono' then case when b.pago_activo = 2 then b.pago2_texto else b.pago1_texto end end,
      'datos_transferencia', case when r.estado = 'esperando_abono' then b.datos_transferencia end),
    'dias_max', public.limite('dias', false));
end $$;

create or replace function public.reserva_comprobante(p_token text, p_imagen text, p_medio text default 'transferencia') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas;
begin
  r := public.reserva_por_token(p_token);
  perform public.subir_comprobante(r.id, p_imagen, p_medio);
  return public.reserva_ver(p_token);
end $$;

create or replace function public.reserva_cancelar(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; x jsonb;
begin
  r := public.reserva_por_token(p_token);
  if r.cliente_id is not null then raise exception 'Esta hora es de una cuenta: anúlala desde la app'; end if;
  x := public.cancelar_reserva(r, null);
  return x || jsonb_build_object('reserva', public.reserva_ver(p_token));
end $$;

create or replace function public.reserva_reagendar(p_token text, p_inicio timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas;
begin
  r := public.reserva_por_token(p_token);
  if r.cliente_id is not null then raise exception 'Esta hora es de una cuenta: reagéndala desde la app'; end if;
  perform public.reagendar_reserva(r, p_inicio);
  return public.reserva_ver(p_token);
end $$;

-- Calificación del cliente a la barbería (una vez por visita, después de "Atendida").
create or replace function public.calificar_visita(r public.reservas, p_estrellas int, p_comentario text) returns void
language plpgsql security definer set search_path = '' as $$
declare own uuid;
begin
  if r.estado <> 'atendida' then raise exception 'Podrás calificar cuando te atiendan'; end if;
  if coalesce(p_estrellas, 0) not between 1 and 5 then raise exception 'Elige de 1 a 5 estrellas'; end if;
  if exists (select 1 from public.calificaciones where reserva_id = r.id and autor = 'cliente') then raise exception 'Ya calificaste esta visita'; end if;
  insert into public.calificaciones (reserva_id, barberia_id, autor, cliente_id, cliente_tel, cliente_nombre, estrellas, comentario, created_by)
  values (r.id, r.barberia_id, 'cliente', r.cliente_id, r.cliente_tel,
          coalesce((select nombre from public.profiles where id = r.cliente_id), r.cliente_nombre), p_estrellas,
          left(nullif(trim(p_comentario), ''), 300), r.cliente_id);
  select owner_id into own from public.barberias where id = r.barberia_id;
  perform public.avisar(r.cliente_id, own, 'aviso', '⭐ Nueva calificación', 'Te dejaron ' || p_estrellas || ' estrella(s)', 'hoy');
end $$;

create or replace function public.reserva_calificar(p_token text, p_estrellas int, p_comentario text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas;
begin
  r := public.reserva_por_token(p_token);
  perform public.calificar_visita(r, p_estrellas, p_comentario);
  return public.reserva_ver(p_token);
end $$;

create or replace function public.calificar_barberia(p_reserva uuid, p_estrellas int, p_comentario text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva and cliente_id = me.id;
  if r.id is null then raise exception 'Reserva no encontrada'; end if;
  perform public.calificar_visita(r, p_estrellas, p_comentario);
end $$;

-- ---------------------------------------------------------------------
-- v2.0: Vista libre (sin cuenta) desde el link o QR de la barbería
-- ---------------------------------------------------------------------
create or replace function public.vista_publica(p_codigo text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.barberias; prem boolean; susp boolean;
begin
  select * into b from public.barberias where codigo = lower(trim(coalesce(p_codigo, '')));
  if b.id is null then return null; end if;
  susp := exists (select 1 from public.profiles o where o.id = b.owner_id and o.suspended);
  prem := public.barberia_premium(b.id);
  return jsonb_build_object(
    'codigo', b.codigo, 'nombre', b.nombre, 'rubro', b.rubro, 'logo', b.logo, 'color', b.color,
    'portada', case when prem then b.portada end, 'direccion', b.direccion, 'whatsapp', b.whatsapp, 'bienvenida', b.bienvenida,
    'horario', b.horario, 'abono', b.abono, 'suspendida', susp,
    'recibe', not susp and (b.abono = 0 or b.link_pago is not null or b.datos_transferencia is not null),
    'calificacion', public.nota_barberia(b.id),
    -- G53b 🖼️ Portafolio (módulo): fotos de los mejores cortes.
    'portafolio', case when public.bar_tiene('portafolio', b.id) then (select coalesce(jsonb_agg(jsonb_build_object('foto', f.foto, 'titulo', f.titulo)
        order by f.created_at desc), '[]'::jsonb) from public.bar_portafolio f where f.barberia_id = b.id) end,
    'giftcards', public.bar_tiene('giftcards', b.id),  -- 🌿 spa: /b/ destaca "Regala una experiencia"
    'registro', not susp and (select count(*) from public.profiles where barberia_id = b.id and role = 'client') < public.limite('clientes', prem),
    'dias_max', public.limite('dias', false),
    'barberos', (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', public.nombre_de(p), 'avatar', p.avatar, 'foto', p.foto,
        'descripcion', p.descripcion, 'reservable', public.reservable(p), 'horario', public.horario_de(p.id, b.id),
        'descanso', p.descanso_min, 'paso', p.paso_min, 'duraciones', p.duraciones)
        order by (p.role = 'owner') desc, p.nombre), '[]'::jsonb)
      from public.profiles p where public.del_equipo(p, b.id) and p.activo and not p.suspended),
    'servicios', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'nombre', s.nombre, 'precio', s.precio, 'duracion', s.duracion,
        'categoria', s.categoria, 'descripcion', s.descripcion, 'foto', s.foto, 'barberos', s.barberos) order by s.orden, s.nombre), '[]'::jsonb)
      from public.servicios s where s.barberia_id = b.id and s.visible),
    'ofertas', (select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'titulo', o.titulo, 'detalle', o.detalle, 'precio', o.precio,
        'imagen', o.imagen, 'hasta', o.hasta) order by o.created_at desc), '[]'::jsonb)
      from public.ofertas o where o.barberia_id = b.id and o.activa and not o.vip
        and (o.hasta is null or o.hasta >= (now() at time zone public.tz())::date)));
end $$;

-- Horas ocupadas (sin nombres) para la vista libre. p_token marca la hora propia al reagendar.
create or replace function public.ocupacion_publica(p_codigo text, p_desde date, p_hasta date, p_token text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare bid uuid; t0 timestamptz; t1 timestamptz;
begin
  select id into bid from public.barberias where codigo = lower(trim(coalesce(p_codigo, '')));
  if bid is null then raise exception 'Barbería no encontrada'; end if;
  if p_hasta < p_desde or p_hasta - p_desde > 120 then raise exception 'Rango no válido'; end if;
  perform public.liberar_vencidas();
  t0 := (p_desde::timestamp) at time zone public.tz();
  t1 := ((p_hasta + 1)::timestamp) at time zone public.tz();
  return jsonb_build_object(
    'reservas', (select coalesce(jsonb_agg(jsonb_build_object('barbero_id', r.barbero_id, 'inicio', r.inicio, 'fin', r.fin,
        'estado', 'ocupado', 'mia', r.token = p_token, 'detalle', false) order by r.inicio), '[]'::jsonb)
      from public.reservas r where r.barberia_id = bid and r.inicio < t1 and r.fin > t0
        and r.estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada')),
    'bloqueos', (select coalesce(jsonb_agg(jsonb_build_object('barbero_id', k.barbero_id, 'desde', k.desde, 'hasta', k.hasta)), '[]'::jsonb)
      from public.bloqueos k where k.barberia_id = bid and k.desde < t1 and k.hasta > t0));
end $$;

-- ---------------------------------------------------------------------
-- Acciones del equipo sobre una hora
-- ---------------------------------------------------------------------
create or replace function public.reserva_staff(p_reserva uuid) returns public.reservas
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva for update;
  if r.id is null or not ((me.role = 'owner' and r.barberia_id = me.barberia_id) or (me.role = 'barber' and r.barbero_id = me.id)) then
    raise exception 'Sin permiso sobre esta hora';
  end if;
  return r;
end $$;

-- Aprobar el abono (en revisión → agendada). Un solo paso: queda agendada y se le avisa al cliente.
create or replace function public.confirmar_hora(p_reserva uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; bname text;
begin
  r := public.reserva_staff(p_reserva);
  if not (r.estado in ('en_revision', 'por_aprobar') or (r.estado = 'agendada' and r.confirmada_at is null)) then
    raise exception 'Esta hora no está pendiente';
  end if;
  update public.reservas set estado = 'agendada', confirmada_at = now(), aprobada_por = auth.uid(), expira_at = null where id = r.id;
  select public.nombre_de(p) into bname from public.profiles p where p.id = r.barbero_id;
  perform public.avisar(auth.uid(), r.cliente_id, 'reserva', '✅ Tu hora quedó agendada',
    public.fecha_txt(r.inicio) || ' con ' || bname || '. ¡Te esperamos!', 'horas', r.id);
end $$;

-- Rechazar el comprobante (la hora se libera) o anular una hora agendada (el abono queda a favor).
create or replace function public.rechazar_hora(p_reserva uuid, p_motivo text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; dest text; revision boolean;
begin
  r := public.reserva_staff(p_reserva);
  if r.estado not in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada') then raise exception 'Esta hora ya no está activa'; end if;
  revision := r.estado in ('en_revision', 'por_aprobar');
  if revision and coalesce(trim(p_motivo), '') = '' then raise exception 'Escribe el motivo del rechazo (ej. "No llegó la transferencia")'; end if;
  dest := case when not revision and r.abono > 0 and r.pagado_con in ('link', 'transferencia', 'saldo') and r.estado <> 'esperando_abono' then 'saldo' end;
  update public.reservas set estado = 'anulada', anulada_at = now(), anulada_por = auth.uid(), expira_at = null,
    motivo = coalesce(nullif(trim(p_motivo), ''), 'Anulada por la barbería'), abono_destino = dest,
    saldo_hasta = case when dest = 'saldo' and r.cliente_id is null then now() + make_interval(days => public.regla('dias_saldo')) end
  where id = r.id;
  if dest = 'saldo' and r.cliente_id is not null then update public.profiles set saldo = saldo + r.abono where id = r.cliente_id; end if;
  perform public.avisar(auth.uid(), r.cliente_id, 'reserva', case when revision then '❌ Tu comprobante fue rechazado' else '❌ Tu hora fue anulada' end,
    public.fecha_txt(r.inicio) || coalesce(' · ' || nullif(trim(p_motivo), ''), '') ||
    case when dest = 'saldo' then '. Tu abono quedó como saldo a favor.' else '' end, 'horas', r.id);
  perform public.avisar_espera(r.barberia_id, r.barbero_id, r.inicio);
end $$;

-- El dueño marca que ya devolvió el abono.
create or replace function public.marcar_devuelto(p_reserva uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  update public.reservas set devolucion = 'devuelta', devuelta_at = now()
  where id = p_reserva and barberia_id = me.barberia_id and devolucion = 'pendiente';
  if not found then raise exception 'No hay una devolución pendiente en esta hora'; end if;
end $$;

-- v2.1: la transferencia de un abono sin verificar no llegó: no hay nada que devolver.
create or replace function public.descartar_devolucion(p_reserva uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  update public.reservas set devolucion = 'no_llego', devuelta_at = now(), abono_destino = 'perdido'
  where id = p_reserva and barberia_id = me.barberia_id and devolucion = 'pendiente' and sin_verificar returning * into r;
  if r.id is null then raise exception 'Solo se descarta una devolución cuyo abono no se alcanzó a verificar'; end if;
  perform public.avisar(me.id, r.cliente_id, 'reserva', 'Abono no recibido',
    'La barbería revisó y no le llegó tu transferencia de ' || public.pesos(r.abono) || ', así que no hay devolución. Si fue un error, escríbele.', 'horas', r.id);
end $$;

-- Marcar Atendida (pasa sola a la Caja) o No vino.
create or replace function public.marcar_hora(p_reserva uuid, p_estado text, p_medio text default 'efectivo', p_propina int default 0)
returns void language plpgsql security definer set search_path = '' as $$
declare r public.reservas; nv int; me public.profiles := public.yo();
begin
  r := public.reserva_staff(p_reserva);
  if p_estado not in ('atendida', 'no_vino') then raise exception 'Estado no válido'; end if;
  if r.estado not in ('agendada', 'confirmada', 'en_revision', 'por_aprobar', 'atendida', 'no_vino') then raise exception 'Esta hora no se puede marcar'; end if;
  if r.inicio > now() + interval '30 minutes' then raise exception 'Todavía no llega la hora'; end if;
  update public.reservas set estado = p_estado, expira_at = null, confirmada_at = coalesce(confirmada_at, now()),
    abono_destino = case when p_estado = 'no_vino' and abono > 0 and pagado_con in ('link', 'transferencia', 'saldo') then 'perdido' else abono_destino end
  where id = r.id;
  if p_estado = 'atendida' then
    insert into public.caja (barberia_id, barbero_id, reserva_id, fecha, servicio, monto, abono, medio, cliente_id, cliente_nombre, propina, created_by)
    select r.barberia_id, r.barbero_id, r.id, r.inicio,
           coalesce((select string_agg(x ->> 'nombre', ' + ') from jsonb_array_elements(r.servicios) x), 'Corte'),
           r.total, case when r.pagado_con in ('link', 'transferencia', 'saldo') then r.abono else 0 end,
           case when p_medio = 'transferencia' then 'transferencia' else 'efectivo' end,
           r.cliente_id, coalesce((select nombre from public.profiles where id = r.cliente_id), r.cliente_nombre),
           case when me.role = 'barber' then 0 else greatest(0, coalesce(p_propina, 0)) end, auth.uid()
    on conflict (reserva_id) do nothing;
  else
    delete from public.caja where reserva_id = r.id;
    select count(*) into nv from public.reservas
    where barberia_id = r.barberia_id and estado = 'no_vino'
      and ((r.cliente_id is not null and cliente_id = r.cliente_id) or (r.cliente_id is null and cliente_tel = r.cliente_tel));
    if nv >= 3 then
      perform public.avisar(null, (select owner_id from public.barberias where id = r.barberia_id), 'aviso',
        '⚠️ Cliente con ' || nv || ' "No vino"', coalesce((select nombre from public.profiles where id = r.cliente_id), r.cliente_nombre, 'Un cliente') ||
        ' ya faltó ' || nv || ' veces. Califícalo para que quede en la lista negra.', 'clientes');
    end if;
  end if;
end $$;

-- Mover una hora (otro horario u otro barbero).
create or replace function public.mover_hora(p_reserva uuid, p_barbero uuid, p_inicio timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; r public.reservas; bar public.profiles; fin_ timestamptz;
begin
  r := public.reserva_staff(p_reserva);
  me := public.yo();
  if r.estado not in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada') then raise exception 'Esta hora ya no está activa'; end if;
  select * into bar from public.profiles where id = coalesce(p_barbero, r.barbero_id) and public.del_equipo(profiles, r.barberia_id);
  if bar.id is null then raise exception 'Barbero no encontrado'; end if;
  if me.role = 'barber' and bar.id <> me.id then raise exception 'Solo el dueño puede pasar una hora a otro barbero'; end if;
  if p_inicio < now() then raise exception 'Esa hora ya pasó'; end if;
  fin_ := p_inicio + (r.fin - r.inicio);
  begin
    update public.reservas set barbero_id = bar.id, inicio = p_inicio, fin = fin_, recordado24 = false, recordado2 = false where id = r.id;
  exception when exclusion_violation then raise exception 'Esa hora ya está ocupada';
  end;
  perform public.avisar(auth.uid(), r.cliente_id, 'reserva', '🔁 Tu hora cambió',
    'Ahora es el ' || public.fecha_txt(p_inicio) || ' con ' || public.nombre_de(bar) || '.', 'horas', r.id);
end $$;

-- Hora creada por el equipo (cliente que escribió, llamó o llegó). Sin restricciones de horario. Queda agendada.
drop function if exists public.crear_hora(uuid, timestamptz, uuid[], uuid, text, int, text);
create or replace function public.crear_hora(p_barbero uuid, p_inicio timestamptz, p_servicios uuid[], p_cliente uuid,
                                             p_nombre text default null, p_minutos int default null, p_nota text default null,
                                             p_telefono text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare me public.profiles; bar public.profiles; c public.profiles; dur int; tot int; items jsonb; r public.reservas;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  select * into bar from public.profiles where id = p_barbero and public.del_equipo(profiles, me.barberia_id);
  if bar.id is null then raise exception 'Barbero no encontrado'; end if;
  if me.role = 'barber' and bar.id <> me.id then raise exception 'Solo puedes agendar en tu calendario'; end if;
  if p_cliente is not null then
    select * into c from public.profiles where id = p_cliente and barberia_id = me.barberia_id and role = 'client';
    if c.id is null then raise exception 'Cliente no encontrado'; end if;
  elsif coalesce(trim(p_nombre), '') = '' then raise exception 'Elige un cliente o escribe un nombre';
  end if;
  select coalesce(sum(public.duracion_con(bar, s)), 0), coalesce(sum(s.precio), 0),
         coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'nombre', s.nombre, 'precio', s.precio, 'duracion', public.duracion_con(bar, s))), '[]'::jsonb)
    into dur, tot, items
  from unnest(coalesce(p_servicios, '{}')) as u(id) join public.servicios s on s.id = u.id where s.barberia_id = me.barberia_id;
  dur := coalesce(nullif(p_minutos, 0), nullif(dur, 0) + coalesce(bar.descanso_min, 0), 30);
  if dur not between 5 and 480 then raise exception 'Duración no válida'; end if;
  begin
    insert into public.reservas (barberia_id, barbero_id, cliente_id, cliente_nombre, cliente_tel, inicio, fin, servicios, total, abono,
                                 pagado_con, estado, confirmada_at, creada_por, nota)
    values (me.barberia_id, bar.id, c.id, case when c.id is null then left(trim(p_nombre), 60) end,
            nullif(public.tel_norm(coalesce(c.telefono, p_telefono)), ''), p_inicio,
            p_inicio + make_interval(mins => dur), items, tot, 0, 'interno', 'agendada', now(), me.id, left(p_nota, 200))
    returning * into r;
  exception when exclusion_violation then raise exception 'Esa hora ya está ocupada';
  end;
  if c.id is not null then
    perform public.avisar(me.id, c.id, 'reserva', '📅 Te agendamos una hora',
      public.fecha_txt(p_inicio) || ' con ' || public.nombre_de(bar) || '. ¡Te esperamos!', 'horas', r.id);
  end if;
  return to_jsonb(r) - 'comprobante';
end $$;

-- Calificar al cliente (una vez por visita, después de Atendida o No vino). Con 2 estrellas o menos entra a la lista negra.
create or replace function public.calificar_cliente(p_reserva uuid, p_estrellas int, p_motivo text default null, p_comentario text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; c public.profiles; me public.profiles := public.yo(); tel text;
begin
  r := public.reserva_staff(p_reserva);
  if r.estado not in ('atendida', 'no_vino') then raise exception 'Califica después de marcar Atendida o No vino'; end if;
  if coalesce(p_estrellas, 0) not between 1 and 5 then raise exception 'Elige de 1 a 5 estrellas'; end if;
  if r.cliente_id is null and coalesce(r.cliente_tel, '') = '' then raise exception 'Esta hora no tiene un cliente para calificar'; end if;
  if exists (select 1 from public.calificaciones where reserva_id = r.id and autor = 'barberia') then raise exception 'Ya calificaste esta visita'; end if;
  select * into c from public.profiles where id = r.cliente_id;
  tel := nullif(public.tel_norm(coalesce(c.telefono, r.cliente_tel)), '');
  insert into public.calificaciones (reserva_id, barberia_id, autor, cliente_id, cliente_tel, cliente_nombre, estrellas, motivo, comentario, created_by)
  values (r.id, r.barberia_id, 'barberia', r.cliente_id, tel, coalesce(c.nombre, r.cliente_nombre), p_estrellas,
          left(nullif(trim(p_motivo), ''), 60), left(nullif(trim(p_comentario), ''), 300), me.id);
  if p_estrellas <= public.regla('estrellas_lista_negra') and public.en_lista_negra(r.barberia_id, r.cliente_id, tel) is null then
    insert into public.lista_negra (barberia_id, cliente_id, tel, nombre, motivo, agregado_por)
    values (r.barberia_id, r.cliente_id, tel, coalesce(c.nombre, r.cliente_nombre),
            coalesce(nullif(trim(p_motivo), ''), p_estrellas || ' estrella(s)') || coalesce(' · ' || nullif(trim(p_comentario), ''), ''), me.id);
  end if;
end $$;

create or replace function public.ver_lista_negra() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'cliente_id', l.cliente_id, 'nombre', coalesce(c.nombre, l.nombre),
      'tel', coalesce(c.telefono, l.tel), 'motivo', l.motivo, 'desde', l.created_at, 'por', public.nombre_de(a),
      'nota', public.nota_cliente(l.barberia_id, l.cliente_id, coalesce(c.telefono, l.tel))) order by l.created_at desc), '[]'::jsonb)
    from public.lista_negra l left join public.profiles c on c.id = l.cliente_id left join public.profiles a on a.id = l.agregado_por
    where l.barberia_id = me.barberia_id and l.activo);
end $$;

create or replace function public.quitar_lista_negra(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño saca a alguien de la lista negra'; end if;
  update public.lista_negra set activo = false, quitado_por = me.id, quitado_at = now()
  where id = p_id and barberia_id = me.barberia_id and activo;
end $$;

-- Calificaciones recibidas (dueño): promedio y comentarios.
create or replace function public.mis_calificaciones() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  return jsonb_build_object('nota', public.nota_barberia(me.barberia_id),
    'ultimas', (select coalesce(jsonb_agg(jsonb_build_object('estrellas', q.estrellas, 'comentario', q.comentario, 'nombre', q.cliente_nombre,
        'created_at', q.created_at) order by q.created_at desc), '[]'::jsonb)
      from (select * from public.calificaciones where barberia_id = me.barberia_id and autor = 'cliente' order by created_at desc limit 50) q));
end $$;

-- Lo urgente para el Inicio de la barbería: abonos por revisar y devoluciones pendientes (dueño).
create or replace function public.mis_pendientes() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  return jsonb_build_object(
    'revision', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'inicio', r.inicio, 'fin', r.fin, 'barbero_id', r.barbero_id,
        'cliente', coalesce(c.nombre, r.cliente_nombre, 'Cliente'), 'cliente_id', r.cliente_id, 'cliente_tel', coalesce(c.telefono, r.cliente_tel),
        'invitado', r.cliente_id is null, 'cliente_premium', public.is_premium(c.id),
        'servicios', (select coalesce(jsonb_agg(x - 'precio'), '[]'::jsonb) from jsonb_array_elements(r.servicios) x),
        'abono', case when me.role = 'owner' then r.abono end, 'pagado_con', r.pagado_con, 'comprobante_at', r.comprobante_at,
        'tiene_comprobante', r.comprobante is not null, 'token', r.token,
        'lista_negra', public.en_lista_negra(r.barberia_id, r.cliente_id, coalesce(c.telefono, r.cliente_tel)),
        'nota_cliente', public.nota_cliente(r.barberia_id, r.cliente_id, coalesce(c.telefono, r.cliente_tel))) order by r.inicio), '[]'::jsonb)
      from public.reservas r left join public.profiles c on c.id = r.cliente_id
      where r.barberia_id = me.barberia_id and r.estado in ('en_revision', 'por_aprobar') and (me.role = 'owner' or r.barbero_id = me.id)),
    'devoluciones', case when me.role = 'owner' then (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'inicio', r.inicio,
        'cliente', coalesce(c.nombre, r.cliente_nombre, 'Cliente'), 'cliente_tel', coalesce(c.telefono, r.cliente_tel), 'abono', r.abono,
        'anulada_at', r.anulada_at, 'pagado_con', r.pagado_con, 'tiene_comprobante', r.comprobante is not null,
        'sin_verificar', r.sin_verificar, 'invitado', r.cliente_id is null, 'token', r.token) order by r.anulada_at), '[]'::jsonb)
      from public.reservas r left join public.profiles c on c.id = r.cliente_id
      where r.barberia_id = me.barberia_id and r.devolucion = 'pendiente') else '[]'::jsonb end);
end $$;

-- Recordar al barbero (y luego al dueño) los comprobantes que esperan revisión.
create or replace function public.recordar_revisiones() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; m int := public.regla('minutos_recordar_revision'); own uuid; quien text; ln jsonb;
begin
  for r in select * from public.reservas where estado = 'en_revision' loop
    select owner_id into own from public.barberias where id = r.barberia_id;
    quien := coalesce((select public.nombre_de(p) from public.profiles p where p.id = r.cliente_id), r.cliente_nombre || ' (sin cuenta)');
    -- La hora ya pasó hace 24 h sin revisión: el abono queda a favor del cliente (no pierde su plata).
    if r.inicio < now() - interval '24 hours' then
      update public.reservas set estado = 'anulada', anulada_at = now(), motivo = 'La barbería no revisó el comprobante a tiempo',
        abono_destino = case when abono > 0 then 'saldo' end,
        saldo_hasta = case when abono > 0 and cliente_id is null then now() + make_interval(days => public.regla('dias_saldo')) end
      where id = r.id;
      if r.abono > 0 and r.cliente_id is not null then update public.profiles set saldo = saldo + r.abono where id = r.cliente_id; end if;
      perform public.avisar(null, r.cliente_id, 'reserva', 'Tu abono quedó a favor',
        'La barbería no alcanzó a revisar tu comprobante del ' || public.fecha_txt(r.inicio) || '. Tu abono quedó como saldo a favor.', 'horas', r.id);
      perform public.avisar(null, own, 'reserva', '⚠️ Comprobante sin revisar', quien || ' · ' || public.fecha_txt(r.inicio) ||
        ': pasaron 24 h sin revisión y su abono quedó como saldo a favor.', 'agenda?r=' || r.id, r.id);
      n := n + 1;
      continue;
    end if;
    if r.revision_paso = 0 and r.comprobante_at < now() - make_interval(mins => m) then
      perform public.avisar(null, r.barbero_id, 'reserva', '🧾 Tienes un abono por revisar',
        quien || ' · ' || public.fecha_txt(r.inicio) || '. Revisa que llegó la transferencia y aprueba la hora.', 'agenda?r=' || r.id, r.id);
      update public.reservas set revision_paso = 1 where id = r.id;
      n := n + 1;
    elsif r.revision_paso = 1 and r.comprobante_at < now() - make_interval(mins => m * 2) then
      if own <> r.barbero_id then
        perform public.avisar(null, own, 'reserva', '🧾 Abono sin revisar', quien || ' · ' || public.fecha_txt(r.inicio) ||
          ' sigue esperando revisión de ' || (select public.nombre_de(p) from public.profiles p where p.id = r.barbero_id) || '.', 'agenda?r=' || r.id, r.id);
      else
        perform public.avisar(null, r.barbero_id, 'reserva', '🧾 Abono sin revisar', quien || ' · ' || public.fecha_txt(r.inicio) ||
          ' sigue esperando que apruebes su hora.', 'agenda?r=' || r.id, r.id);
      end if;
      update public.reservas set revision_paso = 2 where id = r.id;
      n := n + 1;
    end if;
    if not r.revision_previa and r.inicio between now() and now() + interval '1 hour' then
      perform public.avisar(null, r.barbero_id, 'reserva', '⏰ Hora en 1 hora sin aprobar',
        quien || ' llega a las ' || to_char(r.inicio at time zone public.tz(), 'HH24:MI') || ' y su abono sigue en revisión.', 'agenda?r=' || r.id, r.id);
      update public.reservas set revision_previa = true where id = r.id;
      n := n + 1;
    end if;
  end loop;
  return n;
end $$;

-- Historial de avisos de una hora (quién lo vio y cuándo).
create or replace function public.avisos_de_reserva(p_reserva uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; r public.reservas;
begin
  me := public.yo_activo();
  select * into r from public.reservas where id = p_reserva;
  if r.id is null or not (r.cliente_id = me.id or r.barbero_id = me.id or (me.role = 'owner' and r.barberia_id = me.barberia_id)) then
    raise exception 'Sin permiso';
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('titulo', a.titulo, 'para', public.nombre_de(p), 'created_at', a.created_at,
            'recibido', a.push = 'enviado' or a.entregado_at is not null, 'visto_at', a.visto_at) order by a.created_at), '[]'::jsonb)
          from public.avisos a join public.profiles p on p.id = a.para where a.reserva_id = r.id);
end $$;

-- Bloqueos de horario (feriados, vacaciones, "hoy salgo antes").
create or replace function public.guardar_bloqueo(p_desde timestamptz, p_hasta timestamptz, p_barbero uuid, p_motivo text) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if me.role = 'barber' and p_barbero is distinct from me.id then raise exception 'Solo puedes bloquear tu calendario'; end if;
  if p_barbero is not null and not exists (select 1 from public.profiles where id = p_barbero and public.del_equipo(profiles, me.barberia_id)) then
    raise exception 'Barbero no encontrado';
  end if;
  if p_hasta <= p_desde or p_hasta - p_desde > interval '90 days' then raise exception 'Rango no válido'; end if;
  insert into public.bloqueos (barberia_id, barbero_id, desde, hasta, motivo, created_by)
  values (me.barberia_id, p_barbero, p_desde, p_hasta, left(p_motivo, 80), me.id);
end $$;

create or replace function public.borrar_bloqueo(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  delete from public.bloqueos where id = p_id and barberia_id = me.barberia_id
    and (me.role = 'owner' or (me.role = 'barber' and barbero_id = me.id));
end $$;

-- ---------------------------------------------------------------------
-- Caja de cortes
-- ---------------------------------------------------------------------
create table if not exists public.caja (
  id              uuid primary key default gen_random_uuid(),
  barberia_id     uuid not null references public.barberias (id) on delete cascade,
  barbero_id      uuid not null references public.profiles (id) on delete cascade,
  reserva_id      uuid unique references public.reservas (id) on delete set null,
  fecha           timestamptz not null default now(),
  servicio        text not null,
  monto           int not null check (monto between 0 and 10000000),
  abono           int not null default 0,
  medio           text not null default 'efectivo' check (medio in ('efectivo', 'transferencia')),
  cliente_id      uuid references public.profiles (id) on delete set null,
  cliente_nombre  text,
  propina         int not null default 0,
  nota            text,
  created_by      uuid,
  created_at      timestamptz not null default now()
);
create index if not exists caja_idx on public.caja (barberia_id, fecha desc);
create index if not exists caja_barbero_idx on public.caja (barbero_id, fecha desc);
alter table public.caja enable row level security;

create or replace function public.anotar_corte(p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; bar uuid := coalesce(nullif(p ->> 'barbero_id', '')::uuid, auth.uid()); cli uuid := nullif(p ->> 'cliente_id', '')::uuid;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if me.role = 'barber' and bar <> me.id then raise exception 'Solo tu caja'; end if;
  if not exists (select 1 from public.profiles where id = bar and public.del_equipo(profiles, me.barberia_id)) then
    raise exception 'Barbero no encontrado';
  end if;
  if cli is not null and not exists (select 1 from public.profiles where id = cli and barberia_id = me.barberia_id) then cli := null; end if;
  -- v2.0: el barbero no ve ni escribe montos: el precio sale del servicio elegido (o lo completa el dueño).
  if me.role = 'barber' then
    if nullif(p ->> 'servicio_id', '') is not null then
      select p || jsonb_build_object('servicio', s.nombre, 'monto', s.precio) into p from public.servicios s
      where s.id = (p ->> 'servicio_id')::uuid and s.barberia_id = me.barberia_id;
    end if;
    if nullif(p ->> 'id', '') is not null then
      p := p || jsonb_build_object('monto', coalesce((select case when nullif(p ->> 'servicio_id', '') is null then k.monto end
             from public.caja k where k.id = (p ->> 'id')::uuid), (p ->> 'monto')::int, 0),
             'propina', (select k.propina from public.caja k where k.id = (p ->> 'id')::uuid));
    else
      p := p || jsonb_build_object('monto', case when nullif(p ->> 'servicio_id', '') is not null then coalesce((p ->> 'monto')::int, 0) else 0 end,
                                   'propina', 0);
    end if;
  end if;
  if coalesce(trim(p ->> 'servicio'), '') = '' then raise exception 'Falta el servicio'; end if;
  if coalesce((p ->> 'monto')::int, -1) < 0 then raise exception 'Falta el monto'; end if;
  if nullif(p ->> 'id', '') is not null then
    update public.caja set servicio = left(trim(p ->> 'servicio'), 80), monto = (p ->> 'monto')::int,
      medio = case when p ->> 'medio' = 'transferencia' then 'transferencia' else 'efectivo' end,
      cliente_id = cli, cliente_nombre = coalesce(left(nullif(trim(p ->> 'cliente_nombre'), ''), 60), (select nombre from public.profiles where id = cli)),
      propina = greatest(0, coalesce((p ->> 'propina')::int, 0)), nota = left(p ->> 'nota', 200)
    where id = (p ->> 'id')::uuid and barberia_id = me.barberia_id and (me.role = 'owner' or barbero_id = me.id);
  else
    insert into public.caja (barberia_id, barbero_id, fecha, servicio, monto, medio, cliente_id, cliente_nombre, propina, nota, created_by)
    values (me.barberia_id, bar, coalesce(nullif(p ->> 'fecha', '')::timestamptz, now()), left(trim(p ->> 'servicio'), 80), (p ->> 'monto')::int,
            case when p ->> 'medio' = 'transferencia' then 'transferencia' else 'efectivo' end, cli,
            coalesce(left(nullif(trim(p ->> 'cliente_nombre'), ''), 60), (select nombre from public.profiles where id = cli)),
            greatest(0, coalesce((p ->> 'propina')::int, 0)), left(p ->> 'nota', 200), me.id);
  end if;
end $$;

create or replace function public.borrar_corte(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  delete from public.caja where id = p_id and barberia_id = me.barberia_id and (me.role = 'owner' or barbero_id = me.id);
end $$;

-- Free: solo el día de hoy. Premium: cualquier rango y (dueño) todos los barberos.
create or replace function public.ver_caja(p_desde date, p_hasta date, p_barbero uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; prem boolean; hoy date := (now() at time zone public.tz())::date; quien uuid;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  prem := public.tiene('barberia', 'caja_reportes', public.barberia_premium(me.barberia_id));
  if not prem and (p_desde <> hoy or p_hasta <> hoy) then raise exception 'Los reportes de caja son Premium ⭐'; end if;
  if me.role = 'barber' then quien := me.id;
  elsif p_barbero is null and not prem then quien := me.id;
  else quien := p_barbero; end if;
  -- v2.0: el barbero ve sus cortes, sin montos.
  return (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'barbero_id', k.barbero_id, 'barbero', public.nombre_de(p),
      'fecha', k.fecha, 'servicio', k.servicio, 'medio', k.medio, 'cliente_id', k.cliente_id, 'cliente', k.cliente_nombre, 'nota', k.nota,
      'reserva_id', k.reserva_id)
      || case when me.role = 'barber' then '{}'::jsonb else jsonb_build_object('monto', k.monto, 'abono', k.abono, 'propina', k.propina) end
      order by k.fecha desc), '[]'::jsonb)
    from public.caja k join public.profiles p on p.id = k.barbero_id
    where k.barberia_id = me.barberia_id and (quien is null or k.barbero_id = quien)
      and (k.fecha at time zone public.tz())::date between p_desde and p_hasta);
end $$;

-- ---------------------------------------------------------------------
-- Ajustes de la barbería (dueño), equipo, servicios y ofertas
-- ---------------------------------------------------------------------
create or replace function public.horario_valido(h jsonb) returns boolean
language plpgsql immutable as $$
declare d jsonb;
begin
  if jsonb_typeof(h) <> 'array' or jsonb_array_length(h) <> 7 then return false; end if;
  for d in select * from jsonb_array_elements(h) loop
    if coalesce(d ->> 'e', '') not in ('a', 'c', 'x') then return false; end if;
    if d ->> 'e' <> 'x' then
      if (d ->> 'i') !~ '^\d\d:\d\d$' or (d ->> 'f') !~ '^\d\d:\d\d$' or (d ->> 'i') >= (d ->> 'f') then return false; end if;
      if coalesce(d ->> 'ci', '') <> '' and ((d ->> 'ci') !~ '^\d\d:\d\d$' or (d ->> 'cf') !~ '^\d\d:\d\d$' or (d ->> 'ci') >= (d ->> 'cf')) then
        return false;
      end if;
    end if;
  end loop;
  return true;
end $$;

create or replace function public.img_ok(t text, maxlen int) returns boolean
language plpgsql immutable as $$
begin -- G122: o una foto de la nube (Storage, núcleo fotos.sql)
  return t is null or t = '' or (t ~ '^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$' and length(t) <= maxlen) or public.cfx_foto_nube(t);
end $$;

create or replace function public.guardar_barberia(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem boolean;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  prem := public.is_premium(me.id);
  if p ? 'horario' and not public.horario_valido(p -> 'horario') then raise exception 'Horario no válido'; end if;
  if not public.img_ok(p ->> 'logo', 30000) or not public.img_ok(p ->> 'portada', 420000) then raise exception 'Imagen muy pesada'; end if;
  if coalesce(p ->> 'link_pago', '') <> '' and p ->> 'link_pago' !~* '^https://' then raise exception 'El link de pago debe empezar con https://'; end if;
  if coalesce(trim(p ->> 'google_resenas'), '') <> '' and trim(p ->> 'google_resenas') !~ '^https://[^ <>"]+$' then raise exception 'El link de Google debe empezar con https://'; end if;
  -- v1.4: dos links de pago; el activo pasa a ser el abono y el link que ven los clientes.
  if p ? 'pagos' then
    if coalesce(p -> 'pagos' ->> 'activo', '1') not in ('1', '2') then raise exception 'Elige el link 1 o el 2'; end if;
    if coalesce(p -> 'pagos' -> 'p1' ->> 'link', '') <> '' and p -> 'pagos' -> 'p1' ->> 'link' !~* '^https://' then raise exception 'El link 1 debe empezar con https://'; end if;
    if coalesce(p -> 'pagos' -> 'p2' ->> 'link', '') <> '' and p -> 'pagos' -> 'p2' ->> 'link' !~* '^https://' then raise exception 'El link 2 debe empezar con https://'; end if;
    if (p -> 'pagos' ->> 'activo') = '2' and nullif(p -> 'pagos' -> 'p2' ->> 'monto', '') is null then raise exception 'Pon el monto del link 2 antes de activarlo'; end if;
    update public.barberias set
      pago1_monto = greatest(0, least(100000, coalesce(nullif(p -> 'pagos' -> 'p1' ->> 'monto', '')::int, pago1_monto, abono))),
      pago1_link = nullif(trim(p -> 'pagos' -> 'p1' ->> 'link'), ''),
      pago2_monto = greatest(0, least(100000, nullif(p -> 'pagos' -> 'p2' ->> 'monto', '')::int)),
      pago2_link = nullif(trim(p -> 'pagos' -> 'p2' ->> 'link'), ''),
      pago1_texto = left(nullif(trim(p -> 'pagos' -> 'p1' ->> 'texto'), ''), 120),
      pago2_texto = left(nullif(trim(p -> 'pagos' -> 'p2' ->> 'texto'), ''), 120),
      pago_activo = coalesce((p -> 'pagos' ->> 'activo')::smallint, 1)
    where id = me.barberia_id;
    update public.barberias set
      abono = case when pago_activo = 2 then coalesce(pago2_monto, 0) else coalesce(pago1_monto, 0) end,
      link_pago = case when pago_activo = 2 then pago2_link else pago1_link end
    where id = me.barberia_id;
    p := p - 'abono' - 'link_pago';
  end if;
  if (coalesce(p ->> 'color', '') <> '' or coalesce(p ->> 'portada', '') <> '') and not public.tiene('barberia', 'colores', prem) then
    raise exception 'Colores y portada son Premium ⭐';
  end if;
  -- v2.1: comisión y sellos según el plan (opción sí/no); cumpleaños también.
  if ((p ? 'comision' and (p ->> 'comision')::int is distinct from (select comision from public.barberias where id = me.barberia_id))
      or (p ? 'sellos_meta' and (p ->> 'sellos_meta')::int is distinct from (select sellos_meta from public.barberias where id = me.barberia_id)))
     and not public.tiene('barberia', 'comisiones', prem) then
    raise exception 'Comisiones y sellos son Premium ⭐';
  end if;
  if coalesce(trim(p ->> 'regalo_cumple'), '') <> '' and not public.bar_tiene('cumpleanos', me.barberia_id) then
    raise exception 'El regalo de cumpleaños es Premium ⭐';
  end if;
  if p ? 'abono_premium' and nullif(p ->> 'abono_premium', '') is not null and (p ->> 'abono_premium')::int not between 0 and 100000 then
    raise exception 'Abono Premium no válido';
  end if;
  -- G53b 💳 Anti-falta (módulo): abono para quien ya faltó y bloqueo tras N faltas.
  if (coalesce(nullif(p ->> 'antifalta_abono', '')::int, 0) > 0 or coalesce(nullif(p ->> 'antifalta_faltas', '')::int, 0) > 0)
     and not public.bar_tiene('antifalta', me.barberia_id) then
    raise exception 'Anti-falta es un módulo 🧩: actívalo en Más → Módulos';
  end if;
  if coalesce(nullif(p ->> 'antifalta_abono', '')::int, 0) > 0
     and (select link_pago is null and datos_transferencia is null from public.barberias where id = me.barberia_id) then
    raise exception 'Para pedir abono, primero pon tu link de pago o tus datos de transferencia (Más → Links de pago)';
  end if;
  update public.barberias set
    nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 80), nombre),
    direccion = case when p ? 'direccion' then left(nullif(trim(p ->> 'direccion'), ''), 160) else direccion end,
    whatsapp = case when p ? 'whatsapp' then nullif(regexp_replace(coalesce(p ->> 'whatsapp', ''), '[^0-9+]', '', 'g'), '') else whatsapp end,
    abono = case when p ? 'abono' then greatest(0, least(100000, (p ->> 'abono')::int)) else abono end,
    link_pago = case when p ? 'link_pago' then nullif(trim(p ->> 'link_pago'), '') else link_pago end,
    datos_transferencia = case when p ? 'datos_transferencia' then left(nullif(trim(p ->> 'datos_transferencia'), ''), 400) else datos_transferencia end,
    bienvenida = case when p ? 'bienvenida' then left(nullif(trim(p ->> 'bienvenida'), ''), 300) else bienvenida end,
    horario = case when p ? 'horario' then p -> 'horario' else horario end,
    logo = case when p ? 'logo' then nullif(p ->> 'logo', '') else logo end,
    color = case when p ? 'color' then nullif(p ->> 'color', '') else color end,
    portada = case when p ? 'portada' then nullif(p ->> 'portada', '') else portada end,
    comision = case when p ? 'comision' then greatest(0, least(100, (p ->> 'comision')::int)) else comision end,
    sellos_meta = case when p ? 'sellos_meta' then greatest(3, least(30, (p ->> 'sellos_meta')::int)) else sellos_meta end,
    barberos_crean_clientes = case when p ? 'barberos_crean_clientes' then coalesce((p ->> 'barberos_crean_clientes')::boolean, true) else barberos_crean_clientes end,
    abono_premium = case when p ? 'abono_premium' then nullif(p ->> 'abono_premium', '')::int else abono_premium end,
    google_resenas = case when p ? 'google_resenas' then left(nullif(trim(p ->> 'google_resenas'), ''), 300) else google_resenas end,
    antifalta_abono = case when p ? 'antifalta_abono' then greatest(0, least(100000, coalesce(nullif(p ->> 'antifalta_abono', '')::int, 0))) else antifalta_abono end,
    antifalta_faltas = case when p ? 'antifalta_faltas' then greatest(0, least(20, coalesce(nullif(p ->> 'antifalta_faltas', '')::int, 0))) else antifalta_faltas end,
    regalo_cumple = case when p ? 'regalo_cumple' then left(nullif(trim(p ->> 'regalo_cumple'), ''), 120) else regalo_cumple end,
    mensaje_volver = case when p ? 'mensaje_volver' then left(nullif(trim(p ->> 'mensaje_volver'), ''), 300) else mensaje_volver end
  where id = me.barberia_id;
  return public.mi_cuenta();
end $$;

-- Abrir / cerrar ("agenda llena") la agenda a clientes: cada barbero la suya; el dueño, la de cualquiera de su equipo.
drop function if exists public.set_agenda_abierta(boolean);
create or replace function public.set_agenda_abierta(p_abierta boolean, p_barbero uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; quien uuid;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  quien := coalesce(p_barbero, me.id);
  if quien <> me.id and me.role <> 'owner' then raise exception 'Solo el dueño puede cambiar la agenda de otro barbero'; end if;
  update public.profiles set agenda_abierta = coalesce(p_abierta, false)
  where id = quien and public.del_equipo(profiles, me.barberia_id);
  if not found then raise exception 'Barbero no encontrado'; end if;
end $$;

-- Mi perfil (todos).
create or replace function public.guardar_perfil(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem boolean;
begin
  me := public.yo_activo();
  prem := case when me.role in ('admin', 'socio') then true when public.es_staff(me) then public.tiene('barberia', 'colores', public.barberia_premium(me.barberia_id))
               else true end;  -- G53: los clientes no pagan: todos los colores
  if not public.img_ok(p ->> 'foto', 40000) then raise exception 'Foto muy pesada'; end if;
  -- v1.3: Free elige entre 4 colores conocidos; Premium, cualquier color (también uno personalizado).
  if coalesce(p ->> 'color', '') <> '' then
    if (p ->> 'color') !~* '^#[0-9a-f]{6}$' then raise exception 'Color no válido'; end if;
    if not prem and lower(p ->> 'color') not in ('#b07d2b', '#18181b', '#1d4ed8', '#15803d') then
      raise exception 'Todos los colores y el color personalizado son Premium ⭐';
    end if;
  end if;
  if p ? 'favorito' and nullif(p ->> 'favorito', '') is not null then
    -- G53: barbero favorito gratis para todos los clientes.
    if not exists (select 1 from public.profiles where id = (p ->> 'favorito')::uuid and public.del_equipo(profiles, me.barberia_id)) then
      raise exception 'Barbero no encontrado';
    end if;
  end if;
  update public.profiles set
    nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 80), nombre),
    telefono = case when p ? 'telefono' then nullif(regexp_replace(coalesce(p ->> 'telefono', ''), '[^0-9+]', '', 'g'), '') else telefono end,
    avatar = case when p ? 'avatar' then coalesce(left(nullif(p ->> 'avatar', ''), 8), '🙂') else avatar end,
    foto = case when p ? 'foto' then nullif(p ->> 'foto', '') else foto end,
    color = case when p ? 'color' then nullif(p ->> 'color', '') else color end,
    cumple = case when p ? 'cumple' then nullif(p ->> 'cumple', '')::date else cumple end,
    descripcion = case when p ? 'descripcion' and public.es_staff(me) then left(nullif(trim(p ->> 'descripcion'), ''), 200) else descripcion end,
    favorito = case when p ? 'favorito' then nullif(p ->> 'favorito', '')::uuid else favorito end,
    tour_visto = case when p ? 'tour_visto' then coalesce((p ->> 'tour_visto')::boolean, tour_visto) else tour_visto end
  where id = me.id;
  return public.mi_cuenta();
end $$;

-- Equipo (dueño): activar/desactivar, y en Premium editar perfil y horario propio de cada barbero.
create or replace function public.guardar_barbero(p_id uuid, p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem boolean;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  if not exists (select 1 from public.profiles where id = p_id and barberia_id = me.barberia_id and role in ('barber', 'owner')) then
    raise exception 'Barbero no encontrado';
  end if;
  prem := public.is_premium(me.id);
  if (p ? 'nombre' or p ? 'foto' or p ? 'descripcion') and not public.tiene('barberia', 'editar_barberos', prem) and p_id <> me.id then
    raise exception 'Editar el perfil y horario de tus barberos es Premium ⭐';
  end if;
  if p ? 'horario' and p -> 'horario' <> 'null'::jsonb and not public.horario_valido(p -> 'horario') then raise exception 'Horario no válido'; end if;
  if p ? 'horario' and p -> 'horario' <> 'null'::jsonb and not public.tiene('barberia', 'horario_barbero', prem) then raise exception 'Horario por barbero es Premium ⭐'; end if;
  if not public.img_ok(p ->> 'foto', 40000) then raise exception 'Foto muy pesada'; end if;
  update public.profiles set
    activo = case when p ? 'activo' and role = 'barber' then coalesce((p ->> 'activo')::boolean, activo) else activo end,
    nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 80), nombre),
    foto = case when p ? 'foto' then nullif(p ->> 'foto', '') else foto end,
    descripcion = case when p ? 'descripcion' then left(nullif(trim(p ->> 'descripcion'), ''), 200) else descripcion end,
    horario = case when p ? 'horario' then case when p -> 'horario' = 'null'::jsonb then null else p -> 'horario' end else horario end,
    telefono = case when p ? 'telefono' then nullif(regexp_replace(coalesce(p ->> 'telefono', ''), '[^0-9+]', '', 'g'), '') else telefono end
  where id = p_id;
end $$;

create or replace function public.guardar_servicio(p jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem boolean; sid uuid := nullif(p ->> 'id', '')::uuid; bars uuid[];
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño administra los servicios'; end if;
  prem := public.is_premium(me.id);
  if coalesce(trim(p ->> 'nombre'), '') = '' then raise exception 'Falta el nombre'; end if;
  if coalesce((p ->> 'duracion')::int, 0) not between 5 and 480 then raise exception 'Duración entre 5 y 480 minutos'; end if;
  if coalesce(p ->> 'foto', '') <> '' and not public.tiene('barberia', 'fotos_servicios', prem) then raise exception 'Fotos de servicios son Premium ⭐'; end if;
  if not public.img_ok(p ->> 'foto', 320000) then raise exception 'Foto muy pesada'; end if; -- vitrina (núcleo fotos.js)
  if jsonb_typeof(p -> 'barberos') = 'array' and jsonb_array_length(p -> 'barberos') > 0 then
    if not public.tiene('barberia', 'servicios_barbero', prem) then raise exception 'Elegir qué barbero hace cada servicio es Premium ⭐'; end if;
    select array_agg(x::uuid) into bars from jsonb_array_elements_text(p -> 'barberos') x
    where exists (select 1 from public.profiles where id = x::uuid and barberia_id = me.barberia_id);
  end if;
  if sid is null then
    if (select count(*) from public.servicios where barberia_id = me.barberia_id) >= public.limite('servicios', prem) then
      raise exception 'Llegaste al máximo de % servicios%', public.limite('servicios', prem), case when prem then '' else '. Con Premium son ilimitados.' end;
    end if;
    insert into public.servicios (barberia_id, nombre, precio, duracion, categoria, descripcion, foto, visible, orden, barberos)
    values (me.barberia_id, left(trim(p ->> 'nombre'), 60), greatest(0, coalesce((p ->> 'precio')::int, 0)), (p ->> 'duracion')::int,
            left(nullif(trim(p ->> 'categoria'), ''), 30), left(nullif(trim(p ->> 'descripcion'), ''), 200), nullif(p ->> 'foto', ''),
            coalesce((p ->> 'visible')::boolean, true),
            coalesce((p ->> 'orden')::int, (select coalesce(max(orden), 0) + 1 from public.servicios where barberia_id = me.barberia_id)), bars)
    returning id into sid;
  else
    update public.servicios set nombre = left(trim(p ->> 'nombre'), 60), precio = greatest(0, coalesce((p ->> 'precio')::int, 0)),
      duracion = (p ->> 'duracion')::int, categoria = left(nullif(trim(p ->> 'categoria'), ''), 30),
      descripcion = left(nullif(trim(p ->> 'descripcion'), ''), 200),
      foto = case when p ? 'foto' then nullif(p ->> 'foto', '') else foto end,
      visible = coalesce((p ->> 'visible')::boolean, visible), orden = coalesce((p ->> 'orden')::int, orden), barberos = bars
    where id = sid and barberia_id = me.barberia_id;
  end if;
  return sid;
end $$;

create or replace function public.borrar_servicio(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (public.yo_activo()).role <> 'owner' then raise exception 'Solo el dueño'; end if;
  delete from public.servicios where id = p_id and barberia_id = (public.yo()).barberia_id;
end $$;

create or replace function public.guardar_oferta(p jsonb, p_avisar boolean default true) returns uuid
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; prem boolean; oid uuid := nullif(p ->> 'id', '')::uuid; o public.ofertas; c record; bname text;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño publica ofertas'; end if;
  prem := public.is_premium(me.id);
  if coalesce(trim(p ->> 'titulo'), '') = '' then raise exception 'Falta el título'; end if;
  if coalesce((p ->> 'vip')::boolean, false) and not public.tiene('barberia', 'ofertas_vip', prem) then raise exception 'Ofertas VIP son Premium ⭐'; end if;
  if not public.img_ok(p ->> 'imagen', 320000) then raise exception 'Imagen muy pesada'; end if; -- vitrina (núcleo fotos.js)
  if oid is null then
    if (select count(*) from public.ofertas where barberia_id = me.barberia_id and activa
        and (hasta is null or hasta >= current_date)) >= public.limite('ofertas', prem) then
      raise exception 'Puedes tener % oferta(s) activa(s)%', public.limite('ofertas', prem), case when prem then '' else '. Con Premium, ilimitadas.' end;
    end if;
    insert into public.ofertas (barberia_id, titulo, detalle, precio, imagen, vip, hasta)
    values (me.barberia_id, left(trim(p ->> 'titulo'), 80), left(p ->> 'detalle', 400), left(p ->> 'precio', 30),
            nullif(p ->> 'imagen', ''), coalesce((p ->> 'vip')::boolean, false), nullif(p ->> 'hasta', '')::date)
    returning * into o;
    if p_avisar then
      select nombre into bname from public.barberias where id = me.barberia_id;
      for c in select id from public.profiles where barberia_id = me.barberia_id and role = 'client' and not suspended
               and public.cfx_acepta(id, 'negocios')  -- el cliente puede dejar de recibir ofertas (Mis datos y privacidad)
               loop  -- G53: las ofertas VIP llegan a todos los clientes
        perform public.avisar(me.id, c.id, 'oferta', (case when o.vip then '⭐ Oferta VIP · ' else '🏷️ ' end) || o.titulo,
          coalesce(o.detalle, bname), 'ofertas');
      end loop;
    end if;
    oid := o.id;
  else
    update public.ofertas set titulo = left(trim(p ->> 'titulo'), 80), detalle = left(p ->> 'detalle', 400), precio = left(p ->> 'precio', 30),
      imagen = case when p ? 'imagen' then nullif(p ->> 'imagen', '') else imagen end, vip = coalesce((p ->> 'vip')::boolean, vip),
      activa = coalesce((p ->> 'activa')::boolean, activa), hasta = nullif(p ->> 'hasta', '')::date
    where id = oid and barberia_id = me.barberia_id;
  end if;
  return oid;
end $$;

create or replace function public.borrar_oferta(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (public.yo_activo()).role <> 'owner' then raise exception 'Solo el dueño'; end if;
  delete from public.ofertas where id = p_id and barberia_id = (public.yo()).barberia_id;
end $$;

-- ---------------------------------------------------------------------
-- Clientes (equipo)
-- ---------------------------------------------------------------------
create or replace function public.mis_clientes() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; cuentas jsonb; invitados jsonb;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', c.id, 'nombre', c.nombre, 'email', case when me.role = 'owner' then c.email end, 'telefono', c.telefono,
      'avatar', c.avatar, 'foto', c.foto, 'premium', public.is_premium(c.id), 'premium_until', c.premium_until,
      'saldo', case when me.role = 'owner' then c.saldo end, 'bloqueado', c.bloqueado, 'notas', c.notas, 'cumple', c.cumple, 'clave_temporal', c.clave_temporal,
      'created_at', c.created_at, 'last_seen', c.last_seen, 'invitado', false,
      'lista_negra', public.en_lista_negra(me.barberia_id, c.id, c.telefono), 'nota', public.nota_cliente(me.barberia_id, c.id, c.telefono),
      'visitas', (select count(*) from public.reservas r where r.cliente_id = c.id and r.estado = 'atendida'),
      'no_vino', (select count(*) from public.reservas r where r.cliente_id = c.id and r.estado = 'no_vino'),
      'ultima', (select max(r.inicio) from public.reservas r where r.cliente_id = c.id and r.estado = 'atendida'),
      'proxima', (select min(r.inicio) from public.reservas r where r.cliente_id = c.id and r.inicio > now()
                  and r.estado in ('agendada', 'confirmada', 'en_revision', 'por_aprobar', 'esperando_abono')),
      'creado_por', (select public.nombre_de(x) from public.profiles x where x.id = c.created_by),
      'ultimo_barbero', (select public.nombre_de(x) from public.caja k join public.profiles x on x.id = k.barbero_id
                         where k.cliente_id = c.id order by k.fecha desc limit 1),
      'ultimo_corte', (select max(k.fecha) from public.caja k where k.cliente_id = c.id),
      'habitual', (select public.nombre_de(x) from public.caja k join public.profiles x on x.id = k.barbero_id
                   where k.cliente_id = c.id group by x.id order by count(*) desc, max(k.fecha) desc limit 1),
      'habitual_veces', (select count(*) from public.caja k where k.cliente_id = c.id
                         group by k.barbero_id order by count(*) desc, max(k.fecha) desc limit 1))
      order by c.nombre), '[]'::jsonb) into cuentas
    from public.profiles c where c.barberia_id = me.barberia_id and c.role = 'client';
  -- v2.0: clientes sin cuenta (reservaron con su WhatsApp desde el link o QR).
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', null, 'invitado', true, 'nombre', g.nombre, 'telefono', g.tel, 'avatar', '👤', 'visitas', g.visitas, 'no_vino', g.no_vino,
      'ultima', g.ultima, 'proxima', g.proxima, 'created_at', g.primera,
      'lista_negra', public.en_lista_negra(me.barberia_id, null, g.tel), 'nota', public.nota_cliente(me.barberia_id, null, g.tel))
      order by g.nombre), '[]'::jsonb) into invitados
    from (select r.cliente_tel as tel, (array_agg(r.cliente_nombre order by r.created_at desc))[1] as nombre,
                 count(*) filter (where r.estado = 'atendida') as visitas, count(*) filter (where r.estado = 'no_vino') as no_vino,
                 max(r.inicio) filter (where r.estado = 'atendida') as ultima,
                 min(r.inicio) filter (where r.inicio > now() and r.estado in ('agendada', 'confirmada', 'en_revision', 'esperando_abono')) as proxima,
                 min(r.created_at) as primera
          from public.reservas r
          where r.barberia_id = me.barberia_id and r.cliente_id is null and coalesce(r.cliente_tel, '') <> ''
            and (r.estado <> 'anulada' or r.comprobante_at is not null)
          group by r.cliente_tel) g;
  return cuentas || invitados;
end $$;

create or replace function public.guardar_cliente(p_id uuid, p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  update public.profiles set
    nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 80), nombre),
    telefono = case when p ? 'telefono' then nullif(regexp_replace(coalesce(p ->> 'telefono', ''), '[^0-9+]', '', 'g'), '') else telefono end,
    notas = case when p ? 'notas' then left(nullif(trim(p ->> 'notas'), ''), 400) else notas end,
    bloqueado = case when p ? 'bloqueado' then coalesce((p ->> 'bloqueado')::boolean, false) else bloqueado end,
    saldo = case when p ? 'saldo' then greatest(0, least(1000000, (p ->> 'saldo')::int)) else saldo end
  where id = p_id and barberia_id = me.barberia_id and role = 'client';
end $$;

-- Sellos (Premium de la barbería): cortes atendidos y cuántos faltan para el gratis.
create or replace function public.mis_sellos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; b public.barberias; n int;
begin
  me := public.yo_activo();
  select * into b from public.barberias where id = me.barberia_id;
  if not public.bar_tiene('sellos', b.id) then return null; end if;
  select count(*) into n from public.reservas where cliente_id = me.id and estado = 'atendida';
  return jsonb_build_object('total', n, 'meta', b.sellos_meta, 'actual', n % b.sellos_meta, 'premios', n / b.sellos_meta);
end $$;

-- ---------------------------------------------------------------------
-- Mensajes con ✓ Enviado · ✓✓ Recibido · ✓✓ Visto
-- Regla: quien escribe a alguien de igual o mayor rango, máx. 3 seguidos hasta que le contesten.
-- El cliente Premium y el administrador escriben sin límite.
-- ---------------------------------------------------------------------
create table if not exists public.messages (
  id            uuid primary key default gen_random_uuid(),
  sender        uuid not null references public.profiles (id) on delete cascade,
  recipient     uuid not null references public.profiles (id) on delete cascade,
  body          text not null check (char_length(body) between 1 and 1000),
  imagen        text,
  reserva_id    uuid references public.reservas (id) on delete set null,
  sistema       boolean not null default false,
  created_at    timestamptz not null default now(),
  delivered_at  timestamptz,
  read_at       timestamptz
);
create index if not exists messages_pair_idx on public.messages (least(sender, recipient), greatest(sender, recipient), created_at desc);
create index if not exists messages_recipient_idx on public.messages (recipient, read_at);
alter table public.messages enable row level security;

create table if not exists public.blocks (
  blocker     uuid not null references public.profiles (id) on delete cascade,
  blocked     uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (blocker, blocked)
);
alter table public.blocks enable row level security;

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter    uuid not null references public.profiles (id) on delete cascade,
  reported    uuid not null references public.profiles (id) on delete cascade,
  message_id  uuid references public.messages (id) on delete set null,
  reason      text not null,
  excerpt     text,
  resolved    boolean not null default false,
  created_at  timestamptz not null default now()
);
alter table public.reports enable row level security;

create or replace function public.puede_hablar(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select a <> b and exists (
    select 1 from public.profiles pa, public.profiles pb
    where pa.id = a and pb.id = b and not pa.suspended and not pb.suspended
      and ((pa.role in ('admin', 'socio') and pb.role in ('admin', 'socio'))
           or (pa.barberia_id = pb.barberia_id and pa.role not in ('admin', 'socio') and pb.role not in ('admin', 'socio')
               and not (pa.role = 'client' and pb.role = 'client'))))
$$;

-- Cuántos mensajes seguidos me quedan con "otro" (null = sin límite).
create or replace function public.chat_restantes(p_other uuid) returns int
language sql stable security definer set search_path = '' as $$
  select case
    when me.role = 'admin' then null
    when public.rango(me.role) > public.rango(o.role) then null
    when me.role = 'client' and coalesce(public.limite('mensajes', public.is_premium(me.id)), 3) = 0 then null
    else greatest(0, (case when me.role = 'client' then coalesce(public.limite('mensajes', public.is_premium(me.id)), 3) else 3 end) - (select count(*) from public.messages m
      where m.sender = me.id and m.recipient = o.id and not m.sistema
        and m.created_at > coalesce((select max(x.created_at) from public.messages x where x.sender = o.id and x.recipient = me.id), '-infinity')))::int
  end
  from public.profiles me, public.profiles o where me.id = auth.uid() and o.id = p_other
$$;

create or replace function public.enviar_mensaje(p_to uuid, p_body text, p_reserva uuid default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; txt text := trim(coalesce(p_body, '')); left_ int; m public.messages;
begin
  me := public.yo_activo();
  if txt = '' then raise exception 'Escribe un mensaje'; end if;
  if char_length(txt) > 1000 then raise exception 'Máximo 1000 caracteres'; end if;
  if not public.puede_hablar(me.id, p_to) then raise exception 'No puedes escribirle a esta cuenta'; end if;
  if exists (select 1 from public.blocks where (blocker = p_to and blocked = me.id) or (blocker = me.id and blocked = p_to)) then
    raise exception 'La conversación está bloqueada';
  end if;
  left_ := public.chat_restantes(p_to);
  if left_ is not null and left_ <= 0 then raise exception 'Llegaste al máximo de mensajes seguidos. Espera que te respondan 🙂'; end if;
  if me.role not in ('admin', 'socio') and (select count(*) from public.messages where sender = me.id and created_at > now() - interval '1 day') >= 100 then
    raise exception 'Llegaste al máximo de 100 mensajes por día';
  end if;
  if p_reserva is not null and not exists (select 1 from public.reservas where id = p_reserva and (cliente_id = me.id or barbero_id = me.id or barberia_id = me.barberia_id)) then
    p_reserva := null;
  end if;
  if p_reserva is not null then
    txt := left('📅 ' || (select public.fecha_txt(inicio) from public.reservas where id = p_reserva) || ' · ' || txt, 1000);
  end if;
  insert into public.messages (sender, recipient, body, reserva_id) values (me.id, p_to, txt, p_reserva) returning * into m;
  perform public.avisar(me.id, p_to, 'chat',
    '💬 ' || public.nombre_de(me) || case when me.role = 'client' and public.is_premium(me.id) then ' ⭐' else '' end,
    txt, 'chat?con=' || me.id);
  return jsonb_build_object('id', m.id, 'restantes', public.chat_restantes(p_to));
end $$;

create or replace function public.chat_lista() returns jsonb
language sql stable security definer set search_path = '' as $$
  with mine as (
    select case when m.sender = auth.uid() then m.recipient else m.sender end as other, m.*
    from public.messages m where m.sender = auth.uid() or m.recipient = auth.uid()
  ), last as (
    select distinct on (other) other, body, created_at, sender = auth.uid() as mio, delivered_at, read_at, imagen is not null as foto
    from mine order by other, created_at desc
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'other', l.other, 'nombre', public.nombre_de(p), 'rol', p.role, 'avatar', p.avatar, 'foto', p.foto, 'last_seen', p.last_seen,
    'premium', p.role = 'client' and public.is_premium(p.id),
    'ultimo', case when l.foto then '🧾 ' else '' end || l.body, 'ultimo_at', l.created_at, 'mio', l.mio,
    'entregado', l.delivered_at is not null, 'leido', l.read_at is not null,
    'no_leidos', (select count(*) from public.messages x where x.sender = l.other and x.recipient = auth.uid() and x.read_at is null),
    'bloqueado', exists (select 1 from public.blocks b where b.blocker = auth.uid() and b.blocked = l.other))
    order by (p.role = 'client' and public.is_premium(p.id) and exists (select 1 from public.messages x where x.sender = l.other and x.recipient = auth.uid() and x.read_at is null)) desc,
             l.created_at desc), '[]'::jsonb)
  from last l join public.profiles p on p.id = l.other
$$;

create or replace function public.chat_mensajes(p_other uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return '[]'::jsonb; end if;
  update public.messages set read_at = now(), delivered_at = coalesce(delivered_at, now())
  where sender = p_other and recipient = auth.uid() and read_at is null;
  update public.avisos set visto_at = now(), entregado_at = coalesce(entregado_at, now())
  where para = auth.uid() and de = p_other and tipo = 'chat' and visto_at is null;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'mio', m.sender = auth.uid(), 'body', m.body,
      'imagen', m.imagen is not null, 'reserva_id', m.reserva_id, 'created_at', m.created_at,
      'delivered_at', m.delivered_at, 'read_at', m.read_at) order by m.created_at), '[]'::jsonb)
    from (select * from public.messages x
          where (x.sender = auth.uid() and x.recipient = p_other) or (x.sender = p_other and x.recipient = auth.uid())
          order by x.created_at desc limit 150) m);
end $$;

-- Última conexión de alguien con quien puedo hablar (para "🟢 en línea" / "visto hace…" en el chat).
create or replace function public.ultima_conexion(p_other uuid) returns timestamptz
language sql stable security definer set search_path = '' as $$
  select p.last_seen from public.profiles p where p.id = p_other and public.puede_hablar(auth.uid(), p_other)
$$;

create or replace function public.chat_imagen(p_id uuid) returns text
language sql stable security definer set search_path = '' as $$
  select imagen from public.messages where id = p_id and (sender = auth.uid() or recipient = auth.uid())
$$;

-- Con quién puedo iniciar una conversación.
create or replace function public.mis_contactos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', public.nombre_de(p), 'rol', p.role,
      'avatar', p.avatar, 'foto', p.foto) order by public.rango(p.role) desc, p.nombre), '[]'::jsonb)
    from public.profiles p where public.puede_hablar(me.id, p.id) and (me.role not in ('admin', 'socio') or p.role in ('owner', 'admin', 'socio')));
end $$;

create or replace function public.bloquear_contacto(p_other uuid, p_bloquear boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p_bloquear then insert into public.blocks (blocker, blocked) values (auth.uid(), p_other) on conflict do nothing;
  else delete from public.blocks where blocker = auth.uid() and blocked = p_other; end if;
end $$;

create or replace function public.reportar_mensaje(p_message uuid, p_motivo text) returns void
language plpgsql security definer set search_path = '' as $$
declare m public.messages;
begin
  select * into m from public.messages where id = p_message and recipient = auth.uid();
  if m.id is null then raise exception 'Mensaje no encontrado'; end if;
  insert into public.reports (reporter, reported, message_id, reason, excerpt)
  values (auth.uid(), m.sender, m.id, left(coalesce(p_motivo, 'Sin motivo'), 200), left(m.body, 300));
  perform public.avisar(auth.uid(), public.admin_id(), 'aviso', '🚩 Nuevo reporte', left(m.body, 100), 'admin');
end $$;

-- ---------------------------------------------------------------------
-- Estadísticas de la barbería (dueño Premium; el barbero ve las suyas)
-- ---------------------------------------------------------------------
create or replace function public.estadisticas(p_desde date, p_hasta date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; t0 timestamptz; t1 timestamptz; solo uuid; res jsonb;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if not public.tiene('barberia', 'estadisticas', public.barberia_premium(me.barberia_id)) then raise exception 'Las estadísticas son Premium ⭐'; end if;
  solo := case when me.role = 'barber' then me.id end;
  t0 := (p_desde::timestamp) at time zone public.tz();
  t1 := ((p_hasta + 1)::timestamp) at time zone public.tz();
  res := jsonb_build_object(
    'por_barbero', (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select p.id, public.nombre_de(p) as nombre,
        (select count(*) from public.reservas r where r.barbero_id = p.id and r.inicio >= t0 and r.inicio < t1 and r.estado = 'atendida') as atendidas,
        (select count(*) from public.reservas r where r.barbero_id = p.id and r.inicio >= t0 and r.inicio < t1 and r.estado = 'no_vino') as no_vino,
        (select count(*) from public.reservas r where r.barbero_id = p.id and r.inicio >= t0 and r.inicio < t1 and r.estado = 'anulada' and r.cliente_id is not null) as anuladas,
        (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barbero_id = p.id and k.fecha >= t0 and k.fecha < t1) as ventas,
        (select coalesce(sum(k.propina), 0) from public.caja k where k.barbero_id = p.id and k.fecha >= t0 and k.fecha < t1) as propinas,
        (select coalesce(sum(r.abono), 0) from public.reservas r where r.barbero_id = p.id and r.inicio >= t0 and r.inicio < t1
           and r.pagado_con in ('link', 'transferencia') and (r.estado in ('atendida', 'no_vino', 'confirmada', 'agendada') or r.abono_destino = 'perdido')) as abonos
      from public.profiles p where public.del_equipo(p, me.barberia_id) and (solo is null or p.id = solo)) x),
    'servicios', (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select s ->> 'nombre' as nombre, count(*) as veces, sum((s ->> 'precio')::int) as total
      from public.reservas r, jsonb_array_elements(r.servicios) s
      where r.barberia_id = me.barberia_id and r.estado = 'atendida' and r.inicio >= t0 and r.inicio < t1 and (solo is null or r.barbero_id = solo)
      group by 1 order by 2 desc limit 10) x),
    'clientes', (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select coalesce(c.nombre, r.cliente_nombre) as nombre, count(*) as visitas, sum(r.total) as total
      from public.reservas r left join public.profiles c on c.id = r.cliente_id
      where r.barberia_id = me.barberia_id and r.estado = 'atendida' and r.inicio >= t0 and r.inicio < t1 and (solo is null or r.barbero_id = solo)
      group by 1 order by 2 desc, 3 desc limit 10) x),
    'horas', (select coalesce(jsonb_object_agg(h, n), '{}'::jsonb) from (
      select extract(hour from r.inicio at time zone public.tz())::int as h, count(*) as n from public.reservas r
      where r.barberia_id = me.barberia_id and r.estado in ('atendida', 'confirmada', 'agendada', 'no_vino') and r.inicio >= t0 and r.inicio < t1
        and (solo is null or r.barbero_id = solo) group by 1) x),
    'dias', (select coalesce(jsonb_object_agg(d, n), '{}'::jsonb) from (
      select extract(isodow from r.inicio at time zone public.tz())::int as d, count(*) as n from public.reservas r
      where r.barberia_id = me.barberia_id and r.estado in ('atendida', 'confirmada', 'agendada', 'no_vino') and r.inicio >= t0 and r.inicio < t1
        and (solo is null or r.barbero_id = solo) group by 1) x));
  -- v2.0: el barbero ve sus cortes y "no vino", sin montos.
  if me.role = 'barber' then
    res := jsonb_build_object(
      'por_barbero', (select coalesce(jsonb_agg(x - 'ventas' - 'propinas' - 'abonos'), '[]'::jsonb) from jsonb_array_elements(res -> 'por_barbero') x),
      'servicios', (select coalesce(jsonb_agg(x - 'total'), '[]'::jsonb) from jsonb_array_elements(res -> 'servicios') x),
      'clientes', (select coalesce(jsonb_agg(x - 'total'), '[]'::jsonb) from jsonb_array_elements(res -> 'clientes') x),
      'horas', res -> 'horas', 'dias', res -> 'dias');
  end if;
  return res;
end $$;

-- ---------------------------------------------------------------------
-- Panel del super admin
-- ---------------------------------------------------------------------
create or replace function public.admin_resumen() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare m0 timestamptz := date_trunc('month', now() at time zone public.tz()) at time zone public.tz();
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return jsonb_build_object(
    'barberias', (select count(*) from public.barberias),
    'barberias_premium', (select count(*) from public.barberias b where public.is_premium(b.owner_id)),
    'barberos', (select count(*) from public.profiles where role in ('owner', 'barber')),
    'clientes', (select count(*) from public.profiles where role = 'client'),
    'clientes_premium', (select count(*) from public.profiles where role = 'client' and public.is_premium(id)),
    'ingresos_mes', (select coalesce(sum(precio), 0) from public.licenses where not revoked and redeemed_at >= greatest(m0, public.cfx_ingresos_desde())),
    'ingresos_total', (select coalesce(sum(precio), 0) from public.licenses where not revoked and redeemed_at >= public.cfx_ingresos_desde()),
    'pendientes', (select count(*) from public.pagos where estado = 'en_revision'),
    'pagos_por_revisar', (select count(*) from public.pagos where estado = 'en_revision'),
    'en_revision', (select count(*) from public.reservas where estado = 'en_revision'),
    'invitados_mes', (select count(*) from public.reservas where created_at >= m0 and cliente_id is null and creada_por is null),
    'reportes', (select count(*) from public.reports where not resolved),
    'por_vencer', (select count(*) from public.profiles where plan = 'premium' and premium_until between now() and now() + interval '7 days'),
    'reservas_mes', (select count(*) from public.reservas where inicio >= m0 and estado <> 'anulada'),
    'dispositivos', (select count(*) from public.push_subscriptions),
    'db_mb', round(pg_database_size(current_database()) / 1048576.0, 1),
    'db_version', public.db_version(),
    -- v2.1: tasa de renovación (barberías cuyo Premium terminó en los últimos 30 días y cuántas siguen Premium).
    'renovacion', (with v as (select distinct l.redeemed_by u from public.licenses l
                     where l.tipo = 'barberia' and not l.revoked and l.redeemed_by is not null and l.termino between now() - interval '30 days' and now())
                   select jsonb_build_object('vencieron', count(*), 'renovaron', count(*) filter (where public.is_premium(u))) from v),
    'registradas_mes', (select count(*) from public.barberias where registro_solo and created_at >= m0),
    'es_admin', public.is_admin());
end $$;

-- v2.0: uso del servidor por tabla (para el plan gratis de Supabase: 500 MB).
create or replace function public.admin_uso() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return jsonb_build_object('db_bytes', pg_database_size(current_database()), 'limite', 500 * 1048576,
    'tablas', (select coalesce(jsonb_agg(jsonb_build_object('tabla', c.relname, 'bytes', pg_total_relation_size(c.oid), 'filas', c.reltuples::bigint)
        order by pg_total_relation_size(c.oid) desc), '[]'::jsonb)
      from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind = 'r'),
    'comprobantes', (select count(*) from public.reservas where comprobante is not null) + (select count(*) from public.pagos where comprobante is not null),
    'fotos_chat', (select count(*) from public.messages where imagen is not null));
end $$;

-- v2.0: botones de limpieza del admin. Nunca borra lo que está en revisión. Todo DELETE con WHERE.
create or replace function public.admin_limpiar(p_que text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n int := 0;
begin
  if not public.es_gestor('eliminar') then raise exception 'Sin permiso'; end if;
  if p_que = 'comprobantes' then
    update public.reservas set comprobante = null where comprobante is not null and estado <> 'en_revision' and comprobante_at < now() - interval '7 days';
    get diagnostics n = row_count;
    update public.pagos set comprobante = null where comprobante is not null and estado <> 'en_revision';
  elsif p_que = 'fotos_chat' then
    update public.messages set imagen = null where imagen is not null and created_at < now() - interval '7 days';
    get diagnostics n = row_count;
  elsif p_que = 'avisos' then
    delete from public.avisos where created_at < now() - interval '2 days';
    get diagnostics n = row_count;
  elsif p_que = 'anuladas' then
    delete from public.reservas where estado = 'anulada' and coalesce(anulada_at, created_at) < now() - interval '7 days'
      and coalesce(devolucion, '') <> 'pendiente' and not (abono_destino = 'saldo' and saldo_hasta > now());
    get diagnostics n = row_count;
  elsif p_que = 'auto' then
    return public.limpiar();
  else
    raise exception 'Limpieza no válida';
  end if;
  perform public.auditar('Limpieza', p_que || ': ' || n);
  return jsonb_build_object('borrados', n);
end $$;

create or replace function public.admin_auditoria() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('accion', a.accion, 'detalle', a.detalle, 'created_at', a.created_at,
      'quien', coalesce(public.nombre_de(p), 'Sistema'), 'rol', p.role) order by a.created_at desc), '[]'::jsonb)
    from (select * from public.auditoria order by created_at desc limit 300) a left join public.profiles p on p.id = a.quien);
end $$;

create or replace function public.admin_calificaciones() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'autor', q.autor, 'estrellas', q.estrellas, 'motivo', q.motivo,
      'comentario', q.comentario, 'cliente', q.cliente_nombre, 'barberia', b.nombre, 'created_at', q.created_at) order by q.created_at desc), '[]'::jsonb)
    from (select * from public.calificaciones order by created_at desc limit 300) q join public.barberias b on b.id = q.barberia_id);
end $$;

create or replace function public.admin_borrar_calificacion(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.es_gestor('eliminar') then raise exception 'Sin permiso'; end if;
  delete from public.calificaciones where id = p_id;
  perform public.auditar('Calificación borrada', p_id::text);
end $$;

-- Métricas por barbería: este mes vs el anterior (para el ranking y las recomendaciones).
create or replace function public.admin_barberias() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare m0 timestamptz := date_trunc('month', now() at time zone public.tz()) at time zone public.tz();
        p0 timestamptz := (date_trunc('month', now() at time zone public.tz()) - interval '1 month') at time zone public.tz();
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(x order by x.ventas desc), '[]'::jsonb) from (
    select b.id, b.codigo, b.nombre, b.logo, b.whatsapp, b.created_at, o.id as owner_id, o.email, o.nombre as dueno,
      o.suspended, public.is_premium(o.id) as premium, o.premium_until, o.trial_used, b.horario, b.abono,
      (b.link_pago is not null or b.datos_transferencia is not null) as cobra_abono, public.nota_barberia(b.id) as calificacion,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.created_at >= m0 and r.cliente_id is null and r.creada_por is null) as invitados,
      (select max(p.last_seen) from public.profiles p where public.del_equipo(p, b.id)) as ultima_actividad,
      (select count(*) from public.profiles p where public.del_equipo(p, b.id)) as barberos,
      (select count(*) from public.profiles p where p.barberia_id = b.id and p.role = 'client') as clientes,
      (select count(*) from public.profiles p where p.barberia_id = b.id and p.role = 'client' and p.created_at >= m0) as clientes_nuevos,
      (select count(*) from public.profiles p where p.barberia_id = b.id and p.role = 'client' and public.is_premium(p.id)) as clientes_premium,
      (select count(*) from public.servicios s where s.barberia_id = b.id) as servicios,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0 and r.cliente_id is not null and r.estado <> 'anulada') as reservas,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= p0 and r.inicio < m0 and r.cliente_id is not null and r.estado <> 'anulada') as reservas_ant,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0 and r.estado = 'atendida') as atendidas,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0 and r.estado = 'no_vino') as no_vino,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0 and r.estado = 'anulada' and r.cliente_id is not null) as anuladas,
      (select count(*) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0
         and extract(isodow from r.inicio at time zone public.tz()) >= 6 and r.estado <> 'anulada') as fin_de_semana,
      (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barberia_id = b.id and k.fecha >= m0) as ventas,
      (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barberia_id = b.id and k.fecha >= p0 and k.fecha < m0) as ventas_ant,
      (select coalesce(sum(r.abono), 0) from public.reservas r where r.barberia_id = b.id and r.inicio >= m0 and r.pagado_con in ('link', 'transferencia')
         and r.estado <> 'anulada') as abonos,
      (select count(*) from public.ofertas f where f.barberia_id = b.id and f.activa) as ofertas,
      b.registro_solo, b.socio_id, (select public.nombre_de(sp) from public.profiles sp where sp.id = b.socio_id) as socio,
      (select rb.nombre from public.barberias rb where rb.id = b.referida_por) as referida
    from public.barberias b join public.profiles o on o.id = b.owner_id) x);
end $$;

create or replace function public.admin_barberia(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare m0 timestamptz := date_trunc('month', now() at time zone public.tz()) at time zone public.tz();
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return jsonb_build_object(
    'equipo', (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'email', p.email, 'rol', p.role,
        'activo', p.activo, 'last_seen', p.last_seen,
        'atendidas', (select count(*) from public.reservas r where r.barbero_id = p.id and r.inicio >= m0 and r.estado = 'atendida'),
        'ventas', (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barbero_id = p.id and k.fecha >= m0))
        order by p.role desc, p.nombre), '[]'::jsonb)
      from public.profiles p where public.del_equipo(p, p_id)),
    'servicios', (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select s ->> 'nombre' as nombre, count(*) as veces from public.reservas r, jsonb_array_elements(r.servicios) s
      where r.barberia_id = p_id and r.estado = 'atendida' and r.inicio >= now() - interval '90 days' group by 1 order by 2 desc limit 8) x),
    'catalogo', (select coalesce(jsonb_agg(jsonb_build_object('nombre', s.nombre, 'precio', s.precio, 'duracion', s.duracion) order by s.orden), '[]'::jsonb)
      from public.servicios s where s.barberia_id = p_id),
    'horas', (select coalesce(jsonb_object_agg(h, n), '{}'::jsonb) from (
      select extract(hour from r.inicio at time zone public.tz())::int as h, count(*) as n from public.reservas r
      where r.barberia_id = p_id and r.estado <> 'anulada' and r.inicio >= now() - interval '90 days' group by 1) x),
    'dias', (select coalesce(jsonb_object_agg(d, n), '{}'::jsonb) from (
      select extract(isodow from r.inicio at time zone public.tz())::int as d, count(*) as n from public.reservas r
      where r.barberia_id = p_id and r.estado <> 'anulada' and r.inicio >= now() - interval '90 days' group by 1) x),
    'meses', (select coalesce(jsonb_agg(x order by x.mes), '[]'::jsonb) from (
      select to_char(date_trunc('month', k.fecha at time zone public.tz()), 'YYYY-MM') as mes, sum(k.monto + k.propina) as ventas, count(*) as cortes
      from public.caja k where k.barberia_id = p_id and k.fecha >= now() - interval '6 months' group by 1) x));
end $$;

create or replace function public.admin_usuarios(p_rol text default null, p_barberia uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'email', p.email, 'rol', p.role,
      'barberia', b.nombre, 'barberia_id', b.id, 'premium', public.is_premium(p.id), 'plan', p.plan, 'premium_until', p.premium_until,
      'suspended', p.suspended, 'telefono', p.telefono, 'last_seen', p.last_seen, 'created_at', p.created_at, 'trial_used', p.trial_used)
      order by b.nombre nulls first, public.rango(p.role) desc, p.nombre), '[]'::jsonb)
    from public.profiles p left join public.barberias b on b.id = p.barberia_id
    where p.role not in ('admin', 'socio') and (p_rol is null or p.role = p_rol) and (p_barberia is null or p.barberia_id = p_barberia)
    limit 3000);
end $$;

create or replace function public.admin_keys() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'key', l.key, 'tipo', l.tipo, 'para', l.para_nombre,
      'meses', l.meses, 'precio', l.precio, 'nota', l.nota, 'origen', l.origen, 'created_at', l.created_at,
      'usada_por', coalesce(p.nombre, p.email), 'barberia', b.nombre, 'redeemed_at', l.redeemed_at,
      'inicio', l.inicio, 'termino', l.termino, 'revoked', l.revoked) order by l.created_at desc), '[]'::jsonb)
    from public.licenses l left join public.profiles p on p.id = l.redeemed_by left join public.barberias b on b.id = p.barberia_id);
end $$;

create or replace function public.admin_solicitudes() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'kind', r.kind, 'note', r.note, 'status', r.status,
      'created_at', r.created_at, 'user_id', p.id, 'nombre', p.nombre, 'email', p.email, 'rol', p.role, 'barberia', b.nombre,
      'premium_until', p.premium_until) order by r.status = 'pendiente' desc, r.created_at desc), '[]'::jsonb)
    from (select * from public.requests order by created_at desc limit 200) r
    join public.profiles p on p.id = r.user_id left join public.barberias b on b.id = p.barberia_id);
end $$;

create or replace function public.admin_ingresos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(x order by x.mes desc), '[]'::jsonb) from (
    select to_char(date_trunc('month', redeemed_at at time zone public.tz()), 'YYYY-MM') as mes,
      sum(precio) filter (where tipo = 'barberia') as barberias, sum(precio) filter (where tipo = 'cliente') as clientes,
      sum(precio) as total, count(*) as activaciones
    from public.licenses where redeemed_at >= public.cfx_ingresos_desde() and not revoked group by 1 order by 1 desc limit 12) x);
end $$;

-- Avisos masivos del admin (con contador de quién lo vio).
create or replace function public.admin_difundir(p_titulo text, p_cuerpo text, p_para text) returns int
language plpgsql security definer set search_path = '' as $$
declare d uuid := gen_random_uuid(); n int;
begin
  if not public.es_gestor('avisos') then raise exception 'Sin permiso'; end if;
  if coalesce(trim(p_titulo), '') = '' then raise exception 'Falta el título'; end if;
  insert into public.avisos (de, para, tipo, titulo, cuerpo, url, difusion)
  select auth.uid(), p.id, 'difusion', left(trim(p_titulo), 90), left(coalesce(p_cuerpo, ''), 300), 'avisos', d
  from public.profiles p
  where not p.suspended and p.role not in ('admin', 'socio')
    and (p_para = 'todos'
         or (p_para = 'barberias' and p.role = 'owner')
         or (p_para = 'equipos' and p.role in ('owner', 'barber'))
         or (p_para = 'clientes' and p.role = 'client')
         or (p_para = 'barberias_free' and p.role = 'owner' and not public.is_premium(p.id))
         or (p_para = 'barberias_premium' and p.role = 'owner' and public.is_premium(p.id))
         or (p_para like 'barberia:%' and p.barberia_id::text = substr(p_para, 10)));
  get diagnostics n = row_count;
  perform public.auditar('Aviso masivo', left(trim(p_titulo), 90) || ' · a ' || n || ' persona(s)');
  return n;
end $$;

create or replace function public.admin_difusiones() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor('avisos') then raise exception 'Sin permiso'; end if;
  return (select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb) from (
    select a.difusion as id, min(a.titulo) as titulo, min(a.cuerpo) as cuerpo, min(a.created_at) as created_at, count(*) as total,
      count(*) filter (where a.push = 'enviado' or a.entregado_at is not null) as recibidos, count(a.visto_at) as vistos,
      coalesce(jsonb_agg(jsonb_build_object('nombre', public.nombre_de(p), 'visto_at', a.visto_at) order by a.visto_at nulls last), '[]'::jsonb) as detalle
    from public.avisos a join public.profiles p on p.id = a.para
    where a.de = auth.uid() and a.difusion is not null and a.created_at > now() - interval '7 days'
    group by a.difusion order by min(a.created_at) desc limit 30) x);
end $$;

create or replace function public.admin_reportes() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'reason', r.reason, 'excerpt', r.excerpt, 'created_at', r.created_at,
      'de', public.nombre_de(a), 'contra', public.nombre_de(b), 'contra_id', b.id) order by r.created_at desc), '[]'::jsonb)
    from public.reports r join public.profiles a on a.id = r.reporter join public.profiles b on b.id = r.reported where not r.resolved);
end $$;

create or replace function public.admin_resolver_reporte(p_id uuid, p_suspender boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.reports;
begin
  if not public.es_gestor('cuentas') then raise exception 'Sin permiso'; end if;
  update public.reports set resolved = true where id = p_id returning * into r;
  if p_suspender then update public.profiles set suspended = true where id = r.reported and role not in ('admin', 'socio'); end if;
  perform public.auditar(case when p_suspender then 'Suspender' else 'Reporte ignorado' end,
    'Reporte contra ' || coalesce((select public.nombre_de(x) from public.profiles x where x.id = r.reported), '?') || ': ' || coalesce(r.reason, ''));
end $$;

-- ---------------------------------------------------------------------
-- v2.1: Resumen del mes, clientes que no vuelven, cumpleaños, referidos y socios
-- ---------------------------------------------------------------------
-- Números de un mes de una barbería (uso interno).
create or replace function public.metricas_mes(p_barberia uuid, p_mes date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  m0 timestamptz := (date_trunc('month', p_mes)::date::timestamp) at time zone public.tz();
  m1 timestamptz := ((date_trunc('month', p_mes) + interval '1 month')::date::timestamp) at time zone public.tz();
  a0 timestamptz := ((date_trunc('month', p_mes) - interval '1 month')::date::timestamp) at time zone public.tz();
  res jsonb;
begin
  select jsonb_build_object(
    'mes', to_char(p_mes, 'YYYY-MM'),
    'ventas', (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barberia_id = p_barberia and k.fecha >= m0 and k.fecha < m1),
    'ventas_ant', (select coalesce(sum(k.monto + k.propina), 0) from public.caja k where k.barberia_id = p_barberia and k.fecha >= a0 and k.fecha < m0),
    'cortes', (select count(*) from public.caja k where k.barberia_id = p_barberia and k.fecha >= m0 and k.fecha < m1),
    'atendidas', (select count(*) from public.reservas r where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'atendida'),
    'no_vino', (select count(*) from public.reservas r where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'no_vino'),
    'perdido_no_vino', (select coalesce(sum(r.total - case when r.pagado_con in ('link', 'transferencia', 'saldo') then r.abono else 0 end), 0)
       from public.reservas r where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'no_vino'),
    'abonos', (select coalesce(sum(r.abono), 0) from public.reservas r where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1
       and r.pagado_con in ('link', 'transferencia') and r.estado in ('agendada', 'confirmada', 'atendida', 'no_vino')),
    'clientes', (select count(distinct coalesce(r.cliente_id::text, r.cliente_tel)) from public.reservas r
       where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'atendida'),
    'nuevos', (select count(*) from (select coalesce(r.cliente_id::text, r.cliente_tel) c, min(r.inicio) primera from public.reservas r
       where r.barberia_id = p_barberia and r.estado = 'atendida' and coalesce(r.cliente_id::text, r.cliente_tel) is not null group by 1) x
       where x.primera >= m0 and x.primera < m1),
    'mejor_dia', (select extract(isodow from r.inicio at time zone public.tz())::int from public.reservas r
       where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'atendida' group by 1 order by count(*) desc limit 1),
    'mejor_barbero', (select public.nombre_de(p) from public.reservas r join public.profiles p on p.id = r.barbero_id
       where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'atendida' group by p.id order by count(*) desc limit 1),
    'servicio_top', (select s ->> 'nombre' from public.reservas r, jsonb_array_elements(r.servicios) s
       where r.barberia_id = p_barberia and r.inicio >= m0 and r.inicio < m1 and r.estado = 'atendida' group by 1 order by count(*) desc limit 1)) into res;
  return res;
end $$;

-- Resumen del mes para el dueño (Premium: todo; Free: cantidades y la plata bloqueada).
create or replace function public.resumen_mes(p_mes date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; x jsonb; libre boolean;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  x := public.metricas_mes(me.barberia_id, coalesce(p_mes, (now() at time zone public.tz())::date));
  libre := public.tiene('barberia', 'resumen_mes', public.barberia_premium(me.barberia_id));
  if not libre then x := x - 'ventas' - 'ventas_ant' - 'perdido_no_vino' - 'abonos' - 'mejor_barbero' - 'servicio_top'; end if;
  return x || jsonb_build_object('bloqueado', not libre, 'sin_volver', (public.no_vuelven_de(me.barberia_id) ->> 'total')::int);
end $$;

-- Cada mes (día 1, 10:00): el resumen del mes pasado le llega al dueño. Free: el aviso invita a Premium.
create or replace function public.enviar_resumenes() returns int
language plpgsql security definer set search_path = '' as $$
declare b record; x jsonb; m date := ((now() at time zone public.tz())::date - interval '1 month')::date; n int := 0; libre boolean; mes text;
begin
  mes := (array['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'])[extract(month from m)::int];
  for b in select bb.* from public.barberias bb join public.profiles o on o.id = bb.owner_id
           where not o.suspended and coalesce(bb.resumen_enviado, '') <> to_char(m, 'YYYY-MM') and bb.created_at < now() - interval '7 days' loop
    update public.barberias set resumen_enviado = to_char(m, 'YYYY-MM') where id = b.id;
    x := public.metricas_mes(b.id, m);
    if (x ->> 'cortes')::int + (x ->> 'atendidas')::int = 0 then continue; end if;
    libre := public.tiene('barberia', 'resumen_mes', public.barberia_premium(b.id));
    perform public.avisar(null, b.owner_id, 'aviso', '📊 Tu resumen de ' || mes,
      case when libre then 'Ganaste ' || public.pesos((x ->> 'ventas')::int) || ' en ' || (x ->> 'cortes') || ' cortes' ||
        coalesce(' · tu mejor día fue el ' || (array['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])[(x ->> 'mejor_dia')::int], '') ||
        ' · ' || (x ->> 'nuevos') || ' clientes nuevos' ||
        case when (x ->> 'no_vino')::int > 0 then ' · ' || (x ->> 'no_vino') || ' no vinieron (' || public.pesos((x ->> 'perdido_no_vino')::int) || ')' else '' end || '.'
      else 'Atendiste ' || (x ->> 'atendidas') || ' horas y ' || (x ->> 'nuevos') || ' clientes nuevos. 🔒 Mira cuánto ganaste, tu mejor día y lo que perdiste por los que no vinieron con Premium.' end,
      'resumen');
    n := n + 1;
  end loop;
  return n;
end $$;

-- Clientes que no vuelven: su última visita fue hace más de N días (Reglas) y no tienen hora agendada.
create or replace function public.no_vuelven_de(p_barberia uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  with v as (
    select coalesce(r.cliente_id::text, 't:' || r.cliente_tel) k, (array_agg(r.cliente_id))[1] cliente_id,
           (array_agg(r.cliente_tel order by r.inicio desc))[1] tel, (array_agg(r.cliente_nombre order by r.inicio desc))[1] nombre_inv,
           max(r.inicio) ultima, count(*) visitas
    from public.reservas r
    where r.barberia_id = p_barberia and r.estado = 'atendida' and (r.cliente_id is not null or coalesce(r.cliente_tel, '') <> '')
    group by 1
  ), l as (
    select v.*, coalesce(c.nombre, v.nombre_inv, 'Cliente') nombre, coalesce(c.telefono, v.tel) telefono
    from v left join public.profiles c on c.id = v.cliente_id
    where v.ultima < now() - make_interval(days => public.regla('dias_sin_volver')) and v.ultima > now() - interval '365 days'
      and not exists (select 1 from public.reservas f where f.barberia_id = p_barberia and f.inicio > now()
        and f.estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada')
        and ((v.cliente_id is not null and f.cliente_id = v.cliente_id) or (v.cliente_id is null and f.cliente_tel = v.tel)))
  )
  select jsonb_build_object('total', (select count(*) from l), 'dias', public.regla('dias_sin_volver'),
    'lista', (select coalesce(jsonb_agg(jsonb_build_object('cliente_id', cliente_id, 'nombre', nombre, 'telefono', telefono, 'ultima', ultima,
      'visitas', visitas, 'dias', floor(extract(epoch from now() - ultima) / 86400)::int) order by visitas desc, ultima desc), '[]'::jsonb) from (select * from l order by visitas desc limit 200) z))
$$;

create or replace function public.no_vuelven() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; x jsonb;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  x := public.no_vuelven_de(me.barberia_id);
  if not public.bar_tiene('recuperar', me.barberia_id) then
    return jsonb_build_object('total', x -> 'total', 'dias', x -> 'dias', 'bloqueado', true, 'lista', '[]'::jsonb);
  end if;
  return x || jsonb_build_object('bloqueado', false);
end $$;

-- Cumpleaños (cada día, 10:00): regalo de la barbería al cliente y aviso al dueño.
create or replace function public.cumpleanos() returns int
language plpgsql security definer set search_path = '' as $$
declare c record; n int := 0; hoy date := (now() at time zone public.tz())::date;
begin
  for c in select p.*, b.regalo_cumple, b.nombre as bnombre, b.owner_id from public.profiles p join public.barberias b on b.id = p.barberia_id
           where p.role = 'client' and not p.suspended and p.cumple is not null
             and extract(month from p.cumple) = extract(month from hoy) and extract(day from p.cumple) = extract(day from hoy)
             and p.cumple_avisado is distinct from extract(year from hoy)::int and coalesce(trim(b.regalo_cumple), '') <> '' loop
    if not public.bar_tiene('cumpleanos', c.barberia_id) then continue; end if;
    update public.profiles set cumple_avisado = extract(year from hoy)::int where id = c.id;
    perform public.avisar(c.owner_id, c.id, 'oferta', '🎂 ¡Feliz cumpleaños, ' || split_part(coalesce(nullif(c.nombre, ''), 'amigo'), ' ', 1) || '!',
      c.bnombre || ' te regala: ' || c.regalo_cumple || '. Válido por 7 días. ¡Agenda tu hora!', 'agendar');
    perform public.avisar(null, c.owner_id, 'aviso', '🎂 Hoy está de cumpleaños ' || coalesce(nullif(c.nombre, ''), 'un cliente'),
      'Le enviamos tu regalo: ' || c.regalo_cumple || '.', 'clientes');
    n := n + 1;
  end loop;
  return n;
end $$;

-- Referidos: barberías que se registraron con mi link.
create or replace function public.mis_referidos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  return jsonb_build_object('dias', public.regla('dias_referido'),
    'lista', (select coalesce(jsonb_agg(jsonb_build_object('nombre', b.nombre, 'created_at', b.created_at, 'pagado', b.referido_pagado) order by b.created_at desc), '[]'::jsonb)
      from public.barberias b where b.referida_por = me.barberia_id));
end $$;

-- Para la página de registro: quién invita (barbería o socio). Sin datos privados.
create or replace function public.ref_publico(p_ref text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select jsonb_build_object('tipo', 'barberia', 'nombre', b.nombre, 'logo', b.logo) from public.barberias b where b.codigo = lower(trim(p_ref))),
    (select jsonb_build_object('tipo', 'socio', 'nombre', coalesce(nullif(p.nombre, ''), 'CodeFix')) from public.profiles p
     where p.ref_codigo = lower(trim(p_ref)) and p.role = 'socio' and not p.suspended))
$$;

-- Socios (solo el admin los ve y cambia sus permisos; se crean con "+ Socio" en el panel).
create or replace function public.admin_socios() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'email', p.email, 'telefono', p.telefono,
      'permisos', coalesce(p.permisos, '{}'::jsonb), 'ref_codigo', p.ref_codigo, 'suspended', p.suspended, 'last_seen', p.last_seen, 'created_at', p.created_at,
      'barberias', (select count(*) from public.barberias b where b.socio_id = p.id),
      'premium', (select count(*) from public.barberias b where b.socio_id = p.id and public.is_premium(b.owner_id))) order by p.nombre), '[]'::jsonb)
    from public.profiles p where p.role = 'socio');
end $$;

create or replace function public.admin_guardar_socio(p_id uuid, p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k text; perm jsonb := '{}'::jsonb;
begin
  if not public.is_admin() then raise exception 'Solo el administrador'; end if;
  if not exists (select 1 from public.profiles where id = p_id and role = 'socio') then raise exception 'Socio no encontrado'; end if;
  if jsonb_typeof(p -> 'permisos') = 'object' then
    foreach k in array array['pagos', 'premium', 'cuentas', 'ajustes', 'avisos', 'crear', 'eliminar'] loop
      perm := perm || jsonb_build_object(k, coalesce((p -> 'permisos' ->> k)::boolean, false));
    end loop;
  end if;
  update public.profiles set
    permisos = case when jsonb_typeof(p -> 'permisos') = 'object' then perm else permisos end,
    suspended = case when p ? 'suspended' then coalesce((p ->> 'suspended')::boolean, false) else suspended end
  where id = p_id;
  perform public.auditar('Socio', (select public.nombre_de(x) from public.profiles x where x.id = p_id) || ' · ' || p::text);
end $$;

-- ---------------------------------------------------------------------
-- v2.2: Eliminar cuentas. Admin y socios (permiso "eliminar"): barberos, clientes y barberías completas.
-- El dueño: sus barberos y sus clientes. Todo queda en el registro de cambios.
--   Barbero: no puede tener horas por venir; su historial (horas y caja) pasa al dueño con una nota.
--   Cliente: sus horas por venir se anulan; el historial queda con su nombre, sin cuenta.
--   Barbería (dueño): se borra todo (equipo, clientes, horas, caja). Hay que escribir el nombre de la barbería.
-- ---------------------------------------------------------------------
create or replace function public.eliminar_cuenta(p_user uuid, p_confirmar text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; t public.profiles; b public.barberias; n int; nom text;
begin
  me := public.yo_activo();
  select * into t from public.profiles where id = p_user;
  if t.id is null then raise exception 'Cuenta no encontrada'; end if;
  if t.id = me.id then raise exception 'No puedes eliminar tu propia cuenta desde aquí'; end if;
  if t.role = 'admin' then raise exception 'La cuenta del administrador no se elimina'; end if;
  if t.role = 'socio' and not public.is_admin() then raise exception 'Solo el administrador elimina socios'; end if;
  if not (public.es_gestor('eliminar') or (me.role = 'owner' and t.barberia_id = me.barberia_id and t.role in ('barber', 'client'))) then
    raise exception 'Sin permiso para eliminar esta cuenta';
  end if;
  nom := public.nombre_de(t);
  select * into b from public.barberias where id = t.barberia_id;
  if t.role = 'barber' then
    if exists (select 1 from public.reservas where barbero_id = t.id and inicio > now()
               and estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada')) then
      raise exception '% tiene horas por venir. Muévelas a otro barbero o anúlalas antes de eliminarlo.', nom;
    end if;
    update public.reservas set barbero_id = b.owner_id, nota = left('Era de ' || nom || ' (eliminado)' || coalesce(' · ' || nota, ''), 200)
    where barbero_id = t.id;
    update public.caja set barbero_id = b.owner_id, nota = left('Era de ' || nom || ' (eliminado)' || coalesce(' · ' || nota, ''), 200)
    where barbero_id = t.id;
    update public.servicios set barberos = nullif(array_remove(barberos, t.id), '{}') where barberia_id = b.id and t.id = any(barberos);
  elsif t.role = 'client' then
    update public.reservas set cliente_nombre = coalesce(cliente_nombre, t.nombre) where cliente_id = t.id;
    update public.caja set cliente_nombre = coalesce(cliente_nombre, t.nombre) where cliente_id = t.id;
    update public.reservas set estado = 'anulada', motivo = 'Cuenta eliminada', anulada_at = now(), anulada_por = me.id, expira_at = null
    where cliente_id = t.id and estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada') and inicio > now();
  elsif t.role = 'owner' then
    if lower(trim(coalesce(p_confirmar, ''))) <> lower(trim(b.nombre)) then
      raise exception 'Para eliminar la barbería escribe su nombre exacto: %', b.nombre;
    end if;
    select count(*) into n from public.profiles where barberia_id = b.id and role <> 'owner';
    perform public.auditar('Eliminar barbería', b.nombre || ' (' || b.codigo || ') · dueño ' || nom || ' · ' || t.email || ' · ' || n || ' cuenta(s) de equipo y clientes');
    -- 🏪 todos sus negocios (barbería y spa con el mismo correo): equipo y clientes de cada uno.
    delete from auth.users where id in (select id from public.profiles where barberia_id in (select x.id from public.barberias x where x.owner_id = t.id) and role <> 'owner');
    delete from auth.users where id = t.id;
    return jsonb_build_object('ok', true, 'eliminada', b.nombre);
  end if;
  perform public.auditar('Eliminar cuenta', case t.role when 'barber' then 'Barbero ' when 'client' then 'Cliente ' when 'socio' then 'Socio ' else '' end ||
    nom || ' · ' || t.email || coalesce(' · ' || b.nombre, ''));
  delete from auth.users where id = t.id;
  return jsonb_build_object('ok', true, 'eliminada', nom);
end $$;

-- Premium que vence este mes (barberías y clientes), para cobrar por WhatsApp.
create or replace function public.admin_por_vencer() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare fin timestamptz := greatest(((date_trunc('month', now() at time zone public.tz()) + interval '1 month')::date::timestamp) at time zone public.tz(), now() + interval '7 days');
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'rol', p.role, 'barberia', b.nombre,
      'telefono', coalesce(case when p.role = 'owner' then b.whatsapp end, p.telefono), 'premium_until', p.premium_until,
      'monto', public.plan_valor(case when p.role = 'owner' then 'barberia' else 'cliente' end, 'precio', true),
      'pago_en_revision', exists (select 1 from public.pagos g where g.user_id = p.id and g.estado = 'en_revision')) order by p.premium_until), '[]'::jsonb)
    from public.profiles p left join public.barberias b on b.id = p.barberia_id
    where p.role in ('owner', 'client') and p.plan = 'premium' and not p.suspended and p.premium_until between now() and fin);
end $$;

-- ---------------------------------------------------------------------
-- Tareas automáticas
-- ---------------------------------------------------------------------
-- Recordatorios 24 h y 2 h antes (si la barbería o el cliente es Premium).
create or replace function public.recordatorios() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0;
begin
  for r in update public.reservas x set recordado24 = true
           where x.estado in ('agendada', 'confirmada') and not x.recordado24 and x.cliente_id is not null
             and x.inicio between now() + interval '2 hours 30 minutes' and now() + interval '24 hours'
             and x.created_at < x.inicio - interval '24 hours'
             and (public.bar_tiene('recordatorios', x.barberia_id)
                  or public.tiene('cliente', 'recordatorios', public.is_premium(x.cliente_id)))
           returning x.* loop
    perform public.avisar(null, r.cliente_id, 'reserva', '⏰ Mañana tienes hora',
      public.fecha_txt(r.inicio) || '. Si no puedes ir, anula con tiempo para no perder tu abono.', 'horas', r.id);
    n := n + 1;
  end loop;
  for r in update public.reservas x set recordado2 = true, recordado24 = true
           where x.estado in ('agendada', 'confirmada') and not x.recordado2 and x.cliente_id is not null
             and x.inicio between now() and now() + interval '2 hours'
             and x.created_at < x.inicio - interval '2 hours'
             and (public.bar_tiene('recordatorios', x.barberia_id)
                  or public.tiene('cliente', 'recordatorios', public.is_premium(x.cliente_id)))
           returning x.* loop
    perform public.avisar(null, r.cliente_id, 'reserva', '💈 Tu hora es en 2 horas', public.fecha_txt(r.inicio) || '. ¡Te esperamos!', 'horas', r.id);
    n := n + 1;
  end loop;
  return n;
end $$;

drop function if exists public.limpiar();
-- Limpieza diaria (días en Reglas). Las horas atendidas se guardan (sellos, estadísticas e historial).
-- Ojo: todo DELETE lleva WHERE. Un comprobante "en revisión" nunca se borra.
create or replace function public.limpiar() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare a int; b int; c int; d int; e int;
begin
  update public.reservas set comprobante = null
  where comprobante is not null and estado <> 'en_revision' and comprobante_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  get diagnostics a = row_count;
  update public.messages set imagen = null where imagen is not null and created_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  update public.pagos set comprobante = null
  where comprobante is not null and estado <> 'en_revision' and created_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  delete from public.avisos where created_at < now() - interval '7 days';
  get diagnostics b = row_count;
  delete from public.lista_espera where fecha < current_date - 1;
  delete from public.reservas where estado = 'anulada' and coalesce(anulada_at, created_at) < now() - make_interval(days => public.regla('dias_anuladas'))
    and coalesce(devolucion, '') <> 'pendiente' and not (abono_destino = 'saldo' and saldo_hasta > now());
  get diagnostics c = row_count;
  delete from public.user_invites where created_at < now() - interval '2 days';
  delete from public.auditoria where created_at < now() - interval '365 days';
  get diagnostics d = row_count;
  delete from public.actualizaciones where created_at < now() - interval '2 years';
  get diagnostics e = row_count;
  return jsonb_build_object('comprobantes', a, 'avisos', b, 'horas_anuladas', c, 'registro', d + e);
end $$;

-- Una sola tarea por minuto que hace todo lo programado.
create or replace function public.tick() returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.liberar_vencidas();
  perform public.recordatorios();
  perform public.recordar_revisiones();
  if extract(minute from now())::int = 0 and extract(hour from now() at time zone public.tz())::int = 10 then
    perform public.avisar_vencimientos();
    perform public.limpiar();
    perform public.cumpleanos();
    -- v2.1: resumen del mes pasado (los primeros días del mes, una vez por barbería).
    if extract(day from now() at time zone public.tz())::int <= 3 then perform public.enviar_resumenes(); end if;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Eliminar mi cuenta (cliente). Los datos de la barbería se conservan anónimos.
-- ---------------------------------------------------------------------
create or replace function public.eliminar_mi_cuenta() returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'client' then raise exception 'Para cerrar una barbería o cuenta de barbero, escribe a soporte'; end if;
  update public.reservas set estado = 'anulada', motivo = 'Cuenta eliminada', anulada_at = now()
    where cliente_id = me.id and estado in ('esperando_abono', 'en_revision', 'por_aprobar', 'agendada', 'confirmada') and inicio > now();
  delete from auth.users where id = me.id;
end $$;

-- =====================================================================
-- G53b 🧩 Módulos nuevos de Barbería (NO vienen en Premium; con la venta apagada son gratis, como el núcleo).
--   Cada función revisa bar_tiene('<módulo>'). Lo que se vende (gift card, membresía, producto) entra a la Caja.
-- =====================================================================
-- 💳 Anti-falta: abono obligatorio para quien ya faltó y bloqueo tras N faltas (últimos 12 meses). El abono normal sigue FREE.
alter table public.barberias add column if not exists antifalta_abono int;
alter table public.barberias add column if not exists antifalta_faltas int;
alter table public.barberias drop constraint if exists barberias_antifalta_check;
alter table public.barberias add constraint barberias_antifalta_check check ((antifalta_abono is null or antifalta_abono between 0 and 100000)
  and (antifalta_faltas is null or antifalta_faltas between 0 and 20));
create or replace function public.bar_faltas(bid uuid, cid uuid, tel text) returns int
language sql stable security definer set search_path = '' as $$
  select count(*)::int from public.reservas r left join public.profiles c on c.id = r.cliente_id
  where r.barberia_id = bid and r.estado = 'no_vino' and r.inicio > now() - interval '365 days'
    and ((cid is not null and r.cliente_id = cid)
         or (length(public.tel_norm(tel)) >= 8 and public.tel_norm(coalesce(c.telefono, r.cliente_tel)) = public.tel_norm(tel)))
$$;
-- Lo que anti-falta le pide a este cliente: {faltas, bloqueado, abono} (null = nada).
create or replace function public.bar_antifalta(bid uuid, cid uuid, tel text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.barberias; n int;
begin
  select * into b from public.barberias where id = bid;
  if b.id is null or (coalesce(b.antifalta_abono, 0) = 0 and coalesce(b.antifalta_faltas, 0) = 0) or not public.bar_tiene('antifalta', bid) then return null; end if;
  n := public.bar_faltas(bid, cid, tel);
  if n = 0 then return null; end if;
  return jsonb_build_object('faltas', n, 'bloqueado', coalesce(b.antifalta_faltas, 0) > 0 and n >= b.antifalta_faltas,
    'abono', case when coalesce(b.antifalta_abono, 0) > 0 and (b.link_pago is not null or b.datos_transferencia is not null) then b.antifalta_abono end);
end $$;
revoke all on function public.bar_faltas(uuid, uuid, text), public.bar_antifalta(uuid, uuid, text) from public, anon, authenticated;

-- 🖼️ Portafolio: fotos de los mejores cortes en el link de reservas (/b/).
create table if not exists public.bar_portafolio (
  id          uuid primary key default gen_random_uuid(),
  barberia_id uuid not null references public.barberias (id) on delete cascade,
  foto        text not null,
  titulo      text,
  autor       uuid references public.profiles (id) on delete set null,
  created_at  timestamptz not null default now()
);
create index if not exists bar_portafolio_idx on public.bar_portafolio (barberia_id, created_at desc);
alter table public.bar_portafolio enable row level security;
create or replace function public.portafolio_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'foto', f.foto, 'titulo', f.titulo, 'mia', f.autor = me.id) order by f.created_at desc), '[]')
          from public.bar_portafolio f where f.barberia_id = me.barberia_id);
end $$;
create or replace function public.portafolio_agregar(p_foto text, p_titulo text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if not public.bar_tiene('portafolio', me.barberia_id) then raise exception 'Portafolio es un módulo 🧩: actívalo en Más → Módulos'; end if;
  if coalesce(p_foto, '') = '' or not public.img_ok(p_foto, 320000) then raise exception 'Foto no válida o muy pesada'; end if;
  if (select count(*) from public.bar_portafolio where barberia_id = me.barberia_id) >= 24 then raise exception 'Máximo 24 fotos: borra alguna para subir otra'; end if;
  insert into public.bar_portafolio (barberia_id, foto, titulo, autor) values (me.barberia_id, p_foto, left(nullif(trim(p_titulo), ''), 60), me.id);
end $$;
create or replace function public.portafolio_borrar(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  delete from public.bar_portafolio where id = p_id and barberia_id = me.barberia_id and (me.role = 'owner' or autor = me.id);
  if not found then raise exception 'Solo el dueño o quien la subió puede borrarla'; end if;
end $$;

-- G122 🖼️ Fotos viejas (base64) de la barbería → Storage: núcleo fotos.js (CFX_NUBE.pasarViejas) pide 10 y las cambia por su URL.
-- Solo el equipo de esa barbería; solo si la foto sigue igual (mismo largo) y la URL nueva es de SU carpeta. Si algo falla, queda igual.
create or replace function public.cfx_fotos_viejas() returns table (t text, id text, i int, foto text)
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; b uuid;
begin
  begin me := public.yo_activo(); exception when others then return; end;
  if me.id is null or not public.es_staff(me) then return; end if;
  b := me.barberia_id;
  return query select * from (
    select 'portada'::text, x.id::text, -1, x.portada from public.barberias x where x.id = b and x.portada like 'data:image/%'
    union all select 'servicio', x.id::text, -1, x.foto from public.servicios x where x.barberia_id = b and x.foto like 'data:image/%'
    union all select 'oferta', x.id::text, -1, x.imagen from public.ofertas x where x.barberia_id = b and x.imagen like 'data:image/%'
    union all select 'portafolio', x.id::text, -1, x.foto from public.bar_portafolio x where x.barberia_id = b and x.foto like 'data:image/%') z limit 10;
end $$;
create or replace function public.cfx_foto_pasar(p_t text, p_id text, p_i int, p_largo int, p_nueva text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; b uuid; k uuid;
begin
  begin me := public.yo_activo(); exception when others then return false; end;
  if me.id is null or not public.es_staff(me) or not public.cfx_foto_nube(p_nueva, auth.uid()) then return false; end if;
  b := me.barberia_id;
  begin k := p_id::uuid; exception when others then return false; end;
  if p_t = 'portada' then update public.barberias set portada = p_nueva where id = b and id = k and portada like 'data:image/%' and length(portada) = p_largo;
  elsif p_t = 'servicio' then update public.servicios set foto = p_nueva where barberia_id = b and id = k and foto like 'data:image/%' and length(foto) = p_largo;
  elsif p_t = 'oferta' then update public.ofertas set imagen = p_nueva where barberia_id = b and id = k and imagen like 'data:image/%' and length(imagen) = p_largo;
  elsif p_t = 'portafolio' then update public.bar_portafolio set foto = p_nueva where barberia_id = b and id = k and foto like 'data:image/%' and length(foto) = p_largo;
  else return false; end if;
  return found;
end $$;
revoke all on function public.cfx_fotos_viejas(), public.cfx_foto_pasar(text, text, int, int, text) from public, anon;
grant execute on function public.cfx_fotos_viejas(), public.cfx_foto_pasar(text, text, int, int, text) to authenticated;

-- 🎁 Gift cards: el dueño las vende (entra a la Caja) y el equipo las canjea con el código hasta agotar el saldo.
create table if not exists public.bar_giftcards (
  id          uuid primary key default gen_random_uuid(),
  barberia_id uuid not null references public.barberias (id) on delete cascade,
  codigo      text not null unique,
  monto       int not null check (monto between 1000 and 1000000),
  saldo       int not null check (saldo >= 0),
  para        text,
  de          text,
  vence       date not null,
  anulada     boolean not null default false,
  creada_por  uuid references public.profiles (id) on delete set null,
  created_at  timestamptz not null default now()
);
create index if not exists bar_giftcards_idx on public.bar_giftcards (barberia_id, created_at desc);
alter table public.bar_giftcards enable row level security;
create table if not exists public.bar_giftcard_usos (
  id          uuid primary key default gen_random_uuid(),
  giftcard_id uuid not null references public.bar_giftcards (id) on delete cascade,
  monto       int not null check (monto > 0),
  por         uuid references public.profiles (id) on delete set null,
  created_at  timestamptz not null default now()
);
alter table public.bar_giftcard_usos enable row level security;
create or replace function public.giftcard_json(g public.bar_giftcards) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', g.id, 'codigo', g.codigo, 'monto', g.monto, 'saldo', g.saldo, 'para', g.para, 'de', g.de, 'vence', g.vence,
    'anulada', g.anulada, 'vigente', not g.anulada and g.saldo > 0 and g.vence >= (now() at time zone public.tz())::date, 'created_at', g.created_at)
$$;
create or replace function public.giftcard_crear(p_monto int, p_para text default null, p_de text default null, p_medio text default 'efectivo') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; g public.bar_giftcards; c text;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño vende gift cards'; end if;
  if not public.bar_tiene('giftcards', me.barberia_id) then raise exception 'Gift cards es un módulo 🧩: actívalo en Más → Módulos'; end if;
  if coalesce(p_monto, 0) not between 1000 and 1000000 then raise exception 'Monto entre $1.000 y $1.000.000'; end if;
  if (select count(*) from public.bar_giftcards where barberia_id = me.barberia_id and created_at > now() - interval '1 day') >= 50 then raise exception 'Máximo 50 gift cards por día'; end if;
  loop
    c := 'GC' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6));
    exit when not exists (select 1 from public.bar_giftcards where codigo = c);
  end loop;
  insert into public.bar_giftcards (barberia_id, codigo, monto, saldo, para, de, vence, creada_por)
  values (me.barberia_id, c, p_monto, p_monto, left(nullif(trim(p_para), ''), 60), left(nullif(trim(p_de), ''), 60),
          (now() at time zone public.tz())::date + 365, me.id) returning * into g;
  insert into public.caja (barberia_id, barbero_id, servicio, monto, medio, cliente_nombre, nota, created_by)
  values (me.barberia_id, me.id, '🎁 Gift card ' || c, p_monto, case when p_medio = 'transferencia' then 'transferencia' else 'efectivo' end,
          g.de, 'Gift card para ' || coalesce(g.para, '—'), me.id);
  return public.giftcard_json(g);
end $$;
create or replace function public.giftcard_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  return (select coalesce(jsonb_agg(public.giftcard_json(g) order by g.created_at desc), '[]') from
    (select * from public.bar_giftcards where barberia_id = me.barberia_id order by created_at desc limit 100) g);
end $$;
create or replace function public.giftcard_buscar(p_codigo text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; g public.bar_giftcards;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  select * into g from public.bar_giftcards where barberia_id = me.barberia_id and codigo = upper(regexp_replace(coalesce(p_codigo, ''), '[^A-Za-z0-9]', '', 'g'));
  if g.id is null then raise exception 'No existe una gift card con ese código'; end if;
  return public.giftcard_json(g);
end $$;
create or replace function public.giftcard_canjear(p_codigo text, p_monto int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; g public.bar_giftcards;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if not public.bar_tiene('giftcards', me.barberia_id) then raise exception 'Gift cards es un módulo 🧩: actívalo en Más → Módulos'; end if;
  select * into g from public.bar_giftcards where barberia_id = me.barberia_id and codigo = upper(regexp_replace(coalesce(p_codigo, ''), '[^A-Za-z0-9]', '', 'g')) for update;
  if g.id is null then raise exception 'No existe una gift card con ese código'; end if;
  if g.anulada then raise exception 'Esta gift card está anulada'; end if;
  if g.vence < (now() at time zone public.tz())::date then raise exception 'Esta gift card venció el %', to_char(g.vence, 'DD/MM/YYYY'); end if;
  if coalesce(p_monto, 0) <= 0 then raise exception 'Escribe cuánto se descuenta'; end if;
  if p_monto > g.saldo then raise exception 'Le queda $% de saldo', replace(to_char(g.saldo, 'FM999,999,999'), ',', '.'); end if;
  update public.bar_giftcards set saldo = saldo - p_monto where id = g.id returning * into g;
  insert into public.bar_giftcard_usos (giftcard_id, monto, por) values (g.id, p_monto, me.id);
  return public.giftcard_json(g);
end $$;
create or replace function public.giftcard_anular(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  update public.bar_giftcards set anulada = true where id = p_id and barberia_id = me.barberia_id;
end $$;

-- 🔁 Membresía: plan mensual de cortes por cliente (ej. 4 al mes). Cobrar/renovar suma meses y entra a la Caja.
create table if not exists public.bar_membresias (
  id          uuid primary key default gen_random_uuid(),
  barberia_id uuid not null references public.barberias (id) on delete cascade,
  cliente_id  uuid references public.profiles (id) on delete set null,
  nombre      text not null,
  tel         text,
  cortes      int not null check (cortes between 1 and 31),
  precio      int not null default 0 check (precio between 0 and 1000000),
  hasta       date not null,
  activa      boolean not null default true,
  created_at  timestamptz not null default now()
);
create index if not exists bar_membresias_idx on public.bar_membresias (barberia_id, activa);
alter table public.bar_membresias enable row level security;
create table if not exists public.bar_membresia_usos (
  id           uuid primary key default gen_random_uuid(),
  membresia_id uuid not null references public.bar_membresias (id) on delete cascade,
  por          uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now()
);
create index if not exists bar_membresia_usos_idx on public.bar_membresia_usos (membresia_id, created_at);
alter table public.bar_membresia_usos enable row level security;
create or replace function public.membresia_json(m public.bar_membresias, plata boolean) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', m.id, 'nombre', m.nombre, 'tel', m.tel, 'cliente_id', m.cliente_id, 'cortes', m.cortes,
    'precio', case when plata then m.precio end, 'hasta', m.hasta, 'activa', m.activa,
    'vigente', m.activa and m.hasta >= (now() at time zone public.tz())::date,
    'usados', u.n, 'quedan', greatest(0, m.cortes - u.n))
  from (select count(*)::int n from public.bar_membresia_usos x where x.membresia_id = m.id
        and x.created_at >= date_trunc('month', now() at time zone public.tz()) at time zone public.tz()) u
$$;
-- p = {id?, cliente_id?, nombre, tel, cortes, precio, meses (cobrar ahora; 0 = solo editar), medio}
create or replace function public.membresia_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; m public.bar_membresias; meses int := greatest(0, least(12, coalesce(nullif(p ->> 'meses', '')::int, 0)));
  cli uuid := nullif(p ->> 'cliente_id', '')::uuid; hoy date := (now() at time zone public.tz())::date;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  if not public.bar_tiene('membresia', me.barberia_id) then raise exception 'Membresía es un módulo 🧩: actívalo en Más → Módulos'; end if;
  if cli is not null and not exists (select 1 from public.profiles where id = cli and barberia_id = me.barberia_id and role = 'client') then cli := null; end if;
  if nullif(p ->> 'id', '') is null then
    if length(trim(coalesce(p ->> 'nombre', ''))) < 2 then raise exception 'Escribe el nombre del cliente'; end if;
    if (select count(*) from public.bar_membresias where barberia_id = me.barberia_id and activa) >= 300 then raise exception 'Máximo 300 membresías activas'; end if;
    insert into public.bar_membresias (barberia_id, cliente_id, nombre, tel, cortes, precio, hasta)
    values (me.barberia_id, cli, left(trim(p ->> 'nombre'), 60), nullif(public.tel_norm(p ->> 'tel'), ''),
            greatest(1, least(31, coalesce(nullif(p ->> 'cortes', '')::int, 4))), greatest(0, least(1000000, coalesce(nullif(p ->> 'precio', '')::int, 0))),
            hoy - 1) returning * into m;
  else
    update public.bar_membresias set
      nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 60), nombre),
      tel = case when p ? 'tel' then nullif(public.tel_norm(p ->> 'tel'), '') else tel end,
      cliente_id = case when p ? 'cliente_id' then cli else cliente_id end,
      cortes = case when p ? 'cortes' then greatest(1, least(31, (p ->> 'cortes')::int)) else cortes end,
      precio = case when p ? 'precio' then greatest(0, least(1000000, coalesce(nullif(p ->> 'precio', '')::int, 0))) else precio end,
      activa = case when p ? 'activa' then coalesce((p ->> 'activa')::boolean, true) else activa end
    where id = (p ->> 'id')::uuid and barberia_id = me.barberia_id returning * into m;
    if m.id is null then raise exception 'Membresía no encontrada'; end if;
  end if;
  if meses > 0 then
    update public.bar_membresias set activa = true, hasta = (greatest(hasta, hoy - 1) + make_interval(months => meses))::date
    where id = m.id returning * into m;
    if m.precio > 0 then
      insert into public.caja (barberia_id, barbero_id, servicio, monto, medio, cliente_id, cliente_nombre, nota, created_by)
      values (me.barberia_id, me.id, '🔁 Membresía ' || m.cortes || case when (select rubro from public.barberias where id = me.barberia_id) = 'spa' then ' sesiones' else ' cortes' end || case when meses > 1 then ' x' || meses || ' meses' else '' end,
              m.precio * meses, case when p ->> 'medio' = 'transferencia' then 'transferencia' else 'efectivo' end, m.cliente_id, m.nombre, 'Membresía', me.id);
    end if;
  end if;
  -- G109: pausada o con otro precio → se apaga el ⚡ pago automático (el cliente lo vuelve a activar con el precio nuevo).
  if to_regclass('public.cfx_mp_neg_subs') is not null and exists (select 1 from public.cfx_mp_neg_subs s where s.ref = 'memb:' || m.id and s.estado <> 'cancelada'
       and (not m.activa or s.monto <> m.precio)) then
    perform public.cfx_mp_neg_sub_cancelar('memb:' || m.id);
  end if;
  return public.membresia_json(m, true) || jsonb_build_object('auto', public.cfx_mp_neg_sub_ver('memb:' || m.id));
end $$;
create or replace function public.membresia_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  return (select coalesce(jsonb_agg(public.membresia_json(m, me.role = 'owner') || jsonb_build_object('auto', public.cfx_mp_neg_sub_ver('memb:' || m.id)) order by m.activa desc, m.nombre), '[]')
          from public.bar_membresias m where m.barberia_id = me.barberia_id and (me.role = 'owner' or m.activa));
end $$;
create or replace function public.membresia_usar(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; m public.bar_membresias; j jsonb;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if not public.bar_tiene('membresia', me.barberia_id) then raise exception 'Membresía es un módulo 🧩: actívalo en Más → Módulos'; end if;
  select * into m from public.bar_membresias where id = p_id and barberia_id = me.barberia_id for update;
  if m.id is null then raise exception 'Membresía no encontrada'; end if;
  j := public.membresia_json(m, false);
  if not (j ->> 'vigente')::boolean then raise exception 'La membresía de % está vencida: cobra el mes para renovarla', m.nombre; end if;
  if (j ->> 'quedan')::int <= 0 then raise exception '% ya usó sus % cortes de este mes', m.nombre, m.cortes; end if;
  insert into public.bar_membresia_usos (membresia_id, por) values (m.id, me.id);
  return public.membresia_json(m, me.role = 'owner');
end $$;
-- El cliente ve su membresía (solo si su barbería tiene el módulo).
create or replace function public.mi_membresia() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'client' or not public.bar_tiene('membresia', me.barberia_id) then return null; end if;
  return (select public.membresia_json(m, true) || jsonb_build_object('mp', public.cfx_mp_neg_mp((select owner_id from public.barberias b where b.id = m.barberia_id)), 'auto', public.cfx_mp_neg_sub_ver('memb:' || m.id))
          from public.bar_membresias m
          where m.barberia_id = me.barberia_id and m.activa and (m.cliente_id = me.id or (m.cliente_id is null and length(m.tel) >= 8 and m.tel = public.tel_norm(me.telefono)))
          order by m.hasta desc limit 1);
end $$;

-- 🛍️ Productos y stock: se venden en la Caja (pomadas, ceras…) y el stock baja solo.
create table if not exists public.bar_productos (
  id          uuid primary key default gen_random_uuid(),
  barberia_id uuid not null references public.barberias (id) on delete cascade,
  nombre      text not null,
  precio      int not null check (precio between 0 and 1000000),
  stock       int not null default 0 check (stock between 0 and 100000),
  activo      boolean not null default true,
  created_at  timestamptz not null default now()
);
create index if not exists bar_productos_idx on public.bar_productos (barberia_id, activo);
alter table public.bar_productos enable row level security;
create or replace function public.productos_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  -- El barbero no ve montos (v2.0): vende al precio que puso el dueño.
  return (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'nombre', x.nombre, 'stock', x.stock, 'activo', x.activo,
            'precio', case when me.role = 'owner' then x.precio end) order by x.activo desc, x.nombre), '[]')
          from public.bar_productos x where x.barberia_id = me.barberia_id and (me.role = 'owner' or x.activo));
end $$;
create or replace function public.producto_guardar(p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  if not public.bar_tiene('productos', me.barberia_id) then raise exception 'Productos es un módulo 🧩: actívalo en Más → Módulos'; end if;
  if nullif(p ->> 'id', '') is null then
    if length(trim(coalesce(p ->> 'nombre', ''))) < 2 then raise exception 'Escribe el nombre del producto'; end if;
    if (select count(*) from public.bar_productos where barberia_id = me.barberia_id) >= 100 then raise exception 'Máximo 100 productos'; end if;
    insert into public.bar_productos (barberia_id, nombre, precio, stock)
    values (me.barberia_id, left(trim(p ->> 'nombre'), 60), greatest(0, least(1000000, coalesce(nullif(p ->> 'precio', '')::int, 0))),
            greatest(0, least(100000, coalesce(nullif(p ->> 'stock', '')::int, 0))));
  else
    update public.bar_productos set
      nombre = coalesce(left(nullif(trim(p ->> 'nombre'), ''), 60), nombre),
      precio = case when p ? 'precio' then greatest(0, least(1000000, coalesce(nullif(p ->> 'precio', '')::int, 0))) else precio end,
      stock = case when p ? 'stock' then greatest(0, least(100000, coalesce(nullif(p ->> 'stock', '')::int, 0))) else stock end,
      activo = case when p ? 'activo' then coalesce((p ->> 'activo')::boolean, true) else activo end
    where id = (p ->> 'id')::uuid and barberia_id = me.barberia_id;
    if not found then raise exception 'Producto no encontrado'; end if;
  end if;
end $$;
create or replace function public.producto_vender(p_id uuid, p_cant int default 1, p_medio text default 'efectivo') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; x public.bar_productos; n int := coalesce(p_cant, 1);
begin
  me := public.yo_activo();
  if not public.es_staff(me) then raise exception 'Solo la barbería'; end if;
  if not public.bar_tiene('productos', me.barberia_id) then raise exception 'Productos es un módulo 🧩: actívalo en Más → Módulos'; end if;
  if n not between 1 and 100 then raise exception 'Cantidad no válida'; end if;
  select * into x from public.bar_productos where id = p_id and barberia_id = me.barberia_id and activo for update;
  if x.id is null then raise exception 'Producto no encontrado'; end if;
  if x.stock < n then raise exception 'No alcanza: quedan % de %', x.stock, x.nombre; end if;
  update public.bar_productos set stock = stock - n where id = x.id returning * into x;
  insert into public.caja (barberia_id, barbero_id, servicio, monto, medio, nota, created_by)
  values (me.barberia_id, me.id, left('🛍️ ' || x.nombre || case when n > 1 then ' x' || n else '' end, 80), x.precio * n,
          case when p_medio = 'transferencia' then 'transferencia' else 'efectivo' end, 'Producto', me.id);
  return jsonb_build_object('nombre', x.nombre, 'stock', x.stock);
end $$;

-- ⏳ Lista de espera: cuántos esperan hoy y mañana (para el Inicio del equipo).
create or replace function public.espera_resumen() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles; hoy date := (now() at time zone public.tz())::date;
begin
  me := public.yo_activo();
  if not public.es_staff(me) or not public.bar_tiene('espera', me.barberia_id) then return null; end if;
  return (select jsonb_build_object('hoy', count(*) filter (where e.fecha = hoy), 'manana', count(*) filter (where e.fecha = hoy + 1),
            'nombres', coalesce(jsonb_agg(public.nombre_de(c) order by e.fecha) filter (where e.fecha = hoy), '[]'))
          from public.lista_espera e join public.profiles c on c.id = e.cliente_id
          where e.barberia_id = me.barberia_id and not e.avisado and e.fecha between hoy and hoy + 1
            and (me.role = 'owner' or e.barbero_id is null or e.barbero_id = me.id));
end $$;

-- ---------------------------------------------------------------------
-- Permisos: nadie sin sesión ejecuta nada (salvo 3 funciones públicas);
-- con sesión, cada función revisa quién llama; las internas, solo el servidor.
-- ---------------------------------------------------------------------
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated;
grant execute on function public.barberia_publica(text), public.ajustes_publicos(), public.config_publica() to anon;
-- v2.0: vista libre y link personal de la reserva (sin cuenta).
grant execute on function public.vista_publica(text), public.ocupacion_publica(text, date, date, text),
  public.reservar_invitado(text, uuid, timestamptz, uuid[], text, text), public.reserva_ver(text),
  public.reserva_comprobante(text, text, text), public.reserva_cancelar(text), public.reserva_reagendar(text, timestamptz),
  public.reserva_calificar(text, int, text) to anon;
-- v2.1: página de registro de barberías (quién invita).
grant execute on function public.ref_publico(text) to anon;

do $$
declare f text;
begin
  foreach f in array array[
    'public.preparar_invitacion(uuid, text, text, text, text, text, text)', 'public.cancelar_invitacion(text)',
    'public.cuenta_creada(uuid)', 'public.puede_restablecer(uuid, uuid)', 'public.marcar_clave_temporal(uuid)',
    'public.tomar_push()', 'public.terminar_push(uuid[], uuid[], uuid[])', 'public.quitar_endpoint(text)', 'public.secretos()',
    'public.avisar(uuid, uuid, text, text, text, text, uuid, uuid)', 'public.extender_premium(uuid, uuid)',
    'public.notificar_reserva(public.reservas)', 'public.avisar_espera(uuid, uuid, timestamptz)', 'public.liberar_vencidas()',
    'public.recordatorios()', 'public.limpiar()', 'public.tick()', 'public.avisar_vencimientos()',
    'public.reserva_staff(uuid)', 'public.nuevo_codigo()', 'public.nueva_key()',
    'public.auditar(text, text)', 'public.dar_premium(uuid, int, int, text, text)', 'public.cancelar_reserva(public.reservas, uuid)',
    'public.reagendar_reserva(public.reservas, timestamptz)', 'public.subir_comprobante(uuid, text, text)', 'public.reserva_por_token(text)',
    'public.calificar_visita(public.reservas, int, text)', 'public.recordar_revisiones()', 'public.armar_reserva(uuid, uuid, timestamptz, uuid[], boolean)',
    'public.nota_cliente(uuid, uuid, text)', 'public.en_lista_negra(uuid, uuid, text)', 'public.handle_new_user()',
    'public.avisar_gestores(uuid, text, text, text, text)', 'public.metricas_mes(uuid, date)', 'public.no_vuelven_de(uuid)',
    'public.enviar_resumenes()', 'public.cumpleanos()', 'public.nuevo_ref()']
  loop
    execute 'revoke execute on function ' || f || ' from authenticated';
  end loop;
end $$;

-- La Edge Function usa la clave de servidor (service_role), que puede llamar a todo.
do $$ begin
  execute 'grant execute on all functions in schema public to service_role';
exception when undefined_object then null; end $$;

-- ---------------------------------------------------------------------
-- Tareas programadas (Supabase: pg_cron + pg_net)
-- ---------------------------------------------------------------------
insert into public.app_settings (key, value)
values ('url_enviar', 'https://gxlabxuttnxvzkucckef.supabase.co/functions/v1/enviar')
on conflict (key) do nothing;
-- G99 a ⚡ Dónde avisa Mercado Pago (núcleo cfx_mp_notif): la función "enviar".
create or replace function public.cfx_mp_aviso_url_app() returns text language sql stable security definer set search_path = '' as $f$ select value from public.app_settings where key = 'url_enviar' $f$;
revoke all on function public.cfx_mp_aviso_url_app() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron with schema pg_catalog;
    create extension if not exists pg_net with schema extensions;
    perform cron.unschedule(jobid) from cron.job where jobname in ('barberia-tick', 'barberia-push');
    perform cron.schedule('barberia-tick', '* * * * *', 'select public.tick()');
    perform cron.schedule('barberia-push', '* * * * *',
      $q$select net.http_post(url := (select value from public.app_settings where key = 'url_enviar'),
                               headers := '{"Content-Type": "application/json"}'::jsonb, body := '{}'::jsonb)$q$);
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Actualizaciones (v1.2): al correr este archivo con una versión nueva, se libera sola
-- y les llega un push a todos para que toquen "Actualizar". Queda en el historial.
-- ---------------------------------------------------------------------
create table if not exists public.actualizaciones (
  id          uuid primary key default gen_random_uuid(),
  version     text not null,
  notas       text,
  avisados    int not null default 0,
  created_at  timestamptz not null default now()
);
alter table public.actualizaciones enable row level security;

create or replace function public.admin_actualizacion_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_gestor() then raise exception 'Solo CodeFix'; end if;
  return jsonb_build_object(
    'db_version', public.db_version(),
    'liberada', (select value from public.app_settings where key = 'version_liberada'),
    'historial', (select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) from (
      select version, notas, avisados, created_at from public.actualizaciones order by created_at desc limit 10) x));
end $$;
grant execute on function public.admin_actualizacion_estado() to authenticated;
revoke execute on function public.admin_actualizacion_estado() from public, anon;

-- Liberar una versión (botón del admin o del Centro de Mando): queda para todos y les llega el aviso por push.
-- Ya no se libera sola al correr este archivo: la base se actualiza sola y tú liberas cuando la pruebes.
create or replace function public.admin_liberar(p_version text default null) returns int
language plpgsql security definer set search_path = '' as $$
declare
  lib text := (select value from public.app_settings where key = 'version_liberada');
  v text := coalesce(nullif(trim(p_version), ''), public.db_version());
  n int := 0;
begin
  if not public.is_admin() then raise exception 'Solo el administrador libera versiones'; end if;
  if v !~ '^[0-9]+(\.[0-9]+){0,2}$' then raise exception 'Versión no válida'; end if;
  if lib is distinct from v then
    insert into public.app_settings (key, value) values ('version_liberada', v)
    on conflict (key) do update set value = excluded.value;
    -- El aviso "🚀 Nueva versión disponible" lo manda cfx_avisar_version (núcleo) con las notas que se escriben al liberar
    -- en el Centro de Mando (una sola vez por versión, igual en las 7 apps).
    insert into public.actualizaciones (version, notas, avisados) values (v, public.notas_version(), n);
  end if;
  return n;
end $$;
revoke execute on function public.admin_liberar(text) from public, anon;
grant execute on function public.admin_liberar(text) to authenticated;
-- =====================================================================
-- v2.9 · Limpieza y respaldo
--   · Avisos y mensajes se guardan 30 días (antes se avisa). Cada persona borra un aviso (✕) o un chat completo.
--   · Cada lunes: servicios ocultos y ofertas vencidas, para borrarlos si ya no se ofrecen.
--   · El dueño descarga el respaldo de su barbería en Excel. Funciones cfx_* para el Centro de Mando.
-- =====================================================================
alter table public.profiles add column if not exists aviso_limpieza_at timestamptz;

create or replace function public.mis_avisos() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  if auth.uid() is null then return '[]'::jsonb; end if;
  update public.avisos set entregado_at = now() where para = auth.uid() and entregado_at is null;
  select coalesce(jsonb_agg(x order by x.created_at desc), '[]'::jsonb) into r from (
    select a.id, a.tipo, a.titulo, a.cuerpo, a.url, a.created_at, a.visto_at, a.reserva_id,
           case when a.de is null then 'Sistema' else public.nombre_de(p) end as de
    from public.avisos a left join public.profiles p on p.id = a.de
    where a.para = auth.uid() and a.tipo <> 'chat' and not a.oculto and a.created_at > now() - interval '30 days'
    order by a.created_at desc limit 80) x;
  return r;
end $$;

create or replace function public.ocultar_aviso(p_id uuid) returns void
language sql security definer set search_path = '' as $$
  update public.avisos set oculto = true, visto_at = coalesce(visto_at, now()), entregado_at = coalesce(entregado_at, now())
  where id = p_id and para = auth.uid()
$$;

-- Borrar un chat completo (para ambos).
create or replace function public.chat_borrar(p_other uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare n int; me public.profiles := public.yo_activo();
begin
  delete from public.messages where (sender = me.id and recipient = p_other) or (sender = p_other and recipient = me.id);
  get diagnostics n = row_count;
  return n;
end $$;

-- Cada lunes: al dueño, sus servicios ocultos y ofertas vencidas o apagadas.
create or replace function public.recordar_catalogo() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; k int := 0;
begin
  for r in select b.owner_id,
             (select count(*) from public.servicios s where s.barberia_id = b.id and not s.visible and s.created_at < now() - interval '30 days') as sv,
             (select count(*) from public.ofertas o where o.barberia_id = b.id and (not o.activa or o.hasta < (now() at time zone public.tz())::date - 7)) as ofe
           from public.barberias b where b.owner_id is not null
  loop
    continue when r.sv + r.ofe = 0;
    perform public.avisar(null, r.owner_id, 'aviso', '🧹 Ordena tu catálogo',
      concat_ws(' y ', case when r.sv = 1 then '1 servicio oculto' when r.sv > 1 then r.sv || ' servicios ocultos' end,
                       case when r.ofe = 1 then '1 oferta vencida' when r.ofe > 1 then r.ofe || ' ofertas vencidas' end)
        || '. Si ya no los ofreces, bórralos en Más → Servicios y Ofertas.', 'mas');
    k := k + 1;
  end loop;
  return k;
end $$;

create or replace function public.limpiar() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare a int; b int; c int; d int; e int; r record;
begin
  update public.reservas set comprobante = null
  where comprobante is not null and estado <> 'en_revision' and comprobante_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  get diagnostics a = row_count;
  update public.messages set imagen = null where imagen is not null and created_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  update public.pagos set comprobante = null
  where comprobante is not null and estado <> 'en_revision' and created_at < now() - make_interval(days => public.regla('dias_comprobantes'));
  -- v2.9: avisos y mensajes se guardan 30 días; antes se avisa (máx. 1 vez por semana, al menos 2 días antes).
  for r in select p.id,
             (select count(*) from public.messages x where (x.sender = p.id or x.recipient = p.id) and x.created_at < now() - interval '21 days') as ms,
             (select count(*) from public.avisos x where x.para = p.id and x.tipo <> 'chat' and not x.oculto and x.created_at < now() - interval '21 days') as av
           from public.profiles p
           where not p.suspended and (p.aviso_limpieza_at is null or p.aviso_limpieza_at < now() - interval '7 days')
             and (exists (select 1 from public.messages x where (x.sender = p.id or x.recipient = p.id) and x.created_at < now() - interval '28 days')
               or exists (select 1 from public.avisos x where x.para = p.id and x.tipo <> 'chat' and not x.oculto and x.created_at < now() - interval '28 days'))
  loop
    perform public.avisar(null, r.id, 'aviso', '🧹 Limpieza automática',
      concat_ws(' y ', case when r.ms = 1 then '1 mensaje' when r.ms > 1 then r.ms || ' mensajes' end, case when r.av = 1 then '1 aviso' when r.av > 1 then r.av || ' avisos' end)
        || ' con más de 30 días se borran solos en los próximos días. Tus horas, clientes y caja no se tocan.', null);
    update public.profiles set aviso_limpieza_at = now() where id = r.id;
  end loop;
  delete from public.avisos where created_at < now() - interval '30 days';
  get diagnostics b = row_count;
  delete from public.messages where created_at < now() - interval '30 days';
  if extract(isodow from now() at time zone public.tz()) = 1 then perform public.recordar_catalogo(); end if;
  delete from public.lista_espera where fecha < current_date - 1;
  delete from public.reservas where estado = 'anulada' and coalesce(anulada_at, created_at) < now() - make_interval(days => public.regla('dias_anuladas'))
    and coalesce(devolucion, '') <> 'pendiente' and not (abono_destino = 'saldo' and saldo_hasta > now());
  get diagnostics c = row_count;
  delete from public.user_invites where created_at < now() - interval '2 days';
  delete from public.auditoria where created_at < now() - interval '365 days';
  get diagnostics d = row_count;
  delete from public.actualizaciones where created_at < now() - interval '2 years';
  get diagnostics e = row_count;
  return jsonb_build_object('comprobantes', a, 'avisos', b, 'horas_anuladas', c, 'registro', d + e);
end $$;

-- Respaldo de la barbería (Excel): clientes, horas, servicios, caja, ofertas y calificaciones. Solo el dueño.
create or replace function public.mi_respaldo() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles := public.yo_activo(); b uuid;
begin
  if me.role <> 'owner' then raise exception 'Solo el dueño de la barbería'; end if;
  b := me.barberia_id;
  return jsonb_build_object(
    'Clientes', (select coalesce(jsonb_agg(x order by x.nombre), '[]') from (select public.nombre_de(p) as nombre, p.email as correo, p.telefono,
        public.is_premium(p.id) as premium, p.created_at as creado from public.profiles p where p.barberia_id = b and p.role = 'client') x),
    'Horas', (select coalesce(jsonb_agg(x order by x.inicio), '[]') from (select r.inicio, public.nombre_de(br) as barbero, coalesce(public.nombre_de(c), r.cliente_nombre) as cliente,
        (select string_agg(coalesce(e ->> 'nombre', '?'), ', ') from jsonb_array_elements(r.servicios) e) as servicios, r.total, r.abono, r.estado, r.nota
        from public.reservas r left join public.profiles br on br.id = r.barbero_id left join public.profiles c on c.id = r.cliente_id where r.barberia_id = b) x),
    'Servicios', (select coalesce(jsonb_agg(x order by x.orden), '[]') from (select nombre, precio, duracion, categoria, descripcion, visible, orden from public.servicios where barberia_id = b) x),
    'Caja', (select coalesce(jsonb_agg(x order by x.fecha), '[]') from (select k.fecha, public.nombre_de(br) as barbero, k.servicio, k.monto, k.abono, k.propina, k.medio,
        coalesce(public.nombre_de(c), k.cliente_nombre) as cliente, k.nota from public.caja k left join public.profiles br on br.id = k.barbero_id
        left join public.profiles c on c.id = k.cliente_id where k.barberia_id = b) x),
    'Ofertas', (select coalesce(jsonb_agg(x order by x.creada), '[]') from (select titulo, detalle, precio, vip, activa, hasta, created_at as creada from public.ofertas where barberia_id = b) x),
    'Calificaciones', (select coalesce(jsonb_agg(x order by x.fecha), '[]') from (select created_at as fecha, autor, cliente_nombre as cliente, estrellas, motivo, comentario
        from public.calificaciones where barberia_id = b) x));
end $$;

-- ---------- Centro de Mando: respaldo y limpieza (común a las 6 apps) ----------
create or replace function public.cfx_es_admin() returns void language plpgsql stable security definer set search_path = '' as $$
begin if not public.is_admin() then raise exception 'Solo el administrador'; end if; end $$;

create or replace function public.cfx_respaldo() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object(
    'Barberías', (select coalesce(jsonb_agg(x order by x.creada), '[]') from (select b.nombre, b.codigo, o.email as dueno, b.whatsapp, b.direccion,
        public.is_premium(o.id) as premium, (select count(*) from public.profiles p where p.barberia_id = b.id and p.role = 'client') as clientes,
        (select count(*) from public.profiles p where public.del_equipo(p, b.id)) as barberos, b.created_at as creada
      from public.barberias b left join public.profiles o on o.id = b.owner_id) x),
    'Cuentas', (select coalesce(jsonb_agg(x order by x.creada), '[]') from (select p.email as correo, public.nombre_de(p) as nombre, p.role as rol, b.nombre as barberia,
        p.suspended as suspendida, p.created_at as creada from public.profiles p left join public.barberias b on b.id = p.barberia_id) x),
    'Pagos', (select coalesce(jsonb_agg(to_jsonb(g) - 'comprobante' order by g.created_at), '[]') from public.pagos g),
    'Keys', (select coalesce(jsonb_agg(to_jsonb(l) - 'key' - 'code' order by l.created_at), '[]') from public.licenses l),
    'Ajustes', (select coalesce(jsonb_agg(jsonb_build_object('clave', key, 'valor', value) order by key), '[]') from public.app_settings),
    'Registro', (select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at), '[]') from public.auditoria a));
end $$;

create or replace function public.cfx_limpieza_app() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_array(
    jsonb_build_object('clave', 'comprobantes', 'titulo', 'Comprobantes revisados', 'detalle', 'Fotos de abonos y pagos ya revisados (más de 7 días).',
      'filas', (select count(*) from public.reservas where comprobante is not null and estado <> 'en_revision' and comprobante_at < now() - interval '7 days')
             + (select count(*) from public.pagos where comprobante is not null and estado <> 'en_revision')),
    jsonb_build_object('clave', 'fotos_chat', 'titulo', 'Fotos del chat', 'detalle', 'Más de 7 días.', 'filas', (select count(*) from public.messages where imagen is not null and created_at < now() - interval '7 days')),
    jsonb_build_object('clave', 'avisos', 'titulo', 'Avisos', 'detalle', 'Más de 2 días (se borran solos a los 30).', 'filas', (select count(*) from public.avisos where created_at < now() - interval '2 days')),
    jsonb_build_object('clave', 'anuladas', 'titulo', 'Horas anuladas', 'detalle', 'Más de 7 días, sin devolución pendiente ni saldo vigente.',
      'filas', (select count(*) from public.reservas where estado = 'anulada' and coalesce(anulada_at, created_at) < now() - interval '7 days'
        and coalesce(devolucion, '') <> 'pendiente' and not (abono_destino = 'saldo' and saldo_hasta > now()))));
end $$;

create or replace function public.cfx_limpiar_app(p_clave text) returns int
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((public.admin_limpiar(p_clave) ->> 'borrados')::int, 0);
end $$;

revoke all on function public.recordar_catalogo() from public, anon, authenticated;
revoke all on function public.ocultar_aviso(uuid), public.chat_borrar(uuid), public.mi_respaldo(), public.cfx_es_admin(), public.cfx_respaldo(), public.cfx_limpieza_app(), public.cfx_limpiar_app(text) from public, anon;
grant execute on function public.ocultar_aviso(uuid), public.chat_borrar(uuid), public.mi_respaldo(), public.cfx_respaldo(), public.cfx_limpieza_app(), public.cfx_limpiar_app(text) to authenticated;



-- ---------- Ganchos para el núcleo (pagos): dueño = negocio (su Premium es el de la barbería), cliente = cliente ----------
create or replace function public.cfx_yo() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', p.id, 'email', p.email, 'nombre', public.nombre_de(p), 'premium_hasta', p.premium_until, 'creado', p.created_at,
    'rol', case p.role when 'owner' then 'negocio' when 'client' then 'cliente' when 'barber' then 'otro' else 'admin' end)
  from public.profiles p where p.id = auth.uid()
$$;
create or replace function public.cfx_dar_premium(p_cuenta uuid, p_rol text, p_dias int) returns timestamptz
language sql security definer set search_path = '' as $$
  update public.profiles set plan = 'premium', premium_until = greatest(coalesce(case when plan = 'premium' then premium_until end, now()), now()) + make_interval(days => p_dias)
  where id = p_cuenta returning premium_until
$$;
create or replace function public.cfx_avisar(p_cuenta uuid, p_titulo text, p_cuerpo text) returns void
language sql security definer set search_path = '' as $$ select public.avisar(null, p_cuenta, 'plan', p_titulo, p_cuerpo, 'plan') $$;
create or replace function public.cfx_avisar_admin(p_titulo text, p_cuerpo text) returns void
language sql security definer set search_path = '' as $$ select public.avisar_gestores(null, null, p_titulo, p_cuerpo, 'pagos') $$;

-- Ganchos de administración para el núcleo (planes, textos, a quién avisar y verificación).
create or replace function public.cfx_planes_app() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('grupo', case when grupo = 'barberia' then 'negocio' else 'cliente' end, 'clave', clave, 'free', free, 'premium', premium) order by grupo, clave), '[]')
  from public.planes where clave not in ('precio')
$$;
create or replace function public.cfx_plan_guardar_app(p_grupo text, p_clave text, p_free jsonb, p_premium jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare f int := case jsonb_typeof(p_free) when 'boolean' then (p_free::text = 'true')::int else (p_free #>> '{}')::numeric::int end;
        p int := case jsonb_typeof(p_premium) when 'boolean' then (p_premium::text = 'true')::int else (p_premium #>> '{}')::numeric::int end;
begin
  update public.planes set free = f, premium = p where grupo = case when p_grupo = 'negocio' then 'barberia' else 'cliente' end and clave = p_clave;
  if not found then raise exception 'Plan no válido'; end if;
end $$;
create or replace function public.cfx_textos_app() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('clave', clave, 'valor', valor) order by clave), '[]') from public.textos
$$;
create or replace function public.cfx_texto_guardar_app(p_clave text, p_valor text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.textos set valor = p_valor where clave = p_clave;
  if not found then raise exception 'Texto no encontrado'; end if;
end $$;
create or replace function public.cfx_destinatarios(p_destino text) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select id from public.profiles where not suspended and role in ('owner', 'barber', 'client')
    and (p_destino = 'todos' or (p_destino = 'negocios' and role = 'owner') or (p_destino = 'clientes' and role = 'client')
      or (p_destino = 'premium' and public.is_premium(id)) or (p_destino = 'gratis' and not public.is_premium(id)))
$$;
create or replace function public.cfx_marcar_verificado(p_cuenta uuid, p_si boolean) returns void
language sql security definer set search_path = '' as $$ select null::void $$;

-- Guía para partir (núcleo · ayuda): lo que le falta configurar a la barbería. Se marca solo cuando lo hace.
create or replace function public.cfx_guia_app() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((select jsonb_build_array(
    jsonb_build_object('k', 'perfil', 't', 'Nombre, logo y dirección', 'd', 'Así te reconocen tus clientes al reservar.', 'ir', 'equipo/#negocio',
      'ok', b.nombre <> 'Mi barbería' and b.logo is not null and coalesce(b.direccion, '') <> ''),
    jsonb_build_object('k', 'whatsapp', 't', 'Tu WhatsApp', 'd', 'Para que tus clientes te escriban.', 'ir', 'equipo/#negocio', 'ok', coalesce(b.whatsapp, '') <> ''),
    jsonb_build_object('k', 'servicios', 't', 'Servicios y precios', 'd', 'Corte, barba, perfilado… con su precio y duración.', 'ir', 'equipo/#servicios',
      'ok', exists (select 1 from public.servicios s where s.barberia_id = b.id)),
    jsonb_build_object('k', 'abono', 't', 'Cómo te pagan el abono', 'd', 'Agrega tu link de pago o tus datos de transferencia. Sin esto no puedes cobrar el abono previo.', 'ir', 'equipo/#links',
      'ok', b.abono = 0 or coalesce(b.link_pago, '') <> '' or coalesce(b.pago1_link, '') <> '' or coalesce(b.pago2_link, '') <> '' or coalesce(b.datos_transferencia, '') <> ''))
  from public.barberias b where b.owner_id = auth.uid() and b.id = (select p.barberia_id from public.profiles p where p.id = auth.uid())), '[]'::jsonb)  -- 🏪 el negocio activo
$$;

-- v2.72 · G20 🏪 Negocios desde el Centro de Mando (núcleo cfx_negocios / cfx_premium_cuenta / cfx_key_aplicar).
--   Ganchos: lista de cuentas (negocios = dueños de barbería; clientes) y quitar Premium. Sin tablas nuevas.
create or replace function public.cfx_cuentas_app(p_rol text, p_q text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'email', p.email, 'nombre', coalesce(nullif(p.negocio, ''), p.nombre), 'rol', p_rol,
    'premium_hasta', case when p.plan = 'premium' and (p.premium_until is null or p.premium_until > now()) then coalesce(p.premium_until, 'infinity'::timestamptz) end,
    'creado', p.created_at, 'suspendido', p.suspended) order by p.created_at desc), '[]'::jsonb)
  from (select x.*, b.nombre as negocio from public.profiles x left join public.barberias b on b.owner_id = x.id
        where x.role = case when p_rol = 'cliente' then 'client' else 'owner' end
          and (coalesce(p_q, '') = '' or x.email ilike '%' || p_q || '%' or x.nombre ilike '%' || p_q || '%' or coalesce(b.nombre, '') ilike '%' || p_q || '%')
        order by x.created_at desc limit 300) p
$$;
create or replace function public.cfx_quitar_premium(p_cuenta uuid) returns void
language sql security definer set search_path = '' as $$
  update public.profiles set plan = 'free', premium_until = null where id = p_cuenta and role in ('owner', 'client')
$$;
revoke all on function public.cfx_cuentas_app(text, text), public.cfx_quitar_premium(uuid) from public, anon, authenticated;

-- >>> CFX núcleo (no editar aquí: se copia de saas/nucleo/sql con sincronizar.py)
-- ---------------------------------------------------------------------
-- CodeFix · Pagos (igual en las 6 apps; lo reparte nucleo/sincronizar.py). Se administra desde el Centro de Mando → Pagos.
--   Precios iguales en las 6: negocio (inicio, mensual, anual) y cliente (mensual, anual). Link de pago SIN monto (la persona
--   escribe el monto; se le suma el cargo por pago online, visible como una línea aparte), tarjeta (otro link, con su propio cargo)
--   o transferencia (precio exacto, sin cargo), y foto del comprobante. Tú apruebas y se activa el Premium por días enteros.
--   Liberar: por N días nadie queda bloqueado y las cuentas creadas en ese tiempo no pagan el primer pago (quedan en gratis).
--   El comprobante se borra al aprobar o rechazar (ya no sirve). Negocios nuevos: bloqueados hasta su primer pago (si está activado).
--   Cada app define antes: cfx_yo(), cfx_dar_premium(uuid, text, int), cfx_avisar(uuid, text, text) y cfx_avisar_admin(text, text).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_config (clave text primary key, valor jsonb not null);

-- G112 c1 · 🔒 Llaves en Supabase Vault (cifradas DENTRO de la base: ni un respaldo ni una consulta a la tabla las muestra).
-- La tabla guarda solo la marca 'vault:<nombre>'; la llave real vive en vault.secrets. Sin Vault (base vieja o local) queda como antes.
create or replace function public.cfx_vault_hay() returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  return to_regclass('vault.decrypted_secrets') is not null and to_regclass('vault.secrets') is not null and exists (select 1 from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace s on s.oid = p.pronamespace where s.nspname = 'vault' and p.proname = 'create_secret');
end $$;
-- Guarda p_valor en Vault con el nombre p_nombre y devuelve la marca (o el mismo valor si no hay Vault o algo falla: nunca se pierde la llave).
create or replace function public.cfx_secreto_poner(p_nombre text, p_valor text) returns text
language plpgsql security definer set search_path = '' as $$
declare i uuid;
begin
  if p_valor is null or p_valor = '' or p_valor like 'vault:%' or not public.cfx_vault_hay() then return p_valor; end if;
  begin
    execute 'select id from vault.secrets where name = $1' into i using p_nombre;
    if i is null then execute 'select vault.create_secret($1, $2, $3)' using p_valor, p_nombre, 'CodeFix (G112 c1)';
    else execute 'select vault.update_secret($1, $2)' using i, p_valor; end if;
    return 'vault:' || p_nombre;
  exception when others then
    raise notice 'Vault no disponible (%): la llave queda como antes.', sqlerrm;
    return p_valor;
  end;
end $$;
-- Abre una llave guardada (si es la marca 'vault:…' la busca en Vault; si no, es la llave tal cual).
create or replace function public.cfx_secreto(p_valor text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v text;
begin
  if p_valor is null or p_valor not like 'vault:%' then return p_valor; end if;
  if not public.cfx_vault_hay() then return null; end if;
  execute 'select decrypted_secret from vault.decrypted_secrets where name = $1' into v using substr(p_valor, 7);
  return v;
end $$;
-- Borra de Vault las llaves cuyo nombre parte con p_prefijo (al desconectar).
create or replace function public.cfx_secreto_quitar(p_prefijo text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(p_prefijo, '') = '' or not public.cfx_vault_hay() then return; end if;
  execute 'delete from vault.secrets where name like $1' using replace(replace(p_prefijo, '%', ''), '_', '\_') || '%';
exception when others then null;
end $$;
-- Abre los campos de llave de una configuración (token / apikey / secret).
create or replace function public.cfx_llaves(p jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare k text; r jsonb := p;
begin
  if p is null then return null; end if;
  foreach k in array array['token', 'apikey', 'secret'] loop
    if r ? k then r := jsonb_set(r, array[k], coalesce(to_jsonb(public.cfx_secreto(r ->> k)), 'null'::jsonb)); end if;
  end loop;
  return r;
end $$;
revoke all on function public.cfx_vault_hay(), public.cfx_secreto_poner(text, text), public.cfx_secreto(text), public.cfx_secreto_quitar(text),
  public.cfx_llaves(jsonb) from public, anon, authenticated;
alter table public.cfx_config enable row level security;
insert into public.cfx_config (clave, valor) values ('pagos', jsonb_build_object(
  'negocio', jsonb_build_object('inicio', 4900, 'inicio_dias', 30, 'mensual', 4900, 'anual', 49900, 'exigir_inicio', true),
  'cliente', jsonb_build_object('mensual', 3000, 'anual', 29900),
  'link', '', 'comision_pct', 0, 'whatsapp', '', 'tarjeta', jsonb_build_object('link', '', 'comision_pct', 0),
  'transferencia', jsonb_build_object('banco', '', 'tipo', '', 'numero', '', 'rut', '', 'titular', '', 'correo', ''),
  'inicio_desde', now()))
on conflict (clave) do nothing;

create table if not exists public.cfx_pagos (
  id          uuid primary key default gen_random_uuid(),
  cuenta      uuid not null,
  email       text not null default '',
  nombre      text not null default '',
  rol         text not null check (rol in ('negocio', 'cliente', 'otro')),
  periodo     text not null check (periodo in ('inicio', 'mensual', 'anual', 'otro')),
  monto       int not null check (monto between 1 and 100000000),
  medio       text not null check (medio in ('link', 'transferencia')),
  nota        text not null default '' check (length(nota) <= 300),
  comprobante text check (comprobante is null or (comprobante ~ '^data:image/(jpeg|png|webp);base64,' and length(comprobante) <= 400000)),
  estado      text not null default 'pendiente' check (estado in ('pendiente', 'aprobado', 'rechazado')),
  dias        int,
  motivo      text not null default '',
  creado      timestamptz not null default now(),
  resuelto    timestamptz
);
alter table public.cfx_pagos add column if not exists cupon text;
alter table public.cfx_pagos add column if not exists meses int check (meses is null or meses between 1 and 24);
-- G19: pago de un módulo o pack (null = Premium).
alter table public.cfx_pagos add column if not exists producto text check (producto is null or producto ~ '^[a-z0-9_]{2,30}$');
-- G164 b: 'equipos_N' (📱 N equipos más) lleva números.
alter table public.cfx_pagos drop constraint if exists cfx_pagos_producto_check;
alter table public.cfx_pagos add constraint cfx_pagos_producto_check check (producto is null or producto ~ '^[a-z0-9_]{2,30}$');
alter table public.cfx_pagos drop constraint if exists cfx_pagos_medio_check;
alter table public.cfx_pagos add constraint cfx_pagos_medio_check check (medio in ('link', 'transferencia', 'tarjeta', 'mp', 'flow'));
-- G85 ⚡ Mercado Pago automático: cuándo se abrió y el n° de pago que lo confirmó (un pago de MP sirve una sola vez).
alter table public.cfx_pagos add column if not exists mp_desde timestamptz;
alter table public.cfx_pagos add column if not exists mp_pago text;
-- G87 K: hasta cuándo quedó activo · 🎁 regalo (en vez de activarse, crea una key de 1 uso) · key_regalo = la key (solo la ve quien pagó y el admin).
alter table public.cfx_pagos add column if not exists hasta timestamptz;
alter table public.cfx_pagos add column if not exists regalo boolean not null default false;
alter table public.cfx_pagos add column if not exists key_regalo text;
-- G190 b 🧾 N° de la boleta SII que emitiste en sii.cl por este pago (solo números; lo anota el admin en CM → Pagos y el cliente lo ve en su comprobante).
alter table public.cfx_pagos add column if not exists boleta text check (boleta is null or boleta ~ '^[0-9]{1,12}$');
create unique index if not exists cfx_pagos_mp_pago_idx on public.cfx_pagos (mp_pago) where mp_pago is not null;
alter table public.cfx_pagos drop constraint if exists cfx_pagos_periodo_check;
alter table public.cfx_pagos add constraint cfx_pagos_periodo_check check (periodo in ('inicio', 'mensual', 'meses', 'anual', 'otro'));
create index if not exists cfx_pagos_cuenta_idx on public.cfx_pagos (cuenta, creado desc);
create index if not exists cfx_pagos_estado_idx on public.cfx_pagos (estado, creado);
alter table public.cfx_pagos enable row level security;
create table if not exists public.cfx_exentos (cuenta uuid primary key, nota text not null default '', creado timestamptz not null default now());
alter table public.cfx_exentos enable row level security;
revoke all on public.cfx_config, public.cfx_pagos, public.cfx_exentos from anon, authenticated;

-- G85: ¿Está prendido el pago automático con Mercado Pago? (el token nunca sale de la base)
create or replace function public.cfx_mp_on() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select coalesce(valor ->> 'token', '') <> '' and coalesce((valor ->> 'activo')::boolean, false) from public.cfx_config where clave = 'mp'), false)
$$;
revoke all on function public.cfx_mp_on() from public, anon, authenticated;
-- G38 ⚡ Flow (Webpay + transferencia + MACH en una sola cuenta): ¿está prendido? (las llaves nunca salen de la base)
create or replace function public.cfx_flow_on() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select coalesce(valor ->> 'apikey', '') <> '' and coalesce(valor ->> 'secret', '') <> '' and coalesce((valor ->> 'activo')::boolean, false)
    from public.cfx_config where clave = 'flow'), false)
$$;
revoke all on function public.cfx_flow_on() from public, anon, authenticated;

-- ¿Cómo estoy? Precios, mi rol, si debo el primer pago y mi último pago.
create or replace function public.cfx_pago_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := (select valor from public.cfx_config where clave = 'pagos'); y jsonb := public.cfx_yo(); pagado boolean; debe boolean; bloq boolean;
        lib jsonb := (select valor from public.cfx_config where clave = 'liberar'); ld timestamptz := (lib ->> 'desde')::timestamptz; lh timestamptz := (lib ->> 'hasta')::timestamptz;
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  pagado := exists (select 1 from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'aprobado')
    or exists (select 1 from public.cfx_exentos where cuenta = (y ->> 'id')::uuid);
  -- debe_inicio: cuenta nueva (desde que activaste la regla) sin primer pago. bloqueado: además es un negocio.
  -- Solo si ya hay una forma de pago configurada (si no, nadie podría pagar).
  debe := coalesce((c #>> '{negocio,exigir_inicio}')::boolean, false) and not pagado
     and (coalesce(c ->> 'link', '') <> '' or coalesce(c #>> '{transferencia,numero}', '') <> '' or coalesce(c #>> '{tarjeta,link}', '') <> '' or public.cfx_mp_on() or public.cfx_flow_on())
     and (y ->> 'creado')::timestamptz > coalesce((c ->> 'inicio_desde')::timestamptz, now())
     -- Liberado: mientras dure nadie queda bloqueado; las cuentas creadas en ese tiempo quedan en gratis sin primer pago.
     and not (lh is not null and (now() < lh or (y ->> 'creado')::timestamptz between coalesce(ld, '-infinity') and lh));
  bloq := debe and y ->> 'rol' = 'negocio';
  return jsonb_build_object('config', c - 'inicio_desde', 'yo', y, 'pagado', pagado, 'bloqueado', bloq, 'debe_inicio', debe,
    'liberado_hasta', case when lh > now() then lh end, 'mp', public.cfx_mp_on(), 'flow', public.cfx_flow_on(),
    'prueba_pro', public.cfx_pro_prueba(y),  -- G95
    'subs', public.cfx_mp_subs_de((y ->> 'id')::uuid),  -- G108 🔁
    'ultimo', (select to_jsonb(x) from (select id, periodo, monto, medio, estado, dias, motivo, creado, resuelto, hasta, producto, regalo, boleta from public.cfx_pagos
               where cuenta = (y ->> 'id')::uuid order by creado desc limit 1) x),
    -- G190 b 🧾 mis comprobantes: los últimos pagos aprobados, con el N° de boleta SII si ya se emitió.
    'comprobantes', (select coalesce(jsonb_agg(to_jsonb(x) order by x.resuelto desc nulls last), '[]') from (select id, periodo, meses, monto, medio, producto, hasta, dias, regalo,
               mp_pago, resuelto, nombre, email, boleta from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'aprobado' order by resuelto desc nulls last limit 12) x),
    -- G87 K: 🔑 keys que compré (🎁 regalo o respaldo), con si ya se usaron.
    'keys', (select coalesce(jsonb_agg(jsonb_build_object('key', p.key_regalo, 'producto', p.producto, 'dias', p.dias, 'regalo', p.regalo, 'creado', p.resuelto,
               'usada', k.usada_at is not null) order by p.resuelto desc), '[]') from public.cfx_pagos p
               left join public.cfx_keys k on k.hash = encode(sha256(convert_to(p.key_regalo, 'UTF8')), 'hex')
               where p.cuenta = (y ->> 'id')::uuid and p.key_regalo is not null and p.resuelto > now() - interval '1 year'));
end $$;

drop function if exists public.cfx_pago_pedir(text, int, text, text, text);
drop function if exists public.cfx_pago_pedir(text, int, text, text, text, text);
drop function if exists public.cfx_pago_pedir(text, int, text, text, text, text, int);  -- G36: la de 7 dejaba 2 versiones ("Could not choose the best candidate")
drop function if exists public.cfx_pago_pedir(text, int, text, text, text, text, int, text);
create or replace function public.cfx_pago_pedir(p_periodo text, p_monto int, p_medio text, p_comprobante text, p_nota text default '', p_cupon text default null, p_meses int default null, p_producto text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); i uuid; cup text := nullif(upper(trim(coalesce(p_cupon, ''))), '');
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  if y ->> 'rol' not in ('negocio', 'cliente') and p_periodo <> 'otro' then raise exception 'Pide al dueño de la cuenta que haga el pago'; end if;
  if p_periodo not in ('inicio', 'mensual', 'meses', 'anual', 'otro') or p_medio not in ('link', 'transferencia', 'tarjeta') then raise exception 'Datos no válidos'; end if;
  if p_periodo = 'meses' and coalesce(p_meses, 0) not between 2 and 11 then raise exception 'Elige de 2 a 11 meses'; end if;
  -- Módulo o pack (G19): solo el dueño del negocio, 1 mes o 1 año, y que se venda en esta app.
  if p_producto is not null then
    if public.cfx_negocio_dueno(public.cfx_negocio_cuenta((y ->> 'id')::uuid)) is distinct from (y ->> 'id')::uuid then raise exception 'Pide al dueño del negocio que haga el pago'; end if;  -- G164 b: Billetera (el negocio no es la cuenta)
    if p_periodo not in ('mensual', 'anual') or not public.cfx_venta_item_ok(p_producto) then raise exception 'Módulo no válido'; end if;
    if public.cfx_modulo_pronto(p_producto) is not null then raise exception '🔜 Todavía no disponible: %', public.cfx_modulo_pronto(p_producto); end if;  -- G163
  end if;
  if coalesce(p_monto, 0) < 1 then raise exception 'Escribe el monto que pagaste'; end if;
  if coalesce(length(p_comprobante), 0) < 200 then raise exception 'Sube la foto del comprobante'; end if;
  if cup is not null and p_producto is not null then perform public.cfx_modulo_precio_neg(p_producto, public.cfx_negocio_cuenta((y ->> 'id')::uuid), cup);  -- G195: cupón de módulos
  elsif cup is not null then perform public.cfx_cupon_ver(cup); end if;
  if exists (select 1 from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio not in ('mp', 'flow')) then raise exception 'Ya tienes un pago en revisión. Te avisamos apenas se apruebe.'; end if;
  if (select count(*) from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and creado > now() - interval '1 day' and medio not in ('mp', 'flow')) >= 5 then raise exception 'Demasiados intentos hoy. Escribe a soporte.'; end if;
  insert into public.cfx_pagos (cuenta, email, nombre, rol, periodo, monto, medio, nota, comprobante, cupon, meses, producto)
  values ((y ->> 'id')::uuid, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), case when y ->> 'rol' in ('negocio', 'cliente') then y ->> 'rol' else 'otro' end,
          p_periodo, p_monto, p_medio, left(coalesce(p_nota, ''), 300), p_comprobante, cup, case when p_periodo = 'meses' then p_meses end, p_producto)
  returning id into i;
  -- Aviso al tiro: al Centro de Mando si la app está vinculada (si no, al administrador de esta app).
  perform public.cfx_al_cm('💳 Pago por revisar', coalesce(nullif(y ->> 'nombre', ''), y ->> 'email') || ' · $' || p_monto || coalesce(' · 🧩 ' || p_producto, '') || ' (' || case p_periodo when 'meses' then p_meses || ' meses' else p_periodo end || ', ' || p_medio || ')' || coalesce(' · cupón ' || cup, ''), 'pago');
  return i;
end $$;

-- Precios públicos (para la portada, sin iniciar sesión).
create or replace function public.cfx_precios() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('negocio', valor -> 'negocio', 'cliente', valor -> 'cliente', 'comision_pct', valor -> 'comision_pct',
    'liberado_hasta', (select case when (l.valor ->> 'hasta')::timestamptz > now() then l.valor -> 'hasta' end from public.cfx_config l where l.clave = 'liberar'))
  from public.cfx_config where clave = 'pagos'
$$;
revoke all on function public.cfx_precios() from public;
grant execute on function public.cfx_precios() to anon, authenticated;

-- ---------- Administrador (lo llama el Centro de Mando) ----------
create or replace function public.cfx_pagos_config() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select valor from public.cfx_config where clave = 'pagos');
end $$;

create or replace function public.cfx_pagos_config_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb := (select valor from public.cfx_config where clave = 'pagos');
begin
  perform public.cfx_es_admin();
  if jsonb_typeof(p) <> 'object' then raise exception 'Datos no válidos'; end if;
  if coalesce(p ->> 'link', '') <> '' and (p ->> 'link') !~ '^https://[^ ]+$' then raise exception 'El link de pago debe empezar con https://'; end if;
  if coalesce((p ->> 'comision_pct')::numeric, 0) not between 0 and 20 or coalesce((p #>> '{tarjeta,comision_pct}')::numeric, 0) not between 0 and 20 then raise exception 'El cargo por pago online va de 0 a 20 %%'; end if;
  if coalesce(p #>> '{tarjeta,link}', '') <> '' and (p #>> '{tarjeta,link}') !~ '^https://[^ ]+$' then raise exception 'El link de tarjeta debe empezar con https://'; end if;
  -- Al activar "bloquear hasta el primer pago", solo aplica a los negocios que se registren desde ahora.
  -- También cuando se configura la primera forma de pago (antes nadie podía pagar, así que nadie quedó obligado).
  if coalesce((p #>> '{negocio,exigir_inicio}')::boolean, false) and (not coalesce((v #>> '{negocio,exigir_inicio}')::boolean, false)
     or (coalesce(v ->> 'link', '') = '' and coalesce(v #>> '{transferencia,numero}', '') = '' and coalesce(v #>> '{tarjeta,link}', '') = ''
         and (coalesce(p ->> 'link', '') <> '' or coalesce(p #>> '{transferencia,numero}', '') <> '' or coalesce(p #>> '{tarjeta,link}', '') <> ''))) then
    p := p || jsonb_build_object('inicio_desde', now());
  end if;
  v := v || (p - 'inicio_desde') || case when p ? 'inicio_desde' then jsonb_build_object('inicio_desde', p -> 'inicio_desde') else '{}'::jsonb end;
  update public.cfx_config set valor = v where clave = 'pagos';
  return v;
end $$;

create or replace function public.cfx_pagos_lista(p_estado text default 'pendiente') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(x order by x.creado desc), '[]') from (
    select id, cuenta, email, nombre, rol, periodo, meses, producto, monto, medio, mp_pago, nota, estado, dias, motivo, creado, resuelto, comprobante is not null as con_comprobante, hasta, regalo, key_regalo, boleta,
      public.cfx_dias_sugeridos(g) as sugeridos,
      (select count(*) from public.cfx_pagos z where z.cuenta = g.cuenta and z.estado = 'aprobado') as aprobados
    from public.cfx_pagos g where p_estado = 'todos' or estado = p_estado order by creado desc limit 200) x);
end $$;

-- G190 b 🧾 Anota (o borra, con '') el N° de la boleta SII de un pago aprobado. Solo admin. Le avisa al cliente la primera vez.
create or replace function public.cfx_pago_boleta(p_id uuid, p_folio text) returns text
language plpgsql security definer set search_path = '' as $$
declare f text := nullif(regexp_replace(coalesce(p_folio, ''), '[\s.]', '', 'g'), ''); g public.cfx_pagos;
begin
  perform public.cfx_es_admin();
  if f is not null and f !~ '^[0-9]{1,12}$' then raise exception 'El N° de boleta son solo números (hasta 12)'; end if;
  select * into g from public.cfx_pagos where id = p_id for update;
  if g.id is null or g.estado <> 'aprobado' then raise exception 'Solo se anota la boleta de un pago aprobado'; end if;
  update public.cfx_pagos set boleta = f where id = p_id;
  if f is not null and g.boleta is null then
    begin perform public.cfx_avisar(g.cuenta, '🧾 Tu boleta está lista', 'Boleta electrónica SII N° ' || f || ' de tu pago. La ves en Premium → Mis comprobantes.');
    exception when others then null; end;
  end if;
  return f;
end $$;
revoke all on function public.cfx_pago_boleta(uuid, text) from public, anon;
grant execute on function public.cfx_pago_boleta(uuid, text) to authenticated;

create or replace function public.cfx_pago_comprobante(p_id uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select comprobante from public.cfx_pagos where id = p_id);
end $$;

-- Días que corresponden a un pago (siempre días enteros): mensual 30, anual 365, N meses = N × 30, primer pago lo configurado,
-- y "otro monto" en proporción al precio mensual (sin contar el cargo por pago online).
create or replace function public.cfx_dias_sugeridos(g public.cfx_pagos) returns int
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := (select valor from public.cfx_config where clave = 'pagos'); m numeric; pct numeric; neto numeric;
begin
  if g.periodo = 'inicio' then return coalesce((c #>> '{negocio,inicio_dias}')::int, 30); end if;
  if g.periodo = 'mensual' then return 30; end if;
  if g.periodo = 'anual' then return 365; end if;
  if g.periodo = 'meses' then return 30 * coalesce(g.meses, 1); end if;
  m := nullif((c #>> array[case when g.rol = 'cliente' then 'cliente' else 'negocio' end, 'mensual'])::numeric, 0);
  pct := case g.medio when 'link' then coalesce((c ->> 'comision_pct')::numeric, 0) when 'tarjeta' then coalesce((c #>> '{tarjeta,comision_pct}')::numeric, 0) else 0 end;
  neto := g.monto / (1 + pct / 100);
  return case when m is null then 0 else least(3660, floor(neto * 30 / m))::int end;
end $$;
revoke all on function public.cfx_dias_sugeridos(public.cfx_pagos) from public, anon, authenticated;

-- G87 K · 🔑 Key de 1 uso con lo que se pagó (Premium o módulo/pack, los mismos días). Sirve para 🎁 regalar a otra cuenta y de
-- respaldo si la activación automática falla: el pago queda aprobado con su key (la persona la canjea en Premium/🧩 Módulos).
create or replace function public.cfx_pago_key(g public.cfx_pagos, p_dias int, p_estado text, p_motivo text) returns text
language plpgsql security definer set search_path = '' as $$
declare c text := upper(replace(gen_random_uuid()::text, '-', ''));
begin
  c := 'CFX-' || substr(c, 1, 4) || '-' || substr(c, 5, 4) || '-' || substr(c, 9, 4);
  insert into public.cfx_keys (hash, ultimos, rol, dias, nota, item)
  values (encode(sha256(convert_to(c, 'UTF8')), 'hex'), right(c, 4), case when g.producto is not null then 'negocio' when g.rol = 'cliente' then 'cliente' else 'negocio' end,
          greatest(1, least(3660, p_dias)), left(case when g.regalo then '🎁 Regalo de ' else '🔑 Respaldo de ' end || coalesce(nullif(g.email, ''), g.cuenta::text), 120), coalesce(g.producto, ''));
  update public.cfx_pagos set estado = p_estado, dias = p_dias, key_regalo = c, motivo = left(coalesce(p_motivo, ''), 200), resuelto = now(), comprobante = null where id = g.id;
  perform public.cfx_avisar(g.cuenta, case when g.regalo then '🎁 Tu key de regalo está lista' else '🔑 Tu pago quedó con una key' end,
    'Key ' || c || ' (' || case when g.producto is not null then '🧩 ' || g.producto else 'Premium' end || ', ' || p_dias || ' días). Se canjea en Premium → ¿Tienes una key?');
  return c;
end $$;
revoke all on function public.cfx_pago_key(public.cfx_pagos, int, text, text) from public, anon, authenticated;

-- Aprueba un pago pendiente y activa lo que pagó (lo usan el administrador y el pago automático de Mercado Pago).
create or replace function public.cfx_pago_aprobar(p_id uuid, p_dias int default null, p_motivo text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g public.cfx_pagos; d int; h timestamptz;
begin
  select * into g from public.cfx_pagos where id = p_id and estado = 'pendiente' for update;
  if g.id is null then raise exception 'Pago no encontrado o ya resuelto'; end if;
  d := coalesce(p_dias, public.cfx_dias_sugeridos(g));
  if d < 0 or d > 3660 then raise exception 'Días no válidos'; end if;
  if g.regalo and d > 0 then
    perform public.cfx_pago_key(g, d, 'aprobado', p_motivo);
    return jsonb_build_object('estado', 'aprobado', 'dias', d, 'hasta', null, 'regalo', true);
  end if;
  if d > 0 and g.producto is not null then h := public.cfx_modulos_dar(public.cfx_negocio_cuenta(g.cuenta), g.producto, d, 'pago');
  elsif d > 0 then h := public.cfx_dar_premium(g.cuenta, g.rol, d); end if;
  update public.cfx_pagos set estado = 'aprobado', dias = d, hasta = h, motivo = left(coalesce(p_motivo, ''), 200), resuelto = now(), comprobante = null where id = p_id;
  perform public.cfx_avisar(g.cuenta, '✅ Pago aprobado', case when h is not null then case when g.producto is not null then '🧩 Módulo activo' else 'Premium activo' end || ' hasta el ' || to_char(h at time zone 'America/Santiago', 'DD/MM/YYYY') || '. ¡Gracias!' else 'Gracias, tu pago quedó registrado.' end);
  return jsonb_build_object('estado', 'aprobado', 'dias', d, 'hasta', h);
end $$;
revoke all on function public.cfx_pago_aprobar(uuid, int, text) from public, anon, authenticated;

create or replace function public.cfx_pago_resolver(p_id uuid, p_aprobar boolean, p_dias int default null, p_motivo text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g public.cfx_pagos; d int; hasta timestamptz;
begin
  perform public.cfx_es_admin();
  select * into g from public.cfx_pagos where id = p_id and estado = 'pendiente' for update;
  if g.id is null then raise exception 'Pago no encontrado o ya resuelto'; end if;
  d := coalesce(p_dias, public.cfx_dias_sugeridos(g));
  if p_aprobar then
    return public.cfx_pago_aprobar(p_id, d, p_motivo);
  else
    update public.cfx_pagos set estado = 'rechazado', motivo = left(coalesce(nullif(p_motivo, ''), 'No pudimos validar el comprobante'), 200), resuelto = now(), comprobante = null where id = p_id;
    perform public.cfx_avisar(g.cuenta, '⚠️ Pago rechazado', left(coalesce(nullif(p_motivo, ''), 'No pudimos validar el comprobante'), 200) || '. Puedes subirlo de nuevo.');
  end if;
  return jsonb_build_object('estado', case when p_aprobar then 'aprobado' else 'rechazado' end, 'dias', d, 'hasta', hasta);
end $$;

-- Liberar el registro por N días (0 = terminar ahora). Sin p_dias solo devuelve cómo está.
create or replace function public.cfx_liberar(p_dias int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb := (select valor from public.cfx_config where clave = 'liberar');
begin
  perform public.cfx_es_admin();
  if p_dias is not null then
    if p_dias < 0 or p_dias > 90 then raise exception 'De 0 a 90 días'; end if;
    v := case when p_dias = 0 then coalesce(v, '{}'::jsonb) || jsonb_build_object('hasta', least(coalesce((v ->> 'hasta')::timestamptz, now()), now()))
         else jsonb_build_object('desde', case when (v ->> 'hasta')::timestamptz > now() then v -> 'desde' else to_jsonb(now()) end, 'hasta', now() + make_interval(days => p_dias)) end;
    insert into public.cfx_config (clave, valor) values ('liberar', v) on conflict (clave) do update set valor = excluded.valor;
  end if;
  return jsonb_build_object('desde', v -> 'desde', 'hasta', v -> 'hasta', 'activo', coalesce((v ->> 'hasta')::timestamptz > now(), false));
end $$;
revoke all on function public.cfx_liberar(int) from public, anon;
grant execute on function public.cfx_liberar(int) to authenticated;

-- Cuentas que no pagan el inicio (por ejemplo, las que creas tú de regalo).
create or replace function public.cfx_exento(p_cuenta uuid, p_si boolean, p_nota text default '') returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if p_si then insert into public.cfx_exentos (cuenta, nota) values (p_cuenta, left(coalesce(p_nota, ''), 200)) on conflict (cuenta) do update set nota = excluded.nota;
  else delete from public.cfx_exentos where cuenta = p_cuenta; end if;
end $$;

create or replace function public.cfx_exento_email(p_email text, p_si boolean) returns text
language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  perform public.cfx_es_admin();
  select id into u from auth.users where lower(email) = lower(trim(coalesce(p_email, '')));
  if u is null then raise exception 'No hay una cuenta con ese correo en esta app'; end if;
  perform public.cfx_exento(u, p_si, 'Desde el Centro de Mando');
  return lower(trim(p_email));
end $$;

revoke all on function public.cfx_exento_email(text, boolean) from public, anon;
grant execute on function public.cfx_exento_email(text, boolean) to authenticated;
revoke all on function public.cfx_pago_estado(), public.cfx_pago_pedir(text, int, text, text, text, text, int, text), public.cfx_pagos_config(), public.cfx_pagos_config_guardar(jsonb),
  public.cfx_pagos_lista(text), public.cfx_pago_comprobante(uuid), public.cfx_pago_resolver(uuid, boolean, int, text), public.cfx_exento(uuid, boolean, text) from public, anon;
grant execute on function public.cfx_pago_estado(), public.cfx_pago_pedir(text, int, text, text, text, text, int, text), public.cfx_pagos_config(), public.cfx_pagos_config_guardar(jsonb),
  public.cfx_pagos_lista(text), public.cfx_pago_comprobante(uuid), public.cfx_pago_resolver(uuid, boolean, int, text), public.cfx_exento(uuid, boolean, text) to authenticated;
revoke all on function public.cfx_yo(), public.cfx_dar_premium(uuid, text, int), public.cfx_avisar(uuid, text, text), public.cfx_avisar_admin(text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- G85 ⚡ Pago AUTOMÁTICO con Mercado Pago (Checkout Pro) para pagar la app: Premium, primer pago y módulos.
--   CodeFix pega SU Access Token una vez en CM → Pagos (se guarda en las 7 apps; nadie lo puede leer después).
--   La persona toca "⚡ Pagar con Mercado Pago" → paga → al volver (o cada 2 min) la base lo confirma con Mercado Pago,
--   activa el plan sola, le llega push "✅ Pago aprobado" y al Centro de Mando "⚡ Pago automático". Sin comprobante.
--   El link general (abierto, con pantallazo) sigue igual: ese lo revisa el administrador.
-- ---------------------------------------------------------------------
do $$ begin create extension if not exists http with schema extensions; exception when others then raise notice 'http: %', sqlerrm; end $$;

create or replace function public.cfx_mp_api(p_token text, p_metodo text, p_ruta text, p_cuerpo jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare st int; c text;
begin
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '10');
  execute 'select status, content from extensions.http(row($1, $2, $3, $4, $5)::extensions.http_request)' into st, c
    using p_metodo, 'https://api.mercadopago.com' || p_ruta, array[row('Authorization', 'Bearer ' || p_token)::extensions.http_header],
          'application/json', p_cuerpo::text;
  return jsonb_build_object('status', st, 'body', case when c ~ '^\s*[\{\[]' then c::jsonb end);
exception when others then
  return jsonb_build_object('status', 0, 'error', sqlerrm);
end $$;

-- G99 a ⚡ AVISO INSTANTÁNEO de Mercado Pago (webhook). Cada cobro lleva notification_url = función de la app + ?cfx_mp=<ref>.
--   La función solo llama cfx_mp_aviso(ref): NO se confía en lo que manda MP; la base vuelve a preguntarle por ESE cobro.
--   Si no hay URL (o el aviso no llega), todo sigue igual: se confirma al volver y con el cron de cada 1 min.
--   URL: cfx_config 'mp_aviso' → {"url": ...} (opcional) · si no, gancho de la app cfx_mp_aviso_url_app().
create table if not exists public.cfx_mp_avisos (ref text primary key, at timestamptz not null default now());
alter table public.cfx_mp_avisos enable row level security;
revoke all on public.cfx_mp_avisos from anon, authenticated;

create or replace function public.cfx_mp_notif(p_ref text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u text := (select valor ->> 'url' from public.cfx_config where clave = 'mp_aviso');
begin
  if coalesce(u, '') = '' and to_regprocedure('public.cfx_mp_aviso_url_app()') is not null then
    begin execute 'select public.cfx_mp_aviso_url_app()' into u; exception when others then u := null; end;
  end if;
  if coalesce(u, '') !~ '^https://[^\s"<>?#]+$' or p_ref is null then return '{}'::jsonb; end if;
  return jsonb_build_object('notification_url', u || '?cfx_mp=' || p_ref);
end $$;
revoke all on function public.cfx_mp_notif(text) from public, anon, authenticated;

-- p:<id> = pago de la app (cfx_pagos) · n:<id> = cobro del negocio (mp_negocio.sql) · otra letra = gancho cfx_mp_aviso_app(ref).
create or replace function public.cfx_mp_aviso(p_ref text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare r text := lower(left(coalesce(p_ref, ''), 80)); i uuid; ok boolean := false;
begin
  if r !~ '^[a-z]:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false; end if;
  i := substr(r, 3)::uuid;
  -- Freno: el mismo cobro se pregunta a MP como mucho 1 vez cada 5 s (MP manda varios avisos por pago).
  if exists (select 1 from public.cfx_mp_avisos where ref = r and at > now() - interval '5 seconds') then return false; end if;
  insert into public.cfx_mp_avisos (ref) values (r) on conflict (ref) do update set at = now();
  delete from public.cfx_mp_avisos where at < now() - interval '3 days';
  if left(r, 1) in ('p', 'f') then
    if exists (select 1 from public.cfx_pagos where id = i and medio in ('mp', 'flow') and estado = 'pendiente') then ok := public.cfx_mp_confirmar(i) = 'aprobado'; end if;
  elsif left(r, 1) = 'n' then
    if to_regprocedure('public.cfx_mp_neg_confirmar(uuid)') is not null then execute 'select public.cfx_mp_neg_confirmar($1)' into ok using i; end if;
  elsif to_regprocedure('public.cfx_mp_aviso_app(text)') is not null then
    execute 'select public.cfx_mp_aviso_app($1)' into ok using r;
  end if;
  return coalesce(ok, false);
exception when others then return false;
end $$;
revoke all on function public.cfx_mp_aviso(text) from public, anon, authenticated;
grant execute on function public.cfx_mp_aviso(text) to service_role;

-- Lo que cuesta el plan (igual que lo muestra la app): precio (− cupón, o − descuento Premium en módulos) + cargo por pago online.
create or replace function public.cfx_mp_monto(p_periodo text, p_meses int, p_producto text, p_cupon text) returns int
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := (select valor from public.cfx_config where clave = 'pagos'); y jsonb := public.cfx_yo(); g jsonb; v jsonb; b numeric; d int := 0;
begin
  if p_producto is not null then
    v := public.cfx_venta();
    -- G195: el mismo precio que ve el negocio en 🧩 Módulos (lanzamiento, Premium, oferta o cantidad, cupón de módulos).
    if public.cfx_equipos_n(p_producto) is null and to_regprocedure('public.cfx_modulo_precio_neg(text,uuid,text)') is not null then
      b := (public.cfx_modulo_precio_neg(p_producto, public.cfx_negocio_cuenta((y ->> 'id')::uuid), p_cupon) ->> 'precio')::numeric;
    else
      if public.cfx_negocio_premium(public.cfx_negocio_cuenta((y ->> 'id')::uuid)) then d := greatest(0, least(90, coalesce((v ->> 'descuento_premium')::int, 0))); end if;
      b := round(public.cfx_venta_precio(p_producto) * (100 - d) / 100.0);
    end if;
    if p_periodo = 'anual' then b := b * greatest(1, least(12, coalesce((v ->> 'anual_meses')::int, 10))); end if;
  else
    g := case when y ->> 'rol' = 'cliente' then c -> 'cliente' else c -> 'negocio' end;
    b := case p_periodo when 'inicio' then coalesce(nullif((c #>> '{negocio,inicio}')::numeric, 0), (c #>> '{negocio,mensual}')::numeric)
                        when 'mensual' then (g ->> 'mensual')::numeric when 'meses' then (g ->> 'mensual')::numeric * coalesce(p_meses, 1)
                        when 'anual' then (g ->> 'anual')::numeric end;
    if p_cupon is not null then b := round(b * (100 - public.cfx_cupon_ver(p_cupon)) / 100.0); end if;
  end if;
  b := coalesce(b, 0);
  return (b + ceil(b * coalesce((c ->> 'comision_pct')::numeric, 0) / 100))::int;
end $$;

-- Busca en Mercado Pago el pago aprobado de este cobro; si está (monto completo), lo aprueba y avisa (push a la persona y al CM).
create or replace function public.cfx_mp_confirmar(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare g public.cfx_pagos; tk text := public.cfx_secreto((select valor ->> 'token' from public.cfx_config where clave = 'mp')); r jsonb; pg jsonb;
begin
  select * into g from public.cfx_pagos where id = p_id for update;
  if g.medio = 'flow' and g.estado = 'pendiente' then return public.cfx_flow_confirmar(p_id); end if;  -- G38
  if g.id is null or g.medio <> 'mp' or g.estado <> 'pendiente' then return g.estado; end if;
  if coalesce(tk, '') = '' then return g.estado; end if;
  r := public.cfx_mp_api(tk, 'GET', '/v1/payments/search?sort=date_created&criteria=desc&external_reference=' || g.id::text);
  select e into pg from jsonb_array_elements(coalesce(r #> '{body,results}', '[]'::jsonb)) e
  where e ->> 'status' = 'approved' and e ->> 'external_reference' = g.id::text
    and coalesce(e ->> 'currency_id', 'CLP') = 'CLP' and (e ->> 'transaction_amount')::numeric >= g.monto
    and not exists (select 1 from public.cfx_pagos z where z.mp_pago = e ->> 'id') limit 1;
  if pg is null then
    -- Abrió Mercado Pago y no pagó en 2 días: se cierra (queda en el historial, nada se borra).
    if g.creado < now() - interval '2 days' then
      update public.cfx_pagos set estado = 'rechazado', motivo = 'No se completó el pago en Mercado Pago', resuelto = now() where id = g.id;
      return 'rechazado';
    end if;
    return g.estado;
  end if;
  update public.cfx_pagos set mp_pago = left(pg ->> 'id', 40) where id = g.id;
  begin
    perform public.cfx_pago_aprobar(g.id, null, '⚡ Mercado Pago n° ' || left(pg ->> 'id', 40));
  exception when others then
    -- G87 K: no se pudo activar solo → el pago igual queda aprobado con una 🔑 key de respaldo (nunca se pierde lo pagado).
    select * into g from public.cfx_pagos where id = p_id;
    perform public.cfx_pago_key(g, public.cfx_dias_sugeridos(g), 'aprobado', '⚡ Mercado Pago n° ' || left(pg ->> 'id', 40) || ' · activación falló (' || left(sqlerrm, 80) || '): key de respaldo');
  end;
  begin
    perform public.cfx_al_cm('⚡ Pago automático aprobado', coalesce(nullif(g.nombre, ''), g.email) || ' · $' || g.monto || coalesce(' · 🧩 ' || g.producto, '') ||
      ' (' || case g.periodo when 'meses' then g.meses || ' meses' else g.periodo end || ', Mercado Pago)' || coalesce(' · cupón ' || g.cupon, ''), 'pago');
  exception when others then null; end;
  return 'aprobado';
end $$;

-- La persona paga: crea el cobro y devuelve la página de Mercado Pago (G38: o la de Flow; p_medio 'mp' | 'flow').
drop function if exists public.cfx_mp_pagar(text, int, text, text, text);
create or replace function public.cfx_auto_pagar(p_medio text, p_periodo text, p_meses int, p_producto text, p_cupon text, p_volver text, p_regalo boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); m jsonb := public.cfx_llaves((select valor from public.cfx_config where clave = 'mp')); cup text := nullif(upper(trim(coalesce(p_cupon, ''))), '');
        v text := left(coalesce(p_volver, ''), 500); monto int; i uuid; r jsonb; x uuid; tit text;
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  if p_medio not in ('mp', 'flow') or (p_medio = 'mp' and not public.cfx_mp_on()) or (p_medio = 'flow' and not public.cfx_flow_on()) then
    raise exception 'El pago automático no está disponible. Usa el link de pago o la transferencia.'; end if;
  if y ->> 'rol' not in ('negocio', 'cliente') then raise exception 'Pide al dueño de la cuenta que haga el pago'; end if;
  if p_periodo not in ('inicio', 'mensual', 'meses', 'anual') then raise exception 'Elige un plan'; end if;
  if p_periodo = 'meses' and coalesce(p_meses, 0) not between 2 and 11 then raise exception 'Elige de 2 a 11 meses'; end if;
  if coalesce(p_regalo, false) and p_periodo = 'inicio' then raise exception 'El primer pago es para tu cuenta: elige otro plan para regalar'; end if;
  if coalesce(p_regalo, false) and p_producto is not null and y ->> 'rol' <> 'negocio' then raise exception 'Los módulos se regalan desde una cuenta de negocio'; end if;
  if p_producto is not null and not coalesce(p_regalo, false) then
    if public.cfx_negocio_dueno(public.cfx_negocio_cuenta((y ->> 'id')::uuid)) is distinct from (y ->> 'id')::uuid then raise exception 'Pide al dueño del negocio que haga el pago'; end if;  -- G164 b: Billetera (el negocio no es la cuenta)
    if p_periodo not in ('mensual', 'anual') or not public.cfx_venta_item_ok(p_producto) then raise exception 'Módulo no válido'; end if;
    if public.cfx_modulo_pronto(p_producto) is not null then raise exception '🔜 Todavía no disponible: %', public.cfx_modulo_pronto(p_producto); end if;  -- G163
    if cup is not null and public.cfx_equipos_n(p_producto) is not null then cup := null; end if;  -- G195: el cupón de módulos se valida en cfx_mp_monto
  elsif p_producto is not null then
    if p_periodo not in ('mensual', 'anual') or not public.cfx_venta_item_ok(p_producto) then raise exception 'Módulo no válido'; end if;
    if public.cfx_modulo_pronto(p_producto) is not null then raise exception '🔜 Todavía no disponible: %', public.cfx_modulo_pronto(p_producto); end if;  -- G163
    cup := null;
  end if;
  if exists (select 1 from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio not in ('mp', 'flow')) then raise exception 'Ya tienes un pago en revisión. Te avisamos apenas se apruebe.'; end if;
  if (select count(*) from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and medio in ('mp', 'flow') and creado > now() - interval '1 day') >= 10 then raise exception 'Demasiados intentos hoy. Escribe a soporte.'; end if;
  monto := public.cfx_mp_monto(p_periodo, p_meses, p_producto, cup);
  if monto < 1 then raise exception 'Este plan aún no tiene precio'; end if;
  -- Un intento anterior sin pagar: se revisa (por si sí pagó) y se cierra; nunca se borra.
  for x in select id from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio in ('mp', 'flow') loop
    if public.cfx_mp_confirmar(x) = 'aprobado' then return jsonb_build_object('ok', true, 'aprobado', true); end if;
    update public.cfx_pagos set estado = 'rechazado', motivo = 'Volviste a pagar en línea', resuelto = now() where id = x and estado = 'pendiente' and mp_pago is null;
  end loop;
  insert into public.cfx_pagos (cuenta, email, nombre, rol, periodo, monto, medio, nota, cupon, meses, producto, mp_desde, regalo)
  values ((y ->> 'id')::uuid, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), y ->> 'rol', p_periodo, monto, p_medio,
          case when coalesce(p_regalo, false) then '🎁 Regalo · ' else '' end || case p_medio when 'flow' then '⚡ Flow automático' else '⚡ Mercado Pago automático' end, cup,
          case when p_periodo = 'meses' then p_meses end, p_producto, now(), coalesce(p_regalo, false))
  returning id into i;
  tit := case when coalesce(p_regalo, false) then '🎁 Regalo · ' else '' end || case when p_producto is not null then 'Módulo ' || p_producto else 'Premium' end || ' · ' ||
         case p_periodo when 'anual' then '1 año' when 'meses' then p_meses || ' meses' else '1 mes' end;
  if v !~ '^https://[^\s"<>]+$' then v := null; end if;
  if p_medio = 'flow' then return public.cfx_flow_cobro(i, tit, monto, coalesce(y ->> 'email', ''), v); end if;
  r := public.cfx_mp_api(m ->> 'token', 'POST', '/checkout/preferences', jsonb_build_object(
    'items', jsonb_build_array(jsonb_build_object('id', i, 'title', left('CodeFix · ' || tit, 120), 'quantity', 1, 'currency_id', 'CLP', 'unit_price', monto)),
    'external_reference', i::text, 'statement_descriptor', 'CODEFIX',
    'payer', jsonb_build_object('email', coalesce(y ->> 'email', '')),
    'payment_methods', jsonb_build_object('excluded_payment_types', jsonb_build_array(jsonb_build_object('id', 'ticket'))))
    || public.cfx_mp_notif('p:' || i::text)
    || case when v is null then '{}'::jsonb else jsonb_build_object('back_urls', jsonb_build_object('success', v, 'pending', v, 'failure', v), 'auto_return', 'approved') end);
  if coalesce((r ->> 'status')::int, 0) not in (200, 201) or r #>> '{body,init_point}' is null then
    update public.cfx_pagos set estado = 'rechazado', motivo = 'Mercado Pago no respondió', resuelto = now() where id = i;
    return jsonb_build_object('ok', false, 'error', 'Mercado Pago no respondió. Intenta de nuevo o usa el link de pago.');
  end if;
  return jsonb_build_object('ok', true, 'url', r #>> '{body,init_point}', 'id', i, 'monto', monto);
end $$;
revoke all on function public.cfx_auto_pagar(text, text, int, text, text, text, boolean) from public, anon, authenticated;
create or replace function public.cfx_mp_pagar(p_periodo text, p_meses int default null, p_producto text default null, p_cupon text default null, p_volver text default null, p_regalo boolean default false) returns jsonb
language sql security definer set search_path = '' as $$ select public.cfx_auto_pagar('mp', p_periodo, p_meses, p_producto, p_cupon, p_volver, p_regalo) $$;
create or replace function public.cfx_flow_pagar(p_periodo text, p_meses int default null, p_producto text default null, p_cupon text default null, p_volver text default null, p_regalo boolean default false) returns jsonb
language sql security definer set search_path = '' as $$ select public.cfx_auto_pagar('flow', p_periodo, p_meses, p_producto, p_cupon, p_volver, p_regalo) $$;

-- Al volver de Mercado Pago (o al tocar "Ya pagué"): revisa mis cobros abiertos.
create or replace function public.cfx_mp_revisar() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); x uuid; e text; ok boolean := false;
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  for x in select id from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio in ('mp', 'flow') loop
    e := public.cfx_mp_confirmar(x); ok := ok or e = 'aprobado';
  end loop;
  -- G108 🔁 renovación automática: al volver de MP también revisa mis suscripciones (cobro nuevo = aprobado).
  begin ok := public.cfx_mp_subs_revisar_mias((y ->> 'id')::uuid) > 0 or ok; exception when others then null; end;
  return jsonb_build_object('aprobado', ok, 'pendiente', exists (select 1 from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio in ('mp', 'flow')),
    -- G87 K: el último pago automático aprobado (para 🎉 "Activo hasta…", 🧾 comprobante y la 🎁 key).
    'pago', case when ok then (select to_jsonb(q) from (select id, periodo, meses, monto, medio, producto, hasta, dias, regalo, key_regalo, mp_pago, cupon, resuelto, email, nombre, boleta
      from public.cfx_pagos where cuenta = (y ->> 'id')::uuid and estado = 'aprobado' and medio in ('mp', 'flow') order by resuelto desc nulls last limit 1) q) end,
    'subs', public.cfx_mp_subs_de((y ->> 'id')::uuid));
end $$;

-- "Pagar de otra forma": cierra el cobro de Mercado Pago sin pagar (queda en el historial).
create or replace function public.cfx_mp_cancelar() returns void
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo();
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  perform public.cfx_mp_revisar();
  update public.cfx_pagos set estado = 'rechazado', motivo = 'Elegiste otra forma de pago', resuelto = now()
  where cuenta = (y ->> 'id')::uuid and estado = 'pendiente' and medio in ('mp', 'flow') and mp_pago is null;
end $$;

-- Cada 2 minutos: por si la persona pagó y no volvió a la app.
create or replace function public.cfx_mp_revisar_pendientes() returns int
language plpgsql security definer set search_path = '' as $$
declare x uuid; n int := 0;
begin
  if not (public.cfx_mp_on() or public.cfx_flow_on()) then return 0; end if;
  for x in select id from public.cfx_pagos where estado = 'pendiente' and medio in ('mp', 'flow') order by creado desc limit 60 loop
    begin if public.cfx_mp_confirmar(x) = 'aprobado' then n := n + 1; end if; exception when others then null; end;
  end loop;
  return n;
end $$;

-- ---------- Administrador (CM → Pagos → ⚡ Mercado Pago automático) ----------
create or replace function public.cfx_mp_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare m jsonb := (select valor from public.cfx_config where clave = 'mp');
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('conectado', coalesce(m ->> 'token', '') <> '', 'activo', public.cfx_mp_on(), 'nick', m ->> 'nick', 'fin', right(public.cfx_secreto(m ->> 'token'), 4),
    'desde', m -> 'desde', 'rotar', coalesce((m ->> 'desde')::timestamptz < now() - interval '365 days', false));
end $$;

-- Conecta (token), prende/pausa (p_activo) o desconecta (sin token y p_activo null).
create or replace function public.cfx_mp_guardar(p_token text, p_activo boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare tk text := nullif(regexp_replace(coalesce(p_token, ''), '\s', '', 'g'), ''); m jsonb := (select valor from public.cfx_config where clave = 'mp'); r jsonb;
begin
  perform public.cfx_es_admin();
  if tk is null then
    if p_activo is null then delete from public.cfx_config where clave = 'mp';
    elsif coalesce(m ->> 'token', '') = '' then raise exception 'Pega tu Access Token de Mercado Pago';
    else update public.cfx_config set valor = valor || jsonb_build_object('activo', p_activo) where clave = 'mp'; end if;
    return public.cfx_mp_estado();
  end if;
  if tk !~ '^(APP_USR|TEST)-[A-Za-z0-9-]{20,}$' or length(tk) > 300 then raise exception 'Ese no es un Access Token: empieza con APP_USR-'; end if;
  r := public.cfx_mp_api(tk, 'GET', '/users/me');
  if coalesce((r ->> 'status')::int, 0) = 0 then raise exception 'No se pudo conectar con Mercado Pago. Intenta de nuevo.'; end if;
  if (r ->> 'status')::int <> 200 then raise exception 'Mercado Pago no aceptó el token: copia el Access Token de producción'; end if;
  insert into public.cfx_config (clave, valor) values ('mp', jsonb_build_object('token', tk, 'activo', coalesce(p_activo, true),
    'nick', left(coalesce(r #>> '{body,nickname}', r #>> '{body,email}', ''), 80)))
  on conflict (clave) do update set valor = excluded.valor;
  return public.cfx_mp_estado();
end $$;

-- "🔄 Revisar" un cobro de Mercado Pago desde CM → Pagos.
create or replace function public.cfx_mp_revisar_admin(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return public.cfx_mp_confirmar(p_id);
end $$;

revoke all on function public.cfx_mp_api(text, text, text, jsonb), public.cfx_mp_monto(text, int, text, text), public.cfx_mp_confirmar(uuid), public.cfx_mp_revisar_pendientes() from public, anon, authenticated;
revoke all on function public.cfx_mp_pagar(text, int, text, text, text, boolean), public.cfx_mp_revisar(), public.cfx_mp_cancelar(), public.cfx_mp_estado(), public.cfx_mp_guardar(text, boolean), public.cfx_mp_revisar_admin(uuid) from public, anon;
revoke all on function public.cfx_flow_pagar(text, int, text, text, text, boolean) from public, anon;
grant execute on function public.cfx_flow_pagar(text, int, text, text, text, boolean) to authenticated;
grant execute on function public.cfx_mp_pagar(text, int, text, text, text, boolean), public.cfx_mp_revisar(), public.cfx_mp_cancelar(), public.cfx_mp_estado(), public.cfx_mp_guardar(text, boolean), public.cfx_mp_revisar_admin(uuid) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-mp';
  perform cron.schedule('cfx-mp', '* * * * *', 'select public.cfx_mp_revisar_pendientes()');
exception when others then
  raise notice 'Revisión de Mercado Pago no programada (%).', sqlerrm;
end $$;

-- ---------------------------------------------------------------------
-- G38 ⚡ FLOW (flow.cl): segundo pago automático para pagar la app, igual que Mercado Pago. Decisión Claude (G33): Flow trae en
--   UNA sola cuenta Webpay (débito/crédito/prepago), transferencia (Khipu) y MACH → Khipu y Webpay directo no hacen falta aparte.
--   CodeFix pega su API Key + Secret Key en CM → Pagos (se guardan en las 7; nadie los lee después). Cobro: medio 'flow' en cfx_pagos;
--   se confirma preguntándole a Flow (getStatusByCommerceId: pagado + monto completo + n° de Flow usado 1 vez) al volver, con el
--   aviso de Flow (función de la app ?cfx_mp=f:<id>, el mismo de MP) y con el cron de cada 1 min. Flow vuelve con POST: la función
--   de la app lo pasa a la página con ?cfx_volver=1 (cfx_pago_volver); si no hay función, vuelve directo a la app.
-- ---------------------------------------------------------------------
alter table public.cfx_pagos add column if not exists volver text;

create or replace function public.cfx_url_cod(p text) returns text
language sql immutable set search_path = '' as $$
  select coalesce(string_agg(case when ch ~ '^[A-Za-z0-9_.~-]$' then ch else regexp_replace(upper(encode(convert_to(ch, 'UTF8'), 'hex')), '(..)', '%\1', 'g') end, '' order by n), '')
  from regexp_split_to_table(coalesce(p, ''), '') with ordinality t(ch, n)
$$;

-- Llama a Flow firmando (HMAC-SHA256 de los parámetros ordenados: nombre+valor). p_cfg: llaves a probar (si no, las guardadas).
create or replace function public.cfx_flow_api(p_metodo text, p_ruta text, p_params jsonb, p_cfg jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f jsonb := public.cfx_llaves(coalesce(p_cfg, (select valor from public.cfx_config where clave = 'flow'))); pr jsonb; firma text; q text; st int; c text;
        base text := case when coalesce((f ->> 'sandbox')::boolean, false) then 'https://sandbox.flow.cl/api' else 'https://www.flow.cl/api' end;
begin
  if coalesce(f ->> 'apikey', '') = '' or coalesce(f ->> 'secret', '') = '' then return jsonb_build_object('status', 0, 'error', 'Flow sin llaves'); end if;
  pr := coalesce(p_params, '{}'::jsonb) || jsonb_build_object('apiKey', f ->> 'apikey');
  select string_agg(k || v, '' order by k collate "C"), string_agg(k || '=' || public.cfx_url_cod(v), '&' order by k collate "C") into firma, q from jsonb_each_text(pr) t(k, v);
  q := q || '&s=' || encode(extensions.hmac(convert_to(firma, 'UTF8'), convert_to(f ->> 'secret', 'UTF8'), 'sha256'), 'hex');
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '10');
  if upper(p_metodo) = 'GET' then
    execute 'select status, content from extensions.http(row($1, $2, $3, $4, $5)::extensions.http_request)' into st, c
      using 'GET', base || p_ruta || '?' || q, array[]::extensions.http_header[], null::text, null::text;
  else
    execute 'select status, content from extensions.http(row($1, $2, $3, $4, $5)::extensions.http_request)' into st, c
      using 'POST', base || p_ruta, array[]::extensions.http_header[], 'application/x-www-form-urlencoded', q;
  end if;
  return jsonb_build_object('status', st, 'body', case when c ~ '^\s*[\{\[]' then c::jsonb end);
exception when others then
  return jsonb_build_object('status', 0, 'error', sqlerrm);
end $$;

-- Crea el cobro en Flow (lo llama cfx_auto_pagar con el cobro ya anotado) y devuelve la página de pago.
create or replace function public.cfx_flow_cobro(p_id uuid, p_titulo text, p_monto int, p_email text, p_volver text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n text := public.cfx_mp_notif('f:' || p_id::text) ->> 'notification_url'; r jsonb;
begin
  if coalesce(p_email, '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    update public.cfx_pagos set estado = 'rechazado', motivo = 'Falta un correo válido para Flow', resuelto = now() where id = p_id;
    return jsonb_build_object('ok', false, 'error', 'Tu cuenta no tiene un correo válido. Usa otra forma de pago.');
  end if;
  if n is null and p_volver is null then
    update public.cfx_pagos set estado = 'rechazado', motivo = 'Sin dirección de regreso', resuelto = now() where id = p_id;
    return jsonb_build_object('ok', false, 'error', 'Flow no está listo en esta app. Usa otra forma de pago.');
  end if;
  update public.cfx_pagos set volver = p_volver where id = p_id;
  r := public.cfx_flow_api('POST', '/payment/create', jsonb_build_object('commerceOrder', p_id::text, 'subject', left('CodeFix · ' || p_titulo, 120),
    'currency', 'CLP', 'amount', p_monto::text, 'email', p_email, 'paymentMethod', '9',
    'urlConfirmation', coalesce(n, p_volver), 'urlReturn', coalesce(n || '&cfx_volver=1', p_volver)));
  if coalesce((r ->> 'status')::int, 0) <> 200 or coalesce(r #>> '{body,url}', '') !~ '^https://' or coalesce(r #>> '{body,token}', '') = '' then
    update public.cfx_pagos set estado = 'rechazado', motivo = 'Flow no respondió', resuelto = now() where id = p_id;
    return jsonb_build_object('ok', false, 'error', 'Flow no respondió. Intenta de nuevo o usa otra forma de pago.');
  end if;
  return jsonb_build_object('ok', true, 'url', (r #>> '{body,url}') || '?token=' || public.cfx_url_cod(r #>> '{body,token}'), 'id', p_id, 'monto', p_monto);
end $$;

-- Pregunta a Flow por ESTE cobro; pagado (status 2) con el monto completo y un n° de Flow no usado → aprueba y avisa.
create or replace function public.cfx_flow_confirmar(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare g public.cfx_pagos; r jsonb; b jsonb; nro text;
begin
  select * into g from public.cfx_pagos where id = p_id for update;
  if g.id is null or g.medio <> 'flow' or g.estado <> 'pendiente' then return g.estado; end if;
  r := public.cfx_flow_api('GET', '/payment/getStatusByCommerceId', jsonb_build_object('commerceId', g.id::text));
  b := r -> 'body';
  if coalesce((r ->> 'status')::int, 0) <> 200 or b is null or coalesce((b ->> 'status')::int, 0) <> 2 or b ->> 'commerceOrder' is distinct from g.id::text
     or coalesce(b ->> 'currency', 'CLP') <> 'CLP' or coalesce((b ->> 'amount')::numeric, 0) < g.monto
     or exists (select 1 from public.cfx_pagos z where z.mp_pago = 'flow:' || (b ->> 'flowOrder')) then
    if g.creado < now() - interval '2 days' then
      update public.cfx_pagos set estado = 'rechazado', motivo = 'No se completó el pago en Flow', resuelto = now() where id = g.id;
      return 'rechazado';
    end if;
    return g.estado;
  end if;
  nro := left(b ->> 'flowOrder', 30);
  update public.cfx_pagos set mp_pago = 'flow:' || nro where id = g.id;
  begin
    perform public.cfx_pago_aprobar(g.id, null, '⚡ Flow n° ' || nro);
  exception when others then
    select * into g from public.cfx_pagos where id = p_id;
    perform public.cfx_pago_key(g, public.cfx_dias_sugeridos(g), 'aprobado', '⚡ Flow n° ' || nro || ' · activación falló (' || left(sqlerrm, 80) || '): key de respaldo');
  end;
  begin
    perform public.cfx_al_cm('⚡ Pago automático aprobado', coalesce(nullif(g.nombre, ''), g.email) || ' · $' || g.monto || coalesce(' · 🧩 ' || g.producto, '') ||
      ' (' || case g.periodo when 'meses' then g.meses || ' meses' else g.periodo end || ', Flow)' || coalesce(' · cupón ' || g.cupon, ''), 'pago');
  exception when others then null; end;
  return 'aprobado';
end $$;

-- La función de la app: a dónde vuelve la persona después de Flow (solo cobros de Flow de los últimos 2 días).
create or replace function public.cfx_pago_volver(p_ref text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare r text := lower(left(coalesce(p_ref, ''), 80));
begin
  if r !~ '^[fn]:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return null; end if;
  if left(r, 1) = 'n' then  -- G107 💳 Flow propio del negocio
    return (select volver from public.cfx_mp_neg_cobros where id = substr(r, 3)::uuid and medio = 'flow' and created_at > now() - interval '2 days' and volver ~ '^https://[^\s"<>]+$');
  end if;
  return (select volver from public.cfx_pagos where id = substr(r, 3)::uuid and medio = 'flow' and creado > now() - interval '2 days' and volver ~ '^https://[^\s"<>]+$');
end $$;

-- ---------- Administrador (CM → Pagos → ⚡ Flow) ----------
create or replace function public.cfx_flow_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare f jsonb := (select valor from public.cfx_config where clave = 'flow');
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('conectado', coalesce(f ->> 'apikey', '') <> '', 'activo', public.cfx_flow_on(), 'sandbox', coalesce((f ->> 'sandbox')::boolean, false), 'fin', right(public.cfx_secreto(f ->> 'apikey'), 4),
    'desde', f -> 'desde', 'rotar', coalesce((f ->> 'desde')::timestamptz < now() - interval '365 days', false));
end $$;

-- Conecta (llaves), prende/pausa (p_activo) o desconecta (sin llaves y p_activo null). p_sandbox = cuenta de pruebas de Flow.
create or replace function public.cfx_flow_guardar(p_apikey text, p_secret text, p_activo boolean, p_sandbox boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k text := nullif(regexp_replace(coalesce(p_apikey, ''), '\s', '', 'g'), ''); sc text := nullif(regexp_replace(coalesce(p_secret, ''), '\s', '', 'g'), '');
        f jsonb := (select valor from public.cfx_config where clave = 'flow'); cfg jsonb; r jsonb;
begin
  perform public.cfx_es_admin();
  if k is null and sc is null then
    if p_activo is null then delete from public.cfx_config where clave = 'flow';
    elsif coalesce(f ->> 'apikey', '') = '' then raise exception 'Pega tu API Key y tu Secret Key de Flow';
    else update public.cfx_config set valor = valor || jsonb_build_object('activo', p_activo) where clave = 'flow'; end if;
    return public.cfx_flow_estado();
  end if;
  if k is null or sc is null then raise exception 'Pega las 2 llaves: API Key y Secret Key'; end if;
  if k !~ '^[A-Za-z0-9-]{20,80}$' then raise exception 'Esa no parece una API Key de Flow (Integración → API Keys)'; end if;
  if sc !~ '^[A-Za-z0-9]{20,100}$' then raise exception 'Esa no parece una Secret Key de Flow'; end if;
  cfg := jsonb_build_object('apikey', k, 'secret', sc, 'activo', coalesce(p_activo, true), 'sandbox', coalesce(p_sandbox, false));
  -- Prueba las llaves con un cobro que no existe: 401/403 = llaves malas; cualquier otra respuesta = Flow las aceptó.
  r := public.cfx_flow_api('GET', '/payment/getStatusByCommerceId', jsonb_build_object('commerceId', 'cfx-prueba'), cfg);
  if coalesce((r ->> 'status')::int, 0) = 0 then raise exception 'No se pudo conectar con Flow. Intenta de nuevo.'; end if;
  if (r ->> 'status')::int in (401, 403) then raise exception 'Flow no aceptó las llaves: cópialas de nuevo (¿son de producción o de pruebas?)'; end if;
  insert into public.cfx_config (clave, valor) values ('flow', cfg) on conflict (clave) do update set valor = excluded.valor;
  return public.cfx_flow_estado();
end $$;

revoke all on function public.cfx_url_cod(text), public.cfx_flow_api(text, text, jsonb, jsonb), public.cfx_flow_cobro(uuid, text, int, text, text), public.cfx_flow_confirmar(uuid), public.cfx_pago_volver(text) from public, anon, authenticated;
grant execute on function public.cfx_pago_volver(text) to service_role;
revoke all on function public.cfx_flow_estado(), public.cfx_flow_guardar(text, text, boolean, boolean) from public, anon;
grant execute on function public.cfx_flow_estado(), public.cfx_flow_guardar(text, text, boolean, boolean) to authenticated;

-- G87 E · ↺ Volver a cero los ingresos (solo admin, con registro). NO borra pagos: los ingresos de los resúmenes se cuentan
-- desde esta fecha (los de prueba quedan en el historial). "Contar todo" lo deshace.
create or replace function public.cfx_ingresos_desde() returns timestamptz
language sql stable security definer set search_path = '' as $$
  select coalesce((select (valor ->> 'desde')::timestamptz from public.cfx_config where clave = 'ingresos_cero'), '-infinity'::timestamptz)
$$;
create or replace function public.cfx_ingresos_cero(p_cero boolean default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if p_cero is true then
    insert into public.cfx_config (clave, valor) values ('ingresos_cero', jsonb_build_object('desde', now()))
      on conflict (clave) do update set valor = excluded.valor;
    perform public.cfx_anotar('ingresos a cero', 'Los resúmenes cuentan desde ' || to_char(now() at time zone 'America/Santiago', 'DD-MM-YYYY HH24:MI'));
  elsif p_cero is false then
    delete from public.cfx_config where clave = 'ingresos_cero';
    perform public.cfx_anotar('ingresos a cero', 'Deshecho: vuelve a contar todo el historial');
  end if;
  return jsonb_build_object('desde', nullif(public.cfx_ingresos_desde(), '-infinity'::timestamptz));
end $$;
revoke all on function public.cfx_ingresos_cero(boolean) from public, anon;
grant execute on function public.cfx_ingresos_desde() to anon, authenticated;
grant execute on function public.cfx_ingresos_cero(boolean) to authenticated;

-- ---------------------------------------------------------------------
-- G95 🎁 PRUEBA 7 DÍAS POR BOTÓN: todos parten FREE. "🎁 Probar Pro 7 días" (hoja ⭐ Premium) y "🎁 Probar 7 días" en cada módulo,
--   UNA vez por correo. cfx_pruebas_usadas guarda el hash del correo (no el correo) y NO se borra al eliminar la cuenta ni en la limpieza:
--   si la persona se borra y vuelve con el mismo correo, ya no ve el botón y el servidor lo rechaza. item: 'pro', la clave del módulo o 'pack'.
--   Días: cfx_config 'pagos' → 'prueba_pro_dias' (si no está, los de 🧩 Módulos 'prueba_dias'; 7). 0 = sin prueba.
--   Gancho opcional de la app: cfx_pro_prueba_app(uuid, text, int) → timestamptz (si no está, usa cfx_dar_premium).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_pruebas_usadas (
  hash   text not null,
  item   text not null check (item ~ '^[a-z_:]{2,40}$'),
  creado timestamptz not null default now(),
  primary key (hash, item)
);
alter table public.cfx_pruebas_usadas enable row level security;
revoke all on public.cfx_pruebas_usadas from anon, authenticated;
create or replace function public.cfx_hash_correo(p_email text) returns text
language sql immutable as $$ select encode(sha256(convert_to(lower(btrim(p_email)), 'UTF8')), 'hex') $$;
create or replace function public.cfx_prueba_hash(p_cuenta uuid) returns text
language sql stable security definer set search_path = '' as $$
  select case when nullif(btrim(u.email), '') is not null then public.cfx_hash_correo(u.email) else public.cfx_hash_correo('id:' || u.id::text) end
  from auth.users u where u.id = p_cuenta
$$;
create or replace function public.cfx_prueba_usada(p_cuenta uuid, p_item text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cfx_pruebas_usadas where hash = public.cfx_prueba_hash(p_cuenta) and item = p_item)
$$;
create or replace function public.cfx_prueba_marcar(p_cuenta uuid, p_item text) returns void
language sql security definer set search_path = '' as $$
  insert into public.cfx_pruebas_usadas (hash, item) select h, p_item from (select public.cfx_prueba_hash(p_cuenta) h) x where h is not null
  on conflict do nothing
$$;
create or replace function public.cfx_pro_prueba_dias() returns int
language sql stable security definer set search_path = '' as $$
  select greatest(0, least(30, coalesce((select (valor ->> 'prueba_pro_dias')::int from public.cfx_config where clave = 'pagos'),
    (select (valor ->> 'prueba_dias')::int from public.cfx_config where clave = 'modulos_venta'), 7)))
$$;
-- ¿Esta cuenta puede tocar 🎁 Probar Pro? (para la hoja ⭐ Premium)
create or replace function public.cfx_pro_prueba(y jsonb) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('dias', d, 'usada', u, 'puede', d > 0 and not u and coalesce(y ->> 'rol', '') in ('negocio', 'cliente')
    and not coalesce((y ->> 'premium_hasta')::timestamptz > now(), false))
  from (select public.cfx_pro_prueba_dias() d, public.cfx_prueba_usada((y ->> 'id')::uuid, 'pro') u) x
$$;
create or replace function public.cfx_pro_probar() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); u uuid := (y ->> 'id')::uuid; d int := public.cfx_pro_prueba_dias(); h timestamptz;
begin
  if u is null or u <> auth.uid() then raise exception 'Inicia sesión'; end if;
  if coalesce(y ->> 'rol', '') not in ('negocio', 'cliente') then raise exception 'Esta cuenta no puede probar Premium'; end if;
  if d <= 0 then raise exception 'La prueba gratis no está disponible ahora'; end if;
  if coalesce((y ->> 'premium_hasta')::timestamptz > now(), false) then raise exception 'Ya tienes Premium activo'; end if;
  if public.cfx_prueba_usada(u, 'pro') then raise exception 'Ya usaste tu prueba gratis de Premium con este correo'; end if;
  perform public.cfx_prueba_marcar(u, 'pro');
  if to_regprocedure('public.cfx_pro_prueba_app(uuid,text,integer)') is not null then
    execute 'select public.cfx_pro_prueba_app($1, $2, $3)' into h using u, y ->> 'rol', d;
  else h := public.cfx_dar_premium(u, y ->> 'rol', d); end if;
  if h is null then raise exception 'No se pudo activar la prueba'; end if;
  perform public.cfx_anotar('premium', 'prueba gratis ' || d || ' días · ' || u);
  return jsonb_build_object('ok', true, 'hasta', h, 'dias', d);
end $$;
-- Centro de Mando → Control → 🎁 Pruebas: quién probó qué y cuándo (correo solo si la cuenta sigue existiendo).
create or replace function public.cfx_pruebas_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('total', (select count(*) from public.cfx_pruebas_usadas),
    'items', (select coalesce(jsonb_object_agg(item, n), '{}') from (select item, count(*) n from public.cfx_pruebas_usadas group by item) x),
    'ultimas', (select coalesce(jsonb_agg(jsonb_build_object('item', p.item, 'creado', p.creado, 'email', coalesce(u.email, '')) order by p.creado desc), '[]')
      from (select * from public.cfx_pruebas_usadas order by creado desc limit 200) p
      left join (select distinct on (h) h, email from (select public.cfx_hash_correo(x.email) h, x.email from auth.users x where nullif(btrim(x.email), '') is not null) y) u on u.h = p.hash));
end $$;
revoke all on function public.cfx_hash_correo(text), public.cfx_prueba_hash(uuid), public.cfx_prueba_usada(uuid, text), public.cfx_prueba_marcar(uuid, text),
  public.cfx_pro_prueba_dias(), public.cfx_pro_prueba(jsonb) from public, anon, authenticated;
revoke all on function public.cfx_pro_probar(), public.cfx_pruebas_admin() from public, anon;
grant execute on function public.cfx_pro_probar(), public.cfx_pruebas_admin() to authenticated;

-- ---------------------------------------------------------------------
-- G108 🔁 RENOVACIÓN AUTOMÁTICA de ⭐ Premium y 🧩 módulos (suscripción "preapproval" de Mercado Pago con la cuenta de CodeFix,
--   el mismo motor de G106). La persona autoriza su tarjeta 1 vez; MP cobra solo cada mes (o cada año). Cada cobro aprobado
--   (CLP, monto completo, n° usado 1 sola vez) crea un pago en cfx_pagos ('🔁 Renovación automática') y se aprueba con
--   cfx_pago_aprobar → suma 30/365 días igual que un pago normal. Si el plan sigue activo, el 1.er cobro es 1 día antes de que venza.
--   Quitar = se apaga EN Mercado Pago (MP caído: no se marca y se reintenta). Sin cupón (el cupón es para un pago suelto).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_mp_subs (
  id          uuid primary key default gen_random_uuid(),
  cuenta      uuid not null,
  email       text not null default '',
  nombre      text not null default '',
  rol         text not null,
  producto    text check (producto is null or producto ~ '^[a-z0-9_]{2,30}$'),
  periodo     text not null check (periodo in ('mensual', 'anual')),
  monto       int not null check (monto > 0),
  pagador     text not null default '',
  preapproval text unique,
  estado      text not null default 'pendiente' check (estado in ('pendiente', 'activa', 'pausada', 'cancelada')),
  inicio      timestamptz,
  cobros      int not null default 0,
  ultimo_at   timestamptz,
  revisado_at timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists cfx_mp_subs_cuenta on public.cfx_mp_subs (cuenta, created_at desc);
alter table public.cfx_mp_subs drop constraint if exists cfx_mp_subs_producto_check;  -- G164 b: 'equipos_N' lleva números
alter table public.cfx_mp_subs add constraint cfx_mp_subs_producto_check check (producto is null or producto ~ '^[a-z0-9_]{2,30}$');
create index if not exists cfx_mp_subs_viva on public.cfx_mp_subs (revisado_at) where estado <> 'cancelada';
alter table public.cfx_mp_subs enable row level security;
revoke all on public.cfx_mp_subs from anon, authenticated;

create table if not exists public.cfx_mp_sub_cobros (
  id   text primary key,           -- n° del cobro autorizado de MP (1 sola vez)
  sub  uuid not null,
  pago uuid,
  at   timestamptz not null default now()
);
alter table public.cfx_mp_sub_cobros enable row level security;
revoke all on public.cfx_mp_sub_cobros from anon, authenticated;

-- Mis renovaciones vivas (para la ventana de pago): [{ producto, periodo, monto, estado, inicio, cobros, ultimo }]
create or replace function public.cfx_mp_subs_de(p_cuenta uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('producto', producto, 'periodo', periodo, 'monto', monto, 'estado', estado, 'inicio', inicio,
    'cobros', cobros, 'ultimo', ultimo_at) order by created_at desc), '[]')
  from public.cfx_mp_subs where cuenta = p_cuenta and estado <> 'cancelada'
$$;

-- La persona prende la renovación automática: devuelve { ok, url } (página de MP para autorizar la tarjeta) o { ok: false, error }.
create or replace function public.cfx_mp_suscribir(p_periodo text, p_producto text default null, p_email text default null, p_volver text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); u uuid; tk text := public.cfx_secreto((select valor ->> 'token' from public.cfx_config where clave = 'mp'));
        m text := lower(trim(coalesce(p_email, ''))); v text := left(coalesce(p_volver, ''), 500); pr text := nullif(trim(coalesce(p_producto, '')), '');
        monto int; h timestamptz; ini timestamptz; s public.cfx_mp_subs; r jsonb; tit text;
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  u := (y ->> 'id')::uuid;
  if not public.cfx_mp_on() then raise exception 'La renovación automática necesita Mercado Pago. Usa otra forma de pago.'; end if;
  if y ->> 'rol' not in ('negocio', 'cliente') then raise exception 'Pide al dueño de la cuenta que lo active'; end if;
  if p_periodo not in ('mensual', 'anual') then raise exception 'La renovación automática es para 1 mes o 1 año'; end if;
  if pr is not null then
    if public.cfx_negocio_dueno(public.cfx_negocio_cuenta(u)) is distinct from u then raise exception 'Pide al dueño del negocio que lo active'; end if;
    if not public.cfx_venta_item_ok(pr) then raise exception 'Módulo no válido'; end if;
  end if;
  if m !~ '^[^@\s"<>]+@[^@\s"<>]+\.[a-z]{2,}$' or length(m) > 120 then raise exception 'Escribe el correo de tu cuenta de Mercado Pago'; end if;
  if v !~ '^https://[^\s"<>]+$' then raise exception 'Falta la dirección de regreso'; end if;
  if exists (select 1 from public.cfx_mp_subs where cuenta = u and producto is not distinct from pr and estado in ('activa', 'pausada')) then
    raise exception 'Ya se renueva solo'; end if;
  if (select count(*) from public.cfx_mp_subs where cuenta = u and created_at > now() - interval '1 day') >= 10 then raise exception 'Demasiados intentos hoy. Escribe a soporte.'; end if;
  monto := public.cfx_mp_monto(p_periodo, null, pr, null);
  if monto < 1 then raise exception 'Este plan aún no tiene precio'; end if;
  -- Si lo que pagó sigue activo, el 1.er cobro es 1 día antes de que venza (no paga 2 veces lo mismo).
  if pr is null then h := (select max(hasta) from public.cfx_pagos where cuenta = u and producto is null and estado = 'aprobado' and not regalo);
  else h := (select max(hasta) from public.cfx_modulos_negocio where negocio = public.cfx_negocio_cuenta(u) and modulo = any (public.cfx_venta_modulos(pr))); end if;
  ini := greatest(now() + interval '5 minutes', coalesce(h - interval '1 day', now()));
  update public.cfx_mp_subs set estado = 'cancelada', updated_at = now() where cuenta = u and producto is not distinct from pr and estado = 'pendiente';  -- intento sin autorizar
  insert into public.cfx_mp_subs (cuenta, email, nombre, rol, producto, periodo, monto, pagador, inicio)
  values (u, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), y ->> 'rol', pr, p_periodo, monto, m, ini)
  returning * into s;
  tit := 'CodeFix · ' || case when pr is not null then 'Módulo ' || pr else 'Premium' end || case p_periodo when 'anual' then ' · cada año' else ' · cada mes' end;
  r := public.cfx_mp_api(tk, 'POST', '/preapproval', jsonb_build_object(
    'reason', left(tit, 120), 'external_reference', 's:' || s.id::text, 'payer_email', m, 'back_url', v, 'status', 'pending',
    'auto_recurring', jsonb_build_object('frequency', case p_periodo when 'anual' then 12 else 1 end, 'frequency_type', 'months', 'currency_id', 'CLP',
      'transaction_amount', monto, 'start_date', to_char(ini at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+00:00"'))));
  if coalesce((r ->> 'status')::int, 0) not in (200, 201) or r #>> '{body,init_point}' is null or r #>> '{body,id}' is null then
    delete from public.cfx_mp_subs where id = s.id;
    return jsonb_build_object('ok', false, 'error', coalesce('Mercado Pago: ' || left(r #>> '{body,message}', 160), 'Mercado Pago no respondió. Intenta de nuevo.'));
  end if;
  update public.cfx_mp_subs set preapproval = left(r #>> '{body,id}', 60), revisado_at = now() where id = s.id;
  return jsonb_build_object('ok', true, 'url', r #>> '{body,init_point}', 'monto', monto, 'inicio', ini);
end $$;

-- Un cobro aprobado de la suscripción → pago aprobado (activa/extiende). Si la activación falla, queda con 🔑 key de respaldo.
create or replace function public.cfx_mp_sub_cobro(p_sub uuid, p_cobro text, p_pago text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare s public.cfx_mp_subs; i uuid; g public.cfx_pagos; mot text;
begin
  select * into s from public.cfx_mp_subs where id = p_sub;
  if s.id is null then return false; end if;
  insert into public.cfx_mp_sub_cobros (id, sub) values (left(p_cobro, 40), s.id) on conflict do nothing;
  if not found then return false; end if;
  mot := '🔁 Renovación automática · Mercado Pago n° ' || left(coalesce(p_pago, p_cobro), 40);
  insert into public.cfx_pagos (cuenta, email, nombre, rol, periodo, monto, medio, nota, producto, mp_desde, mp_pago)
  values (s.cuenta, s.email, s.nombre, s.rol, s.periodo, s.monto, 'mp', '🔁 Renovación automática', s.producto, now(),
          case when p_pago is not null and not exists (select 1 from public.cfx_pagos where mp_pago = left(p_pago, 40)) then left(p_pago, 40) end)
  returning id into i;
  update public.cfx_mp_sub_cobros set pago = i where id = left(p_cobro, 40);
  begin
    perform public.cfx_pago_aprobar(i, null, mot);
  exception when others then
    select * into g from public.cfx_pagos where id = i;
    perform public.cfx_pago_key(g, public.cfx_dias_sugeridos(g), 'aprobado', left(mot || ' · activación falló (' || left(sqlerrm, 60) || '): key de respaldo', 200));
  end;
  begin
    perform public.cfx_al_cm('🔁 Renovación automática cobrada', coalesce(nullif(s.nombre, ''), s.email) || ' · $' || s.monto || ' · ' ||
      coalesce('🧩 ' || s.producto, '⭐ Premium') || ' (' || s.periodo || ', Mercado Pago)', 'pago');
  exception when others then null; end;
  return true;
end $$;

-- Pregunta a MP por UNA suscripción: estado + cobros nuevos. Devuelve cuántos cobros nuevos encontró.
create or replace function public.cfx_mp_sub_revisar(p_id uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare s public.cfx_mp_subs; tk text := public.cfx_secreto((select valor ->> 'token' from public.cfx_config where clave = 'mp')); r jsonb; e jsonb; nuevo text; n int := 0;
begin
  select * into s from public.cfx_mp_subs where id = p_id for update skip locked;
  if s.id is null or s.preapproval is null or s.estado = 'cancelada' or coalesce(tk, '') = '' then return 0; end if;
  update public.cfx_mp_subs set revisado_at = now() where id = s.id;
  r := public.cfx_mp_api(tk, 'GET', '/preapproval/' || s.preapproval);
  if coalesce((r ->> 'status')::int, 0) = 200 then
    nuevo := case r #>> '{body,status}' when 'authorized' then 'activa' when 'paused' then 'pausada' when 'cancelled' then 'cancelada' else s.estado end;
    if nuevo <> s.estado then
      update public.cfx_mp_subs set estado = nuevo, updated_at = now() where id = s.id;
      begin
        if nuevo = 'activa' and s.estado = 'pendiente' then
          perform public.cfx_avisar(s.cuenta, '🔁 Renovación automática activa', coalesce('🧩 ' || s.producto, '⭐ Premium') || ': se paga solo ' ||
            case s.periodo when 'anual' then 'cada año' else 'cada mes' end || ' ($' || s.monto || '). 1.er cobro el ' || to_char(s.inicio at time zone 'America/Santiago', 'DD/MM/YYYY') || '.');
          perform public.cfx_al_cm('🔁 Renovación automática nueva', coalesce(nullif(s.nombre, ''), s.email) || ' · ' || coalesce('🧩 ' || s.producto, '⭐ Premium') || ' · $' || s.monto || ' (' || s.periodo || ')', 'pago');
        elsif nuevo = 'cancelada' and s.estado <> 'pendiente' then
          perform public.cfx_avisar(s.cuenta, '🔁 Renovación automática apagada', coalesce('🧩 ' || s.producto, '⭐ Premium') || ' ya no se paga solo. Lo que pagaste sigue activo hasta que venza.');
        end if;
      exception when others then null; end;
      if nuevo = 'cancelada' then return n; end if;
    end if;
  end if;
  r := public.cfx_mp_api(tk, 'GET', '/authorized_payments/search?preapproval_id=' || s.preapproval);
  for e in select x from jsonb_array_elements(coalesce(r #> '{body,results}', '[]'::jsonb)) x
           where coalesce(x #>> '{payment,status}', '') = 'approved' and coalesce(x ->> 'preapproval_id', s.preapproval) = s.preapproval
             and coalesce(x ->> 'currency_id', 'CLP') = 'CLP' and coalesce((x ->> 'transaction_amount')::numeric, 0) >= s.monto
             and x ->> 'id' is not null loop
    if public.cfx_mp_sub_cobro(s.id, e ->> 'id', e #>> '{payment,id}') then
      n := n + 1;
      update public.cfx_mp_subs set cobros = cobros + 1, ultimo_at = now(), estado = case when estado = 'pendiente' then 'activa' else estado end, updated_at = now() where id = s.id;
    end if;
  end loop;
  return n;
end $$;

-- Quitar la renovación automática (lo pagado sigue activo hasta que venza). false = MP no respondió (se reintenta).
create or replace function public.cfx_mp_sub_quitar(p_producto text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); s public.cfx_mp_subs; tk text := public.cfx_secreto((select valor ->> 'token' from public.cfx_config where clave = 'mp')); r jsonb; todo boolean := true;
        pr text := nullif(trim(coalesce(p_producto, '')), '');
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  for s in select * from public.cfx_mp_subs where cuenta = (y ->> 'id')::uuid and producto is not distinct from pr and estado <> 'cancelada' for update loop
    if s.preapproval is not null and coalesce(tk, '') <> '' then
      r := public.cfx_mp_api(tk, 'PUT', '/preapproval/' || s.preapproval, jsonb_build_object('status', 'cancelled'));
      if coalesce((r ->> 'status')::int, 0) not in (200, 201) and coalesce(r #>> '{body,status}', '') <> 'cancelled' then todo := false; continue; end if;
    end if;
    update public.cfx_mp_subs set estado = 'cancelada', updated_at = now() where id = s.id;
  end loop;
  if not todo then return jsonb_build_object('ok', false, 'error', 'Mercado Pago no respondió. Intenta de nuevo en un rato.'); end if;
  return jsonb_build_object('ok', true);
end $$;

-- Mis suscripciones (al volver de MP / "Ya autoricé"): revisa y devuelve cuántos cobros nuevos hubo.
create or replace function public.cfx_mp_subs_revisar_mias(p_cuenta uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare i uuid; n int := 0;
begin
  for i in select id from public.cfx_mp_subs where cuenta = p_cuenta and estado <> 'cancelada' and preapproval is not null order by created_at desc limit 5 loop
    n := n + public.cfx_mp_sub_revisar(i);
  end loop;
  return n;
end $$;

-- Cron: pendientes (cada 1 min, 2 días; después se dan por abandonadas) · vivas (cada 30 min).
create or replace function public.cfx_mp_subs_revisar() returns int
language plpgsql security definer set search_path = '' as $$
declare i uuid; n int := 0;
begin
  update public.cfx_mp_subs set estado = 'cancelada', updated_at = now() where estado = 'pendiente' and created_at < now() - interval '2 days' and cobros = 0;
  if not public.cfx_mp_on() then return 0; end if;
  for i in select id from public.cfx_mp_subs where estado <> 'cancelada' and preapproval is not null
             and (revisado_at is null or revisado_at < now() - case when estado = 'pendiente' then interval '1 minute' else interval '30 minutes' end)
           order by revisado_at nulls first limit 30 loop
    begin n := n + public.cfx_mp_sub_revisar(i); exception when others then null; end;
  end loop;
  return n;
end $$;

-- CM → Pagos: cuántas renovaciones automáticas hay vivas (y las últimas).
create or replace function public.cfx_mp_subs_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('activas', (select count(*) from public.cfx_mp_subs where estado = 'activa'),
    'items', (select coalesce(jsonb_agg(jsonb_build_object('email', email, 'nombre', nombre, 'producto', producto, 'periodo', periodo, 'monto', monto,
      'estado', estado, 'cobros', cobros, 'ultimo', ultimo_at, 'inicio', inicio) order by created_at desc), '[]')
      from (select * from public.cfx_mp_subs where estado <> 'cancelada' order by created_at desc limit 100) x));
end $$;

revoke all on function public.cfx_mp_subs_de(uuid), public.cfx_mp_sub_cobro(uuid, text, text), public.cfx_mp_sub_revisar(uuid),
  public.cfx_mp_subs_revisar_mias(uuid), public.cfx_mp_subs_revisar() from public, anon, authenticated;
revoke all on function public.cfx_mp_suscribir(text, text, text, text), public.cfx_mp_sub_quitar(text), public.cfx_mp_subs_admin() from public, anon;
grant execute on function public.cfx_mp_suscribir(text, text, text, text), public.cfx_mp_sub_quitar(text), public.cfx_mp_subs_admin() to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-mp-subs';
  perform cron.schedule('cfx-mp-subs', '* * * * *', 'select public.cfx_mp_subs_revisar()');
exception when others then
  raise notice 'Revisión de renovaciones automáticas no programada (%).', sqlerrm;
end $$;
-- ---------------------------------------------------------------------
-- CodeFix · Administración común (igual en las 6 apps; se maneja desde el Centro de Mando → Control).
--   Planes (interruptores sí/no y límites), textos, aviso a todos, keys de Premium, cupones de descuento,
--   verificación de identidad y registro de lo que hace el administrador.
--   Cada app define antes: cfx_planes_app(), cfx_plan_guardar_app(text, text, jsonb, jsonb), cfx_textos_app(),
--   cfx_texto_guardar_app(text, text), cfx_destinatarios(text) y cfx_marcar_verificado(uuid, boolean).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_registro (
  id bigserial primary key, quien text not null default '', accion text not null, detalle text not null default '', creado timestamptz not null default now());
create table if not exists public.cfx_keys (
  id uuid primary key default gen_random_uuid(), hash text not null unique, ultimos text not null, rol text not null check (rol in ('negocio', 'cliente')),
  dias int not null check (dias between 1 and 3660), nota text not null default '', creado timestamptz not null default now(),
  usada_por uuid, usada_email text, usada_at timestamptz, revocada boolean not null default false);
-- G81 d: item '' = Premium · clave de un módulo o de un pack = activa ese módulo/pack (solo negocios). 1 uso cada key.
alter table public.cfx_keys add column if not exists item text not null default '';
create table if not exists public.cfx_cupones (
  codigo text primary key check (codigo ~ '^[A-Z0-9-]{3,20}$'), pct int not null check (pct between 1 and 100), usos_max int, usos int not null default 0,
  vence date, activo boolean not null default true, creado timestamptz not null default now());
create table if not exists public.cfx_verificaciones (
  cuenta uuid primary key, email text not null default '', nombre text not null default '', rut text not null, documento text not null default '',
  frente text, reverso text, selfie text, estado text not null default 'pendiente' check (estado in ('pendiente', 'aprobada', 'rechazada')),
  motivo text not null default '', creado timestamptz not null default now(), resuelto timestamptz);
alter table public.cfx_registro enable row level security;
alter table public.cfx_keys enable row level security;
alter table public.cfx_cupones enable row level security;
alter table public.cfx_verificaciones enable row level security;
revoke all on public.cfx_registro, public.cfx_keys, public.cfx_cupones, public.cfx_verificaciones from anon, authenticated;

create or replace function public.cfx_anotar(p_accion text, p_detalle text) returns void
language sql security definer set search_path = '' as $$
  insert into public.cfx_registro (quien, accion, detalle) values (coalesce((select email from auth.users where id = auth.uid()), 'sistema'), left(p_accion, 60), left(coalesce(p_detalle, ''), 400))
$$;
create or replace function public.cfx_registro_lista(p_limite int default 200) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(x order by x.id desc), '[]') from (select * from public.cfx_registro order by id desc limit greatest(1, least(coalesce(p_limite, 200), 2000))) x);
end $$;

-- ---------- Planes: [{grupo, clave, free, premium}] (números o sí/no) ----------
-- Borrar el registro de cambios (el común y el propio de la app, si tiene): lo de más de N días, o todo con 0. Solo el administrador.
create or replace function public.cfx_registro_borrar(p_dias int default 30) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0; k int; col text; desde timestamptz := case when coalesce(p_dias, 0) <= 0 then 'infinity'::timestamptz else now() - make_interval(days => p_dias) end;
begin
  perform public.cfx_es_admin();
  delete from public.cfx_registro where creado < desde; get diagnostics n = row_count;
  if to_regclass('public.auditoria') is not null then
    select c.column_name into col from information_schema.columns c where c.table_schema = 'public' and c.table_name = 'auditoria'
      and c.column_name in ('created_at', 'at', 'creado', 'fecha') and c.data_type like 'timestamp%' order by c.ordinal_position limit 1;
    if col is not null then execute format('delete from public.auditoria where %I < $1', col) using desde; get diagnostics k = row_count; n := n + k; end if;
  end if;
  insert into public.cfx_registro (quien, accion, detalle) values (coalesce((select email from auth.users where id = auth.uid()), 'sistema'), 'registro borrado',
    case when coalesce(p_dias, 0) <= 0 then 'todo' else 'más de ' || p_dias || ' días' end || ' (' || n || ' filas)');
  return n;
end $$;
revoke all on function public.cfx_registro_borrar(int) from public, anon;
grant execute on function public.cfx_registro_borrar(int) to authenticated;

create or replace function public.cfx_planes() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return public.cfx_planes_app();
end $$;
create or replace function public.cfx_plan_guardar(p_grupo text, p_clave text, p_free jsonb, p_premium jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if jsonb_typeof(p_free) not in ('number', 'boolean') or jsonb_typeof(p_premium) not in ('number', 'boolean') then raise exception 'Valor no válido'; end if;
  perform public.cfx_plan_guardar_app(p_grupo, p_clave, p_free, p_premium);
  perform public.cfx_anotar('plan', p_grupo || '.' || p_clave || ': gratis ' || p_free::text || ' · premium ' || p_premium::text);
end $$;

-- ---------- Textos: [{clave, valor}] ----------
create or replace function public.cfx_textos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return public.cfx_textos_app();
end $$;
create or replace function public.cfx_texto_guardar(p_clave text, p_valor text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  perform public.cfx_texto_guardar_app(p_clave, left(coalesce(p_valor, ''), 2000));
  perform public.cfx_anotar('texto', p_clave);
end $$;

-- ---------- Aviso a todos: destino todos | negocios | clientes | premium | gratis ----------
create or replace function public.cfx_aviso_masivo(p_destino text, p_titulo text, p_cuerpo text) returns int
language plpgsql security definer set search_path = '' as $$
declare u uuid; n int := 0;
begin
  perform public.cfx_es_admin();
  if trim(coalesce(p_titulo, '')) = '' then raise exception 'Escribe el título'; end if;
  if p_destino not in ('todos', 'negocios', 'clientes', 'premium', 'gratis', 'ofertas') then raise exception 'Destino no válido'; end if;
  -- 'ofertas' = publicidad: solo a quienes aceptaron recibir ofertas (consentimiento, sql/legal.sql).
  for u in select d from public.cfx_destinatarios(case when p_destino = 'ofertas' then 'todos' else p_destino end) d where p_destino <> 'ofertas' or public.cfx_acepta(d, 'ofertas') loop
    perform public.cfx_avisar(u, left(p_titulo, 80), left(coalesce(p_cuerpo, ''), 240));
    n := n + 1;
  end loop;
  perform public.cfx_anotar('aviso', p_destino || ' (' || n || '): ' || p_titulo);
  return n;
end $$;

-- ---------- Nueva versión disponible: push a todos al liberar (una sola vez por versión) ----------
-- G44b: el aviso dice SOLO categorías (🔒 Seguridad · ⚙️ Funcionamiento · 🖥️ Sistema · ✏️ Mejoras · 🎁 Premios/novedades), nunca qué se hizo.
-- p_notas trae las categorías (claves seg/func/sis/mej/pre o sus nombres); el texto libre NO llega a los usuarios.
-- El detalle (p_detalle) queda solo para el administrador: en cfx_versiones (sin políticas = nadie lo lee) y en el 📜 Registro.
create table if not exists public.cfx_versiones (version text primary key, notas text not null default '', avisados int not null default 0, creado timestamptz not null default now());
alter table public.cfx_versiones add column if not exists detalle text not null default '';
alter table public.cfx_versiones enable row level security;
create or replace function public.cfx_version_categorias(p text) returns text
language sql immutable set search_path = '' as $$
  select coalesce(string_agg(c.nombre, ' · ' order by c.orden), '')
  from (values (1, '🔒 Seguridad', '(^|[^a-z])seg([^a-z]|$)|🔒|seguridad'), (2, '⚙️ Funcionamiento', '(^|[^a-z])func([^a-z]|$)|⚙|funcionamiento'),
               (3, '🖥️ Sistema', '(^|[^a-z])sis([^a-z]|$)|🖥|sistema'), (4, '✏️ Mejoras', '(^|[^a-z])mej([^a-z]|$)|✏|mejora'),
               (5, '🎁 Premios/novedades', '(^|[^a-z])pre([^a-z]|$)|🎁|premio|novedad')) c(orden, nombre, patron)
  where lower(coalesce(p, '')) ~ c.patron
$$;
drop function if exists public.cfx_avisar_version(text, text, text);
create or replace function public.cfx_avisar_version(p_version text, p_notas text default '', p_app text default '', p_detalle text default '') returns int
language plpgsql security definer set search_path = '' as $$
declare u uuid; n int := 0; v text := trim(coalesce(p_version, '')); cat text := public.cfx_version_categorias(p_notas);
  det text := left(trim(coalesce(nullif(trim(coalesce(p_detalle, '')), ''), p_notas, '')), 400);
begin
  perform public.cfx_es_admin();
  if v !~ '^[0-9]+(\.[0-9]+){0,3}$' then raise exception 'Versión no válida'; end if;
  if exists (select 1 from public.cfx_versiones where version = v) then return 0; end if;
  for u in select * from public.cfx_destinatarios('todos') loop
    perform public.cfx_avisar(u, '🔄 Nueva versión', left(coalesce(nullif(trim(p_app), '') || ' ', '') || 'v' || v || case when cat <> '' then ': ' || cat else '' end || '. Se actualiza sola al abrirla.', 240));
    n := n + 1;
  end loop;
  insert into public.cfx_versiones (version, notas, avisados, detalle) values (v, cat, n, det);
  perform public.cfx_anotar('version', left('v' || v || ' avisada a ' || n || case when cat <> '' then ' · ' || cat else '' end || case when det <> '' then ' — ' || det else '' end, 500));
  return n;
end $$;
revoke execute on function public.cfx_avisar_version(text, text, text, text) from public, anon;
grant execute on function public.cfx_avisar_version(text, text, text, text) to authenticated;
revoke all on function public.cfx_version_categorias(text) from public, anon, authenticated;

-- ---------- Keys de Premium (de un solo uso). Se guardan cifradas: el código completo solo se ve al crearlas. ----------
drop function if exists public.cfx_keys_crear(int, text, int, text);
create or replace function public.cfx_keys_crear(p_n int, p_rol text, p_dias int, p_nota text default '', p_item text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c text; out jsonb := '[]'::jsonb; it text := trim(coalesce(p_item, ''));
begin
  perform public.cfx_es_admin();
  if p_rol not in ('negocio', 'cliente') or coalesce(p_dias, 0) not between 1 and 3660 or coalesce(p_n, 0) not between 1 and 50 then raise exception 'Datos no válidos'; end if;
  if it <> '' and (p_rol <> 'negocio' or cardinality(public.cfx_venta_modulos(it)) = 0) then raise exception 'Módulo o pack no válido (las keys de módulos son para negocios)'; end if;
  for i in 1..p_n loop
    c := upper(replace(gen_random_uuid()::text, '-', ''));
    c := 'CFX-' || substr(c, 1, 4) || '-' || substr(c, 5, 4) || '-' || substr(c, 9, 4);
    insert into public.cfx_keys (hash, ultimos, rol, dias, nota, item) values (encode(sha256(convert_to(c, 'UTF8')), 'hex'), right(c, 4), p_rol, p_dias, left(coalesce(p_nota, ''), 120), it);
    out := out || to_jsonb(c);
  end loop;
  perform public.cfx_anotar('keys', p_n || ' keys ' || case when it = '' then 'Premium ' || p_rol else it end || ' de ' || p_dias || ' días');
  return out;
end $$;
-- G81 d: aplica una key ya validada a una cuenta (Premium o módulo/pack). Si el negocio ya tiene todo lo de la key activo, no la gasta.
create or replace function public.cfx_key_dar(k public.cfx_keys, p_cuenta uuid, p_email text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare h timestamptz; n uuid; nom text;
begin
  if coalesce(k.item, '') = '' then
    h := public.cfx_dar_premium(p_cuenta, k.rol, k.dias);
    if h is null then return jsonb_build_object('error', 'No se encontró la cuenta'); end if;
    insert into public.cfx_exentos (cuenta, nota) values (p_cuenta, 'Key ' || k.ultimos) on conflict (cuenta) do nothing;
    nom := 'Premium';
  else
    n := public.cfx_negocio_cuenta(p_cuenta);
    if n is null then return jsonb_build_object('error', 'Esta key es para negocios'); end if;
    nom := coalesce(case when public.cfx_equipos_n(k.item) is not null then '📱 ' || public.cfx_equipos_n(k.item) || ' equipos más' end,  -- G164 b
      (select c.nombre from public.cfx_modulos_catalogo() c where c.clave = k.item), public.cfx_venta() #>> array['packs', k.item, 'nombre'], k.item);
    if cardinality(public.cfx_venta_modulos(k.item)) = 0 then return jsonb_build_object('error', 'Este módulo ya no está disponible'); end if;
    if public.cfx_equipos_n(k.item) is null and not exists (select 1 from unnest(public.cfx_venta_modulos(k.item)) x where not exists (
        select 1 from public.cfx_modulos_negocio m where m.negocio = n and m.modulo = x and m.hasta > now())) then
      return jsonb_build_object('error', 'Ya tienes ' || nom || ' activo. Guarda la key para cuando venza o para otro negocio.');
    end if;
    h := public.cfx_modulos_dar(n, k.item, k.dias, 'pago');
  end if;
  update public.cfx_keys set usada_por = p_cuenta, usada_email = left(coalesce(p_email, ''), 200), usada_at = now() where id = k.id;
  return jsonb_build_object('hasta', h, 'dias', k.dias, 'item', coalesce(k.item, ''), 'nombre', nom);
end $$;
revoke all on function public.cfx_key_dar(public.cfx_keys, uuid, text) from public, anon, authenticated;
create or replace function public.cfx_keys_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(to_jsonb(k) - 'hash' order by k.creado desc), '[]') from (select * from public.cfx_keys order by creado desc limit 300) k);
end $$;
create or replace function public.cfx_key_revocar(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  update public.cfx_keys set revocada = true where id = p_id and usada_por is null;
  perform public.cfx_anotar('key revocada', p_id::text);
end $$;
create or replace function public.cfx_key_canjear(p_codigo text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); k public.cfx_keys; r jsonb; c text := upper(trim(coalesce(p_codigo, '')));
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  if (select count(*) from public.cfx_registro where accion = 'key fallida' and detalle = (y ->> 'id') and creado > now() - interval '1 hour') >= 10 then
    raise exception 'Demasiados intentos. Prueba en una hora.';
  end if;
  select * into k from public.cfx_keys where hash = encode(sha256(convert_to(c, 'UTF8')), 'hex') for update;
  if k.id is null or k.revocada or k.usada_por is not null then
    -- Sin raise: si no, el registro se deshace y el límite de 10 por hora nunca cuenta (núcleo 2.48).
    insert into public.cfx_registro (quien, accion, detalle) values (coalesce(y ->> 'email', ''), 'key fallida', y ->> 'id');
    return jsonb_build_object('error', 'Key no válida o ya usada');
  end if;
  if k.rol <> coalesce(y ->> 'rol', '') then raise exception 'Esta key es para cuentas de %', case when k.rol = 'negocio' then 'negocio' else 'cliente' end; end if;
  r := public.cfx_key_dar(k, (y ->> 'id')::uuid, y ->> 'email');
  if r ? 'error' then return r; end if;
  perform public.cfx_avisar_admin('🔑 Key canjeada', coalesce(y ->> 'email', '') || ' · ' || (r ->> 'nombre') || ' · ' || k.dias || ' días');
  return r;
end $$;

-- ---------- Cupones de descuento (se aplican al pagar Premium) ----------
create or replace function public.cfx_cupon_ver(p_codigo text) returns int
language plpgsql stable security definer set search_path = '' as $$
declare c public.cfx_cupones;
begin
  if auth.uid() is null then raise exception 'Inicia sesión'; end if;
  select * into c from public.cfx_cupones where codigo = upper(trim(coalesce(p_codigo, '')));
  if c.codigo is null or not c.activo or (c.vence is not null and c.vence < current_date) or (c.usos_max is not null and c.usos >= c.usos_max) then
    raise exception 'Cupón no válido o vencido';
  end if;
  return c.pct;
end $$;
create or replace function public.cfx_cupones_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(to_jsonb(c) order by c.creado desc), '[]') from public.cfx_cupones c);
end $$;
create or replace function public.cfx_cupon_guardar(p_codigo text, p_pct int, p_usos_max int default null, p_vence date default null, p_activo boolean default true) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  insert into public.cfx_cupones (codigo, pct, usos_max, vence, activo) values (upper(trim(p_codigo)), p_pct, p_usos_max, p_vence, coalesce(p_activo, true))
  on conflict (codigo) do update set pct = excluded.pct, usos_max = excluded.usos_max, vence = excluded.vence, activo = excluded.activo;
  perform public.cfx_anotar('cupón', upper(trim(p_codigo)) || ' ' || p_pct || '%');
end $$;
create or replace function public.cfx_cupon_borrar(p_codigo text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  delete from public.cfx_cupones where codigo = upper(trim(p_codigo));
end $$;

-- ---------- Verificación de identidad (RUT, N° de documento, fotos de la cédula y selfie). Las fotos se borran al revisar. ----------
create or replace function public.cfx_rut_ok(r text) returns boolean
language plpgsql immutable as $$
declare s text := upper(regexp_replace(coalesce(r, ''), '[^0-9kK]', '', 'g')); cuerpo text; dv text; suma int := 0; m int := 2; res text;
begin
  if length(s) < 2 then return false; end if;
  cuerpo := left(s, length(s) - 1); dv := right(s, 1);
  if cuerpo !~ '^[0-9]+$' then return false; end if;
  for i in reverse length(cuerpo)..1 loop
    suma := suma + substr(cuerpo, i, 1)::int * m; m := case when m = 7 then 2 else m + 1 end;
  end loop;
  res := case 11 - suma % 11 when 11 then '0' when 10 then 'K' else (11 - suma % 11)::text end;
  return res = dv;
end $$;
create or replace function public.cfx_verif_estado() returns jsonb
language sql stable security definer set search_path = '' as $$
  select (select jsonb_build_object('estado', estado, 'motivo', motivo, 'creado', creado, 'resuelto', resuelto) from public.cfx_verificaciones where cuenta = auth.uid())
$$;
create or replace function public.cfx_verif_enviar(p_rut text, p_documento text, p_frente text, p_reverso text, p_selfie text) returns void
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); r text := upper(regexp_replace(coalesce(p_rut, ''), '[^0-9kK]', '', 'g'));
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  if not public.cfx_rut_ok(r) then raise exception 'RUT no válido'; end if;
  if exists (select 1 from public.cfx_verificaciones where rut = r and cuenta <> (y ->> 'id')::uuid and estado <> 'rechazada') then raise exception 'Ese RUT ya está en otra cuenta'; end if;
  if exists (select 1 from public.cfx_verificaciones where cuenta = (y ->> 'id')::uuid and estado = 'aprobada') then raise exception 'Tu identidad ya está verificada'; end if;
  if coalesce(length(p_frente), 0) < 200 or coalesce(length(p_reverso), 0) < 200 or coalesce(length(p_selfie), 0) < 200 then raise exception 'Faltan fotos'; end if;
  if length(p_frente) > 500000 or length(p_reverso) > 500000 or length(p_selfie) > 500000 then raise exception 'Fotos muy pesadas'; end if;
  insert into public.cfx_verificaciones (cuenta, email, nombre, rut, documento, frente, reverso, selfie, estado, motivo, creado, resuelto)
  values ((y ->> 'id')::uuid, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), r, left(coalesce(p_documento, ''), 20), p_frente, p_reverso, p_selfie, 'pendiente', '', now(), null)
  on conflict (cuenta) do update set rut = excluded.rut, documento = excluded.documento, frente = excluded.frente, reverso = excluded.reverso, selfie = excluded.selfie,
    estado = 'pendiente', motivo = '', creado = now(), resuelto = null;
  perform public.cfx_avisar_admin('🪪 Verificación por revisar', coalesce(nullif(y ->> 'nombre', ''), y ->> 'email'));
end $$;
create or replace function public.cfx_verif_lista(p_estado text default 'pendiente') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(x order by x.creado desc), '[]') from (select cuenta, email, nombre, rut, documento, estado, motivo, creado, resuelto
    from public.cfx_verificaciones where p_estado = 'todos' or estado = p_estado order by creado desc limit 200) x);
end $$;
create or replace function public.cfx_verif_fotos(p_cuenta uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select jsonb_build_object('frente', frente, 'reverso', reverso, 'selfie', selfie) from public.cfx_verificaciones where cuenta = p_cuenta);
end $$;
create or replace function public.cfx_verif_resolver(p_cuenta uuid, p_aprobar boolean, p_motivo text default '') returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  update public.cfx_verificaciones set estado = case when p_aprobar then 'aprobada' else 'rechazada' end, motivo = left(coalesce(p_motivo, ''), 200),
    resuelto = now(), frente = null, reverso = null, selfie = null where cuenta = p_cuenta and estado = 'pendiente';
  if not found then raise exception 'No hay una verificación pendiente'; end if;
  perform public.cfx_marcar_verificado(p_cuenta, p_aprobar);
  perform public.cfx_avisar(p_cuenta, case when p_aprobar then '🪪 Identidad verificada' else '🪪 Verificación rechazada' end,
    case when p_aprobar then 'Ya apareces como persona verificada.' else coalesce(nullif(p_motivo, ''), 'Revisa las fotos') || '. Puedes enviarla de nuevo.' end);
  perform public.cfx_anotar(case when p_aprobar then 'verificación aprobada' else 'verificación rechazada' end, p_cuenta::text);
end $$;

create or replace function public.cfx_cupon_usado() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.estado = 'aprobado' and old.estado = 'pendiente' and new.cupon is not null then update public.cfx_cupones set usos = usos + 1 where codigo = new.cupon; end if;
  return new;
end $$;
drop trigger if exists cfx_cupon_usado on public.cfx_pagos;
create trigger cfx_cupon_usado after update of estado on public.cfx_pagos for each row execute function public.cfx_cupon_usado();

-- ---------- Verificación humana (Cloudflare Turnstile): la site key es pública; la secret key va en Supabase → Authentication → CAPTCHA ----------
-- y, para las compras/reservas sin cuenta, también aquí (cfx_secretos, nunca sale de la base): la base revisa el token con Cloudflare.
insert into public.cfx_config (clave, valor) values ('humano', '{"site_key": ""}') on conflict (clave) do nothing;
create table if not exists public.cfx_secretos (clave text primary key, valor text not null, updated_at timestamptz not null default now());
alter table public.cfx_secretos enable row level security;
revoke all on public.cfx_secretos from anon, authenticated;
create or replace function public.cfx_humano() returns jsonb
language sql stable security definer set search_path = '' as $$
  select valor || jsonb_build_object('invitados', exists (select 1 from public.cfx_secretos where clave = 'turnstile'))
  from public.cfx_config where clave = 'humano' $$;
drop function if exists public.cfx_humano_guardar(text);
create or replace function public.cfx_humano_guardar(p_site_key text, p_secreto text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if coalesce(p_site_key, '') <> '' and p_site_key !~ '^[0-9A-Za-z_-]{10,60}$' then raise exception 'Site key no válida'; end if;
  if coalesce(p_secreto, '') <> '' and p_secreto !~ '^[0-9A-Za-z_-]{10,80}$' then raise exception 'Secret key no válida'; end if;
  update public.cfx_config set valor = jsonb_build_object('site_key', coalesce(p_site_key, '')) where clave = 'humano';
  -- null = dejar la secret key como está; '' = quitarla (o si se apaga la site key).
  if coalesce(p_site_key, '') = '' or p_secreto = '' then delete from public.cfx_secretos where clave = 'turnstile';
  elsif p_secreto is not null then
    insert into public.cfx_secretos (clave, valor) values ('turnstile', p_secreto)
    on conflict (clave) do update set valor = excluded.valor, updated_at = now();
  end if;
  perform public.cfx_anotar('humano', case when coalesce(p_site_key, '') = '' then 'apagado' else 'site key ' || right(p_site_key, 4) ||
    case when exists (select 1 from public.cfx_secretos where clave = 'turnstile') then ' + compras sin cuenta' else '' end end);
end $$;
-- ¿El token de Turnstile es de una persona? Sin secret key no se exige. Si Cloudflare no responde, no frena la venta.
create or replace function public.cfx_humano_ok(p_token text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare k text := public.cfx_secreto((select valor from public.cfx_secretos where clave = 'turnstile')); st int; c text;
begin
  if k is null then return true; end if;
  if coalesce(p_token, '') = '' or length(p_token) > 4000 then return false; end if;
  begin
    perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '5');
    execute 'select status, content from extensions.http(row($1, $2, $3, $4, $5)::extensions.http_request)' into st, c
      using 'POST', 'https://challenges.cloudflare.com/turnstile/v0/siteverify', array[]::extensions.http_header[],
            'application/x-www-form-urlencoded', 'secret=' || k || '&response=' || p_token;
  exception when others then return true;
  end;
  if st is distinct from 200 or c !~ '^\s*\{' then return true; end if;
  return coalesce((c::jsonb ->> 'success')::boolean, false);
end $$;
revoke all on function public.cfx_humano(), public.cfx_humano_guardar(text, text), public.cfx_humano_ok(text) from public, anon, authenticated;
grant execute on function public.cfx_humano() to anon, authenticated;
grant execute on function public.cfx_humano_guardar(text, text) to authenticated;

revoke all on function public.cfx_anotar(text, text), public.cfx_cupon_usado() from public, anon, authenticated;
revoke all on function public.cfx_registro_lista(int), public.cfx_planes(), public.cfx_plan_guardar(text, text, jsonb, jsonb), public.cfx_textos(), public.cfx_texto_guardar(text, text),
  public.cfx_aviso_masivo(text, text, text), public.cfx_keys_crear(int, text, int, text, text), public.cfx_keys_lista(), public.cfx_key_revocar(uuid), public.cfx_key_canjear(text),
  public.cfx_cupon_ver(text), public.cfx_cupones_lista(), public.cfx_cupon_guardar(text, int, int, date, boolean), public.cfx_cupon_borrar(text),
  public.cfx_verif_estado(), public.cfx_verif_enviar(text, text, text, text, text), public.cfx_verif_lista(text), public.cfx_verif_fotos(uuid), public.cfx_verif_resolver(uuid, boolean, text) from public, anon;
grant execute on function public.cfx_registro_lista(int), public.cfx_planes(), public.cfx_plan_guardar(text, text, jsonb, jsonb), public.cfx_textos(), public.cfx_texto_guardar(text, text),
  public.cfx_aviso_masivo(text, text, text), public.cfx_keys_crear(int, text, int, text, text), public.cfx_keys_lista(), public.cfx_key_revocar(uuid), public.cfx_key_canjear(text),
  public.cfx_cupon_ver(text), public.cfx_cupones_lista(), public.cfx_cupon_guardar(text, int, int, date, boolean), public.cfx_cupon_borrar(text),
  public.cfx_verif_estado(), public.cfx_verif_enviar(text, text, text, text, text), public.cfx_verif_lista(text), public.cfx_verif_fotos(uuid), public.cfx_verif_resolver(uuid, boolean, text) to authenticated;
revoke all on function public.cfx_planes_app(), public.cfx_plan_guardar_app(text, text, jsonb, jsonb), public.cfx_textos_app(), public.cfx_texto_guardar_app(text, text),
  public.cfx_destinatarios(text), public.cfx_marcar_verificado(uuid, boolean) from public, anon, authenticated;

-- ---------- Series para el Resumen del Centro de Mando: por mes, cuentas nuevas y pagos/ingresos aprobados (últimos N meses) ----------
create or replace function public.cfx_series(p_meses int default 6) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n int := greatest(1, least(coalesce(p_meses, 6), 24));
begin
  perform public.cfx_es_admin();
  return (select jsonb_agg(jsonb_build_object('mes', to_char(m, 'YYYY-MM'),
      'cuentas', (select count(*) from auth.users u where u.created_at >= m and u.created_at < m + interval '1 month'),
      'pagos', (select count(*) from public.cfx_pagos p where p.estado = 'aprobado' and p.creado >= m and p.creado < m + interval '1 month' and p.creado >= public.cfx_ingresos_desde()),
      'ingresos', (select coalesce(sum(p.monto), 0) from public.cfx_pagos p where p.estado = 'aprobado' and p.creado >= m and p.creado < m + interval '1 month' and p.creado >= public.cfx_ingresos_desde())) order by m)
    from generate_series(date_trunc('month', now()) - make_interval(months => n - 1), date_trunc('month', now()), interval '1 month') m);
end $$;
revoke all on function public.cfx_series(int) from public, anon;
grant execute on function public.cfx_series(int) to authenticated;

-- ---------- G197 · Estado de las tareas automáticas (lo usan cfx_servidor y cfx_actualizar_ahora) ----------
-- Antes se buscaba la última ejecución de cada tarea en TODO cron.job_run_details (nunca se limpiaba: con las tareas de cada
-- minuto pasaba el límite de tiempo → "No respondió · canceling statement due to statement timeout" en el carrusel del CM).
-- Ahora mira solo las últimas 60.000 ejecuciones (índice por runid, ~2 días) y la tarea 'cfx-cron-limpia' borra lo de más de 3 días.
create or replace function public.cfx_tareas_estado(p_filtro text default '') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t jsonb := '[]';
begin
  execute $q$ with m as (select coalesce(max(runid), 0) - 60000 desde from cron.job_run_details),
      r as (select distinct on (d.jobid) d.jobid, d.end_time, d.status, d.return_message from cron.job_run_details d, m
            where d.runid > m.desde order by d.jobid, d.runid desc)
    select coalesce(jsonb_agg(jsonb_build_object('nombre', j.jobname, 'activa', j.active, 'cada', j.schedule,
        'ultima', r.end_time, 'ok', r.status = 'succeeded', 'error', left(r.return_message, 160)) order by j.jobname), '[]')
    from cron.job j left join r on r.jobid = j.jobid where coalesce($1, '') = '' or j.jobname ~ $1 $q$ into t using p_filtro;
  return t;
exception when others then return '[]';
end $$;
revoke all on function public.cfx_tareas_estado(text) from public, anon, authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-cron-limpia';
  perform cron.schedule('cfx-cron-limpia', '47 6 * * *', $c$delete from cron.job_run_details where end_time < now() - interval '3 days'$c$);
exception when others then
  raise notice 'Limpieza del historial de tareas no programada (%).', sqlerrm;
end $$;

-- ---------- Servidor (igual en las 7 apps): uso de la base, cuentas, tablas más pesadas y tareas automáticas ----------
-- El Centro de Mando lo muestra en el carrusel de servidores. "tareas" sirve para ver si el envío de push está corriendo.
create or replace function public.cfx_servidor() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t jsonb := '[]'; tb jsonb;
begin
  perform public.cfx_es_admin();
  select coalesce(jsonb_agg(x), '[]') into tb from (
    select jsonb_build_object('tabla', c.relname, 'bytes', pg_total_relation_size(c.oid), 'filas', greatest(c.reltuples, 0)::bigint) x
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' order by pg_total_relation_size(c.oid) desc limit 6) q;
  t := public.cfx_tareas_estado('');
  return jsonb_build_object('db_bytes', pg_database_size(current_database()), 'limite_bytes', 500 * 1024 * 1024,
    'cuentas', (select count(*) from auth.users), 'tablas', tb, 'tareas', t, 'hora', now());
end $$;
revoke all on function public.cfx_servidor() from public, anon;
grant execute on function public.cfx_servidor() to authenticated;

-- ---------- Actualizar la base ahora (núcleo 2.31, igual en las 7 apps) ----------
-- El Centro de Mando lo usa cuando una base quedó atrás ("se está actualizando sola" que no avanza).
-- Programa una tarea de un solo uso (en máx. 1 minuto, sin el límite de tiempo de la app) que corre auto_actualizar() y anota
-- su resultado en cfx_registro ('auto'): así se ve la causa real si falla (la tarea de cada 10 min siempre figura "ok").
drop function if exists public.cfx_actualizar_ahora();
create or replace function public.cfx_actualizar_ahora(p_programar boolean default true) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare prog text := 'ok'; t jsonb := '[]'; ult jsonb;
begin
  perform public.cfx_es_admin();
  if p_programar then begin
    execute $q$ select cron.schedule('cfx-ahora', '* * * * *', $c$do $d$ declare r text; begin r := public.auto_actualizar(); perform public.cfx_anotar('auto', r); end $d$; select cron.unschedule('cfx-ahora')$c$) $q$;
  exception when others then prog := sqlerrm;
  end; else prog := ''; end if;
  t := public.cfx_tareas_estado('auto|ahora');
  select coalesce(jsonb_agg(jsonb_build_object('detalle', detalle, 'creado', creado) order by id desc), '[]') into ult
    from (select * from public.cfx_registro where accion = 'auto' order by id desc limit 3) q;
  if p_programar then perform public.cfx_anotar('version', 'Actualizar base ahora: ' || left(prog, 200)); end if;
  return jsonb_build_object('programada', prog, 'tareas', t, 'ultimos', ult, 'hora', now());
end $$;
revoke all on function public.cfx_actualizar_ahora(boolean) from public, anon;
grant execute on function public.cfx_actualizar_ahora(boolean) to authenticated;

-- ---------- G20 · 🏪 Negocios desde el Centro de Mando (Control → app → Negocios) ----------
-- Lista de cuentas de la app, Premium 1 mes / 3 meses / 1 año o quitarlo, e ingresar una key a nombre de esa cuenta.
-- Ganchos de cada app (opcionales: sin ellos se avisa que llega en su turno):
--   cfx_cuentas_app(p_rol text, p_q text) → jsonb [{ id, email, nombre, rol, premium_hasta, creado }] · cfx_quitar_premium(p_cuenta uuid)
create or replace function public.cfx_negocios(p_q text default '', p_rol text default 'negocio') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  perform public.cfx_es_admin();
  if to_regprocedure('public.cfx_cuentas_app(text,text)') is null then return jsonb_build_object('error', 'Esta app aún no tiene la lista de negocios: llega cuando le toque su turno.'); end if;
  execute 'select public.cfx_cuentas_app($1, $2)' into r using case when p_rol = 'cliente' then 'cliente' else 'negocio' end, left(coalesce(p_q, ''), 80);
  return coalesce(r, '[]'::jsonb);
end $$;
create or replace function public.cfx_premium_cuenta(p_cuenta uuid, p_rol text, p_dias int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare h timestamptz;
begin
  perform public.cfx_es_admin();
  if p_cuenta is null or coalesce(p_rol, '') not in ('negocio', 'cliente') or p_dias is null or p_dias > 3660 then return jsonb_build_object('error', 'Datos no válidos'); end if;
  if p_dias > 0 then
    h := public.cfx_dar_premium(p_cuenta, p_rol, p_dias);
    if h is null then return jsonb_build_object('error', 'No se encontró la cuenta'); end if;
    perform public.cfx_avisar(p_cuenta, '⭐ Premium activado', 'Tienes Premium hasta el ' || to_char(h at time zone 'America/Santiago', 'DD-MM-YYYY') || '.');
    perform public.cfx_anotar('premium', p_dias || ' días a ' || p_cuenta);
    return jsonb_build_object('hasta', h);
  end if;
  if to_regprocedure('public.cfx_quitar_premium(uuid)') is null then return jsonb_build_object('error', 'Esta app aún no permite quitar Premium desde aquí.'); end if;
  execute 'select public.cfx_quitar_premium($1)' using p_cuenta;
  perform public.cfx_anotar('premium quitado', p_cuenta::text);
  return jsonb_build_object('hasta', null);
end $$;
create or replace function public.cfx_key_aplicar(p_cuenta uuid, p_rol text, p_email text, p_codigo text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.cfx_keys; r jsonb; c text := upper(trim(coalesce(p_codigo, '')));
begin
  perform public.cfx_es_admin();
  if p_cuenta is null or coalesce(p_rol, '') not in ('negocio', 'cliente') then return jsonb_build_object('error', 'Datos no válidos'); end if;
  select * into k from public.cfx_keys where hash = encode(sha256(convert_to(c, 'UTF8')), 'hex') for update;
  if k.id is null or k.revocada or k.usada_por is not null then return jsonb_build_object('error', 'Key no válida o ya usada'); end if;
  if k.rol <> p_rol then return jsonb_build_object('error', 'Esta key es para cuentas de ' || k.rol); end if;
  r := public.cfx_key_dar(k, p_cuenta, p_email);
  if r ? 'error' then return r; end if;
  perform public.cfx_avisar(p_cuenta, '🔑 ' || (r ->> 'nombre') || ' activado', 'Tienes ' || (r ->> 'nombre') || ' por ' || k.dias || ' días.');
  perform public.cfx_anotar('key aplicada', '…' || k.ultimos || ' (' || (r ->> 'nombre') || ') a ' || coalesce(p_email, p_cuenta::text));
  return r;
end $$;
revoke all on function public.cfx_negocios(text, text), public.cfx_premium_cuenta(uuid, text, int), public.cfx_key_aplicar(uuid, text, text, text) from public, anon;
grant execute on function public.cfx_negocios(text, text), public.cfx_premium_cuenta(uuid, text, int), public.cfx_key_aplicar(uuid, text, text, text) to authenticated;

-- ---------- G38 · 💰 Dinero (CM → Resumen): ingresos del mes por Premium/módulo, pruebas por vencer y morosos con su WhatsApp ----------
-- Moroso = su último pago aprobado (Premium o módulo) dejó de cubrir en los últimos 60 días, no tiene otro pago en revisión,
-- no está exento y hoy no tiene Premium activo. Solo lee: no cambia nada.
create or replace function public.cfx_tel_de(p_cuenta uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare t text; x record;
begin
  for x in select c.table_name, c.column_name from information_schema.columns c
    where c.table_schema = 'public' and c.table_name in ('perfiles', 'profiles') and c.column_name in ('telefono', 'whatsapp', 'phone') order by c.table_name, c.column_name loop
    begin
      execute format('select nullif(trim(%I::text), %L) from public.%I where id = $1', x.column_name, '', x.table_name) into t using p_cuenta;
    exception when others then t := null; end;
    if t is not null then return left(t, 30); end if;
  end loop;
  select coalesce(nullif(u.phone, ''), u.raw_user_meta_data ->> 'telefono', u.raw_user_meta_data ->> 'whatsapp') into t from auth.users u where u.id = p_cuenta;
  return left(nullif(trim(t), ''), 30);
end $$;
create or replace function public.cfx_dinero() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare z text := 'America/Santiago'; m0 timestamptz := date_trunc('month', now() at time zone z) at time zone z;
        m1 timestamptz := date_trunc('month', (now() at time zone z) - interval '1 month') at time zone z;
        d timestamptz := public.cfx_ingresos_desde(); cu jsonb := '[]'; activos uuid[] := '{}'; ve jsonb; mo jsonb;
begin
  perform public.cfx_es_admin();
  if to_regprocedure('public.cfx_cuentas_app(text,text)') is not null then
    begin
      execute 'select coalesce(public.cfx_cuentas_app(''negocio'', ''''), ''[]''::jsonb) || coalesce(public.cfx_cuentas_app(''cliente'', ''''), ''[]''::jsonb)' into cu;
    exception when others then cu := '[]'; end;
  end if;
  select coalesce(array_agg((e ->> 'id')::uuid), '{}') into activos from jsonb_array_elements(cu) e
    where e ->> 'premium_hasta' is not null and (e ->> 'premium_hasta')::timestamptz > now();
  -- Por vencer en 7 días (sin "para siempre"): prueba = nunca ha pagado; renovación = ya pagó antes.
  select coalesce(jsonb_agg(jsonb_build_object('id', e ->> 'id', 'nombre', coalesce(nullif(e ->> 'nombre', ''), e ->> 'email'), 'email', e ->> 'email', 'rol', e ->> 'rol',
      'hasta', e ->> 'premium_hasta', 'tel', public.cfx_tel_de((e ->> 'id')::uuid),
      'pago', exists (select 1 from public.cfx_pagos p where p.cuenta = (e ->> 'id')::uuid and p.estado = 'aprobado')) order by (e ->> 'premium_hasta')::timestamptz), '[]')
    into ve from (select e from jsonb_array_elements(cu) e where e ->> 'premium_hasta' is not null and e ->> 'premium_hasta' <> 'infinity'
      and (e ->> 'premium_hasta')::timestamptz between now() and now() + interval '7 days' and coalesce((e ->> 'suspendido')::boolean, false) = false limit 100) q;
  select coalesce(jsonb_agg(jsonb_build_object('id', u.cuenta, 'nombre', coalesce(nullif(u.nombre, ''), u.email), 'email', u.email, 'rol', u.rol, 'producto', u.prod,
      'vencio', u.fin, 'monto', u.monto, 'periodo', u.periodo, 'tel', public.cfx_tel_de(u.cuenta)) order by u.fin desc), '[]') into mo
  from (select distinct on (p.cuenta, coalesce(p.producto, '')) p.cuenta, p.nombre, p.email, p.rol, p.producto as prod, p.monto, p.periodo,
          coalesce(p.resuelto, p.creado) + make_interval(days => coalesce(p.dias, 0)) as fin
        from public.cfx_pagos p where p.estado = 'aprobado' and coalesce(p.dias, 0) > 0 and not coalesce(p.regalo, false) and p.key_regalo is null
        order by p.cuenta, coalesce(p.producto, ''), coalesce(p.resuelto, p.creado) + make_interval(days => coalesce(p.dias, 0)) desc) u
  where u.fin between now() - interval '60 days' and now()
    and not (u.prod is null and u.cuenta = any (activos))
    and not exists (select 1 from public.cfx_pagos g where g.cuenta = u.cuenta and g.estado = 'pendiente')
    and not exists (select 1 from public.cfx_exentos x where x.cuenta = u.cuenta);
  return jsonb_build_object('desde', nullif(d, '-infinity'::timestamptz),
    'mes', (select jsonb_build_object('monto', coalesce(sum(monto), 0), 'n', count(*)) from public.cfx_pagos where estado = 'aprobado' and creado >= greatest(m0, d)),
    'anterior', (select jsonb_build_object('monto', coalesce(sum(monto), 0), 'n', count(*)) from public.cfx_pagos where estado = 'aprobado' and creado >= greatest(m1, d) and creado < m0),
    'por', (select coalesce(jsonb_agg(jsonb_build_object('producto', k, 'monto', s, 'n', n) order by s desc), '[]') from (
      select coalesce(producto, 'premium') k, sum(monto) s, count(*) n from public.cfx_pagos where estado = 'aprobado' and creado >= greatest(m0, d) group by 1) q),
    'medios', (select coalesce(jsonb_object_agg(medio, s), '{}') from (select medio, sum(monto) s from public.cfx_pagos where estado = 'aprobado' and creado >= greatest(m0, d) group by 1) q),
    'pendientes', (select count(*) from public.cfx_pagos where estado = 'pendiente' and medio not in ('mp', 'flow')),
    'premium', coalesce(cardinality(activos), 0), 'vencen', ve, 'morosos', mo);
end $$;
revoke all on function public.cfx_tel_de(uuid) from public, anon, authenticated;
revoke all on function public.cfx_dinero() from public, anon;
grant execute on function public.cfx_dinero() to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · Ayuda (igual en las 6 apps; lo reparte nucleo/sincronizar.py).
--   1) Puente al Centro de Mando: los avisos importantes (pagos por revisar, mensajes de soporte) le llegan al tiro
--      al Centro de Mando. El Centro de Mando vincula cada app solo (cfx_cm_vincular) al abrir Pagos o Mensajes.
--   2) Chat de soporte: cada persona escribe desde su app y tú respondes desde el Centro de Mando → Mensajes.
--   3) Guía para partir: lo que le falta configurar a cada negocio (cfx_guia_app() de cada app). No se marca
--      como listo hasta que de verdad lo hace, y se le recuerda cada vez que entra.
--   Cada app define antes: cfx_guia_app() → [{ k, t, d, ok, ir }].
-- ---------------------------------------------------------------------

-- ---------- 1) Puente al Centro de Mando ----------
create or replace function public.cfx_cm_vincular(p_url text, p_key text, p_secreto text, p_app text) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if coalesce(p_url, '') !~ '^https://[a-z0-9.-]+$' or length(coalesce(p_key, '')) < 20 or length(coalesce(p_secreto, '')) < 24 or coalesce(p_app, '') !~ '^[a-z]{2,20}$' then
    raise exception 'Datos de vínculo no válidos';
  end if;
  insert into public.cfx_config (clave, valor) values ('cm', jsonb_build_object('url', p_url, 'key', p_key, 'secreto', p_secreto, 'app', p_app, 'desde', now()))
  on conflict (clave) do update set valor = excluded.valor;
  return jsonb_build_object('vinculado', true, 'app', p_app);
end $$;

create or replace function public.cfx_cm_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := (select valor from public.cfx_config where clave = 'cm');
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('vinculado', coalesce(v ->> 'secreto', '') <> '', 'app', v ->> 'app', 'url', v ->> 'url', 'desde', v -> 'desde');
end $$;

-- Avisa al Centro de Mando (si la app está vinculada); si no, al administrador de esta app. Nunca hace fallar lo que la llama.
create or replace function public.cfx_al_cm(p_titulo text, p_cuerpo text, p_tipo text default 'aviso') returns void
language plpgsql security definer set search_path = '' as $$
declare v jsonb := (select valor from public.cfx_config where clave = 'cm');
begin
  if coalesce(v ->> 'secreto', '') = '' then
    perform public.cfx_avisar_admin(p_titulo, p_cuerpo);
    return;
  end if;
  begin
    perform net.http_post(
      url := (v ->> 'url') || '/rest/v1/rpc/cfx_aviso_externo',
      body := jsonb_build_object('p_app', v ->> 'app', 'p_secreto', v ->> 'secreto', 'p_titulo', left(p_titulo, 90), 'p_cuerpo', left(coalesce(p_cuerpo, ''), 240), 'p_tipo', p_tipo),
      headers := jsonb_build_object('apikey', v ->> 'key', 'Authorization', 'Bearer ' || (v ->> 'key'), 'Content-Type', 'application/json'));
  exception when others then
    begin perform public.cfx_avisar_admin(p_titulo, p_cuerpo); exception when others then null; end;
  end;
end $$;

-- ---------- 2) Chat de soporte ----------
create table if not exists public.cfx_chat (
  id      bigserial primary key,
  cuenta  uuid not null,
  email   text not null default '',
  nombre  text not null default '',
  rol     text not null default '',
  de      text not null check (de in ('persona', 'soporte')),
  texto   text not null check (length(texto) between 1 and 1000),
  leido   boolean not null default false,
  creado  timestamptz not null default now()
);
create index if not exists cfx_chat_cuenta_idx on public.cfx_chat (cuenta, id);
create index if not exists cfx_chat_sin_leer_idx on public.cfx_chat (de, leido) where not leido;
alter table public.cfx_chat enable row level security;
revoke all on public.cfx_chat from anon, authenticated;

create or replace function public.cfx_chat_mio() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); u uuid := (y ->> 'id')::uuid;
begin
  if u is null then raise exception 'Inicia sesión'; end if;
  update public.cfx_chat set leido = true where cuenta = u and de = 'soporte' and not leido;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'de', de, 'texto', texto, 'creado', creado) order by id), '[]')
          from (select * from public.cfx_chat where cuenta = u order by id desc limit 100) x);
end $$;

create or replace function public.cfx_chat_sin_leer() returns int
language sql stable security definer set search_path = '' as $$
  select count(*)::int from public.cfx_chat where cuenta = auth.uid() and de = 'soporte' and not leido
$$;

create or replace function public.cfx_chat_enviar(p_texto text) returns bigint
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); u uuid := (y ->> 'id')::uuid; t text := trim(coalesce(p_texto, '')); i bigint;
begin
  if u is null then raise exception 'Inicia sesión'; end if;
  if t = '' then raise exception 'Escribe tu mensaje'; end if;
  if length(t) > 1000 then raise exception 'Máximo 1000 letras'; end if;
  if (select count(*) from public.cfx_chat where cuenta = u and de = 'persona' and creado > now() - interval '1 hour') >= 20 then
    raise exception 'Muchos mensajes seguidos. Espera un poco y te respondemos.';
  end if;
  insert into public.cfx_chat (cuenta, email, nombre, rol, de, texto)
  values (u, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), coalesce(y ->> 'rol', ''), 'persona', t) returning id into i;
  delete from public.cfx_chat where cuenta = u and creado < now() - interval '365 days';
  perform public.cfx_al_cm('💬 ' || coalesce(nullif(y ->> 'nombre', ''), y ->> 'email', 'Mensaje'), left(t, 200), 'chat');
  return i;
end $$;

-- Administrador: bandeja (una fila por persona), conversación y respuesta.
create or replace function public.cfx_chat_bandeja() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(x order by x.ultimo desc), '[]') from (
    select c.cuenta, max(c.email) as email, max(c.nombre) as nombre, max(c.rol) as rol, max(c.creado) as ultimo,
      (array_agg(c.texto order by c.id desc))[1] as texto, (array_agg(c.de order by c.id desc))[1] as de,
      count(*) filter (where c.de = 'persona' and not c.leido) as sin_leer
    from public.cfx_chat c group by c.cuenta order by max(c.creado) desc limit 200) x);
end $$;

create or replace function public.cfx_chat_hilo(p_cuenta uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  update public.cfx_chat set leido = true where cuenta = p_cuenta and de = 'persona' and not leido;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'de', de, 'texto', texto, 'creado', creado) order by id), '[]')
          from (select * from public.cfx_chat where cuenta = p_cuenta order by id desc limit 200) x);
end $$;

create or replace function public.cfx_chat_responder(p_cuenta uuid, p_texto text) returns bigint
language plpgsql security definer set search_path = '' as $$
declare t text := trim(coalesce(p_texto, '')); i bigint; o public.cfx_chat;
begin
  perform public.cfx_es_admin();
  if t = '' or length(t) > 1000 then raise exception 'Escribe la respuesta (máx. 1000 letras)'; end if;
  select * into o from public.cfx_chat where cuenta = p_cuenta order by id desc limit 1;
  if o.id is null then raise exception 'Conversación no encontrada'; end if;
  insert into public.cfx_chat (cuenta, email, nombre, rol, de, texto, leido) values (p_cuenta, o.email, o.nombre, o.rol, 'soporte', t, false) returning id into i;
  update public.cfx_chat set leido = true where cuenta = p_cuenta and de = 'persona' and not leido;
  perform public.cfx_avisar(p_cuenta, '💬 Soporte te respondió', left(t, 200));
  return i;
end $$;

-- El administrador escribe primero a una cuenta (consejos o recomendaciones): queda en su chat de soporte (🛟) y en CM → Mensajes.
create or replace function public.cfx_chat_iniciar(p_cuenta uuid, p_texto text, p_email text default '', p_nombre text default '', p_rol text default 'negocio') returns bigint
language plpgsql security definer set search_path = '' as $$
declare t text := trim(coalesce(p_texto, '')); i bigint; o public.cfx_chat;
begin
  perform public.cfx_es_admin();
  if t = '' or length(t) > 1000 then raise exception 'Escribe el mensaje (máx. 1000 letras)'; end if;
  select * into o from public.cfx_chat where cuenta = p_cuenta order by id desc limit 1;
  insert into public.cfx_chat (cuenta, email, nombre, rol, de, texto, leido)
  values (p_cuenta, coalesce(o.email, left(coalesce(p_email, ''), 200)), coalesce(o.nombre, left(coalesce(p_nombre, ''), 120)), coalesce(o.rol, left(coalesce(p_rol, 'negocio'), 20)), 'soporte', t, false)
  returning id into i;
  perform public.cfx_avisar(p_cuenta, '💬 Soporte te escribió', left(t, 200));
  return i;
end $$;
revoke all on function public.cfx_chat_iniciar(uuid, text, text, text, text) from public, anon;
grant execute on function public.cfx_chat_iniciar(uuid, text, text, text, text) to authenticated;

-- ---------- 3) Guía para partir ----------
-- Pendientes de configuración del negocio (los arma cada app) + verificar identidad. Solo para negocios.
create or replace function public.cfx_guia() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); l jsonb;
begin
  if y is null or (y ->> 'id') is null then raise exception 'Inicia sesión'; end if;
  if y ->> 'rol' <> 'negocio' then return jsonb_build_object('items', '[]'::jsonb, 'sin_leer', public.cfx_chat_sin_leer()); end if;
  l := coalesce(public.cfx_guia_app(), '[]'::jsonb);
  -- Sin guía propia (Centro de Mando): nada que mostrar.
  if jsonb_array_length(l) > 0 and not exists (select 1 from jsonb_array_elements(l) e where e ->> 'k' = 'verificar') then l := l || jsonb_build_array(jsonb_build_object('k', 'verificar', 't', 'Verifica tu identidad',
    'd', 'Tus clientes confían más en un negocio verificado. Toma 2 minutos.',
    'ok', exists (select 1 from public.cfx_verificaciones v where v.cuenta = (y ->> 'id')::uuid and v.estado = 'aprobada'), 'ir', 'verificar')); end if;
  return jsonb_build_object('items', l, 'sin_leer', public.cfx_chat_sin_leer());
end $$;

revoke all on function public.cfx_al_cm(text, text, text) from public, anon, authenticated;
revoke all on function public.cfx_cm_vincular(text, text, text, text), public.cfx_cm_estado(), public.cfx_chat_mio(), public.cfx_chat_sin_leer(), public.cfx_chat_enviar(text),
  public.cfx_chat_bandeja(), public.cfx_chat_hilo(uuid), public.cfx_chat_responder(uuid, text), public.cfx_guia() from public, anon;
grant execute on function public.cfx_cm_vincular(text, text, text, text), public.cfx_cm_estado(), public.cfx_chat_mio(), public.cfx_chat_sin_leer(), public.cfx_chat_enviar(text),
  public.cfx_chat_bandeja(), public.cfx_chat_hilo(uuid), public.cfx_chat_responder(uuid, text), public.cfx_guia() to authenticated;
revoke all on function public.cfx_guia_app() from public, anon, authenticated;

-- ---------- 4) G55 🐞🎁 Reporte de fallas con premio ----------
-- Cualquiera con cuenta (Más → Cuenta y ayuda → 🐞 Reportar una falla) cuenta qué pasó, con foto opcional; la app adjunta sola
-- versión, pantalla, celular y sus últimos errores. Le llega al Centro de Mando (aviso + push) y se ve en CM → Mensajes → 🐞 Fallas.
-- "🎁 Es real" suma 15 días de Premium al negocio (clientes y equipo: solo las gracias, no pagan), una vez por reporte.
create table if not exists public.cfx_fallas (
  id        bigserial primary key,
  cuenta    uuid not null,
  email     text not null default '',
  nombre    text not null default '',
  rol       text not null default '',
  texto     text not null check (length(texto) between 5 and 1500),
  foto      text check (foto is null or (foto ~ '^data:image/(webp|jpeg|png);base64,' and length(foto) <= 400000)),
  datos     jsonb not null default '{}',
  estado    text not null default 'nuevo' check (estado in ('nuevo', 'revisando', 'listo', 'real', 'no')),
  respuesta text not null default '',
  dias      int not null default 0,
  creado    timestamptz not null default now(),
  resuelto  timestamptz
);
-- G155 🔧 'listo' = Claude lo arregló (nota en 'arreglo'); queda abierta hasta que Josué la marca ✅ Revisada en el CM. Nunca se cierra sola.
alter table public.cfx_fallas add column if not exists arreglo text not null default '';
alter table public.cfx_fallas add column if not exists listo timestamptz;
alter table public.cfx_fallas drop constraint if exists cfx_fallas_estado_check;
alter table public.cfx_fallas add constraint cfx_fallas_estado_check check (estado in ('nuevo', 'revisando', 'listo', 'real', 'no'));
create index if not exists cfx_fallas_cuenta_idx on public.cfx_fallas (cuenta, creado);
create index if not exists cfx_fallas_estado_idx on public.cfx_fallas (estado, id);
alter table public.cfx_fallas enable row level security;
revoke all on public.cfx_fallas from anon, authenticated;

create or replace function public.cfx_falla_enviar(p_texto text, p_foto text default null, p_datos jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); u uuid := (y ->> 'id')::uuid; t text := trim(coalesce(p_texto, '')); f text := nullif(trim(coalesce(p_foto, '')), ''); d jsonb := coalesce(p_datos, '{}'); i bigint;
begin
  if u is null then raise exception 'Inicia sesión'; end if;
  if length(t) < 5 then raise exception 'Cuéntanos qué pasó (mínimo 5 letras)'; end if;
  if length(t) > 1500 then raise exception 'Máximo 1500 letras'; end if;
  if f is not null and (f !~ '^data:image/(webp|jpeg|png);base64,' or length(f) > 400000) then raise exception 'La foto no sirve: usa una captura o foto JPG/PNG'; end if;
  if jsonb_typeof(d) <> 'object' or length(d::text) > 8000 then d := '{}'; end if;
  -- G138 (Josué): reportar sin tope chico (antes 3 al día). Solo 1 minuto entre reportes y 30 al día por cuenta, contra el abuso.
  if exists (select 1 from public.cfx_fallas where cuenta = u and creado > now() - interval '1 minute') then raise exception 'Espera 1 minuto antes de enviar otro reporte'; end if;
  if (select count(*) from public.cfx_fallas where cuenta = u and creado > now() - interval '1 day') >= 30 then raise exception 'Ya enviaste 30 reportes hoy. Mañana puedes enviar más 🙏'; end if;
  if (select count(*) from public.cfx_fallas where estado in ('nuevo', 'revisando')) >= 500 then raise exception 'Recibimos muchos reportes. Prueba de nuevo mañana 🙏'; end if;
  delete from public.cfx_fallas where estado in ('real', 'no') and resuelto < now() - interval '180 days';
  insert into public.cfx_fallas (cuenta, email, nombre, rol, texto, foto, datos)
  values (u, coalesce(y ->> 'email', ''), left(coalesce(y ->> 'nombre', ''), 80), coalesce(y ->> 'rol', ''), t, f, d) returning id into i;
  perform public.cfx_al_cm('🐞 Falla: ' || coalesce(nullif(y ->> 'nombre', ''), y ->> 'email', 'reporte'), left(t, 200), 'falla');
  return jsonb_build_object('id', i);
end $$;

-- Mis últimos reportes (para que la persona vea en qué van).
-- premio: si a esta cuenta le tocan los 15 días (solo negocios: clientes y equipo no pagan).
create or replace function public.cfx_fallas_mias() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('premio', coalesce(public.cfx_yo() ->> 'rol', '') = 'negocio', 'lista',
    (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'texto', left(texto, 80), 'estado', estado, 'dias', dias, 'creado', creado) order by id desc), '[]')
     from (select * from public.cfx_fallas where cuenta = auth.uid() order by id desc limit 5) x))
$$;

-- Administrador: lista (sin la foto), detalle (con la foto; lo marca "revisando") y respuesta.
create or replace function public.cfx_fallas_lista(p_estado text default 'abiertos') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'cuenta', f.cuenta, 'email', f.email, 'nombre', f.nombre, 'rol', f.rol, 'texto', f.texto,
      'con_foto', f.foto is not null, 'datos', f.datos, 'estado', f.estado, 'respuesta', f.respuesta, 'dias', f.dias, 'creado', f.creado, 'resuelto', f.resuelto,
      'arreglo', f.arreglo, 'listo', f.listo,
      'premiados', (select count(*) from public.cfx_fallas g where g.cuenta = f.cuenta and g.estado = 'real')) order by f.id desc), '[]')
    from (select * from public.cfx_fallas where case coalesce(p_estado, 'abiertos') when 'abiertos' then estado in ('nuevo', 'revisando', 'listo') when 'todos' then true else estado = p_estado end
          order by id desc limit 200) f);
end $$;

create or replace function public.cfx_falla_ver(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f public.cfx_fallas;
begin
  perform public.cfx_es_admin();
  update public.cfx_fallas set estado = 'revisando' where id = p_id and estado = 'nuevo';
  select * into f from public.cfx_fallas where id = p_id;
  if f.id is null then raise exception 'Reporte no encontrado'; end if;
  return jsonb_build_object('id', f.id, 'estado', f.estado, 'foto', f.foto);
end $$;

create or replace function public.cfx_falla_resolver(p_id bigint, p_real boolean, p_mensaje text default '', p_dias int default 15) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f public.cfx_fallas; m text := left(trim(coalesce(p_mensaje, '')), 500); n int := 0; h timestamptz;
begin
  perform public.cfx_es_admin();
  select * into f from public.cfx_fallas where id = p_id for update;
  if f.id is null then raise exception 'Reporte no encontrado'; end if;
  if f.estado in ('real', 'no') then raise exception 'Este reporte ya se respondió'; end if;
  if p_real then
    if f.rol = 'negocio' then
      n := coalesce(p_dias, 15);
      if n not between 1 and 60 then raise exception 'De 1 a 60 días'; end if;
      h := public.cfx_dar_premium(f.cuenta, f.rol, n);
      if h is null then raise exception 'No se encontró la cuenta (¿la borró?)'; end if;
      perform public.cfx_avisar(f.cuenta, '🎁 Gracias: tu reporte era real', 'Sumamos ' || n || ' días de Premium (hasta el ' || to_char(h at time zone 'America/Santiago', 'DD-MM-YYYY') || '). ' ||
        coalesce(nullif(m, ''), '¡Gracias por ayudarnos a mejorar!'));
    else
      perform public.cfx_avisar(f.cuenta, '🙌 Gracias: tu reporte era real', coalesce(nullif(m, ''), 'Ya lo estamos arreglando. ¡Gracias por ayudarnos a mejorar!'));
    end if;
  else
    perform public.cfx_avisar(f.cuenta, '🐞 Revisamos tu reporte', coalesce(nullif(m, ''),
      'Gracias por avisarnos. Lo revisamos y en ese punto la app funciona bien. Si vuelve a pasar, escríbenos al 💬 Chat con soporte.'));
  end if;
  update public.cfx_fallas set estado = case when p_real then 'real' else 'no' end, respuesta = m, dias = n, resuelto = now() where id = f.id;
  perform public.cfx_anotar('falla', case when p_real then 'real' || case when n > 0 then ' (+' || n || ' días Premium)' else '' end else 'no es falla' end || ' · #' || f.id || ' ' || f.email);
  return jsonb_build_object('estado', case when p_real then 'real' else 'no' end, 'dias', n, 'hasta', h);
end $$;
-- ---------- G155 🔧 Túnel de fallas para Claude ----------
-- Josué crea la llave en CM → Mensajes → 🐞 Fallas → 🔧 Túnel para Claude (el CM la fija en las 6 bases). La base guarda SOLO su huella sha256.
-- Con la llave (cabecera x-tunel-key) se puede: ver las fallas abiertas (sin correo, nombre ni cuenta) y marcarlas 🔧 Lista para revisar.
-- NO se puede responder, premiar, borrar ni cerrar: eso lo hace solo Josué (✅ Revisada / ❌ No es falla / ↩️ Sigue fallando).
create table if not exists public.cfx_tunel (
  id     int primary key default 1 check (id = 1),
  hash   text not null check (hash ~ '^[0-9a-f]{64}$'),
  creado timestamptz not null default now(),
  usado  timestamptz
);
alter table public.cfx_tunel enable row level security;
revoke all on public.cfx_tunel from anon, authenticated;

create or replace function public.cfx_tunel_ok() returns boolean
language plpgsql security definer set search_path = '' as $$
declare k text; h text;
begin
  begin k := (nullif(current_setting('request.headers', true), '')::jsonb) ->> 'x-tunel-key'; exception when others then k := null; end;
  if k is null or length(k) < 32 or length(k) > 200 then return false; end if;
  select t.hash into h from public.cfx_tunel t where t.id = 1;
  if h is null or encode(pg_catalog.sha256(convert_to(k, 'UTF8')), 'hex') <> h then return false; end if;
  update public.cfx_tunel set usado = now() where id = 1 and (usado is null or usado < now() - interval '1 minute');
  return true;
end $$;

-- Admin: crear/cambiar (p_hash = sha256 en hex de la llave) o cerrar (null) el túnel; y ver su estado.
create or replace function public.cfx_tunel_fijar(p_hash text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare h text := lower(trim(coalesce(p_hash, '')));
begin
  perform public.cfx_es_admin();
  if h = '' then
    delete from public.cfx_tunel where id = 1;
    perform public.cfx_anotar('tunel', '🔧 túnel de fallas cerrado');
    return jsonb_build_object('activo', false);
  end if;
  if h !~ '^[0-9a-f]{64}$' then raise exception 'Llave inválida'; end if;
  insert into public.cfx_tunel (id, hash) values (1, h) on conflict (id) do update set hash = excluded.hash, creado = now(), usado = null;
  perform public.cfx_anotar('tunel', '🔧 llave nueva del túnel de fallas');
  return jsonb_build_object('activo', true);
end $$;

create or replace function public.cfx_tunel_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t public.cfx_tunel;
begin
  perform public.cfx_es_admin();
  select * into t from public.cfx_tunel where id = 1;
  return jsonb_build_object('activo', t.id is not null, 'creado', t.creado, 'usado', t.usado);
end $$;

-- Claude (con la llave): fallas abiertas (o todas), sin datos de la persona.
create or replace function public.cfx_tunel_fallas(p_todas boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not public.cfx_tunel_ok() then raise exception 'Sin permiso'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'rol', f.rol, 'texto', f.texto, 'con_foto', f.foto is not null, 'datos', f.datos,
      'estado', f.estado, 'arreglo', f.arreglo, 'respuesta', f.respuesta, 'creado', f.creado, 'listo', f.listo, 'resuelto', f.resuelto) order by f.id), '[]')
    from (select * from public.cfx_fallas where coalesce(p_todas, false) or estado in ('nuevo', 'revisando', 'listo') order by id desc limit 200) f);
end $$;

create or replace function public.cfx_tunel_foto(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f text;
begin
  if not public.cfx_tunel_ok() then raise exception 'Sin permiso'; end if;
  select foto into f from public.cfx_fallas where id = p_id;
  return jsonb_build_object('id', p_id, 'foto', f);
end $$;

-- Claude marca 🔧 Lista para revisar (con nota de qué arregló y en qué versión). Josué la revisa y la cierra en el CM.
create or replace function public.cfx_tunel_listo(p_id bigint, p_nota text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n text := left(trim(coalesce(p_nota, '')), 500); f public.cfx_fallas;
begin
  if not public.cfx_tunel_ok() then raise exception 'Sin permiso'; end if;
  if length(n) < 3 then raise exception 'Escribe qué se arregló'; end if;
  update public.cfx_fallas set estado = 'listo', listo = now(),
    arreglo = left(case when arreglo = '' then '' else arreglo || E'\n' end || '🔧 ' || to_char(now() at time zone 'America/Santiago', 'DD-MM HH24:MI') || ' · ' || n, 2000)
    where id = p_id and estado in ('nuevo', 'revisando') returning * into f;
  if f.id is null then raise exception 'Solo se marca una falla abierta (nueva o revisando)'; end if;
  perform public.cfx_anotar('falla', '🔧 lista para revisar · #' || f.id);
  perform public.cfx_al_cm('🔧 Falla #' || f.id || ' lista para revisar', left(n, 200), 'falla');
  return jsonb_build_object('id', f.id, 'estado', f.estado);
end $$;

-- Admin: 📥 Descargar fallas (CM) → fotos de varias fallas de una vez, SIN cambiar su estado (bajarlas no es revisarlas).
create or replace function public.cfx_fallas_fotos(p_ids bigint[]) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if coalesce(cardinality(p_ids), 0) > 200 then raise exception 'Máximo 200 fallas'; end if;
  return (select coalesce(jsonb_object_agg(f.id::text, f.foto), '{}') from public.cfx_fallas f where f.id = any (p_ids) and f.foto is not null);
end $$;

-- Josué: ↩️ Sigue fallando → vuelve a 'revisando' con su nota (Claude la ve en el túnel).
create or replace function public.cfx_falla_reabrir(p_id bigint, p_nota text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n text := left(trim(coalesce(p_nota, '')), 500); f public.cfx_fallas;
begin
  perform public.cfx_es_admin();
  update public.cfx_fallas set estado = 'revisando', listo = null,
    arreglo = left(arreglo || E'\n' || '↩️ ' || to_char(now() at time zone 'America/Santiago', 'DD-MM HH24:MI') || ' · Sigue fallando' || case when n = '' then '' else ': ' || n end, 2000)
    where id = p_id and estado = 'listo' returning * into f;
  if f.id is null then raise exception 'Solo se devuelve una falla marcada 🔧 Lista'; end if;
  perform public.cfx_anotar('falla', '↩️ sigue fallando · #' || f.id);
  return jsonb_build_object('id', f.id, 'estado', f.estado);
end $$;
revoke all on function public.cfx_tunel_ok(), public.cfx_tunel_fijar(text), public.cfx_tunel_estado(), public.cfx_tunel_fallas(boolean), public.cfx_tunel_foto(bigint),
  public.cfx_tunel_listo(bigint, text), public.cfx_falla_reabrir(bigint, text), public.cfx_fallas_fotos(bigint[]) from public, anon, authenticated;
grant execute on function public.cfx_tunel_fijar(text), public.cfx_tunel_estado(), public.cfx_falla_reabrir(bigint, text), public.cfx_fallas_fotos(bigint[]) to authenticated;
grant execute on function public.cfx_tunel_fallas(boolean), public.cfx_tunel_foto(bigint), public.cfx_tunel_listo(bigint, text) to anon, authenticated;

revoke all on function public.cfx_falla_enviar(text, text, jsonb), public.cfx_fallas_mias(), public.cfx_fallas_lista(text), public.cfx_falla_ver(bigint),
  public.cfx_falla_resolver(bigint, boolean, text, int) from public, anon;
grant execute on function public.cfx_falla_enviar(text, text, jsonb), public.cfx_fallas_mias(), public.cfx_fallas_lista(text), public.cfx_falla_ver(bigint),
  public.cfx_falla_resolver(bigint, boolean, text, int) to authenticated;

-- ---------- PIN de la app (4 a 6 números), guardado en la cuenta. Se pide al abrir la app y tras 5 min sin usarla. ----------
create table if not exists public.cfx_pin (
  usuario    uuid primary key references auth.users (id) on delete cascade,
  hash       text not null,
  fallos     int not null default 0,
  espera     timestamptz,
  actualizado timestamptz not null default now()
);
alter table public.cfx_pin enable row level security;
revoke all on public.cfx_pin from anon, authenticated;

create or replace function public.cfx_pin_estado() returns boolean
language sql stable security definer set search_path = '' as $$ select exists (select 1 from public.cfx_pin where usuario = auth.uid()) $$;

create or replace function public.cfx_pin_guardar(p_pin text) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Inicia sesión'; end if;
  if coalesce(p_pin, '') = '' then delete from public.cfx_pin where usuario = auth.uid(); return false; end if;
  if p_pin !~ '^[0-9]{4,6}$' then raise exception 'El PIN debe tener de 4 a 6 números'; end if;
  insert into public.cfx_pin (usuario, hash) values (auth.uid(), encode(sha256(convert_to(auth.uid()::text || ':' || p_pin, 'UTF8')), 'hex'))
  on conflict (usuario) do update set hash = excluded.hash, fallos = 0, espera = null, actualizado = now();
  return true;
end $$;

create or replace function public.cfx_pin_verificar(p_pin text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.cfx_pin;
begin
  select * into r from public.cfx_pin where usuario = auth.uid();
  if not found then return jsonb_build_object('ok', true); end if;
  if r.espera is not null and r.espera > now() then return jsonb_build_object('ok', false, 'espera', ceil(extract(epoch from r.espera - now()))); end if;
  if r.hash = encode(sha256(convert_to(auth.uid()::text || ':' || coalesce(p_pin, ''), 'UTF8')), 'hex') then
    update public.cfx_pin set fallos = 0, espera = null where usuario = auth.uid(); return jsonb_build_object('ok', true);
  end if;
  update public.cfx_pin set fallos = case when r.fallos + 1 >= 5 then 0 else r.fallos + 1 end,
    espera = case when r.fallos + 1 >= 5 then now() + interval '5 minutes' else null end where usuario = auth.uid();
  return jsonb_build_object('ok', false, 'quedan', greatest(0, 4 - r.fallos), 'espera', case when r.fallos + 1 >= 5 then 300 else 0 end);
end $$;
revoke all on function public.cfx_pin_estado(), public.cfx_pin_guardar(text), public.cfx_pin_verificar(text) from public, anon;
grant execute on function public.cfx_pin_estado(), public.cfx_pin_guardar(text), public.cfx_pin_verificar(text) to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · Legal (igual en las 7 apps; lo reparte nucleo/sincronizar.py).
--   Términos y Política de privacidad con versión (Ley 19.628 modificada por la Ley 21.719, vigente desde el 1-dic-2026).
--   El texto vive en nucleo/ayuda.js (CFX_LEGAL.version). Aquí solo queda la prueba de quién aceptó qué versión y cuándo.
--   cfx_legal_estado()          → última versión aceptada por la cuenta (0 = ninguna).
--   cfx_legal_aceptar(version)  → guarda la aceptación (una fila por versión, nunca se pisa).
--   cfx_legal_resumen()         → admin: cuántas cuentas aceptaron cada versión.
-- ---------------------------------------------------------------------
create table if not exists public.cfx_legal (
  cuenta    uuid not null,
  version   int  not null check (version between 1 and 10000),
  aceptado  timestamptz not null default now(),
  agente    text not null default '',
  primary key (cuenta, version)
);
alter table public.cfx_legal enable row level security;
revoke all on public.cfx_legal from anon, authenticated;

create or replace function public.cfx_legal_estado() returns int
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(max(version), 0) from public.cfx_legal where cuenta = auth.uid()
$$;

create or replace function public.cfx_legal_aceptar(p_version int) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'Inicia sesión para aceptar.'; end if;
  if p_version is null or p_version < 1 or p_version > 10000 then raise exception 'Versión no válida.'; end if;
  insert into public.cfx_legal (cuenta, version, agente)
  values (u, p_version, left(coalesce(current_setting('request.headers', true)::jsonb ->> 'user-agent', ''), 300))
  on conflict (cuenta, version) do nothing;
end $$;

create or replace function public.cfx_legal_resumen() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('version', version, 'cuentas', n, 'ultima', u) order by version desc)
    from (select version, count(*) n, max(aceptado) u from public.cfx_legal group by version) x), '[]'::jsonb);
end $$;

revoke all on function public.cfx_legal_estado(), public.cfx_legal_aceptar(int), public.cfx_legal_resumen() from public, anon;
grant execute on function public.cfx_legal_estado(), public.cfx_legal_aceptar(int), public.cfx_legal_resumen() to authenticated;

-- ---------------------------------------------------------------------
-- A2 · Consentimientos aparte de los términos (se dan y se retiran cuando quieras; queda el historial).
--   'ofertas'  = novedades y ofertas de CodeFix (parte en NO: solo con consentimiento expreso).
--   'negocios' = ofertas de los negocios donde eres cliente (parte en SÍ por la relación de cliente; se puede retirar).
--   cfx_consent_estado() · cfx_consent_guardar(tipo, si) · cfx_acepta(cuenta, tipo) (uso interno) · admin cfx_consent_resumen().
-- A3 · Derechos del titular (acceso, rectificación, supresión, oposición, portabilidad y bloqueo) con plazo de 30 días (+30 una vez).
--   cfx_mis_datos() → copia de todo lo de la cuenta (acceso y portabilidad al instante; queda registrado como solicitud respondida).
--   cfx_derecho_pedir(tipo, detalle) · cfx_derechos_mios() · admin cfx_derechos_lista(todas) y cfx_derecho_responder(id, accion, respuesta).
-- Brechas de seguridad (registro y aviso a la Agencia y a los afectados): admin cfx_brechas_lista(), cfx_brecha_guardar(jsonb),
--   cfx_brecha_marcar(id, 'agencia' | 'cerrar'), cfx_brecha_avisar(id, destino, titulo, cuerpo). Resumen: cfx_privacidad_resumen().
-- ---------------------------------------------------------------------
create table if not exists public.cfx_consent (
  cuenta uuid not null, tipo text not null check (tipo in ('ofertas', 'negocios')), si boolean not null,
  cambiado timestamptz not null default now(), agente text not null default '', primary key (cuenta, tipo));
create table if not exists public.cfx_consent_hist (
  id bigserial primary key, cuenta uuid not null, tipo text not null, si boolean not null, creado timestamptz not null default now(), agente text not null default '');
create table if not exists public.cfx_derechos (
  id bigserial primary key, cuenta uuid not null, email text not null default '',
  tipo text not null check (tipo in ('acceso', 'rectificacion', 'supresion', 'oposicion', 'portabilidad', 'bloqueo')),
  detalle text not null default '', estado text not null default 'pendiente' check (estado in ('pendiente', 'prorrogada', 'respondida', 'rechazada')),
  creado timestamptz not null default now(), vence timestamptz not null default now() + interval '30 days', respuesta text not null default '', respondido timestamptz);
create index if not exists cfx_derechos_cuenta on public.cfx_derechos (cuenta, creado desc);
create table if not exists public.cfx_brechas (
  id bigserial primary key, detectada timestamptz not null default now(), descripcion text not null, datos text not null default '',
  afectados int not null default 0, riesgo text not null default 'medio' check (riesgo in ('bajo', 'medio', 'alto')), medidas text not null default '',
  agencia timestamptz, titulares timestamptz, avisados int not null default 0, cerrada timestamptz, creado timestamptz not null default now());
alter table public.cfx_consent enable row level security;
alter table public.cfx_consent_hist enable row level security;
alter table public.cfx_derechos enable row level security;
alter table public.cfx_brechas enable row level security;
revoke all on public.cfx_consent, public.cfx_consent_hist, public.cfx_derechos, public.cfx_brechas from anon, authenticated;

create or replace function public.cfx_agente() returns text language sql stable set search_path = '' as $$
  select left(coalesce(current_setting('request.headers', true)::jsonb ->> 'user-agent', ''), 300) $$;
create or replace function public.cfx_acepta(p_cuenta uuid, p_tipo text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select si from public.cfx_consent where cuenta = p_cuenta and tipo = p_tipo), p_tipo = 'negocios') $$;
create or replace function public.cfx_consent_estado() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('ofertas', public.cfx_acepta(auth.uid(), 'ofertas'), 'negocios', public.cfx_acepta(auth.uid(), 'negocios'),
    'cambiado', coalesce((select jsonb_object_agg(tipo, cambiado) from public.cfx_consent where cuenta = auth.uid()), '{}'::jsonb)) $$;
create or replace function public.cfx_consent_guardar(p_tipo text, p_si boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'Inicia sesión.'; end if;
  if p_tipo not in ('ofertas', 'negocios') or p_si is null then raise exception 'Opción no válida.'; end if;
  insert into public.cfx_consent (cuenta, tipo, si, agente) values (u, p_tipo, p_si, public.cfx_agente())
  on conflict (cuenta, tipo) do update set si = excluded.si, cambiado = now(), agente = excluded.agente;
  insert into public.cfx_consent_hist (cuenta, tipo, si, agente) values (u, p_tipo, p_si, public.cfx_agente());
  return public.cfx_consent_estado();
end $$;
create or replace function public.cfx_consent_resumen() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('tipo', tipo, 'si', s, 'no', n) order by tipo)
    from (select tipo, count(*) filter (where si) s, count(*) filter (where not si) n from public.cfx_consent group by tipo) x), '[]'::jsonb);
end $$;

-- Copia de los datos de la cuenta: cada tabla con una columna de dueño (cuenta, owner_id, user_id, cliente_id…) = la cuenta.
-- No incluye claves, PIN, tokens ni llaves de API (se quitan esas columnas). Máx. 1000 filas por tabla.
create or replace function public.cfx_mis_datos() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); r record; filas jsonb; out jsonb := '{}'::jsonb; quitar text[];
begin
  if u is null then raise exception 'Inicia sesión.'; end if;
  for r in
    select c.table_schema s, c.table_name t, c.column_name col
    from information_schema.columns c join information_schema.tables tb on tb.table_schema = c.table_schema and tb.table_name = c.table_name and tb.table_type = 'BASE TABLE'
    where c.table_schema in ('public', 'privado') and c.data_type = 'uuid'
      and (c.column_name in ('cuenta', 'owner_id', 'user_id', 'usuario_id', 'cliente_id', 'target_id', 'autor_id', 'creado_por', 'created_by')
        or (c.column_name = 'id' and c.table_name in ('profiles', 'perfiles', 'usuarios', 'cuentas')))
      and c.table_name not in ('cfx_pin', 'cfx_keys', 'boleta_cuentas', 'push_subscriptions', 'app_secrets', 'cfx_verificaciones')
      and c.table_name !~ '(secret|clave|token)'
    order by 1, 2, 3
  loop
    select coalesce(array_agg(column_name::text), '{}') into quitar from information_schema.columns
      where table_schema = r.s and table_name = r.t and column_name ~* '(hash|^pin|pass|token|apikey|api_key|secret|clave|endpoint|^p256dh|^auth$)';
    execute format('select coalesce(jsonb_agg(to_jsonb(x) - $2), ''[]''::jsonb) from (select * from %I.%I where %I = $1 limit 1000) x', r.s, r.t, r.col) into filas using u, quitar;
    if jsonb_array_length(filas) > 0 then
      out := jsonb_set(out, array[r.s || '.' || r.t], coalesce(out -> (r.s || '.' || r.t), '[]'::jsonb) || filas);
    end if;
  end loop;
  insert into public.cfx_derechos (cuenta, email, tipo, detalle, estado, respuesta, respondido)
  values (u, coalesce((select email from auth.users where id = u), ''), 'portabilidad', 'Descarga desde la app', 'respondida', 'Copia entregada al instante (archivo JSON).', now());
  return jsonb_build_object('generado', now(), 'cuenta', jsonb_build_object('id', u, 'email', (select email from auth.users where id = u)),
    'consentimientos', public.cfx_consent_estado(), 'terminos_aceptados', (select coalesce(jsonb_agg(jsonb_build_object('version', version, 'aceptado', aceptado)), '[]'::jsonb) from public.cfx_legal where cuenta = u),
    'datos', out);
end $$;

create or replace function public.cfx_derecho_pedir(p_tipo text, p_detalle text default '') returns bigint
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); e text; i bigint; nom text;
begin
  if u is null then raise exception 'Inicia sesión.'; end if;
  if p_tipo not in ('acceso', 'rectificacion', 'supresion', 'oposicion', 'portabilidad', 'bloqueo') then raise exception 'Tipo de solicitud no válido.'; end if;
  if p_tipo in ('rectificacion', 'oposicion') and length(trim(coalesce(p_detalle, ''))) < 3 then raise exception 'Cuéntanos qué dato o qué uso (en pocas palabras).'; end if;
  if (select count(*) from public.cfx_derechos where cuenta = u and estado in ('pendiente', 'prorrogada')) >= 5 then raise exception 'Ya tienes 5 solicitudes en curso: espera la respuesta.'; end if;
  select email into e from auth.users where id = u;
  insert into public.cfx_derechos (cuenta, email, tipo, detalle) values (u, coalesce(e, ''), p_tipo, left(trim(coalesce(p_detalle, '')), 600)) returning id into i;
  nom := case p_tipo when 'acceso' then 'acceso' when 'rectificacion' then 'rectificación' when 'supresion' then 'supresión (borrar)' when 'oposicion' then 'oposición'
    when 'portabilidad' then 'portabilidad' else 'bloqueo' end;
  perform public.cfx_anotar('derecho', 'Solicitud de ' || nom || ' #' || i || ' de ' || coalesce(e, u::text));
  begin perform public.cfx_avisar_admin('🔒 Solicitud de datos: ' || nom, coalesce(e, '') || ' · responder antes del ' || to_char(now() + interval '30 days', 'DD-MM-YYYY')); exception when others then null; end;
  return i;
end $$;
create or replace function public.cfx_derechos_mios() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'tipo', tipo, 'detalle', detalle, 'estado', estado, 'creado', creado, 'vence', vence, 'respuesta', respuesta, 'respondido', respondido) order by creado desc), '[]'::jsonb)
  from (select * from public.cfx_derechos where cuenta = auth.uid() order by creado desc limit 50) x $$;
create or replace function public.cfx_derechos_lista(p_todas boolean default false) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', id, 'cuenta', cuenta, 'email', email, 'tipo', tipo, 'detalle', detalle, 'estado', estado, 'creado', creado, 'vence', vence,
      'dias', ceil(extract(epoch from vence - now()) / 86400)::int, 'respuesta', respuesta, 'respondido', respondido) order by (estado in ('pendiente', 'prorrogada')) desc, vence)
    from (select * from public.cfx_derechos where p_todas or estado in ('pendiente', 'prorrogada') order by creado desc limit 300) x), '[]'::jsonb);
end $$;
create or replace function public.cfx_derecho_responder(p_id bigint, p_accion text, p_respuesta text) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.cfx_derechos; t text := left(trim(coalesce(p_respuesta, '')), 800);
begin
  perform public.cfx_es_admin();
  select * into d from public.cfx_derechos where id = p_id for update;
  if d.id is null then raise exception 'No existe esa solicitud.'; end if;
  if d.estado not in ('pendiente', 'prorrogada') then raise exception 'Esa solicitud ya se respondió.'; end if;
  if length(t) < 3 then raise exception 'Escribe la respuesta (o el motivo).'; end if;
  if p_accion = 'prorrogar' then
    if d.estado = 'prorrogada' then raise exception 'Solo se puede prorrogar una vez.'; end if;
    update public.cfx_derechos set estado = 'prorrogada', vence = vence + interval '30 days', respuesta = t where id = p_id;
    perform public.cfx_avisar(d.cuenta, '🔒 Tu solicitud de datos tomará más tiempo', left('Respondemos antes del ' || to_char(d.vence + interval '30 days', 'DD-MM-YYYY') || '. ' || t, 240));
  elsif p_accion in ('responder', 'rechazar') then
    update public.cfx_derechos set estado = case when p_accion = 'responder' then 'respondida' else 'rechazada' end, respuesta = t, respondido = now() where id = p_id;
    perform public.cfx_avisar(d.cuenta, case when p_accion = 'responder' then '🔒 Respondimos tu solicitud de datos' else '🔒 Tu solicitud de datos no se pudo acoger' end, left(t, 240));
  else raise exception 'Acción no válida.'; end if;
  perform public.cfx_anotar('derecho', p_accion || ' #' || p_id || ' (' || d.tipo || ', ' || d.email || ')');
end $$;

create or replace function public.cfx_brechas_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(to_jsonb(b) order by b.detectada desc) from public.cfx_brechas b), '[]'::jsonb);
end $$;
create or replace function public.cfx_brecha_guardar(p jsonb) returns bigint
language plpgsql security definer set search_path = '' as $$
declare i bigint := nullif(p ->> 'id', '')::bigint; d text := left(trim(coalesce(p ->> 'descripcion', '')), 1000);
begin
  perform public.cfx_es_admin();
  if length(d) < 5 then raise exception 'Describe qué pasó.'; end if;
  if coalesce(p ->> 'riesgo', 'medio') not in ('bajo', 'medio', 'alto') then raise exception 'Riesgo no válido.'; end if;
  if i is null then
    insert into public.cfx_brechas (detectada, descripcion, datos, afectados, riesgo, medidas)
    values (coalesce(nullif(p ->> 'detectada', '')::timestamptz, now()), d, left(coalesce(p ->> 'datos', ''), 500), greatest(coalesce(nullif(p ->> 'afectados', '')::int, 0), 0),
      coalesce(p ->> 'riesgo', 'medio'), left(coalesce(p ->> 'medidas', ''), 1000)) returning id into i;
    perform public.cfx_anotar('brecha', 'Nueva #' || i || ' (' || coalesce(p ->> 'riesgo', 'medio') || '): ' || d);
  else
    update public.cfx_brechas set descripcion = d, datos = left(coalesce(p ->> 'datos', ''), 500), afectados = greatest(coalesce(nullif(p ->> 'afectados', '')::int, 0), 0),
      riesgo = coalesce(p ->> 'riesgo', 'medio'), medidas = left(coalesce(p ->> 'medidas', ''), 1000) where id = i;
    if not found then raise exception 'No existe ese registro.'; end if;
    perform public.cfx_anotar('brecha', 'Editada #' || i);
  end if;
  return i;
end $$;
create or replace function public.cfx_brecha_marcar(p_id bigint, p_que text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if p_que = 'agencia' then update public.cfx_brechas set agencia = coalesce(agencia, now()) where id = p_id;
  elsif p_que = 'cerrar' then update public.cfx_brechas set cerrada = coalesce(cerrada, now()) where id = p_id;
  else raise exception 'Acción no válida.'; end if;
  if not found then raise exception 'No existe ese registro.'; end if;
  perform public.cfx_anotar('brecha', p_que || ' #' || p_id);
end $$;
create or replace function public.cfx_brecha_avisar(p_id bigint, p_destino text, p_titulo text, p_cuerpo text) returns int
language plpgsql security definer set search_path = '' as $$
declare u uuid; n int := 0;
begin
  perform public.cfx_es_admin();
  if not exists (select 1 from public.cfx_brechas where id = p_id) then raise exception 'No existe ese registro.'; end if;
  if trim(coalesce(p_titulo, '')) = '' or trim(coalesce(p_cuerpo, '')) = '' then raise exception 'Escribe el título y el mensaje.'; end if;
  if p_destino not in ('todos', 'negocios', 'clientes', 'premium', 'gratis') then raise exception 'Destino no válido'; end if;
  for u in select * from public.cfx_destinatarios(p_destino) loop
    perform public.cfx_avisar(u, left(p_titulo, 80), left(p_cuerpo, 240)); n := n + 1;
  end loop;
  update public.cfx_brechas set titulares = now(), avisados = avisados + n where id = p_id;
  perform public.cfx_anotar('brecha', 'Aviso a ' || p_destino || ' (' || n || ') #' || p_id);
  return n;
end $$;
create or replace function public.cfx_privacidad_resumen() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('pendientes', (select count(*) from public.cfx_derechos where estado in ('pendiente', 'prorrogada')),
    'vencen', (select count(*) from public.cfx_derechos where estado in ('pendiente', 'prorrogada') and vence < now() + interval '5 days'),
    'brechas', (select count(*) from public.cfx_brechas where cerrada is null), 'consent', public.cfx_consent_resumen(), 'legal', public.cfx_legal_resumen());
end $$;

revoke all on function public.cfx_agente(), public.cfx_acepta(uuid, text) from public, anon, authenticated;
revoke all on function public.cfx_consent_estado(), public.cfx_consent_guardar(text, boolean), public.cfx_consent_resumen(), public.cfx_mis_datos(),
  public.cfx_derecho_pedir(text, text), public.cfx_derechos_mios(), public.cfx_derechos_lista(boolean), public.cfx_derecho_responder(bigint, text, text),
  public.cfx_brechas_lista(), public.cfx_brecha_guardar(jsonb), public.cfx_brecha_marcar(bigint, text), public.cfx_brecha_avisar(bigint, text, text, text), public.cfx_privacidad_resumen() from public, anon;
grant execute on function public.cfx_consent_estado(), public.cfx_consent_guardar(text, boolean), public.cfx_consent_resumen(), public.cfx_mis_datos(),
  public.cfx_derecho_pedir(text, text), public.cfx_derechos_mios(), public.cfx_derechos_lista(boolean), public.cfx_derecho_responder(bigint, text, text),
  public.cfx_brechas_lista(), public.cfx_brecha_guardar(jsonb), public.cfx_brecha_marcar(bigint, text), public.cfx_brecha_avisar(bigint, text, text, text), public.cfx_privacidad_resumen() to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · Referidos (igual en las 7 apps; lo reparte nucleo/sincronizar.py). Se administra desde CM → Control → Referidos.
--   Cada usuario (negocio o cliente, nunca el admin) tiene su código. Quien se registra con él queda asociado a esa cuenta.
--   El admin ve quién invitó a quién, da días de Premium o manda un sticker de ánimo. Premio automático (opcional):
--   cuando el invitado paga su primer Premium, quien lo invitó recibe N días (cfx_config 'referidos' → dias_auto; 0 = apagado).
--   Usa lo que cada app define para los pagos: cfx_yo(), cfx_dar_premium(uuid, text, int) y cfx_avisar(uuid, text, text).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_ref_codigos (cuenta uuid primary key, codigo text not null unique check (codigo ~ '^[A-Z0-9]{4,12}$'), creado timestamptz not null default now());
create table if not exists public.cfx_referidos (
  invitado uuid primary key, invito uuid not null, codigo text not null, email text not null default '', nombre text not null default '',
  creado timestamptz not null default now(), premiado boolean not null default false, dias_dados int not null default 0, stickers int not null default 0);
create index if not exists cfx_referidos_invito_idx on public.cfx_referidos (invito);
alter table public.cfx_ref_codigos enable row level security;
alter table public.cfx_referidos enable row level security;
revoke all on public.cfx_ref_codigos, public.cfx_referidos from anon, authenticated;
insert into public.cfx_config (clave, valor) values ('referidos', '{"dias_auto": 0}') on conflict (clave) do nothing;

-- Mi código para invitar (y cuántos se registraron con él). El admin no tiene.
create or replace function public.cfx_ref_mio() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); c text; i int := 0;
begin
  if y is null or y ->> 'rol' = 'admin' then return null; end if;
  select codigo into c from public.cfx_ref_codigos where cuenta = (y ->> 'id')::uuid;
  while c is null and i < 20 loop
    c := upper(left(regexp_replace(translate(coalesce(nullif(y ->> 'nombre', ''), split_part(y ->> 'email', '@', 1)), 'áéíóúñÁÉÍÓÚÑ', 'aeiounAEIOUN'), '[^A-Za-z]', '', 'g'), 6));
    c := (case when length(c) < 2 then 'CF' else c end) || lpad((floor(random() * 10000))::int::text, 4, '0'); i := i + 1;
    begin insert into public.cfx_ref_codigos (cuenta, codigo) values ((y ->> 'id')::uuid, c); exception when unique_violation then c := null; end;
  end loop;
  return jsonb_build_object('codigo', c, 'invitados', (select count(*) from public.cfx_referidos where invito = (y ->> 'id')::uuid),
    'pagaron', (select count(*) from public.cfx_referidos r where r.invito = (y ->> 'id')::uuid and r.premiado));
end $$;
-- La cuenta nueva que llegó con un código queda asociada (una sola vez, solo en sus primeros 3 días, nunca consigo misma).
create or replace function public.cfx_ref_registrar(p_codigo text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare y jsonb := public.cfx_yo(); o uuid; quien text;
begin
  if y is null or y ->> 'rol' = 'admin' then return false; end if;
  if (select created_at from auth.users where id = (y ->> 'id')::uuid) < now() - interval '3 days' then return false; end if;
  select cuenta into o from public.cfx_ref_codigos where codigo = upper(trim(p_codigo));
  if o is null or o = (y ->> 'id')::uuid then return false; end if;
  insert into public.cfx_referidos (invitado, invito, codigo, email, nombre) values ((y ->> 'id')::uuid, o, upper(trim(p_codigo)), coalesce(y ->> 'email', ''), coalesce(y ->> 'nombre', ''))
    on conflict (invitado) do nothing;
  if not found then return false; end if;
  quien := coalesce(nullif(y ->> 'nombre', ''), split_part(y ->> 'email', '@', 1));
  perform public.cfx_avisar(o, '🎉 ' || quien || ' se registró con tu código', 'Gracias por recomendarnos. ¡Sigue invitando!');
  return true;
end $$;
-- Panel: quién invitó a quién (con correo de ambos), si el invitado ya pagó y lo que se le ha dado a quien invitó.
create or replace function public.cfx_ref_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := coalesce((select valor from public.cfx_config where clave = 'referidos'), '{}'); d int;
begin
  perform public.cfx_es_admin();
  -- G198: apps con invitación propia (Barbería, BiciTaller, Billetera): los días son los de la app (gancho cfx_ref_dias_app) → un solo número.
  if to_regprocedure('public.cfx_ref_dias_app(integer)') is not null then
    execute 'select public.cfx_ref_dias_app(null)' into d;
    c := c || jsonb_build_object('dias_auto', coalesce(d, 0), 'propio', true);
  end if;
  return jsonb_build_object('config', c, 'modulo_dias', case when to_regprocedure('public.cfx_venta()') is not null then (public.cfx_venta() ->> 'referido_dias')::int end, 'filas', coalesce((select jsonb_agg(x order by x.creado desc) from (
    select r.invitado, r.email, r.nombre, r.creado, r.codigo, r.invito, u.email invito_email, r.premiado, r.dias_dados, r.stickers,
      exists (select 1 from public.cfx_pagos g where g.cuenta = r.invitado and g.estado = 'aprobado') pago
    from public.cfx_referidos r left join auth.users u on u.id = r.invito limit 1000) x), '[]'));
end $$;
-- Dar días de Premium y/o mandar un sticker (mensaje de ánimo) a quien invita.
create or replace function public.cfx_ref_premiar(p_cuenta uuid, p_dias int default 0, p_mensaje text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare hasta timestamptz; d int := greatest(0, least(coalesce(p_dias, 0), 365)); n int;
begin
  perform public.cfx_es_admin();
  select count(*) into n from public.cfx_referidos where invito = p_cuenta;
  if n = 0 then raise exception 'Esa cuenta no ha invitado a nadie'; end if;
  if d > 0 then
    hasta := public.cfx_dar_premium(p_cuenta, 'otro', d);
    update public.cfx_referidos set dias_dados = dias_dados + d where invitado = (select invitado from public.cfx_referidos where invito = p_cuenta order by creado desc limit 1);
  end if;
  if coalesce(trim(p_mensaje), '') <> '' or d > 0 then
    perform public.cfx_avisar(p_cuenta, left(coalesce(nullif(trim(p_mensaje), ''), '🏆 ¡Gracias por invitar!'), 90),
      case when d > 0 then '🎁 Te regalamos ' || d || ' días de Premium por recomendarnos (' || n || ' invitado' || case when n > 1 then 's' else '' end || ').' else 'Vas en ' || n || ' invitado' || case when n > 1 then 's' else '' end || '. ¡Sigue así!' end);
    update public.cfx_referidos set stickers = stickers + 1 where invitado = (select invitado from public.cfx_referidos where invito = p_cuenta order by creado desc limit 1);
  end if;
  perform public.cfx_anotar('referido', 'premio a ' || coalesce((select email from auth.users where id = p_cuenta), p_cuenta::text) || ': ' || d || ' días');
  return jsonb_build_object('dias', d, 'hasta', hasta);
end $$;
create or replace function public.cfx_ref_config_guardar(p_dias_auto int) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  insert into public.cfx_config (clave, valor) values ('referidos', jsonb_build_object('dias_auto', greatest(0, least(coalesce(p_dias_auto, 0), 365))))
    on conflict (clave) do update set valor = excluded.valor;
  -- G198: un solo lugar → también lo usa la invitación propia de la app (si la tiene).
  if to_regprocedure('public.cfx_ref_dias_app(integer)') is not null then
    execute 'select public.cfx_ref_dias_app($1)' using greatest(0, least(coalesce(p_dias_auto, 0), 365));
  end if;
  return (select valor from public.cfx_config where clave = 'referidos');
end $$;
-- Premio automático: al aprobarse el primer pago del invitado, quien lo invitó recibe dias_auto días (una sola vez por invitado).
create or replace function public.cfx_ref_al_pagar() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r public.cfx_referidos; d int := coalesce(((select valor from public.cfx_config where clave = 'referidos') ->> 'dias_auto')::int, 0);
begin
  if new.estado <> 'aprobado' or old.estado = 'aprobado' then return new; end if;
  select * into r from public.cfx_referidos where invitado = new.cuenta and not premiado for update;
  if r.invitado is null then return new; end if;
  update public.cfx_referidos set premiado = true, dias_dados = dias_dados + case when d > 0 then d else 0 end where invitado = r.invitado;
  if d > 0 then
    perform public.cfx_dar_premium(r.invito, 'otro', d);
    perform public.cfx_avisar(r.invito, '🎁 ¡Ganaste ' || d || ' días de Premium!', coalesce(nullif(r.nombre, ''), split_part(r.email, '@', 1)) || ' pagó su Premium gracias a tu invitación.');
  end if;
  return new;
end $$;
drop trigger if exists cfx_ref_al_pagar on public.cfx_pagos;
create trigger cfx_ref_al_pagar after update of estado on public.cfx_pagos for each row execute function public.cfx_ref_al_pagar();
revoke all on function public.cfx_ref_al_pagar() from public, anon, authenticated;
revoke all on function public.cfx_ref_mio(), public.cfx_ref_registrar(text), public.cfx_ref_lista(), public.cfx_ref_premiar(uuid, int, text), public.cfx_ref_config_guardar(int) from public, anon;
grant execute on function public.cfx_ref_mio(), public.cfx_ref_registrar(text), public.cfx_ref_lista(), public.cfx_ref_premiar(uuid, int, text), public.cfx_ref_config_guardar(int) to authenticated;

-- ---------------------------------------------------------------------
-- CodeFix · Socios comunes (lo reparte nucleo/sincronizar.py). Los usan Billetera, Órbita y Estaciona (las otras apps tienen
-- sus propios socios). El socio entra con su correo y administra igual que el admin (cada app lo reconoce en su función de
-- administrador), pero solo el administrador dueño agrega o quita socios (CM → Control → 🤝 Socios). Lo que hace queda en el registro.
-- ---------------------------------------------------------------------
create table if not exists public.cfx_socios (email text primary key check (email = lower(email) and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  nombre text not null default '' check (length(nombre) <= 60), creado timestamptz not null default now());
alter table public.cfx_socios enable row level security;
revoke all on public.cfx_socios from anon, authenticated;
create or replace function public.cfx_es_socio() returns boolean
language sql stable security definer set search_path = '' as $$
  select auth.uid() is not null and exists (select 1 from public.cfx_socios s join auth.users u on lower(u.email) = s.email where u.id = auth.uid())
$$;
create or replace function public.cfx_socios_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('email', s.email, 'nombre', s.nombre, 'creado', s.creado, 'tiene_cuenta', exists (select 1 from auth.users u where lower(u.email) = s.email)) order by s.creado) from public.cfx_socios s), '[]');
end $$;
create or replace function public.cfx_socio_guardar(p_email text, p_nombre text default '', p_si boolean default true) returns void
language plpgsql security definer set search_path = '' as $$
declare e text := lower(trim(p_email));
begin
  perform public.cfx_es_admin();
  if public.cfx_es_socio() then raise exception 'Solo el administrador agrega o quita socios'; end if;
  if coalesce(p_si, true) then
    insert into public.cfx_socios (email, nombre) values (e, left(coalesce(trim(p_nombre), ''), 60)) on conflict (email) do update set nombre = excluded.nombre;
    perform public.cfx_anotar('socio', 'agregó a ' || e);
  else
    delete from public.cfx_socios where email = e;
    perform public.cfx_anotar('socio', 'quitó a ' || e);
  end if;
end $$;
revoke all on function public.cfx_es_socio(), public.cfx_socios_lista(), public.cfx_socio_guardar(text, text, boolean) from public, anon;
grant execute on function public.cfx_es_socio(), public.cfx_socios_lista(), public.cfx_socio_guardar(text, text, boolean) to authenticated;

-- ---------------------------------------------------------------------
-- CodeFix · Inventario (igual en las 6 apps; lo usa el Centro de Mando → Apps → Respaldo y limpieza).
--   Muestra las tablas que esta versión ya NO usa (restos de versiones antiguas) con cuántas filas tienen.
--   Nada se borra solo: las vacías se borran con un toque; las que tienen datos piden descargar el respaldo y escribir "sí".
--   cfx_tablas() = las tablas que crea este archivo (la revisa pruebas/inventario.py --verificar).
-- ---------------------------------------------------------------------
create or replace function public.cfx_tablas() returns text[] language sql immutable as $$ select array['public.actualizaciones', 'public.app_secrets', 'public.app_settings', 'public.auditoria', 'public.avisos', 'public.bar_giftcard_usos', 'public.bar_giftcards', 'public.bar_membresia_usos', 'public.bar_membresias', 'public.bar_portafolio', 'public.bar_productos', 'public.barberias', 'public.blocks', 'public.bloqueos', 'public.caja', 'public.calificaciones', 'public.cfx_analisis', 'public.cfx_anuncio_vistos', 'public.cfx_anuncios', 'public.cfx_bloqueos', 'public.cfx_boleta_cuentas', 'public.cfx_boletas', 'public.cfx_brechas', 'public.cfx_caja_turnos', 'public.cfx_calificaciones', 'public.cfx_cargas', 'public.cfx_carritos', 'public.cfx_catalogo_propio', 'public.cfx_chat', 'public.cfx_clave_temporal', 'public.cfx_claves', 'public.cfx_config', 'public.cfx_consent', 'public.cfx_consent_hist', 'public.cfx_cupones', 'public.cfx_derechos', 'public.cfx_descuentos', 'public.cfx_equipos', 'public.cfx_errores', 'public.cfx_estudio', 'public.cfx_exentos', 'public.cfx_fallas', 'public.cfx_flow_negocio', 'public.cfx_hilos', 'public.cfx_keys', 'public.cfx_legal', 'public.cfx_login_fallos', 'public.cfx_login_qr', 'public.cfx_mensajes', 'public.cfx_modulos_bajas', 'public.cfx_modulos_cupones', 'public.cfx_modulos_historial', 'public.cfx_modulos_negocio', 'public.cfx_modulos_ofertas', 'public.cfx_modulos_pruebas', 'public.cfx_modulos_registro', 'public.cfx_mp_avisos', 'public.cfx_mp_neg_cobros', 'public.cfx_mp_neg_sub_pagos', 'public.cfx_mp_neg_subs', 'public.cfx_mp_negocio', 'public.cfx_mp_sub_cobros', 'public.cfx_mp_subs', 'public.cfx_opt_historial', 'public.cfx_pagos', 'public.cfx_personal', 'public.cfx_pin', 'public.cfx_pruebas_usadas', 'public.cfx_push_entrega', 'public.cfx_recurrente_cobros', 'public.cfx_recurrentes', 'public.cfx_redes', 'public.cfx_redes_persona', 'public.cfx_ref_codigos', 'public.cfx_referidos', 'public.cfx_registro', 'public.cfx_reportes', 'public.cfx_salud', 'public.cfx_secretos', 'public.cfx_sellos', 'public.cfx_sellos_cfg', 'public.cfx_socios', 'public.cfx_tunel', 'public.cfx_verificaciones', 'public.cfx_versiones', 'public.licenses', 'public.lista_espera', 'public.lista_negra', 'public.messages', 'public.ofertas', 'public.pagos', 'public.planes', 'public.planes_info', 'public.profiles', 'public.push_subscriptions', 'public.reports', 'public.requests', 'public.reservas', 'public.servicios', 'public.textos', 'public.user_invites'] $$;
create or replace function public.cfx_inventario() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; n bigint; out jsonb := '[]'::jsonb;
begin
  perform public.cfx_es_admin();
  for r in select s.nspname || '.' || c.relname as t, pg_total_relation_size(c.oid) as b from pg_class c join pg_namespace s on s.oid = c.relnamespace
           where s.nspname in ('public', 'privado') and c.relkind in ('r', 'p') and not (s.nspname || '.' || c.relname = any (public.cfx_tablas()))
           and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype = 'e') order by 1
  loop
    execute 'select count(*) from ' || r.t into n;
    out := out || jsonb_build_object('tabla', r.t, 'filas', n, 'bytes', r.b);
  end loop;
  return out;
end $$;
create or replace function public.cfx_inventario_datos(p_tabla text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare j jsonb;
begin
  perform public.cfx_es_admin();
  if not exists (select 1 from jsonb_array_elements(public.cfx_inventario()) x where x ->> 'tabla' = p_tabla) then raise exception 'Esa tabla no está en la lista de sobrantes'; end if;
  execute 'select coalesce(jsonb_agg(to_jsonb(t)), ''[]'') from (select * from ' || p_tabla || ' limit 20000) t' into j;
  return j;
end $$;
create or replace function public.cfx_inventario_borrar(p_tabla text, p_confirmacion text default '') returns text
language plpgsql security definer set search_path = '' as $$
declare x jsonb;
begin
  perform public.cfx_es_admin();
  select e into x from jsonb_array_elements(public.cfx_inventario()) e where e ->> 'tabla' = p_tabla;
  if x is null then raise exception 'Esa tabla no está en la lista de sobrantes'; end if;
  if (x ->> 'filas')::bigint > 0 and lower(trim(coalesce(p_confirmacion, ''))) not in ('sí', 'si') then
    raise exception 'La tabla tiene % filas: descarga el respaldo y escribe "sí" para borrarla', x ->> 'filas';
  end if;
  execute 'drop table ' || p_tabla || ' cascade';
  return p_tabla || ' borrada';
end $$;
revoke all on function public.cfx_tablas(), public.cfx_inventario(), public.cfx_inventario_datos(text), public.cfx_inventario_borrar(text, text) from public, anon;
grant execute on function public.cfx_inventario(), public.cfx_inventario_datos(text), public.cfx_inventario_borrar(text, text) to authenticated;

-- ---------- Salud (G8): errores de la app en los teléfonos, ping anti-pausa y último respaldo ----------
-- Errores: carga.js manda cada error de JavaScript (agrupado por mensaje + lugar). Se guardan hasta 300 distintos y 30 días.
create table if not exists public.cfx_errores (
  id bigint generated always as identity primary key, firma text not null unique, mensaje text not null, donde text not null default '',
  pagina text not null default '', navegador text not null default '', version text not null default '', veces int not null default 1,
  con_cuenta boolean not null default false, creado timestamptz not null default now(), ultimo timestamptz not null default now());
-- Salud: 'ping' (lo toca GitHub Actions para que Supabase no pause la base) y 'respaldo' (lo anota el respaldo diario).
create table if not exists public.cfx_salud (clave text primary key, valor jsonb not null default '{}', cuando timestamptz not null default now());
-- B13 Carga real: cuánto demora en abrir cada página en los teléfonos (carga.js, 1 vez por página y sesión). Por día y página; 30 días.
create table if not exists public.cfx_cargas (dia date not null default current_date, pagina text not null, veces int not null default 0, ms bigint not null default 0,
  lcp bigint not null default 0, con_lcp int not null default 0, lentas int not null default 0, cache int not null default 0, primary key (dia, pagina));
alter table public.cfx_cargas enable row level security;
revoke all on public.cfx_cargas from anon, authenticated;
alter table public.cfx_errores enable row level security;
alter table public.cfx_salud enable row level security;
revoke all on public.cfx_errores, public.cfx_salud from anon, authenticated;

-- Sin cuenta también (el error puede pasar antes de entrar). Sin captcha: no crea cuentas ni avisa a nadie,
-- se agrupa por firma, tiene tope de filas y de veces, y se borra solo a los 30 días.
create or replace function public.cfx_error_anotar(p_mensaje text, p_donde text default '', p_pagina text default '', p_navegador text default '', p_version text default '')
returns void language plpgsql security definer set search_path = '' as $$
declare m text := left(coalesce(p_mensaje, ''), 300); d text := left(coalesce(p_donde, ''), 600); f text;
begin
  if m = '' then return; end if;
  f := md5(m || '|' || split_part(d, E'\n', 1));
  update public.cfx_errores set veces = least(veces + 1, 1000000), ultimo = now(), pagina = left(coalesce(p_pagina, ''), 200),
    navegador = left(coalesce(p_navegador, ''), 120), version = left(coalesce(p_version, ''), 20), con_cuenta = con_cuenta or auth.uid() is not null
    where firma = f and ultimo < now() - interval '2 seconds';
  if found or exists (select 1 from public.cfx_errores where firma = f) then return; end if;
  delete from public.cfx_errores where ultimo < now() - interval '30 days';
  if (select count(*) from public.cfx_errores) >= 300 then return; end if;
  insert into public.cfx_errores (firma, mensaje, donde, pagina, navegador, version, con_cuenta)
    values (f, m, d, left(coalesce(p_pagina, ''), 200), left(coalesce(p_navegador, ''), 120), left(coalesce(p_version, ''), 20), auth.uid() is not null)
    on conflict (firma) do nothing;
end $$;
grant execute on function public.cfx_error_anotar(text, text, text, text, text) to anon, authenticated;

-- B13: sin cuenta también (la vitrina la abren clientes sin cuenta). Valores acotados, máximo 40 páginas por día y 1 fila por día y página.
create or replace function public.cfx_carga_anotar(p_pagina text, p_ms int, p_lcp int default null, p_cache boolean default false)
returns void language plpgsql security definer set search_path = '' as $$
declare pg text := left(regexp_replace(lower(coalesce(p_pagina, '')), '[^a-z0-9/_.-]', '', 'g'), 60); m int := least(greatest(coalesce(p_ms, 0), 0), 60000);
  l int := least(greatest(coalesce(p_lcp, 0), 0), 60000);
begin
  if pg = '' or m = 0 then return; end if;
  if not exists (select 1 from public.cfx_cargas where dia = current_date and pagina = pg) then
    if (select count(*) from public.cfx_cargas where dia = current_date) >= 40 then return; end if;
    delete from public.cfx_cargas where dia < current_date - 30;
  end if;
  insert into public.cfx_cargas as c (dia, pagina, veces, ms, lcp, con_lcp, lentas, cache)
    values (current_date, pg, 1, m, l, (l > 0)::int, (m > 3000)::int, coalesce(p_cache, false)::int)
    on conflict (dia, pagina) do update set veces = c.veces + 1, ms = c.ms + excluded.ms, lcp = c.lcp + excluded.lcp, con_lcp = c.con_lcp + excluded.con_lcp,
      lentas = c.lentas + excluded.lentas, cache = c.cache + excluded.cache
    where c.veces < 100000;
end $$;
revoke all on function public.cfx_carga_anotar(text, int, int, boolean) from public;
grant execute on function public.cfx_carga_anotar(text, int, int, boolean) to anon, authenticated;

-- Marca de salud (solo la base: GitHub Actions la llama con la conexión del respaldo; ping la usa por dentro).
create or replace function public.cfx_salud_marca(p_clave text, p_valor jsonb default '{}') returns void
language sql security definer set search_path = '' as $$
  insert into public.cfx_salud (clave, valor, cuando) values (left(p_clave, 40), coalesce(p_valor, '{}'), now())
  on conflict (clave) do update set valor = excluded.valor, cuando = now()
$$;
revoke all on function public.cfx_salud_marca(text, jsonb) from public, anon, authenticated;

-- Ping anti-pausa: el plan gratis de Supabase pausa la base tras 7 días sin uso. GitHub Actions (SaaS: salud.yml) lo llama cada día.
create or replace function public.cfx_ping() returns text
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce((select cuando from public.cfx_salud where clave = 'ping'), '-infinity') < now() - interval '10 minutes' then
    perform public.cfx_salud_marca('ping', '{}');
  end if;
  return 'ok';
end $$;
grant execute on function public.cfx_ping() to anon, authenticated;

-- Centro de Mando → Control → 🩺 Salud.
create or replace function public.cfx_salud() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object(
    'ping', (select cuando from public.cfx_salud where clave = 'ping'),
    'respaldo', (select valor || jsonb_build_object('cuando', cuando) from public.cfx_salud where clave = 'respaldo'),
    'analisis', (select valor || jsonb_build_object('cuando', cuando) from public.cfx_salud where clave = 'analisis'),
    'carga', coalesce((select jsonb_agg(c order by c.veces desc) from (select pagina, sum(veces)::int veces, (sum(ms) / nullif(sum(veces), 0))::int ms,
        (sum(lcp) / nullif(sum(con_lcp), 0))::int lcp, sum(lentas)::int lentas, sum(cache)::int cache
      from public.cfx_cargas where dia > current_date - 7 group by pagina order by sum(veces) desc limit 20) c), '[]'),
    'errores_24h', (select coalesce(sum(veces), 0) from public.cfx_errores where ultimo > now() - interval '24 hours'),
    'errores', coalesce((select jsonb_agg(to_jsonb(e) - 'firma' order by e.ultimo desc) from (select * from public.cfx_errores order by ultimo desc limit 100) e), '[]'));
end $$;
revoke all on function public.cfx_salud() from public, anon;
grant execute on function public.cfx_salud() to authenticated;

create or replace function public.cfx_errores_borrar(p_id bigint default null) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  perform public.cfx_es_admin();
  delete from public.cfx_errores where p_id is null or id = p_id;
  get diagnostics n = row_count;
  perform public.cfx_anotar('errores borrados', case when p_id is null then 'todos (' || n || ')' else '#' || p_id end);
  return n;
end $$;
revoke all on function public.cfx_errores_borrar(bigint) from public, anon;
grant execute on function public.cfx_errores_borrar(bigint) to authenticated;

-- ---------- G38 · 🔔 Alertas al celular del admin (vía Centro de Mando): negocio nuevo y errores nuevos ----------
-- Cada 15 minutos mira lo nuevo desde la última vez (la primera vez solo marca, no avisa de lo viejo). Un aviso por tipo y vuelta.
-- Los pagos ya avisan solos (💳 por revisar / ⚡ aprobado). La caída de una app la ve 🩺 salud diaria (GitHub) y el carrusel de servidores.
create or replace function public.cfx_alertas_revisar() returns int
language plpgsql security definer set search_path = '' as $$
declare v jsonb := (select valor from public.cfx_salud where clave = 'alertas'); h timestamptz := now(); desde timestamptz; cu jsonb := '[]';
        n int := 0; k int; t text;
begin
  if v is null or (v ->> 'desde') is null then perform public.cfx_salud_marca('alertas', jsonb_build_object('desde', h)); return 0; end if;
  desde := (v ->> 'desde')::timestamptz;
  if to_regprocedure('public.cfx_cuentas_app(text,text)') is not null then
    begin execute 'select coalesce(public.cfx_cuentas_app(''negocio'', ''''), ''[]''::jsonb)' into cu; exception when others then cu := '[]'; end;
    select count(*), min(coalesce(nullif(e ->> 'nombre', ''), e ->> 'email')) into k, t from jsonb_array_elements(cu) e
      where (e ->> 'creado')::timestamptz > desde and (e ->> 'creado')::timestamptz <= h;
    if k > 0 then perform public.cfx_al_cm('🆕 Negocio nuevo', coalesce(t, '') || case when k > 1 then ' y ' || (k - 1) || ' más' else '' end, 'negocio'); n := n + 1; end if;
  end if;
  select count(*), min(left(mensaje, 120)) into k, t from public.cfx_errores where creado > desde and creado <= h;
  if k > 0 then perform public.cfx_al_cm('🩺 ' || k || case when k = 1 then ' error nuevo' else ' errores nuevos' end, coalesce(t, ''), 'error'); n := n + 1; end if;
  perform public.cfx_salud_marca('alertas', jsonb_build_object('desde', h));
  return n;
end $$;
revoke all on function public.cfx_alertas_revisar() from public, anon, authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-alertas';
  perform cron.schedule('cfx-alertas', '*/15 * * * *', 'select public.cfx_alertas_revisar()');
exception when others then
  raise notice 'Alertas no programadas (%).', sqlerrm;
end $$;
-- ---------- Módulos enchufables (C19): se prenden y apagan desde el Centro de Mando → Mis aplicaciones → 🧩 Módulos ----------
-- Cada app dice qué módulos tiene con el gancho cfx_modulos_app() → text[] (si no lo tiene: ninguno). Por defecto quedan prendidos.
insert into public.cfx_config (clave, valor) values ('modulos', '{}') on conflict (clave) do nothing;

-- G195 🧩 CATÁLOGO = REGISTRO DE MÓDULOS (como una tienda de apps): cada módulo es una FICHA en cfx_modulos_registro y se configura en el
-- CM → Control → 🧩 Módulos (nada a mano en el código). Cada app registra sus fichas con cfx_modulo_registrar(jsonb) / cfx_modulos_fichas(...)
-- (insert … on conflict do nothing: lo que Josué editó NUNCA se pisa). Módulo nuevo (después de la migración) llega APAGADO, de pago y con el
-- precio general. precio null = general · prueba_dias null = general · premium = incluido en Premium · gratis_todos (+ gratis_hasta) = gratis
-- para todos (NUNCA precio 0) · en_packs = entra en el pack '*' · lanzamiento {"precio", "hasta", "primeros"} · precio_prox + precio_desde = 📅 programado.
create table if not exists public.cfx_modulos_registro (
  clave        text primary key check (clave ~ '^[a-z_]{2,30}$'),
  nombre       text not null default '',
  icono        text not null default '',
  detalle      text not null default '',
  orden        int not null default 100,
  prendido     boolean not null default false,
  precio       int check (precio is null or precio between 1 and 1000000),
  prueba_dias  int check (prueba_dias is null or prueba_dias between 0 and 30),
  premium      boolean not null default false,
  gratis_todos boolean not null default false,
  gratis_hasta timestamptz,
  en_packs     boolean not null default true,
  lanzamiento  jsonb,
  precio_prox  int check (precio_prox is null or precio_prox between 1 and 1000000),
  precio_desde date,
  precio_avisado timestamptz,
  recomendado  boolean not null default false,
  rubros       text[],
  creado       timestamptz not null default now(),
  editado      timestamptz
);
alter table public.cfx_modulos_registro enable row level security;
revoke all on public.cfx_modulos_registro from anon, authenticated;

-- Registra una ficha (si ya existe, no la toca). Sin nombre/detalle: los toma de la biblioteca cfx_modulos_catalogo().
-- Migración (la 1.ª vez en esta base): prendido como estaba (cfx_config 'modulos'), su precio de antes, y precio 0 → 🎁 gratis para todos.
create or replace function public.cfx_modulo_registrar(p jsonb) returns boolean
language plpgsql security definer set search_path = '' as $$
declare k text := lower(trim(coalesce(p ->> 'clave', ''))); c record; v jsonb; migrado boolean; pr int; nom text;
begin
  if k !~ '^[a-z_]{2,30}$' then raise exception 'Clave de módulo no válida: %', k; end if;
  if exists (select 1 from public.cfx_modulos_registro where clave = k) then return false; end if;
  v := coalesce((select valor from public.cfx_config where clave = 'modulos_venta'), '{}');
  migrado := coalesce(((select valor from public.cfx_config where clave = 'modulos_registro') ->> 'migrado')::boolean, false);
  begin execute 'select nombre, detalle from public.cfx_modulos_catalogo() where clave = $1' into c using k; exception when others then c := null; end;
  pr := case when (v #>> array['precios', k]) ~ '^\d+$' then (v #>> array['precios', k])::int end;
  nom := coalesce(nullif(trim(p ->> 'nombre'), ''), c.nombre, k);
  insert into public.cfx_modulos_registro (clave, nombre, icono, detalle, orden, prendido, precio, premium, gratis_todos, en_packs)
  values (k, nom, coalesce(nullif(p ->> 'icono', ''), case when nom ~ '^[^A-Za-z0-9ÁÉÍÓÚÑáéíóúñ]+ ' then split_part(nom, ' ', 1) else '' end),
          left(coalesce(nullif(trim(p ->> 'detalle'), ''), c.detalle, ''), 400), coalesce((p ->> 'orden')::int, 100),
          coalesce((p ->> 'prendido')::boolean, ((select valor from public.cfx_config where clave = 'modulos') ->> k)::boolean, not migrado),
          case when pr between 1 and 1000000 then pr end, coalesce((p ->> 'premium')::boolean, false),
          coalesce(pr = 0 and not migrado, false), coalesce((p ->> 'en_packs')::boolean, k <> 'otro_negocio'))
  on conflict (clave) do nothing;
  return true;
end $$;
-- Lo que llama cada app con su lista (en orden) y sus módulos 🌟 incluidos en Premium de fábrica. Deja marcada la migración.
create or replace function public.cfx_modulos_fichas(p_claves text[], p_premium text[] default '{}') returns int
language plpgsql security definer set search_path = '' as $$
declare k text; i int := 0; n int := 0;
begin
  foreach k in array coalesce(p_claves, '{}') loop
    i := i + 1;
    if public.cfx_modulo_registrar(jsonb_build_object('clave', k, 'orden', i * 10, 'premium', k = any(coalesce(p_premium, '{}')))) then n := n + 1; end if;
  end loop;
  insert into public.cfx_config (clave, valor) values ('modulos_registro', jsonb_build_object('migrado', true, 'desde', now()))
  on conflict (clave) do update set valor = jsonb_build_object('desde', now()) || public.cfx_config.valor || '{"migrado": true}';  -- 'desde' = la 1.ª vez
  return n;
end $$;
revoke all on function public.cfx_modulo_registrar(jsonb), public.cfx_modulos_fichas(text[], text[]) from public, anon, authenticated;

-- G195: los módulos de la app = las fichas del registro (en orden). Base sin registro todavía: el gancho viejo cfx_modulos_app().
create or replace function public.cfx_modulos_de_app() returns text[]
language plpgsql stable security definer set search_path = '' as $$
declare r text[];
begin
  if exists (select 1 from public.cfx_modulos_registro) then
    return array(select clave from public.cfx_modulos_registro order by orden, clave);
  end if;
  if to_regprocedure('public.cfx_modulos_app()') is null then return '{}'; end if;
  execute 'select public.cfx_modulos_app()' into r;
  return coalesce(r, '{}');
end $$;

create or replace function public.cfx_modulo(p_clave text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (select 1 from public.cfx_modulos_registro) then  -- G195: prendido en el registro
    return coalesce((select prendido from public.cfx_modulos_registro where clave = p_clave), false)  -- y el interruptor viejo (cfx_config) también manda si dice apagado
      and coalesce(((select valor from public.cfx_config where clave = 'modulos') ->> p_clave)::boolean, true);
  end if;
  return p_clave = any(public.cfx_modulos_de_app())
    and coalesce(((select valor from public.cfx_config where clave = 'modulos') ->> p_clave)::boolean, true);
end $$;

-- Para la app (esconde lo apagado): {"chat": true, ...}. Un negocio (o su equipo) ve lo que tiene activo (G19: módulos de pago).
create or replace function public.cfx_modulos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid());
begin
  if n is not null and coalesce((public.cfx_venta() ->> 'activo')::boolean, false) then return public.cfx_modulos_de(n); end if;
  return coalesce((select jsonb_object_agg(k, public.cfx_modulo(k)) from unnest(public.cfx_modulos_de_app()) k), '{}');
end $$;

-- Para el Centro de Mando: con nombre y para qué sirve.
create or replace function public.cfx_modulos_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('clave', k, 'nombre', coalesce(r.nombre, c.nombre, k), 'detalle', coalesce(r.detalle, c.detalle, ''),
      'activo', public.cfx_modulo(k), 'precio', public.cfx_venta_precio(k), 'nota', case when to_regprocedure('public.cfx_modulo_nota(text)') is not null then public.cfx_modulo_nota(k) end,
      'negocios', (select count(*) from public.cfx_modulos_negocio m where m.modulo = k and m.hasta > now())) order by o)
    from unnest(public.cfx_modulos_de_app()) with ordinality u(k, o)
    left join public.cfx_modulos_registro r on r.clave = k
    left join public.cfx_modulos_catalogo() c on c.clave = k), '[]');
end $$;

create or replace function public.cfx_modulo_guardar(p_clave text, p_activo boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if not coalesce(p_clave = any(public.cfx_modulos_de_app()), false) then raise exception 'Esta app no tiene ese módulo'; end if;
  insert into public.cfx_config (clave, valor) values ('modulos', jsonb_build_object(p_clave, coalesce(p_activo, true)))
  on conflict (clave) do update set valor = public.cfx_config.valor || excluded.valor;
  update public.cfx_modulos_registro set prendido = coalesce(p_activo, true), editado = now() where clave = p_clave;  -- G195
  perform public.cfx_anotar('módulo', p_clave || case when coalesce(p_activo, true) then ' prendido' else ' apagado' end);
  return public.cfx_modulos_admin();
end $$;

revoke all on function public.cfx_modulos_de_app(), public.cfx_modulo(text) from public, anon, authenticated;
revoke all on function public.cfx_modulos(), public.cfx_modulos_admin(), public.cfx_modulo_guardar(text, boolean) from public, anon;
grant execute on function public.cfx_modulos() to anon, authenticated;
grant execute on function public.cfx_modulos_admin(), public.cfx_modulo_guardar(text, boolean) to authenticated;
-- ---------- Módulos de pago por negocio (G19) ----------
-- Cada negocio compra (o prueba 7 días) los módulos que quiere, sea Free o Premium. Se venden sueltos o en packs
-- (Básico, Crecer, Completo). Si "Vender módulos" está apagado en esta app (Centro de Mando → Apps → 🧩), todo sigue como antes:
-- el módulo prendido sirve a todos. Precio 0 = incluido gratis para todos.
-- Gancho opcional de la app: cfx_negocio_cuenta(uuid) → el negocio de esa cuenta (dueño o su equipo); null = no es negocio.
--                            cfx_es_premium(uuid) → si el negocio tiene Premium (descuento en módulos).
create table if not exists public.cfx_modulos_negocio (
  negocio uuid not null,
  modulo  text not null check (modulo ~ '^[a-z_]{2,30}$'),
  hasta   timestamptz not null,
  origen  text not null default 'pago' check (origen in ('prueba', 'pago', 'regalo')),
  avisado timestamptz,
  creado  timestamptz not null default now(),
  primary key (negocio, modulo)
);
create index if not exists cfx_modulos_negocio_hasta_idx on public.cfx_modulos_negocio (hasta);
create table if not exists public.cfx_modulos_pruebas (
  negocio uuid not null,
  item    text not null,
  creado  timestamptz not null default now(),
  primary key (negocio, item)
);
-- G195 🧾 DERECHOS: cada módulo de cada negocio con su ORIGEN y su fecha (hasta = 'infinity' → para siempre, solo regalo).
-- Al vencer un regalo, oferta o prueba el módulo se apaga solo (los datos quedan). Con 🔁 renovación automática: precio_congelado y
-- 3 días de gracia si el cobro falla. Cada alta, cambio o quita queda en cfx_modulos_historial (quién, cuándo, por qué).
alter table public.cfx_modulos_negocio drop constraint if exists cfx_modulos_negocio_origen_check;
alter table public.cfx_modulos_negocio add constraint cfx_modulos_negocio_origen_check
  check (origen in ('prueba', 'pago', 'regalo', 'campana', 'cupon', 'transicion', 'referido'));
alter table public.cfx_modulos_negocio add column if not exists precio_congelado int;
alter table public.cfx_modulos_negocio add column if not exists renovacion_auto boolean not null default false;
alter table public.cfx_modulos_negocio add column if not exists nota text;
alter table public.cfx_modulos_negocio add column if not exists quien text;
alter table public.cfx_modulos_negocio add column if not exists aviso_falla timestamptz;
create table if not exists public.cfx_modulos_historial (
  id      bigserial primary key,
  negocio uuid not null,
  modulo  text not null,
  accion  text not null check (accion in ('alta', 'cambio', 'quita')),
  origen  text,
  hasta   timestamptz,
  antes   timestamptz,
  quien   text,
  motivo  text,
  creado  timestamptz not null default now()
);
create index if not exists cfx_modulos_historial_neg_idx on public.cfx_modulos_historial (negocio, creado desc);
alter table public.cfx_modulos_historial enable row level security;
revoke all on public.cfx_modulos_historial from anon, authenticated;
-- Quién y por qué (lo fija cada función con set_config('cfx.quien' / 'cfx.motivo', …, true); si no, la cuenta que llama o 'sistema').
create or replace function public.cfx_modulos_historial_t() returns trigger
language plpgsql security definer set search_path = '' as $$
declare q text; mo text;
begin
  if tg_op = 'UPDATE' and new.hasta is not distinct from old.hasta and new.origen is not distinct from old.origen then return new; end if;
  q := coalesce(nullif(current_setting('cfx.quien', true), ''), (select u.email from auth.users u where u.id = auth.uid()), 'sistema');
  mo := nullif(current_setting('cfx.motivo', true), '');
  if tg_op = 'DELETE' then
    insert into public.cfx_modulos_historial (negocio, modulo, accion, origen, hasta, antes, quien, motivo) values (old.negocio, old.modulo, 'quita', old.origen, null, old.hasta, left(q, 120), left(mo, 200));
    return old;
  end if;
  insert into public.cfx_modulos_historial (negocio, modulo, accion, origen, hasta, antes, quien, motivo)
  values (new.negocio, new.modulo, case when tg_op = 'INSERT' then 'alta' else 'cambio' end, new.origen, new.hasta, case when tg_op = 'UPDATE' then old.hasta end, left(q, 120), left(coalesce(mo, new.nota), 200));
  return new;
end $$;
drop trigger if exists cfx_modulos_historial_t on public.cfx_modulos_negocio;
create trigger cfx_modulos_historial_t after insert or update or delete on public.cfx_modulos_negocio for each row execute function public.cfx_modulos_historial_t();
revoke all on function public.cfx_modulos_historial_t() from public, anon, authenticated;
alter table public.cfx_modulos_negocio enable row level security;
alter table public.cfx_modulos_pruebas enable row level security;
revoke all on public.cfx_modulos_negocio, public.cfx_modulos_pruebas from anon, authenticated;

-- Precios en pesos al mes. Anual = 10 meses (2 de regalo). Premium paga 20 % menos en módulos y packs.
insert into public.cfx_config (clave, valor) values ('modulos_venta', jsonb_build_object(
  'activo', false, 'prueba_dias', 7, 'descuento_premium', 20, 'anual_meses', 10, 'precio', 990, 'precios', '{}'::jsonb, 'links', '{}'::jsonb,
  'packs', jsonb_build_object(
    'basico',   jsonb_build_object('nombre', '🌱 Básico',   'detalle', 'Para que vuelvan a comprarte', 'precio', 1990, 'modulos', jsonb_build_array('cupones', 'sellos', 'calificaciones')),
    'crecer',   jsonb_build_object('nombre', '🚀 Crecer',   'detalle', 'Vende más todos los días', 'precio', 2990, 'destacado', true,
                                   'modulos', jsonb_build_array('cupones', 'sellos', 'calificaciones', 'chat', 'carrito', 'redes', 'estadisticas')),
    'completo', jsonb_build_object('nombre', '💎 Completo', 'detalle', 'Todos los módulos, también los nuevos', 'precio', 3990, 'modulos', '*'))))
on conflict (clave) do nothing;

-- Nombre y para qué sirve cada módulo (lo usan el Centro de Mando y la pantalla 🧩 Módulos del negocio).
create or replace function public.cfx_modulos_catalogo() returns table (clave text, nombre text, detalle text)
language sql immutable as $$
  values ('chat', '💬 Chat', 'Conversa con tus clientes dentro de la app, con límites contra el spam.'),
         ('calificaciones', '⭐ Calificaciones', 'Tus clientes te califican y tú a ellos: más confianza para comprar.'),
         ('cupones', '🏷️ Cupones', 'Crea códigos de descuento para tus clientes.'),
         ('sellos', '🎟️ Tarjeta de sellos', 'Cada compra suma un sello; al completar la meta, premio.'),
         ('carrito', '🛒 Recordar carrito', 'Si un cliente deja productos en el carrito, al día siguiente le llega un aviso.'),
         ('analisis', '🔎 Para vender más', 'Cada noche: clientes en riesgo, productos quietos, stock que se acaba y grupos de clientes.'),
         ('estadisticas', '📈 Estadísticas', 'Ventas, productos que más dejan y gráficos en vivo.'),
         ('equipo', '🧑‍🍳 Mi equipo', 'Suma vendedores y bodega con su propia cuenta y permisos.'),
         ('campanas', '📣 Campañas automáticas', 'Mensajes automáticos a tus clientes: ofertas, cumpleaños y los que hace tiempo no vuelven.'),
         ('redes', '📲 Vender en redes', 'Pedir por WhatsApp, catálogo para Google e Instagram.'),
         ('webhooks', '🔗 Avisos a tu sistema', 'Cada pedido llega firmado a tu sistema o planilla (webhooks).'),
         ('medicion', '📊 Medir anuncios', 'Meta Pixel y Google Analytics en tu tienda: mide qué anuncio te trae ventas.'),
         ('dominio', '🌐 Dominio propio', 'Tu tienda en tu dirección (mitienda.cl) en vez del link de Despega Pyme.'),
         ('reservas', '📅 Reservas', 'Agenda en línea para tus clientes.'),
         ('recordatorios', '⏰ Recordatorios', 'Avisos automáticos antes de cada cita o vencimiento.'),
         -- G53: módulos de agenda (Barbería primero; sirven para cualquier app con reservas).
         ('antifalta', '💳 Anti-falta', 'Abono obligatorio y bloqueo automático para los clientes que reservan y no llegan.'),
         ('espera', '⏳ Lista de espera', 'Si no hay horas, el cliente se anota y le avisamos apenas se libere una.'),
         ('resenas', '⭐ Reseñas en Google', 'Al cliente feliz le pedimos su reseña en Google: más gente te encuentra.'),
         ('portafolio', '🖼️ Portafolio', 'Fotos de tus mejores trabajos en tu página de reservas.'),
         ('giftcards', '🎁 Gift cards', 'Vende tarjetas de regalo con código para canjear en tu negocio.'),
         ('membresia', '🔁 Membresía', 'Plan mensual para tus clientes (ej. 4 cortes al mes): plata segura cada mes.'),
         ('productos', '🛍️ Productos y stock', 'Vende productos en la caja y lleva su stock.'),
         ('agenda_redes', '🤖 Reservas por WhatsApp e Instagram', 'Link y respuestas listas para que reserven desde tus redes.'),
         -- G59: módulos de taller (BiciTaller primero; sirven para cualquier app con órdenes de trabajo).
         ('presupuesto', '✅ Presupuesto por link', 'El cliente aprueba o rechaza cada arreglo desde su celular: sin llamadas ni reclamos.'),
         ('aviso_lista', '🔔 Aviso "bici lista"', 'Al dejarla lista, el cliente recibe el aviso por WhatsApp con el total y el link; si no la retira, se lo recordamos.'),
         ('mantencion', '⏰ Recordatorio de mantención', 'Cada X meses le avisamos al cliente que le toca mantención: vuelve solo.'),
         ('stock', '📦 Repuestos y stock', 'Stock de repuestos que baja solo con cada orden y pedido a tu proveedor por WhatsApp con un toque.'),
         ('certificadas', '🏷️ Bicis usadas certificadas', 'Vende bicis usadas con informe de 50 puntos, fotos y garantía: se publican en tu página y te escriben por WhatsApp.'),
         ('tradein', '🔄 Parte de pago', 'Calculadora: cuánto ofrecer por la bici usada del cliente para que se lleve una nueva o un arreglo.'),
         ('pasaporte', '🪪 Pasaporte de la bici', 'Sticker QR para el cuadro: historial de mantenciones, dueño y aviso de robo. Quien la escanea sabe si es robada.'),
         ('domicilio', '🚐 Mecánico a domicilio', 'El cliente reserva con su dirección (+ recargo de visita); armas la ruta del día y le avisas “Voy en camino”.'),
         ('garantias', '🛡️ Garantías', 'Garantía del trabajo, repuestos o bici usada, con vencimiento: el cliente la ve en su link y la usa en 1 toque.'),
         ('plan_mant', '🔁 Plan de mantención', 'Tus clientes pagan al mes y tienen visitas incluidas y descuento: plata segura cada mes y vuelven siempre.'),
         -- G94: módulos de cobranza (Billetera primero).
         ('acuerdo', '📝 Acuerdo de pago firmado', 'Armas un plan de pago y el cliente lo acepta desde su link con su nombre: queda firmado, con fecha y calendario.'),
         ('contador', '🧮 Link para el contador', 'Un link de solo lectura con ventas, gastos y cobros del mes y su planilla: sin mandar pantallazos.'),
         ('escalonado', '📈 Cobranza escalonada', 'El mensaje de cobro sube de tono solo según los días de atraso: amable → neutral → firme, respetando la ley.'),
         ('gastos_fijos', '🔁 Gastos fijos automáticos', 'Arriendo, luz o sueldos se anotan solos cada mes en tu caja, el día que elijas.'),
         -- G94: módulos de estacionamientos (Estaciona primero).
         ('destacar', '⭐ Destacado en el mapa', 'Tus estacionamientos salen primero y resaltados en el mapa y la lista: más reservas.'),
         ('acceso', '🔑 Control de acceso con QR', 'Cada reserva trae su pase QR: lo escaneas al entrar y salir y ves si está vigente y su patente.'),
         ('descuentos', '🏷️ Descuento por estadía larga', 'Premia a quien reserva más tiempo: un % menos desde las horas, días o meses que elijas.'),
         ('ganancias', '📊 Ganancias y ocupación', 'Cuánto ganaste por mes, ocupación de cada lugar, mejores días y planilla para Excel.'),
         -- G96: módulos de tienda (Despega primero).
         ('suscripciones', '🔁 Compras recurrentes', 'Lo que tu cliente compra fijo (café, un corte, la mantención…) cada semana, mes o año: le avisamos antes, se crea solo y se cobra (también automático con tarjeta).'),
         ('proveedores', '📦 Stock mínimo y proveedores', 'Te avisa cuando un producto baja de su mínimo y arma el pedido a tu proveedor por WhatsApp con un toque.'),
         -- G96 b: 🏬 sucursales (Despega) y 📣 promos en la app de tus clientes (Despega, Barbería, BiciTaller).
         ('sucursales', '🏬 Sucursales y bodegas', 'Stock separado por local o bodega: vendes en la Caja desde cada sucursal y mueves mercadería entre ellas.'),
         ('promos', '📣 Promo destacada', 'Al abrir la app, tus clientes ven tu oferta en una tarjeta con foto y botón (además de tus ofertas de siempre). Ves cuántos la vieron y la tocaron.'),
         -- G101: 🛒 Mercado Libre (Despega).
         ('mercadolibre', '🛒 Mercado Libre', 'Une tus productos con tus publicaciones de Mercado Libre: vendes allá y se descuenta aquí; cambias el stock aquí y se actualiza allá.'),
         -- G102: 🚚 Courier Chilexpress (Despega).
         ('courier', '🚚 Courier Chilexpress', 'Cotiza el envío y saca la etiqueta de Chilexpress desde el pedido: el código de seguimiento le llega solo a tu cliente.'),
         -- G104: más módulos de cobranza (Billetera).
         ('cuentas_pagar', '📤 Cuentas por pagar', 'Lo que debes a tus proveedores con su vencimiento: te avisamos antes y al pagar queda como gasto en tu caja.'),
         ('cierre_caja', '💵 Caja: abrir y cerrar', 'Abres la caja con tu efectivo y al cerrar cuentas: ves al tiro si cuadra, sobra o falta. Luego la abres otra vez. Queda el historial.'),  -- G198 #20: caja universal (sql/caja.sql)
         ('aviso_vence', '🔔 Aviso de vencimiento automático', 'El día antes y el día que vence, a tu cliente le llega el aviso en su celular con su saldo y link para pagar. Solo, respetando la ley.'),
         -- G104: más módulos de estacionamientos (Estaciona).
         ('tarifas', '🌙 Tarifa fin de semana y noche', 'Cobra distinto el sábado, domingo y de noche: un % más (o menos) que se calcula solo al reservar.'),
         ('frecuentes', '🔁 Clientes frecuentes', 'Ve quién te arrienda más y prémialo solo: un % menos desde su reserva número N. Vuelven siempre.'),
         ('calendario', '📅 Cerrar fechas', 'Cierra días por vacaciones o uso propio: nadie puede reservar esas fechas y la ficha lo muestra.'),
         ('avisame', '🔔 Lista de espera', 'Si tu lugar está ocupado, la gente se anota y le avisamos apenas lo marques disponible: no pierdes al próximo cliente.'),
         -- G112 d: 🎬 Estudio de contenido (las 5 apps con negocios; mismo motor del Centro de Mando, sin IA de pago).
         ('estudio', '🎬 Estudio de contenido', 'Ideas para TikTok, Instagram y Facebook con gancho, guión, copy y hashtags listos para copiar. Arma tu semana y aprende de TUS métricas qué funciona.'),
         -- G164 b: 📱 equipos extra (no es un módulo de la app: se vende por cantidad, 'equipos_N'; núcleo sql/equipos.sql).
         -- G188: 🔀 otro negocio con el mismo correo (Barbería: barbería + spa). Plan y módulos se comparten; se vende aparte (no entra en el pack '*').
         ('otro_negocio', '🔀 Barbería + Spa', 'Abre tu spa (o tu barbería) con el mismo correo: tu Premium y TODOS tus módulos sirven para los dos, sin pagarlos dos veces.'),
         ('equipos', '📱 Equipos extra', 'Más celulares, tablets o computadores conectados a la vez con cada cuenta de tu negocio.')
$$;

-- G164 b · 📱 Equipos extra a la venta: el producto 'equipos_N' = N equipos más (1 a 20) para cada cuenta del negocio.
-- Precio por equipo al mes y si se vende: cfx_config 'equipos' (precio, venta; CM → Control → 📱 Equipos). No depende de "Vender módulos".
create or replace function public.cfx_equipos_n(p_item text) returns int
language sql immutable as $$ select case when p_item ~ '^equipos_([1-9]|1[0-9]|20)$' then substr(p_item, 9)::int end $$;
create or replace function public.cfx_equipos_precio() returns int
language sql stable security definer set search_path = '' as $$
  select greatest(0, least(1000000, coalesce(((select valor from public.cfx_config where clave = 'equipos') ->> 'precio')::int, 500)))
$$;
create or replace function public.cfx_equipos_venta_on() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(((select valor from public.cfx_config where clave = 'equipos') ->> 'venta')::boolean, true) and public.cfx_equipos_precio() > 0
$$;

create or replace function public.cfx_venta() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((select valor from public.cfx_config where clave = 'modulos_venta'), '{}'::jsonb)
$$;
-- G195: precio de LISTA al mes de un módulo (sin descuentos): 📅 programado ya vigente > el suyo > el general. Base sin registro: como antes.
create or replace function public.cfx_modulo_lista(p_modulo text) returns int
language plpgsql stable security definer set search_path = '' as $$
declare r public.cfx_modulos_registro; v jsonb := public.cfx_venta();
begin
  select * into r from public.cfx_modulos_registro where clave = p_modulo;
  if r.clave is null then return coalesce((v #>> array['precios', p_modulo])::int, (v ->> 'precio')::int, 0); end if;
  return coalesce(case when r.precio_prox is not null and r.precio_desde <= (now() at time zone 'America/Santiago')::date then r.precio_prox end,
                  r.precio, nullif((v ->> 'precio')::int, 0), 990);
end $$;
-- G195: 🎁 gratis para todos (con fecha opcional). Nunca es "precio 0". Base sin registro: precio 0 como antes.
create or replace function public.cfx_modulo_gratis(p_modulo text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r public.cfx_modulos_registro;
begin
  select * into r from public.cfx_modulos_registro where clave = p_modulo;
  if r.clave is null then return coalesce((public.cfx_venta() #>> array['precios', p_modulo])::int = 0, false); end if;
  return r.gratis_todos and (r.gratis_hasta is null or r.gratis_hasta > now());
end $$;
-- Precio al mes de un módulo o pack (lista, sin descuentos).
create or replace function public.cfx_venta_precio(p_item text) returns int
language sql stable security definer set search_path = '' as $$
  select case when public.cfx_equipos_n(p_item) is not null then public.cfx_equipos_n(p_item) * public.cfx_equipos_precio()  -- G164 b
    else coalesce((v #>> array['packs', p_item, 'precio'])::int, public.cfx_modulo_lista(p_item)) end
  from (select public.cfx_venta() v) x
$$;
-- ¿Está prendida la venta de módulos en esta app? (si no, todo funciona como antes del G19)
create or replace function public.cfx_venta_on() returns boolean
language sql stable security definer set search_path = '' as $$ select coalesce((public.cfx_venta() ->> 'activo')::boolean, false) $$;
-- ¿Este módulo se vende aparte en esta app? (venta prendida y no es 🎁 gratis para todos)
create or replace function public.cfx_venta_activa(p_modulo text) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.cfx_venta_on() and p_modulo = any(public.cfx_modulos_de_app()) and not public.cfx_modulo_gratis(p_modulo) and public.cfx_venta_precio(p_modulo) > 0
$$;
-- G163 🧩 ¿El módulo FUNCIONA hoy en esta app? Gancho opcional de cada app: cfx_modulo_listo_app(clave) → null = funciona ·
-- texto = por qué todavía no (ej. falta que CodeFix active algo). Con nota: se ve DESHABILITADO con esa nota, no se vende ni se prueba;
-- lo que el negocio ya tiene activo sigue a la vista (🛡️ nada se oculta). Nunca lanza error (si el gancho falla, cuenta como que funciona).
create or replace function public.cfx_modulo_nota(p_modulo text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare r text;
begin
  if to_regprocedure('public.cfx_modulo_listo_app(text)') is null then return null; end if;
  execute 'select public.cfx_modulo_listo_app($1)' into r using p_modulo;
  return nullif(trim(r), '');
exception when others then return null;
end $$;
-- Módulos que trae un pack ('*' = todos los de la app) o el módulo mismo.
create or replace function public.cfx_venta_modulos(p_item text) returns text[]
language plpgsql stable security definer set search_path = '' as $$
declare p jsonb := public.cfx_venta() #> array['packs', p_item];
begin
  if public.cfx_equipos_n(p_item) is not null then return case when public.cfx_equipos_venta_on() then array['equipos'] else '{}'::text[] end; end if;  -- G164 b
  if p is null then return case when p_item = any(public.cfx_modulos_de_app()) then array[p_item] else '{}'::text[] end; end if;
  if p ->> 'modulos' = '*' then  -- G188: otro negocio se compra aparte · G195: los que tienen "en packs" en su ficha
    if exists (select 1 from public.cfx_modulos_registro) then return array(select clave from public.cfx_modulos_registro where en_packs order by orden, clave); end if;
    return array_remove(public.cfx_modulos_de_app(), 'otro_negocio');
  end if;
  return array(select x from jsonb_array_elements_text(coalesce(p -> 'modulos', '[]')) x where x = any(public.cfx_modulos_de_app()));
end $$;
-- ¿Se puede pagar este producto? Módulo o pack con "Vender módulos" prendido, o 📱 equipos extra con su venta prendida (G164 b).
create or replace function public.cfx_venta_item_ok(p_item text) returns boolean
language sql stable security definer set search_path = '' as $$
  select case when public.cfx_equipos_n(p_item) is not null then public.cfx_equipos_venta_on() and cardinality(public.cfx_modulos_de_app()) > 0  -- CM: sin módulos
    else public.cfx_venta_on() and cardinality(public.cfx_venta_modulos(p_item)) > 0 end
$$;

-- G74 b · 🎁 Campaña de lanzamiento: {"modulos": [...], "meses": 3, "hasta": "AAAA-MM-DD"} en cfx_venta() -> 'campana'.
-- Activa hasta el día "hasta" incluido (hora de Chile): sin cron, se apaga sola al pasar la fecha.
-- Módulo o pack que NO se puede vender/probar ahora (null = se puede). Un pack se vende si al menos uno de sus módulos funciona.
create or replace function public.cfx_modulo_pronto(p_item text) returns text
language sql stable security definer set search_path = '' as $$
  select case when not exists (select 1 from unnest(public.cfx_venta_modulos(p_item)) k where public.cfx_modulo_nota(k) is null)
    then (select public.cfx_modulo_nota(k) from unnest(public.cfx_venta_modulos(p_item)) k limit 1) end
$$;
create or replace function public.cfx_campana() returns jsonb
language sql stable security definer set search_path = '' as $$
  select case when public.cfx_venta_on() and jsonb_typeof(c) = 'object' and (c ->> 'hasta') ~ '^\d{4}-\d{2}-\d{2}$'
    and (c ->> 'hasta')::date >= (now() at time zone 'America/Santiago')::date and coalesce((c ->> 'meses')::int, 0) between 1 and 12
    and jsonb_typeof(c -> 'modulos') = 'array' and jsonb_array_length(c -> 'modulos') > 0 then c end
  from (select public.cfx_venta() -> 'campana' c) x
$$;
create or replace function public.cfx_negocio_cuenta(p_cuenta uuid) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare n uuid;
begin
  if p_cuenta is null then return null; end if;
  if to_regprocedure('public.cfx_negocio_de_cuenta(uuid)') is not null then execute 'select public.cfx_negocio_de_cuenta($1)' into n using p_cuenta;
  elsif to_regprocedure('public.cfx_analisis_negocio(uuid)') is not null then execute 'select public.cfx_analisis_negocio($1)' into n using p_cuenta;
  else n := p_cuenta; end if;
  return n;
end $$;
-- G95: la cuenta del dueño de un negocio. Gancho opcional de la app: cfx_negocio_dueno_app(uuid) → uuid (Billetera: el negocio no es la cuenta).
create or replace function public.cfx_negocio_dueno(p_negocio uuid) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare d uuid;
begin
  if p_negocio is null then return null; end if;
  if to_regprocedure('public.cfx_negocio_dueno_app(uuid)') is not null then execute 'select public.cfx_negocio_dueno_app($1)' into d using p_negocio; return d; end if;
  return p_negocio;
end $$;
create or replace function public.cfx_negocio_premium(p_negocio uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r boolean;
begin
  if p_negocio is null or to_regprocedure('public.cfx_es_premium(uuid)') is null then return false; end if;
  execute 'select public.cfx_es_premium($1)' into r using p_negocio;
  return coalesce(r, false);
end $$;
-- G53: ¿el plan del negocio ya trae este módulo? G195: ⭐ "Incluido en Premium" de la ficha (CM) y el negocio es Premium.
-- Gancho opcional de cada app (compatibilidad): cfx_modulo_plan_app(text, uuid) → boolean.
create or replace function public.cfx_modulo_plan(p_modulo text, p_negocio uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r boolean;
begin
  if p_negocio is null then return false; end if;
  if exists (select 1 from public.cfx_modulos_registro g where g.clave = p_modulo and g.premium) and public.cfx_negocio_premium(p_negocio) then return true; end if;
  if to_regprocedure('public.cfx_modulo_plan_app(text,uuid)') is null then return false; end if;
  execute 'select public.cfx_modulo_plan_app($1, $2)' into r using p_modulo, p_negocio;
  return coalesce(r, false);
end $$;

-- G195 · UNA sola regla de acceso: prendido y (venta apagada = como antes · 🎁 gratis para todos vigente · ⭐ incluido en Premium y el
-- negocio es Premium · derecho vigente: pago, prueba, regalo, campaña, cupón, transición o referido; con 🔁 renovación automática,
-- 3 días de gracia si el cobro falló).
create or replace function public.cfx_modulo_derecho(p_modulo text, p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cfx_modulos_negocio m where m.negocio = p_negocio and m.modulo = p_modulo
    and (m.hasta > now() or (m.renovacion_auto and m.hasta > now() - make_interval(days => greatest(0, least(10, coalesce((public.cfx_venta() ->> 'gracia_dias')::int, 3)))))))
$$;
create or replace function public.cfx_modulo_de(p_modulo text, p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.cfx_modulo(p_modulo) and (not public.cfx_venta_activa(p_modulo)
    or public.cfx_modulo_derecho(p_modulo, p_negocio) or public.cfx_modulo_plan(p_modulo, p_negocio))
$$;
create or replace function public.cfx_modulo_mio(p_modulo text) returns boolean
language sql stable security definer set search_path = '' as $$ select public.cfx_modulo_de(p_modulo, public.cfx_negocio_cuenta(auth.uid())) $$;

-- Lo que puede usar cada negocio: {"chat": true, ...}. Para una tienda que ve un cliente.
create or replace function public.cfx_modulos_de(p_negocio uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((select jsonb_object_agg(k, public.cfx_modulo_de(k, p_negocio)) from unnest(public.cfx_modulos_de_app()) k), '{}')
$$;

-- Activa (o alarga) los módulos de un item por N días; N <= 0 los quita. Devuelve hasta cuándo.
-- G198 #6 💎 ¿Este pack trae ⭐ Premium gratis? El de todos los módulos ('*') sí, salvo "premium": false en su config; otro pack solo con "premium": true.
create or replace function public.cfx_pack_premium(p_item text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((p ->> 'premium')::boolean, p ->> 'modulos' = '*', false) from (select public.cfx_venta() #> array['packs', p_item] p) x
$$;
revoke all on function public.cfx_pack_premium(text) from public, anon, authenticated;
create or replace function public.cfx_modulos_dar(p_negocio uuid, p_item text, p_dias int, p_origen text default 'pago') returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare k text; h timestamptz; mx timestamptz;
begin
  if p_negocio is not null and public.cfx_equipos_n(p_item) is not null then  -- G164 b: 📱 N equipos más (núcleo sql/equipos.sql)
    return public.cfx_equipos_sumar(p_negocio, public.cfx_equipos_n(p_item), p_dias, p_origen);
  end if;
  if p_negocio is null or cardinality(public.cfx_venta_modulos(p_item)) = 0 then raise exception 'Módulo no válido'; end if;
  foreach k in array public.cfx_venta_modulos(p_item) loop
    if coalesce(p_dias, 0) <= 0 then delete from public.cfx_modulos_negocio where negocio = p_negocio and modulo = k; continue; end if;
    -- G195: 🔁 si tiene renovación automática viva de este producto, queda marcada (precio congelado + 3 días de gracia).
    insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen, renovacion_auto, precio_congelado)
    select p_negocio, k, case when p_dias >= 36500 then 'infinity'::timestamptz else now() + make_interval(days => p_dias) end, p_origen,
           s.id is not null, s.monto
    from (select 1) z left join lateral (select x.id, case when x.periodo = 'anual' then round(x.monto / greatest(1, least(12, coalesce((public.cfx_venta() ->> 'anual_meses')::int, 10))))::int else x.monto end monto
      from public.cfx_mp_subs x where x.cuenta = public.cfx_negocio_dueno(p_negocio) and x.estado = 'activa' and p_origen = 'pago' and x.producto is not null
        and k = any(public.cfx_venta_modulos(x.producto)) order by x.created_at desc limit 1) s on true
    on conflict (negocio, modulo) do update set hasta = case when p_dias >= 36500 then 'infinity'::timestamptz else greatest(m.hasta, now()) + make_interval(days => p_dias) end,
      origen = case when excluded.origen = 'prueba' then m.origen else excluded.origen end, avisado = null, aviso_falla = null,
      renovacion_auto = case when excluded.origen = 'pago' then excluded.renovacion_auto else m.renovacion_auto end,
      precio_congelado = case when excluded.origen = 'pago' then excluded.precio_congelado else m.precio_congelado end
    returning hasta into h;
    mx := greatest(mx, h);
  end loop;
  -- G198 #6 💎 El pack con TODOS los módulos (o con "premium": true) PAGADO trae ⭐ Premium gratis por los mismos días (gancho cfx_dar_premium de la app).
  if p_origen = 'pago' and coalesce(p_dias, 0) > 0 and public.cfx_pack_premium(p_item) and to_regprocedure('public.cfx_dar_premium(uuid,text,integer)') is not null then
    begin
      perform public.cfx_dar_premium(public.cfx_negocio_dueno(p_negocio), 'negocio', least(p_dias, 3660));
      perform public.cfx_anotar('premium', '💎 pack ' || p_item || ' → Premium ' || least(p_dias, 3660) || ' días · ' || p_negocio);
    exception when others then raise notice 'Pack con Premium: no se pudo dar Premium (%)', sqlerrm;
    end;
  end if;
  return mx;
end $$;


-- ¿Este negocio puede activar gratis este módulo con la campaña? (una vez por módulo)
create or replace function public.cfx_campana_puede(p_modulo text, p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_negocio is not null and public.cfx_campana() is not null and public.cfx_campana() -> 'modulos' ? p_modulo
    and public.cfx_modulo(p_modulo) and public.cfx_venta_activa(p_modulo) and not public.cfx_modulo_plan(p_modulo, p_negocio)
    and not exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = p_negocio and p.item = 'campana:' || p_modulo)
$$;

-- Pantalla 🧩 Módulos del negocio (G195): ✅ Incluidos · 🧩 Tuyos (hasta cuándo y por qué) · 🛒 Disponibles. Precio = el de ESTE negocio
-- (cfx_modulo_precio_neg: lanzamiento, Premium, oferta o cantidad), ⭐ Más vendido y Recomendado para ti.
create or replace function public.cfx_modulos_tienda() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta(); n uuid := public.cfx_negocio_cuenta(auth.uid()); dn uuid; pre boolean; d int; am int; top text[]; rub text;
begin
  if n is null then raise exception 'Solo para negocios'; end if;
  dn := public.cfx_negocio_dueno(n);
  pre := public.cfx_negocio_premium(n);
  d := case when pre then greatest(0, least(90, coalesce((v ->> 'descuento_premium')::int, 0))) else 0 end;
  am := greatest(1, least(12, coalesce((v ->> 'anual_meses')::int, 10)));
  top := array(select m.modulo from public.cfx_modulos_negocio m where m.origen = 'pago' and m.hasta > now() and m.modulo = any(public.cfx_modulos_de_app())
               group by m.modulo order by count(*) desc limit 3);
  if to_regprocedure('public.cfx_negocio_rubro_app(uuid)') is not null then
    begin execute 'select public.cfx_negocio_rubro_app($1)' into rub using n; exception when others then rub := null; end;
  end if;
  return jsonb_build_object('activo', coalesce((v ->> 'activo')::boolean, false), 'premium', pre, 'descuento', d, 'anual_meses', am,
    'descuento_pro', case when pre then 0 else greatest(0, least(90, coalesce((v ->> 'descuento_premium')::int, 0))) end,
    'prueba_dias', coalesce((v ->> 'prueba_dias')::int, 7), 'dueno', dn = auth.uid(),
    'campana', (select jsonb_build_object('meses', (c ->> 'meses')::int, 'hasta', c ->> 'hasta') from (select public.cfx_campana() c) x where c is not null),
    'prueba_pack', exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and p.item like 'pack:%') or public.cfx_prueba_usada(dn, 'pack'),  -- G95: por correo
    'cantidad', case when jsonb_typeof(v -> 'cantidad') = 'array' then v -> 'cantidad' else '[]' end,
    'cupones', exists (select 1 from public.cfx_modulos_cupones c where c.activo and (c.hasta is null or c.hasta >= public.cfx_modulos_hoy())),
    'retener', coalesce((v ->> 'retener_meses')::int, 0) > 0,
    'ofertas', coalesce((select jsonb_agg(jsonb_build_object('nombre', o.nombre, 'tipo', o.tipo, 'valor', o.valor, 'hasta', o.hasta, 'items', o.items) order by o.hasta)
      from public.cfx_modulos_ofertas o where o.activo and public.cfx_modulos_hoy() between o.desde and o.hasta and public.cfx_modulo_segmento_ok(o.segmento, o.nuevos_dias, o.negocios, n)), '[]'),
    'modulos', coalesce((select jsonb_agg(jsonb_build_object('clave', k, 'nombre', coalesce(r.nombre, c.nombre, k), 'detalle', coalesce(r.detalle, c.detalle, ''), 'icono', r.icono,
        'precio', (q.pn ->> 'precio')::int, 'lista', (q.pn ->> 'lista')::int, 'base', (q.pn ->> 'base')::int, 'oferta', q.pn -> 'oferta', 'cantidad_pct', q.pn -> 'cantidad',
        'lanzamiento', q.pn -> 'lanzamiento', 'vende', q.vende, 'activo', q.activo, 'plan', q.plan, 'con_premium', coalesce(r.premium, false),
        'hasta', m.hasta, 'siempre', m.hasta = 'infinity'::timestamptz, 'origen', m.origen, 'renovacion', coalesce(m.renovacion_auto, false), 'congelado', m.precio_congelado,
        'por_que', m.nota, 'gracia', m.hasta <= now() and q.derecho,
        'grupo', case when not q.vende or q.plan then 'incluido' when q.derecho then 'tuyo' else 'disponible' end,
        'regalo', public.cfx_campana_puede(k, n) or q.om is not null,
        'regalo_meses', coalesce((q.om ->> 'meses')::int, case when public.cfx_campana_puede(k, n) then (public.cfx_campana() ->> 'meses')::int end),
        'regalo_hasta', coalesce(q.om ->> 'hasta', case when public.cfx_campana_puede(k, n) then public.cfx_campana() ->> 'hasta' end),
        'prueba_usada', exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and p.item = k) or public.cfx_prueba_usada(dn, k),
        'prueba_dias', coalesce(r.prueba_dias, (v ->> 'prueba_dias')::int, 7),
        'top', k = any(top), 'recomendado', not q.activo and (coalesce(r.recomendado, false) or (rub is not null and lower(rub) = any(coalesce(r.rubros, '{}')))
          or (m.hasta is not null and m.hasta <= now())),
        'nuevo', r.creado > now() - interval '30 days' and r.creado > coalesce((select (g.valor ->> 'desde')::timestamptz from public.cfx_config g where g.clave = 'modulos_registro'), now()) + interval '1 minute',
        'links', v #> array['links', k], 'nota', public.cfx_modulo_nota(k)) order by u.o)
      from unnest(public.cfx_modulos_de_app()) with ordinality u(k, o)
      left join public.cfx_modulos_registro r on r.clave = k
      left join public.cfx_modulos_catalogo() c on c.clave = k
      left join public.cfx_modulos_negocio m on m.negocio = n and m.modulo = k
      cross join lateral (select public.cfx_modulo_precio_neg(k, n, null) pn, public.cfx_venta_activa(k) vende, public.cfx_modulo_de(k, n) activo,
                                 public.cfx_modulo_plan(k, n) plan, public.cfx_modulo_derecho(k, n) derecho, public.cfx_modulo_oferta_meses(k, n) om) q
      where public.cfx_modulo(k)), '[]'),
    'packs', coalesce((select jsonb_agg(jsonb_build_object('clave', p.key, 'nombre', p.value ->> 'nombre', 'detalle', coalesce(p.value ->> 'detalle', ''),
        'destacado', coalesce((p.value ->> 'destacado')::boolean, false), 'modulos', to_jsonb(public.cfx_venta_modulos(p.key)),
        'precio', (public.cfx_modulo_precio_neg(p.key, n, null) ->> 'precio')::int, 'lista', coalesce((p.value ->> 'precio')::int, 0), 'oferta', public.cfx_modulo_precio_neg(p.key, n, null) -> 'oferta',
        'suelto', (select coalesce(sum(public.cfx_venta_precio(x)), 0) from unnest(public.cfx_venta_modulos(p.key)) x),
        'links', v #> array['links', p.key], 'nota', public.cfx_modulo_pronto(p.key), 'premium', public.cfx_pack_premium(p.key),  -- G198 #6 💎 trae ⭐ Premium
        'pronto', (select coalesce(jsonb_agg(x), '[]') from unnest(public.cfx_venta_modulos(p.key)) x where public.cfx_modulo_nota(x) is not null)) order by coalesce((p.value ->> 'precio')::int, 0))
      from jsonb_each(coalesce(v -> 'packs', '{}')) p where cardinality(public.cfx_venta_modulos(p.key)) > 0), '[]'));
end $$;

-- Probar gratis: cada módulo una vez, y un solo pack por negocio. Solo el dueño. G95: también una vez por CORREO (cfx_pruebas_usadas, no se borra).
-- prueba_dias = 0 → sin prueba gratis.
create or replace function public.cfx_modulo_probar(p_item text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta(); n uuid := public.cfx_negocio_cuenta(auth.uid()); pack boolean := (public.cfx_venta() #> array['packs', p_item]) is not null;
        dias int := least(30, coalesce((v ->> 'prueba_dias')::int, 7)); h timestamptz;
begin
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio'; end if;
  if dias <= 0 then raise exception 'La prueba gratis no está disponible ahora'; end if;
  if public.cfx_equipos_n(p_item) is not null then raise exception 'Los equipos extra no tienen prueba gratis'; end if;  -- G164 b
  if not coalesce((v ->> 'activo')::boolean, false) or cardinality(public.cfx_venta_modulos(p_item)) = 0 then raise exception 'Módulo no válido'; end if;
  if pack and exists (select 1 from public.cfx_modulos_pruebas where negocio = n and item like 'pack:%') then raise exception 'Ya usaste la prueba gratis de un pack'; end if;
  if not pack and exists (select 1 from public.cfx_modulos_pruebas where negocio = n and item = p_item) then raise exception 'Ya usaste la prueba gratis de este módulo'; end if;
  if public.cfx_prueba_usada(auth.uid(), case when pack then 'pack' else p_item end) then
    raise exception '%', case when pack then 'Ya usaste la prueba gratis de un pack con este correo' else 'Ya usaste la prueba gratis de este módulo con este correo' end; end if;
  if not pack and public.cfx_modulo_de(p_item, n) then raise exception 'Ya tienes este módulo activo'; end if;
  if public.cfx_modulo_pronto(p_item) is not null then raise exception '🔜 Todavía no disponible: %', public.cfx_modulo_pronto(p_item); end if;  -- G163
  if not pack then dias := least(30, coalesce((select r.prueba_dias from public.cfx_modulos_registro r where r.clave = p_item), dias)); end if;  -- G195: días de la ficha
  if dias <= 0 then raise exception 'Este módulo no tiene prueba gratis'; end if;
  perform set_config('cfx.motivo', '🎁 prueba gratis ' || dias || ' días', true);
  insert into public.cfx_modulos_pruebas (negocio, item) values (n, case when pack then 'pack:' || p_item else p_item end);
  perform public.cfx_prueba_marcar(auth.uid(), case when pack then 'pack' else p_item end);
  -- La prueba no alarga lo que ya está pagado: solo prende lo que no tiene.
  insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen)
  select n, k, now() + make_interval(days => dias), 'prueba' from unnest(public.cfx_venta_modulos(p_item)) k where public.cfx_modulo_nota(k) is null
  on conflict (negocio, modulo) do update set hasta = greatest(m.hasta, excluded.hasta), origen = case when m.hasta > now() then m.origen else 'prueba' end, avisado = null;
  select max(hasta) into h from public.cfx_modulos_negocio where negocio = n and modulo = any(public.cfx_venta_modulos(p_item));
  perform public.cfx_anotar('módulo', 'prueba ' || p_item || ' · ' || n);
  return jsonb_build_object('ok', true, 'hasta', h);
end $$;

-- G74 b: el dueño toca 🎁 Activar → queda al tiro con el módulo N meses. Una vez por módulo y negocio.
-- G195: también las 📢 ofertas de meses gratis del CM (por segmento). Origen 'campana', con fecha: al vencer se apaga (los datos quedan).
create or replace function public.cfx_modulo_campana(p_modulo text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); c jsonb := public.cfx_campana(); o jsonb; h timestamptz; mes int; marca text; nom text;
begin
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio'; end if;
  if public.cfx_modulo_nota(p_modulo) is not null then raise exception '🔜 Todavía no disponible: %', public.cfx_modulo_nota(p_modulo); end if;  -- G163
  if public.cfx_campana_puede(p_modulo, n) then mes := (c ->> 'meses')::int; marca := 'campana:' || p_modulo; nom := 'campaña';
  else
    o := public.cfx_modulo_oferta_meses(p_modulo, n);
    if o is null then
      raise exception '%', case when exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and (p.item = 'campana:' || p_modulo or p.item like 'oferta:%:' || p_modulo))
        then 'Ya activaste este regalo' when c is null then 'La campaña ya terminó' else 'Este módulo no está en la campaña' end;
    end if;
    mes := (o ->> 'meses')::int; marca := 'oferta:' || (o ->> 'id') || ':' || p_modulo; nom := coalesce(nullif(o ->> 'nombre', ''), 'oferta');
  end if;
  perform set_config('cfx.motivo', '📢 ' || nom || ': ' || mes || ' mes(es) gratis', true);
  insert into public.cfx_modulos_pruebas (negocio, item) values (n, marca);
  insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen, nota)
  values (n, p_modulo, now() + make_interval(months => mes), 'campana', left('📢 ' || nom, 200))
  on conflict (negocio, modulo) do update set hasta = greatest(m.hasta, now()) + make_interval(months => mes),
    origen = case when m.hasta > now() and m.origen = 'pago' then 'pago' else 'campana' end, nota = excluded.nota, avisado = null
  returning hasta into h;
  perform public.cfx_anotar('módulo', nom || ' ' || p_modulo || ' · ' || n);
  return jsonb_build_object('ok', true, 'hasta', h);
end $$;

-- G195 🔔 Avisos (cron diario): vence en 3 días (pago/prueba) o 7 días (regalo, campaña, cupón, transición, referido) · 💳 cobro automático
-- falló (3 días de gracia antes de apagarse) · 📅 precio programado: avisa N días antes a quien paga a mano y lo aplica el día que parte.
create or replace function public.cfx_modulos_avisar() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; q record; c int := 0; g int := greatest(0, least(10, coalesce((public.cfx_venta() ->> 'gracia_dias')::int, 3)));
        ad int := greatest(1, least(60, coalesce((public.cfx_venta() ->> 'aviso_precio_dias')::int, 7)));
begin
  for r in select m.negocio, min(m.hasta) hasta, bool_and(m.origen in ('pago', 'prueba')) pagados,
                  string_agg(coalesce(k.nombre, m.modulo), ', ' order by m.modulo) nombres
           from public.cfx_modulos_negocio m left join public.cfx_modulos_registro k on k.clave = m.modulo
           where m.avisado is null and not m.renovacion_auto and m.hasta <> 'infinity'::timestamptz and m.modulo <> 'equipos'
             and m.hasta between now() and now() + case when m.origen in ('pago', 'prueba') then interval '3 days' else interval '7 days' end
           group by m.negocio limit 500 loop
    begin
      perform public.cfx_avisar(r.negocio, case when r.pagados then '🧩 Tus módulos vencen pronto' else '🎁 Tu regalo de módulos termina pronto' end, left(r.nombres, 120) || ' · ' ||
        case when r.pagados then 'vence el ' else 'termina el ' end || to_char(r.hasta at time zone 'America/Santiago', 'DD/MM') ||
        '. Después se apaga (tus datos quedan). Renuévalo en 🧩 Módulos y no pierdes nada.');
    exception when foreign_key_violation then null;  -- G197: cuenta borrada → sin aviso (antes caía la tarea entera y nadie recibía el suyo)
    end;
    update public.cfx_modulos_negocio set avisado = now() where negocio = r.negocio and avisado is null and not renovacion_auto and hasta <> 'infinity'::timestamptz
      and hasta between now() and now() + case when origen in ('pago', 'prueba') then interval '3 days' else interval '7 days' end;
    c := c + 1;
  end loop;
  for r in select m.negocio, string_agg(coalesce(k.nombre, m.modulo), ', ' order by m.modulo) nombres
           from public.cfx_modulos_negocio m left join public.cfx_modulos_registro k on k.clave = m.modulo
           where m.renovacion_auto and m.aviso_falla is null and m.hasta < now() and m.hasta > now() - make_interval(days => g)
           group by m.negocio limit 500 loop
    begin
      perform public.cfx_avisar(r.negocio, '⚠️ No pudimos cobrar tu renovación', left(r.nombres, 120) || ': revisa tu tarjeta en Mercado Pago. Tienes ' || g ||
        ' días antes de que se apague (tus datos quedan).');
    exception when foreign_key_violation then null;
    end;
    update public.cfx_modulos_negocio set aviso_falla = now() where negocio = r.negocio and renovacion_auto and aviso_falla is null and hasta < now();
    c := c + 1;
  end loop;
  for r in select g2.clave, g2.nombre, g2.precio_prox, g2.precio_desde from public.cfx_modulos_registro g2
           where g2.precio_prox is not null and g2.precio_avisado is null and g2.precio_desde - ad <= public.cfx_modulos_hoy() loop
    for q in select m.negocio from public.cfx_modulos_negocio m where m.modulo = r.clave and m.origen = 'pago' and m.hasta > now() and not m.renovacion_auto loop
      begin
        perform public.cfx_avisar(q.negocio, '📅 Cambia el precio de ' || r.nombre, 'Desde el ' || to_char(r.precio_desde, 'DD/MM') || ' cuesta $' || r.precio_prox ||
          ' al mes. Con 🔁 renovación automática conservas tu precio actual.');
      exception when foreign_key_violation then null;
      end;
    end loop;
    update public.cfx_modulos_registro set precio_avisado = now() where clave = r.clave;
    c := c + 1;
  end loop;
  update public.cfx_modulos_registro set precio = precio_prox, precio_prox = null, precio_desde = null, precio_avisado = null, editado = now()
  where precio_prox is not null and precio_desde <= public.cfx_modulos_hoy();
  return c;
end $$;

-- Al borrar un negocio (lo llama la app): sus módulos y sus pruebas.
create or replace function public.cfx_modulos_borrar(p_negocio uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.cfx_modulos_negocio where negocio = p_negocio;
  delete from public.cfx_modulos_pruebas where negocio = p_negocio;
$$;

-- ---------- Centro de Mando ----------
create or replace function public.cfx_venta_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('config', public.cfx_venta(), 'app', to_jsonb(public.cfx_modulos_de_app()),
    'catalogo', (select coalesce(jsonb_agg(jsonb_build_object('clave', k, 'nombre', coalesce(r.nombre, c.nombre, k)) order by o), '[]') from unnest(public.cfx_modulos_de_app()) with ordinality u(k, o)
      left join public.cfx_modulos_registro r on r.clave = k left join public.cfx_modulos_catalogo() c on c.clave = k),
    'activos', (select count(distinct negocio) from public.cfx_modulos_negocio where hasta > now() and origen = 'pago'),
    'pruebas', (select count(distinct negocio) from public.cfx_modulos_negocio where hasta > now() and origen = 'prueba'),
    'campana_on', public.cfx_campana() is not null,
    'campana_usos', (select count(distinct negocio) from public.cfx_modulos_pruebas where item like 'campana:%'),
    'negocios', coalesce((select jsonb_agg(x order by x.hasta) from (
      select m.negocio, coalesce((select u.email from auth.users u where u.id = m.negocio), '') email, min(m.hasta) hasta,
        jsonb_agg(jsonb_build_object('modulo', m.modulo, 'hasta', m.hasta, 'origen', m.origen) order by m.modulo) modulos
      from public.cfx_modulos_negocio m where m.hasta > now() - interval '30 days' group by m.negocio limit 300) x), '[]'));
end $$;

create or replace function public.cfx_venta_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta(); l record; u record;
begin
  perform public.cfx_es_admin();
  if jsonb_typeof(p) <> 'object' then raise exception 'Datos no válidos'; end if;
  v := v || jsonb_strip_nulls(p - 'packs' - 'precios' - 'links' - 'campana')
         || jsonb_build_object('precios', coalesce(p -> 'precios', v -> 'precios', '{}'),   -- llegan completos desde el CM
                               'links', coalesce(p -> 'links', v -> 'links', '{}'),
                               'packs', coalesce(p -> 'packs', v -> 'packs', '{}'));
  if p ? 'campana' then  -- G74 b: null o {} = terminar la campaña ahora
    if coalesce((p #>> '{campana,fin}')::boolean, false) then  -- ⏹️ Terminar hoy: la fecha pasa a ayer (queda el historial)
      if jsonb_typeof(v -> 'campana') = 'object' then
        v := jsonb_set(v, '{campana,hasta}', to_jsonb(to_char((now() at time zone 'America/Santiago')::date - 1, 'YYYY-MM-DD')));
      end if;
    else v := v - 'campana'; end if;
    if jsonb_typeof(p -> 'campana') = 'object' and p -> 'campana' <> '{}'::jsonb and not (p -> 'campana' ? 'fin') then
      if coalesce(p #>> '{campana,meses}', '') !~ '^\d{1,2}$' or (p #>> '{campana,meses}')::int not between 1 and 12 then raise exception 'Meses de regalo: de 1 a 12'; end if;
      if coalesce(p #>> '{campana,hasta}', '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Elige la fecha de término'; end if;
      if (p #>> '{campana,hasta}')::date < (now() at time zone 'America/Santiago')::date or (p #>> '{campana,hasta}')::date > (now() at time zone 'America/Santiago')::date + 366 then
        raise exception 'La fecha de término va de hoy a un año más'; end if;
      if jsonb_typeof(p #> '{campana,modulos}') <> 'array' or not exists (select 1 from jsonb_array_elements_text(p #> '{campana,modulos}') x where x = any(public.cfx_modulos_de_app())) then
        raise exception 'Elige al menos un módulo'; end if;
      v := v || jsonb_build_object('campana', jsonb_build_object('meses', (p #>> '{campana,meses}')::int, 'hasta', p #>> '{campana,hasta}',
        'modulos', (select jsonb_agg(distinct x) from jsonb_array_elements_text(p #> '{campana,modulos}') x where x = any(public.cfx_modulos_de_app()))));
    end if;
  end if;
  -- G195: cantidad [{n, pct}], retener_meses (0-3), referido_dias (0-365), transicion_meses (0-12), aviso_precio_dias (1-60), gracia_dias (0-10).
  if v ? 'cantidad' and (jsonb_typeof(v -> 'cantidad') <> 'array' or exists (select 1 from jsonb_array_elements(v -> 'cantidad') t
      where coalesce(t ->> 'n', '') !~ '^\d{1,2}$' or coalesce(t ->> 'pct', '') !~ '^\d{1,2}$' or (t ->> 'n')::int < 2 or (t ->> 'pct')::int > 90)) then
    raise exception 'Descuento por cantidad: desde 2 módulos y hasta 90 %%'; end if;
  if coalesce((v ->> 'retener_meses')::numeric, 0) not between 0 and 3 or coalesce((v ->> 'referido_dias')::numeric, 30) not between 0 and 365
     or coalesce((v ->> 'transicion_meses')::numeric, 3) not between 0 and 12 or coalesce((v ->> 'aviso_precio_dias')::numeric, 7) not between 1 and 60
     or coalesce((v ->> 'gracia_dias')::numeric, 3) not between 0 and 10 then
    raise exception 'Revisa: oferta para quedarse 0-3 meses, referidos 0-365 días, transición 0-12 meses, aviso de precio 1-60 días, gracia 0-10 días';
  end if;
  if coalesce((v ->> 'precio')::numeric, 990) < 1 then raise exception 'El precio general nunca es 0 (para regalar usa 🎁 Gratis para todos en la ficha)'; end if;
  if coalesce((v ->> 'precio')::numeric, 0) not between 0 and 1000000 or coalesce((v ->> 'descuento_premium')::numeric, 0) not between 0 and 90
     or coalesce((v ->> 'prueba_dias')::numeric, 7) not between 0 and 30 or coalesce((v ->> 'anual_meses')::numeric, 10) not between 1 and 12 then
    raise exception 'Revisa los números: precio de 0 a 1.000.000, descuento de 0 a 90 %%, prueba de 0 a 30 días, anual de 1 a 12 meses';
  end if;
  for l in select key, value from jsonb_each(coalesce(v -> 'precios', '{}')) loop
    if jsonb_typeof(l.value) <> 'number' or l.value::numeric not between 0 and 1000000 then raise exception 'Precio no válido: %', l.key; end if;
  end loop;
  for l in select key, value from jsonb_each(coalesce(v -> 'links', '{}')) loop
    for u in select key, value from jsonb_each_text(case when jsonb_typeof(l.value) = 'object' then l.value else '{}' end) loop
      if coalesce(u.value, '') <> '' and u.value !~ '^https://[^ ]+$' then raise exception 'El link de % debe empezar con https://', l.key; end if;
    end loop;
  end loop;
  update public.cfx_config set valor = v where clave = 'modulos_venta';
  perform public.cfx_anotar('módulos', 'venta ' || case when coalesce((v ->> 'activo')::boolean, false) then 'prendida' else 'apagada' end);
  return public.cfx_venta_admin();
end $$;

-- Regalar o quitar (p_dias = 0) un módulo o pack a un negocio por su correo.
create or replace function public.cfx_modulo_regalar(p_email text, p_item text, p_dias int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid; n uuid; h timestamptz;
begin
  perform public.cfx_es_admin();
  select id into u from auth.users where lower(email) = lower(trim(coalesce(p_email, '')));
  if u is null then raise exception 'No hay una cuenta con ese correo en esta app'; end if;
  n := public.cfx_negocio_cuenta(u);
  if n is null then raise exception 'Esa cuenta no es un negocio'; end if;
  if coalesce(p_dias, 0) not between 0 and 3660 then raise exception 'De 0 a 3660 días'; end if;
  perform set_config('cfx.motivo', case when coalesce(p_dias, 0) = 0 then 'quitado en el CM' else '🎁 regalo del CM' end, true);
  h := public.cfx_modulos_dar(n, p_item, p_dias, 'regalo');
  if h is not null then perform public.cfx_avisar(n, '🎁 Te regalamos un módulo', coalesce((select c.nombre from public.cfx_modulos_registro c where c.clave = p_item), public.cfx_venta() #>> array['packs', p_item, 'nombre'], p_item) ||
    ' activo hasta el ' || to_char(h at time zone 'America/Santiago', 'DD/MM/YYYY') || '.'); end if;
  perform public.cfx_anotar('módulo', case when h is null then 'quitó ' else 'regaló ' || p_dias || ' días de ' end || p_item || ' a ' || lower(trim(p_email)));
  return public.cfx_venta_admin();
end $$;

revoke all on function public.cfx_modulos_catalogo(), public.cfx_venta(), public.cfx_venta_on(), public.cfx_venta_precio(text), public.cfx_venta_activa(text), public.cfx_venta_modulos(text), public.cfx_modulo_nota(text), public.cfx_modulo_pronto(text),
  public.cfx_equipos_n(text), public.cfx_equipos_precio(), public.cfx_equipos_venta_on(), public.cfx_venta_item_ok(text),
  public.cfx_negocio_cuenta(uuid), public.cfx_negocio_dueno(uuid), public.cfx_negocio_premium(uuid), public.cfx_modulo_plan(text, uuid), public.cfx_modulo_de(text, uuid), public.cfx_modulo_mio(text),
  public.cfx_modulos_dar(uuid, text, int, text), public.cfx_modulos_avisar(), public.cfx_modulos_borrar(uuid), public.cfx_modulo_lista(text), public.cfx_modulo_gratis(text), public.cfx_modulo_derecho(text, uuid),
  public.cfx_campana(), public.cfx_campana_puede(text, uuid) from public, anon, authenticated;
revoke all on function public.cfx_modulos_de(uuid), public.cfx_modulos_tienda(), public.cfx_modulo_probar(text), public.cfx_modulo_campana(text), public.cfx_venta_admin(),
  public.cfx_venta_guardar(jsonb), public.cfx_modulo_regalar(text, text, int) from public, anon;
grant execute on function public.cfx_modulos_de(uuid) to anon, authenticated;
grant execute on function public.cfx_modulos_tienda(), public.cfx_modulo_probar(text), public.cfx_modulo_campana(text), public.cfx_venta_admin(), public.cfx_venta_guardar(jsonb),
  public.cfx_modulo_regalar(text, text, int) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-modulos';
  perform cron.schedule('cfx-modulos', '17 13 * * *', 'select public.cfx_modulos_avisar()');
exception when others then
  raise notice 'Aviso de módulos por vencer no programado (%).', sqlerrm;
end $$;
-- ---------- G195 🧩 MÓDULOS COMERCIALES: oferta (cupones, ofertas por segmento, cantidad, lanzamiento, precio programado), referidos,
-- retención, métricas, regalos en lote, transición y el panel del CM (Control → 🧩 Módulos). Usa modulos.sql + modulos_venta.sql.
-- Todo se configura en el CM; nada a mano en el código. Gratis/regalo/oferta/prueba = DERECHOS con origen y fecha (nunca precio 0).
create table if not exists public.cfx_modulos_cupones (
  codigo      text primary key check (codigo ~ '^[A-Z0-9_-]{3,20}$'),
  tipo        text not null check (tipo in ('pct', 'meses')),
  valor       int not null check (valor between 1 and 90),
  items       text[],                 -- null = todos los módulos y packs
  hasta       date,
  usos_max    int check (usos_max is null or usos_max > 0),
  usos        int not null default 0,
  segmento    text not null default 'todos' check (segmento in ('todos', 'free', 'premium', 'nuevos', 'elegidos')),
  nuevos_dias int,
  negocios    uuid[],
  activo      boolean not null default true,
  creado      timestamptz not null default now()
);
create table if not exists public.cfx_modulos_ofertas (
  id          bigserial primary key,
  nombre      text not null default '',
  tipo        text not null check (tipo in ('pct', 'meses')),
  valor       int not null check (valor between 1 and 90),
  items       text[],
  desde       date not null default current_date,
  hasta       date not null,
  segmento    text not null default 'todos' check (segmento in ('todos', 'free', 'premium', 'nuevos', 'elegidos')),
  nuevos_dias int,
  negocios    uuid[],
  activo      boolean not null default true,
  creado      timestamptz not null default now()
);
create table if not exists public.cfx_modulos_bajas (
  id      bigserial primary key,
  negocio uuid not null,
  item    text not null,
  motivo  text not null default '',
  se_quedo boolean not null default false,
  creado  timestamptz not null default now()
);
alter table public.cfx_modulos_cupones enable row level security;
alter table public.cfx_modulos_ofertas enable row level security;
alter table public.cfx_modulos_bajas enable row level security;
revoke all on public.cfx_modulos_cupones, public.cfx_modulos_ofertas, public.cfx_modulos_bajas from anon, authenticated;

-- Todos los negocios de esta app (la cuenta de cada uno según el gancho de la app).
create or replace function public.cfx_modulos_negocios() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select distinct n from (select public.cfx_negocio_cuenta(u.id) n from auth.users u) x where n is not null
$$;
create or replace function public.cfx_modulos_hoy() returns date
language sql stable as $$ select (now() at time zone 'America/Santiago')::date $$;
-- ¿El negocio cae en el segmento? todos · free · premium · nuevos (< N días) · elegidos.
create or replace function public.cfx_modulo_segmento_ok(p_seg text, p_dias int, p_negocios uuid[], p_negocio uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_negocio is null then return false; end if;
  return case coalesce(p_seg, 'todos')
    when 'todos' then true
    when 'free' then not public.cfx_negocio_premium(p_negocio)
    when 'premium' then public.cfx_negocio_premium(p_negocio)
    when 'nuevos' then coalesce((select u.created_at > now() - make_interval(days => greatest(1, coalesce(p_dias, 30))) from auth.users u where u.id = public.cfx_negocio_dueno(p_negocio)), false)
    when 'elegidos' then p_negocio = any(coalesce(p_negocios, '{}'))
    else false end;
exception when others then return false;
end $$;
-- ¿El item (módulo o pack) entra en la lista (null = todos)? Un módulo entra si está, o si está un pack que lo trae.
create or replace function public.cfx_modulo_item_en(p_item text, p_items text[]) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_items is null or cardinality(p_items) = 0 or p_item = any(p_items)
    or exists (select 1 from unnest(public.cfx_venta_modulos(p_item)) k where k = any(p_items))
$$;

-- 📢 Mejor oferta % vigente para este negocio e item: { id, nombre, pct, hasta } o null.
create or replace function public.cfx_modulo_oferta_pct(p_item text, p_negocio uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', o.id, 'nombre', o.nombre, 'pct', o.valor, 'hasta', o.hasta) from public.cfx_modulos_ofertas o
  where o.activo and o.tipo = 'pct' and public.cfx_modulos_hoy() between o.desde and o.hasta
    and public.cfx_modulo_item_en(p_item, o.items) and public.cfx_modulo_segmento_ok(o.segmento, o.nuevos_dias, o.negocios, p_negocio)
  order by o.valor desc, o.hasta limit 1
$$;
-- 🎁 Oferta de meses gratis que este negocio todavía puede activar para el módulo: { id, nombre, meses, hasta } o null.
create or replace function public.cfx_modulo_oferta_meses(p_modulo text, p_negocio uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', o.id, 'nombre', o.nombre, 'meses', least(12, o.valor), 'hasta', o.hasta) from public.cfx_modulos_ofertas o
  where o.activo and o.tipo = 'meses' and public.cfx_modulos_hoy() between o.desde and o.hasta and public.cfx_venta_activa(p_modulo)
    and public.cfx_modulo_item_en(p_modulo, o.items) and public.cfx_modulo_segmento_ok(o.segmento, o.nuevos_dias, o.negocios, p_negocio)
    and not public.cfx_modulo_plan(p_modulo, p_negocio)
    and not exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = p_negocio and p.item = 'oferta:' || o.id || ':' || p_modulo)
  order by o.valor desc, o.hasta limit 1
$$;
-- 🧺 Descuento por cantidad: cfx_venta() → 'cantidad' [{"n": 2, "pct": 10}, {"n": 3, "pct": 15}]. Cuenta los módulos pagados vivos + este.
create or replace function public.cfx_modulo_cantidad_pct(p_item text, p_negocio uuid) returns int
language sql stable security definer set search_path = '' as $$
  select coalesce(max(least(90, greatest(0, (t ->> 'pct')::int))), 0)
  from jsonb_array_elements(case when jsonb_typeof(public.cfx_venta() -> 'cantidad') = 'array' then public.cfx_venta() -> 'cantidad' else '[]' end) t
  where (public.cfx_venta() #> array['packs', p_item]) is null and (t ->> 'n')::int <= 1 + (select count(*) from public.cfx_modulos_negocio m
    where m.negocio = p_negocio and m.origen = 'pago' and m.hasta > now() and m.modulo <> all(public.cfx_venta_modulos(p_item)) and m.modulo <> 'equipos')
$$;
-- 🚀 Precio de lanzamiento vigente del módulo (o null): ficha.lanzamiento {"precio", "hasta" AAAA-MM-DD, "primeros" N}.
create or replace function public.cfx_modulo_lanzamiento(p_modulo text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select r.lanzamiento from public.cfx_modulos_registro r
  where r.clave = p_modulo and jsonb_typeof(r.lanzamiento) = 'object' and coalesce((r.lanzamiento ->> 'precio')::int, 0) between 1 and public.cfx_modulo_lista(p_modulo) - 1
    and (coalesce(r.lanzamiento ->> 'hasta', '') = '' or (r.lanzamiento ->> 'hasta')::date >= public.cfx_modulos_hoy())
    and (coalesce(r.lanzamiento ->> 'primeros', '') = '' or (select count(*) from public.cfx_modulos_negocio m where m.modulo = p_modulo and m.origen = 'pago' and m.hasta > now()) < (r.lanzamiento ->> 'primeros')::int)
$$;
-- 🏷️ Cupón de módulos válido para este negocio e item (si no, error claro). 1 por negocio.
create or replace function public.cfx_modulo_cupon(p_codigo text, p_item text, p_negocio uuid) returns public.cfx_modulos_cupones
language plpgsql stable security definer set search_path = '' as $$
declare c public.cfx_modulos_cupones;
begin
  select * into c from public.cfx_modulos_cupones where codigo = upper(trim(coalesce(p_codigo, '')));
  if c.codigo is null or not c.activo or (c.hasta is not null and c.hasta < public.cfx_modulos_hoy()) or (c.usos_max is not null and c.usos >= c.usos_max) then
    raise exception 'Cupón no válido o vencido'; end if;
  if not public.cfx_modulo_segmento_ok(c.segmento, c.nuevos_dias, c.negocios, p_negocio) then raise exception 'Este cupón no es para tu cuenta'; end if;
  if p_item is not null and not public.cfx_modulo_item_en(p_item, c.items) then raise exception 'Este cupón no sirve para este módulo'; end if;
  if exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = p_negocio and p.item = 'cupon:' || c.codigo) then raise exception 'Ya usaste este cupón'; end if;
  return c;
end $$;

-- 💲 Precio al mes de un módulo o pack PARA ESTE NEGOCIO (lo que ve y lo que paga, igual): lista → 🚀 lanzamiento → ⭐ Premium −% →
-- la mejor entre 📢 oferta y 🧺 cantidad → 🏷️ cupón (%). Nunca baja de $1 (gratis = derecho, no precio 0).
create or replace function public.cfx_modulo_precio_neg(p_item text, p_negocio uuid, p_cupon text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta(); lista int := public.cfx_venta_precio(p_item); base numeric; la jsonb; pre int := 0; o jsonb; ca int; ex int; cu int := 0; por text; f numeric;
begin
  base := lista;
  if (v #> array['packs', p_item]) is null then la := public.cfx_modulo_lanzamiento(p_item); end if;
  if la is not null then base := (la ->> 'precio')::int; end if;
  if public.cfx_negocio_premium(p_negocio) then pre := greatest(0, least(90, coalesce((v ->> 'descuento_premium')::int, 0))); end if;
  o := public.cfx_modulo_oferta_pct(p_item, p_negocio);
  ca := public.cfx_modulo_cantidad_pct(p_item, p_negocio);
  ex := greatest(coalesce((o ->> 'pct')::int, 0), ca);
  por := case when ex = 0 then null when coalesce((o ->> 'pct')::int, 0) >= ca then 'oferta' else 'cantidad' end;
  if p_cupon is not null and nullif(trim(p_cupon), '') is not null then
    declare c public.cfx_modulos_cupones := public.cfx_modulo_cupon(p_cupon, p_item, p_negocio);
    begin if c.tipo = 'pct' then cu := c.valor; else raise exception 'Este cupón regala meses: actívalo en 🧩 Módulos → 🏷️ Tengo un cupón'; end if; end;
  end if;
  f := base * (100 - pre) / 100.0 * (100 - ex) / 100.0 * (100 - cu) / 100.0;
  return jsonb_build_object('lista', lista, 'base', base::int, 'precio', greatest(case when lista > 0 then 1 else 0 end, round(f))::int, 'premium', pre, 'extra', ex, 'por', por,
    'oferta', case when por = 'oferta' then o end, 'cantidad', case when por = 'cantidad' then ca end, 'lanzamiento', la, 'cupon', nullif(cu, 0));
end $$;

-- Lo que el negocio ve al escribir un cupón: { codigo, tipo, valor } (pct = −%; meses = se activa en 🧩 Módulos).
create or replace function public.cfx_modulo_cupon_ver(p_codigo text, p_item text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); c public.cfx_modulos_cupones;
begin
  if n is null then raise exception 'Solo para negocios'; end if;
  c := public.cfx_modulo_cupon(p_codigo, p_item, n);
  return jsonb_build_object('codigo', c.codigo, 'tipo', c.tipo, 'valor', c.valor, 'pct', case when c.tipo = 'pct' then c.valor end);
end $$;
-- 🏷️ Cupón de MESES GRATIS: lo activa el dueño en 🧩 Módulos (origen 'cupon', con fecha). Si es de %, dice dónde usarlo.
create or replace function public.cfx_modulo_cupon_usar(p_codigo text, p_item text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); c public.cfx_modulos_cupones; k text; h timestamptz;
begin
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio'; end if;
  if not public.cfx_venta_item_ok(coalesce(p_item, '')) then raise exception 'Elige un módulo'; end if;
  c := public.cfx_modulo_cupon(p_codigo, p_item, n);
  if c.tipo = 'pct' then return jsonb_build_object('ok', false, 'tipo', 'pct', 'pct', c.valor, 'codigo', c.codigo); end if;
  perform set_config('cfx.motivo', '🏷️ cupón ' || c.codigo, true);
  foreach k in array public.cfx_venta_modulos(p_item) loop
    if public.cfx_modulo_nota(k) is not null then continue; end if;
    insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen, nota) values (n, k, now() + make_interval(months => c.valor), 'cupon', '🏷️ ' || c.codigo)
    on conflict (negocio, modulo) do update set hasta = greatest(m.hasta, now()) + make_interval(months => c.valor),
      origen = case when m.hasta > now() and m.origen = 'pago' then 'pago' else 'cupon' end, nota = excluded.nota, avisado = null
    returning greatest(coalesce(h, hasta), hasta) into h;
  end loop;
  insert into public.cfx_modulos_pruebas (negocio, item) values (n, 'cupon:' || c.codigo) on conflict do nothing;
  update public.cfx_modulos_cupones set usos = usos + 1 where codigo = c.codigo;
  perform public.cfx_anotar('módulo', 'cupón ' || c.codigo || ' · ' || p_item || ' · ' || n);
  return jsonb_build_object('ok', true, 'tipo', 'meses', 'meses', c.valor, 'hasta', h);
end $$;

-- Al aprobarse un pago de módulo: 🏷️ cuenta el uso del cupón % y 🤝 referidos (al 1.er pago, ambos ganan N días del módulo).
create or replace function public.cfx_modulos_al_pagar() returns trigger
language plpgsql security definer set search_path = '' as $$
declare n uuid; r record; d int; k text; ni uuid;
begin
  if new.estado <> 'aprobado' or old.estado = 'aprobado' or new.producto is null or coalesce(new.regalo, false) or public.cfx_equipos_n(new.producto) is not null then return new; end if;
  n := public.cfx_negocio_cuenta(new.cuenta);
  if n is null then return new; end if;
  if new.cupon is not null and exists (select 1 from public.cfx_modulos_cupones c where c.codigo = new.cupon) then
    insert into public.cfx_modulos_pruebas (negocio, item) values (n, 'cupon:' || new.cupon) on conflict do nothing;
    update public.cfx_modulos_cupones set usos = usos + 1 where codigo = new.cupon;
  end if;
  d := greatest(0, least(365, coalesce((public.cfx_venta() ->> 'referido_dias')::int, 30)));
  k := (public.cfx_venta_modulos(new.producto))[1];
  if d > 0 and k is not null and to_regclass('public.cfx_referidos') is not null
     and not exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and p.item = 'referido') then
    select * into r from public.cfx_referidos where invitado = new.cuenta;
    ni := public.cfx_negocio_cuenta(r.invito);
    if ni is not null and ni <> n then
      insert into public.cfx_modulos_pruebas (negocio, item) values (n, 'referido') on conflict do nothing;
      perform set_config('cfx.motivo', '🤝 referido', true);
      foreach ni in array array[n, ni] loop
        insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen, nota) values (ni, k, now() + make_interval(days => d), 'referido', '🤝 referido')
        on conflict (negocio, modulo) do update set hasta = greatest(m.hasta, now()) + make_interval(days => d),
          origen = case when m.hasta > now() and m.origen <> 'prueba' then m.origen else 'referido' end, avisado = null;
        perform public.cfx_avisar(ni, '🤝 ¡Ganaste ' || d || ' días de un módulo!', coalesce((select g.nombre from public.cfx_modulos_registro g where g.clave = k), k) || ': gracias por invitar (o venir invitado) a CodeFix.');
      end loop;
    end if;
  end if;
  return new;
exception when others then return new;  -- nunca frena un pago
end $$;
drop trigger if exists cfx_modulos_al_pagar on public.cfx_pagos;
create trigger cfx_modulos_al_pagar after update of estado on public.cfx_pagos for each row execute function public.cfx_modulos_al_pagar();

-- 🔁 Renovación automática (G108) viva → precio congelado y gracia en sus derechos; al quitarla vuelve a precio vigente (regla 4).
create or replace function public.cfx_modulos_sub_t() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.producto is null or public.cfx_equipos_n(new.producto) is not null then return new; end if;
  update public.cfx_modulos_negocio set renovacion_auto = new.estado = 'activa',
    precio_congelado = case when new.estado = 'activa' then case when new.periodo = 'anual' then round(new.monto / greatest(1, least(12, coalesce((public.cfx_venta() ->> 'anual_meses')::int, 10))))::int else new.monto end end
  where negocio = public.cfx_negocio_cuenta(new.cuenta) and modulo = any(public.cfx_venta_modulos(new.producto)) and origen = 'pago';
  return new;
exception when others then return new;
end $$;
drop trigger if exists cfx_modulos_sub_t on public.cfx_mp_subs;
create trigger cfx_modulos_sub_t after insert or update of estado on public.cfx_mp_subs for each row execute function public.cfx_modulos_sub_t();

-- 💔 Antes de quitar la renovación: motivo breve + (opcional) oferta para quedarse (cfx_venta 'retener_meses', 1 vez por negocio e item).
create or replace function public.cfx_modulo_baja(p_item text, p_motivo text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); m int := greatest(0, least(3, coalesce((public.cfx_venta() ->> 'retener_meses')::int, 0)));
begin
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio'; end if;
  insert into public.cfx_modulos_bajas (negocio, item, motivo) values (n, left(coalesce(p_item, ''), 40), left(coalesce(p_motivo, ''), 120));
  return jsonb_build_object('ok', true, 'oferta_meses', case when m > 0 and not exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and p.item = 'retener:' || p_item) then m else 0 end);
end $$;
create or replace function public.cfx_modulo_quedarse(p_item text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); m int := greatest(0, least(3, coalesce((public.cfx_venta() ->> 'retener_meses')::int, 0))); h timestamptz;
begin
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio'; end if;
  if m = 0 or exists (select 1 from public.cfx_modulos_pruebas p where p.negocio = n and p.item = 'retener:' || p_item) then raise exception 'Esta oferta ya no está disponible'; end if;
  insert into public.cfx_modulos_pruebas (negocio, item) values (n, 'retener:' || p_item);
  perform set_config('cfx.motivo', '💔 se quedó: +' || m || ' mes(es)', true);
  update public.cfx_modulos_negocio set hasta = greatest(hasta, now()) + make_interval(months => m), avisado = null
  where negocio = n and modulo = any(public.cfx_venta_modulos(p_item)) and hasta > now();
  update public.cfx_modulos_bajas set se_quedo = true where id = (select max(id) from public.cfx_modulos_bajas where negocio = n and item = p_item);
  select max(hasta) into h from public.cfx_modulos_negocio where negocio = n and modulo = any(public.cfx_venta_modulos(p_item));
  return jsonb_build_object('ok', true, 'meses', m, 'hasta', h);
end $$;

-- 🎁 Dar (o alargar) un derecho a mano. p_dias null = PARA SIEMPRE (solo regalo). Lo pagado no pierde su origen al alargarlo.
create or replace function public.cfx_modulo_dar_derecho(p_negocio uuid, p_modulo text, p_dias int, p_origen text, p_nota text) returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare h timestamptz;
begin
  insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen, nota)
  values (p_negocio, p_modulo, case when p_dias is null then 'infinity'::timestamptz else now() + make_interval(days => p_dias) end, p_origen, left(nullif(trim(coalesce(p_nota, '')), ''), 200))
  on conflict (negocio, modulo) do update set
    hasta = case when p_dias is null then 'infinity'::timestamptz else greatest(m.hasta, now()) + make_interval(days => p_dias) end,
    origen = case when p_dias is not null and m.hasta > now() and m.origen = 'pago' then 'pago' else excluded.origen end,
    nota = coalesce(excluded.nota, m.nota), avisado = null
  returning hasta into h;
  return h;
end $$;

-- ---------- CM → Control → 🧩 Módulos ----------
create or replace function public.cfx_modulos_cm() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta();
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('config', v, 'on', public.cfx_venta_on(), 'campana_on', public.cfx_campana() is not null,
    'registro', exists (select 1 from public.cfx_modulos_registro),
    'negocios', (select count(*) from public.cfx_modulos_negocios()),
    'fichas', coalesce((select jsonb_agg(to_jsonb(r) || jsonb_build_object('lista', public.cfx_modulo_lista(r.clave), 'gratis', public.cfx_modulo_gratis(r.clave),
        'nota', public.cfx_modulo_nota(r.clave), 'nuevo', r.creado > now() - interval '30 days' and r.creado > coalesce((select (g.valor ->> 'desde')::timestamptz from public.cfx_config g where g.clave = 'modulos_registro'), now()) + interval '1 minute',
        'origenes', (select coalesce(jsonb_object_agg(origen, c), '{}') from (select m.origen, count(*) c from public.cfx_modulos_negocio m
                     where m.modulo = r.clave and m.hasta > now() group by m.origen) x)) order by r.orden, r.clave) from public.cfx_modulos_registro r), '[]'),
    'ofertas', coalesce((select jsonb_agg(to_jsonb(o) || jsonb_build_object('vigente', o.activo and public.cfx_modulos_hoy() between o.desde and o.hasta) order by o.hasta desc) from public.cfx_modulos_ofertas o where o.hasta > public.cfx_modulos_hoy() - 90), '[]'),
    'cupones', coalesce((select jsonb_agg(to_jsonb(c) order by c.creado desc) from public.cfx_modulos_cupones c), '[]'),
    'bajas', coalesce((select jsonb_agg(jsonb_build_object('item', b.item, 'motivo', b.motivo, 'se_quedo', b.se_quedo, 'creado', b.creado) order by b.creado desc)
               from (select * from public.cfx_modulos_bajas order by creado desc limit 30) b), '[]'));
end $$;

-- Editar la ficha de un módulo (solo los campos que vienen).
create or replace function public.cfx_modulo_ficha_guardar(p_clave text, p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.cfx_modulos_registro; la jsonb;
begin
  perform public.cfx_es_admin();
  select * into r from public.cfx_modulos_registro where clave = p_clave for update;
  if r.clave is null then raise exception 'Módulo no encontrado'; end if;
  if jsonb_typeof(p) <> 'object' then raise exception 'Datos no válidos'; end if;
  if p ? 'precio' and p ->> 'precio' is not null and (p ->> 'precio') !~ '^\d{1,7}$' then raise exception 'Precio: un número de 1 a 1.000.000 (vacío = precio general)'; end if;
  if p ? 'precio' and coalesce((p ->> 'precio')::int, 1) not between 1 and 1000000 then raise exception 'El precio nunca es 0: para regalarlo usa 🎁 Gratis para todos'; end if;
  if p ? 'prueba_dias' and p ->> 'prueba_dias' is not null and ((p ->> 'prueba_dias') !~ '^\d{1,2}$' or (p ->> 'prueba_dias')::int > 30) then raise exception 'Prueba: de 0 a 30 días (vacío = general)'; end if;
  if p ? 'precio_prox' and p ->> 'precio_prox' is not null then
    if (p ->> 'precio_prox') !~ '^\d{1,7}$' or (p ->> 'precio_prox')::int not between 1 and 1000000 then raise exception 'Precio programado no válido'; end if;
    if coalesce(p ->> 'precio_desde', '') !~ '^\d{4}-\d{2}-\d{2}$' or (p ->> 'precio_desde')::date <= public.cfx_modulos_hoy() then raise exception 'El precio programado parte desde mañana o después'; end if;
  end if;
  la := case when p ? 'lanzamiento' then p -> 'lanzamiento' else r.lanzamiento end;
  if jsonb_typeof(la) = 'object' then
    if coalesce(la ->> 'precio', '') !~ '^\d{1,7}$' or (la ->> 'precio')::int < 1 then raise exception 'Lanzamiento: escribe el precio'; end if;
    if coalesce(la ->> 'hasta', '') <> '' and (la ->> 'hasta') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Lanzamiento: fecha no válida'; end if;
    if coalesce(la ->> 'primeros', '') <> '' and (la ->> 'primeros') !~ '^\d{1,5}$' then raise exception 'Lanzamiento: N primeros no válido'; end if;
    if coalesce(la ->> 'hasta', '') = '' and coalesce(la ->> 'primeros', '') = '' then raise exception 'Lanzamiento: pon una fecha o los N primeros'; end if;
  else la := null; end if;
  if p ? 'gratis_hasta' and coalesce(p ->> 'gratis_hasta', '') <> '' and (p ->> 'gratis_hasta') !~ '^\d{4}-\d{2}-\d{2}' then raise exception 'Fecha de gratis no válida'; end if;
  update public.cfx_modulos_registro set
    nombre = case when p ? 'nombre' and nullif(trim(p ->> 'nombre'), '') is not null then left(trim(p ->> 'nombre'), 60) else nombre end,
    detalle = case when p ? 'detalle' then left(coalesce(p ->> 'detalle', ''), 400) else detalle end,
    icono = case when p ? 'icono' then left(coalesce(p ->> 'icono', ''), 8) else icono end,
    orden = case when p ? 'orden' and (p ->> 'orden') ~ '^\d{1,4}$' then (p ->> 'orden')::int else orden end,
    prendido = case when p ? 'prendido' then coalesce((p ->> 'prendido')::boolean, prendido) else prendido end,
    precio = case when p ? 'precio' then (p ->> 'precio')::int else precio end,
    prueba_dias = case when p ? 'prueba_dias' then (p ->> 'prueba_dias')::int else prueba_dias end,
    premium = case when p ? 'premium' then coalesce((p ->> 'premium')::boolean, premium) else premium end,
    gratis_todos = case when p ? 'gratis_todos' then coalesce((p ->> 'gratis_todos')::boolean, false) else gratis_todos end,
    gratis_hasta = case when p ? 'gratis_hasta' then case when coalesce(p ->> 'gratis_hasta', '') = '' then null else ((p ->> 'gratis_hasta')::date + 1)::timestamp at time zone 'America/Santiago' end else gratis_hasta end,
    en_packs = case when p ? 'en_packs' then coalesce((p ->> 'en_packs')::boolean, en_packs) else en_packs end,
    lanzamiento = la,
    precio_prox = case when p ? 'precio_prox' then (p ->> 'precio_prox')::int else precio_prox end,
    precio_desde = case when p ? 'precio_prox' then case when p ->> 'precio_prox' is null then null else (p ->> 'precio_desde')::date end else precio_desde end,
    precio_avisado = case when p ? 'precio_prox' then null else precio_avisado end,
    recomendado = case when p ? 'recomendado' then coalesce((p ->> 'recomendado')::boolean, false) else recomendado end,
    rubros = case when p ? 'rubros' and jsonb_typeof(p -> 'rubros') = 'array' then array(select lower(trim(x)) from jsonb_array_elements_text(p -> 'rubros') x where trim(x) <> '') else rubros end,
    editado = now()
  where clave = p_clave;
  if p ? 'prendido' then  -- compatibilidad con el interruptor viejo
    insert into public.cfx_config (clave, valor) values ('modulos', jsonb_build_object(p_clave, coalesce((p ->> 'prendido')::boolean, true)))
    on conflict (clave) do update set valor = public.cfx_config.valor || excluded.valor;
    if coalesce((p ->> 'prendido')::boolean, r.prendido) is distinct from r.prendido then
      perform public.cfx_anotar('módulo', p_clave || case when coalesce((p ->> 'prendido')::boolean, true) then ' prendido' else ' apagado' end);
    end if;
  end if;
  perform public.cfx_anotar('módulo', 'ficha ' || p_clave || ': ' || left(array_to_string(array(select jsonb_object_keys(p)), ', '), 120));
  return public.cfx_modulos_cm();
end $$;

-- Negocios por correo (o parte): sus derechos con origen y fecha + historial.
create or replace function public.cfx_modulo_negocio_admin(p_buscar text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b text := lower(trim(coalesce(p_buscar, '')));
begin
  perform public.cfx_es_admin();
  if length(b) < 3 then raise exception 'Escribe al menos 3 letras del correo'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('negocio', x.n, 'email', x.email, 'premium', public.cfx_negocio_premium(x.n),
      'derechos', (select coalesce(jsonb_agg(jsonb_build_object('modulo', m.modulo, 'nombre', coalesce(g.nombre, m.modulo), 'origen', m.origen, 'hasta', m.hasta,
          'vigente', m.hasta > now(), 'renovacion', m.renovacion_auto, 'congelado', m.precio_congelado, 'nota', m.nota) order by m.hasta desc), '[]')
        from public.cfx_modulos_negocio m left join public.cfx_modulos_registro g on g.clave = m.modulo where m.negocio = x.n),
      'historial', (select coalesce(jsonb_agg(jsonb_build_object('modulo', h.modulo, 'accion', h.accion, 'origen', h.origen, 'hasta', h.hasta, 'antes', h.antes,
          'quien', h.quien, 'motivo', h.motivo, 'creado', h.creado) order by h.creado desc), '[]')
        from (select * from public.cfx_modulos_historial where negocio = x.n order by creado desc limit 40) h)))
    from (select distinct on (n) n, email from (select public.cfx_negocio_cuenta(u.id) n, u.email from auth.users u where lower(u.email) like '%' || b || '%' limit 50) y
          where n is not null limit 10) x), '[]');
end $$;

-- Regalar / alargar / quitar a un negocio. p_dias: null = para siempre · 0 = quitar · N = días.
create or replace function public.cfx_modulo_derecho_admin(p_negocio uuid, p_item text, p_dias int, p_nota text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k text; h timestamptz; nom text;
begin
  perform public.cfx_es_admin();
  if p_negocio is null or cardinality(public.cfx_venta_modulos(p_item)) = 0 then raise exception 'Módulo no válido'; end if;
  if p_dias is not null and p_dias not between 0 and 3660 then raise exception 'De 0 a 3660 días (vacío = para siempre)'; end if;
  perform set_config('cfx.motivo', left(coalesce(nullif(trim(p_nota), ''), case when p_dias = 0 then 'quitado en el CM' else '🎁 regalo del CM' end), 200), true);
  perform set_config('cfx.quien', 'CM', true);
  foreach k in array public.cfx_venta_modulos(p_item) loop
    if p_dias = 0 then delete from public.cfx_modulos_negocio where negocio = p_negocio and modulo = k;
    else h := greatest(h, public.cfx_modulo_dar_derecho(p_negocio, k, p_dias, 'regalo', p_nota)); end if;
  end loop;
  nom := coalesce((select g.nombre from public.cfx_modulos_registro g where g.clave = p_item), public.cfx_venta() #>> array['packs', p_item, 'nombre'], p_item);
  if h is not null then perform public.cfx_avisar(p_negocio, '🎁 Te regalamos un módulo', nom ||
    case when h = 'infinity' then ' es tuyo para siempre.' else ' activo hasta el ' || to_char(h at time zone 'America/Santiago', 'DD/MM/YYYY') || '.' end); end if;
  perform public.cfx_anotar('módulo', case when p_dias = 0 then 'quitó ' else 'regaló ' || coalesce(p_dias::text, '∞') || ' días de ' end || p_item || ' a ' || p_negocio);
  return jsonb_build_object('ok', true, 'hasta', h);
end $$;

-- 🎁 Regalar en lote: {items:[...], segmento, nuevos_dias, emails:[...], dias (null = para siempre), nota}. Devuelve cuántos negocios.
create or replace function public.cfx_modulos_lote(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare its text[]; seg text := coalesce(p ->> 'segmento', 'todos'); dias int; n uuid; it text; k text; c int := 0; ems text[]; lista uuid[];
begin
  perform public.cfx_es_admin();
  its := array(select x from jsonb_array_elements_text(coalesce(p -> 'items', '[]')) x where cardinality(public.cfx_venta_modulos(x)) > 0);
  if cardinality(its) = 0 then raise exception 'Elige al menos un módulo o pack'; end if;
  if p ->> 'dias' is not null and ((p ->> 'dias') !~ '^\d{1,4}$' or (p ->> 'dias')::int not between 1 and 3660) then raise exception 'Días: de 1 a 3660 (vacío = para siempre)'; end if;
  dias := (p ->> 'dias')::int;
  ems := array(select lower(trim(x)) from jsonb_array_elements_text(coalesce(p -> 'emails', '[]')) x where trim(x) <> '');
  if cardinality(ems) > 0 then
    lista := array(select distinct public.cfx_negocio_cuenta(u.id) from auth.users u where lower(u.email) = any(ems) and public.cfx_negocio_cuenta(u.id) is not null);
    if cardinality(lista) = 0 then raise exception 'Ningún correo es de un negocio en esta app'; end if;
  else
    if seg not in ('todos', 'free', 'premium', 'nuevos') then raise exception 'Segmento no válido'; end if;
    lista := array(select x from public.cfx_modulos_negocios() x where public.cfx_modulo_segmento_ok(seg, (p ->> 'nuevos_dias')::int, null, x) limit 5000);
  end if;
  perform set_config('cfx.motivo', left(coalesce(nullif(trim(p ->> 'nota'), ''), '🎁 regalo en lote'), 200), true);
  perform set_config('cfx.quien', 'CM', true);
  foreach n in array lista loop
    foreach it in array its loop
      foreach k in array public.cfx_venta_modulos(it) loop perform public.cfx_modulo_dar_derecho(n, k, dias, 'regalo', p ->> 'nota'); end loop;
    end loop;
    perform public.cfx_avisar(n, '🎁 Te regalamos módulos', left(array_to_string(array(select coalesce((select g.nombre from public.cfx_modulos_registro g where g.clave = i), public.cfx_venta() #>> array['packs', i, 'nombre'], i) from unnest(its) i), ', '), 120) ||
      case when dias is null then ': son tuyos para siempre.' else ' por ' || dias || ' días. Míralos en 🧩 Módulos.' end);
    c := c + 1;
  end loop;
  perform public.cfx_anotar('módulo', 'regalo en lote a ' || c || ' negocio(s): ' || array_to_string(its, ', '));
  return jsonb_build_object('ok', true, 'negocios', c);
end $$;

-- 📢 Ofertas con fecha por segmento (amplía la campaña G74 b): tipo pct (−% al precio) o meses (🎁 se activan gratis).
create or replace function public.cfx_modulo_oferta_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare i bigint := nullif(p ->> 'id', '')::bigint; t text := p ->> 'tipo'; val int; its text[]; neg uuid[];
begin
  perform public.cfx_es_admin();
  if t not in ('pct', 'meses') then raise exception 'Elige el tipo: %% de descuento o meses gratis'; end if;
  if coalesce(p ->> 'valor', '') !~ '^\d{1,2}$' then raise exception 'Escribe el valor'; end if;
  val := (p ->> 'valor')::int;
  if (t = 'pct' and val not between 1 and 90) or (t = 'meses' and val not between 1 and 12) then raise exception 'Descuento de 1 a 90 %% · meses de 1 a 12'; end if;
  if coalesce(p ->> 'hasta', '') !~ '^\d{4}-\d{2}-\d{2}$' or (p ->> 'hasta')::date < public.cfx_modulos_hoy() then raise exception 'Elige la fecha de término (hoy o después)'; end if;
  if coalesce(p ->> 'segmento', 'todos') not in ('todos', 'free', 'premium', 'nuevos', 'elegidos') then raise exception 'Segmento no válido'; end if;
  its := case when jsonb_typeof(p -> 'items') = 'array' and jsonb_array_length(p -> 'items') > 0 then array(select x from jsonb_array_elements_text(p -> 'items') x) end;
  neg := case when p ->> 'segmento' = 'elegidos' then array(select distinct public.cfx_negocio_cuenta(u.id) from auth.users u
           where lower(u.email) in (select lower(trim(x)) from jsonb_array_elements_text(coalesce(p -> 'emails', '[]')) x) and public.cfx_negocio_cuenta(u.id) is not null) end;
  if p ->> 'segmento' = 'elegidos' and cardinality(neg) = 0 then raise exception 'Escribe los correos de los negocios elegidos'; end if;
  if i is null then
    insert into public.cfx_modulos_ofertas (nombre, tipo, valor, items, desde, hasta, segmento, nuevos_dias, negocios)
    values (left(coalesce(nullif(trim(p ->> 'nombre'), ''), case when t = 'pct' then val || '% de descuento' else val || ' meses gratis' end), 60), t, val, its,
      coalesce(nullif(p ->> 'desde', '')::date, public.cfx_modulos_hoy()), (p ->> 'hasta')::date, coalesce(p ->> 'segmento', 'todos'), nullif(p ->> 'nuevos_dias', '')::int, neg);
  else
    update public.cfx_modulos_ofertas set nombre = left(coalesce(nullif(trim(p ->> 'nombre'), ''), nombre), 60), tipo = t, valor = val, items = its,
      desde = coalesce(nullif(p ->> 'desde', '')::date, desde), hasta = (p ->> 'hasta')::date, segmento = coalesce(p ->> 'segmento', 'todos'),
      nuevos_dias = nullif(p ->> 'nuevos_dias', '')::int, negocios = neg, activo = coalesce((p ->> 'activo')::boolean, true) where id = i;
  end if;
  perform public.cfx_anotar('módulos', 'oferta ' || t || ' ' || val || ' hasta ' || (p ->> 'hasta'));
  return public.cfx_modulos_cm();
end $$;
create or replace function public.cfx_modulo_oferta_fin(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  update public.cfx_modulos_ofertas set activo = false where id = p_id;  -- queda en el historial
  return public.cfx_modulos_cm();
end $$;
-- 🏷️ Cupones de módulos: {codigo, tipo pct|meses, valor, items, hasta, usos_max, segmento, nuevos_dias, emails, activo}.
create or replace function public.cfx_modulo_cupon_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare cod text := upper(trim(coalesce(p ->> 'codigo', ''))); t text := p ->> 'tipo'; val int; neg uuid[];
begin
  perform public.cfx_es_admin();
  if cod !~ '^[A-Z0-9_-]{3,20}$' then raise exception 'Código: de 3 a 20 letras o números, sin espacios'; end if;
  if t not in ('pct', 'meses') then raise exception 'Elige el tipo: %% o meses gratis'; end if;
  if coalesce(p ->> 'valor', '') !~ '^\d{1,2}$' then raise exception 'Escribe el valor'; end if;
  val := (p ->> 'valor')::int;
  if (t = 'pct' and val not between 1 and 90) or (t = 'meses' and val not between 1 and 12) then raise exception 'Descuento de 1 a 90 %% · meses de 1 a 12'; end if;
  if coalesce(p ->> 'hasta', '') <> '' and (p ->> 'hasta') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Fecha no válida'; end if;
  if coalesce(p ->> 'usos_max', '') <> '' and (p ->> 'usos_max') !~ '^\d{1,6}$' then raise exception 'Usos máximos no válidos'; end if;
  if coalesce(p ->> 'segmento', 'todos') not in ('todos', 'free', 'premium', 'nuevos', 'elegidos') then raise exception 'Segmento no válido'; end if;
  neg := case when p ->> 'segmento' = 'elegidos' then array(select distinct public.cfx_negocio_cuenta(u.id) from auth.users u
           where lower(u.email) in (select lower(trim(x)) from jsonb_array_elements_text(coalesce(p -> 'emails', '[]')) x) and public.cfx_negocio_cuenta(u.id) is not null) end;
  insert into public.cfx_modulos_cupones (codigo, tipo, valor, items, hasta, usos_max, segmento, nuevos_dias, negocios, activo)
  values (cod, t, val, case when jsonb_typeof(p -> 'items') = 'array' and jsonb_array_length(p -> 'items') > 0 then array(select x from jsonb_array_elements_text(p -> 'items') x) end,
    nullif(p ->> 'hasta', '')::date, nullif(p ->> 'usos_max', '')::int, coalesce(p ->> 'segmento', 'todos'), nullif(p ->> 'nuevos_dias', '')::int, neg, coalesce((p ->> 'activo')::boolean, true))
  on conflict (codigo) do update set tipo = excluded.tipo, valor = excluded.valor, items = excluded.items, hasta = excluded.hasta, usos_max = excluded.usos_max,
    segmento = excluded.segmento, nuevos_dias = excluded.nuevos_dias, negocios = excluded.negocios, activo = excluded.activo;
  perform public.cfx_anotar('módulos', 'cupón ' || cod);
  return public.cfx_modulos_cm();
end $$;

-- 📊 Métricas por módulo: activos por origen, ingresos del mes, prueba → pago, bajas (30 días), ranking.
create or replace function public.cfx_modulos_metricas() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare ini timestamptz := date_trunc('month', now() at time zone 'America/Santiago') at time zone 'America/Santiago';
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('mes', to_char(now() at time zone 'America/Santiago', 'MM/YYYY'),
    'ingresos_mes', (select coalesce(sum(monto), 0) from public.cfx_pagos where estado = 'aprobado' and producto is not null and resuelto >= ini),
    'modulos', coalesce((select jsonb_agg(x order by (x ->> 'pagando')::int desc, (x ->> 'activos')::int desc) from (
      select jsonb_build_object('clave', r.clave, 'nombre', r.nombre,
        'activos', (select count(*) from public.cfx_modulos_negocio m where m.modulo = r.clave and m.hasta > now()),
        'pagando', (select count(*) from public.cfx_modulos_negocio m where m.modulo = r.clave and m.hasta > now() and m.origen = 'pago'),
        'origenes', (select coalesce(jsonb_object_agg(origen, c), '{}') from (select m.origen, count(*) c from public.cfx_modulos_negocio m where m.modulo = r.clave and m.hasta > now() group by m.origen) o),
        'ingresos_mes', (select coalesce(sum(p.monto), 0) from public.cfx_pagos p where p.estado = 'aprobado' and p.producto = r.clave and p.resuelto >= ini),
        'pruebas', (select count(*) from public.cfx_modulos_pruebas t where t.item = r.clave),
        'convertidos', (select count(distinct t.negocio) from public.cfx_modulos_pruebas t where t.item = r.clave
           and exists (select 1 from public.cfx_modulos_historial h where h.negocio = t.negocio and h.modulo = r.clave and h.origen = 'pago' and h.creado >= t.creado)),
        'bajas', (select count(*) from public.cfx_modulos_bajas b where b.item = r.clave and b.creado > now() - interval '30 days')
                 + (select count(*) from public.cfx_modulos_negocio m where m.modulo = r.clave and m.origen = 'pago' and m.hasta between now() - interval '30 days' and now())) x
      from public.cfx_modulos_registro r) z), '[]'),
    'packs', coalesce((select jsonb_agg(jsonb_build_object('clave', p.producto, 'ingresos_mes', p.s)) from (select producto, sum(monto) s from public.cfx_pagos
       where estado = 'aprobado' and resuelto >= ini and producto is not null and public.cfx_venta() #> array['packs', producto] is not null group by producto) p), '[]'));
end $$;

-- 5) 🔀 TRANSICIÓN al prender la venta: 🎁 N meses (config 'transicion_meses', 3; 0 = nada) de los módulos que cada negocio USÓ.
-- Gancho opcional de la app: cfx_modulos_usados_app(uuid) → text[] (sin gancho: los módulos prendidos que no son gratis ni vienen en su plan).
-- p_confirmar false = vista previa. true = da los regalos (origen 'transicion'), avisa a cada negocio y prende la venta.
create or replace function public.cfx_modulos_usados(p_negocio uuid) returns text[]
language plpgsql stable security definer set search_path = '' as $$
declare r text[];
begin
  if to_regprocedure('public.cfx_modulos_usados_app(uuid)') is not null then
    begin execute 'select public.cfx_modulos_usados_app($1)' into r using p_negocio; exception when others then r := null; end;
  end if;
  return array(select k from unnest(coalesce(r, public.cfx_modulos_de_app())) k where public.cfx_modulo(k) and not public.cfx_modulo_gratis(k)
    and public.cfx_modulo_nota(k) is null and not public.cfx_modulo_plan(k, p_negocio));
end $$;
create or replace function public.cfx_modulos_transicion(p_confirmar boolean, p_meses int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb := public.cfx_venta(); m int; n uuid; u text[]; k text; neg int := 0; cuenta jsonb := '{}'; tot int := 0;
begin
  perform public.cfx_es_admin();
  m := greatest(0, least(12, coalesce(p_meses, (v ->> 'transicion_meses')::int, 3)));
  if public.cfx_venta_on() and p_confirmar then raise exception 'La venta de módulos ya está prendida en esta app'; end if;
  if p_confirmar then perform set_config('cfx.motivo', '🔀 transición: ' || m || ' mes(es) de regalo', true); perform set_config('cfx.quien', 'CM', true); end if;
  for n in select x from public.cfx_modulos_negocios() x limit 5000 loop
    u := array(select k2 from unnest(public.cfx_modulos_usados(n)) k2 where not exists (select 1 from public.cfx_modulos_negocio d where d.negocio = n and d.modulo = k2 and d.hasta > now()));
    if cardinality(u) = 0 then continue; end if;
    neg := neg + 1; tot := tot + cardinality(u);
    foreach k in array u loop cuenta := jsonb_set(cuenta, array[k], to_jsonb(coalesce((cuenta ->> k)::int, 0) + 1)); end loop;
    if p_confirmar and m > 0 then
      foreach k in array u loop
        insert into public.cfx_modulos_negocio as d (negocio, modulo, hasta, origen, nota) values (n, k, now() + make_interval(months => m), 'transicion', '🔀 regalo de bienvenida')
        on conflict (negocio, modulo) do update set hasta = excluded.hasta, origen = 'transicion', nota = excluded.nota, avisado = null, renovacion_auto = false where d.hasta <= now();
      end loop;
      perform public.cfx_avisar(n, '🎁 ' || m || (case when m = 1 then ' mes' else ' meses' end) || ' de regalo en tus módulos', 'Los módulos que usas ahora se venden aparte. Te regalamos ' || m ||
        (case when m = 1 then ' mes' else ' meses' end) || ': siguen activos hasta el ' || to_char((now() + make_interval(months => m)) at time zone 'America/Santiago', 'DD/MM/YYYY') ||
        '. Después eliges cuáles mantener en 🧩 Módulos. Tus datos quedan siempre.');
    end if;
  end loop;
  if p_confirmar then
    update public.cfx_config set valor = valor || jsonb_build_object('activo', true, 'transicion', jsonb_build_object('fecha', now(), 'meses', m, 'negocios', neg)) where clave = 'modulos_venta';
    perform public.cfx_anotar('módulos', 'venta prendida con transición: ' || neg || ' negocio(s), ' || m || ' mes(es) de regalo');
  end if;
  return jsonb_build_object('ok', true, 'confirmado', p_confirmar, 'meses', m, 'negocios', neg, 'derechos', tot, 'modulos', cuenta,
    'total', (select count(*) from public.cfx_modulos_negocios()));
end $$;

-- 🔧 Túnel (solo lectura, para Claude con la llave del túnel G155): cómo están los módulos en esta base.
create or replace function public.cfx_tunel_modulos() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not public.cfx_tunel_ok() then raise exception 'Sin acceso'; end if;
  return jsonb_build_object('venta', public.cfx_venta_on(), 'registro', (select count(*) from public.cfx_modulos_registro),
    'prendidos', (select count(*) from public.cfx_modulos_registro where prendido),
    'negocios', (select count(*) from public.cfx_modulos_negocios()),
    'derechos', (select coalesce(jsonb_object_agg(modulo, o), '{}') from (select modulo, jsonb_object_agg(origen, c) o from (select modulo, origen, count(*) c from public.cfx_modulos_negocio
                 where hasta > now() group by modulo, origen) a group by modulo) b));
end $$;

revoke all on function public.cfx_modulos_negocios(), public.cfx_modulos_hoy(), public.cfx_modulo_segmento_ok(text, int, uuid[], uuid), public.cfx_modulo_item_en(text, text[]),
  public.cfx_modulo_oferta_pct(text, uuid), public.cfx_modulo_oferta_meses(text, uuid), public.cfx_modulo_cantidad_pct(text, uuid), public.cfx_modulo_lanzamiento(text),
  public.cfx_modulo_cupon(text, text, uuid), public.cfx_modulo_precio_neg(text, uuid, text), public.cfx_modulos_al_pagar(), public.cfx_modulos_sub_t(),
  public.cfx_modulo_dar_derecho(uuid, text, int, text, text), public.cfx_modulos_usados(uuid) from public, anon, authenticated;
revoke all on function public.cfx_modulo_cupon_ver(text, text), public.cfx_modulo_cupon_usar(text, text), public.cfx_modulo_baja(text, text), public.cfx_modulo_quedarse(text),
  public.cfx_modulos_cm(), public.cfx_modulo_ficha_guardar(text, jsonb), public.cfx_modulo_negocio_admin(text), public.cfx_modulo_derecho_admin(uuid, text, int, text),
  public.cfx_modulos_lote(jsonb), public.cfx_modulo_oferta_guardar(jsonb), public.cfx_modulo_oferta_fin(bigint), public.cfx_modulo_cupon_guardar(jsonb),
  public.cfx_modulos_metricas(), public.cfx_modulos_transicion(boolean, int), public.cfx_tunel_modulos() from public, anon;
grant execute on function public.cfx_modulo_cupon_ver(text, text), public.cfx_modulo_cupon_usar(text, text), public.cfx_modulo_baja(text, text), public.cfx_modulo_quedarse(text),
  public.cfx_modulos_cm(), public.cfx_modulo_ficha_guardar(text, jsonb), public.cfx_modulo_negocio_admin(text), public.cfx_modulo_derecho_admin(uuid, text, int, text),
  public.cfx_modulos_lote(jsonb), public.cfx_modulo_oferta_guardar(jsonb), public.cfx_modulo_oferta_fin(bigint), public.cfx_modulo_cupon_guardar(jsonb),
  public.cfx_modulos_metricas(), public.cfx_modulos_transicion(boolean, int) to authenticated;
grant execute on function public.cfx_tunel_modulos() to anon, authenticated;
-- ---------- Chat entre personas (C14): las mismas reglas en todas las apps (módulo 'chat') ----------
-- Reglas: hasta N mensajes seguidos sin respuesta (el gancho decide N; null = sin límite, p. ej. el admin), 100 al día,
-- bloquear (ninguno de los dos escribe), reportar (le llega al admin) y borrar la conversación (para los dos).
-- Ganchos que pone cada app que usa el chat (y 'chat' en cfx_modulos_app()):
--   cfx_chat_puede(a, b) boolean         ¿a puede escribirle a b?
--   cfx_chat_seguidos(a, b) int          mensajes seguidos sin respuesta (null = sin límite)
--   cfx_chat_quien(u) jsonb              {"nombre": ..., "rol": ...} para la lista y los reportes
--   cfx_chat_aviso(para, de, texto) void push al que recibe (con el link a la conversación)
--   cfx_chat_suspender(u) void           el admin suspende una cuenta reportada
create table if not exists public.cfx_mensajes (
  id      uuid primary key default gen_random_uuid(),
  de      uuid not null references auth.users (id) on delete cascade,
  para    uuid not null references auth.users (id) on delete cascade,
  texto   text not null check (char_length(texto) between 1 and 1000),
  creado  timestamptz not null default now(),
  leido   timestamptz
);
create index if not exists cfx_mensajes_par_idx on public.cfx_mensajes (least(de, para), greatest(de, para), creado desc);
create index if not exists cfx_mensajes_para_idx on public.cfx_mensajes (para) where leido is null;
create index if not exists cfx_mensajes_de_idx on public.cfx_mensajes (de, creado);
create index if not exists cfx_mensajes_creado_idx on public.cfx_mensajes (creado);
create table if not exists public.cfx_bloqueos (
  quien   uuid not null references auth.users (id) on delete cascade,
  a       uuid not null references auth.users (id) on delete cascade,
  creado  timestamptz not null default now(),
  primary key (quien, a)
);
create table if not exists public.cfx_reportes (
  id        uuid primary key default gen_random_uuid(),
  quien     uuid not null references auth.users (id) on delete cascade,
  a         uuid not null references auth.users (id) on delete cascade,
  mensaje   uuid references public.cfx_mensajes (id) on delete set null,
  motivo    text not null,
  extracto  text not null default '',
  resuelto  boolean not null default false,
  creado    timestamptz not null default now()
);
alter table public.cfx_mensajes enable row level security;
alter table public.cfx_bloqueos enable row level security;
alter table public.cfx_reportes enable row level security;
revoke all on public.cfx_mensajes, public.cfx_bloqueos, public.cfx_reportes from anon, authenticated;

create or replace function public.cfx_msg_listo() returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Inicia sesión primero'; end if;
  if not public.cfx_modulo('chat') then raise exception 'El chat no está disponible en esta app'; end if;
  return auth.uid();
end $$;

create or replace function public.cfx_msg_bloqueado(p_uno uuid, p_otro uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  return exists (select 1 from public.cfx_bloqueos x where (x.quien = p_uno and x.a = p_otro) or (x.quien = p_otro and x.a = p_uno));
end $$;

-- Cuántos me quedan seguidos con "otro": {"restantes": n, "limite": n} (null = sin límite).
create or replace function public.cfx_msg_restantes(p_otro uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo(); lim int := public.cfx_chat_seguidos(u, p_otro); n int;
begin
  if lim is null then return jsonb_build_object('restantes', null, 'limite', null); end if;
  select count(*) into n from public.cfx_mensajes m where m.de = u and m.para = p_otro
    and m.creado > coalesce((select max(x.creado) from public.cfx_mensajes x where x.de = p_otro and x.para = u), '-infinity');
  return jsonb_build_object('restantes', greatest(0, lim - n), 'limite', lim);
end $$;

-- Enviar: {"ok": true, "id", "restantes"} o {"ok": false, "error"}.
create or replace function public.cfx_msg_enviar(p_para uuid, p_texto text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo(); t text := trim(coalesce(p_texto, '')); lim int; r jsonb; i uuid;
begin
  if t = '' then return jsonb_build_object('ok', false, 'error', 'Escribe un mensaje'); end if;
  if char_length(t) > 1000 then return jsonb_build_object('ok', false, 'error', 'Máximo 1000 caracteres por mensaje'); end if;
  if p_para is null or not coalesce(public.cfx_chat_puede(u, p_para), false) then
    return jsonb_build_object('ok', false, 'error', 'No puedes escribirle a esta cuenta');
  end if;
  lim := public.cfx_chat_seguidos(u, p_para);
  -- G19: con el chat a la venta, el negocio de la conversación debe tenerlo (con soporte siempre se puede).
  if lim is not null and public.cfx_chat_seguidos(p_para, u) is not null and public.cfx_venta_activa('chat') then
    if public.cfx_negocio_cuenta(u) is not null and not public.cfx_modulo_de('chat', public.cfx_negocio_cuenta(u)) then
      return jsonb_build_object('ok', false, 'error', 'El chat es un módulo. Actívalo en Ajustes → 🧩 Módulos');
    end if;
    if public.cfx_negocio_cuenta(p_para) is not null and not public.cfx_modulo_de('chat', public.cfx_negocio_cuenta(p_para)) then
      return jsonb_build_object('ok', false, 'error', 'Esta tienda no tiene chat. Escríbele por WhatsApp');
    end if;
  end if;
  if lim is not null then
    if public.cfx_msg_bloqueado(u, p_para) then return jsonb_build_object('ok', false, 'error', 'La conversación está bloqueada'); end if;
    if (public.cfx_msg_restantes(p_para) ->> 'restantes')::int <= 0 then
      return jsonb_build_object('ok', false, 'error', case when lim = 1
        then 'Envías 1 mensaje a la vez. Espera la respuesta para escribir de nuevo.'
        else 'Ya enviaste ' || lim || ' mensajes seguidos. Espera la respuesta para escribir de nuevo.' end);
    end if;
    if (select count(*) from public.cfx_mensajes where de = u and creado > now() - interval '1 day') >= 100 then
      return jsonb_build_object('ok', false, 'error', 'Llegaste al máximo de 100 mensajes por día');
    end if;
  end if;
  insert into public.cfx_mensajes (de, para, texto) values (u, p_para, t) returning id into i;
  perform public.cfx_chat_aviso(p_para, u, t);
  r := public.cfx_msg_restantes(p_para);
  return jsonb_build_object('ok', true, 'id', i, 'restantes', r -> 'restantes');
end $$;

-- Mis conversaciones: [{otro, nombre, rol, ultimo, ultimo_at, mio, no_leidos, bloqueado}] (las 100 más recientes).
create or replace function public.cfx_msg_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo();
begin
  return coalesce((with z as (select case when m.de = u then m.para else m.de end as otro, m.texto, m.creado, m.de = u as mio
                               from public.cfx_mensajes m where m.de = u or m.para = u),
                          l as (select distinct on (otro) * from z order by otro, creado desc),
                          t as (select * from l order by creado desc limit 100)
    select jsonb_agg(jsonb_build_object('otro', t.otro, 'nombre', coalesce(q.v ->> 'nombre', 'Cuenta'), 'rol', coalesce(q.v ->> 'rol', ''),
      'ultimo', t.texto, 'ultimo_at', t.creado, 'mio', t.mio,
      'no_leidos', (select count(*) from public.cfx_mensajes x where x.de = t.otro and x.para = u and x.leido is null),
      'bloqueado', exists (select 1 from public.cfx_bloqueos b where b.quien = u and b.a = t.otro)) order by t.creado desc)
    from t cross join lateral (select public.cfx_chat_quien(t.otro) as v) q), '[]');
end $$;

create or replace function public.cfx_msg_sin_leer() returns int
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not public.cfx_modulo('chat') then return 0; end if;
  return (select count(*)::int from public.cfx_mensajes where para = auth.uid() and leido is null);
end $$;

-- Una conversación (las últimas 200; marca como leídos los recibidos): [{id, mio, texto, creado, leido}].
create or replace function public.cfx_msg_hilo(p_otro uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo();
begin
  update public.cfx_mensajes set leido = now() where de = p_otro and para = u and leido is null;
  return coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'mio', m.de = u, 'texto', m.texto, 'creado', m.creado, 'leido', m.leido) order by m.creado)
    from (select * from public.cfx_mensajes x where (x.de = u and x.para = p_otro) or (x.de = p_otro and x.para = u)
          order by x.creado desc limit 200) m), '[]');
end $$;

create or replace function public.cfx_msg_bloquear(p_otro uuid, p_bloquear boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo();
begin
  if p_otro is null or p_otro = u then raise exception 'Cuenta no válida'; end if;
  if p_bloquear then insert into public.cfx_bloqueos (quien, a) values (u, p_otro) on conflict do nothing;
  else delete from public.cfx_bloqueos where quien = u and a = p_otro; end if;
end $$;

create or replace function public.cfx_msg_reportar(p_mensaje uuid, p_motivo text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo(); m public.cfx_mensajes;
begin
  select * into m from public.cfx_mensajes where id = p_mensaje and para = u;
  if m.id is null then return jsonb_build_object('ok', false, 'error', 'Mensaje no encontrado'); end if;
  if (select count(*) from public.cfx_reportes where quien = u and creado > now() - interval '1 day') >= 10 then
    return jsonb_build_object('ok', false, 'error', 'Máximo 10 reportes por día');
  end if;
  insert into public.cfx_reportes (quien, a, mensaje, motivo, extracto)
  values (u, m.de, m.id, left(coalesce(nullif(trim(p_motivo), ''), 'Sin motivo'), 300), left(m.texto, 300));
  perform public.cfx_avisar_admin('🚩 Nuevo reporte en el chat', left(m.texto, 100));
  return jsonb_build_object('ok', true);
end $$;

-- Borra la conversación completa (para los dos).
create or replace function public.cfx_msg_borrar(p_otro uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare u uuid := public.cfx_msg_listo(); n int;
begin
  delete from public.cfx_mensajes where (de = u and para = p_otro) or (de = p_otro and para = u);
  get diagnostics n = row_count;
  return n;
end $$;

-- Administrador: reportes sin resolver y resolverlos (descartar o suspender a la cuenta reportada).
create or replace function public.cfx_msg_reportes() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'motivo', r.motivo, 'extracto', r.extracto, 'creado', r.creado,
      'quien', coalesce(public.cfx_chat_quien(r.quien) ->> 'nombre', ''), 'a', coalesce(public.cfx_chat_quien(r.a) ->> 'nombre', ''),
      'quien_email', (select email from auth.users where id = r.quien), 'a_email', (select email from auth.users where id = r.a)) order by r.creado desc)
    from public.cfx_reportes r where not r.resuelto), '[]');
end $$;

create or replace function public.cfx_msg_resolver(p_id uuid, p_suspender boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.cfx_reportes;
begin
  perform public.cfx_es_admin();
  update public.cfx_reportes set resuelto = true where id = p_id and not resuelto returning * into r;
  if r.id is null then raise exception 'El reporte ya fue atendido'; end if;
  if p_suspender then perform public.cfx_chat_suspender(r.a); end if;
  perform public.cfx_anotar('reporte chat', case when p_suspender then 'suspendida ' else 'descartado ' end || coalesce((select email from auth.users where id = r.a), ''));
end $$;

revoke all on function public.cfx_msg_listo(), public.cfx_msg_bloqueado(uuid, uuid) from public, anon, authenticated;
revoke all on function public.cfx_msg_restantes(uuid), public.cfx_msg_enviar(uuid, text), public.cfx_msg_lista(), public.cfx_msg_sin_leer(),
  public.cfx_msg_hilo(uuid), public.cfx_msg_bloquear(uuid, boolean), public.cfx_msg_reportar(uuid, text), public.cfx_msg_borrar(uuid),
  public.cfx_msg_reportes(), public.cfx_msg_resolver(uuid, boolean) from public, anon;
grant execute on function public.cfx_msg_restantes(uuid), public.cfx_msg_enviar(uuid, text), public.cfx_msg_lista(), public.cfx_msg_sin_leer(),
  public.cfx_msg_hilo(uuid), public.cfx_msg_bloquear(uuid, boolean), public.cfx_msg_reportar(uuid, text), public.cfx_msg_borrar(uuid),
  public.cfx_msg_reportes(), public.cfx_msg_resolver(uuid, boolean) to authenticated;

-- ---------- G128 💬 Chat DEL PEDIDO (hilo ligado a una referencia, no aparece en Mensajes) ----------
-- Solo para clientes CON cuenta y su tienda. Sin cuenta: el enlace /r/ + WhatsApp. Es parte del pedido (no es el módulo 'chat').
-- A los 7 días de cerrado el pedido se borran sus mensajes (cron diario 'cfx-hilos'); el pedido queda como registro.
-- Ganchos que pone cada app que lo usa (sin ganchos todo responde "no disponible"):
--   cfx_hilo_app(ref, u) jsonb   {"ok": bool, "tienda": bool, "cerrado": timestamptz|null, "existe": bool}
--                                 ¿u participa en el hilo ref? (u null = la limpieza pregunta si existe y cuándo cerró)
--   cfx_hilo_aviso_app(ref, de, texto) void  push al otro lado (con el link al pedido)
create table if not exists public.cfx_hilos (
  id      uuid primary key default gen_random_uuid(),
  ref     text not null check (char_length(ref) between 3 and 80),
  de      uuid not null references auth.users (id) on delete cascade,
  tienda  boolean not null default false,
  texto   text not null check (char_length(texto) between 1 and 1000),
  creado  timestamptz not null default now(),
  leido   timestamptz
);
create index if not exists cfx_hilos_ref_idx on public.cfx_hilos (ref, creado);
create index if not exists cfx_hilos_de_idx on public.cfx_hilos (de, creado);
alter table public.cfx_hilos enable row level security;
revoke all on public.cfx_hilos from anon, authenticated;

create or replace function public.cfx_hilo_quien(p_ref text, u uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  if to_regprocedure('public.cfx_hilo_app(text,uuid)') is null or coalesce(p_ref, '') = '' then return jsonb_build_object('ok', false, 'existe', false); end if;
  execute 'select public.cfx_hilo_app($1, $2)' into r using left(p_ref, 80), u;
  return coalesce(r, jsonb_build_object('ok', false, 'existe', false));
end $$;

-- Ver el hilo (marca como leídos los del otro lado): {"ok", "abierto", "mensajes": [{id, mio, tienda, texto, creado, leido}]}.
create or replace function public.cfx_hilo_ver(p_ref text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare q jsonb := public.cfx_hilo_quien(p_ref, auth.uid()); t boolean;
begin
  if auth.uid() is null or not coalesce((q ->> 'ok')::boolean, false) then return jsonb_build_object('ok', false, 'error', 'Chat no disponible para este pedido'); end if;
  t := coalesce((q ->> 'tienda')::boolean, false);
  update public.cfx_hilos set leido = now() where ref = p_ref and tienda <> t and leido is null;
  return jsonb_build_object('ok', true, 'abierto', q ->> 'cerrado' is null, 'cerrado', q -> 'cerrado',
    'mensajes', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'mio', m.de = auth.uid(), 'tienda', m.tienda, 'texto', m.texto,
      'creado', m.creado, 'leido', m.leido) order by m.creado)
      from (select * from public.cfx_hilos where ref = p_ref order by creado desc limit 200) m), '[]'));
end $$;

-- Escribir: hasta 1000 caracteres, 60 al día por persona y 200 por pedido. Se puede hasta que se borra (7 días después de cerrar).
create or replace function public.cfx_hilo_enviar(p_ref text, p_texto text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare q jsonb := public.cfx_hilo_quien(p_ref, auth.uid()); t text := trim(coalesce(p_texto, '')); i uuid;
begin
  if auth.uid() is null or not coalesce((q ->> 'ok')::boolean, false) then return jsonb_build_object('ok', false, 'error', 'Chat no disponible para este pedido'); end if;
  if t = '' then return jsonb_build_object('ok', false, 'error', 'Escribe un mensaje'); end if;
  if char_length(t) > 1000 then return jsonb_build_object('ok', false, 'error', 'Máximo 1000 caracteres por mensaje'); end if;
  if (q ->> 'cerrado') is not null and (q ->> 'cerrado')::timestamptz < now() - interval '7 days' then
    return jsonb_build_object('ok', false, 'error', 'Este pedido cerró hace más de 7 días');
  end if;
  if (select count(*) from public.cfx_hilos where de = auth.uid() and creado > now() - interval '1 day') >= 60 then
    return jsonb_build_object('ok', false, 'error', 'Llegaste al máximo de 60 mensajes por día');
  end if;
  if (select count(*) from public.cfx_hilos where ref = p_ref) >= 200 then
    return jsonb_build_object('ok', false, 'error', 'Este pedido llegó a 200 mensajes: sigue por WhatsApp');
  end if;
  insert into public.cfx_hilos (ref, de, tienda, texto) values (p_ref, auth.uid(), coalesce((q ->> 'tienda')::boolean, false), t) returning id into i;
  if to_regprocedure('public.cfx_hilo_aviso_app(text,uuid,text)') is not null then
    begin execute 'select public.cfx_hilo_aviso_app($1, $2, $3)' using p_ref, auth.uid(), t; exception when others then null; end;
  end if;
  return jsonb_build_object('ok', true, 'id', i);
end $$;

-- Sin leer por hilo, para las listas: [{ref, n}] (solo los refs donde participo; máx. 300).
create or replace function public.cfx_hilos_sin_leer(p_refs text[]) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then return '[]'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('ref', z.ref, 'n', z.n)) from (
    select r.ref, (select count(*)::int from public.cfx_hilos h where h.ref = r.ref and h.leido is null and h.tienda <> (w.q ->> 'tienda')::boolean) n
    from (select distinct x as ref from unnest((coalesce(p_refs, '{}'::text[]))[1:300]) x
          where exists (select 1 from public.cfx_hilos h where h.ref = x and h.leido is null)) r
    cross join lateral (select public.cfx_hilo_quien(r.ref, auth.uid()) q) w
    where coalesce((w.q ->> 'ok')::boolean, false)) z where z.n > 0), '[]');
end $$;

-- Cada noche: borra los mensajes de pedidos cerrados hace más de 7 días (o que ya no existen).
create or replace function public.cfx_hilos_limpiar() returns int
language plpgsql security definer set search_path = '' as $$
declare r text; q jsonb; n int := 0; k int;
begin
  for r in select distinct ref from public.cfx_hilos loop
    q := public.cfx_hilo_quien(r, null);
    if not coalesce((q ->> 'existe')::boolean, false) or ((q ->> 'cerrado') is not null and (q ->> 'cerrado')::timestamptz < now() - interval '7 days') then
      delete from public.cfx_hilos where ref = r;
      get diagnostics k = row_count; n := n + k;
    end if;
  end loop;
  return n;
end $$;
revoke all on function public.cfx_hilo_quien(text, uuid), public.cfx_hilos_limpiar() from public, anon, authenticated;
revoke all on function public.cfx_hilo_ver(text), public.cfx_hilo_enviar(text, text), public.cfx_hilos_sin_leer(text[]) from public, anon;
grant execute on function public.cfx_hilo_ver(text), public.cfx_hilo_enviar(text, text), public.cfx_hilos_sin_leer(text[]) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-hilos';
  perform cron.schedule('cfx-hilos', '52 7 * * *', 'select public.cfx_hilos_limpiar()');
exception when others then
  raise notice 'Limpieza del chat de pedidos no programada (%).', sqlerrm;
end $$;
-- ---------- Calificaciones en dos direcciones (C15): el cliente califica al negocio y el negocio al cliente (módulo 'calificaciones') ----------
-- Una calificación por "ref" (pedido, reserva, arriendo…) y por lado. Estrellas 1-5 y comentario opcional (300).
-- Gancho que pone cada app que las usa (y 'calificaciones' en cfx_modulos_app()):
--   cfx_calif_ref(ref, u) jsonb   quién califica esa ref: {"ref": text, "negocio": uuid, "cliente": uuid|null, "cliente_ref": text|null, "de_negocio": bool}
--                                 ("ref" = la referencia de verdad, p. ej. el id del pedido cuando llega su token)
--                                 o {"error": "..."} (no existe, aún no se puede, no es tuyo). u puede ser null (invitado con token).
-- Para mostrar: cfx_calif_negocio(n) y cfx_calif_cliente(c, ref) → {"promedio", "total"}; cfx_calif_hecha(ref, de_negocio).
-- Si el módulo está apagado no se califica, los promedios vuelven null y cfx_calif_hecha dice true (no aparece "Califica").
create table if not exists public.cfx_calificaciones (
  ref          text not null,
  de_negocio   boolean not null,
  negocio_id   uuid not null,
  cliente_id   uuid references auth.users (id) on delete set null,
  cliente_ref  text,
  estrellas    int not null check (estrellas between 1 and 5),
  comentario   text not null default '' check (char_length(comentario) <= 300),
  creado       timestamptz not null default now(),
  primary key (ref, de_negocio)
);
create index if not exists cfx_calif_negocio_idx on public.cfx_calificaciones (negocio_id) where not de_negocio;
create index if not exists cfx_calif_cliente_idx on public.cfx_calificaciones (cliente_id) where de_negocio;
create index if not exists cfx_calif_cref_idx on public.cfx_calificaciones (cliente_ref) where de_negocio and cliente_ref is not null;
alter table public.cfx_calificaciones enable row level security;
revoke all on public.cfx_calificaciones from anon, authenticated;

-- Calificar: {"ok": true} o {"ok": false, "error"}.
create or replace function public.cfx_calificar(p_ref text, p_estrellas int, p_comentario text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  if not public.cfx_modulo('calificaciones') then return jsonb_build_object('ok', false, 'error', 'Las calificaciones no están disponibles'); end if;
  if p_estrellas is null or p_estrellas < 1 or p_estrellas > 5 then return jsonb_build_object('ok', false, 'error', 'Elige de 1 a 5 estrellas'); end if;
  if coalesce(trim(p_ref), '') = '' then return jsonb_build_object('ok', false, 'error', 'No encontrado'); end if;
  r := public.cfx_calif_ref(p_ref, auth.uid());
  if r is null or r ? 'error' or r ->> 'negocio' is null then return jsonb_build_object('ok', false, 'error', coalesce(r ->> 'error', 'No encontrado')); end if;
  if not public.cfx_modulo_de('calificaciones', (r ->> 'negocio')::uuid) then return jsonb_build_object('ok', false, 'error', 'Las calificaciones no están disponibles'); end if;
  insert into public.cfx_calificaciones (ref, de_negocio, negocio_id, cliente_id, cliente_ref, estrellas, comentario)
  values (coalesce(r ->> 'ref', p_ref), coalesce((r ->> 'de_negocio')::boolean, false), (r ->> 'negocio')::uuid, (r ->> 'cliente')::uuid,
          nullif(left(r ->> 'cliente_ref', 60), ''), p_estrellas, left(trim(coalesce(p_comentario, '')), 300))
  on conflict (ref, de_negocio) do nothing;
  if not found then return jsonb_build_object('ok', false, 'error', 'Ya fue calificado'); end if;
  return jsonb_build_object('ok', true);
end $$;

-- ¿Ya calificó ese lado? (con el módulo apagado: true, para no pedirlo)
create or replace function public.cfx_calif_hecha(p_ref text, p_de_negocio boolean) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.cfx_modulo('calificaciones') then return true; end if;
  if public.cfx_venta_activa('calificaciones') and not coalesce(public.cfx_modulo_de('calificaciones', (public.cfx_calif_ref(p_ref, auth.uid()) ->> 'negocio')::uuid), false) then return true; end if;
  return exists (select 1 from public.cfx_calificaciones where ref = p_ref and de_negocio = p_de_negocio);
end $$;

-- Lo que los clientes dicen del negocio.
create or replace function public.cfx_calif_negocio(p_negocio uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.cfx_modulo_de('calificaciones', p_negocio) then return null; end if;
  return (select jsonb_build_object('promedio', round(avg(estrellas), 1), 'total', count(*))
          from public.cfx_calificaciones where negocio_id = p_negocio and not de_negocio);
end $$;

-- Lo que los negocios dicen del cliente (por su cuenta o, si es invitado, por su referencia: teléfono…).
create or replace function public.cfx_calif_cliente(p_cliente uuid, p_cliente_ref text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.cfx_modulo_mio('calificaciones') or (p_cliente is null and coalesce(p_cliente_ref, '') = '') then return null; end if;
  return (select jsonb_build_object('promedio', round(avg(estrellas), 1), 'total', count(*))
          from public.cfx_calificaciones where de_negocio
            and ((p_cliente is not null and cliente_id = p_cliente) or (p_cliente is null and cliente_ref = p_cliente_ref)));
end $$;

-- Al borrar un negocio o una ref (lo llama la app).
create or replace function public.cfx_calif_borrar(p_negocio uuid, p_ref text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.cfx_calificaciones where negocio_id = p_negocio and (p_ref is null or ref = p_ref);
end $$;

revoke all on function public.cfx_calif_hecha(text, boolean), public.cfx_calif_negocio(uuid), public.cfx_calif_cliente(uuid, text),
  public.cfx_calif_borrar(uuid, text) from public, anon, authenticated;
revoke all on function public.cfx_calificar(text, int, text) from public;
grant execute on function public.cfx_calificar(text, int, text) to anon, authenticated;
-- ---------- Cupones del negocio y tarjeta de sellos (C16): módulos 'cupones' y 'sellos' ----------
-- OJO: no son los cupones del Premium (cfx_cupones / cfx_cupon_ver, los crea el admin). Estos los crea cada negocio para SUS clientes.
-- Ganchos que pone cada app que los usa (y 'cupones' / 'sellos' en cfx_modulos_app()):
--   cfx_fid_dueno(u) uuid                  negocio que administra la cuenta u (null = no es negocio)
--   cfx_fid_activo(negocio, modulo) bool   ¿el plan del negocio incluye ese módulo? (p. ej. solo Pro)
--   cfx_fid_cliente(u, negocio) bool       ¿u es cliente de ese negocio? (ve sus sellos y prueba cupones)
--   cfx_sellos_aviso(negocio, cliente, premio) void   push al cliente que completó la tarjeta
-- La app usa, dentro de sus funciones: cfx_desc_pct + cfx_desc_usar (al crear el pedido), cfx_sello_sumar (al entregar)
-- y cfx_sellos_cfg_de (para mostrar la tarjeta). cfx_fid_borrar al borrar un negocio.
create table if not exists public.cfx_descuentos (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null,
  codigo      text not null check (codigo ~ '^[A-Z0-9]{3,20}$'),
  porcentaje  int not null check (porcentaje between 1 and 90),
  hasta       date,
  activo      boolean not null default true,
  usos        int not null default 0,
  creado      timestamptz not null default now(),
  unique (owner_id, codigo)
);
create table if not exists public.cfx_sellos_cfg (
  owner_id  uuid primary key,
  meta      int not null check (meta between 2 and 30),
  premio    text check (char_length(premio) <= 80),
  creado    timestamptz not null default now()
);
create table if not exists public.cfx_sellos (
  negocio_id  uuid not null,
  cliente_id  uuid not null references auth.users (id) on delete cascade,
  cantidad    int not null default 0,
  premios     int not null default 0,
  actualizado timestamptz not null default now(),
  primary key (negocio_id, cliente_id)
);
create index if not exists cfx_sellos_cliente_idx on public.cfx_sellos (cliente_id);
alter table public.cfx_descuentos enable row level security;
alter table public.cfx_sellos_cfg enable row level security;
alter table public.cfx_sellos enable row level security;
revoke all on public.cfx_descuentos, public.cfx_sellos_cfg, public.cfx_sellos from anon, authenticated;

create or replace function public.cfx_desc_codigo(p_codigo text) returns text
language sql immutable set search_path = '' as $$ select upper(regexp_replace(coalesce(p_codigo, ''), '[^A-Za-z0-9]', '', 'g')) $$;

-- El negocio de la cuenta, si el módulo está prendido y su plan lo incluye.
create or replace function public.cfx_fid_mio(p_modulo text) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare n uuid;
begin
  if not public.cfx_modulo(p_modulo) then
    raise exception '% no está disponible en esta app', case p_modulo when 'cupones' then 'Los cupones' else 'La tarjeta de sellos' end;
  end if;
  n := public.cfx_fid_dueno(auth.uid());
  if n is null then raise exception 'Solo el negocio'; end if;
  if public.cfx_venta_on() then
    if not public.cfx_modulo_de(p_modulo, n) then
      raise exception '% Actívalo en Ajustes → 🧩 Módulos', case p_modulo when 'cupones' then 'Los cupones son un módulo.' else 'La tarjeta de sellos es un módulo.' end;
    end if;
  elsif not coalesce(public.cfx_fid_activo(n, p_modulo), false) then
    raise exception '% de la versión Pro', case p_modulo when 'cupones' then 'Los cupones son' else 'La tarjeta de sellos es' end;
  end if;
  return n;
end $$;

-- ¿El negocio puede usar el módulo ahora? (prendido + su plan)
create or replace function public.cfx_fid_ok(p_negocio uuid, p_modulo text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_negocio is null or not public.cfx_modulo(p_modulo) then return false; end if;
  if public.cfx_venta_on() then return public.cfx_modulo_de(p_modulo, p_negocio); end if;
  return coalesce(public.cfx_fid_activo(p_negocio, p_modulo), false);
end $$;

-- ---------- Cupones ----------
create or replace function public.cfx_desc_guardar(p_codigo text, p_porcentaje int, p_hasta date) returns void
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_fid_mio('cupones'); c text := public.cfx_desc_codigo(p_codigo);
begin
  if length(c) < 3 or length(c) > 20 then raise exception 'El código debe tener entre 3 y 20 letras o números'; end if;
  if p_porcentaje is null or p_porcentaje < 1 or p_porcentaje > 90 then raise exception 'El descuento debe ser entre 1 y 90 por ciento'; end if;
  if (select count(*) from public.cfx_descuentos where owner_id = n) >= 50
     and not exists (select 1 from public.cfx_descuentos where owner_id = n and codigo = c) then raise exception 'Máximo 50 cupones'; end if;
  insert into public.cfx_descuentos (owner_id, codigo, porcentaje, hasta) values (n, c, p_porcentaje, p_hasta)
  on conflict (owner_id, codigo) do update set porcentaje = excluded.porcentaje, hasta = excluded.hasta, activo = true;
end $$;

create or replace function public.cfx_desc_borrar(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.cfx_descuentos where id = p_id and owner_id = public.cfx_fid_dueno(auth.uid());
end $$;

-- Mis cupones: [{id, codigo, porcentaje, hasta, activo, usos}]
create or replace function public.cfx_desc_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_fid_mio('cupones');
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'codigo', c.codigo, 'porcentaje', c.porcentaje, 'hasta', c.hasta,
    'activo', c.activo, 'usos', c.usos) order by c.creado desc) from public.cfx_descuentos c where c.owner_id = n), '[]');
end $$;

-- Porcentaje de un cupón vigente (null = no sirve). Interna: la app la usa al armar el pedido.
create or replace function public.cfx_desc_pct(p_negocio uuid, p_codigo text) returns int
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.cfx_fid_ok(p_negocio, 'cupones') then return null; end if;
  return (select c.porcentaje from public.cfx_descuentos c
          where c.owner_id = p_negocio and c.codigo = public.cfx_desc_codigo(p_codigo) and c.activo and (c.hasta is null or c.hasta >= current_date));
end $$;

-- Suma un uso (la app la llama cuando el pedido ya quedó guardado).
create or replace function public.cfx_desc_usar(p_negocio uuid, p_codigo text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.cfx_descuentos set usos = usos + 1 where owner_id = p_negocio and codigo = public.cfx_desc_codigo(p_codigo);
end $$;

-- El cliente prueba un cupón: devuelve el porcentaje o avisa que no sirve.
create or replace function public.cfx_desc_validar(p_negocio uuid, p_codigo text) returns int
language plpgsql stable security definer set search_path = '' as $$
declare pct int;
begin
  if not public.cfx_modulo('cupones') then raise exception 'Cupón no válido o vencido'; end if;
  if not coalesce(public.cfx_fid_cliente(auth.uid(), p_negocio), false) then raise exception 'Sin permiso'; end if;
  pct := public.cfx_desc_pct(p_negocio, p_codigo);
  if pct is null then raise exception 'Cupón no válido o vencido'; end if;
  return pct;
end $$;

-- ---------- Tarjeta de sellos ----------
-- El negocio la arma (meta 2-30 y premio) o la apaga (meta null).
create or replace function public.cfx_sellos_guardar(p_meta int, p_premio text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid;
begin
  if p_meta is null then
    n := public.cfx_fid_dueno(auth.uid());
    if n is null then raise exception 'Solo el negocio'; end if;
    delete from public.cfx_sellos_cfg where owner_id = n;
    return null;
  end if;
  n := public.cfx_fid_mio('sellos');
  if p_meta < 2 or p_meta > 30 then raise exception 'La tarjeta debe tener entre 2 y 30 sellos'; end if;
  insert into public.cfx_sellos_cfg (owner_id, meta, premio) values (n, p_meta, nullif(left(trim(coalesce(p_premio, '')), 80), ''))
  on conflict (owner_id) do update set meta = excluded.meta, premio = excluded.premio;
  return public.cfx_sellos_cfg_de(n);
end $$;

-- La tarjeta del negocio {meta, premio} (null = no tiene, módulo apagado o su plan no la incluye).
create or replace function public.cfx_sellos_cfg_de(p_negocio uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.cfx_fid_ok(p_negocio, 'sellos') then return null; end if;
  return (select jsonb_build_object('meta', c.meta, 'premio', c.premio) from public.cfx_sellos_cfg c where c.owner_id = p_negocio);
end $$;

-- Mis sellos en un negocio: {cantidad, premios, meta, premio} o null.
create or replace function public.cfx_sellos_mios(p_negocio uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := public.cfx_sellos_cfg_de(p_negocio);
begin
  if c is null then return null; end if;
  if not coalesce(public.cfx_fid_cliente(auth.uid(), p_negocio), false) then return null; end if;
  return c || coalesce((select jsonb_build_object('cantidad', s.cantidad, 'premios', s.premios) from public.cfx_sellos s
                        where s.negocio_id = p_negocio and s.cliente_id = auth.uid()), jsonb_build_object('cantidad', 0, 'premios', 0));
end $$;

-- Suma un sello (al entregar una compra). Al llegar a la meta: vuelve a 0, suma un premio y avisa. Devuelve {cantidad, premio} o null.
create or replace function public.cfx_sello_sumar(p_negocio uuid, p_cliente uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c jsonb := public.cfx_sellos_cfg_de(p_negocio); s public.cfx_sellos;
begin
  if c is null or p_cliente is null then return null; end if;
  insert into public.cfx_sellos (negocio_id, cliente_id, cantidad) values (p_negocio, p_cliente, 1)
  on conflict (negocio_id, cliente_id) do update set cantidad = public.cfx_sellos.cantidad + 1, actualizado = now() returning * into s;
  if s.cantidad >= (c ->> 'meta')::int then
    update public.cfx_sellos set cantidad = 0, premios = premios + 1 where negocio_id = p_negocio and cliente_id = p_cliente;
    perform public.cfx_sellos_aviso(p_negocio, p_cliente, c ->> 'premio');
    return jsonb_build_object('cantidad', 0, 'premio', true);
  end if;
  return jsonb_build_object('cantidad', s.cantidad, 'premio', false);
end $$;

-- Al borrar un negocio (lo llama la app): sus cupones, su tarjeta y los sellos de sus clientes.
create or replace function public.cfx_fid_borrar(p_negocio uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.cfx_descuentos where owner_id = p_negocio;
  delete from public.cfx_sellos_cfg where owner_id = p_negocio;
  delete from public.cfx_sellos where negocio_id = p_negocio;
end $$;

revoke all on function public.cfx_desc_codigo(text), public.cfx_fid_mio(text), public.cfx_fid_ok(uuid, text), public.cfx_desc_pct(uuid, text),
  public.cfx_desc_usar(uuid, text), public.cfx_sellos_cfg_de(uuid), public.cfx_sello_sumar(uuid, uuid), public.cfx_fid_borrar(uuid)
  from public, anon, authenticated;
revoke all on function public.cfx_desc_guardar(text, int, date), public.cfx_desc_borrar(uuid), public.cfx_desc_lista(), public.cfx_desc_validar(uuid, text),
  public.cfx_sellos_guardar(int, text), public.cfx_sellos_mios(uuid) from public, anon;
grant execute on function public.cfx_desc_guardar(text, int, date), public.cfx_desc_borrar(uuid), public.cfx_desc_lista(), public.cfx_desc_validar(uuid, text),
  public.cfx_sellos_guardar(int, text), public.cfx_sellos_mios(uuid) to authenticated;
-- ---------- 🛒 Carrito y 🚚 despacho (C17) ----------
-- Carrito guardado en la nube (para recordarle al cliente lo que dejó) y el cálculo del despacho por comuna y al resto de Chile (2.58).
-- Ganchos que pone cada app que lo usa (y 'carrito' en cfx_modulos_app() para el recordatorio):
--   cfx_carrito_puede(u, negocio) bool           ¿u puede guardar carrito en ese negocio? (es su cliente, puede comprar)
--   cfx_carrito_aviso(cliente, negocio, n) bool  manda el recordatorio (push); false = no corresponde (plan, vacaciones…)
-- La app usa: cfx_carrito_vaciar (al crear el pedido), cfx_carritos_recordar (pg_cron, cada hora), cfx_carrito_borrar (al borrar una cuenta).
-- Despacho (sin tabla: cada app guarda su { retiro, gratis_desde, zonas: [{comuna, precio}] } donde quiera):
--   cfx_despacho_limpio(p) → la misma config revisada (o error claro) · cfx_despacho_costo(cfg, entrega, direccion, monto) → {costo, comuna} o {error}
create table if not exists public.cfx_carritos (
  cliente     uuid not null references auth.users (id) on delete cascade,
  negocio     uuid not null,
  items       jsonb not null default '[]'::jsonb,
  actualizado timestamptz not null default now(),
  avisado     timestamptz,
  primary key (cliente, negocio)
);
create index if not exists cfx_carritos_negocio_idx on public.cfx_carritos (negocio);
create index if not exists cfx_carritos_aviso_idx on public.cfx_carritos (actualizado) where avisado is null;
alter table public.cfx_carritos enable row level security;
revoke all on public.cfx_carritos from anon, authenticated;

-- El cliente guarda su carrito (hasta 50 productos). Vacío = se borra.
create or replace function public.cfx_carrito_guardar(p_negocio uuid, p_items jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare l jsonb := '[]'::jsonb; it jsonb; ok boolean := false;
begin
  if auth.uid() is null or p_negocio is null or to_regprocedure('public.cfx_carrito_puede(uuid,uuid)') is null then return; end if;
  execute 'select public.cfx_carrito_puede($1, $2)' into ok using auth.uid(), p_negocio;
  if not coalesce(ok, false) or jsonb_typeof(coalesce(p_items, '[]'::jsonb)) <> 'array' then return; end if;
  for it in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) limit 50 loop
    continue when jsonb_typeof(it) <> 'object' or coalesce(it ->> 'clave', '') = '';
    l := l || jsonb_build_object('clave', left(it ->> 'clave', 60), 'cant', least(greatest(coalesce((it ->> 'cant')::int, 1), 1), 99), 'nombre', left(it ->> 'nombre', 80));
  end loop;
  if jsonb_array_length(l) = 0 then
    delete from public.cfx_carritos where cliente = auth.uid() and negocio = p_negocio;
  else
    insert into public.cfx_carritos (cliente, negocio, items) values (auth.uid(), p_negocio, l)
    on conflict (cliente, negocio) do update set items = excluded.items, actualizado = now(), avisado = null
      where public.cfx_carritos.items is distinct from excluded.items;
  end if;
end $$;

create or replace function public.cfx_carrito_vaciar(p_cliente uuid, p_negocio uuid) returns void
language sql security definer set search_path = '' as $$ delete from public.cfx_carritos where cliente = p_cliente and negocio = p_negocio $$;
create or replace function public.cfx_carrito_borrar(p_cuenta uuid) returns void
language sql security definer set search_path = '' as $$ delete from public.cfx_carritos where cliente = p_cuenta or negocio = p_cuenta $$;

-- Cada hora: carritos sin pedir de hace más de 20 horas (y menos de 4 días) reciben UN aviso, de 10 a 20 h de Chile.
create or replace function public.cfx_carritos_recordar() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; ok boolean; h int := extract(hour from now() at time zone 'America/Santiago');
begin
  if h < 10 or h > 20 or not public.cfx_modulo('carrito') or to_regprocedure('public.cfx_carrito_aviso(uuid,uuid,integer)') is null then return 0; end if;
  for r in select * from public.cfx_carritos where avisado is null and actualizado < now() - interval '20 hours' and actualizado > now() - interval '4 days' limit 500 loop
    if not public.cfx_modulo_de('carrito', r.negocio) then  -- G19: la tienda no tiene el módulo (no se vuelve a revisar)
      update public.cfx_carritos set avisado = now() where cliente = r.cliente and negocio = r.negocio; continue;
    end if;
    execute 'select public.cfx_carrito_aviso($1, $2, $3)' into ok using r.cliente, r.negocio, jsonb_array_length(r.items);
    update public.cfx_carritos set avisado = now() where cliente = r.cliente and negocio = r.negocio;
    if coalesce(ok, false) then n := n + 1; end if;
  end loop;
  return n;
end $$;

-- ---------- Despacho por comuna ----------
create or replace function public.cfx_comuna_norm(t text) returns text
language sql immutable set search_path = '' as $$ select lower(trim(translate(coalesce(t, ''), 'ÁÉÍÓÚÜÑáéíóúüñ', 'AEIOUUNaeiouun'))) $$;

create or replace function public.cfx_despacho_limpio(p jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare z jsonb; l jsonb := '[]'::jsonb; vistas text[] := '{}'; rm text;
begin
  if jsonb_typeof(p) is distinct from 'object' then raise exception 'Datos no válidos'; end if;
  for z in select * from jsonb_array_elements(case when jsonb_typeof(p -> 'zonas') = 'array' then p -> 'zonas' else '[]'::jsonb end) loop
    if coalesce(trim(z ->> 'comuna'), '') = '' then continue; end if;
    if length(z ->> 'comuna') > 40 then raise exception 'Nombre de comuna muy largo'; end if;
    if coalesce((z ->> 'precio')::numeric, -1) not between 0 and 200000 then raise exception 'El despacho a % debe costar entre $0 y $200.000', z ->> 'comuna'; end if;
    if public.cfx_comuna_norm(z ->> 'comuna') = any (vistas) then raise exception 'La comuna % está repetida', z ->> 'comuna'; end if;
    vistas := vistas || public.cfx_comuna_norm(z ->> 'comuna');
    l := l || jsonb_build_object('comuna', trim(z ->> 'comuna'), 'precio', round((z ->> 'precio')::numeric));
  end loop;
  if jsonb_array_length(l) > 80 then raise exception 'Máximo 80 comunas'; end if;
  -- Resto de Chile (regiones y comunas que no están en la lista): 'no' | 'fijo' (un precio) | 'por_pagar' (lo paga quien recibe al courier).
  -- G102 b 'courier' = la app cotiza con el courier (Despega: Chilexpress); precio = respaldo si el courier no responde (0 = por pagar).
  rm := coalesce(nullif(p #>> '{resto,modo}', ''), 'no');
  if rm not in ('no', 'fijo', 'por_pagar', 'courier') then raise exception 'Elige cómo despachas al resto de Chile'; end if;
  if rm = 'fijo' and coalesce((p #>> '{resto,precio}')::numeric, -1) not between 0 and 200000 then raise exception 'El despacho al resto de Chile debe costar entre $0 y $200.000'; end if;
  if rm = 'courier' and coalesce((p #>> '{resto,precio}')::numeric, 0) not between 0 and 200000 then raise exception 'El precio de respaldo debe ser entre $0 y $200.000'; end if;
  if not coalesce((p ->> 'retiro')::boolean, true) and jsonb_array_length(l) = 0 and rm = 'no' then raise exception 'Activa el retiro en tienda o agrega al menos una comuna de despacho'; end if;
  if coalesce((p ->> 'gratis_desde')::numeric, 0) not between 0 and 10000000 then raise exception 'Monto de despacho gratis no válido'; end if;
  return jsonb_build_object('retiro', coalesce((p ->> 'retiro')::boolean, true), 'gratis_desde', round(coalesce((p ->> 'gratis_desde')::numeric, 0)), 'zonas', l,
    'resto', jsonb_build_object('modo', rm, 'precio', case when rm in ('fijo', 'courier') then round(coalesce((p #>> '{resto,precio}')::numeric, 0)) else 0 end));
end $$;

-- La comuna va al final de la dirección ("…, Ñuñoa"). Sin zonas ni resto de Chile: se coordina con el negocio ($0 aquí).
-- Comuna fuera de la lista: con resto 'fijo' cobra ese precio; con 'por_pagar' $0 y por_pagar = true (lo paga quien recibe); con 'courier' la app cotiza (G102 b).
create or replace function public.cfx_despacho_costo(p_cfg jsonb, p_entrega text, p_direccion text, p_monto numeric) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare c jsonb := coalesce(p_cfg, '{}'::jsonb); com text; z jsonb; rm text := coalesce(nullif(p_cfg #>> '{resto,modo}', ''), 'no'); orig text;
  gratis boolean := coalesce((p_cfg ->> 'gratis_desde')::numeric, 0) > 0 and p_monto >= (p_cfg ->> 'gratis_desde')::numeric;
begin
  if p_entrega is distinct from 'despacho' or (jsonb_array_length(coalesce(c -> 'zonas', '[]'::jsonb)) = 0 and rm = 'no') then return jsonb_build_object('costo', 0, 'comuna', null); end if;
  orig := left(trim(regexp_replace(coalesce(p_direccion, ''), '^.*,', '')), 60);
  com := public.cfx_comuna_norm(orig);
  select e into z from jsonb_array_elements(coalesce(c -> 'zonas', '[]'::jsonb)) e where public.cfx_comuna_norm(e ->> 'comuna') = com limit 1;
  if z is null then
    if com = '' or position(',' in coalesce(p_direccion, '')) = 0 then return jsonb_build_object('error', 'Escribe la dirección y la comuna de despacho'); end if;
    if rm = 'fijo' then return jsonb_build_object('comuna', orig, 'costo', case when gratis then 0 else greatest(0, coalesce((c #>> '{resto,precio}')::numeric, 0)) end); end if;
    if rm = 'por_pagar' then return jsonb_build_object('comuna', orig, 'costo', 0, 'por_pagar', true); end if;
    -- 'courier': la app reemplaza el costo con la tarifa (cotizar = true). Si la app no cotiza, vale el respaldo (o por pagar si es $0).
    if rm = 'courier' then return jsonb_build_object('comuna', orig, 'cotizar', not gratis, 'respaldo', greatest(0, coalesce((c #>> '{resto,precio}')::numeric, 0)),
      'costo', case when gratis then 0 else greatest(0, coalesce((c #>> '{resto,precio}')::numeric, 0)) end,
      'por_pagar', not gratis and coalesce((c #>> '{resto,precio}')::numeric, 0) = 0); end if;
    return jsonb_build_object('error', 'Esta tienda no despacha a esa comuna. Elige otra comuna o retiro en tienda.');
  end if;
  return jsonb_build_object('comuna', z ->> 'comuna', 'costo', case when gratis then 0 else greatest(0, coalesce((z ->> 'precio')::numeric, 0)) end);
end $$;

-- G96 🛒 Carritos olvidados (módulo 'carrito'): el negocio ve quién dejó productos sin pedir y le escribe por WhatsApp con un toque.
-- Gancho de la app: cfx_carrito_contacto_app(cliente uuid, negocio uuid) → {"nombre", "tel"} (null = no mostrar a ese cliente).
alter table public.cfx_carritos add column if not exists wa_at timestamptz;
create or replace function public.cfx_carritos_mios() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); r record; c jsonb; out jsonb := '[]'::jsonb;
begin
  if n is null then raise exception 'Solo para negocios'; end if;
  if not public.cfx_modulo_de('carrito', n) then raise exception '🛒 Recordar carrito es un módulo 🧩: actívalo en Más → Mi plan y módulos'; end if;
  if to_regprocedure('public.cfx_carrito_contacto_app(uuid,uuid)') is null then return out; end if;
  for r in select * from public.cfx_carritos where negocio = n and actualizado > now() - interval '14 days' order by actualizado desc limit 100 loop
    execute 'select public.cfx_carrito_contacto_app($1, $2)' into c using r.cliente, n;
    continue when c is null;
    out := out || jsonb_build_object('cliente', r.cliente, 'nombre', c ->> 'nombre', 'tel', c ->> 'tel', 'items', r.items,
      'actualizado', r.actualizado, 'avisado', r.avisado, 'wa_at', r.wa_at);
  end loop;
  return out;
end $$;
-- Al tocar 💬 WhatsApp queda anotado (para no escribirle dos veces).
create or replace function public.cfx_carrito_wa(p_cliente uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid());
begin
  if n is null or not public.cfx_modulo_de('carrito', n) then raise exception 'Sin permiso'; end if;
  update public.cfx_carritos set wa_at = now() where negocio = n and cliente = p_cliente;
end $$;
revoke all on function public.cfx_carritos_mios(), public.cfx_carrito_wa(uuid) from public, anon;
grant execute on function public.cfx_carritos_mios(), public.cfx_carrito_wa(uuid) to authenticated;
revoke all on function public.cfx_carrito_vaciar(uuid, uuid), public.cfx_carrito_borrar(uuid), public.cfx_carritos_recordar(), public.cfx_comuna_norm(text),
  public.cfx_despacho_limpio(jsonb), public.cfx_despacho_costo(jsonb, text, text, numeric) from public, anon, authenticated;
revoke all on function public.cfx_carrito_guardar(uuid, jsonb) from public, anon;
grant execute on function public.cfx_carrito_guardar(uuid, jsonb) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-carritos';
  perform cron.schedule('cfx-carritos', '23 * * * *', 'select public.cfx_carritos_recordar()');
exception when others then
  raise notice 'Recordatorio de carritos no programado (%).', sqlerrm;
end $$;
-- ---------- 🧹 Limpieza (C18): una sola lista para el Centro de Mando → Mis aplicaciones → ↻ → 🧹 Respaldo y limpieza ----------
-- Lo del núcleo (claves "n_…") se borra solo cada noche si la limpieza automática está prendida (por defecto sí).
-- Lo propio de cada app viene del gancho cfx_limpieza_app() → [{clave, titulo, detalle, filas}] y cfx_limpiar_app(clave) → int
-- (la app ya lo borra sola con su propio horario; aquí se puede borrar a mano).
create index if not exists cfx_registro_creado_idx on public.cfx_registro (creado);
create index if not exists cfx_errores_ultimo_idx on public.cfx_errores (ultimo);
insert into public.cfx_config (clave, valor) values ('limpieza_auto', 'true') on conflict (clave) do nothing;

create or replace function public.cfx_limpieza_nucleo() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  return jsonb_build_array(
    jsonb_build_object('clave', 'n_registro', 'titulo', 'Registro de cambios', 'detalle', 'Más de 180 días.', 'auto', true,
      'filas', (select count(*) from public.cfx_registro where creado < now() - interval '180 days')),
    jsonb_build_object('clave', 'n_errores', 'titulo', 'Errores de la app', 'detalle', 'Sin repetirse hace más de 30 días.', 'auto', true,
      'filas', (select count(*) from public.cfx_errores where ultimo < now() - interval '30 days')),
    jsonb_build_object('clave', 'n_reportes', 'titulo', 'Reportes del chat ya revisados', 'detalle', 'Más de 90 días.', 'auto', true,
      'filas', (select count(*) from public.cfx_reportes where resuelto and creado < now() - interval '90 days')),
    jsonb_build_object('clave', 'n_carritos', 'titulo', 'Carritos abandonados', 'detalle', 'Sin tocar hace más de 30 días.', 'auto', true,
      'filas', (select count(*) from public.cfx_carritos where actualizado < now() - interval '30 days')))
    -- G131 b: se borra desde el CM por la API de Storage (no por SQL); las que algo aún usa se quedan.
    || jsonb_build_array(jsonb_build_object('clave', 'n_fotos_cuentas', 'titulo', '🖼️ Fotos de cuentas borradas', 'detalle', 'En Storage; las que algo aún usa se quedan.', 'auto', false, 'storage', true,
      'filas', public.cfx_fotos_sin_cuenta_n()));
end $$;

-- G131 b: cuántas fotos hay en carpetas de cuentas que ya no existen (rápido, sin revisar tablas). Sin Storage → 0.
create or replace function public.cfx_fotos_sin_cuenta_n() returns int
language plpgsql stable security definer set search_path = '' as $$
declare n int := 0;
begin
  if to_regclass('storage.objects') is null then return 0; end if;
  execute $q$select count(*) from storage.objects o where o.bucket_id = 'vitrina'
    and split_part(o.name, '/', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and not exists (select 1 from auth.users x where x.id::text = split_part(o.name, '/', 1))$q$ into n;
  return n;
exception when others then return 0;
end $$;
revoke all on function public.cfx_fotos_sin_cuenta_n() from public, anon, authenticated;

create or replace function public.cfx_limpiar_nucleo(p_clave text) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0;
begin
  if p_clave = 'n_registro' then delete from public.cfx_registro where creado < now() - interval '180 days';
  elsif p_clave = 'n_errores' then delete from public.cfx_errores where ultimo < now() - interval '30 days';
  elsif p_clave = 'n_reportes' then delete from public.cfx_reportes where resuelto and creado < now() - interval '90 days';
  elsif p_clave = 'n_carritos' then delete from public.cfx_carritos where actualizado < now() - interval '30 days';
  else return 0; end if;
  get diagnostics n = row_count;
  return n;
end $$;

create or replace function public.cfx_limpieza() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a jsonb := '[]';
begin
  perform public.cfx_es_admin();
  if to_regprocedure('public.cfx_limpieza_app()') is not null then
    execute 'select public.cfx_limpieza_app()' into a;
  end if;
  return public.cfx_limpieza_nucleo() || coalesce(a, '[]');
end $$;

create or replace function public.cfx_limpiar(p_clave text) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0;
begin
  perform public.cfx_es_admin();
  if p_clave like 'n\_%' then
    if not exists (select 1 from jsonb_array_elements(public.cfx_limpieza_nucleo()) x where x ->> 'clave' = p_clave) then raise exception 'Opción no válida'; end if;
    n := public.cfx_limpiar_nucleo(p_clave);
  elsif to_regprocedure('public.cfx_limpiar_app(text)') is not null then
    execute 'select public.cfx_limpiar_app($1)' into n using p_clave;
  else raise exception 'Opción no válida'; end if;
  perform public.cfx_anotar('limpieza', p_clave || ': ' || coalesce(n, 0) || ' borrados');
  return coalesce(n, 0);
end $$;

-- Cada noche (pg_cron 'cfx-limpieza'): borra lo del núcleo marcado "auto" y anota cuánto.
create or replace function public.cfx_limpieza_auto() returns int
language plpgsql security definer set search_path = '' as $$
declare x jsonb; n int := 0;
begin
  if not coalesce(((select valor from public.cfx_config where clave = 'limpieza_auto') #>> '{}')::boolean, true) then return 0; end if;
  for x in select * from jsonb_array_elements(public.cfx_limpieza_nucleo()) loop
    if (x ->> 'auto')::boolean and (x ->> 'filas')::int > 0 then n := n + public.cfx_limpiar_nucleo(x ->> 'clave'); end if;
  end loop;
  insert into public.cfx_salud (clave, valor, cuando) values ('limpieza', jsonb_build_object('filas', n), now())
  on conflict (clave) do update set valor = excluded.valor, cuando = excluded.cuando;
  if n > 0 then perform public.cfx_anotar('limpieza automática', n || ' filas viejas borradas'); end if;
  return n;
end $$;

-- Interruptor del Centro de Mando: { activo, ultima, filas }.
create or replace function public.cfx_limpieza_auto_ver() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object('activo', coalesce(((select valor from public.cfx_config where clave = 'limpieza_auto') #>> '{}')::boolean, true),
    'ultima', (select cuando from public.cfx_salud where clave = 'limpieza'), 'filas', (select (valor ->> 'filas')::int from public.cfx_salud where clave = 'limpieza'));
end $$;
create or replace function public.cfx_limpieza_auto_guardar(p_activo boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  insert into public.cfx_config (clave, valor) values ('limpieza_auto', to_jsonb(coalesce(p_activo, true)))
  on conflict (clave) do update set valor = excluded.valor;
  perform public.cfx_anotar('limpieza automática', case when coalesce(p_activo, true) then 'prendida' else 'apagada' end);
  return public.cfx_limpieza_auto_ver();
end $$;

revoke all on function public.cfx_limpieza_nucleo(), public.cfx_limpiar_nucleo(text), public.cfx_limpieza_auto() from public, anon, authenticated;
revoke all on function public.cfx_limpieza(), public.cfx_limpiar(text), public.cfx_limpieza_auto_ver(), public.cfx_limpieza_auto_guardar(boolean) from public, anon;
grant execute on function public.cfx_limpieza(), public.cfx_limpiar(text), public.cfx_limpieza_auto_ver(), public.cfx_limpieza_auto_guardar(boolean) to authenticated;
do $$
begin
  if to_regprocedure('public.cfx_limpieza_app()') is not null then revoke all on function public.cfx_limpieza_app() from public, anon, authenticated; end if;
  if to_regprocedure('public.cfx_limpiar_app(text)') is not null then revoke all on function public.cfx_limpiar_app(text) from public, anon, authenticated; end if;
end $$;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-limpieza';
  perform cron.schedule('cfx-limpieza', '40 7 * * *', 'select public.cfx_limpieza_auto()');
exception when others then
  raise notice 'Limpieza automática no programada (%).', sqlerrm;
end $$;
-- ---------- ⚡ G200 · Optimizar (CM → Control → ⚡ Optimizar): liberar espacio en las 6 apps desde un solo lugar ----------
-- Genérico: detecta solo las tablas de avisos, registros y fotos de CADA app (por nombre de tabla y columnas), sin código propio por app.
-- 🛡️ Reglas: SOLO el administrador (los socios no) · el administrador y los socios son INMUNES (nunca se borran ni ellos ni sus datos) ·
-- primero se MIRA (cfx_opt_ver, solo lee) y después se HACE (cfx_opt_hacer; lo grave pide escribir la confirmación) ·
-- cada operación deja un registro chiquito en cfx_opt_historial (qué, cuántas filas, cuánto pesaban y en qué tablas).
-- Qué (p_que): avisos_version · avisos_comprobantes · avisos (todos) · registros (actividad, errores, cargas) ·
--   fotos (compactar: quita las fotos guardadas dentro de la base en filas de más de N días; la fila queda como registro liviano) ·
--   usuario (una cuenta y todo lo suyo) · vaciar (todas las cuentas y sus datos, menos las inmunes; la configuración queda).
create table if not exists public.cfx_opt_historial (
  id bigserial primary key, cuando timestamptz not null default now(), quien text not null default '', que text not null,
  dias int not null default 0, filas bigint not null default 0, bytes bigint not null default 0, detalle jsonb not null default '{}');
alter table public.cfx_opt_historial enable row level security;
revoke all on public.cfx_opt_historial from anon, authenticated;
insert into public.cfx_config (clave, valor) values ('optimizar', '{"activo": false, "hora": 4, "avisos_dias": 30, "registros_dias": 90, "fotos_dias": 180}')
on conflict (clave) do nothing;

-- Solo el administrador: el chequeo de admin de la app y además NO socio (el socio nunca borra, G90).
create or replace function public.cfx_opt_chk() returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if to_regprocedure('public.cfx_es_socio()') is not null and public.cfx_es_socio() then raise exception 'Solo el administrador puede optimizar.'; end if;
end $$;

-- 🛡️ Cuentas inmunes: quien llama (ya pasó como admin) + el admin de la app (admin_email / admin_id, según la app) + rol admin en perfiles + socios.
create or replace function public.cfx_opt_inmunes() returns uuid[]
language plpgsql stable security definer set search_path = '' as $$
declare ids uuid[] := '{}'; em text[] := '{}'; ex text[]; ri uuid[]; x uuid; t text; f text; r record;
begin
  if auth.uid() is not null then ids := ids || auth.uid(); end if;
  if to_regprocedure('public.admin_email()') is not null then
    begin execute 'select lower(public.admin_email())' into t; if t is not null then em := em || t; end if; exception when others then null; end;
  end if;
  foreach f in array array['public.admin_id()', 'public._admin_id()', 'privado.admin_id()'] loop
    if to_regprocedure(f) is not null then
      begin execute 'select ' || f into x; if x is not null then ids := ids || x; end if; exception when others then null; end;
    end if;
  end loop;
  for r in select c.table_name tb, c.column_name k from information_schema.columns c
           where c.table_schema = 'public' and c.table_name in ('profiles', 'perfiles') and c.column_name in ('role', 'rol') loop
    begin
      execute format('select coalesce(array_agg(id), ''{}'') from public.%I where lower(%I::text) in (''admin'', ''super'', ''superadmin'', ''administrador'')', r.tb, r.k) into ri;
      ids := ids || ri;
    exception when others then null; end;
  end loop;
  if to_regclass('public.cfx_socios') is not null then
    execute 'select coalesce(array_agg(lower(email)), ''{}'') from public.cfx_socios' into ex;
    em := em || ex;
  end if;
  select ids || coalesce(array_agg(u.id), '{}') into ids from auth.users u where lower(u.email) = any(em);
  return (select coalesce(array_agg(distinct v), '{}') from unnest(ids) v where v is not null);
end $$;

-- Tablas de avisos de la app (campanita): notificaciones (CM, Billetera, BiciTaller, Estaciona) · notifications (Despega) · avisos (Barbería).
create or replace function public.cfx_opt_avisos_tablas() returns table(tabla text, titulo text, cuerpo text, fecha text)
language plpgsql stable security definer set search_path = '' as $$
declare r record;
begin
  for r in select c.oid, c.relname t from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname = 'public' and c.relkind = 'r' and c.relname in ('notificaciones', 'notifications', 'avisos') loop
    tabla := format('public.%I', r.t);
    titulo := (select a.attname from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attname in ('titulo', 'title') limit 1);
    cuerpo := coalesce((select a.attname from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attname in ('cuerpo', 'body') limit 1), titulo);
    fecha := (select a.attname from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attname in ('created_at', 'creado', 'send_at')
              order by array_position(array['created_at', 'creado', 'send_at'], a.attname::text) limit 1);
    if titulo is not null and fecha is not null then return next; end if;
  end loop;
end $$;

-- Tablas de registros (actividad, errores, cargas, intentos de clave) con su columna de fecha. cfx_salud y cfx_analisis NO (son estado, no historial).
create or replace function public.cfx_opt_registros_tablas() returns table(tabla text, fecha text)
language plpgsql stable security definer set search_path = '' as $$
declare r record; orden text[] := array['ultimo', 'creado', 'created_at', 'dia', 'updated_at', 'fecha', 'cuando'];
begin
  for r in select c.oid, n.nspname s, c.relname t from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname in ('public', 'privado') and c.relkind = 'r'
             and c.relname in ('cfx_registro', 'cfx_errores', 'cfx_cargas', 'cfx_login_fallos', 'auditoria', 'compartido_log') loop
    tabla := format('%I.%I', r.s, r.t);
    fecha := (select a.attname from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attname = any(orden)
              order by array_position(orden, a.attname::text) limit 1);
    if fecha is not null then return next; end if;
  end loop;
end $$;

-- Tablas que NUNCA se tocan al borrar cuentas (configuración, secretos, versiones, socios, este historial).
create or replace function public.cfx_opt_nunca() returns text[]
language sql immutable set search_path = '' as $$
  select array['cfx_config', 'config', 'app_settings', 'app_secrets', 'cfx_secretos', 'secreto', 'secretos', 'planes', 'textos', 'cfx_versiones',
    'actualizaciones', 'cfx_socios', 'cfx_cupones', 'cfx_brechas', 'cm_puentes', 'limites', 'cfx_opt_historial', 'cfx_salud', 'cfx_analisis']
$$;

-- Quita las fotos (texto "data:image…") de un JSON: en listas se sacan, en objetos quedan en null. Lo demás queda igual.
create or replace function public.cfx_opt_sin_fotos(j jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare r jsonb;
begin
  if j is null then return null; end if;
  case jsonb_typeof(j)
    when 'string' then return case when (j #>> '{}') like 'data:image%' then 'null'::jsonb else j end;
    when 'array' then
      select coalesce(jsonb_agg(public.cfx_opt_sin_fotos(e) order by o), '[]'::jsonb) into r
      from jsonb_array_elements(j) with ordinality x(e, o) where not (jsonb_typeof(e) = 'string' and (e #>> '{}') like 'data:image%');
      return r;
    when 'object' then
      select coalesce(jsonb_object_agg(k, public.cfx_opt_sin_fotos(v)), '{}'::jsonb) into r from jsonb_each(j) x(k, v);
      return r;
    else return j;
  end case;
end $$;

-- Borrar o contar filas de un SELECT/DELETE armado aquí mismo: devuelve {filas, bytes}. Siempre en tablas que este archivo eligió (nombres con %I).
create or replace function public.cfx_opt_filas(p_tabla text, p_cond text, p_borrar boolean, p_ids uuid[] default '{}', p_emails text[] default '{}') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n bigint; b bigint;
begin
  if p_borrar then
    execute format('with d as (delete from %s x where %s returning pg_column_size(x.*) z) select count(*), coalesce(sum(z), 0) from d', p_tabla, p_cond) into n, b using p_ids, p_emails;
  else
    execute format('select count(*), coalesce(sum(pg_column_size(x.*)), 0) from %s x where %s', p_tabla, p_cond) into n, b using p_ids, p_emails;
  end if;
  return jsonb_build_object('filas', n, 'bytes', b);
end $$;

-- Cuentas: barre todas las tablas de la app buscando columnas de cuenta (mismo criterio probado en L1).
-- p_modo 'usuario' → filas de esas cuentas · 'vaciar' → filas de cualquier cuenta que NO esté en p_ids (inmunes).
create or replace function public.cfx_opt_barrer(p_modo text, p_ids uuid[], p_emails text[], p_borrar boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; c record; cond text; res jsonb := '{}'; x jsonb; pasada int; total bigint; n bigint := 0; b bigint := 0;
  usr text := '^(owner_id|user_id|usuario|usuario_id|cuenta|negocio|negocio_id|cliente_id|invitado|invito|usada_por|created_by|quien|'
    || 'de|para|target_id|anulada_por|aprobada_por|creada_por|anulado_por|creado_por|enviado_por|revisado_por|ultimo_autor|objetivo)$';
  logs text[] := array['cfx_registro', 'cfx_errores', 'cfx_cargas', 'cfx_login_fallos', 'auditoria', 'compartido_log'];
begin
  for pasada in 1..(case when p_borrar then 4 else 1 end) loop
    total := 0;
    for r in select t.oid, s.nspname sch, t.relname tab from pg_class t join pg_namespace s on s.oid = t.relnamespace
             where s.nspname in ('public', 'privado') and t.relkind = 'r' and not t.relname = any(public.cfx_opt_nunca())
               and not (p_modo = 'vaciar' and t.relname = any(logs)) order by t.relname loop
      cond := null;
      for c in select a.attname, a.atttypid from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped
          and ((a.atttypid = 'uuid'::regtype and a.attname <> 'id' and (a.attname ~ usr or exists (select 1 from pg_constraint k
                 where k.conrelid = r.oid and k.contype = 'f' and a.attnum = any(k.conkey)
                   and k.confrelid in ('auth.users'::regclass, coalesce(to_regclass('public.profiles'), 0), coalesce(to_regclass('public.perfiles'), 0)))))
            or (a.atttypid = 'uuid'::regtype and a.attname = 'id' and r.tab in ('profiles', 'perfiles'))
            or (format_type(a.atttypid, null) in ('text', 'character varying', 'citext') and a.attname ~ '^(email|correo|email_directo|invitado_correo|usada_email|quien_email)$')) loop
        cond := coalesce(cond || ' or ', '') || case
          when p_modo = 'vaciar' and c.atttypid = 'uuid'::regtype then format('(x.%I is not null and x.%I <> all($1))', c.attname, c.attname)
          when p_modo = 'vaciar' then format('(coalesce(x.%I, '''') <> '''' and lower(x.%I) <> all($2))', c.attname, c.attname)
          when c.atttypid = 'uuid'::regtype then format('x.%I = any($1)', c.attname)
          else format('lower(x.%I) = any($2)', c.attname) end;
      end loop;
      if cond is null then continue; end if;
      begin
        x := public.cfx_opt_filas(format('%I.%I', r.sch, r.tab), cond, p_borrar, p_ids, p_emails);
        if (x ->> 'filas')::bigint > 0 then
          res := jsonb_set(res, array[r.sch || '.' || r.tab], to_jsonb(coalesce((res ->> (r.sch || '.' || r.tab))::bigint, 0) + (x ->> 'filas')::bigint));
          n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint; total := total + (x ->> 'filas')::bigint;
        end if;
      exception when others then
        -- Otra tabla aún la usa: se reintenta en la pasada siguiente (al final queda anotada con ⚠️).
        if not p_borrar or pasada = 4 then res := jsonb_set(res, array['⚠️ ' || r.tab], to_jsonb(left(sqlerrm, 80))); end if;
      end;
    end loop;
    exit when p_borrar and total = 0 and pasada > 1;
  end loop;
  return jsonb_build_object('filas', n, 'bytes', b, 'tablas', res);
end $$;

-- Fotos dentro de la base (texto "data:image…" o JSON con fotos) en filas de más de p_dias días. Por lotes (p_lote filas por tabla) para no pasar el tiempo límite.
create or replace function public.cfx_opt_fotos(p_dias int, p_borrar boolean, p_lote int default 300) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; c record; fecha text; cond text; sets text; mide text; ids tid[]; n bigint; b bigint; tn bigint := 0; tb bigint := 0; quedan bigint := 0; q bigint;
  res jsonb := '{}'; orden text[] := array['created_at', 'creado', 'creada', 'fecha', 'created', 'updated_at', 'actualizado'];
begin
  for r in select t.oid, s.nspname sch, t.relname tab from pg_class t join pg_namespace s on s.oid = t.relnamespace
           where s.nspname in ('public', 'privado') and t.relkind = 'r' and not t.relname = any(public.cfx_opt_nunca()) order by t.relname loop
    fecha := (select a.attname from pg_attribute a where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attname = any(orden)
              and format_type(a.atttypid, null) in ('timestamp with time zone', 'timestamp without time zone', 'date') order by array_position(orden, a.attname::text) limit 1);
    if fecha is null then continue; end if;
    cond := null; sets := null; mide := null;
    for c in select a.attname k, a.attnotnull nn, format_type(a.atttypid, null) ty from pg_attribute a
             where a.attrelid = r.oid and a.attnum > 0 and not a.attisdropped and a.attgenerated = ''
               and format_type(a.atttypid, null) in ('text', 'character varying', 'jsonb', 'json') loop
      if c.ty in ('jsonb', 'json') then
        cond := coalesce(cond || ' or ', '') || format('x.%I::text like ''%%"data:image%%''', c.k);
        sets := coalesce(sets || ', ', '') || format('%I = case when %I::text like ''%%"data:image%%'' then public.cfx_opt_sin_fotos(%I::jsonb)::%s else %I end', c.k, c.k, c.k, c.ty, c.k);
        mide := coalesce(mide || ' + ', '') || format('case when x.%I::text like ''%%"data:image%%'' then octet_length(x.%I::text) else 0 end', c.k, c.k);
      else
        cond := coalesce(cond || ' or ', '') || format('x.%I like ''data:image%%''', c.k);
        sets := coalesce(sets || ', ', '') || format('%I = case when %I like ''data:image%%'' then %s else %I end', c.k, c.k, case when c.nn then '''''' else 'null' end, c.k);
        mide := coalesce(mide || ' + ', '') || format('case when x.%I like ''data:image%%'' then octet_length(x.%I) else 0 end', c.k, c.k);
      end if;
    end loop;
    if cond is null then continue; end if;
    cond := format('x.%I < now() - make_interval(days => $1) and (%s)', fecha, cond);
    begin
      if p_borrar then
        execute format('select array_agg(ctid), count(*), coalesce(sum(z), 0) from (select x.ctid, (%s) z from %I.%I x where %s limit $2) y', mide, r.sch, r.tab, cond)
          into ids, n, b using greatest(p_dias, 0), greatest(coalesce(p_lote, 300), 1);
        if n > 0 then execute format('update %I.%I set %s where ctid = any($1)', r.sch, r.tab, sets) using ids; end if;
        execute format('select count(*) from %I.%I x where %s', r.sch, r.tab, cond) into q using greatest(p_dias, 0);
        quedan := quedan + q;
      else
        execute format('select count(*), coalesce(sum(%s), 0) from %I.%I x where %s', mide, r.sch, r.tab, cond) into n, b using greatest(p_dias, 0);
      end if;
      if n > 0 then res := jsonb_set(res, array[r.sch || '.' || r.tab], to_jsonb(n)); tn := tn + n; tb := tb + b; end if;
    exception when others then
      res := jsonb_set(res, array['⚠️ ' || r.tab], to_jsonb(left(sqlerrm, 80)));
    end;
  end loop;
  return jsonb_build_object('filas', tn, 'bytes', tb, 'tablas', res, 'quedan', quedan);
end $$;

-- Motor común (sin chequeo: lo llaman cfx_opt_ver / cfx_opt_hacer / cfx_opt_auto). p_borrar = false → solo cuenta (vista previa).
create or replace function public.cfx_opt_correr(p_que text, p_dias int, p_email text, p_borrar boolean, p_lote int default 300) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; x jsonb; res jsonb := '{}'; n bigint := 0; b bigint := 0; d int := greatest(coalesce(p_dias, 0), 0); filtro text;
  inm uuid[]; em text[]; u record; cuentas bigint := 0;
begin
  if p_que in ('avisos_version', 'avisos_comprobantes', 'avisos') then
    for r in select * from public.cfx_opt_avisos_tablas() loop
      filtro := case p_que
        when 'avisos_version' then format('(x.%I ilike ''%%nueva versi%%'')', r.titulo)
        when 'avisos_comprobantes' then format('(x.%I ilike ''%%comprobante%%'' or coalesce(x.%I, '''') ilike ''%%comprobante%%'')', r.titulo, r.cuerpo)
        else 'true' end || case when d > 0 then format(' and x.%I < now() - interval ''%s days''', r.fecha, d) else '' end;
      x := public.cfx_opt_filas(r.tabla, filtro, p_borrar);
      if (x ->> 'filas')::bigint > 0 then res := res || jsonb_build_object(r.tabla, (x ->> 'filas')::bigint); end if;
      n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
    end loop;
  elsif p_que = 'registros' then
    for r in select * from public.cfx_opt_registros_tablas() loop
      x := public.cfx_opt_filas(r.tabla, case when d > 0 then format('x.%I < now() - interval ''%s days''', r.fecha, d) else 'true' end, p_borrar);
      if (x ->> 'filas')::bigint > 0 then res := res || jsonb_build_object(r.tabla, (x ->> 'filas')::bigint); end if;
      n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
    end loop;
  elsif p_que = 'fotos' then
    return public.cfx_opt_fotos(d, p_borrar, p_lote);
  elsif p_que = 'usuario' then
    inm := public.cfx_opt_inmunes();
    select id, lower(email) email into u from auth.users where lower(email) = lower(trim(coalesce(p_email, ''))) limit 1;
    if u.id is null then raise exception 'No hay ninguna cuenta con ese correo en esta app.'; end if;
    if u.id = any(inm) then raise exception '🛡️ Esa cuenta es inmune (administrador o socio): no se borra.'; end if;
    x := public.cfx_opt_barrer('usuario', array[u.id], array[u.email], p_borrar);
    if p_borrar then delete from auth.users where id = u.id; end if;
    return x || jsonb_build_object('cuentas', 1);
  elsif p_que = 'vaciar' then
    if auth.uid() is null then raise exception 'Vaciar solo se hace a mano, con tu sesión de administrador.'; end if;
    if to_regclass('public.cm_puentes') is not null then raise exception 'El Centro de Mando no se vacía (ahí vive tu administración).'; end if;
    if to_regclass('public.base_contenido') is not null or to_regclass('public.guia_redes') is not null then raise exception 'Esta es la base de Cerebro: aquí no se vacía.'; end if;
    inm := public.cfx_opt_inmunes();
    if not auth.uid() = any(inm) then raise exception 'No pude asegurar tu cuenta como inmune: no borro nada.'; end if;
    select coalesce(array_agg(lower(email)), '{}') into em from auth.users where id = any(inm) and email is not null;
    select count(*) into cuentas from auth.users where not (id = any(inm));
    -- 1) Avisos y registros completos · 2) datos de todas las cuentas no inmunes · 3) las cuentas (correo y clave).
    x := public.cfx_opt_correr('avisos', 0, '', p_borrar); res := res || (x -> 'tablas'); n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
    x := public.cfx_opt_correr('registros', 0, '', p_borrar); res := res || (x -> 'tablas'); n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
    x := public.cfx_opt_barrer('vaciar', inm, em, p_borrar); res := res || (x -> 'tablas'); n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
    if p_borrar then delete from auth.users where not (id = any(inm)); end if;
    return jsonb_build_object('filas', n, 'bytes', b, 'tablas', res, 'cuentas', cuentas, 'inmunes', coalesce(array_length(inm, 1), 0));
  else
    raise exception 'Opción no válida';
  end if;
  return jsonb_build_object('filas', n, 'bytes', b, 'tablas', res);
end $$;

-- 👀 Vista previa (SOLO LEE): cuánto se borraría, en qué tablas y cuánto pesa. Para usuario devuelve también la cuenta encontrada.
create or replace function public.cfx_opt_ver(p_que text, p_dias int default 0, p_email text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_opt_chk();
  return public.cfx_opt_correr(p_que, p_dias, p_email, false) || jsonb_build_object('que', p_que, 'dias', greatest(coalesce(p_dias, 0), 0),
    'base', pg_database_size(current_database()), 'inmunes', coalesce(array_length(public.cfx_opt_inmunes(), 1), 0));
end $$;

-- 🗑️ Hacerlo. Usuario: p_confirmar = el correo · Vaciar: p_confirmar = 'VACIAR'. Fotos va por lotes: el CM repite mientras 'quedan' > 0.
create or replace function public.cfx_opt_hacer(p_que text, p_dias int default 0, p_email text default '', p_confirmar text default '', p_lote int default 300) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare x jsonb; quien text;
begin
  perform public.cfx_opt_chk();
  if p_que = 'usuario' and lower(trim(coalesce(p_confirmar, ''))) <> lower(trim(coalesce(p_email, ''))) then raise exception 'Escribe el correo de la cuenta para confirmar.'; end if;
  if p_que = 'vaciar' and upper(trim(coalesce(p_confirmar, ''))) <> 'VACIAR' then raise exception 'Escribe VACIAR para confirmar.'; end if;
  x := public.cfx_opt_correr(p_que, p_dias, p_email, true, least(greatest(coalesce(p_lote, 300), 1), 2000));
  quien := coalesce((select email from auth.users where id = auth.uid()), '');
  if (x ->> 'filas')::bigint > 0 or p_que in ('usuario', 'vaciar') then
    insert into public.cfx_opt_historial (quien, que, dias, filas, bytes, detalle)
    values (quien, p_que || case when p_que = 'usuario' then ': ' || lower(trim(p_email)) else '' end, greatest(coalesce(p_dias, 0), 0),
            (x ->> 'filas')::bigint, (x ->> 'bytes')::bigint, coalesce(x -> 'tablas', '{}'));
    delete from public.cfx_opt_historial where id < (select min(id) from (select id from public.cfx_opt_historial order by id desc limit 500) k);
    perform public.cfx_anotar('optimizar', left(p_que || ': ' || (x ->> 'filas') || ' filas · ' || pg_size_pretty((x ->> 'bytes')::bigint), 200));
  end if;
  return x;
end $$;

-- 📏 Peso de la app (rápido, solo lee): base, tablas más pesadas, avisos, registros, cuentas, inmunes y Storage.
create or replace function public.cfx_opt_peso() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r record; av bigint := 0; rg bigint := 0; k bigint; st bigint := 0; top jsonb;
begin
  perform public.cfx_opt_chk();
  for r in select * from public.cfx_opt_avisos_tablas() loop execute format('select count(*) from %s', r.tabla) into k; av := av + k; end loop;
  for r in select * from public.cfx_opt_registros_tablas() loop execute format('select count(*) from %s', r.tabla) into k; rg := rg + k; end loop;
  select coalesce(jsonb_agg(jsonb_build_object('tabla', t, 'bytes', z, 'filas', greatest(f, 0)) order by z desc), '[]') into top from (
    select n.nspname || '.' || c.relname t, pg_total_relation_size(c.oid) z, c.reltuples::bigint f from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where c.relkind = 'r' and n.nspname in ('public', 'privado') order by 2 desc limit 8) q;
  if to_regclass('storage.objects') is not null then
    begin execute 'select coalesce(sum((metadata->>''size'')::bigint), 0) from storage.objects' into st; exception when others then st := 0; end;
  end if;
  return jsonb_build_object('base', pg_database_size(current_database()), 'tablas', top, 'avisos', av, 'registros', rg,
    'cuentas', (select count(*) from auth.users), 'inmunes', coalesce(array_length(public.cfx_opt_inmunes(), 1), 0), 'storage', st,
    'ultima', (select max(cuando) from public.cfx_opt_historial));
end $$;

-- 🗃️ Lo que ya se optimizó (el registro chiquito).
create or replace function public.cfx_opt_historial_ver(p_n int default 30) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_opt_chk();
  return coalesce((select jsonb_agg(to_jsonb(h) order by h.id desc) from (select * from public.cfx_opt_historial order by id desc limit least(greatest(coalesce(p_n, 30), 1), 200)) h), '[]');
end $$;

-- 🌙 Automático: { activo, hora (0-23, Chile), avisos_dias, registros_dias, fotos_dias } (0 = esa parte no se hace sola). Nunca borra cuentas.
create or replace function public.cfx_opt_config_ver() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_opt_chk();
  return coalesce((select valor from public.cfx_config where clave = 'optimizar'), '{}') ||
    jsonb_build_object('ultima', (select cuando from public.cfx_salud where clave = 'optimizar'), 'ultima_filas', (select valor -> 'filas' from public.cfx_salud where clave = 'optimizar'));
end $$;
create or replace function public.cfx_opt_config_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb;
begin
  perform public.cfx_opt_chk();
  v := jsonb_build_object('activo', coalesce((p ->> 'activo')::boolean, false),
    'hora', least(greatest(coalesce((p ->> 'hora')::int, 4), 0), 23),
    'avisos_dias', least(greatest(coalesce((p ->> 'avisos_dias')::int, 30), 0), 3650),
    'registros_dias', least(greatest(coalesce((p ->> 'registros_dias')::int, 90), 0), 3650),
    'fotos_dias', least(greatest(coalesce((p ->> 'fotos_dias')::int, 180), 0), 3650));
  insert into public.cfx_config (clave, valor) values ('optimizar', v) on conflict (clave) do update set valor = excluded.valor;
  perform public.cfx_anotar('optimizar', 'automático ' || case when (v ->> 'activo')::boolean then 'prendido · ' || (v ->> 'hora') || ':00' else 'apagado' end);
  return public.cfx_opt_config_ver();
end $$;

-- Corre cada hora (pg_cron 'cfx-optimizar'); trabaja solo a la hora elegida (hora de Chile, cambia sola en verano/invierno) y 1 vez al día.
create or replace function public.cfx_opt_auto() returns bigint
language plpgsql security definer set search_path = '' as $$
declare v jsonb := coalesce((select valor from public.cfx_config where clave = 'optimizar'), '{}'); hoy date := (now() at time zone 'America/Santiago')::date;
  x jsonb; tablas jsonb := '{}'; n bigint := 0; b bigint := 0; parte text; dias int; vueltas int;
begin
  if not coalesce((v ->> 'activo')::boolean, false) then return 0; end if;
  if extract(hour from now() at time zone 'America/Santiago')::int <> coalesce((v ->> 'hora')::int, 4) then return 0; end if;
  if exists (select 1 from public.cfx_salud where clave = 'optimizar' and (cuando at time zone 'America/Santiago')::date = hoy) then return 0; end if;
  foreach parte in array array['avisos', 'registros', 'fotos'] loop
    dias := coalesce((v ->> (parte || '_dias'))::int, 0);
    if dias <= 0 then continue; end if;
    vueltas := 0;
    loop
      x := public.cfx_opt_correr(parte, dias, '', true, 300);
      tablas := tablas || coalesce(x -> 'tablas', '{}'); n := n + (x ->> 'filas')::bigint; b := b + (x ->> 'bytes')::bigint;
      vueltas := vueltas + 1;
      exit when parte <> 'fotos' or coalesce((x ->> 'quedan')::bigint, 0) = 0 or (x ->> 'filas')::bigint = 0 or vueltas >= 20;
    end loop;
  end loop;
  insert into public.cfx_salud (clave, valor, cuando) values ('optimizar', jsonb_build_object('filas', n, 'bytes', b), now())
  on conflict (clave) do update set valor = excluded.valor, cuando = excluded.cuando;
  if n > 0 then
    insert into public.cfx_opt_historial (quien, que, filas, bytes, detalle) values ('🌙 automático', 'automático', n, b, tablas);
    perform public.cfx_anotar('optimizar', '🌙 automático: ' || n || ' filas · ' || pg_size_pretty(b));
  end if;
  return n;
end $$;

revoke all on function public.cfx_opt_inmunes(), public.cfx_opt_avisos_tablas(), public.cfx_opt_registros_tablas(), public.cfx_opt_nunca(), public.cfx_opt_sin_fotos(jsonb),
  public.cfx_opt_filas(text, text, boolean, uuid[], text[]), public.cfx_opt_barrer(text, uuid[], text[], boolean), public.cfx_opt_fotos(int, boolean, int),
  public.cfx_opt_correr(text, int, text, boolean, int), public.cfx_opt_auto(), public.cfx_opt_chk() from public, anon, authenticated;
revoke all on function public.cfx_opt_ver(text, int, text), public.cfx_opt_hacer(text, int, text, text, int), public.cfx_opt_peso(), public.cfx_opt_historial_ver(int),
  public.cfx_opt_config_ver(), public.cfx_opt_config_guardar(jsonb) from public, anon;
grant execute on function public.cfx_opt_ver(text, int, text), public.cfx_opt_hacer(text, int, text, text, int), public.cfx_opt_peso(), public.cfx_opt_historial_ver(int),
  public.cfx_opt_config_ver(), public.cfx_opt_config_guardar(jsonb) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-optimizar';
  perform cron.schedule('cfx-optimizar', '23 * * * *', 'select public.cfx_opt_auto()');
exception when others then
  raise notice 'Optimización automática no programada (%).', sqlerrm;
end $$;

-- ---------- Analítica (E24 · E25 · E27): el análisis nocturno lo hace Python en GitHub Actions (SaaS: analisis.yml + analisis/analisis.py) ----------
-- 1) Python lee cfx_analisis_datos() con la conexión del respaldo (solo la base: nadie con cuenta puede llamarla).
-- 2) Calcula tendencias de la app (CM → 📊 Analítica) y, por negocio, clientes que dejaron de comprar y productos quietos (E27).
-- 3) Lo devuelve con cfx_analisis_guardar(): una fila 'app' y una por negocio en cfx_analisis.
-- Ganchos de cada app (opcionales; sin ellos hay solo números generales):
--   cfx_analisis_datos_app() → {ventas: [{n, c, f, m, l: [[clave, cant]]}], clientes: {c: {nombre, tel}}, productos: [{n, k, nombre, stock, creado}],
--                               negocios: [{id, nombre, creado, ingreso}]}
--   cfx_analisis_negocio(u) → uuid del negocio que ve ese usuario (null: ninguno). Módulo 'analisis' (🧩 en el CM).
create table if not exists public.cfx_analisis (clave text primary key, datos jsonb not null default '{}', calculado timestamptz not null default now());
alter table public.cfx_analisis enable row level security;
revoke all on public.cfx_analisis from anon, authenticated;

create or replace function public.cfx_analisis_datos() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a jsonb; d date := (now() at time zone 'America/Santiago')::date;
begin
  if to_regprocedure('public.cfx_analisis_datos_app()') is not null then execute 'select public.cfx_analisis_datos_app()' into a; end if;
  return jsonb_build_object('hoy', d, 'modulo', public.cfx_modulo('analisis'),
    'usuarios', (select jsonb_build_object('total', count(*),
        'activos7', count(*) filter (where last_sign_in_at > now() - interval '7 days'),
        'activos30', count(*) filter (where last_sign_in_at > now() - interval '30 days'),
        'dias', coalesce((select jsonb_object_agg(x.f, x.n) from (select (created_at at time zone 'America/Santiago')::date f, count(*) n from auth.users
          where created_at > now() - interval '61 days' and deleted_at is null group by 1) x), '{}'))
      from auth.users where deleted_at is null),
    'ingresos', coalesce((select jsonb_object_agg(x.f, x.m) from (select (coalesce(resuelto, creado) at time zone 'America/Santiago')::date f, sum(monto) m
      from public.cfx_pagos where estado = 'aprobado' and coalesce(resuelto, creado) > now() - interval '61 days' and coalesce(resuelto, creado) >= public.cfx_ingresos_desde() group by 1) x), '{}'),
    'premium', (select count(distinct cuenta) from public.cfx_pagos where estado = 'aprobado' and coalesce(resuelto, creado) > now() - interval '30 days'),
    'previo', coalesce((select jsonb_object_agg(clave, datos -> 'mov') from public.cfx_analisis where clave <> 'app' and datos ? 'mov'), '{}'),
    'app', a);
end $$;

create or replace function public.cfx_analisis_guardar(p jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0; k text; v jsonb;
begin
  if jsonb_typeof(p -> 'app') = 'object' then
    insert into public.cfx_analisis (clave, datos, calculado) values ('app', p -> 'app', now())
    on conflict (clave) do update set datos = excluded.datos, calculado = now();
  end if;
  delete from public.cfx_analisis where clave <> 'app' and not (coalesce(p -> 'negocios', '{}') ? clave);
  for k, v in select * from jsonb_each(coalesce(p -> 'negocios', '{}')) loop
    insert into public.cfx_analisis (clave, datos, calculado) values (k, v, now())
    on conflict (clave) do update set datos = excluded.datos, calculado = now();
    n := n + 1;
  end loop;
  perform public.cfx_salud_marca('analisis', jsonb_build_object('negocios', n, 'run', coalesce(p ->> 'run', '')));
  return n;
end $$;
revoke all on function public.cfx_analisis_datos(), public.cfx_analisis_guardar(jsonb) from public, anon, authenticated;

-- Centro de Mando → 📊 Analítica.
create or replace function public.cfx_analisis_app() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return (select datos || jsonb_build_object('calculado', calculado) from public.cfx_analisis where clave = 'app');
end $$;
revoke all on function public.cfx_analisis_app() from public, anon;
grant execute on function public.cfx_analisis_app() to authenticated;

-- Para el negocio (E27): sus clientes en riesgo y productos quietos (sin la foto interna del stock).
create or replace function public.cfx_analisis_mio() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid;
begin
  if auth.uid() is null or not public.cfx_modulo('analisis') or to_regprocedure('public.cfx_analisis_negocio(uuid)') is null then return null; end if;
  execute 'select public.cfx_analisis_negocio($1)' into n using auth.uid();
  if n is null or not public.cfx_modulo_de('analisis', n) then return null; end if;
  return (select (datos - 'mov') || jsonb_build_object('calculado', calculado) from public.cfx_analisis where clave = n::text);
end $$;
revoke all on function public.cfx_analisis_mio() from public, anon;
grant execute on function public.cfx_analisis_mio() to authenticated;

-- ---------- G32 d · 🔑 Entrar con QR (núcleo): el celular con sesión aprueba y el computador entra sin escribir la clave ----------
-- 1) El computador (sin cuenta) pide un código: cfx_qr_crear → { token (va en el QR), codigo (6 letras para escribir), secreto (solo el PC) }.
-- 2) El celular con sesión lo abre o lo escribe: cfx_qr_ver muestra qué computador es → "Sí, entrar" = cfx_qr_aprobar.
-- 3) El computador pregunta cada 2 s (cfx_qr_estado). Aprobado → la Edge Function (clave de servidor) canjea UNA vez (cfx_qr_canjear)
--    y devuelve un enlace mágico de un solo uso; el computador lo usa y queda con sesión. Vence a los 2 minutos.
create table if not exists public.cfx_login_qr (
  token       text primary key,
  codigo      text not null,
  secreto     text not null,              -- sha256 del secreto (el secreto real solo lo tiene el computador)
  equipo      text,
  user_id     uuid references auth.users(id) on delete cascade,
  aprobado_at timestamptz,
  usado_at    timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists cfx_login_qr_codigo on public.cfx_login_qr (codigo);
alter table public.cfx_login_qr enable row level security;
revoke all on public.cfx_login_qr from anon, authenticated;

create or replace function public.cfx_qr_crear(p_equipo text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare t text; c text; s text; L text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; b bytea; i int;
begin
  delete from public.cfx_login_qr where created_at < now() - interval '10 minutes';
  if (select count(*) from public.cfx_login_qr where created_at > now() - interval '2 minutes') > 300 then
    return jsonb_build_object('ok', false, 'error', 'Muchos intentos. Espera un minuto.');
  end if;
  t := encode(extensions.gen_random_bytes(18), 'hex');
  s := encode(extensions.gen_random_bytes(24), 'hex');
  loop
    b := extensions.gen_random_bytes(6); c := '';
    for i in 0..5 loop c := c || substr(L, 1 + get_byte(b, i) % length(L), 1); end loop;
    exit when not exists (select 1 from public.cfx_login_qr where codigo = c and usado_at is null);
  end loop;
  insert into public.cfx_login_qr (token, codigo, secreto, equipo)
  values (t, c, encode(extensions.digest(s, 'sha256'), 'hex'), left(nullif(regexp_replace(coalesce(p_equipo, ''), '[^[:alnum:] ·.()-]', '', 'g'), ''), 60));
  return jsonb_build_object('ok', true, 'token', t, 'codigo', c, 'secreto', s, 'vence', 120);
end $$;
grant execute on function public.cfx_qr_crear(text) to anon, authenticated;

-- p = token del QR o el código de 6 letras. Solo códigos de menos de 2 minutos, sin aprobar.
create or replace function public.cfx_qr_buscar(p text) returns public.cfx_login_qr
language sql stable security definer set search_path = '' as $$
  select * from public.cfx_login_qr
  where (token = lower(trim(p)) or codigo = upper(regexp_replace(coalesce(p, ''), '[^A-Za-z0-9]', '', 'g')))
    and created_at > now() - interval '2 minutes' and aprobado_at is null and usado_at is null
  order by created_at desc limit 1 $$;
revoke all on function public.cfx_qr_buscar(text) from public, anon, authenticated;

create or replace function public.cfx_qr_ver(p text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare q public.cfx_login_qr := public.cfx_qr_buscar(p);
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'error', 'Primero inicia sesión en este celular'); end if;
  if q.token is null then return jsonb_build_object('ok', false, 'error', 'El código venció o no existe. En el computador toca "Otro código".'); end if;
  return jsonb_build_object('ok', true, 'equipo', coalesce(q.equipo, 'Computador'),
    'segundos', greatest(0, 120 - extract(epoch from now() - q.created_at)::int));
end $$;
revoke all on function public.cfx_qr_ver(text) from public, anon;
grant execute on function public.cfx_qr_ver(text) to authenticated;

-- El computador pregunta: esperando | aprobado | vencido (con su secreto: nadie más puede preguntar).
create or replace function public.cfx_qr_estado(p_token text, p_secreto text) returns text
language sql stable security definer set search_path = '' as $$
  select coalesce((select case when usado_at is not null then 'vencido'
                               when aprobado_at is not null and aprobado_at > now() - interval '2 minutes' then 'aprobado'
                               when aprobado_at is null and created_at > now() - interval '2 minutes' then 'esperando'
                               else 'vencido' end
    from public.cfx_login_qr where token = p_token and secreto = encode(extensions.digest(coalesce(p_secreto, ''), 'sha256'), 'hex')), 'vencido') $$;
grant execute on function public.cfx_qr_estado(text, text) to anon, authenticated;


-- ---------- G32 f · 🔒 3 claves malas: no se bloquea la cuenta, solo la clave y el QR; se entra con el enlace al correo (gratis) ----------
-- Se cuenta por correo (exista o no la cuenta: no revela nada). Al entrar con el enlace (amr otp/magiclink) se desbloquea.
create table if not exists public.cfx_login_fallos (
  email      text primary key,
  fallos     int not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.cfx_login_fallos enable row level security;
revoke all on public.cfx_login_fallos from anon, authenticated;

create or replace function public.cfx_login_bloqueado(p_email text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select fallos >= 3 from public.cfx_login_fallos where email = lower(trim(coalesce(p_email, '')))), false) $$;
grant execute on function public.cfx_login_bloqueado(text) to anon, authenticated;

-- Clave mala → suma 1 y responde si quedó bloqueada (y cuántos intentos quedan).
create or replace function public.cfx_login_fallo(p_email text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare e text := lower(trim(coalesce(p_email, ''))); n int;
begin
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then return jsonb_build_object('ok', false); end if;
  delete from public.cfx_login_fallos where updated_at < now() - interval '30 days';
  insert into public.cfx_login_fallos (email, fallos) values (e, 1)
  on conflict (email) do update set fallos = least(public.cfx_login_fallos.fallos + 1, 99), updated_at = now()
  returning fallos into n;
  return jsonb_build_object('ok', true, 'bloqueado', n >= 3, 'quedan', greatest(0, 3 - n));
end $$;
grant execute on function public.cfx_login_fallo(text) to anon, authenticated;

-- Con sesión: clave correcta (sin bloqueo) o entró por el enlace del correo → contador a cero. 'estaba' = venía bloqueada (ofrecer cambiar la clave).
create or replace function public.cfx_login_desbloquear() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare e text := lower(coalesce(auth.jwt() ->> 'email', '')); f int; enlace boolean;
begin
  if auth.uid() is null or e = '' then return jsonb_build_object('ok', false); end if;
  enlace := exists (select 1 from jsonb_array_elements(coalesce(auth.jwt() -> 'amr', '[]'::jsonb)) a where a ->> 'method' in ('otp', 'magiclink', 'email/signup', 'recovery'));
  select fallos into f from public.cfx_login_fallos where email = e;
  if f is null then return jsonb_build_object('ok', true, 'estaba', false); end if;
  if f >= 3 and not enlace then return jsonb_build_object('ok', false, 'bloqueado', true); end if;
  delete from public.cfx_login_fallos where email = e;
  return jsonb_build_object('ok', true, 'estaba', f >= 3);
end $$;
revoke all on function public.cfx_login_desbloquear() from public, anon;
grant execute on function public.cfx_login_desbloquear() to authenticated;

-- Aprobar (celular) y canjear (solo la Edge Function, clave de servidor: marca el código usado UNA vez y entrega el correo).
-- El QR también queda cerrado mientras la cuenta esté protegida.
create or replace function public.cfx_qr_aprobar(p text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare q public.cfx_login_qr := public.cfx_qr_buscar(p);
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'error', 'Primero inicia sesión en este celular'); end if;
  if public.cfx_login_bloqueado(auth.jwt() ->> 'email') then return jsonb_build_object('ok', false, 'error', '🔒 Tu cuenta está protegida por 3 claves malas. Entra en el computador con el enlace de tu correo.'); end if;
  if q.token is null then return jsonb_build_object('ok', false, 'error', 'El código venció o no existe. En el computador toca "Otro código".'); end if;
  update public.cfx_login_qr set user_id = auth.uid(), aprobado_at = now() where token = q.token and aprobado_at is null;
  return jsonb_build_object('ok', true);
end $$;
revoke all on function public.cfx_qr_aprobar(text) from public, anon;
grant execute on function public.cfx_qr_aprobar(text) to authenticated;

create or replace function public.cfx_qr_canjear(p_token text, p_secreto text) returns text
language plpgsql security definer set search_path = '' as $$
declare u uuid; m text;
begin
  update public.cfx_login_qr set usado_at = now()
  where token = p_token and secreto = encode(extensions.digest(coalesce(p_secreto, ''), 'sha256'), 'hex')
    and aprobado_at is not null and aprobado_at > now() - interval '2 minutes' and usado_at is null
  returning user_id into u;
  if u is null then return null; end if;
  m := (select email from auth.users where id = u);
  if public.cfx_login_bloqueado(m) then return null; end if;
  return m;
end $$;
revoke all on function public.cfx_qr_canjear(text, text) from public, anon, authenticated;
grant execute on function public.cfx_qr_canjear(text, text) to service_role;

-- ---------- Seguridad (A7): lo que puede hacer alguien sin cuenta (anon) y los buckets de archivos ----------
-- Va al final del núcleo: así alcanza a todas las funciones de la app.
-- 1) En Supabase anon recibe permiso para TODA función nueva ("revoke ... from public" no se lo quita). Las que lo primero que hacen es
--    exigir ser admin igual fallarían: se les quita el permiso a anon (no cambia nada para quien tiene cuenta).
do $$
declare f record;
begin
  for f in select p.oid::regprocedure as fn from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind = 'f' and has_function_privilege('anon', p.oid, 'execute')
      and p.prolang = (select oid from pg_language where lanname = 'plpgsql')
      and substring(lower(p.prosrc) from '\mbegin\M(.*)$') ~ ('^\s*perform\s+' || regexp_replace(lower('public.cfx_es_admin()'), '([().])', '\\\1', 'g') || '\s*;')
  loop
    execute 'revoke execute on function ' || f.fn || ' from public, anon';
  end loop;
end $$;
revoke execute on function public.cfx_anotar(text, text) from public, anon;

-- 2) Buckets públicos (se ven con su dirección): solo fotos y de hasta 5 MB, si la app no puso otro límite.
update storage.buckets set file_size_limit = 5242880 where public and file_size_limit is null;
update storage.buckets set allowed_mime_types = array['image/webp', 'image/jpeg', 'image/png'] where public and allowed_mime_types is null;

-- 3) Revisión para el Centro de Mando → Control → 🛡️ Seguridad.
create or replace function public.cfx_seguridad() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return jsonb_build_object(
    'sin_rls', coalesce((select jsonb_agg(c.relname order by c.relname) from pg_class c join pg_namespace n on n.oid = c.relnamespace
      where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity
        and (has_table_privilege('anon', c.oid, 'select') or has_table_privilege('anon', c.oid, 'insert,update,delete'))), '[]'),
    'anon_escribe', coalesce((select jsonb_agg(p.tablename || ' · ' || lower(p.cmd) order by p.tablename) from pg_policies p
      where p.schemaname = 'public' and p.cmd <> 'SELECT' and (p.roles @> '{anon}' or p.roles @> '{public}')), '[]'),
    'anon_lee', coalesce((select jsonb_agg(distinct p.tablename) from pg_policies p
      where p.schemaname = 'public' and p.cmd in ('SELECT', 'ALL') and (p.roles @> '{anon}' or p.roles @> '{public}')), '[]'),
    'funciones_anon', coalesce((select jsonb_agg(p.proname order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where n.nspname = 'public' and p.prokind = 'f' and p.prosecdef and has_function_privilege('anon', p.oid, 'execute')), '[]'),
    'buckets', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'publico', b.public, 'mb', round(b.file_size_limit / 1048576.0, 1),
        'tipos', b.allowed_mime_types,
        'anon_lista', exists (select 1 from pg_policies p where p.schemaname = 'storage' and p.tablename = 'objects'
          and p.cmd in ('SELECT', 'ALL') and (p.roles @> '{anon}' or p.roles @> '{public}'))) order by b.id) from storage.buckets b), '[]'),
    'humano', public.cfx_humano() - 'site_key' || jsonb_build_object('activo', coalesce(public.cfx_humano() ->> 'site_key', '') <> ''));
end $$;
revoke all on function public.cfx_seguridad() from public, anon;
grant execute on function public.cfx_seguridad() to authenticated;

-- G87 C · 🔑 Clave temporal: la cuenta que crea el admin (o a la que le restablece la clave) debe crear su clave al entrar.
-- Solo guarda el correo (nunca la clave). El admin la marca; la persona la borra al guardar su clave nueva.
create table if not exists public.cfx_clave_temporal (email text primary key, creado timestamptz not null default now());
alter table public.cfx_clave_temporal enable row level security;
revoke all on public.cfx_clave_temporal from anon, authenticated;
create or replace function public.cfx_clave_temporal_marcar(p_email text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  if coalesce(p_email, '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'Correo no válido'; end if;
  insert into public.cfx_clave_temporal (email) values (lower(trim(p_email))) on conflict (email) do update set creado = now();
  perform public.cfx_anotar('clave temporal', lower(trim(p_email)));
end $$;
create or replace function public.cfx_clave_debo() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cfx_clave_temporal t join auth.users u on lower(u.email) = t.email where u.id = auth.uid())
$$;
create or replace function public.cfx_clave_cambiada() returns void
language sql security definer set search_path = '' as $$
  delete from public.cfx_clave_temporal where email = (select lower(email) from auth.users where id = auth.uid())
$$;
revoke all on function public.cfx_clave_temporal_marcar(text), public.cfx_clave_debo(), public.cfx_clave_cambiada() from public, anon;
grant execute on function public.cfx_clave_temporal_marcar(text), public.cfx_clave_debo(), public.cfx_clave_cambiada() to authenticated;
-- ---------- G33 🌐 Dominio de CodeFix (núcleo 2.69, se puede volver a correr) ----------
-- El CM (Control → 🌐 Dominio) arma los dominios en Cloudflare y le guarda a cada app su dirección: ej. https://despega.codefix.cl/
-- "activo" = Cloudflare ya lo sirve. Mientras no esté activo (o vacío) todo sigue en workers.dev como hoy.
-- Público (no es secreto): las apps lo usan para armar links, QR y correos.
insert into public.cfx_config (clave, valor) values ('sitio', '{"dominio": "", "url": "", "activo": false}') on conflict (clave) do nothing;
create or replace function public.cfx_sitio() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((select valor from public.cfx_config where clave = 'sitio'), '{"dominio": "", "url": "", "activo": false}'::jsonb) $$;
revoke all on function public.cfx_sitio() from public;
grant execute on function public.cfx_sitio() to anon, authenticated;
-- Dirección de la app para correos y links del servidor: null si no hay dominio activo (se usa la de siempre).
create or replace function public.cfx_sitio_url() returns text
language sql stable security definer set search_path = '' as $$
  select case when (valor->>'activo')::boolean and coalesce(valor->>'url', '') <> '' then valor->>'url' end
  from public.cfx_config where clave = 'sitio' $$;
revoke all on function public.cfx_sitio_url() from public;
grant execute on function public.cfx_sitio_url() to anon, authenticated;
create or replace function public.cfx_sitio_guardar(p_dominio text, p_url text, p_activo boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare d text := nullif(lower(trim(regexp_replace(coalesce(p_dominio, ''), '^https?://|/.*$|\.$', '', 'gi'))), '');
        u text := nullif(lower(trim(coalesce(p_url, ''))), '');
begin
  perform public.cfx_es_admin();
  if d is not null and (d !~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,24}$' or length(d) > 80) then raise exception 'Escribe solo el dominio, ej: codefix.cl'; end if;
  if u is not null and (u !~ '^https://([a-z0-9-]+\.)+[a-z]{2,24}/$' or d is null or right(u, length(d) + 1) <> d || '/') then raise exception 'Dirección no válida'; end if;
  insert into public.cfx_config (clave, valor) values ('sitio', jsonb_build_object('dominio', coalesce(d, ''), 'url', coalesce(u, ''), 'activo', d is not null and u is not null and coalesce(p_activo, false)))
    on conflict (clave) do update set valor = excluded.valor;
  return public.cfx_sitio();
end $$;
revoke all on function public.cfx_sitio_guardar(text, text, boolean) from public, anon;
grant execute on function public.cfx_sitio_guardar(text, text, boolean) to authenticated;
-- ---------- G61 a · 📲 Push insistente (núcleo): cada aviso se reenvía hasta que el celular confirma que llegó ----------
-- La función de la app (enviar/servidor) anota cada envío por dispositivo (cfx_push_anotar) con un "grupo" (= el aviso).
-- El service worker, al recibirlo, confirma (cfx_push_recibido) → se cortan los reenvíos de ese aviso en TODOS los dispositivos.
-- Sin confirmación se reenvía a los 1, 2, 5, 10, 15 y 30 min y luego cada 1 h, hasta 48 h (más es spam: Google/Apple lo bloquean).
-- Abrir la app también corta lo pendiente de ese celular (cfx_push_abri). Suscripción muerta (404/410) → cfx_push_muerto.
create table if not exists public.cfx_push_entrega (
  id          bigserial primary key,
  grupo       uuid not null,
  endpoint    text not null,
  p256dh      text not null,
  auth        text not null,
  payload     text not null,
  intentos    int not null default 0,
  proximo     timestamptz not null default now() + interval '1 minute',
  recibido_at timestamptz,
  created_at  timestamptz not null default now(),
  unique (grupo, endpoint)
);
create index if not exists cfx_push_entrega_prox on public.cfx_push_entrega (proximo) where recibido_at is null;
create index if not exists cfx_push_entrega_end on public.cfx_push_entrega (endpoint);
alter table public.cfx_push_entrega enable row level security;
revoke all on public.cfx_push_entrega from anon, authenticated;

-- p_lista: [{ grupo, endpoint, p256dh, auth, payload }] (solo la función de la app, con la clave de servidor)
create or replace function public.cfx_push_anotar(p_lista jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  insert into public.cfx_push_entrega (grupo, endpoint, p256dh, auth, payload)
  select (x->>'grupo')::uuid, x->>'endpoint', x->>'p256dh', x->>'auth', x->>'payload'
  from jsonb_array_elements(coalesce(p_lista, '[]'::jsonb)) x
  where x->>'grupo' ~ '^[0-9a-f-]{36}$' and coalesce(x->>'endpoint', '') like 'https://%'
  on conflict (grupo, endpoint) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function public.cfx_push_anotar(jsonb) from public, anon, authenticated;
grant execute on function public.cfx_push_anotar(jsonb) to service_role;

-- Lo que toca reenviar ahora (y deja agendado el siguiente intento). Limpia lo viejo.
create or replace function public.cfx_push_tomar(p_max int default 200) returns setof public.cfx_push_entrega
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.cfx_push_entrega where created_at < now() - interval '50 hours' or recibido_at < now() - interval '1 day';
  return query
  update public.cfx_push_entrega e set intentos = e.intentos + 1,
    proximo = now() + case e.intentos when 0 then interval '1 minute' when 1 then interval '3 minutes' when 2 then interval '5 minutes'
      when 3 then interval '5 minutes' when 4 then interval '15 minutes' else interval '1 hour' end
  where e.id in (select x.id from public.cfx_push_entrega x where x.recibido_at is null and x.proximo <= now() and x.created_at > now() - interval '48 hours'
                 order by x.proximo limit greatest(1, least(coalesce(p_max, 200), 500)) for update skip locked)
  returning e.*;
end $$;
revoke all on function public.cfx_push_tomar(int) from public, anon, authenticated;
grant execute on function public.cfx_push_tomar(int) to service_role;

-- El service worker confirma que llegó (el grupo es un uuid al azar que solo viaja cifrado en el aviso).
create or replace function public.cfx_push_recibido(p_grupo uuid) returns boolean
language sql security definer set search_path = '' as $$
  with u as (update public.cfx_push_entrega set recibido_at = now() where grupo = p_grupo and recibido_at is null returning 1)
  select count(*) > 0 from u;
$$;
grant execute on function public.cfx_push_recibido(uuid) to anon, authenticated;

-- Abrir la app en un celular = ya vio sus avisos: se corta lo pendiente de ese celular (y de esos avisos en los otros).
create or replace function public.cfx_push_abri(p_endpoint text) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  update public.cfx_push_entrega set recibido_at = now()
  where recibido_at is null and grupo in (select grupo from public.cfx_push_entrega where endpoint = p_endpoint and recibido_at is null);
  get diagnostics n = row_count;
  return n;
end $$;
grant execute on function public.cfx_push_abri(text) to anon, authenticated;

-- Suscripción dada de baja (404/410): no se reintenta más a ese celular.
create or replace function public.cfx_push_muerto(p_endpoint text) returns void
language sql security definer set search_path = '' as $$ delete from public.cfx_push_entrega where endpoint = p_endpoint; $$;
revoke all on function public.cfx_push_muerto(text) from public, anon, authenticated;
grant execute on function public.cfx_push_muerto(text) to service_role;

-- ---------------------------------------------------------------------
-- 🧾 Boleta SII del núcleo (G92, desde Despega): el negocio guarda sus datos de emisor y emite la boleta de una venta.
--   Manual: la emite gratis en el SII y anota el N° (folio). Automática: con su API key de OpenFactura (Haulmer) la boleta
--   electrónica (tipo 39, precios con IVA) sale sola. La API key queda solo en la base (al dueño se le muestran 4 caracteres).
--   Gancho por app: cfx_boleta_negocio_app(p_dueno) → negocio de quien llama (null = sin permiso). Cada app lo redefine DESPUÉS
--   de este bloque; el de aquí no da permiso a nadie. Los montos SIEMPRE salen de la base (la app manda solo la venta: ref).
--   Despega mantiene su boleta_* propia (pedidos de la tienda online).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_boleta_cuentas (
  negocio_id uuid primary key,
  modo       text not null default 'manual' check (modo in ('manual', 'openfactura')),
  apikey     text,
  rut        text not null,
  razon      text not null,
  giro       text not null,
  direccion  text not null,
  comuna     text not null,
  auto       boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.cfx_boleta_cuentas enable row level security;
revoke all on public.cfx_boleta_cuentas from anon, authenticated;
create table if not exists public.cfx_boletas (
  negocio_id uuid not null,
  ref        text not null check (ref ~ '^[A-Za-z0-9_:-]{4,80}$'),
  total      numeric not null default 0,
  folio      text,
  url        text,
  error      text,
  intentos   int not null default 0,
  created_at timestamptz not null default now(),
  primary key (negocio_id, ref)
);
alter table public.cfx_boletas enable row level security;
revoke all on public.cfx_boletas from anon, authenticated;

do $$ begin
  if not exists (select 1 from pg_proc where proname = 'cfx_boleta_negocio_app' and pronamespace = 'public'::regnamespace) then
    execute 'create function public.cfx_boleta_negocio_app(p_dueno boolean) returns uuid language sql stable as $f$ select null::uuid $f$';
  end if;
end $$;

-- RUT normal '12345678-5' o null (dígito verificador con cfx_rut_ok).
create or replace function public.cfx_rut_normal(p text) returns text
language sql immutable set search_path = '' as $$
  select case when public.cfx_rut_ok(r) and r ~ '^[0-9]{7,8}[0-9K]$' then ltrim(left(r, -1), '0') || '-' || right(r, 1) end
  from (select upper(regexp_replace(coalesce(p, ''), '[^0-9kK]', '', 'g')) r) x
$$;

create or replace function public.cfx_boleta_estado() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_boleta_negocio_app(false); d boolean := public.cfx_boleta_negocio_app(true) is not null; b public.cfx_boleta_cuentas;
begin
  if n is null then return jsonb_build_object('puede', false); end if;
  select * into b from public.cfx_boleta_cuentas where negocio_id = n;
  return jsonb_build_object('puede', true, 'dueno', d, 'conectado', b.negocio_id is not null, 'modo', coalesce(b.modo, 'manual'), 'rut', b.rut, 'razon', b.razon,
    'giro', b.giro, 'direccion', b.direccion, 'comuna', b.comuna, 'auto', coalesce(b.auto, true), 'fin', case when d then right(b.apikey, 4) end);
end $$;

-- El dueño guarda sus datos (p null = quitar). apikey vacía mantiene la anterior.
create or replace function public.cfx_boleta_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  n uuid := public.cfx_boleta_negocio_app(true); md text := coalesce(p ->> 'modo', 'manual'); rt text := public.cfx_rut_normal(p ->> 'rut');
  k text := nullif(regexp_replace(coalesce(p ->> 'apikey', ''), '\s', '', 'g'), ''); t text;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  if p is null then delete from public.cfx_boleta_cuentas where negocio_id = n; return public.cfx_boleta_estado(); end if;
  if md not in ('manual', 'openfactura') then raise exception 'Modo no válido'; end if;
  if rt is null then raise exception 'RUT no válido: revisa el número y el dígito verificador'; end if;
  foreach t in array array['razon', 'giro', 'direccion', 'comuna'] loop
    if length(trim(coalesce(p ->> t, ''))) < 2 then
      raise exception 'Falta %', case t when 'razon' then 'la razón social' when 'giro' then 'el giro' when 'direccion' then 'la dirección' else 'la comuna' end;
    end if;
  end loop;
  if k is not null and k !~ '^[A-Za-z0-9_-]{16,120}$' then raise exception 'Esa no parece una API key de OpenFactura'; end if;
  if md = 'openfactura' and k is null and not exists (select 1 from public.cfx_boleta_cuentas where negocio_id = n and apikey is not null) then
    raise exception 'Pega tu API key de OpenFactura';
  end if;
  insert into public.cfx_boleta_cuentas (negocio_id, modo, apikey, rut, razon, giro, direccion, comuna, auto)
  values (n, md, k, rt, left(trim(p ->> 'razon'), 100), left(trim(p ->> 'giro'), 80), left(trim(p ->> 'direccion'), 70), left(trim(p ->> 'comuna'), 20), coalesce((p ->> 'auto')::boolean, true))
  on conflict (negocio_id) do update set modo = excluded.modo, apikey = coalesce(excluded.apikey, public.cfx_boleta_cuentas.apikey), rut = excluded.rut, razon = excluded.razon,
    giro = excluded.giro, direccion = excluded.direccion, comuna = excluded.comuna, auto = excluded.auto, updated_at = now();
  return public.cfx_boleta_estado();
end $$;

-- Boleta tipo 39 en el formato de OpenFactura. items = [{ nombre, cant, subtotal }]; si suman más que el total, la diferencia va como descuento.
create or replace function public.cfx_boleta_dte(p_items jsonb, p_total numeric, c public.cfx_boleta_cuentas) returns jsonb
language plpgsql stable set search_path = '' as $$
declare det jsonb := '[]'::jsonb; l jsonb; n int := 0; suma numeric := 0; m numeric; q numeric; tot numeric := round(p_total); neto numeric; d numeric;
begin
  for l in select * from jsonb_array_elements(coalesce(p_items, '[]')) loop
    exit when n >= 59;
    q := greatest(coalesce((l ->> 'cant')::numeric, 1), 1); m := round(coalesce((l ->> 'subtotal')::numeric, 0));
    if m <= 0 then continue; end if;
    n := n + 1; suma := suma + m;
    det := det || jsonb_build_object('NroLinDet', n, 'NmbItem', left(coalesce(nullif(trim(l ->> 'nombre'), ''), 'Producto'), 80), 'QtyItem', q, 'PrcItem', round(m / q, 2), 'MontoItem', m);
  end loop;
  if suma < tot then n := n + 1; det := det || jsonb_build_object('NroLinDet', n, 'NmbItem', 'Otros', 'QtyItem', 1, 'PrcItem', tot - suma, 'MontoItem', tot - suma); suma := tot; end if;
  d := suma - tot; neto := round(tot / 1.19);
  return jsonb_build_object('response', jsonb_build_array('FOLIO', 'SELF_SERVICE'), 'dte', jsonb_build_object(
    'Encabezado', jsonb_build_object(
      'IdDoc', jsonb_build_object('TipoDTE', 39, 'Folio', 0, 'FchEmis', to_char(now() at time zone 'America/Santiago', 'YYYY-MM-DD'), 'IndServicio', 3),
      'Emisor', jsonb_build_object('RUTEmisor', c.rut, 'RznSocEmisor', c.razon, 'GiroEmisor', c.giro, 'DirOrigen', c.direccion, 'CmnaOrigen', c.comuna),
      'Receptor', jsonb_build_object('RUTRecep', '66666666-6'),
      'Totales', jsonb_build_object('MntNeto', neto, 'IVA', tot - neto, 'MntTotal', tot)),
    'Detalle', det) || case when d > 0 then jsonb_build_object('DscRcgGlobal', jsonb_build_array(
      jsonb_build_object('NroLinDR', 1, 'TpoMov', 'D', 'GlosaDR', 'Descuento', 'TpoValor', '$', 'ValorDR', d))) else '{}'::jsonb end);
end $$;

create or replace function public.cfx_of_api(p_key text, p_cuerpo jsonb, p_idem text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare st int; c text;
begin
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '15');
  execute 'select status, content from extensions.http(row($1, $2, $3, $4, $5)::extensions.http_request)' into st, c
    using 'POST', 'https://api.haulmer.com/v2/dte/document',
          array[row('apikey', p_key)::extensions.http_header, row('Idempotency-Key', p_idem)::extensions.http_header], 'application/json', p_cuerpo::text;
  return jsonb_build_object('status', st, 'body', case when c ~ '^\s*[\{\[]' then c::jsonb end);
exception when others then
  return jsonb_build_object('status', 0, 'error', sqlerrm);
end $$;

-- Interna (la llama la función de cada app, que ya revisó el permiso y armó los ítems DESDE LA BASE).
-- p_folio = N° anotado a mano (modo manual); null = OpenFactura. Una boleta por venta: si ya tiene folio, la devuelve.
create or replace function public.cfx_boleta_crear(p_negocio uuid, p_ref text, p_items jsonb, p_total numeric, p_folio text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_boleta_cuentas; b public.cfx_boletas; r jsonb; f text; e text; fm text := nullif(regexp_replace(coalesce(p_folio, ''), '\D', '', 'g'), '');
begin
  if p_negocio is null or p_ref !~ '^[A-Za-z0-9_:-]{4,80}$' then raise exception 'Venta no válida'; end if;
  select * into b from public.cfx_boletas where negocio_id = p_negocio and ref = p_ref;
  if b.folio is not null and (b.url is not null or fm is null) then return jsonb_build_object('ok', true, 'folio', b.folio, 'url', b.url); end if;
  if round(coalesce(p_total, 0)) < 1 then raise exception 'La venta no tiene monto'; end if;
  select * into c from public.cfx_boleta_cuentas where negocio_id = p_negocio;
  if fm is not null or c.negocio_id is null or c.modo <> 'openfactura' then
    if fm is null then return jsonb_build_object('ok', false, 'manual', true, 'error', 'Escribe el N° (folio) de la boleta del SII'); end if;
    if length(fm) > 10 then raise exception 'El N° de boleta tiene hasta 10 dígitos'; end if;
    insert into public.cfx_boletas (negocio_id, ref, total, folio) values (p_negocio, p_ref, round(p_total), fm)
    on conflict (negocio_id, ref) do update set folio = excluded.folio, total = excluded.total, error = null;
    return jsonb_build_object('ok', true, 'folio', fm);
  end if;
  if c.apikey is null then raise exception 'Pega tu API key de OpenFactura en 🧾 Boleta SII'; end if;
  r := public.cfx_of_api(c.apikey, public.cfx_boleta_dte(p_items, p_total, c), 'cfx-' || p_negocio::text || '-' || p_ref);
  f := nullif(coalesce(r #>> '{body,FOLIO}', r #>> '{body,folio}'), '');
  if coalesce((r ->> 'status')::int, 0) in (200, 201) and f is not null then
    insert into public.cfx_boletas (negocio_id, ref, total, folio, url) values (p_negocio, p_ref, round(p_total), left(f, 20),
      case when r #>> '{body,SELF_SERVICE,url}' ~ '^https://[^\s"<>]+$' then left(r #>> '{body,SELF_SERVICE,url}', 500) end)
    on conflict (negocio_id, ref) do update set folio = excluded.folio, url = excluded.url, total = excluded.total, error = null
    returning * into b;
    return jsonb_build_object('ok', true, 'folio', b.folio, 'url', b.url);
  end if;
  e := left(coalesce(case when (r ->> 'status')::int = 0 then 'No se pudo conectar con OpenFactura' end,
                     r #>> '{body,error,message}', r #>> '{body,message}', 'OpenFactura respondió ' || coalesce(r ->> 'status', '?')), 200);
  if (r ->> 'status')::int in (401, 403) then e := 'OpenFactura no aceptó la API key'; end if;
  insert into public.cfx_boletas (negocio_id, ref, total, error, intentos) values (p_negocio, p_ref, round(p_total), e, 1)
  on conflict (negocio_id, ref) do update set error = excluded.error, intentos = public.cfx_boletas.intentos + 1;
  return jsonb_build_object('ok', false, 'error', e);
end $$;
revoke all on function public.cfx_boleta_crear(uuid, text, jsonb, numeric, text), public.cfx_of_api(text, jsonb, text) from public, anon, authenticated;
revoke all on function public.cfx_boleta_estado(), public.cfx_boleta_guardar(jsonb) from public, anon;
grant execute on function public.cfx_boleta_estado(), public.cfx_boleta_guardar(jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- CodeFix · 📣 Anuncios (G93 · G87 D). Solo promos PROPIAS (de CodeFix a quienes usan las apps), nunca publicidad de terceros.
--   CM → Control → 📣 Anuncios: Campaña → Conjuntos (a quién) → Anuncios (título, texto, imagen, botón). Se publican en cada app elegida.
--   En la app: tarjeta con ✕ (no vuelve a salir a esa persona) · cuenta vistas, clics y cierres (1 vez por persona).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_anuncios (
  id uuid primary key, campana uuid not null, campana_nombre text not null default '' check (length(campana_nombre) <= 60),
  conjunto text not null default '' check (length(conjunto) <= 60),
  publico text not null default 'todos' check (publico in ('todos', 'negocios', 'clientes', 'premium', 'gratis')),
  titulo text not null check (length(titulo) between 1 and 80), texto text not null default '' check (length(texto) <= 240),
  imagen text not null default '' check (length(imagen) <= 90000 and (imagen = '' or imagen ~ '^https://' or imagen ~ '^data:image/(png|jpeg|webp);base64,')),
  boton text not null default '' check (length(boton) <= 30),
  link text not null default '' check (length(link) <= 500 and (link = '' or link ~ '^(https://|/|#)')),
  desde date, hasta date, activo boolean not null default true, orden int not null default 0, creado timestamptz not null default now());
create index if not exists cfx_anuncios_campana_idx on public.cfx_anuncios (campana);
create table if not exists public.cfx_anuncio_vistos (
  anuncio uuid not null references public.cfx_anuncios (id) on delete cascade, cuenta uuid not null,
  visto timestamptz not null default now(), clic timestamptz, cerrado timestamptz, primary key (anuncio, cuenta));
-- G96 b 📣 Promos del negocio a SUS clientes: misma tabla, con negocio (null = de CodeFix). Solo las ven sus clientes (gancho de la app).
alter table public.cfx_anuncios add column if not exists negocio uuid;
create index if not exists cfx_anuncios_negocio_idx on public.cfx_anuncios (negocio) where negocio is not null;
alter table public.cfx_anuncios enable row level security;
alter table public.cfx_anuncio_vistos enable row level security;
revoke all on public.cfx_anuncios, public.cfx_anuncio_vistos from anon, authenticated;

-- Publicar una campaña completa en ESTA app: reemplaza sus anuncios (los que ya no vienen se borran). Solo admin.
create or replace function public.cfx_anuncios_publicar(p_campana uuid, p_nombre text, p_lista jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare a jsonb; n int := 0; ids uuid[] := '{}';
begin
  perform public.cfx_es_admin();
  if p_campana is null or jsonb_typeof(coalesce(p_lista, 'null')) <> 'array' or jsonb_array_length(p_lista) > 30 then raise exception 'Datos no válidos'; end if;
  for a in select * from jsonb_array_elements(p_lista) loop
    ids := ids || (a ->> 'id')::uuid;
    insert into public.cfx_anuncios as x (id, campana, campana_nombre, conjunto, publico, titulo, texto, imagen, boton, link, desde, hasta, activo, orden)
    values ((a ->> 'id')::uuid, p_campana, left(trim(coalesce(p_nombre, '')), 60), left(trim(coalesce(a ->> 'conjunto', '')), 60), coalesce(nullif(a ->> 'publico', ''), 'todos'),
            left(trim(coalesce(a ->> 'titulo', '')), 80), left(trim(coalesce(a ->> 'texto', '')), 240), trim(coalesce(a ->> 'imagen', '')), left(trim(coalesce(a ->> 'boton', '')), 30),
            trim(coalesce(a ->> 'link', '')), nullif(a ->> 'desde', '')::date, nullif(a ->> 'hasta', '')::date, coalesce((a ->> 'activo')::boolean, true), n)
    on conflict (id) do update set campana = excluded.campana, campana_nombre = excluded.campana_nombre, conjunto = excluded.conjunto, publico = excluded.publico,
      titulo = excluded.titulo, texto = excluded.texto, imagen = excluded.imagen, boton = excluded.boton, link = excluded.link, desde = excluded.desde,
      hasta = excluded.hasta, activo = excluded.activo, orden = excluded.orden
    where x.campana = p_campana;
    n := n + 1;
  end loop;
  delete from public.cfx_anuncios where campana = p_campana and not (id = any (ids));
  perform public.cfx_anotar('anuncios', 'Campaña "' || left(coalesce(p_nombre, ''), 60) || '": ' || n || ' anuncio(s)');
  return n;
end $$;

-- Quitar una campaña de ESTA app (se borran sus anuncios y contadores). Solo admin.
create or replace function public.cfx_anuncios_quitar(p_campana uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  perform public.cfx_es_admin();
  delete from public.cfx_anuncios where campana = p_campana; get diagnostics n = row_count;
  perform public.cfx_anotar('anuncios', 'Campaña quitada (' || n || ')');
  return n;
end $$;

-- Resultados por anuncio en ESTA app (vistas, clics, cierres = personas distintas). Solo admin.
create or replace function public.cfx_anuncios_admin() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'campana', a.campana, 'titulo', a.titulo, 'activo', a.activo,
    'vistas', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id),
    'clics', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id and v.clic is not null),
    'cierres', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id and v.cerrado is not null)) order by a.creado) from public.cfx_anuncios a where a.negocio is null), '[]');
end $$;

-- G96 b 📣 PROMOS DEL NEGOCIO. Gancho de cada app que tiene clientes con cuenta (y 'promos' en cfx_modulos_app()):
--   cfx_promo_negocios_app(u) jsonb   [{"n": negocio, "nombre": "Barbería Juan"}] de los que u es cliente (sin gancho: ninguno).
-- Módulo 'promos' (con la venta de módulos apagada: Premium). Máx. 3 activas y 10 guardadas por negocio. Validado aquí.
create or replace function public.cfx_promo_negocios(u uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  if u is null or to_regprocedure('public.cfx_promo_negocios_app(uuid)') is null then return '[]'; end if;
  execute 'select public.cfx_promo_negocios_app($1)' into r using u;
  return case when jsonb_typeof(r) = 'array' then r else '[]' end;
end $$;
create or replace function public.cfx_promos_puede(n uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select n is not null and case when public.cfx_venta_on() and 'promos' = any (public.cfx_modulos_de_app()) then public.cfx_modulo_de('promos', n)
    else public.cfx_negocio_premium(n) end
$$;
-- El negocio de quien llama, solo si es el dueño (null si no).
create or replace function public.cfx_promo_mi_negocio() returns uuid
language sql stable security definer set search_path = '' as $$
  select n from (select public.cfx_negocio_cuenta(auth.uid()) n) x where n is not null and public.cfx_negocio_dueno(n) = auth.uid()
$$;
create or replace function public.cfx_promos_mias() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_promo_mi_negocio();
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  return jsonb_build_object('puede', public.cfx_promos_puede(n), 'lista', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'titulo', a.titulo, 'texto', a.texto,
    'imagen', a.imagen, 'boton', a.boton, 'link', a.link, 'desde', a.desde, 'hasta', a.hasta, 'activo', a.activo,
    'vistas', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id),
    'clics', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id and v.clic is not null),
    'cierres', (select count(*) from public.cfx_anuncio_vistos v where v.anuncio = a.id and v.cerrado is not null)) order by a.creado desc)
    from public.cfx_anuncios a where a.negocio = n), '[]'));
end $$;
create or replace function public.cfx_promo_guardar(p jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_promo_mi_negocio(); i uuid := nullif(p ->> 'id', '')::uuid; r uuid; act boolean := coalesce((p ->> 'activo')::boolean, true);
  lk text := trim(coalesce(p ->> 'link', '')); de date := nullif(p ->> 'desde', '')::date; ha date := nullif(p ->> 'hasta', '')::date;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  if not public.cfx_promos_puede(n) then raise exception '📣 Promo destacada es un módulo 🧩: actívalo en Mi plan y módulos'; end if;
  if length(trim(coalesce(p ->> 'titulo', ''))) = 0 then raise exception 'Escribe el título de la promo'; end if;
  if lk <> '' and lk !~ '^https://' then raise exception 'El link debe partir con https://'; end if;
  if ha is not null and de is not null and ha < de then raise exception 'La fecha de término es antes del inicio'; end if;
  if i is null and (select count(*) from public.cfx_anuncios where negocio = n) >= 10 then raise exception 'Máximo 10 promos guardadas: borra alguna'; end if;
  if act and (select count(*) from public.cfx_anuncios where negocio = n and activo and id is distinct from i) >= 3 then raise exception 'Máximo 3 promos activas a la vez: pausa alguna'; end if;
  if i is null then
    insert into public.cfx_anuncios (id, campana, negocio, publico, titulo, texto, imagen, boton, link, desde, hasta, activo)
    values (gen_random_uuid(), gen_random_uuid(), n, 'clientes', left(trim(p ->> 'titulo'), 80), left(trim(coalesce(p ->> 'texto', '')), 240), trim(coalesce(p ->> 'imagen', '')),
            case when lk = '' then '' else left(trim(coalesce(nullif(p ->> 'boton', ''), 'Ver')), 30) end, lk, de, ha, act) returning id into r;
  else
    update public.cfx_anuncios set titulo = left(trim(p ->> 'titulo'), 80), texto = left(trim(coalesce(p ->> 'texto', '')), 240), imagen = trim(coalesce(p ->> 'imagen', '')),
      boton = case when lk = '' then '' else left(trim(coalesce(nullif(p ->> 'boton', ''), 'Ver')), 30) end, link = lk, desde = de, hasta = ha, activo = act
    where id = i and negocio = n returning id into r;
    if r is null then raise exception 'Promo no encontrada'; end if;
  end if;
  return r;
end $$;
create or replace function public.cfx_promo_borrar(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_promo_mi_negocio();
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  delete from public.cfx_anuncios where id = p_id and negocio = n;
end $$;
revoke all on function public.cfx_promo_negocios(uuid), public.cfx_promos_puede(uuid), public.cfx_promo_mi_negocio() from public, anon, authenticated;
revoke all on function public.cfx_promos_mias(), public.cfx_promo_guardar(jsonb), public.cfx_promo_borrar(uuid) from public, anon;
grant execute on function public.cfx_promos_mias(), public.cfx_promo_guardar(jsonb), public.cfx_promo_borrar(uuid) to authenticated;

-- Lo que ve la persona: anuncios activos, vigentes, de su público y que no cerró (máx. 3). La app no los pide para admin/socio.
create or replace function public.cfx_anuncios_ver() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); hoy date := (now() at time zone 'America/Santiago')::date;
begin
  if u is null then return '[]'; end if;
  -- G96 b: + 📣 promos de los negocios de los que es cliente (con el nombre del negocio en 'de'), después de las de CodeFix.
  return coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'titulo', a.titulo, 'texto', a.texto, 'imagen', a.imagen, 'boton', a.boton, 'link', a.link, 'de', a.de) order by a.k, a.orden, a.creado)
    from (select a.*, case when a.negocio is null then 0 else 1 end k, (select x ->> 'nombre' from jsonb_array_elements(ng) x where x ->> 'n' = a.negocio::text limit 1) de
          from public.cfx_anuncios a, (select public.cfx_promo_negocios(u) ng) g
          where a.activo and (a.desde is null or a.desde <= hoy) and (a.hasta is null or a.hasta >= hoy)
            and not exists (select 1 from public.cfx_anuncio_vistos v where v.anuncio = a.id and v.cuenta = u and v.cerrado is not null)
            and (case when a.negocio is null then a.publico = 'todos' or u in (select d from public.cfx_destinatarios(a.publico) d)
                      else exists (select 1 from jsonb_array_elements(ng) x where x ->> 'n' = a.negocio::text) and public.cfx_promos_puede(a.negocio) end)
          order by case when a.negocio is null then 0 else 1 end, a.orden, a.creado limit 3) a), '[]');
end $$;

-- Marca vista / clic / cierre (una fila por persona y anuncio: no se infla contando de nuevo).
create or replace function public.cfx_anuncio_marcar(p_id uuid, p_que text) returns void
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid();
begin
  if u is null or p_que not in ('vista', 'clic', 'cierre') or not exists (select 1 from public.cfx_anuncios where id = p_id) then return; end if;
  insert into public.cfx_anuncio_vistos (anuncio, cuenta) values (p_id, u) on conflict do nothing;
  if p_que = 'clic' then update public.cfx_anuncio_vistos set clic = coalesce(clic, now()) where anuncio = p_id and cuenta = u;
  elsif p_que = 'cierre' then update public.cfx_anuncio_vistos set cerrado = coalesce(cerrado, now()) where anuncio = p_id and cuenta = u; end if;
end $$;
revoke all on function public.cfx_anuncios_publicar(uuid, text, jsonb), public.cfx_anuncios_quitar(uuid), public.cfx_anuncios_admin(), public.cfx_anuncios_ver(), public.cfx_anuncio_marcar(uuid, text) from public, anon;
grant execute on function public.cfx_anuncios_publicar(uuid, text, jsonb), public.cfx_anuncios_quitar(uuid), public.cfx_anuncios_admin(), public.cfx_anuncios_ver(), public.cfx_anuncio_marcar(uuid, text) to authenticated;

-- ---------------------------------------------------------------------
-- G98 ⚡ MERCADO PAGO PROPIO DE CADA NEGOCIO (cobrar a SUS clientes: abonos, arriendos, órdenes…). La plata llega directo al negocio.
--   El dueño pega su Access Token una vez (cfx_mp_neg_guardar; nadie lo puede leer después, ni el equipo ni la app).
--   La app crea un cobro con cfx_mp_neg_cobro(negocio, ref, título, monto, volver, vence) → url de Mercado Pago.
--   Al volver (cfx_mp_neg_revisar(ref)) o cada 1 min (cron 'cfx-mp-neg') la BASE consulta a Mercado Pago: aprobado + CLP + monto
--   completo + n° de pago usado 1 sola vez → marca el cobro pagado y llama al gancho de la app cfx_mp_neg_pagado_app(ref, pago, monto).
--   ref = '<tipo>:<id>' (ej. 'reserva:uuid'); la app decide qué hacer al pagarse (agendar, extender, etc.).
--   Despega tiene su propio mp_cuentas (pedidos) desde antes: no se toca.
-- ---------------------------------------------------------------------
create table if not exists public.cfx_mp_negocio (
  negocio    uuid primary key,
  token      text not null,
  nick       text,
  activo     boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.cfx_mp_negocio enable row level security;
alter table public.cfx_mp_negocio add column if not exists llave_desde timestamptz not null default now(); -- G112 c2
revoke all on public.cfx_mp_negocio from anon, authenticated;

create table if not exists public.cfx_mp_neg_cobros (
  id         uuid primary key default gen_random_uuid(),
  negocio    uuid not null,
  ref        text not null,
  titulo     text,
  monto      int not null check (monto > 0),
  vence      timestamptz,
  pago       text unique,
  pagado_at  timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists cfx_mp_neg_cobros_ref on public.cfx_mp_neg_cobros (ref, created_at desc);
create index if not exists cfx_mp_neg_cobros_pend on public.cfx_mp_neg_cobros (created_at) where pago is null;
alter table public.cfx_mp_neg_cobros enable row level security;
revoke all on public.cfx_mp_neg_cobros from anon, authenticated;

-- El negocio de quien llama, solo si es el dueño (null si no).
create or replace function public.cfx_mp_neg_mio() returns uuid
language sql stable security definer set search_path = '' as $$
  select n from (select public.cfx_negocio_cuenta(auth.uid()) n) x where n is not null and public.cfx_negocio_dueno(n) = auth.uid()
$$;

-- G107: "cobro automático" = su ⚡ Mercado Pago O su 💳 Flow (Webpay). cfx_mp_neg_mp = solo Mercado Pago (suscripciones G106).
create table if not exists public.cfx_flow_negocio (
  negocio    uuid primary key,
  apikey     text not null,
  secret     text not null,
  sandbox    boolean not null default false,
  activo     boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.cfx_flow_negocio enable row level security;
alter table public.cfx_flow_negocio add column if not exists llave_desde timestamptz not null default now(); -- G112 c2
revoke all on public.cfx_flow_negocio from anon, authenticated;
alter table public.cfx_mp_neg_cobros add column if not exists medio text not null default 'mp';
alter table public.cfx_mp_neg_cobros add column if not exists volver text;

-- G162: el token del Mercado Pago del negocio: su cfx_mp_negocio o, si la app tiene el suyo de antes, el gancho
--   cfx_mp_neg_token_app(negocio, solo_activo) → token (Despega: mp_cuentas). p_activo = solo si está activo.
create or replace function public.cfx_mp_neg_tk(p_negocio uuid, p_activo boolean default true) returns text
language plpgsql stable security definer set search_path = '' as $$
declare tk text;
begin
  if p_negocio is null then return null; end if;
  select public.cfx_secreto(token) into tk from public.cfx_mp_negocio where negocio = p_negocio and (activo or not coalesce(p_activo, true));
  if tk is null and to_regprocedure('public.cfx_mp_neg_token_app(uuid, boolean)') is not null then
    execute 'select public.cfx_mp_neg_token_app($1, $2)' into tk using p_negocio, coalesce(p_activo, true);
  end if;
  return nullif(tk, '');
end $$;
revoke all on function public.cfx_mp_neg_tk(uuid, boolean) from public, anon, authenticated;
create or replace function public.cfx_mp_neg_mp(p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.cfx_mp_neg_tk(p_negocio, true) is not null
$$;
create or replace function public.cfx_flow_neg_on(p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cfx_flow_negocio where negocio = p_negocio and activo)
$$;
create or replace function public.cfx_mp_neg_activo(p_negocio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.cfx_mp_neg_mp(p_negocio) or public.cfx_flow_neg_on(p_negocio)
$$;
-- Para la pantalla del cliente: qué botones mostrar.
create or replace function public.cfx_mp_neg_medios(p_negocio uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('mp', public.cfx_mp_neg_mp(p_negocio), 'flow', public.cfx_flow_neg_on(p_negocio))
$$;

create or replace function public.cfx_mp_neg_estado() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('dueno', n is not null, 'conectado', m.negocio is not null, 'activo', coalesce(m.activo, false), 'nick', m.nick, 'fin', right(public.cfx_secreto(m.token), 4),
    'desde', m.llave_desde, 'rotar', coalesce(m.llave_desde < now() - interval '365 days', false))
  from (select public.cfx_mp_neg_mio() n) x left join public.cfx_mp_negocio m on m.negocio = x.n
$$;

-- El dueño conecta (token), activa/pausa (p_activo) o desconecta (sin token y p_activo null).
create or replace function public.cfx_mp_neg_guardar(p_token text, p_activo boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_mp_neg_mio(); tk text := nullif(regexp_replace(coalesce(p_token, ''), '\s', '', 'g'), ''); r jsonb;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  if tk is null then
    if p_activo is null then delete from public.cfx_mp_negocio where negocio = n;
    else
      update public.cfx_mp_negocio set activo = p_activo, updated_at = now() where negocio = n;
      if not found and p_activo then raise exception 'Pega tu Access Token de Mercado Pago'; end if;
    end if;
    return public.cfx_mp_neg_estado();
  end if;
  if tk !~ '^(APP_USR|TEST)-[A-Za-z0-9-]{20,}$' or length(tk) > 300 then raise exception 'Ese no es un Access Token: empieza con APP_USR-'; end if;
  r := public.cfx_mp_api(tk, 'GET', '/users/me');
  if coalesce((r ->> 'status')::int, 0) = 0 then raise exception 'No se pudo conectar con Mercado Pago. Intenta de nuevo.'; end if;
  if (r ->> 'status')::int <> 200 then raise exception 'Mercado Pago no aceptó el token: copia el Access Token de producción'; end if;
  insert into public.cfx_mp_negocio (negocio, token, nick, activo)
  values (n, tk, left(coalesce(r #>> '{body,nickname}', r #>> '{body,email}', ''), 80), coalesce(p_activo, true))
  on conflict (negocio) do update set token = excluded.token, nick = excluded.nick, activo = excluded.activo, updated_at = now();
  return public.cfx_mp_neg_estado();
end $$;

-- La app pide el cobro (solo desde sus funciones; no se llama directo). Devuelve { ok, url } o { ok: false, error }.
-- G107: p_medio 'mp' | 'flow' (null = Mercado Pago si está, si no Flow).
drop function if exists public.cfx_mp_neg_cobro(uuid, text, text, int, text, timestamptz);
create or replace function public.cfx_mp_neg_cobro(p_negocio uuid, p_ref text, p_titulo text, p_monto int, p_volver text, p_vence timestamptz default null, p_medio text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare tk text; c public.cfx_mp_neg_cobros; r jsonb; v text := left(coalesce(p_volver, ''), 500);
        md text := coalesce(p_medio, case when public.cfx_mp_neg_mp(p_negocio) then 'mp' else 'flow' end);
begin
  if md = 'flow' then return public.cfx_flow_neg_cobro(p_negocio, p_ref, p_titulo, p_monto, p_volver, p_vence); end if;
  tk := public.cfx_mp_neg_tk(p_negocio, true);
  if tk is null then return jsonb_build_object('ok', false, 'error', 'Este negocio no tiene Mercado Pago activo'); end if;
  if coalesce(p_monto, 0) < 1 then return jsonb_build_object('ok', false, 'error', 'Monto no válido'); end if;
  if p_vence is not null and p_vence < now() + interval '1 minute' then return jsonb_build_object('ok', false, 'error', 'Se pasó el tiempo para pagar'); end if;
  if exists (select 1 from public.cfx_mp_neg_cobros where ref = p_ref and pago is not null) then return jsonb_build_object('ok', false, 'error', 'Esto ya está pagado'); end if;
  if v !~ '^https://[^\s"<>]+$' then v := null; end if;
  insert into public.cfx_mp_neg_cobros (negocio, ref, titulo, monto, vence) values (p_negocio, left(p_ref, 120), left(coalesce(p_titulo, 'Pago'), 120), p_monto, p_vence)
  returning * into c;
  r := public.cfx_mp_api(tk, 'POST', '/checkout/preferences', jsonb_build_object(
    'items', jsonb_build_array(jsonb_build_object('id', c.id, 'title', c.titulo, 'quantity', 1, 'currency_id', 'CLP', 'unit_price', c.monto)),
    'external_reference', c.id::text,
    'payment_methods', jsonb_build_object('excluded_payment_types', jsonb_build_array(jsonb_build_object('id', 'ticket'))))
    || public.cfx_mp_notif('n:' || c.id::text)
    || case when p_vence is null then '{}'::jsonb else jsonb_build_object('expires', true,
         'expiration_date_to', to_char(p_vence at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+00:00"')) end
    || case when v is null then '{}'::jsonb else jsonb_build_object('back_urls', jsonb_build_object('success', v, 'pending', v, 'failure', v), 'auto_return', 'approved') end);
  if coalesce((r ->> 'status')::int, 0) not in (200, 201) or r #>> '{body,init_point}' is null then
    delete from public.cfx_mp_neg_cobros where id = c.id;
    return jsonb_build_object('ok', false, 'error', 'Mercado Pago no respondió. Intenta de nuevo o usa otro medio de pago.');
  end if;
  return jsonb_build_object('ok', true, 'url', r #>> '{body,init_point}');
end $$;

-- Pregunta a Mercado Pago por UN cobro; si está aprobado (CLP, monto completo, n° no usado) lo marca y llama al gancho de la app.
create or replace function public.cfx_mp_neg_confirmar(p_id uuid) returns boolean
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_mp_neg_cobros; tk text; r jsonb; pg jsonb;
begin
  select * into c from public.cfx_mp_neg_cobros where id = p_id for update skip locked;
  if c.id is null then return false; end if;
  if c.pago is not null then return true; end if;
  if c.medio = 'flow' then return public.cfx_flow_neg_confirmar(c); end if;  -- G107
  tk := public.cfx_mp_neg_tk(c.negocio, false);
  if tk is null then return false; end if;
  r := public.cfx_mp_api(tk, 'GET', '/v1/payments/search?sort=date_created&criteria=desc&external_reference=' || c.id::text);
  select e into pg from jsonb_array_elements(coalesce(r #> '{body,results}', '[]'::jsonb)) e
  where e ->> 'status' = 'approved' and e ->> 'external_reference' = c.id::text
    and coalesce(e ->> 'currency_id', 'CLP') = 'CLP' and (e ->> 'transaction_amount')::numeric >= c.monto
    and not exists (select 1 from public.cfx_mp_neg_cobros u where u.pago = left(e ->> 'id', 40)) limit 1;
  if pg is null then return false; end if;
  update public.cfx_mp_neg_cobros set pago = left(pg ->> 'id', 40), pagado_at = now() where id = c.id;
  if c.ref like 'rcob:%' then perform public.cfx_recurrente_cobrado(c.ref, left(pg ->> 'id', 40), c.monto, 'mp');  -- G162 🔁
  elsif to_regprocedure('public.cfx_mp_neg_pagado_app(text, text, integer)') is not null then
    execute 'select public.cfx_mp_neg_pagado_app($1, $2, $3)' using c.ref, left(pg ->> 'id', 40), c.monto;
  end if;
  return true;
end $$;

-- Al volver de Mercado Pago: revisa los cobros de esa referencia (la app lo llama dentro de su propia función, con su control de acceso).
create or replace function public.cfx_mp_neg_revisar(p_ref text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare i uuid;
begin
  if exists (select 1 from public.cfx_mp_neg_cobros where ref = p_ref and pago is not null) then return true; end if;
  for i in select id from public.cfx_mp_neg_cobros where ref = p_ref and pago is null and created_at > now() - interval '3 days' order by created_at desc limit 5 loop
    if public.cfx_mp_neg_confirmar(i) then return true; end if;
  end loop;
  return false;
end $$;

create or replace function public.cfx_mp_neg_pagado(p_ref text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cfx_mp_neg_cobros where ref = p_ref and pago is not null)
$$;

-- Cada 1 min: cobros abiertos de los últimos 2 días (por si la persona no volvió a la página).
create or replace function public.cfx_mp_neg_revisar_pendientes() returns int
language plpgsql security definer set search_path = '' as $$
declare i uuid; n int := 0;
begin
  for i in select id from public.cfx_mp_neg_cobros c where pago is null and created_at > now() - interval '2 days'
             and (vence is null or vence > now() - interval '30 minutes')
             and not exists (select 1 from public.cfx_mp_neg_cobros p where p.ref = c.ref and p.pago is not null)
           order by created_at desc limit 40 loop
    if public.cfx_mp_neg_confirmar(i) then n := n + 1; end if;
  end loop;
  delete from public.cfx_mp_neg_cobros where pago is null and created_at < now() - interval '30 days';
  return n;
end $$;

-- ---------------------------------------------------------------------
-- G107 💳 FLOW PROPIO DE CADA NEGOCIO (Webpay débito/crédito, transferencia y MACH; la plata llega a SU cuenta Flow).
--   Mismo molde que su Mercado Pago: el dueño pega API Key + Secret Key 1 vez (nadie las lee después). El cobro va en
--   cfx_mp_neg_cobros (medio 'flow'), se confirma con getStatusByCommerceId (pagado + CLP + monto completo + n° de Flow 1 vez)
--   al volver, con el aviso de Flow (función ?cfx_mp=n:<id>) y con el cron 'cfx-mp-neg' → mismo gancho cfx_mp_neg_pagado_app.
--   Flow exige el correo de quien paga: el de la persona con sesión; si no hay (invitado), el del dueño (le llega el recibo).
-- ---------------------------------------------------------------------
create or replace function public.cfx_flow_neg_cfg(p_negocio uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('apikey', public.cfx_secreto(apikey), 'secret', public.cfx_secreto(secret), 'sandbox', sandbox) from public.cfx_flow_negocio where negocio = p_negocio
$$;

create or replace function public.cfx_flow_neg_cobro(p_negocio uuid, p_ref text, p_titulo text, p_monto int, p_volver text, p_vence timestamptz default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f jsonb; c public.cfx_mp_neg_cobros; r jsonb; v text := left(coalesce(p_volver, ''), 500); n text; em text;
begin
  if not public.cfx_flow_neg_on(p_negocio) then return jsonb_build_object('ok', false, 'error', 'Este negocio no tiene Webpay (Flow) activo'); end if;
  f := public.cfx_flow_neg_cfg(p_negocio);
  if coalesce(p_monto, 0) < 350 then return jsonb_build_object('ok', false, 'error', 'Webpay cobra desde $350. Usa otro medio de pago.'); end if;
  if p_vence is not null and p_vence < now() + interval '1 minute' then return jsonb_build_object('ok', false, 'error', 'Se pasó el tiempo para pagar'); end if;
  if exists (select 1 from public.cfx_mp_neg_cobros where ref = p_ref and pago is not null) then return jsonb_build_object('ok', false, 'error', 'Esto ya está pagado'); end if;
  if v !~ '^https://[^\s"<>]+$' then v := null; end if;
  select email into em from auth.users where id = auth.uid();
  if coalesce(em, '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then select email into em from auth.users where id = public.cfx_negocio_dueno(p_negocio); end if;
  if coalesce(em, '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then return jsonb_build_object('ok', false, 'error', 'Falta un correo para Webpay. Usa otro medio de pago.'); end if;
  insert into public.cfx_mp_neg_cobros (negocio, ref, titulo, monto, vence, medio, volver)
  values (p_negocio, left(p_ref, 120), left(coalesce(p_titulo, 'Pago'), 120), p_monto, p_vence, 'flow', v) returning * into c;
  n := public.cfx_mp_notif('n:' || c.id::text) ->> 'notification_url';
  if n is null and v is null then
    delete from public.cfx_mp_neg_cobros where id = c.id;
    return jsonb_build_object('ok', false, 'error', 'Webpay no está listo en esta app. Usa otro medio de pago.');
  end if;
  r := public.cfx_flow_api('POST', '/payment/create', jsonb_build_object('commerceOrder', c.id::text, 'subject', c.titulo,
    'currency', 'CLP', 'amount', c.monto::text, 'email', lower(em), 'paymentMethod', '9',
    'urlConfirmation', coalesce(n, v), 'urlReturn', coalesce(n || '&cfx_volver=1', v))
    || case when p_vence is null then '{}'::jsonb else jsonb_build_object('timeout', greatest(120, least(86400, extract(epoch from p_vence - now())::int))::text) end, f);
  if coalesce((r ->> 'status')::int, 0) <> 200 or coalesce(r #>> '{body,url}', '') !~ '^https://' or coalesce(r #>> '{body,token}', '') = '' then
    delete from public.cfx_mp_neg_cobros where id = c.id;
    return jsonb_build_object('ok', false, 'error', 'Webpay (Flow) no respondió. Intenta de nuevo o usa otro medio de pago.');
  end if;
  return jsonb_build_object('ok', true, 'url', (r #>> '{body,url}') || '?token=' || public.cfx_url_cod(r #>> '{body,token}'));
end $$;

create or replace function public.cfx_flow_neg_confirmar(c public.cfx_mp_neg_cobros) returns boolean
language plpgsql security definer set search_path = '' as $$
declare f jsonb := public.cfx_flow_neg_cfg(c.negocio); r jsonb; b jsonb; nro text;
begin
  if f is null then return false; end if;
  r := public.cfx_flow_api('GET', '/payment/getStatusByCommerceId', jsonb_build_object('commerceId', c.id::text), f);
  b := r -> 'body';
  if coalesce((r ->> 'status')::int, 0) <> 200 or b is null or coalesce((b ->> 'status')::int, 0) <> 2 or b ->> 'commerceOrder' is distinct from c.id::text
     or coalesce(b ->> 'currency', 'CLP') <> 'CLP' or coalesce((b ->> 'amount')::numeric, 0) < c.monto or coalesce(b ->> 'flowOrder', '') = '' then return false; end if;
  nro := 'flow:' || left(b ->> 'flowOrder', 34);
  if exists (select 1 from public.cfx_mp_neg_cobros u where u.pago = nro) then return false; end if;
  update public.cfx_mp_neg_cobros set pago = nro, pagado_at = now() where id = c.id;
  if c.ref like 'rcob:%' then perform public.cfx_recurrente_cobrado(c.ref, nro, c.monto, 'flow');  -- G162 🔁
  elsif to_regprocedure('public.cfx_mp_neg_pagado_app(text, text, integer)') is not null then
    execute 'select public.cfx_mp_neg_pagado_app($1, $2, $3)' using c.ref, nro, c.monto;
  end if;
  return true;
end $$;

create or replace function public.cfx_flow_neg_estado() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('dueno', n is not null, 'conectado', f.negocio is not null, 'activo', coalesce(f.activo, false), 'sandbox', coalesce(f.sandbox, false), 'fin', right(public.cfx_secreto(f.apikey), 4),
    'desde', f.llave_desde, 'rotar', coalesce(f.llave_desde < now() - interval '365 days', false))
  from (select public.cfx_mp_neg_mio() n) x left join public.cfx_flow_negocio f on f.negocio = x.n
$$;

-- El dueño conecta (llaves), activa/pausa (p_activo) o desconecta (sin llaves y p_activo null).
create or replace function public.cfx_flow_neg_guardar(p_apikey text, p_secret text, p_activo boolean, p_sandbox boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_mp_neg_mio(); k text := nullif(regexp_replace(coalesce(p_apikey, ''), '\s', '', 'g'), '');
        sc text := nullif(regexp_replace(coalesce(p_secret, ''), '\s', '', 'g'), ''); r jsonb;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  if k is null and sc is null then
    if p_activo is null then delete from public.cfx_flow_negocio where negocio = n;
    else
      update public.cfx_flow_negocio set activo = p_activo, updated_at = now() where negocio = n;
      if not found and p_activo then raise exception 'Pega tu API Key y tu Secret Key de Flow'; end if;
    end if;
    return public.cfx_flow_neg_estado();
  end if;
  if k is null or sc is null then raise exception 'Pega las 2 llaves: API Key y Secret Key'; end if;
  if k !~ '^[A-Za-z0-9-]{20,80}$' then raise exception 'Esa no parece una API Key de Flow (Integración → API Keys)'; end if;
  if sc !~ '^[A-Za-z0-9]{20,100}$' then raise exception 'Esa no parece una Secret Key de Flow'; end if;
  r := public.cfx_flow_api('GET', '/payment/getStatusByCommerceId', jsonb_build_object('commerceId', 'cfx-prueba'),
    jsonb_build_object('apikey', k, 'secret', sc, 'sandbox', coalesce(p_sandbox, false)));
  if coalesce((r ->> 'status')::int, 0) = 0 then raise exception 'No se pudo conectar con Flow. Intenta de nuevo.'; end if;
  if (r ->> 'status')::int in (401, 403) then raise exception 'Flow no aceptó las llaves: cópialas de nuevo (¿son de producción o de pruebas?)'; end if;
  insert into public.cfx_flow_negocio (negocio, apikey, secret, sandbox, activo) values (n, k, sc, coalesce(p_sandbox, false), coalesce(p_activo, true))
  on conflict (negocio) do update set apikey = excluded.apikey, secret = excluded.secret, sandbox = excluded.sandbox, activo = excluded.activo, updated_at = now();
  return public.cfx_flow_neg_estado();
end $$;

revoke all on function public.cfx_flow_neg_cfg(uuid), public.cfx_flow_neg_cobro(uuid, text, text, int, text, timestamptz), public.cfx_flow_neg_confirmar(public.cfx_mp_neg_cobros) from public, anon, authenticated;
revoke all on function public.cfx_flow_neg_estado(), public.cfx_flow_neg_guardar(text, text, boolean, boolean) from public, anon;
grant execute on function public.cfx_flow_neg_estado(), public.cfx_flow_neg_guardar(text, text, boolean, boolean) to authenticated;

revoke all on function public.cfx_mp_neg_mio(), public.cfx_mp_neg_activo(uuid), public.cfx_mp_neg_cobro(uuid, text, text, int, text, timestamptz, text),
  public.cfx_mp_neg_mp(uuid), public.cfx_flow_neg_on(uuid), public.cfx_mp_neg_medios(uuid),
  public.cfx_mp_neg_confirmar(uuid), public.cfx_mp_neg_revisar(text), public.cfx_mp_neg_pagado(text), public.cfx_mp_neg_revisar_pendientes() from public, anon, authenticated;
revoke all on function public.cfx_mp_neg_estado(), public.cfx_mp_neg_guardar(text, boolean) from public, anon;
grant execute on function public.cfx_mp_neg_estado(), public.cfx_mp_neg_guardar(text, boolean) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-mp-neg';
  perform cron.schedule('cfx-mp-neg', '* * * * *', 'select public.cfx_mp_neg_revisar_pendientes()');
exception when others then
  raise notice 'Revisión de Mercado Pago de los negocios no programada (%).', sqlerrm;
end $$;

-- ---------------------------------------------------------------------
-- G106 ⚡ PAGO AUTOMÁTICO CON TARJETA (suscripción "preapproval" de Mercado Pago, con el MP PROPIO del negocio).
--   La persona autoriza su tarjeta 1 vez en Mercado Pago; MP la cobra sola cada mes, sin que nadie toque nada.
--   La app crea la suscripción con cfx_mp_neg_suscribir(negocio, ref, título, monto, correo, volver, inicio) → url de MP.
--   La BASE pregunta a MP (al volver y con el cron 'cfx-mp-neg'): estado de la suscripción + cobros aprobados (CLP, monto
--   completo, cada cobro 1 sola vez) → gancho de la app cfx_mp_neg_sub_app(ref, evento, pago, monto); evento = 'activa' | 'cobro' | 'cancelada'.
--   cfx_mp_neg_sub_cancelar(ref) la apaga EN Mercado Pago (si MP no responde, no se marca: se reintenta).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_mp_neg_subs (
  id          uuid primary key default gen_random_uuid(),
  negocio     uuid not null,
  ref         text not null,
  titulo      text,
  monto       int not null check (monto > 0),
  preapproval text unique,
  estado      text not null default 'pendiente' check (estado in ('pendiente', 'activa', 'pausada', 'cancelada')),
  cobros      int not null default 0,
  ultimo_at   timestamptz,
  revisado_at timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists cfx_mp_neg_subs_ref on public.cfx_mp_neg_subs (ref, created_at desc);
create index if not exists cfx_mp_neg_subs_viva on public.cfx_mp_neg_subs (revisado_at) where estado <> 'cancelada';
alter table public.cfx_mp_neg_subs enable row level security;
revoke all on public.cfx_mp_neg_subs from anon, authenticated;

create table if not exists public.cfx_mp_neg_sub_pagos (
  id    text primary key,          -- n° del cobro autorizado de MP (1 sola vez)
  sub   uuid not null,
  pago  text,
  monto int not null,
  at    timestamptz not null default now()
);
alter table public.cfx_mp_neg_sub_pagos enable row level security;
revoke all on public.cfx_mp_neg_sub_pagos from anon, authenticated;

create or replace function public._cfx_mp_neg_sub_gancho(p_ref text, p_evento text, p_pago text, p_monto int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p_ref like 'rec:%' then perform public.cfx_recurrente_auto_evento(p_ref, p_evento, p_pago, p_monto); return; end if;  -- G162 🔁
  if to_regprocedure('public.cfx_mp_neg_sub_app(text, text, text, integer)') is not null then
    execute 'select public.cfx_mp_neg_sub_app($1, $2, $3, $4)' using p_ref, p_evento, p_pago, p_monto;
  end if;
end $$;

-- La app pide la suscripción (solo desde sus funciones). Devuelve { ok, url } o { ok: false, error }.
-- G162: p_dias (7…365) = cada cuántos días cobra MP (null = 1 vez al mes, como siempre).
create or replace function public.cfx_mp_neg_suscribir_cada(p_negocio uuid, p_ref text, p_titulo text, p_monto int, p_email text, p_volver text, p_inicio timestamptz, p_dias int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare tk text; s public.cfx_mp_neg_subs; r jsonb; v text := left(coalesce(p_volver, ''), 500); m text := lower(trim(coalesce(p_email, '')));
  ini timestamptz := greatest(coalesce(p_inicio, now()), now() + interval '5 minutes');
begin
  tk := public.cfx_mp_neg_tk(p_negocio, true);
  if tk is null then return jsonb_build_object('ok', false, 'error', 'Este negocio no tiene Mercado Pago activo'); end if;
  if coalesce(p_monto, 0) < 1 then return jsonb_build_object('ok', false, 'error', 'Monto no válido'); end if;
  if m !~ '^[^@\s"<>]+@[^@\s"<>]+\.[a-z]{2,}$' or length(m) > 120 then return jsonb_build_object('ok', false, 'error', 'Escribe el correo de tu cuenta de Mercado Pago'); end if;
  if v !~ '^https://[^\s"<>]+$' then return jsonb_build_object('ok', false, 'error', 'Falta la dirección de regreso'); end if;
  if exists (select 1 from public.cfx_mp_neg_subs where ref = p_ref and estado in ('activa', 'pausada')) then
    return jsonb_build_object('ok', false, 'error', 'Ya tienes el pago automático');
  end if;
  update public.cfx_mp_neg_subs set estado = 'cancelada', updated_at = now() where ref = p_ref and estado = 'pendiente';  -- intento anterior sin autorizar
  insert into public.cfx_mp_neg_subs (negocio, ref, titulo, monto) values (p_negocio, left(p_ref, 120), left(coalesce(p_titulo, 'Pago mensual'), 120), p_monto)
  returning * into s;
  r := public.cfx_mp_api(tk, 'POST', '/preapproval', jsonb_build_object(
    'reason', s.titulo, 'external_reference', s.id::text, 'payer_email', m, 'back_url', v, 'status', 'pending',
    'auto_recurring', jsonb_build_object('frequency', case when p_dias between 7 and 365 then p_dias else 1 end, 'frequency_type', case when p_dias between 7 and 365 then 'days' else 'months' end, 'currency_id', 'CLP', 'transaction_amount', s.monto,
      'start_date', to_char(ini at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+00:00"'))));
  if coalesce((r ->> 'status')::int, 0) not in (200, 201) or r #>> '{body,init_point}' is null or r #>> '{body,id}' is null then
    delete from public.cfx_mp_neg_subs where id = s.id;
    return jsonb_build_object('ok', false, 'error', coalesce('Mercado Pago: ' || left(r #>> '{body,message}', 160), 'Mercado Pago no respondió. Intenta de nuevo.'));
  end if;
  update public.cfx_mp_neg_subs set preapproval = left(r #>> '{body,id}', 60), revisado_at = now() where id = s.id;
  return jsonb_build_object('ok', true, 'url', r #>> '{body,init_point}');
end $$;

create or replace function public.cfx_mp_neg_suscribir(p_negocio uuid, p_ref text, p_titulo text, p_monto int, p_email text, p_volver text, p_inicio timestamptz default null) returns jsonb
language sql security definer set search_path = '' as $$ select public.cfx_mp_neg_suscribir_cada(p_negocio, p_ref, p_titulo, p_monto, p_email, p_volver, p_inicio, null) $$;

-- Pregunta a MP por UNA suscripción: estado + cobros nuevos. Devuelve cuántos cobros nuevos encontró.
create or replace function public.cfx_mp_neg_sub_revisar(p_id uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare s public.cfx_mp_neg_subs; tk text; r jsonb; e jsonb; nuevo text; n int := 0;
begin
  select * into s from public.cfx_mp_neg_subs where id = p_id for update skip locked;
  if s.id is null or s.preapproval is null or s.estado = 'cancelada' then return 0; end if;
  tk := public.cfx_mp_neg_tk(s.negocio, false);
  if tk is null then return 0; end if;
  update public.cfx_mp_neg_subs set revisado_at = now() where id = s.id;
  r := public.cfx_mp_api(tk, 'GET', '/preapproval/' || s.preapproval);
  if coalesce((r ->> 'status')::int, 0) = 200 then
    nuevo := case r #>> '{body,status}' when 'authorized' then 'activa' when 'paused' then 'pausada' when 'cancelled' then 'cancelada' else s.estado end;
    if nuevo <> s.estado then
      update public.cfx_mp_neg_subs set estado = nuevo, updated_at = now() where id = s.id;
      if nuevo in ('activa', 'cancelada') then perform public._cfx_mp_neg_sub_gancho(s.ref, nuevo, null, s.monto); end if;
    end if;
  end if;
  r := public.cfx_mp_api(tk, 'GET', '/authorized_payments/search?preapproval_id=' || s.preapproval);
  for e in select x from jsonb_array_elements(coalesce(r #> '{body,results}', '[]'::jsonb)) x
           where coalesce(x #>> '{payment,status}', '') = 'approved' and coalesce(x ->> 'preapproval_id', s.preapproval) = s.preapproval
             and coalesce(x ->> 'currency_id', 'CLP') = 'CLP' and coalesce((x ->> 'transaction_amount')::numeric, 0) >= s.monto
             and x ->> 'id' is not null loop
    insert into public.cfx_mp_neg_sub_pagos (id, sub, pago, monto) values (left(e ->> 'id', 40), s.id, left(e #>> '{payment,id}', 40), s.monto)
    on conflict do nothing;
    if found then
      n := n + 1;
      update public.cfx_mp_neg_subs set cobros = cobros + 1, ultimo_at = now(), estado = case when estado = 'pendiente' then 'activa' else estado end, updated_at = now() where id = s.id;
      perform public._cfx_mp_neg_sub_gancho(s.ref, 'cobro', left(coalesce(e #>> '{payment,id}', e ->> 'id'), 40), s.monto);
    end if;
  end loop;
  return n;
end $$;

-- La app revisa las suscripciones de una referencia (al volver de MP), dentro de su propia función con su control de acceso.
create or replace function public.cfx_mp_neg_sub_revisar_ref(p_ref text) returns int
language plpgsql security definer set search_path = '' as $$
declare i uuid; n int := 0;
begin
  for i in select id from public.cfx_mp_neg_subs where ref = p_ref and estado <> 'cancelada' order by created_at desc limit 3 loop
    n := n + public.cfx_mp_neg_sub_revisar(i);
  end loop;
  return n;
end $$;

-- Lo que la app muestra: la suscripción viva más nueva de esa referencia (o null).
create or replace function public.cfx_mp_neg_sub_ver(p_ref text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('estado', estado, 'monto', monto, 'cobros', cobros, 'ultimo', ultimo_at, 'desde', created_at)
  from public.cfx_mp_neg_subs where ref = p_ref and estado <> 'cancelada' order by created_at desc limit 1
$$;

-- Apaga en Mercado Pago todas las suscripciones vivas de esa referencia. false = MP no respondió (no se marca; se reintenta).
create or replace function public.cfx_mp_neg_sub_cancelar(p_ref text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare s public.cfx_mp_neg_subs; tk text; r jsonb; todo boolean := true;
begin
  for s in select * from public.cfx_mp_neg_subs where ref = p_ref and estado <> 'cancelada' for update loop
    tk := public.cfx_mp_neg_tk(s.negocio, false);
    if s.preapproval is not null and tk is not null then
      r := public.cfx_mp_api(tk, 'PUT', '/preapproval/' || s.preapproval, jsonb_build_object('status', 'cancelled'));
      if coalesce((r ->> 'status')::int, 0) not in (200, 201) and coalesce(r #>> '{body,status}', '') <> 'cancelled' then todo := false; continue; end if;
    end if;
    update public.cfx_mp_neg_subs set estado = 'cancelada', updated_at = now() where id = s.id;
  end loop;
  return todo;
end $$;

-- Cron: pendientes (cada 1 min, 2 días; después se dan por abandonadas) · vivas (cada 30 min).
create or replace function public.cfx_mp_neg_subs_revisar() returns int
language plpgsql security definer set search_path = '' as $$
declare i uuid; n int := 0;
begin
  update public.cfx_mp_neg_subs set estado = 'cancelada', updated_at = now() where estado = 'pendiente' and created_at < now() - interval '2 days' and cobros = 0;
  for i in select id from public.cfx_mp_neg_subs where estado <> 'cancelada' and preapproval is not null
             and (revisado_at is null or revisado_at < now() - case when estado = 'pendiente' then interval '1 minute' else interval '30 minutes' end)
           order by revisado_at nulls first limit 30 loop
    n := n + public.cfx_mp_neg_sub_revisar(i);
  end loop;
  return n;
end $$;

revoke all on function public._cfx_mp_neg_sub_gancho(text, text, text, int), public.cfx_mp_neg_suscribir(uuid, text, text, int, text, text, timestamptz), public.cfx_mp_neg_suscribir_cada(uuid, text, text, int, text, text, timestamptz, int),
  public.cfx_mp_neg_sub_revisar(uuid), public.cfx_mp_neg_sub_revisar_ref(text), public.cfx_mp_neg_sub_ver(text), public.cfx_mp_neg_sub_cancelar(text),
  public.cfx_mp_neg_subs_revisar() from public, anon, authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-mp-neg-subs';
  perform cron.schedule('cfx-mp-neg-subs', '* * * * *', 'select public.cfx_mp_neg_subs_revisar()');
exception when others then
  raise notice 'Revisión de pagos automáticos no programada (%).', sqlerrm;
end $$;

-- ---------- G112 c1 · 🔒 Llaves de pago y secretos a Supabase Vault (se puede volver a correr) ----------
-- G112 c2 · 🔄 Fecha de cada llave (llave_desde / 'desde'): las pantallas avisan a los 12 meses "Cámbiala".
-- Al guardar una llave (CM → Pagos, el dueño en su app, Turnstile, GitHub, Cloudflare) un trigger la pasa a Vault y en la tabla queda
-- solo 'vault:<nombre>'. Al desconectar se borra también de Vault. Sin Vault: queda como antes (la base vieja no se rompe).
create or replace function public._cfx_vault_cfg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare k text; nueva boolean := false;
begin
  if tg_op = 'DELETE' then perform public.cfx_secreto_quitar('cfx_cfg_' || old.clave || '_'); return old; end if;
  if new.clave not in ('mp', 'flow') then return new; end if;
  foreach k in array array['token', 'apikey', 'secret'] loop
    if coalesce(new.valor ->> k, '') <> '' and new.valor ->> k not like 'vault:%' then
      -- G112 c2: ¿es una llave nueva? (no la misma que ya estaba) → se anota la fecha para avisar a los 12 meses.
      nueva := nueva or tg_op = 'INSERT' or new.valor ->> k is distinct from public.cfx_secreto(old.valor ->> k);
      new.valor := jsonb_set(new.valor, array[k], to_jsonb(public.cfx_secreto_poner('cfx_cfg_' || new.clave || '_' || k, new.valor ->> k)));
    end if;
  end loop;
  if nueva or (not new.valor ? 'desde' and coalesce(new.valor ->> 'token', new.valor ->> 'apikey', '') <> '') then
    new.valor := new.valor || jsonb_build_object('desde', now());
  end if;
  return new;
end $$;
create or replace function public._cfx_vault_mp_neg() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then perform public.cfx_secreto_quitar('cfx_mpneg_' || old.negocio); return old; end if;
  if tg_op = 'INSERT' or (new.token not like 'vault:%' and new.token is distinct from public.cfx_secreto(old.token)) then new.llave_desde := now(); end if;
  new.token := public.cfx_secreto_poner('cfx_mpneg_' || new.negocio, new.token);
  return new;
end $$;
create or replace function public._cfx_vault_flow_neg() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then perform public.cfx_secreto_quitar('cfx_flowneg_' || old.negocio || '_'); return old; end if;
  if tg_op = 'INSERT' or (new.apikey not like 'vault:%' and new.apikey is distinct from public.cfx_secreto(old.apikey))
     or (new.secret not like 'vault:%' and new.secret is distinct from public.cfx_secreto(old.secret)) then new.llave_desde := now(); end if;
  new.apikey := public.cfx_secreto_poner('cfx_flowneg_' || new.negocio || '_apikey', new.apikey);
  new.secret := public.cfx_secreto_poner('cfx_flowneg_' || new.negocio || '_secret', new.secret);
  return new;
end $$;
create or replace function public._cfx_vault_secretos() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then perform public.cfx_secreto_quitar('cfx_sec_' || old.clave || '_'); return old; end if;
  new.valor := public.cfx_secreto_poner('cfx_sec_' || new.clave || '_', new.valor);
  return new;
end $$;
revoke all on function public._cfx_vault_cfg(), public._cfx_vault_mp_neg(), public._cfx_vault_flow_neg(), public._cfx_vault_secretos() from public, anon, authenticated;
drop trigger if exists cfx_vault on public.cfx_config;
create trigger cfx_vault before insert or update on public.cfx_config for each row execute function public._cfx_vault_cfg();
drop trigger if exists cfx_vault_borrar on public.cfx_config;
create trigger cfx_vault_borrar after delete on public.cfx_config for each row when (old.clave in ('mp', 'flow')) execute function public._cfx_vault_cfg();
drop trigger if exists cfx_vault on public.cfx_mp_negocio;
create trigger cfx_vault before insert or update on public.cfx_mp_negocio for each row execute function public._cfx_vault_mp_neg();
drop trigger if exists cfx_vault_borrar on public.cfx_mp_negocio;
create trigger cfx_vault_borrar after delete on public.cfx_mp_negocio for each row execute function public._cfx_vault_mp_neg();
drop trigger if exists cfx_vault on public.cfx_flow_negocio;
create trigger cfx_vault before insert or update on public.cfx_flow_negocio for each row execute function public._cfx_vault_flow_neg();
drop trigger if exists cfx_vault_borrar on public.cfx_flow_negocio;
create trigger cfx_vault_borrar after delete on public.cfx_flow_negocio for each row execute function public._cfx_vault_flow_neg();
drop trigger if exists cfx_vault on public.cfx_secretos;
create trigger cfx_vault before insert or update on public.cfx_secretos for each row execute function public._cfx_vault_secretos();
drop trigger if exists cfx_vault_borrar on public.cfx_secretos;
create trigger cfx_vault_borrar after delete on public.cfx_secretos for each row execute function public._cfx_vault_secretos();
-- Las llaves que ya estaban (en texto) pasan a Vault al correr este archivo (el trigger hace el trabajo; si no hay Vault, no cambia nada).
do $$
begin
  if public.cfx_vault_hay() then
    update public.cfx_config set valor = valor where clave in ('mp', 'flow') and valor::text !~ '"(token|apikey|secret)": "vault:';
    update public.cfx_mp_negocio set token = token where token not like 'vault:%';
    update public.cfx_flow_negocio set apikey = apikey where apikey not like 'vault:%' or secret not like 'vault:%';
    update public.cfx_secretos set valor = valor where valor not like 'vault:%';
  end if;
end $$;
-- La función de servidor (Cloudflare) abre su token con esto: solo la llave de servicio puede llamarla.
create or replace function public.cfx_secreto_srv(p_clave text) returns text
language sql stable security definer set search_path = '' as $$
  select public.cfx_secreto(valor) from public.cfx_secretos where clave = p_clave $$;
revoke all on function public.cfx_secreto_srv(text) from public, anon, authenticated;
do $$ begin grant execute on function public.cfx_secreto_srv(text) to service_role; exception when others then null; end $$;
-- ---------- G112 d · 🎬 Estudio de contenido (módulo 'estudio' de las 5 apps con negocios) ----------
-- Mismo motor que el 🎬 Estudio del Centro de Mando (est-motor.js, SIN API de IA): el negocio arma su base de temas, genera ideas
-- (gancho, guión, copy, hashtags, CTA, hora) y anota sus métricas para que el motor aprenda. Datos PRIVADOS de cada negocio:
-- la tabla no tiene políticas (nadie la lee directo); solo el dueño, por estas funciones. Leer y borrar: siempre (🛡️ sus datos
-- nunca se ocultan). Crear o cambiar: con el módulo (o Premium si la venta de módulos está apagada), igual que 📣 promos.
create table if not exists public.cfx_estudio (
  id      uuid primary key default gen_random_uuid(),
  negocio uuid not null,
  tipo    text not null check (tipo in ('conf', 'base', 'idea')),
  titulo  text not null default '' check (length(titulo) <= 300),
  fecha   date,
  estado  text not null default 'pendiente' check (estado in ('pendiente', 'grabada', 'publicada', 'abierto')),
  datos   jsonb not null default '{}' check (jsonb_typeof(datos) = 'object' and pg_column_size(datos) <= 6000),
  creado  timestamptz not null default now()
);
create index if not exists cfx_estudio_negocio_idx on public.cfx_estudio (negocio, tipo);
alter table public.cfx_estudio enable row level security;
revoke all on public.cfx_estudio from anon, authenticated;

-- El negocio de quien llama, solo si es el dueño (null si no).
create or replace function public.cfx_estudio_negocio() returns uuid
language sql stable security definer set search_path = '' as $$
  select n from (select public.cfx_negocio_cuenta(auth.uid()) n) x where n is not null and public.cfx_negocio_dueno(n) = auth.uid()
$$;
create or replace function public.cfx_estudio_puede(n uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select n is not null and case when public.cfx_venta_on() and 'estudio' = any (public.cfx_modulos_de_app()) then public.cfx_modulo_de('estudio', n)
    else public.cfx_negocio_premium(n) end
$$;
create or replace function public.cfx_estudio_fila(e public.cfx_estudio) returns jsonb
language sql immutable as $$
  select jsonb_build_object('id', e.id, 'tipo', e.tipo, 'titulo', e.titulo, 'fecha', e.fecha, 'estado', e.estado, 'datos', e.datos, 'created_at', e.creado)
$$;
create or replace function public.cfx_estudio_mio() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_estudio_negocio();
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  return jsonb_build_object('puede', public.cfx_estudio_puede(n),
    'lista', coalesce((select jsonb_agg(public.cfx_estudio_fila(e) order by e.creado) from public.cfx_estudio e where e.negocio = n), '[]'));
end $$;
-- Guarda una fila o una lista (máx. 500 por vez). Con id = cambia esa fila (solo la del mismo negocio); sin id = nueva.
-- Topes por negocio: 3000 filas de base, 3000 ideas, 1 configuración. Devuelve las filas guardadas.
create or replace function public.cfx_estudio_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_estudio_negocio(); x jsonb; r public.cfx_estudio; out jsonb := '[]'; i uuid; t text; es text; f date; d jsonb;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  if not public.cfx_estudio_puede(n) then raise exception '🎬 Estudio de contenido es un módulo 🧩: pruébalo gratis o actívalo en Mi plan y módulos'; end if;
  if jsonb_typeof(p) = 'object' then p := jsonb_build_array(p); end if;
  if jsonb_typeof(p) is distinct from 'array' or jsonb_array_length(p) = 0 then raise exception 'Nada que guardar'; end if;
  if jsonb_array_length(p) > 500 then raise exception 'Máximo 500 filas por vez'; end if;
  for x in select * from jsonb_array_elements(p) loop
    i := nullif(x ->> 'id', '')::uuid;
    d := coalesce(x -> 'datos', '{}'); if jsonb_typeof(d) <> 'object' then d := '{}'; end if;
    if pg_column_size(d) > 6000 then raise exception 'Idea muy larga'; end if;
    f := case when coalesce(x ->> 'fecha', '') ~ '^\d{4}-\d{2}-\d{2}' then left(x ->> 'fecha', 10)::date end;
    if i is not null then
      update public.cfx_estudio set titulo = left(trim(coalesce(x ->> 'titulo', titulo)), 300),
        fecha = case when x ? 'fecha' then f else fecha end,
        estado = case when x ->> 'estado' in ('pendiente', 'grabada', 'publicada', 'abierto') then x ->> 'estado' else estado end,
        datos = case when x ? 'datos' then d else datos end
      where id = i and negocio = n returning * into r;
      if r.id is null then raise exception 'No encontrada'; end if;
    else
      t := x ->> 'tipo';
      if t is null or t not in ('conf', 'base', 'idea') then raise exception 'Tipo inválido'; end if;
      if t = 'conf' and exists (select 1 from public.cfx_estudio where negocio = n and tipo = 'conf') then
        update public.cfx_estudio set datos = d where negocio = n and tipo = 'conf' returning * into r;
      else
        if (select count(*) from public.cfx_estudio where negocio = n and tipo = t) >= 3000 then
          raise exception 'Llegaste al máximo de 3000 %: borra algunas', case when t = 'base' then 'filas de base' else 'ideas' end; end if;
        es := case when x ->> 'estado' in ('pendiente', 'grabada', 'publicada', 'abierto') then x ->> 'estado' when t = 'idea' then 'pendiente' else 'abierto' end;
        insert into public.cfx_estudio (negocio, tipo, titulo, fecha, estado, datos)
        values (n, t, left(trim(coalesce(x ->> 'titulo', '')), 300), f, es, d) returning * into r;
      end if;
    end if;
    out := out || jsonb_build_array(public.cfx_estudio_fila(r)); r := null;
  end loop;
  return out;
end $$;
-- Borrar es siempre posible (son sus datos), con o sin el módulo.
create or replace function public.cfx_estudio_borrar(p_ids uuid[]) returns int
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_estudio_negocio(); k int;
begin
  if n is null then raise exception 'Solo el dueño del negocio'; end if;
  delete from public.cfx_estudio where negocio = n and id = any (coalesce(p_ids, '{}'));
  get diagnostics k = row_count;
  return k;
end $$;
revoke all on function public.cfx_estudio_negocio(), public.cfx_estudio_puede(uuid), public.cfx_estudio_fila(public.cfx_estudio) from public, anon, authenticated;
revoke all on function public.cfx_estudio_mio(), public.cfx_estudio_guardar(jsonb), public.cfx_estudio_borrar(uuid[]) from public, anon;
grant execute on function public.cfx_estudio_mio(), public.cfx_estudio_guardar(jsonb), public.cfx_estudio_borrar(uuid[]) to authenticated;
-- ===================== G122 🖼️ Fotos a Storage (núcleo) =====================
-- Bucket público 'vitrina': cada uno sube SOLO a su carpeta (<su id>/<uuid>.webp), hasta 700 KB, solo imágenes. Nadie lista lo ajeno.
-- Las apps aceptan en sus fotos de vitrina el texto base64 de siempre O una URL de este bucket (cfx_foto_ok). Lo viejo sigue igual.
-- G131 b 🧹 Carpeta de una CUENTA BORRADA: solo el admin (Centro de Mando) la ve y la borra por la API de Storage.
-- Nunca lanza error (va dentro de las reglas de Storage): ante la duda, false.
create or replace function public.cfx_foto_sin_cuenta(p_name text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare c text := split_part(coalesce(p_name, ''), '/', 1);
begin
  if c !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' or (select auth.uid()) is null then return false; end if;
  if exists (select 1 from auth.users where id = c::uuid) then return false; end if;
  perform public.cfx_es_admin();
  return true;
exception when others then return false;
end $$;
revoke all on function public.cfx_foto_sin_cuenta(text) from public, anon;
grant execute on function public.cfx_foto_sin_cuenta(text) to authenticated;
do $$ begin
  if to_regclass('storage.buckets') is not null then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('vitrina', 'vitrina', true, 716800, array['image/webp', 'image/jpeg', 'image/png'])
    on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
    drop policy if exists cfx_vitrina_subir on storage.objects;
    drop policy if exists cfx_vitrina_ver on storage.objects;
    drop policy if exists cfx_vitrina_borrar on storage.objects;
    create policy cfx_vitrina_subir on storage.objects for insert to authenticated
      with check (bucket_id = 'vitrina' and (storage.foldername(name))[1] = (select auth.uid())::text);
    create policy cfx_vitrina_ver on storage.objects for select to authenticated
      using ((bucket_id = 'vitrina' and (storage.foldername(name))[1] = (select auth.uid())::text) or (bucket_id = 'vitrina' and public.cfx_foto_sin_cuenta(name)));
    create policy cfx_vitrina_borrar on storage.objects for delete to authenticated
      using ((bucket_id = 'vitrina' and (storage.foldername(name))[1] = (select auth.uid())::text) or (bucket_id = 'vitrina' and public.cfx_foto_sin_cuenta(name)));
  end if;
end $$;

-- ¿Es una foto de la nube (bucket vitrina de Supabase)? Con p_uid: además, ¿la subió esa persona?
create or replace function public.cfx_foto_nube(t text, p_uid uuid default null) returns boolean
language sql immutable set search_path = '' as $$
  select coalesce(t, '') ~ '^https://[a-z0-9-]+\.supabase\.co/storage/v1/object/public/vitrina/[0-9a-f-]{36}/[0-9a-f-]{36}\.(webp|jpg|png)$'
    and (p_uid is null or split_part(split_part(t, '/vitrina/', 2), '/', 1) = p_uid::text)
$$;
-- Foto de vitrina válida: vacía, base64 liviano (≤ maxlen) o de la nube.
create or replace function public.cfx_foto_ok(t text, maxlen int) returns boolean
language sql immutable set search_path = '' as $$
  select coalesce(t, '') = '' or (t ~ '^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$' and length(t) <= maxlen) or public.cfx_foto_nube(t)
$$;
grant execute on function public.cfx_foto_nube(text, uuid), public.cfx_foto_ok(text, int) to authenticated, anon;

-- G122 b 🧹 Fotos huérfanas: de una lista de MIS archivos (<uuid>.webp de mi carpeta), ¿cuáles NO aparecen en ninguna tabla?
-- Busca en TODAS las columnas de texto/json/arreglo de la app (también respaldos), así nunca se borra una foto en uso.
-- Ante cualquier duda (nombre raro, error al leer una tabla) devuelve vacío: no se borra nada.
-- Interno: de los archivos p_nombres de la carpeta u, ¿cuáles aparecen en alguna tabla? null = no se pudo leer todo (no borrar nada).
create or replace function public.cfx_fotos_en_uso(u uuid, p_nombres text[]) returns text[]
language plpgsql stable security definer set search_path = '' as $$
declare pat text; r record; txt text; n text; usados text[] := '{}';
begin
  pat := '%/vitrina/' || u::text || '/%';
  for r in select c.table_schema s, c.table_name t, c.column_name col
      from information_schema.columns c join information_schema.tables tb on tb.table_schema = c.table_schema and tb.table_name = c.table_name
      where tb.table_type = 'BASE TABLE' and c.data_type in ('text', 'character varying', 'jsonb', 'json', 'ARRAY')
        and c.table_schema not in ('storage', 'auth', 'information_schema', 'vault', 'pgsodium', 'pgsodium_masks', 'realtime', '_realtime',
          'supabase_functions', 'supabase_migrations', 'extensions', 'graphql', 'graphql_public', 'net', 'cron', 'pgbouncer', '_analytics')
        and c.table_schema !~ '^pg_' loop
    begin
      execute format('select string_agg(%I::text, '' '') from %I.%I where %I::text like $1', r.col, r.s, r.t, r.col) into txt using pat;
    exception when others then return null;
    end;
    if txt is not null then
      foreach n in array p_nombres loop
        if position(u::text || '/' || n in txt) > 0 then usados := usados || n; end if;
      end loop;
    end if;
  end loop;
  return usados;
end $$;
revoke all on function public.cfx_fotos_en_uso(uuid, text[]) from public, anon, authenticated;

create or replace function public.cfx_fotos_libres(p_nombres text[]) returns text[]
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); n text; usados text[]; libres text[] := '{}';
begin
  if u is null or coalesce(array_length(p_nombres, 1), 0) = 0 or array_length(p_nombres, 1) > 1000 then return '{}'; end if;
  foreach n in array p_nombres loop
    if n is null or n !~ '^[0-9a-f-]{36}\.(webp|jpg|png)$' then return '{}'; end if;
  end loop;
  usados := public.cfx_fotos_en_uso(u, p_nombres);
  if usados is null then return '{}'; end if;
  foreach n in array p_nombres loop
    if not (n = any(usados)) then libres := libres || n; end if;
  end loop;
  return libres;
end $$;
revoke all on function public.cfx_fotos_libres(text[]) from public, anon;
grant execute on function public.cfx_fotos_libres(text[]) to authenticated;

-- G131 b 🧹 Fotos de CUENTAS BORRADAS (solo admin): archivos 'carpeta/archivo' que ya no usa ninguna tabla → el CM los borra por Storage.
-- Las que algo aún usa (respaldos, otra fila) se quedan. Hasta 1000 por vez.
create or replace function public.cfx_fotos_sin_cuenta() returns text[]
language plpgsql security definer set search_path = '' as $$
declare r record; usados text[]; n text; sale text[] := '{}';
begin
  perform public.cfx_es_admin();
  if to_regclass('storage.objects') is null then return '{}'; end if;
  for r in execute $q$select split_part(name, '/', 1) c, array_agg(split_part(name, '/', 2) order by name) a from storage.objects
      where bucket_id = 'vitrina' and split_part(name, '/', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        and split_part(name, '/', 2) ~ '^[0-9a-f-]{36}\.(webp|jpg|png)$'
        and not exists (select 1 from auth.users x where x.id::text = split_part(name, '/', 1))
      group by 1 order by 1$q$ loop
    usados := public.cfx_fotos_en_uso(r.c::uuid, r.a);
    if usados is null then return '{}'; end if;
    foreach n in array r.a loop
      if not (n = any(usados)) then sale := sale || (r.c || '/' || n); end if;
      if array_length(sale, 1) >= 1000 then return sale; end if;
    end loop;
  end loop;
  return sale;
end $$;
revoke all on function public.cfx_fotos_sin_cuenta() from public, anon;
grant execute on function public.cfx_fotos_sin_cuenta() to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · G140 🎨 Personalizar (igual en las 7 apps; lo reparte nucleo/sincronizar.py).
--   Lo que cada persona elige en Mi perfil → 🎨 Personalizar (colores a su gusto, letra y barra de abajo) queda en su cuenta:
--   en otro celular se ve igual. El color y el modo de la app los guarda cada app como antes.
--   cfx_personal()                → lo guardado de la cuenta ({} si nada).
--   cfx_personal_guardar(datos)   → guarda solo lo permitido (col, letra, barra, v) y con tamaño acotado.
-- ---------------------------------------------------------------------
create table if not exists public.cfx_personal (
  cuenta   uuid primary key references auth.users (id) on delete cascade,
  datos    jsonb not null default '{}'::jsonb,
  cambiado timestamptz not null default now()
);
alter table public.cfx_personal enable row level security;
revoke all on public.cfx_personal from anon, authenticated;

create or replace function public.cfx_personal() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select datos from public.cfx_personal where cuenta = auth.uid()), '{}'::jsonb)
$$;

create or replace function public.cfx_personal_guardar(p_datos jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare u uuid := auth.uid(); d jsonb;
begin
  if u is null then raise exception 'Inicia sesión para guardar.'; end if;
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then raise exception 'Datos no válidos.'; end if;
  if octet_length(p_datos::text) > 6000 then raise exception 'Demasiados datos.'; end if;
  d := jsonb_strip_nulls(jsonb_build_object(
    'v', case when jsonb_typeof(p_datos -> 'v') = 'number' then p_datos -> 'v' end,
    'col', case when jsonb_typeof(p_datos -> 'col') = 'object' then p_datos -> 'col' end,
    'letra', case when jsonb_typeof(p_datos -> 'letra') = 'object' then p_datos -> 'letra' end,
    'barra', case when jsonb_typeof(p_datos -> 'barra') = 'object' then p_datos -> 'barra' end));
  insert into public.cfx_personal (cuenta, datos, cambiado) values (u, d, now())
  on conflict (cuenta) do update set datos = excluded.datos, cambiado = now();
end $$;

revoke all on function public.cfx_personal(), public.cfx_personal_guardar(jsonb) from public, anon;
grant execute on function public.cfx_personal(), public.cfx_personal_guardar(jsonb) to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · G141 a 🔗 Mis redes (igual en las 7 apps; lo reparte nucleo/sincronizar.py).
--   El dueño pega el link de su perfil (Instagram, TikTok, Facebook, YouTube, X, Threads, LinkedIn, WhatsApp, Pinterest,
--   Spotify o su web) y su página pública muestra botones con ícono. Gratis (FREE opera completo).
--   cfx_redes_mias()            → { lista: [{red, url}] } del negocio de quien llama (dueño o equipo; solo lectura para el equipo).
--   cfx_redes_guardar(p_lista)  → solo el DUEÑO; valida en el servidor red, https y dominio de cada red (máx. 12).
--   cfx_redes_publicas(p_llave) → lista pública (anon). La app traduce su llave pública (slug, código…) con el gancho
--                                 cfx_redes_llave_app(text) → uuid del negocio; sin gancho → [] (nunca error).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_redes (
  negocio  uuid primary key,
  lista    jsonb not null default '[]'::jsonb check (jsonb_typeof(lista) = 'array' and pg_column_size(lista) <= 4000),
  cambiado timestamptz not null default now()
);
alter table public.cfx_redes enable row level security;
revoke all on public.cfx_redes from anon, authenticated;
-- G144 d: sin_wa = el dueño QUITÓ a propósito el WhatsApp del registro (no se vuelve a poner solo).
alter table public.cfx_redes add column if not exists sin_wa boolean not null default false;

-- Dominio permitido por red ('web' = cualquier https).
create or replace function public.cfx_red_ok(p_red text, p_url text) returns boolean
language sql immutable set search_path = '' as $$
  select coalesce(p_url, '') ~ '^https://[^\s<>"''`\\]{3,200}$' and case p_red
    when 'instagram' then p_url ~* '^https://([a-z0-9-]+\.)?instagram\.com/'
    when 'facebook' then p_url ~* '^https://([a-z0-9-]+\.)?(facebook\.com|fb\.com|fb\.me)/'
    when 'tiktok' then p_url ~* '^https://([a-z0-9-]+\.)?tiktok\.com/'
    when 'youtube' then p_url ~* '^https://([a-z0-9-]+\.)?(youtube\.com|youtu\.be)/'
    when 'x' then p_url ~* '^https://([a-z0-9-]+\.)?(x\.com|twitter\.com)/'
    when 'threads' then p_url ~* '^https://([a-z0-9-]+\.)?threads\.(net|com)/'
    when 'linkedin' then p_url ~* '^https://([a-z0-9-]+\.)?linkedin\.com/'
    when 'whatsapp' then p_url ~* '^https://(wa\.me|([a-z0-9-]+\.)?whatsapp\.com)/'
    when 'pinterest' then p_url ~* '^https://([a-z0-9-]+\.)?(pinterest\.[a-z.]{2,6}|pin\.it)/'
    when 'spotify' then p_url ~* '^https://open\.spotify\.com/'
    when 'web' then true
    else false end
$$;

-- G144 d 💬 El WhatsApp del registro pasa solo a las redes: gancho por app cfx_whatsapp_app(negocio) → número (sin gancho → nada;
--   Estaciona no lo tiene: son personas, su número no se publica). Nunca lanza error.
create or replace function public.cfx_redes_wa(p_negocio uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t text;
begin
  if p_negocio is null or to_regprocedure('public.cfx_whatsapp_app(uuid)') is null then return null; end if;
  execute 'select public.cfx_whatsapp_app($1)' into t using p_negocio;
  t := regexp_replace(coalesce(t, ''), '\D', '', 'g');
  if t ~ '^9\d{8}$' then t := '56' || t; end if;
  if t !~ '^\d{10,15}$' then return null; end if;
  return jsonb_build_object('red', 'whatsapp', 'url', 'https://wa.me/' || t, 'auto', true);  -- auto: no lo guardó el dueño (la app suma sus redes antiguas)
exception when others then return null;
end $$;
-- Lista guardada + el WhatsApp del registro si no hay uno (y el dueño no lo quitó).
create or replace function public.cfx_redes_con_wa(p_negocio uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare l jsonb; sw boolean; w jsonb;
begin
  select r.lista, r.sin_wa into l, sw from public.cfx_redes r where r.negocio = p_negocio;
  l := coalesce(l, '[]'::jsonb);
  if coalesce(sw, false) or exists (select 1 from jsonb_array_elements(l) e where e ->> 'red' = 'whatsapp') or jsonb_array_length(l) >= 12 then return l; end if;
  w := public.cfx_redes_wa(p_negocio);
  return case when w is null then l else jsonb_build_array(w) || l end;
exception when others then return coalesce(l, '[]'::jsonb);
end $$;

create or replace function public.cfx_redes_mias() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid());
begin
  if n is null then return jsonb_build_object('lista', '[]'::jsonb, 'dueno', false); end if;
  return jsonb_build_object('lista', public.cfx_redes_con_wa(n), 'dueno', public.cfx_negocio_dueno(n) = auth.uid());
end $$;

-- G142 c: validar una lista (la usan las redes del negocio y las de cada persona). Lanza error con el link malo.
create or replace function public.cfx_redes_limpiar(p_lista jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare x jsonb; r text; u text; out jsonb := '[]'::jsonb;
begin
  if p_lista is null or jsonb_typeof(p_lista) <> 'array' then raise exception 'Lista no válida.'; end if;
  if jsonb_array_length(p_lista) > 12 then raise exception 'Máximo 12 redes.'; end if;
  for x in select * from jsonb_array_elements(p_lista) loop
    r := lower(coalesce(x ->> 'red', '')); u := trim(coalesce(x ->> 'url', ''));
    if not public.cfx_red_ok(r, u) then raise exception 'Link no válido para %: %', r, left(u, 80); end if;
    -- G144 d: un solo WhatsApp por lista.
    if r = 'whatsapp' and exists (select 1 from jsonb_array_elements(out) y where y ->> 'red' = 'whatsapp' and y ->> 'url' <> u) then
      raise exception 'Ya tienes un WhatsApp en tus redes: deja uno solo.';
    end if;
    if not exists (select 1 from jsonb_array_elements(out) y where y ->> 'url' = u) then
      out := out || jsonb_build_array(jsonb_build_object('red', r, 'url', u));
    end if;
  end loop;
  return out;
end $$;

create or replace function public.cfx_redes_guardar(p_lista jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); out jsonb;
begin
  if auth.uid() is null then raise exception 'Inicia sesión para guardar.'; end if;
  if n is null or public.cfx_negocio_dueno(n) is distinct from auth.uid() then raise exception 'Solo el dueño del negocio cambia sus redes.'; end if;
  out := public.cfx_redes_limpiar(p_lista);
  -- G144 d: si guarda sin WhatsApp habiendo uno en el registro, es porque lo quitó → no se vuelve a poner solo.
  insert into public.cfx_redes (negocio, lista, cambiado, sin_wa) values (n, out, now(),
    not exists (select 1 from jsonb_array_elements(out) y where y ->> 'red' = 'whatsapp') and public.cfx_redes_wa(n) is not null)
  on conflict (negocio) do update set lista = excluded.lista, cambiado = now(), sin_wa = excluded.sin_wa;
  return jsonb_build_object('ok', true, 'lista', out);
end $$;

-- G142 c 📱 Redes POR PERSONA (barbero, mecánico… como Booksy): cada cuenta del equipo de un negocio tiene las suyas.
--   cfx_redes_persona_mias() / cfx_redes_persona_guardar(lista) → las propias (solo quien es parte de un negocio).
--   cfx_redes_equipo(llave) → { "<id de la persona>": [redes] } del equipo de ese negocio (pública, nunca error).
create table if not exists public.cfx_redes_persona (
  cuenta   uuid primary key references auth.users (id) on delete cascade,
  lista    jsonb not null default '[]'::jsonb,
  cambiado timestamptz not null default now()
);
alter table public.cfx_redes_persona enable row level security;
revoke all on public.cfx_redes_persona from anon, authenticated;

create or replace function public.cfx_redes_persona_mias() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('lista', coalesce((select r.lista from public.cfx_redes_persona r where r.cuenta = auth.uid()), '[]'::jsonb), 'dueno', true,
    'equipo', public.cfx_negocio_cuenta(auth.uid()) is not null)
$$;

create or replace function public.cfx_redes_persona_guardar(p_lista jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare out jsonb;
begin
  if auth.uid() is null then raise exception 'Inicia sesión para guardar.'; end if;
  if public.cfx_negocio_cuenta(auth.uid()) is null then raise exception 'Tus redes personales son para quienes atienden en un negocio.'; end if;
  out := public.cfx_redes_limpiar(p_lista);
  insert into public.cfx_redes_persona (cuenta, lista, cambiado) values (auth.uid(), out, now())
  on conflict (cuenta) do update set lista = excluded.lista, cambiado = now();
  return jsonb_build_object('ok', true, 'lista', out);
end $$;

create or replace function public.cfx_redes_equipo(p_llave text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid;
begin
  if coalesce(p_llave, '') = '' or length(p_llave) > 120 or to_regprocedure('public.cfx_redes_llave_app(text)') is null then return '{}'::jsonb; end if;
  begin execute 'select public.cfx_redes_llave_app($1)' into n using p_llave; exception when others then return '{}'::jsonb; end;
  if n is null then return '{}'::jsonb; end if;
  return coalesce((select jsonb_object_agg(r.cuenta::text, r.lista) from public.cfx_redes_persona r
    where jsonb_array_length(r.lista) > 0 and public.cfx_negocio_cuenta(r.cuenta) = n), '{}'::jsonb);
exception when others then return '{}'::jsonb;
end $$;

-- Pública: nunca lanza error (llave rara, sin gancho o sin redes → []).
create or replace function public.cfx_redes_publicas(p_llave text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid;
begin
  if coalesce(p_llave, '') = '' or length(p_llave) > 120 or to_regprocedure('public.cfx_redes_llave_app(text)') is null then return '[]'::jsonb; end if;
  begin execute 'select public.cfx_redes_llave_app($1)' into n using p_llave; exception when others then return '[]'::jsonb; end;
  if n is null then return '[]'::jsonb; end if;
  return public.cfx_redes_con_wa(n);
end $$;

revoke all on function public.cfx_red_ok(text, text), public.cfx_redes_mias(), public.cfx_redes_guardar(jsonb), public.cfx_redes_publicas(text) from public, anon, authenticated;
revoke all on function public.cfx_redes_wa(uuid), public.cfx_redes_con_wa(uuid) from public, anon, authenticated;
revoke all on function public.cfx_redes_limpiar(jsonb), public.cfx_redes_persona_mias(), public.cfx_redes_persona_guardar(jsonb), public.cfx_redes_equipo(text) from public, anon, authenticated;
grant execute on function public.cfx_redes_persona_mias(), public.cfx_redes_persona_guardar(jsonb) to authenticated;
grant execute on function public.cfx_redes_equipo(text) to anon, authenticated;
grant execute on function public.cfx_redes_mias(), public.cfx_redes_guardar(jsonb) to authenticated;
grant execute on function public.cfx_redes_publicas(text) to anon, authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · G142 b 📚 Catálogo de texto: lo que cada negocio escribe y no estaba en la lista de fábrica (nucleo/catalogo.js)
--   queda en SU lista (marcas, modelos, colores…) y le aparece al autocompletar. Igual en las 7 (lo reparte nucleo/sincronizar.py).
--   cfx_catalogo_mio(lista)          → ['Bici Pepe 3000', …] (las más usadas primero; máx. 300).
--   cfx_catalogo_sumar(lista, valor) → suma o cuenta 1 uso más (máx. 500 por lista y negocio; nunca molesta: sin negocio no hace nada).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_catalogo_propio (
  negocio uuid not null,
  lista   text not null check (lista ~ '^[a-z_]{2,20}$'),
  valor   text not null check (length(valor) between 2 and 60),
  usos    int not null default 1,
  creado  timestamptz not null default now()
);
create unique index if not exists cfx_catalogo_propio_uq on public.cfx_catalogo_propio (negocio, lista, lower(valor));
alter table public.cfx_catalogo_propio enable row level security;
revoke all on public.cfx_catalogo_propio from anon, authenticated;

create or replace function public.cfx_catalogo_mio(p_lista text) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_agg(valor order by usos desc, creado desc) from (
    select valor, usos, creado from public.cfx_catalogo_propio
    where negocio = public.cfx_negocio_cuenta(auth.uid()) and lista = p_lista order by usos desc, creado desc limit 300) x), '[]'::jsonb)
$$;

create or replace function public.cfx_catalogo_sumar(p_lista text, p_valor text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare n uuid := public.cfx_negocio_cuenta(auth.uid()); v text := regexp_replace(trim(coalesce(p_valor, '')), '[[:cntrl:]]|\s+', ' ', 'g');
begin
  if n is null or coalesce(p_lista, '') !~ '^[a-z_]{2,20}$' or length(v) not between 2 and 60 then return; end if;
  update public.cfx_catalogo_propio set usos = usos + 1 where negocio = n and lista = p_lista and lower(valor) = lower(v);
  if found or (select count(*) from public.cfx_catalogo_propio where negocio = n and lista = p_lista) >= 500 then return; end if;
  insert into public.cfx_catalogo_propio (negocio, lista, valor) values (n, p_lista, v) on conflict do nothing;
end $$;

revoke all on function public.cfx_catalogo_mio(text), public.cfx_catalogo_sumar(text, text) from public, anon;
grant execute on function public.cfx_catalogo_mio(text), public.cfx_catalogo_sumar(text, text) to authenticated;
-- ---------------------------------------------------------------------
-- CodeFix · G142 b 👤 Clientes sin cuenta que después se registran: el negocio crea al cliente con su CORREO (y sus bicis, órdenes…);
--   cuando esa persona CONFIRMA ese correo, cada app le asocia lo suyo con el gancho cfx_reclamar_app(cuenta, correo).
--   🛡️ Nunca sin correo verificado: el disparador solo corre cuando auth.users.email_confirmed_at pasa a tener fecha.
--   Si el gancho falla, el registro sigue igual (nunca bloquea la cuenta).
--   cfx_correo_verificado(correo) → id de la cuenta con ese correo YA confirmado (o null); para asociar al tiro al crear.
-- ---------------------------------------------------------------------
create or replace function public.cfx_correo_verificado(p_correo text) returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select u.id from auth.users u where lower(u.email) = lower(trim(coalesce(p_correo, ''))) and length(trim(coalesce(p_correo, ''))) > 3
    and u.email_confirmed_at is not null limit 1
$$;
revoke all on function public.cfx_correo_verificado(text) from public, anon, authenticated;

create or replace function public.cfx_reclamar_correo() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.email_confirmed_at is not null and new.email is not null and (tg_op = 'INSERT' or old.email_confirmed_at is null or lower(old.email) is distinct from lower(new.email))
     and to_regprocedure('public.cfx_reclamar_app(uuid, text)') is not null then
    begin
      execute 'select public.cfx_reclamar_app($1, $2)' using new.id, lower(new.email);
    exception when others then null;  -- nunca bloquear el registro
    end;
  end if;
  return new;
end $$;
revoke all on function public.cfx_reclamar_correo() from public, anon, authenticated;
drop trigger if exists zz_cfx_reclamar on auth.users;
create trigger zz_cfx_reclamar after insert or update of email_confirmed_at, email on auth.users
  for each row execute function public.cfx_reclamar_correo();

-- ═══ G160 🧩 TIPO DE VENTA (núcleo) ═══
-- 📦 producto (stock + retiro/despacho) · 🛠️ servicio (local/domicilio/en línea) · 🔑 digital (llega al validar el pago).
-- Tipo automático si el dueño no lo eligió: con stock (aunque sea 0) → 📦 (nunca se pierde un stock) · nombre/categoría → 🛠️ o 🔑 · resto → 📦.
-- NO depende solo de la categoría: el nombre también cuenta y el dueño siempre puede cambiarlo (tipo_manual).
create or replace function public.cfx_tipo_adivinar(p_nombre text, p_categoria text default '', p_stock numeric default null) returns text
language sql immutable set search_path = '' as $$
  select case
    when p_stock is not null then 'producto'
    when lower(coalesce(p_nombre, '') || ' ' || coalesce(p_categoria, '')) ~ '(licencia|\mkey\M|c[oó]digo de acceso|acceso digital|activaci[oó]n|suscripci|curso online|curso en l[ií]nea|e-?book|descargable|gift ?card digital)' then 'digital'
    when lower(coalesce(p_nombre, '') || ' ' || coalesce(p_categoria, '')) ~ '(servic|manten|diagn|asesor|clase|corte|reparac|instalaci|consult|visita|revisi[oó]n|limpieza|lavado|afinad|ajuste|taller de|sesi[oó]n|tratamiento|masaje|barba|peinado|tintura)' then 'servicio'
    else 'producto' end
$$;
grant execute on function public.cfx_tipo_adivinar(text, text, numeric) to anon, authenticated;

-- 🔑 CLAVES DE UN SOLO USO: cada acceso digital entregado lleva una clave que se amarra a UNA cuenta al canjearla.
--   ref = identificador secreto del comprador sin cuenta (token del pedido) · pedido = referencia visible para el dueño.
create table if not exists public.cfx_claves (
  id           uuid primary key default gen_random_uuid(),
  negocio      uuid not null,
  item         text not null default '',
  nombre       text not null default '',
  pedido       text not null default '',
  ref          text,
  acceso       text not null default '',
  clave        text not null unique,
  canjeado_por uuid,
  canjeado_ref text,
  canjeado_at  timestamptz,
  anulada_at   timestamptz,
  reemplaza    uuid,
  created_at   timestamptz not null default now()
);
-- G160 b: 🔑 por período (pago mensual 30 días / anual 365; null = sin vencer). Vence contando desde que se canjea.
alter table public.cfx_claves add column if not exists dias int;
alter table public.cfx_claves add column if not exists vence_at timestamptz;
create index if not exists cfx_claves_negocio on public.cfx_claves (negocio, created_at desc);
alter table public.cfx_claves enable row level security;
revoke all on public.cfx_claves from anon, authenticated;

-- Clave legible al azar: XXXX-XXXX-XXXX (sin 0/O/1/I para dictarla sin errores).
create or replace function public.cfx_clave_nueva() returns text
language plpgsql volatile set search_path = '' as $$
declare a text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; s text := ''; i int;
begin
  for i in 1..12 loop
    s := s || substr(a, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % 32), 1);
    if i in (4, 8) then s := s || '-'; end if;
  end loop;
  return s;
end $$;

-- Interna (la llama el servidor de cada app al liberar el pago). Nunca la llama la pantalla.
drop function if exists public.cfx_clave_emitir(uuid, text, text, text, text, text, uuid);
create or replace function public.cfx_clave_emitir(p_negocio uuid, p_item text, p_nombre text, p_pedido text, p_ref text, p_acceso text, p_reemplaza uuid default null, p_dias int default null) returns text
language plpgsql security definer set search_path = '' as $$
declare k text; n int := 0;
begin
  loop
    k := public.cfx_clave_nueva(); n := n + 1;
    begin
      insert into public.cfx_claves (negocio, item, nombre, pedido, ref, acceso, clave, reemplaza, dias)
      values (p_negocio, left(coalesce(p_item, ''), 80), left(coalesce(p_nombre, ''), 120), left(coalesce(p_pedido, ''), 80), p_ref, left(coalesce(p_acceso, ''), 500), k, p_reemplaza,
              case when p_dias between 1 and 3660 then p_dias end);
      return k;
    exception when unique_violation then if n > 5 then raise; end if;
    end;
  end loop;
end $$;
revoke all on function public.cfx_clave_nueva(), public.cfx_clave_emitir(uuid, text, text, text, text, text, uuid, int) from public, anon, authenticated;

-- El cliente canjea: queda amarrada a su cuenta (o, sin cuenta, al token secreto de su pedido). Otra cuenta → "ya fue usada".
create or replace function public.cfx_clave_canjear(p_clave text, p_ref text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_claves; u uuid := auth.uid(); k text := upper(regexp_replace(coalesce(p_clave, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  if char_length(k) <> 12 then return jsonb_build_object('ok', false, 'error', 'Revisa la clave (12 letras y números)'); end if;
  k := substr(k, 1, 4) || '-' || substr(k, 5, 4) || '-' || substr(k, 9, 4);
  select * into c from public.cfx_claves where clave = k for update;
  if c.id is null then return jsonb_build_object('ok', false, 'error', 'Clave no encontrada'); end if;
  if c.anulada_at is not null then return jsonb_build_object('ok', false, 'error', 'Esta clave fue anulada: pide la nueva a la tienda'); end if;
  if c.canjeado_at is not null then
    if (u is not null and c.canjeado_por = u) or (u is null and c.canjeado_por is null and p_ref is not null and c.canjeado_ref = p_ref) then
      if c.vence_at is not null and c.vence_at < now() then return jsonb_build_object('ok', false, 'error', 'Tu acceso venció el ' || to_char(c.vence_at at time zone 'America/Santiago', 'DD-MM-YYYY') || ': renueva tu pago'); end if;
      return jsonb_build_object('ok', true, 'nombre', c.nombre, 'acceso', c.acceso, 'ya', true, 'vence', c.vence_at);
    end if;
    return jsonb_build_object('ok', false, 'error', 'Esta clave ya fue usada');
  end if;
  if u is null and (p_ref is null or c.ref is null or p_ref <> c.ref) then return jsonb_build_object('ok', false, 'error', 'Entra a tu cuenta para canjear la clave'); end if;
  update public.cfx_claves set canjeado_por = u, canjeado_ref = case when u is null then p_ref end, canjeado_at = now(),
    vence_at = case when c.dias is not null then now() + make_interval(days => c.dias) end where id = c.id returning * into c;
  return jsonb_build_object('ok', true, 'nombre', c.nombre, 'acceso', c.acceso, 'vence', c.vence_at);
end $$;
grant execute on function public.cfx_clave_canjear(text, text) to anon, authenticated;

-- El dueño ve a quién se entregó cada clave (p_pedido opcional).
create or replace function public.cfx_clave_lista(p_negocio uuid, p_pedido text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or public.cfx_negocio_dueno(p_negocio) is distinct from auth.uid() then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'nombre', c.nombre, 'pedido', c.pedido, 'clave', c.clave, 'fecha', c.created_at,
      'canjeado_at', c.canjeado_at, 'anulada', c.anulada_at is not null, 'dias', c.dias, 'vence', c.vence_at,
      'quien', case when c.canjeado_por is not null then (select coalesce(nullif(u.raw_user_meta_data ->> 'nombre', ''), u.email) from auth.users u where u.id = c.canjeado_por)
                    when c.canjeado_at is not null then 'Comprador sin cuenta' end) order by c.created_at desc)
    from (select * from public.cfx_claves where negocio = p_negocio and (p_pedido is null or pedido = p_pedido) order by created_at desc limit 200) c), '[]'::jsonb);
end $$;
grant execute on function public.cfx_clave_lista(uuid, text) to authenticated;

-- 🔄 Reponer: la vieja queda ANULADA (no se borra) y nace una nueva con el mismo acceso. Gancho opcional por app: cfx_clave_repuesta_app(vieja, nueva).
create or replace function public.cfx_clave_reponer(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_claves; k text;
begin
  select * into c from public.cfx_claves where id = p_id for update;
  if c.id is null or auth.uid() is null or public.cfx_negocio_dueno(c.negocio) is distinct from auth.uid() then return jsonb_build_object('ok', false, 'error', 'Clave no encontrada'); end if;
  if c.anulada_at is not null then return jsonb_build_object('ok', false, 'error', 'Esa clave ya fue anulada'); end if;
  update public.cfx_claves set anulada_at = now() where id = c.id;
  k := public.cfx_clave_emitir(c.negocio, c.item, c.nombre, c.pedido, c.ref, c.acceso, c.id, c.dias);
  if to_regprocedure('public.cfx_clave_repuesta_app(text, text)') is not null then
    execute 'select public.cfx_clave_repuesta_app($1, $2)' using c.clave, k;
  end if;
  return jsonb_build_object('ok', true, 'clave', k);
end $$;
grant execute on function public.cfx_clave_reponer(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- G162 🔁 COMPRAS RECURRENTES (módulo 'suscripciones', las 5 apps con negocio). El dueño arma lo que su cliente compra fijo
--   (productos, servicios o accesos) y cada 7…365 días: 🔔 aviso X días antes · el día que toca se crea solo · 💳 cobro.
--   Cobro: ⚡ automático con tarjeta (Mercado Pago del negocio, el cliente autoriza 1 vez) o link de pago del día
--   (⚡ MP / 💳 Webpay del negocio, si lo tiene) o el dueño marca ✅ pagado (🏦 transferencia / efectivo).
--   Ganchos opcionales de la app (to_regprocedure):
--     cfx_recurrente_armar_app(negocio uuid, items jsonb) jsonb → { lineas:[{clave,nombre,cant,precio,tipo}], total } o { error }  (precios reales)
--     cfx_recurrente_cliente_app(negocio uuid, cuenta uuid) boolean → ¿esa cuenta es cliente del negocio? (sin gancho: la cuenta no se amarra)
--     cfx_recurrente_crear_app(rec uuid) jsonb → el día que toca: { ok, ref, total } | { omitir:true } | { ok:false, error }  (Despega: crea el pedido)
--     cfx_recurrente_puede_app(negocio uuid) boolean → si la app tiene su propio candado del módulo (Despega: pro_o_modulo)
--   Lo pagado por ⚡ automático cuando hay una referencia de la app (ej. 'pedido:<id>') va al gancho de siempre cfx_mp_neg_pagado_app.
--   Referencias de Mercado Pago/Flow: 'rec:<id>' = pago automático · 'rcob:<id>' = link de pago de un período.
-- ---------------------------------------------------------------------
create table if not exists public.cfx_recurrentes (
  id          uuid primary key default gen_random_uuid(),
  negocio     uuid not null,
  cuenta      uuid,                       -- cliente con cuenta en la app (opcional)
  nombre      text not null,
  whatsapp    text,
  correo      text,
  items       jsonb not null default '[]'::jsonb,
  total       int not null default 0,
  cada        int not null default 30 check (cada between 7 and 365),
  aviso       int not null default 1 check (aviso between 0 and 30),
  entrega     text not null default 'retiro' check (entrega in ('retiro', 'despacho')),
  direccion   text,
  proxima     date not null,
  activa      boolean not null default true,
  auto        boolean not null default false,  -- ⚡ pago automático autorizado en Mercado Pago
  veces       int not null default 0,
  error       text,
  avisado     date,
  origen      text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists cfx_recurrentes_negocio_idx on public.cfx_recurrentes (negocio, created_at desc);
create index if not exists cfx_recurrentes_proxima_idx on public.cfx_recurrentes (proxima) where activa;
create index if not exists cfx_recurrentes_cuenta_idx on public.cfx_recurrentes (cuenta);
alter table public.cfx_recurrentes enable row level security;
revoke all on public.cfx_recurrentes from anon, authenticated;

-- Cada período (lo cobrado queda aunque se borre la compra recurrente: no lleva FK).
create table if not exists public.cfx_recurrente_cobros (
  id         uuid primary key default gen_random_uuid(),
  rec        uuid not null,
  negocio    uuid not null,
  fecha      date not null,
  monto      int not null default 0,
  estado     text not null default 'pendiente' check (estado in ('pendiente', 'pagado', 'fallo')),
  ref        text,                        -- lo que creó la app (ej. 'pedido:<id>')
  url        text,                        -- link de pago del período
  medio      text,
  pago       text,
  nota       text,
  created_at timestamptz not null default now(),
  pagado_at  timestamptz,
  unique (rec, fecha)
);
create index if not exists cfx_recurrente_cobros_neg_idx on public.cfx_recurrente_cobros (negocio, fecha desc);
alter table public.cfx_recurrente_cobros enable row level security;
revoke all on public.cfx_recurrente_cobros from anon, authenticated;

create or replace function public._cfx_rec_hoy() returns date language sql stable set search_path = '' as $$ select (now() at time zone 'America/Santiago')::date $$;
-- El negocio de quien llama, solo si es el dueño.
create or replace function public._cfx_rec_negocio() returns uuid
language sql stable security definer set search_path = '' as $$
  select n from (select public.cfx_negocio_cuenta(auth.uid()) n) x where n is not null and public.cfx_negocio_dueno(n) = auth.uid()
$$;
create or replace function public.cfx_recurrente_puede(n uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r boolean;
begin
  if n is null then return false; end if;
  if to_regprocedure('public.cfx_recurrente_puede_app(uuid)') is not null then
    execute 'select public.cfx_recurrente_puede_app($1)' into r using n; return coalesce(r, false);
  end if;
  return case when public.cfx_venta_on() and 'suscripciones' = any (public.cfx_modulos_de_app()) then public.cfx_modulo_de('suscripciones', n) else public.cfx_negocio_premium(n) end;
end $$;
create or replace function public._cfx_rec_avisar(u uuid, t text, c text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if u is null or to_regprocedure('public.cfx_avisar(uuid, text, text)') is null then return; end if;
  perform public.cfx_avisar(u, left(t, 80), left(coalesce(c, ''), 240));
exception when others then null;  -- un aviso nunca frena el cobro
end $$;
create or replace function public._cfx_rec_plata(m numeric) returns text language sql immutable set search_path = '' as $$ select '$' || to_char(coalesce(m, 0), 'FM999G999G999') $$;
create or replace function public._cfx_rec_tienda(n uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare t text;
begin
  if to_regprocedure('public.cfx_negocio_nombre_app(uuid)') is not null then execute 'select public.cfx_negocio_nombre_app($1)' into t using n; end if;
  return coalesce(nullif(trim(t), ''), 'Tu negocio');
end $$;

-- Arma las líneas: con el gancho de la app (precios reales) o tal como las escribió el dueño (nombre, cant, precio, tipo).
create or replace function public._cfx_rec_armar(n uuid, p_items jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare it jsonb; l jsonb := '[]'::jsonb; a jsonb; tot numeric := 0; nom text; c int; pr numeric; tp text;
begin
  if jsonb_typeof(coalesce(p_items, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_items) = 0 then return jsonb_build_object('error', 'Agrega al menos un producto o servicio'); end if;
  if to_regprocedure('public.cfx_recurrente_armar_app(uuid, jsonb)') is not null then
    execute 'select public.cfx_recurrente_armar_app($1, $2)' into a using n, p_items;
    return coalesce(a, jsonb_build_object('error', 'No se pudo armar'));
  end if;
  for it in select * from jsonb_array_elements(p_items) limit 30 loop
    continue when jsonb_typeof(it) <> 'object';
    nom := nullif(left(regexp_replace(trim(coalesce(it ->> 'nombre', '')), '[[:cntrl:]]|\s+', ' ', 'g'), 80), '');
    continue when nom is null;
    c := least(greatest(coalesce(nullif(it ->> 'cant', '')::numeric, 1)::int, 1), 99);
    pr := coalesce(nullif(it ->> 'precio', '')::numeric, -1);
    if pr < 0 or pr > 99999999 then return jsonb_build_object('error', 'Revisa el precio de "' || nom || '"'); end if;
    tp := case when it ->> 'tipo' in ('producto', 'servicio', 'digital') then it ->> 'tipo' else public.cfx_tipo_adivinar(nom, '', null) end;
    l := l || jsonb_build_object('clave', nullif(left(it ->> 'clave', 60), ''), 'nombre', nom, 'cant', c, 'precio', round(pr), 'tipo', tp);
    tot := tot + round(pr) * c;
  end loop;
  if jsonb_array_length(l) = 0 then return jsonb_build_object('error', 'Agrega al menos un producto o servicio'); end if;
  return jsonb_build_object('lineas', l, 'total', tot);
end $$;

create or replace function public.cfx_recurrente_json(x public.cfx_recurrentes) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', x.id, 'cuenta', x.cuenta, 'nombre', x.nombre, 'whatsapp', x.whatsapp, 'correo', x.correo, 'items', x.items, 'total', x.total,
    'cada', x.cada, 'aviso', x.aviso, 'entrega', x.entrega, 'direccion', x.direccion, 'proxima', x.proxima, 'activa', x.activa, 'auto', x.auto,
    'veces', x.veces, 'error', x.error, 'tienda', public._cfx_rec_tienda(x.negocio), 'al_mes', round(x.total * 30.0 / x.cada),
    'pendiente', (select jsonb_build_object('id', c.id, 'fecha', c.fecha, 'monto', c.monto, 'url', c.url, 'ref', c.ref)
                  from public.cfx_recurrente_cobros c where c.rec = x.id and c.estado = 'pendiente' order by c.fecha desc limit 1),
    'historial', (select coalesce(jsonb_agg(jsonb_build_object('fecha', c.fecha, 'monto', c.monto, 'estado', c.estado, 'medio', c.medio) order by c.fecha desc), '[]'::jsonb)
                  from (select * from public.cfx_recurrente_cobros c where c.rec = x.id order by c.fecha desc limit 12) c))
$$;

-- El dueño crea o edita. p = { id?, cuenta?, nombre, whatsapp?, correo?, items:[…], cada, aviso, entrega, direccion, proxima }.
create or replace function public.cfx_recurrente_guardar(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public._cfx_rec_negocio(); x public.cfx_recurrentes; v public.cfx_recurrentes; a jsonb; ok boolean := false;
  cu uuid; nom text := nullif(left(regexp_replace(trim(coalesce(p ->> 'nombre', '')), '[[:cntrl:]]|\s+', ' ', 'g'), 80), '');
  wa text := regexp_replace(coalesce(p ->> 'whatsapp', ''), '\D', '', 'g'); co text := lower(trim(coalesce(p ->> 'correo', '')));
  v_cada int; v_av int; ent text := coalesce(nullif(p ->> 'entrega', ''), 'retiro');
  dir text := nullif(left(trim(coalesce(p ->> 'direccion', '')), 200), ''); desde date; hoy date := public._cfx_rec_hoy(); fis boolean;
begin
  if n is null then return jsonb_build_object('ok', false, 'error', 'Solo el dueño del negocio'); end if;
  if not public.cfx_recurrente_puede(n) then return jsonb_build_object('ok', false, 'error', '🔁 Compras recurrentes es un módulo 🧩: actívalo en Mi plan y módulos'); end if;
  begin
    cu := nullif(p ->> 'cuenta', '')::uuid; v_cada := coalesce(nullif(p ->> 'cada', '')::int, 30); v_av := coalesce(nullif(p ->> 'aviso', '')::int, 1);
    desde := coalesce(nullif(p ->> 'proxima', '')::date, hoy);
  exception when others then return jsonb_build_object('ok', false, 'error', 'Revisa los datos');
  end;
  if cu is not null then
    if to_regprocedure('public.cfx_recurrente_cliente_app(uuid, uuid)') is not null then execute 'select public.cfx_recurrente_cliente_app($1, $2)' into ok using n, cu; end if;
    if not coalesce(ok, false) then cu := null; end if;
  end if;
  if nom is null then return jsonb_build_object('ok', false, 'error', 'Escribe el nombre del cliente'); end if;
  if length(wa) = 9 and wa like '9%' then wa := '56' || wa; elsif length(wa) = 8 then wa := '569' || wa; end if;
  if wa <> '' and wa !~ '^\d{10,15}$' then return jsonb_build_object('ok', false, 'error', 'Revisa el WhatsApp (+56 9…)'); end if;
  if co <> '' and (co !~ '^[^@\s"<>]+@[^@\s"<>]+\.[a-z]{2,}$' or length(co) > 120) then return jsonb_build_object('ok', false, 'error', 'Revisa el correo'); end if;
  if v_cada < 7 or v_cada > 365 then return jsonb_build_object('ok', false, 'error', 'Elige cada cuántos días: de 7 a 365'); end if;
  if v_av < 0 or v_av > 30 or v_av >= v_cada then return jsonb_build_object('ok', false, 'error', 'El aviso tiene que ser antes del próximo (0 a 30 días)'); end if;
  if desde < hoy then return jsonb_build_object('ok', false, 'error', 'La primera fecha no puede ser antes de hoy'); end if;
  a := public._cfx_rec_armar(n, p -> 'items');
  if a ? 'error' then return jsonb_build_object('ok', false, 'error', a ->> 'error'); end if;
  -- Entrega (misma regla que CFX_TIPO.entregas): sin nada 📦 físico → sin retiro ni despacho.
  fis := exists (select 1 from jsonb_array_elements(a -> 'lineas') l where coalesce(l ->> 'tipo', 'producto') = 'producto');
  if not fis then ent := 'retiro'; dir := null; end if;
  if ent not in ('retiro', 'despacho') then return jsonb_build_object('ok', false, 'error', 'Elige retiro o despacho'); end if;
  if ent = 'despacho' and dir is null then return jsonb_build_object('ok', false, 'error', 'Escribe la dirección de despacho'); end if;
  if nullif(p ->> 'id', '') is null then
    if (select count(*) from public.cfx_recurrentes where negocio = n) >= 300 then return jsonb_build_object('ok', false, 'error', 'Máximo 300 compras recurrentes'); end if;
    insert into public.cfx_recurrentes (negocio, cuenta, nombre, whatsapp, correo, items, total, cada, aviso, entrega, direccion, proxima)
    values (n, cu, nom, nullif(wa, ''), nullif(co, ''), a -> 'lineas', round((a ->> 'total')::numeric), v_cada, v_av, ent, case when ent = 'despacho' then dir end, desde) returning * into x;
    perform public._cfx_rec_avisar(cu, '🔁 Compra recurrente lista', public._cfx_rec_tienda(n) || ' te la armará cada ' || v_cada || ' días (' ||
      public._cfx_rec_plata(x.total) || '). Te avisamos antes y puedes pausarla cuando quieras.');
  else
    select * into v from public.cfx_recurrentes where id = (p ->> 'id')::uuid and negocio = n for update;
    if v.id is null then return jsonb_build_object('ok', false, 'error', 'Compra recurrente no encontrada'); end if;
    update public.cfx_recurrentes set cuenta = cu, nombre = nom, whatsapp = nullif(wa, ''), correo = nullif(co, ''), items = a -> 'lineas',
      total = round((a ->> 'total')::numeric), cada = v_cada, aviso = v_av, entrega = ent, direccion = case when ent = 'despacho' then dir end,
      proxima = desde, error = null, avisado = case when desde = v.proxima then avisado end, updated_at = now() where id = v.id returning * into x;
    -- Cambió el monto o cada cuánto: el ⚡ automático viejo ya no sirve (se apaga en MP; el cliente lo vuelve a autorizar).
    if v.auto and (x.total <> v.total or x.cada <> v.cada) then
      if public.cfx_mp_neg_sub_cancelar('rec:' || x.id) then update public.cfx_recurrentes set auto = false where id = x.id returning * into x; end if;
    end if;
  end if;
  return jsonb_build_object('ok', true, 'rec', public.cfx_recurrente_json(x));
end $$;

-- Lista del dueño + 📊 resumen ($ al mes, cobrado y por cobrar este mes, próximas fechas de 30 días).
create or replace function public.cfx_recurrente_lista() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n uuid := public._cfx_rec_negocio(); hoy date := public._cfx_rec_hoy(); ini date := date_trunc('month', public._cfx_rec_hoy())::date;
begin
  if n is null then return jsonb_build_object('ok', false, 'error', 'Solo el dueño del negocio'); end if;
  return jsonb_build_object('ok', true, 'puede', public.cfx_recurrente_puede(n), 'mp', public.cfx_mp_neg_mp(n), 'cobro', public.cfx_mp_neg_activo(n),
    'items', (select coalesce(jsonb_agg(public.cfx_recurrente_json(x) order by x.activa desc, x.proxima), '[]'::jsonb) from public.cfx_recurrentes x where x.negocio = n),
    'resumen', jsonb_build_object(
      'activas', (select count(*) from public.cfx_recurrentes where negocio = n and activa),
      'al_mes', (select coalesce(round(sum(total * 30.0 / cada)), 0) from public.cfx_recurrentes where negocio = n and activa),
      'cobrado_mes', (select coalesce(sum(monto), 0) from public.cfx_recurrente_cobros where negocio = n and estado = 'pagado' and fecha >= ini),
      'por_cobrar', (select coalesce(sum(monto), 0) from public.cfx_recurrente_cobros where negocio = n and estado = 'pendiente'),
      'proximas', (select coalesce(jsonb_agg(jsonb_build_object('fecha', f, 'nombre', nombre, 'total', total) order by f, nombre), '[]'::jsonb) from (
          select (x.proxima + k * x.cada) f, x.nombre, x.total from public.cfx_recurrentes x, generate_series(0, 52) k
          where x.negocio = n and x.activa and x.proxima + k * x.cada <= hoy + 30 order by 1 limit 12) z)));
end $$;

-- Las mías (el cliente con cuenta): ver, pausar/seguir, pagar el período y ⚡ pago automático.
create or replace function public.cfx_recurrente_mias() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(public.cfx_recurrente_json(x) || jsonb_build_object('mp', public.cfx_mp_neg_mp(x.negocio)) order by x.proxima), '[]'::jsonb)
  from public.cfx_recurrentes x where auth.uid() is not null and x.cuenta = auth.uid()
$$;

-- Pausar o seguir: el dueño o el mismo cliente. Al pausar se apaga el ⚡ automático en Mercado Pago (si MP no responde, no se pausa).
create or replace function public.cfx_recurrente_estado(p_id uuid, p_activa boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes; hoy date := public._cfx_rec_hoy(); soy_cli boolean;
begin
  select * into x from public.cfx_recurrentes where id = p_id and auth.uid() is not null
    and (public.cfx_negocio_dueno(negocio) = auth.uid() or cuenta = auth.uid()) for update;
  if x.id is null then return jsonb_build_object('ok', false, 'error', 'Compra recurrente no encontrada'); end if;
  soy_cli := x.cuenta = auth.uid() and public.cfx_negocio_dueno(x.negocio) is distinct from auth.uid();
  if not coalesce(p_activa, false) and x.auto then
    if not public.cfx_mp_neg_sub_cancelar('rec:' || x.id) then return jsonb_build_object('ok', false, 'error', 'Mercado Pago no respondió: intenta de nuevo en un rato'); end if;
  end if;
  update public.cfx_recurrentes set activa = coalesce(p_activa, false), error = null, auto = case when coalesce(p_activa, false) then auto else false end,
    proxima = case when coalesce(p_activa, false) and proxima < hoy then hoy else proxima end, updated_at = now() where id = x.id returning * into x;
  if soy_cli then
    perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), case when x.activa then '🔁 Compra recurrente retomada' else '⏸️ Compra recurrente pausada' end,
      x.nombre || case when x.activa then ' la retomó.' else ' la pausó.' end);
  end if;
  return jsonb_build_object('ok', true, 'rec', public.cfx_recurrente_json(x));
end $$;

-- Borrar (el dueño). Lo cobrado queda en el historial del negocio.
create or replace function public.cfx_recurrente_borrar(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes;
begin
  select * into x from public.cfx_recurrentes where id = p_id and negocio = public._cfx_rec_negocio() for update;
  if x.id is null then return jsonb_build_object('ok', false, 'error', 'Compra recurrente no encontrada'); end if;
  if x.auto and not public.cfx_mp_neg_sub_cancelar('rec:' || x.id) then return jsonb_build_object('ok', false, 'error', 'Mercado Pago no respondió: intenta de nuevo en un rato'); end if;
  delete from public.cfx_recurrentes where id = x.id;
  return jsonb_build_object('ok', true);
end $$;

-- ✅ El dueño marca pagado un período (🏦 transferencia, efectivo…). Lo de la app (ej. pedidos de Despega) se paga en la app.
create or replace function public.cfx_recurrente_pagado(p_cobro uuid, p_nota text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_recurrente_cobros;
begin
  select * into c from public.cfx_recurrente_cobros where id = p_cobro and negocio = public._cfx_rec_negocio() for update;
  if c.id is null then return jsonb_build_object('ok', false, 'error', 'Cobro no encontrado'); end if;
  if c.estado = 'pagado' then return jsonb_build_object('ok', true); end if;
  if c.ref is not null then return jsonb_build_object('ok', false, 'error', 'Este se paga en su pedido'); end if;
  update public.cfx_recurrente_cobros set estado = 'pagado', medio = 'manual', pagado_at = now(), nota = nullif(left(trim(coalesce(p_nota, '')), 120), '') where id = c.id;
  return jsonb_build_object('ok', true);
end $$;

-- 💳 Link de pago de un período (⚡ MP o 💳 Webpay del negocio). Dueño o cliente. Si ya hay uno, lo devuelve.
create or replace function public.cfx_recurrente_pagar(p_cobro uuid, p_volver text default null, p_medio text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_recurrente_cobros; x public.cfx_recurrentes; r jsonb;
begin
  select * into c from public.cfx_recurrente_cobros where id = p_cobro;
  select * into x from public.cfx_recurrentes where id = c.rec;
  if c.id is null or auth.uid() is null or not (public.cfx_negocio_dueno(c.negocio) = auth.uid() or x.cuenta = auth.uid()) then
    return jsonb_build_object('ok', false, 'error', 'Cobro no encontrado');
  end if;
  if c.estado = 'pagado' or public.cfx_mp_neg_revisar('rcob:' || c.id) then return jsonb_build_object('ok', true, 'pagado', true); end if;
  if c.ref is not null then return jsonb_build_object('ok', false, 'error', 'Este se paga en su pedido'); end if;
  if not public.cfx_mp_neg_activo(c.negocio) then return jsonb_build_object('ok', false, 'error', 'El negocio no tiene pago en línea: págale por transferencia'); end if;
  if c.url is not null and p_volver is null and p_medio is null then return jsonb_build_object('ok', true, 'url', c.url); end if;
  r := public.cfx_mp_neg_cobro(c.negocio, 'rcob:' || c.id, left('🔁 ' || public._cfx_rec_tienda(c.negocio), 120), c.monto, p_volver, null, p_medio);
  if coalesce((r ->> 'ok')::boolean, false) then update public.cfx_recurrente_cobros set url = left(r ->> 'url', 500) where id = c.id; end if;
  return r;
end $$;

-- ⚡ Pago automático (Mercado Pago del negocio): el cliente autoriza su tarjeta 1 vez y MP cobra solo cada X días.
--   Lo pide el cliente (Mis compras recurrentes) o el dueño (le manda el link por WhatsApp). Correo = el de Mercado Pago de quien paga.
create or replace function public.cfx_recurrente_auto(p_id uuid, p_correo text, p_volver text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes; hoy date := public._cfx_rec_hoy();
begin
  select * into x from public.cfx_recurrentes where id = p_id and auth.uid() is not null and (public.cfx_negocio_dueno(negocio) = auth.uid() or cuenta = auth.uid());
  if x.id is null then return jsonb_build_object('ok', false, 'error', 'Compra recurrente no encontrada'); end if;
  if not x.activa then return jsonb_build_object('ok', false, 'error', 'Primero retómala (▶️ Seguir)'); end if;
  if x.auto then return jsonb_build_object('ok', false, 'error', 'Ya tiene el pago automático'); end if;
  if not public.cfx_mp_neg_mp(x.negocio) then return jsonb_build_object('ok', false, 'error', 'El negocio no tiene ⚡ Mercado Pago conectado'); end if;
  if x.total < 1 then return jsonb_build_object('ok', false, 'error', 'El monto es $0'); end if;
  return public.cfx_mp_neg_suscribir_cada(x.negocio, 'rec:' || x.id, left('🔁 ' || public._cfx_rec_tienda(x.negocio) || ' · cada ' || x.cada || ' días', 120), x.total,
    coalesce(nullif(p_correo, ''), x.correo), p_volver, greatest(x.proxima, hoy)::timestamptz + interval '12 hours', x.cada);
end $$;
-- Al volver de Mercado Pago: revisa el ⚡ automático y el link del período.
create or replace function public.cfx_recurrente_revisar(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes; c uuid;
begin
  select * into x from public.cfx_recurrentes where id = p_id and auth.uid() is not null and (public.cfx_negocio_dueno(negocio) = auth.uid() or cuenta = auth.uid());
  if x.id is null then return jsonb_build_object('ok', false, 'error', 'Compra recurrente no encontrada'); end if;
  perform public.cfx_mp_neg_sub_revisar_ref('rec:' || x.id);
  for c in select id from public.cfx_recurrente_cobros where rec = x.id and estado = 'pendiente' and ref is null loop perform public.cfx_mp_neg_revisar('rcob:' || c); end loop;
  select * into x from public.cfx_recurrentes where id = p_id;
  return jsonb_build_object('ok', true, 'rec', public.cfx_recurrente_json(x));
end $$;

-- Lo llama mp_negocio.sql: un link de período pagado ('rcob:<id>').
create or replace function public.cfx_recurrente_cobrado(p_ref text, p_pago text, p_monto int, p_medio text default 'mp') returns void
language plpgsql security definer set search_path = '' as $$
declare c public.cfx_recurrente_cobros; x public.cfx_recurrentes;
begin
  if p_ref !~ '^rcob:[0-9a-f-]{36}$' then return; end if;
  update public.cfx_recurrente_cobros set estado = 'pagado', pago = left(p_pago, 60), medio = coalesce(p_medio, 'mp'), pagado_at = now()
  where id = substr(p_ref, 6)::uuid and estado <> 'pagado' returning * into c;
  if c.id is null then return; end if;
  select * into x from public.cfx_recurrentes where id = c.rec;
  perform public._cfx_rec_avisar(public.cfx_negocio_dueno(c.negocio), '💰 Pago recibido', coalesce(x.nombre, 'Un cliente') || ' pagó su compra recurrente: ' || public._cfx_rec_plata(c.monto) || '.');
end $$;
-- Lo llama mp_negocio.sql: eventos del ⚡ automático ('rec:<id>'): 'activa' | 'cobro' | 'cancelada'.
create or replace function public.cfx_recurrente_auto_evento(p_ref text, p_evento text, p_pago text, p_monto int) returns void
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes; c public.cfx_recurrente_cobros;
begin
  if p_ref !~ '^rec:[0-9a-f-]{36}$' then return; end if;
  select * into x from public.cfx_recurrentes where id = substr(p_ref, 5)::uuid for update;
  if x.id is null then return; end if;
  if p_evento = 'activa' then
    update public.cfx_recurrentes set auto = true, updated_at = now() where id = x.id;
    perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '⚡ Pago automático activado', x.nombre || ' autorizó su tarjeta: se cobra solo cada ' || x.cada || ' días.');
  elsif p_evento = 'cancelada' then
    update public.cfx_recurrentes set auto = false, updated_at = now() where id = x.id;
    perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '⚠️ Pago automático apagado', x.nombre || ': su pago automático se canceló en Mercado Pago.');
  elsif p_evento = 'cobro' then
    select * into c from public.cfx_recurrente_cobros where rec = x.id and estado = 'pendiente' order by fecha limit 1 for update;
    if c.id is null then  -- llegó antes del día: queda pagado por adelantado para la próxima fecha
      insert into public.cfx_recurrente_cobros (rec, negocio, fecha, monto, estado, medio, pago, pagado_at)
      values (x.id, x.negocio, x.proxima, coalesce(p_monto, x.total), 'pagado', 'auto', left(p_pago, 60), now()) on conflict (rec, fecha) do nothing;
    else
      update public.cfx_recurrente_cobros set estado = 'pagado', medio = 'auto', pago = left(p_pago, 60), pagado_at = now() where id = c.id;
      if c.ref is not null and to_regprocedure('public.cfx_mp_neg_pagado_app(text, text, integer)') is not null then
        execute 'select public.cfx_mp_neg_pagado_app($1, $2, $3)' using c.ref, left(p_pago, 40), coalesce(p_monto, c.monto);
      end if;
    end if;
    perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '💰 Cobro automático', x.nombre || ': ' || public._cfx_rec_plata(p_monto) || ' cobrado solo.');
  end if;
end $$;

-- Cada mañana (pg_cron 'cfx-recurrentes'): 🔔 avisos X días antes y lo que toca hoy.
create or replace function public.cfx_recurrentes_correr() returns int
language plpgsql security definer set search_path = '' as $$
declare x public.cfx_recurrentes; c public.cfx_recurrente_cobros; r jsonb; k int := 0; hoy date := public._cfx_rec_hoy(); t text; d int;
begin
  -- 🔔 Aviso antes
  for x in select * from public.cfx_recurrentes where activa and aviso > 0 and proxima > hoy and proxima - aviso <= hoy and avisado is distinct from proxima
           order by proxima limit 1000 for update skip locked loop
    d := x.proxima - hoy; t := public._cfx_rec_tienda(x.negocio);
    perform public._cfx_rec_avisar(x.cuenta, '🔔 ' || case when d = 1 then 'Mañana' else 'En ' || d || ' días' end || ': tu compra de ' || t,
      public._cfx_rec_plata(x.total) || case when x.auto then ' · se cobra solo ⚡' else '' end || '. Si no la quieres esta vez, pausa en Mis compras recurrentes.');
    perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '🔔 ' || case when d = 1 then 'Mañana' else 'En ' || d || ' días' end || ' toca: ' || x.nombre,
      '🔁 ' || public._cfx_rec_plata(x.total) || ' · cada ' || x.cada || ' días.');
    update public.cfx_recurrentes set avisado = proxima where id = x.id;
  end loop;
  -- 📅 Lo que toca hoy
  for x in select * from public.cfx_recurrentes where activa and proxima <= hoy order by proxima limit 500 for update skip locked loop
    if not public.cfx_recurrente_puede(x.negocio) then
      update public.cfx_recurrentes set error = 'Sin el módulo 🔁 activo', proxima = hoy + 1 where id = x.id; continue;
    end if;
    insert into public.cfx_recurrente_cobros (rec, negocio, fecha, monto) values (x.id, x.negocio, x.proxima, x.total) on conflict (rec, fecha) do nothing;
    select * into c from public.cfx_recurrente_cobros where rec = x.id and fecha = x.proxima;
    r := null;
    if to_regprocedure('public.cfx_recurrente_crear_app(uuid)') is not null then
      begin execute 'select public.cfx_recurrente_crear_app($1)' into r using x.id;
      exception when others then r := jsonb_build_object('ok', false, 'error', left(sqlerrm, 200)); end;
      if coalesce((r ->> 'omitir')::boolean, false) then update public.cfx_recurrentes set proxima = hoy + 1 where id = x.id; continue; end if;
      if not coalesce((r ->> 'ok')::boolean, false) then
        update public.cfx_recurrente_cobros set estado = case when estado = 'pagado' then estado else 'fallo' end, nota = left(r ->> 'error', 200) where id = c.id;
        update public.cfx_recurrentes set error = left(coalesce(r ->> 'error', 'No se pudo crear'), 200), veces = veces, proxima = greatest(proxima, hoy) + cada, updated_at = now() where id = x.id;
        perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '⚠️ No se pudo crear una compra recurrente', x.nombre || ': ' || left(coalesce(r ->> 'error', ''), 120));
        continue;
      end if;
      update public.cfx_recurrente_cobros set ref = left(r ->> 'ref', 120), monto = coalesce(round((r ->> 'total')::numeric)::int, monto) where id = c.id returning * into c;
      -- ya estaba pagado por el ⚡ automático (llegó antes): se le pasa a la app
      if c.estado = 'pagado' and c.ref is not null and to_regprocedure('public.cfx_mp_neg_pagado_app(text, text, integer)') is not null then
        execute 'select public.cfx_mp_neg_pagado_app($1, $2, $3)' using c.ref, c.pago, c.monto;
      end if;
    else
      t := public._cfx_rec_tienda(x.negocio);
      if c.estado = 'pendiente' and not x.auto and public.cfx_mp_neg_activo(x.negocio) and c.monto > 0 and c.url is null then
        r := public.cfx_mp_neg_cobro(x.negocio, 'rcob:' || c.id, left('🔁 ' || t, 120), c.monto, null, null, null);
        if coalesce((r ->> 'ok')::boolean, false) then update public.cfx_recurrente_cobros set url = left(r ->> 'url', 500) where id = c.id; end if;
      end if;
      perform public._cfx_rec_avisar(x.cuenta, '🔁 Hoy toca tu compra de ' || t, public._cfx_rec_plata(c.monto) ||
        case when c.estado = 'pagado' or x.auto then ' · se cobra solo ⚡' else ' · págala en Mis compras recurrentes.' end);
      perform public._cfx_rec_avisar(public.cfx_negocio_dueno(x.negocio), '🔁 Hoy toca: ' || x.nombre,
        public._cfx_rec_plata(c.monto) || case when c.estado = 'pagado' or x.auto then ' · ⚡ automático' else ' · envíale el cobro 📲 desde Compras recurrentes.' end);
    end if;
    update public.cfx_recurrentes set veces = veces + 1, error = null, proxima = greatest(proxima, hoy) + cada, updated_at = now() where id = x.id;
    k := k + 1;
  end loop;
  return k;
end $$;

revoke all on public.cfx_recurrentes, public.cfx_recurrente_cobros from anon, authenticated;
revoke all on function public._cfx_rec_negocio(), public._cfx_rec_avisar(uuid, text, text), public._cfx_rec_tienda(uuid), public._cfx_rec_armar(uuid, jsonb),
  public.cfx_recurrente_json(public.cfx_recurrentes), public.cfx_recurrente_puede(uuid), public.cfx_recurrente_cobrado(text, text, int, text),
  public.cfx_recurrente_auto_evento(text, text, text, int), public.cfx_recurrentes_correr() from public, anon, authenticated;
revoke all on function public.cfx_recurrente_guardar(jsonb), public.cfx_recurrente_lista(), public.cfx_recurrente_mias(), public.cfx_recurrente_estado(uuid, boolean),
  public.cfx_recurrente_borrar(uuid), public.cfx_recurrente_pagado(uuid, text), public.cfx_recurrente_pagar(uuid, text, text), public.cfx_recurrente_auto(uuid, text, text),
  public.cfx_recurrente_revisar(uuid) from public, anon;
grant execute on function public.cfx_recurrente_guardar(jsonb), public.cfx_recurrente_lista(), public.cfx_recurrente_mias(), public.cfx_recurrente_estado(uuid, boolean),
  public.cfx_recurrente_borrar(uuid), public.cfx_recurrente_pagado(uuid, text), public.cfx_recurrente_pagar(uuid, text, text), public.cfx_recurrente_auto(uuid, text, text),
  public.cfx_recurrente_revisar(uuid) to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-recurrentes';
  perform cron.schedule('cfx-recurrentes', '5 12 * * *', 'select public.cfx_recurrentes_correr()');
exception when others then
  raise notice 'Compras recurrentes no programadas (%).', sqlerrm;
end $$;
-- ---------- G164 📱 Equipos por cuenta (máx. 3 por defecto) ----------
-- Cada inicio de sesión de Supabase (auth.sessions, el session_id del token) es un "equipo". Al abrir la app, el núcleo (equipos.js)
-- llama a cfx_equipo_registrar con un id al azar guardado en ese equipo y su nombre ("Chrome · Android").
-- · Si ya hay tantos equipos abiertos como el tope → este queda PENDIENTE y la app muestra "elige cuál cerrar": nunca entra uno más sin cerrar otro.
--   Un pendiente que no elige se cierra solo a los 10 minutos (cron 'cfx-equipos' y en cada registro): el servidor manda, no la pantalla.
-- · Cerrar = se borra su sesión en auth.sessions (se acaba su token de refresco) + marca 'cerrado': ese equipo, al abrir, vuelve al ingreso.
-- · Tope: CM → Control → 📱 Equipos (por app, por defecto 3) + equipos extra comprados o regalados (cfx_modulos_negocio, módulo 'equipos').
-- · Administrador: sin tope. Re-entrar en el mismo equipo no suma: cierra su sesión vieja.
-- · G164 b: ✏️ cada equipo puede llevar un nombre propio ("Caja del local"), que sigue al equipo aunque vuelva a entrar.
--   📱 Equipos extra a la VENTA por cantidad ('equipos_N' en 🧩 Módulos y en Mis equipos; precio por equipo en cfx_config 'equipos').
create table if not exists public.cfx_equipos (
  sesion      uuid primary key,
  usuario     uuid not null,
  dispositivo text not null check (dispositivo ~ '^[A-Za-z0-9-]{8,64}$'),
  nombre      text not null default 'Equipo' check (char_length(nombre) <= 80),
  creado      timestamptz not null default now(),
  visto       timestamptz not null default now(),
  pendiente   timestamptz,
  cerrado     timestamptz
);
alter table public.cfx_equipos add column if not exists propio text check (propio is null or char_length(propio) <= 40);  -- G164 b ✏️
-- G164 b: cuántos equipos extra compró el negocio (null = los 'extra' de la app, como antes).
alter table public.cfx_modulos_negocio add column if not exists cantidad int check (cantidad is null or cantidad between 1 and 50);
create index if not exists cfx_equipos_usuario_idx on public.cfx_equipos (usuario) where cerrado is null;
alter table public.cfx_equipos enable row level security;
revoke all on public.cfx_equipos from anon, authenticated;
insert into public.cfx_config (clave, valor) values ('equipos', jsonb_build_object('tope', 3, 'extra', 2, 'precio', 500, 'venta', true)) on conflict (clave) do nothing;

create or replace function public.cfx_equipos_conf() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('tope', greatest(1, least(20, coalesce((c ->> 'tope')::int, 3))), 'extra', greatest(0, least(20, coalesce((c ->> 'extra')::int, 2))),
    'precio', greatest(0, least(1000000, coalesce((c ->> 'precio')::int, 500))), 'venta', coalesce((c ->> 'venta')::boolean, true))
  from (select coalesce((select valor from public.cfx_config where clave = 'equipos'), '{}'::jsonb) c) x
$$;
-- ¿Es administrador? (sin tope). public.cfx_es_admin() lanza error si no lo es.
create or replace function public.cfx_equipos_admin() returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return true;
exception when others then return false;
end $$;
-- Tope de una cuenta = tope de la app + extras si su negocio tiene 'equipos' activo. null = sin tope (admin).
create or replace function public.cfx_sesion_tope(p_usuario uuid) returns int
language plpgsql stable security definer set search_path = '' as $$
declare c jsonb := public.cfx_equipos_conf(); n uuid;
begin
  if p_usuario = auth.uid() and public.cfx_equipos_admin() then return null; end if;
  begin n := public.cfx_negocio_cuenta(p_usuario); exception when others then n := null; end;
  return (c ->> 'tope')::int + coalesce((select coalesce(m.cantidad, (c ->> 'extra')::int) from public.cfx_modulos_negocio m  -- G164 b: los comprados
    where m.negocio = coalesce(n, p_usuario) and m.modulo = 'equipos' and m.hasta > now()), 0);
end $$;
-- G164 b · Compra de N equipos extra por p_dias (lo llama cfx_modulos_dar con 'equipos_N'). La compra fija CUÁNTOS extra tiene el negocio:
-- misma cantidad → se alarga; otra cantidad → los días que le quedaban se convierten en proporción (nada se pierde). p_dias <= 0 = quitar.
create or replace function public.cfx_equipos_sumar(p_negocio uuid, p_cant int, p_dias int, p_origen text default 'pago') returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare m public.cfx_modulos_negocio; ant int; h timestamptz;
begin
  if p_negocio is null or coalesce(p_cant, 0) not between 1 and 20 then raise exception 'Cantidad de equipos no válida'; end if;
  if coalesce(p_dias, 0) <= 0 then delete from public.cfx_modulos_negocio where negocio = p_negocio and modulo = 'equipos'; return null; end if;
  select * into m from public.cfx_modulos_negocio where negocio = p_negocio and modulo = 'equipos' for update;
  if m.negocio is not null and m.hasta > now() then
    ant := coalesce(m.cantidad, (public.cfx_equipos_conf() ->> 'extra')::int);
    h := case when ant = p_cant then m.hasta + make_interval(days => p_dias)
              else now() + make_interval(days => p_dias) + (m.hasta - now()) * ant / p_cant end;
    update public.cfx_modulos_negocio set hasta = h, cantidad = p_cant, avisado = null,
      origen = case when p_origen = 'prueba' then origen else coalesce(p_origen, 'pago') end where negocio = p_negocio and modulo = 'equipos';
  else
    h := now() + make_interval(days => p_dias);
    insert into public.cfx_modulos_negocio as q (negocio, modulo, hasta, origen, cantidad) values (p_negocio, 'equipos', h, coalesce(p_origen, 'pago'), p_cant)
    on conflict (negocio, modulo) do update set hasta = excluded.hasta, origen = excluded.origen, cantidad = excluded.cantidad, avisado = null;
  end if;
  return h;
end $$;
-- Cierra un equipo: marca y borra su sesión (su token de refresco deja de servir).
create or replace function public.cfx_equipo_cortar(p_sesion uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.cfx_equipos set cerrado = coalesce(cerrado, now()), pendiente = null where sesion = p_sesion;
  begin delete from auth.sessions where id = p_sesion; exception when others then null; end;
end $$;
-- Limpia lo de una cuenta: sesiones que ya no existen (cerró sesión o venció) y pendientes de más de 10 minutos.
create or replace function public.cfx_equipos_limpiar(p_usuario uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare s uuid;
begin
  update public.cfx_equipos e set cerrado = now(), pendiente = null
   where (p_usuario is null or e.usuario = p_usuario) and e.cerrado is null and not exists (select 1 from auth.sessions a where a.id = e.sesion);
  for s in select sesion from public.cfx_equipos where (p_usuario is null or usuario = p_usuario) and cerrado is null and pendiente < now() - interval '10 minutes' loop
    perform public.cfx_equipo_cortar(s);
  end loop;
  delete from public.cfx_equipos where cerrado < now() - interval '30 days';
end $$;
-- Mis equipos abiertos (el actual primero), sin datos de otros.
create or replace function public.cfx_equipos_lista(p_usuario uuid, p_sid uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('sesion', sesion, 'nombre', coalesce(propio, nombre), 'tipo', nombre, 'propio', propio,  -- G164 b ✏️
      'creado', creado, 'visto', visto, 'este', sesion = p_sid, 'pendiente', pendiente is not null)
    order by (sesion = p_sid) desc, visto desc), '[]'::jsonb)
  from public.cfx_equipos where usuario = p_usuario and cerrado is null
$$;
create or replace function public.cfx_equipo_sid() returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  return nullif(auth.jwt() ->> 'session_id', '')::uuid;
exception when others then return null;
end $$;

-- Al abrir la app: { ok } · { cerrada } (este equipo se cerró: volver al ingreso) · { exceso, tope, equipos } (elegir cuál cerrar).
create or replace function public.cfx_equipo_registrar(p_dispositivo text, p_nombre text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); sid uuid := public.cfx_equipo_sid(); t int; abiertos int; e public.cfx_equipos; s uuid;
  disp text := left(regexp_replace(coalesce(p_dispositivo, ''), '[^A-Za-z0-9-]', '', 'g'), 64);
  nom text := left(nullif(trim(regexp_replace(coalesce(p_nombre, ''), '[<>\r\n\t]', '', 'g')), ''), 80);
begin
  if u is null or sid is null then return jsonb_build_object('ok', true); end if;
  if char_length(disp) < 8 then return jsonb_build_object('error', 'Equipo sin identificar'); end if;
  perform public.cfx_equipos_limpiar(u);
  select * into e from public.cfx_equipos where sesion = sid;
  if found and (e.cerrado is not null or e.usuario <> u) then return jsonb_build_object('cerrada', true); end if;
  if not found and not exists (select 1 from auth.sessions where id = sid) then return jsonb_build_object('cerrada', true); end if;
  -- Mismo equipo con otra sesión abierta (volvió a entrar): la vieja se cierra, no suma.
  for s in select sesion from public.cfx_equipos where usuario = u and dispositivo = disp and sesion <> sid and cerrado is null loop
    perform public.cfx_equipo_cortar(s);
  end loop;
  insert into public.cfx_equipos as q (sesion, usuario, dispositivo, nombre, propio) values (sid, u, disp, coalesce(nom, 'Equipo'),
    (select x.propio from public.cfx_equipos x where x.usuario = u and x.dispositivo = disp and x.propio is not null order by x.visto desc limit 1))  -- G164 b: su nombre lo sigue
  on conflict (sesion) do update set visto = now(), dispositivo = excluded.dispositivo, nombre = coalesce(nom, q.nombre);
  t := public.cfx_sesion_tope(u);
  select count(*) into abiertos from public.cfx_equipos where usuario = u and cerrado is null and pendiente is null and sesion <> sid;
  if t is not null and abiertos >= t then
    update public.cfx_equipos set pendiente = coalesce(pendiente, now()) where sesion = sid;
    return jsonb_build_object('exceso', true, 'tope', t, 'equipos', public.cfx_equipos_lista(u, sid),
      'venta', public.cfx_equipos_venta_on() and cardinality(public.cfx_modulos_de_app()) > 0);  -- G164 b: "súmalos en 🧩 Módulos"
  end if;
  update public.cfx_equipos set pendiente = null where sesion = sid;
  return jsonb_build_object('ok', true, 'tope', t);
end $$;

-- ⚙️ Mi cuenta → 📱 Mis equipos.
create or replace function public.cfx_equipos_mios() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid();
begin
  if u is null then return jsonb_build_object('error', 'Inicia sesión'); end if;
  perform public.cfx_equipos_limpiar(u);
  return jsonb_build_object('tope', public.cfx_sesion_tope(u), 'equipos', public.cfx_equipos_lista(u, public.cfx_equipo_sid()));
end $$;
-- Cerrar uno de MIS equipos (también este). Si este estaba pendiente y ya cabe, entra.
create or replace function public.cfx_equipo_cerrar(p_sesion uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); sid uuid := public.cfx_equipo_sid();
begin
  if u is null then return jsonb_build_object('error', 'Inicia sesión'); end if;
  if not exists (select 1 from public.cfx_equipos where sesion = p_sesion and usuario = u and cerrado is null) then return jsonb_build_object('error', 'Ese equipo ya no está abierto'); end if;
  perform public.cfx_equipo_cortar(p_sesion);
  return jsonb_build_object('ok', true, 'este', p_sesion = sid);
end $$;

-- G164 b ✏️ Ponerle nombre a uno de MIS equipos ("Caja del local"). Vacío = vuelve al automático ("Chrome · Android").
create or replace function public.cfx_equipo_nombrar(p_sesion uuid, p_nombre text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); nom text := left(nullif(trim(regexp_replace(coalesce(p_nombre, ''), '[<>\r\n\t]', '', 'g')), ''), 40); d text;
begin
  if u is null then return jsonb_build_object('error', 'Inicia sesión'); end if;
  select dispositivo into d from public.cfx_equipos where sesion = p_sesion and usuario = u and cerrado is null;
  if d is null then return jsonb_build_object('error', 'Ese equipo ya no está abierto'); end if;
  update public.cfx_equipos set propio = nom where usuario = u and dispositivo = d;  -- también sus sesiones viejas: el nombre sigue al equipo
  return jsonb_build_object('ok', true, 'nombre', nom);
end $$;
-- G164 b 📱 Para la tarjeta "Más equipos" (🧩 Módulos y Mis equipos): cuántos tiene, cuántos compró y a qué precio (con su descuento Premium).
create or replace function public.cfx_equipos_venta() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); n uuid; c jsonb := public.cfx_equipos_conf(); v jsonb := public.cfx_venta(); m public.cfx_modulos_negocio; d int := 0; dp int; pre boolean := false; t int;
begin
  if u is null then return jsonb_build_object('error', 'Inicia sesión'); end if;
  begin n := public.cfx_negocio_cuenta(u); exception when others then n := null; end;
  t := public.cfx_sesion_tope(u);
  if n is null or t is null or cardinality(public.cfx_modulos_de_app()) = 0 then return jsonb_build_object('venta', false, 'tope', t); end if;  -- clientes (no pagan), administrador (sin tope) y CM (sin módulos)
  pre := public.cfx_negocio_premium(n);
  dp := greatest(0, least(90, coalesce((v ->> 'descuento_premium')::int, 0)));
  if pre then d := dp; end if;
  select * into m from public.cfx_modulos_negocio where negocio = n and modulo = 'equipos' and hasta > now();
  return jsonb_build_object('venta', public.cfx_equipos_venta_on(), 'dueno', public.cfx_negocio_dueno(n) = u, 'tope', t, 'base', (c ->> 'tope')::int,
    'extra', case when m.negocio is not null then coalesce(m.cantidad, (c ->> 'extra')::int) else 0 end, 'hasta', m.hasta, 'origen', m.origen,
    'lista', public.cfx_equipos_precio(), 'precio', round(public.cfx_equipos_precio() * (100 - d) / 100.0)::int, 'descuento', d, 'premium', pre,
    'descuento_pro', case when pre then 0 else dp end, 'anual_meses', greatest(1, least(12, coalesce((v ->> 'anual_meses')::int, 10))), 'max', 20,
    'abiertos', (select count(*) from public.cfx_equipos where usuario = u and cerrado is null and pendiente is null));
end $$;

-- CM → Control → 📱 Equipos: tope de la app y cuántos suma el extra.
create or replace function public.cfx_equipos_conf_admin() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform public.cfx_es_admin();
  return public.cfx_equipos_conf() || jsonb_build_object('cuentas', (select count(distinct usuario) from public.cfx_equipos where cerrado is null),
    'abiertos', (select count(*) from public.cfx_equipos where cerrado is null),
    'extras', (select count(*) from public.cfx_modulos_negocio where modulo = 'equipos' and hasta > now()),
    'vendidos', (select coalesce(sum(coalesce(cantidad, 0)), 0) from public.cfx_modulos_negocio where modulo = 'equipos' and hasta > now() and origen = 'pago'));
end $$;
-- G164 b: + precio por equipo extra al mes y si se vende (null = deja lo que había).
drop function if exists public.cfx_equipos_guardar(int, int);
create or replace function public.cfx_equipos_guardar(p_tope int, p_extra int, p_precio int default null, p_venta boolean default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c jsonb := public.cfx_equipos_conf(); pr int := coalesce(p_precio, (public.cfx_equipos_conf() ->> 'precio')::int); ve boolean := coalesce(p_venta, (public.cfx_equipos_conf() ->> 'venta')::boolean);
begin
  perform public.cfx_es_admin();
  if coalesce(p_tope, 0) not between 1 and 20 or coalesce(p_extra, -1) not between 0 and 20 then return jsonb_build_object('error', 'Tope de 1 a 20 y extra de 0 a 20'); end if;
  if pr not between 0 and 1000000 then return jsonb_build_object('error', 'Precio por equipo de $0 a $1.000.000'); end if;
  insert into public.cfx_config (clave, valor) values ('equipos', jsonb_build_object('tope', p_tope, 'extra', p_extra, 'precio', pr, 'venta', ve))
  on conflict (clave) do update set valor = excluded.valor;
  begin perform public.cfx_anotar('equipos', 'tope ' || p_tope || ' + extra ' || p_extra || ' · $' || pr || ' por equipo' || case when ve then '' else ' (venta apagada)' end); exception when others then null; end;
  return public.cfx_equipos_conf_admin();
end $$;
-- ➕ Equipos extra a una cuenta por su correo (p_dias = 0 los quita). Queda como el módulo 'equipos' de su negocio.
create or replace function public.cfx_equipos_dar(p_email text, p_dias int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid; n uuid;
begin
  perform public.cfx_es_admin();
  select id into u from auth.users where lower(email) = lower(trim(coalesce(p_email, '')));
  if u is null then return jsonb_build_object('error', 'No hay una cuenta con ese correo en esta app'); end if;
  if coalesce(p_dias, -1) not between 0 and 3660 then return jsonb_build_object('error', 'De 0 a 3660 días'); end if;
  begin n := public.cfx_negocio_cuenta(u); exception when others then n := null; end;
  n := coalesce(n, u);
  if p_dias = 0 then delete from public.cfx_modulos_negocio where negocio = n and modulo = 'equipos';
  else insert into public.cfx_modulos_negocio as m (negocio, modulo, hasta, origen) values (n, 'equipos', now() + make_interval(days => p_dias), 'regalo')
       on conflict (negocio, modulo) do update set hasta = greatest(m.hasta, now()) + make_interval(days => p_dias), avisado = null; end if;
  begin perform public.cfx_anotar('equipos', case when p_dias = 0 then 'quitó extra a ' else 'dio ' || p_dias || ' días de extra a ' end || lower(trim(p_email))); exception when others then null; end;
  return public.cfx_equipos_conf_admin() || jsonb_build_object('ok', true);
end $$;

revoke all on function public.cfx_equipos_conf(), public.cfx_equipos_admin(), public.cfx_sesion_tope(uuid), public.cfx_equipo_cortar(uuid), public.cfx_equipos_limpiar(uuid),
  public.cfx_equipos_lista(uuid, uuid), public.cfx_equipo_sid(), public.cfx_equipos_sumar(uuid, int, int, text) from public, anon, authenticated;
revoke all on function public.cfx_equipo_registrar(text, text), public.cfx_equipos_mios(), public.cfx_equipo_cerrar(uuid), public.cfx_equipos_conf_admin(),
  public.cfx_equipos_guardar(int, int, int, boolean), public.cfx_equipos_dar(text, int), public.cfx_equipo_nombrar(uuid, text), public.cfx_equipos_venta() from public, anon;
grant execute on function public.cfx_equipo_registrar(text, text), public.cfx_equipos_mios(), public.cfx_equipo_cerrar(uuid), public.cfx_equipos_conf_admin(),
  public.cfx_equipos_guardar(int, int, int, boolean), public.cfx_equipos_dar(text, int), public.cfx_equipo_nombrar(uuid, text), public.cfx_equipos_venta() to authenticated;
do $$
begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-equipos';
  perform cron.schedule('cfx-equipos', '*/10 * * * *', 'select public.cfx_equipos_limpiar(null)');
exception when others then
  raise notice 'Limpieza de equipos no programada (%).', sqlerrm;
end $$;

-- ---------------------------------------------------------------------
-- G198 #20 💵 CAJA UNIVERSAL (módulo 'cierre_caja': Billetera, Despega, BiciTaller, Estaciona y Barbería; UI: nucleo/cierre.js = CFX_CIERRE).
--   🔓 Abrir caja (con cuánto efectivo partes) → se vende → 🔒 Cerrar caja (cuentas el efectivo: cuadra, sobra o falta) → 🔓 abrir otra vez.
--   Una sola caja abierta por negocio (índice parcial). Cuenta desde el último cierre (o desde las 00:00 de hoy si fue antes):
--   si olvidaste abrir, lo vendido en el día igual entra. Lo que se cierra queda en el historial (nada se borra).
--   Ganchos opcionales de la app (to_regprocedure):
--     cfx_caja_efectivo_app(negocio uuid, desde timestamptz, hasta timestamptz) jsonb → { ventas, abonos, gastos, otros, otros_gastos }
--        (efectivo que entró/salió en ese rango, calculado en la base). Sin gancho: lo manda la app (Despega: Caja guarda sus ventas
--        en el teléfono) o se escribe a mano.
--     cfx_caja_puede_app(negocio uuid) boolean → candado propio del módulo (sin gancho: cfx_modulo_de('cierre_caja')).
-- ---------------------------------------------------------------------
create table if not exists public.cfx_caja_turnos (
  id uuid primary key default gen_random_uuid(),
  negocio uuid not null,
  abierta timestamptz not null default now(),   -- cuándo se tocó 🔓 Abrir
  desde timestamptz not null default now(),     -- desde cuándo cuenta lo vendido (último cierre o 00:00 de hoy)
  abrio uuid,
  inicial int not null default 0 check (inicial between 0 and 99999999),
  cerrada timestamptz,
  cerro uuid,
  mov jsonb not null default '{}',
  esperado int,
  contado int check (contado is null or contado between 0 and 99999999),
  diferencia int,
  retiro int not null default 0 check (retiro between 0 and 99999999),
  nota text not null default '' check (char_length(nota) <= 200),
  legado text unique                            -- Billetera: 'cierre:<id>' de cierres_caja (G104), migrado sin perder nada
);
create unique index if not exists cfx_caja_turnos_abierta on public.cfx_caja_turnos (negocio) where cerrada is null;
create index if not exists cfx_caja_turnos_neg on public.cfx_caja_turnos (negocio, abierta desc);
alter table public.cfx_caja_turnos enable row level security;
revoke all on public.cfx_caja_turnos from anon, authenticated;

create or replace function public._cfx_caja_neg() returns uuid
language sql stable security definer set search_path = '' as $$ select public.cfx_negocio_cuenta(auth.uid()) $$;
create or replace function public.cfx_caja_puede(n uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r boolean;
begin
  if n is null then return false; end if;
  if to_regprocedure('public.cfx_caja_puede_app(uuid)') is not null then
    execute 'select public.cfx_caja_puede_app($1)' into r using n; return coalesce(r, false);
  end if;
  return public.cfx_modulo_de('cierre_caja', n);
end $$;
-- Montos de la pantalla: enteros de 0 a 99.999.999 (lo demás = 0).
create or replace function public._cfx_caja_int(v jsonb, k text) returns int
language sql immutable set search_path = '' as $$
  select case when jsonb_typeof(v -> k) = 'number' then greatest(0, least(99999999, round((v ->> k)::numeric)::int)) else 0 end
$$;
-- Efectivo del rango: el gancho de la app manda; sin gancho, lo que trae la pantalla (fuente 'app' o 'mano').
create or replace function public._cfx_caja_mov(n uuid, d timestamptz, h timestamptz, p jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  if to_regprocedure('public.cfx_caja_efectivo_app(uuid, timestamptz, timestamptz)') is not null then
    execute 'select public.cfx_caja_efectivo_app($1, $2, $3)' into r using n, d, h;
    r := coalesce(r, '{}');
    return jsonb_build_object('fuente', 'base', 'ventas', public._cfx_caja_int(r, 'ventas'), 'abonos', public._cfx_caja_int(r, 'abonos'),
      'gastos', public._cfx_caja_int(r, 'gastos'), 'otros', public._cfx_caja_int(r, 'otros'), 'otros_gastos', public._cfx_caja_int(r, 'otros_gastos'));
  end if;
  p := case when jsonb_typeof(p) = 'object' then p else '{}' end;
  return jsonb_build_object('fuente', case when p ->> 'fuente' = 'app' then 'app' else 'mano' end, 'ventas', public._cfx_caja_int(p, 'ventas'),
    'abonos', public._cfx_caja_int(p, 'abonos'), 'gastos', public._cfx_caja_int(p, 'gastos'), 'otros', public._cfx_caja_int(p, 'otros'),
    'otros_gastos', public._cfx_caja_int(p, 'otros_gastos'));
end $$;
create or replace function public._cfx_caja_json(t public.cfx_caja_turnos) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', t.id, 'abierta', t.abierta, 'desde', t.desde, 'inicial', t.inicial, 'cerrada', t.cerrada, 'mov', t.mov,
    'esperado', t.esperado, 'contado', t.contado, 'diferencia', t.diferencia, 'retiro', t.retiro, 'nota', t.nota,
    'dia', (coalesce(t.cerrada, t.abierta) at time zone 'America/Santiago')::date, 'legado', t.legado is not null)
$$;
-- Desde cuándo cuenta una caja que se abre ahora: el último cierre o las 00:00 de hoy (lo que sea más tarde).
create or replace function public._cfx_caja_desde(n uuid) returns timestamptz
language sql stable security definer set search_path = '' as $$
  select greatest(((now() at time zone 'America/Santiago')::date)::timestamp at time zone 'America/Santiago',
    coalesce((select max(cerrada) from public.cfx_caja_turnos where negocio = n), '-infinity'::timestamptz))
$$;

-- Estado: { puede, auto (la base calcula el efectivo), abierta (con mov y esperado al momento), sugerido, historial[30] }.
-- p_mov = lo que la pantalla sabe del efectivo de la caja abierta (solo si la app no tiene gancho).
create or replace function public.cfx_caja_estado(p_mov jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public._cfx_caja_neg(); t public.cfx_caja_turnos; m jsonb; ult public.cfx_caja_turnos;
begin
  if n is null then return jsonb_build_object('ok', false, 'error', 'Inicia sesión con tu negocio'); end if;
  if not public.cfx_caja_puede(n) then return jsonb_build_object('ok', true, 'puede', false); end if;
  select * into t from public.cfx_caja_turnos where negocio = n and cerrada is null;
  select * into ult from public.cfx_caja_turnos where negocio = n and cerrada is not null order by cerrada desc limit 1;
  if t.id is not null then m := public._cfx_caja_mov(n, t.desde, now(), p_mov); end if;
  return jsonb_build_object('ok', true, 'puede', true,
    'auto', to_regprocedure('public.cfx_caja_efectivo_app(uuid, timestamptz, timestamptz)') is not null,
    'abierta', case when t.id is null then null else public._cfx_caja_json(t) || jsonb_build_object('mov', m,
      'esperado', t.inicial + (m ->> 'ventas')::int + (m ->> 'abonos')::int - (m ->> 'gastos')::int) end,
    'desde', case when t.id is null then public._cfx_caja_desde(n) end,
    'sugerido', coalesce(greatest(0, ult.contado - coalesce(ult.retiro, 0)), 0),
    'ultima', case when ult.id is null then null else public._cfx_caja_json(ult) end,
    'historial', coalesce((select jsonb_agg(public._cfx_caja_json(h) order by h.cerrada desc) from
      (select * from public.cfx_caja_turnos where negocio = n and cerrada is not null order by cerrada desc limit 30) h), '[]'));
end $$;

-- 🔓 Abrir caja. Si ya hay una abierta, la devuelve (no se abren dos).
create or replace function public.cfx_caja_abrir(p_inicial int, p_nota text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public._cfx_caja_neg(); t public.cfx_caja_turnos;
begin
  if n is null then return jsonb_build_object('ok', false, 'error', 'Inicia sesión con tu negocio'); end if;
  if not public.cfx_caja_puede(n) then return jsonb_build_object('ok', false, 'error', 'El módulo 💵 Caja no está activo'); end if;
  if coalesce(p_inicial, -1) not between 0 and 99999999 then return jsonb_build_object('ok', false, 'error', 'Escribe con cuánto efectivo partes (0 si nada)'); end if;
  select * into t from public.cfx_caja_turnos where negocio = n and cerrada is null;
  if t.id is not null then return jsonb_build_object('ok', true, 'ya', true, 'turno', public._cfx_caja_json(t)); end if;
  begin
    insert into public.cfx_caja_turnos (negocio, desde, abrio, inicial, nota)
    values (n, public._cfx_caja_desde(n), auth.uid(), p_inicial, left(coalesce(p_nota, ''), 200)) returning * into t;
  exception when unique_violation then
    select * into t from public.cfx_caja_turnos where negocio = n and cerrada is null;
    return jsonb_build_object('ok', true, 'ya', true, 'turno', public._cfx_caja_json(t));
  end;
  return jsonb_build_object('ok', true, 'turno', public._cfx_caja_json(t));
end $$;

-- 🔒 Cerrar caja: el esperado lo calcula la base (gancho) o sale de p_mov; queda la diferencia. Después se puede abrir otra.
create or replace function public.cfx_caja_cerrar(p_contado int, p_retiro int default 0, p_nota text default '', p_mov jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public._cfx_caja_neg(); t public.cfx_caja_turnos; m jsonb; esp int; d uuid;
begin
  if n is null then return jsonb_build_object('ok', false, 'error', 'Inicia sesión con tu negocio'); end if;
  if not public.cfx_caja_puede(n) then return jsonb_build_object('ok', false, 'error', 'El módulo 💵 Caja no está activo'); end if;
  if coalesce(p_contado, -1) not between 0 and 99999999 then return jsonb_build_object('ok', false, 'error', 'Escribe cuánto efectivo contaste'); end if;
  if coalesce(p_retiro, 0) not between 0 and p_contado then return jsonb_build_object('ok', false, 'error', 'Lo que sacaste no puede ser más que lo que contaste'); end if;
  select * into t from public.cfx_caja_turnos where negocio = n and cerrada is null for update;
  if t.id is null then return jsonb_build_object('ok', false, 'error', 'La caja ya está cerrada: ábrela para empezar otra'); end if;
  m := public._cfx_caja_mov(n, t.desde, now(), p_mov);
  esp := t.inicial + (m ->> 'ventas')::int + (m ->> 'abonos')::int - (m ->> 'gastos')::int;
  update public.cfx_caja_turnos set cerrada = now(), cerro = auth.uid(), mov = m, esperado = esp, contado = p_contado,
    diferencia = p_contado - esp, retiro = coalesce(p_retiro, 0), nota = left(coalesce(nullif(trim(coalesce(p_nota, '')), ''), t.nota), 200)
  where id = t.id returning * into t;
  d := public.cfx_negocio_dueno(n);
  if t.diferencia <> 0 and d is distinct from auth.uid() and to_regprocedure('public.cfx_avisar(uuid, text, text)') is not null then
    begin
      execute 'select public.cfx_avisar($1, $2, $3)' using d, '💵 Cierre de caja con diferencia',
        case when t.diferencia > 0 then 'Sobran $' else 'Faltan $' end || to_char(abs(t.diferencia), 'FM999G999G999');
    exception when others then null; end;
  end if;
  return jsonb_build_object('ok', true, 'turno', public._cfx_caja_json(t));
end $$;

-- ↩️ Reabrir la última caja cerrada (te equivocaste al contar): solo si no hay otra abierta y se cerró hace menos de 24 horas.
create or replace function public.cfx_caja_reabrir() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public._cfx_caja_neg(); t public.cfx_caja_turnos;
begin
  if n is null or not public.cfx_caja_puede(n) then return jsonb_build_object('ok', false, 'error', 'El módulo 💵 Caja no está activo'); end if;
  if exists (select 1 from public.cfx_caja_turnos where negocio = n and cerrada is null) then return jsonb_build_object('ok', false, 'error', 'Ya hay una caja abierta'); end if;
  select * into t from public.cfx_caja_turnos where negocio = n and cerrada is not null and legado is null order by cerrada desc limit 1 for update;
  if t.id is null or t.cerrada < now() - interval '24 hours' then return jsonb_build_object('ok', false, 'error', 'Solo se puede reabrir la última, el mismo día'); end if;
  update public.cfx_caja_turnos set cerrada = null, cerro = null, esperado = null, contado = null, diferencia = null, retiro = 0 where id = t.id returning * into t;
  return jsonb_build_object('ok', true, 'turno', public._cfx_caja_json(t));
end $$;
revoke all on function public._cfx_caja_neg(), public.cfx_caja_puede(uuid), public._cfx_caja_mov(uuid, timestamptz, timestamptz, jsonb),
  public._cfx_caja_json(public.cfx_caja_turnos), public._cfx_caja_desde(uuid), public._cfx_caja_int(jsonb, text) from public, anon, authenticated;
revoke all on function public.cfx_caja_estado(jsonb), public.cfx_caja_abrir(int, text), public.cfx_caja_cerrar(int, int, text, jsonb), public.cfx_caja_reabrir() from public, anon;
grant execute on function public.cfx_caja_estado(jsonb), public.cfx_caja_abrir(int, text), public.cfx_caja_cerrar(int, int, text, jsonb), public.cfx_caja_reabrir() to authenticated;
-- <<< CFX núcleo

-- G95 🎁 Prueba por botón: quien ya tuvo su prueba (o el regalo al crear la barbería) queda anotado por correo (no se borra).
insert into public.cfx_pruebas_usadas (hash, item)
select public.cfx_hash_correo(p.email), 'pro' from public.profiles p where p.trial_used and nullif(btrim(p.email), '') is not null
on conflict do nothing;

-- ---------- VERSIÓN 2.79 · G39 🧩 módulos + R1 ⏰ Premium con fecha (se puede volver a correr) ----------
-- Ganchos del núcleo (modulos_venta.sql): el negocio es la barbería (su dueño); el barbero cuenta como su barbería; el cliente no es negocio.
create or replace function public.cfx_negocio_de_cuenta(u uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select case when p.role = 'owner' then p.id when p.role = 'barber' then (select b.owner_id from public.barberias b where b.id = p.barberia_id) end
  from public.profiles p where p.id = u and not p.suspended
$$;
create or replace function public.cfx_es_premium(n uuid) returns boolean
language sql stable security definer set search_path = '' as $$ select public.is_premium(n) $$;
create or replace function public.cfx_modulos_app() returns text[]
language sql immutable as $$ select array['recordatorios', 'sellos', 'campanas'] || public.bar_nuevos() $$;
-- G53: el Premium de la barbería trae incluidos los 3 primeros (no se le quita nada a quien ya paga); los nuevos se compran aparte (-20 %).
create or replace function public.cfx_modulo_plan_app(p_modulo text, n uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_modulo in ('recordatorios', 'sellos', 'campanas') and public.is_premium(n)
$$;
revoke all on function public.cfx_negocio_de_cuenta(uuid), public.cfx_es_premium(uuid), public.cfx_modulos_app(), public.cfx_modulo_plan_app(text, uuid) from public, anon, authenticated;
-- G141 a 🔗 Mis redes (núcleo redes.sql): la llave pública es el código de la barbería (/b/?b=); el negocio es su dueño.
create or replace function public.cfx_redes_llave_app(p_llave text) returns uuid
language sql stable security definer set search_path = '' as $$
  select b.owner_id from public.barberias b where b.codigo = lower(trim(coalesce(p_llave, '')))
$$;
revoke all on function public.cfx_redes_llave_app(text) from public, anon, authenticated;
-- G144 d 💬 WhatsApp del registro → pasa solo a 📱 Mis redes (núcleo cfx_redes_wa).
create or replace function public.cfx_whatsapp_app(p_negocio uuid) returns text
language sql stable security definer set search_path = '' as $$
  select nullif(trim(b.whatsapp), '') from public.barberias b where b.owner_id = p_negocio
  order by (b.id = (select p.barberia_id from public.profiles p where p.id = p_negocio)) desc limit 1
$$;
revoke all on function public.cfx_whatsapp_app(uuid) from public, anon, authenticated;
-- Packs de Barbería (los del núcleo son de la tienda y aquí saldrían más caros que sueltos). Solo si siguen los de fábrica:
-- si Josué ya los cambió en el Centro de Mando, no se tocan.
update public.cfx_config set valor = jsonb_set(valor, '{packs}', jsonb_build_object(
    'basico',   jsonb_build_object('nombre', '🌱 Básico', 'detalle', 'Que tus clientes no falten y vuelvan', 'precio', 1490, 'modulos', jsonb_build_array('recordatorios', 'sellos')),
    'completo', jsonb_build_object('nombre', '💎 Completo', 'detalle', 'Recordatorios, sellos y campañas', 'precio', 1990, 'destacado', true, 'modulos', '*')))
where clave = 'modulos_venta' and valor #>> '{packs,crecer,modulos,4}' = 'carrito';
-- G53: el Completo ahora trae también los módulos nuevos (⏳ ⭐ …): texto y precio nuevos, solo si sigue el de fábrica.
update public.cfx_config set valor = jsonb_set(jsonb_set(valor, '{packs,completo,detalle}', '"Todos los módulos, también los nuevos"'), '{packs,completo,precio}', '2990')
where clave = 'modulos_venta' and valor #>> '{packs,completo,detalle}' = 'Recordatorios, sellos y campañas' and valor #>> '{packs,completo,precio}' = '1990';
-- G112 b: 3 packs iguales en todas las apps (🌱 Básico · ⭐ Normal · 💎 Completo). Solo si siguen los de fábrica.
update public.cfx_config set valor = jsonb_set(jsonb_set(valor, '{packs,completo,destacado}', 'false'), '{packs,crecer}',
    jsonb_build_object('nombre', '⭐ Normal', 'detalle', 'Que no falten, vuelvan y te recomienden', 'precio', 2490, 'destacado', true,
                       'modulos', jsonb_build_array('recordatorios', 'sellos', 'campanas', 'antifalta', 'espera', 'resenas')))
where clave = 'modulos_venta' and valor #> '{packs,crecer}' is null and valor #>> '{packs,basico,detalle}' = 'Que tus clientes no falten y vuelvan';
-- G112 d: 🎬 Estudio de contenido entra al ⭐ Normal (el 💎 Completo ya trae todos). Solo si sigue el de fábrica.
update public.cfx_config set valor = jsonb_set(valor, '{packs,crecer,modulos}', (valor #> '{packs,crecer,modulos}') || '["estudio"]')
where clave = 'modulos_venta' and valor #> '{packs,crecer,modulos}' = '["recordatorios", "sellos", "campanas", "antifalta", "espera", "resenas"]'::jsonb;

-- R1 (G25): todo Premium tiene fecha de término (mensual 30 días, regalo los días que se den) y se corta solo al vencer;
-- nunca queda "permanente" (solo el administrador).
create or replace function public.premium_con_fecha() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.plan = 'premium' and new.premium_until is null and new.role <> 'admin' then new.premium_until := now() + interval '30 days'; end if;
  return new;
end $$;
revoke all on function public.premium_con_fecha() from public, anon, authenticated;
drop trigger if exists profiles_vence on public.profiles;
create trigger profiles_vence before insert or update of plan, premium_until, role on public.profiles for each row execute function public.premium_con_fecha();
update public.profiles set premium_until = now() + interval '30 days' where plan = 'premium' and premium_until is null and role <> 'admin';

-- Instalación nueva (sin versión liberada aún): queda liberada la de este archivo.
insert into public.app_settings (key, value) values ('version_liberada', public.db_version()) on conflict (key) do nothing;

-- =====================================================================
-- Actualización automática (núcleo CodeFix): cada 10 minutos la base revisa GitHub (rama main).
--   · Si hay una base nueva (version.json), descarga y ejecuta este mismo instalar.sql (no borra datos).
--   · La app la liberas tú cuando la pruebes (Admin → Versión → Liberar, o desde el Centro de Mando).
--   Si algo falla no cambia nada y lo reintenta en la siguiente vuelta. Hay que correr este archivo UNA vez.
-- =====================================================================
create or replace function public.auto_actualizar() returns text
language plpgsql security definer set search_path = '' as $f$
declare
  base constant text := 'https://raw.githubusercontent.com/CodeFixService/Barberia/main/';
  marca text := '?t=' || extract(epoch from now())::bigint; j jsonb; v_bd text; v_app text; codigo text; lib text;
  re constant text := '^[0-9]+(\.[0-9]+)*$';
begin
  execute 'select content from extensions.http_get($1)' into codigo using base || 'version.json' || marca;
  j := codigo::jsonb; v_bd := coalesce(j ->> 'bd', j ->> 'version'); v_app := j ->> 'version';
  if v_bd ~ re and coalesce((public.db_version())::text, '0') ~ re and string_to_array(v_bd, '.')::int[] > string_to_array(coalesce((public.db_version())::text, '0'), '.')::int[] then
    execute 'select content from extensions.http_get($1)' into codigo using base || 'supabase/instalar.sql' || marca;
    if codigo is null or length(codigo) < 1000 then return 'instalar.sql no disponible'; end if;
    execute codigo;
    return 'base actualizada a ' || (public.db_version())::text;
  end if;
  return 'al día';
exception when others then
  return 'sin cambios: ' || sqlerrm;
end $f$;
revoke execute on function public.auto_actualizar() from public, anon, authenticated;
do $$
begin
  create extension if not exists http with schema extensions;
  perform cron.unschedule(jobid) from cron.job where jobname = 'cfx-auto';
  perform cron.schedule('cfx-auto', '*/10 * * * *', 'select public.auto_actualizar()');
exception when others then
  raise notice 'Actualización automática no activada (%). Activa pg_cron en Supabase y vuelve a correr este archivo.', sqlerrm;
end $$;

-- G65 🏭 De fábrica: la barbería nueva ya trae los cortes y servicios más pedidos, por categoría (solo ajusta precios).
-- FREE opera completo (G39) → 40 servicios (antes 8). Solo si seguía el valor de fábrica.
update public.planes set free = 40 where grupo = 'barberia' and clave = 'servicios' and free = 8;

create or replace function public.bar_fabrica_agregar(b uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare lim int := 40; n int; agregados int := 0; x record; v_rubro text;
begin
  select greatest(free, 40) into lim from public.planes where grupo = 'barberia' and clave = 'servicios';
  select count(*) into n from public.servicios where barberia_id = b;
  select coalesce(rubro, 'barberia') into v_rubro from public.barberias where id = b;
  if v_rubro = 'spa' then
    -- 🌿 Spa: 35 servicios por categoría (precios CLP de referencia; el dueño los ajusta).
    for x in select * from (values
      (1, 'Masaje de relajación', 30000, 60, 'Masajes', 'Cuerpo completo con aceite tibio, presión suave.'),
      (2, 'Masaje descontracturante', 35000, 60, 'Masajes', 'Espalda, cuello y hombros con presión firme.'),
      (3, 'Masaje con piedras calientes', 40000, 75, 'Masajes', 'Piedras volcánicas tibias que relajan en profundidad.'),
      (4, 'Masaje deportivo', 35000, 60, 'Masajes', 'Para antes o después de entrenar; alivia la carga muscular.'),
      (5, 'Masaje de espalda (30 min)', 20000, 30, 'Masajes', 'Express para espalda y cuello.'),
      (6, 'Masaje prenatal', 35000, 60, 'Masajes', 'Desde el 2.º trimestre, de lado y con cojines.'),
      (7, 'Masaje en pareja', 60000, 60, 'Masajes', 'Dos camillas en la misma sala.'),
      (8, 'Reflexología podal', 25000, 45, 'Terapias', 'Presión en puntos reflejos de los pies.'),
      (9, 'Drenaje linfático manual', 35000, 60, 'Terapias', 'Ayuda a bajar la retención de líquidos.'),
      (10, 'Aromaterapia', 32000, 60, 'Terapias', 'Masaje suave con aceites esenciales.'),
      (11, 'Reiki', 25000, 45, 'Terapias', 'Terapia energética para el estrés.'),
      (12, 'Limpieza facial profunda', 30000, 60, 'Faciales y estética', 'Extracción, mascarilla e hidratación.'),
      (13, 'Facial hidratante', 28000, 50, 'Faciales y estética', 'Para piel seca o deshidratada.'),
      (14, 'Peeling químico', 40000, 45, 'Faciales y estética', 'Renueva la piel y empareja el tono.'),
      (15, 'Microdermoabrasión', 35000, 45, 'Faciales y estética', 'Exfoliación con punta de diamante.'),
      (16, 'Facial antiedad', 38000, 60, 'Faciales y estética', 'Reafirma y suaviza líneas de expresión.'),
      (17, 'Exfoliación corporal', 30000, 45, 'Corporal', 'Con sales o azúcar e hidratación final.'),
      (18, 'Envoltura corporal', 35000, 60, 'Corporal', 'Con arcilla, algas o chocolate.'),
      (19, 'Masaje reductor', 30000, 50, 'Corporal', 'Masaje modelador en abdomen, piernas o brazos.'),
      (20, 'Depilación con cera: piernas completas', 18000, 45, 'Depilación', 'Cera tibia.'),
      (21, 'Depilación con cera: axilas', 6000, 15, 'Depilación', 'Cera tibia.'),
      (22, 'Depilación con cera: rebaje', 12000, 30, 'Depilación', 'Bikini o rebaje completo.'),
      (23, 'Depilación de rostro (bozo y mentón)', 6000, 15, 'Depilación', 'Con cera o hilo.'),
      (24, 'Manicure tradicional', 10000, 40, 'Uñas', 'Limado, cutícula y esmalte.'),
      (25, 'Manicure permanente', 18000, 60, 'Uñas', 'Esmaltado semipermanente que dura 2-3 semanas.'),
      (26, 'Pedicure spa', 20000, 60, 'Uñas', 'Remojo, exfoliación, masaje y esmalte.'),
      (27, 'Uñas acrílicas', 30000, 90, 'Uñas', 'Set completo con diseño simple.'),
      (28, 'Lifting de pestañas', 25000, 60, 'Pestañas y cejas', 'Curvatura natural que dura 6-8 semanas.'),
      (29, 'Extensión de pestañas pelo a pelo', 35000, 120, 'Pestañas y cejas', 'Look natural.'),
      (30, 'Diseño y perfilado de cejas', 10000, 30, 'Pestañas y cejas', 'Con pinza o cera, según tu rostro.'),
      (31, 'Laminado de cejas', 22000, 45, 'Pestañas y cejas', 'Cejas peinadas y con volumen.'),
      (32, 'Podología clínica', 22000, 45, 'Podología', 'Corte de uñas, durezas y callosidades.'),
      (33, 'Maquillaje social', 30000, 60, 'Maquillaje', 'Para eventos, día o noche.'),
      (34, 'Día de spa (masaje + facial)', 55000, 120, 'Paquetes', 'Masaje de relajación + limpieza facial.'),
      (35, 'Paquete relax (masaje + pedicure)', 45000, 120, 'Paquetes', 'Masaje de relajación + pedicure spa.')
    ) as f(o, nombre, precio, minutos, cat, descr) order by o loop
      exit when n >= lim;
      if not exists (select 1 from public.servicios s where s.barberia_id = b and lower(s.nombre) = lower(x.nombre)) then
        insert into public.servicios (barberia_id, nombre, precio, duracion, categoria, descripcion, visible, orden)
        values (b, x.nombre, x.precio, x.minutos, x.cat, x.descr, true, x.o);
        n := n + 1; agregados := agregados + 1;
      end if;
    end loop;
    return agregados;
  end if;
  for x in select * from (values
    (1, 'Corte clásico', 10000, 30, 'Cortes', 'Tijera y máquina, terminación a navaja.'),
    (2, 'Degradado (fade)', 12000, 40, 'Cortes', 'Low, mid o high fade.'),
    (3, 'Skin fade', 13000, 45, 'Cortes', 'Degradado a piel con navaja.'),
    (4, 'Taper fade', 12000, 40, 'Cortes', 'Degradado solo en patillas y nuca.'),
    (5, 'Burst fade', 13000, 45, 'Cortes', 'Degradado en curva alrededor de la oreja.'),
    (6, 'Corte a tijera', 12000, 40, 'Cortes', 'Todo a tijera, ideal pelo largo o medio.'),
    (7, 'Buzz cut (rapado)', 8000, 20, 'Cortes', 'Rapado parejo a máquina.'),
    (8, 'Crop francés', 12000, 40, 'Cortes', 'Flequillo corto y texturizado.'),
    (9, 'Pompadour / Quiff', 13000, 45, 'Cortes', 'Volumen arriba con lados cortos.'),
    (10, 'Mullet', 13000, 45, 'Cortes', 'Corto adelante y largo atrás.'),
    (11, 'Corte + diseño', 15000, 50, 'Cortes', 'Corte con líneas o dibujo a navaja.'),
    (12, 'Arreglo de barba', 7000, 20, 'Barba', 'Perfilado y emparejado.'),
    (13, 'Barba con toalla caliente', 10000, 30, 'Barba', 'Afeitado de contornos a navaja con toalla caliente.'),
    (14, 'Afeitado clásico', 10000, 30, 'Barba', 'Afeitado completo a navaja.'),
    (15, 'Perfilado de barba', 5000, 15, 'Barba', 'Solo líneas y contorno.'),
    (16, 'Corte + barba', 16000, 50, 'Combos', 'El combo más pedido.'),
    (17, 'Corte + barba + cejas', 18000, 60, 'Combos', 'Servicio completo.'),
    (18, 'Corte + lavado', 13000, 40, 'Combos', 'Incluye lavado y peinado.'),
    (19, 'Corte niño', 8000, 30, 'Niños', 'Hasta 12 años.'),
    (20, 'Corte niño + diseño', 10000, 40, 'Niños', 'Con línea o dibujo.'),
    (21, 'Perfilado de cejas', 3000, 10, 'Extras', 'A navaja o pinza.'),
    (22, 'Lavado y peinado', 4000, 15, 'Extras', 'Con producto de terminación.'),
    (23, 'Mascarilla negra', 5000, 15, 'Extras', 'Limpieza facial de puntos negros.'),
    (24, 'Diseño / líneas', 3000, 10, 'Extras', 'Línea o dibujo a navaja.'),
    (25, 'Depilación de nariz y oídos', 3000, 10, 'Extras', 'Con cera.'),
    (26, 'Decoloración', 25000, 90, 'Color', 'Platinado o rubio.'),
    (27, 'Tinte de pelo', 18000, 60, 'Color', 'Color parejo.'),
    (28, 'Tinte de barba', 8000, 20, 'Color', 'Cubre canas o aviva el color.'),
    (29, 'Mechas / visos', 25000, 90, 'Color', 'Reflejos en la parte de arriba.'),
    (30, 'Permanente / rizos', 30000, 90, 'Color', 'Ondas o rizos que duran.'),
    (31, 'Alisado / keratina', 30000, 90, 'Color', 'Pelo liso y sin frizz.')
  ) as f(o, nombre, precio, minutos, cat, descr) order by o loop
    exit when n >= lim;
    if not exists (select 1 from public.servicios s where s.barberia_id = b and lower(s.nombre) = lower(x.nombre)) then
      insert into public.servicios (barberia_id, nombre, precio, duracion, categoria, descripcion, visible, orden)
      values (b, x.nombre, x.precio, x.minutos, x.cat, x.descr, true, x.o);
      n := n + 1; agregados := agregados + 1;
    end if;
  end loop;
  return agregados;
end $$;
revoke all on function public.bar_fabrica_agregar(uuid) from public, anon, authenticated;

create or replace function public.barberias_fabrica_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
begin perform public.bar_fabrica_agregar(new.id); return new; end $$;
drop trigger if exists barberias_fabrica on public.barberias;
create trigger barberias_fabrica after insert on public.barberias for each row execute function public.barberias_fabrica_tg();

-- El dueño trae de vuelta los que borró (Más → Servicios → ✨ De fábrica).
create or replace function public.servicios_fabrica() returns int
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño administra los servicios'; end if;
  return public.bar_fabrica_agregar(me.barberia_id);
end $$;
revoke all on function public.servicios_fabrica() from public, anon;
grant execute on function public.servicios_fabrica() to authenticated;

-- 🛍️ Productos típicos (módulo Productos): parten con stock 0 y el precio sugerido.
create or replace function public.productos_fabrica() returns int
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; n int := 0; x record; v_rubro text;
begin
  me := public.yo_activo();
  if me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  if not public.bar_tiene('productos', me.barberia_id) then raise exception 'Productos es un módulo 🧩: actívalo en Más → Módulos'; end if;
  select coalesce(rubro, 'barberia') into v_rubro from public.barberias where id = me.barberia_id;
  for x in select f.nombre, f.precio from (values
    ('spa', 'Aceite de masaje neutro', 12000), ('spa', 'Aceite esencial de lavanda', 8000), ('spa', 'Crema hidratante corporal', 14000),
    ('spa', 'Exfoliante corporal', 13000), ('spa', 'Sales de baño', 9000), ('spa', 'Vela aromática', 10000),
    ('spa', 'Sérum facial vitamina C', 22000), ('spa', 'Protector solar facial FPS 50', 16000), ('spa', 'Mascarilla facial hidratante', 9000),
    ('spa', 'Agua micelar', 10000), ('spa', 'Contorno de ojos', 18000), ('spa', 'Crema de manos', 7000),
    ('spa', 'Aceite para cutículas', 6000), ('spa', 'Esmalte de uñas', 6000), ('spa', 'Sérum de pestañas y cejas', 20000),
    ('barberia', 'Pomada mate', 12000), ('barberia', 'Pomada brillante', 12000), ('barberia', 'Cera para el pelo', 10000), ('barberia', 'Gel fijador', 6000),
    ('barberia', 'Polvo texturizador', 12000), ('barberia', 'Spray fijador', 9000), ('barberia', 'Aceite para barba', 12000), ('barberia', 'Bálsamo para barba', 12000), ('barberia', 'Shampoo para barba', 10000),
    ('barberia', 'Shampoo', 9000), ('barberia', 'Acondicionador', 9000), ('barberia', 'After shave', 10000), ('barberia', 'Peineta', 3000), ('barberia', 'Cepillo para barba', 8000), ('barberia', 'Minoxidil', 20000)) as f(r, nombre, precio) where f.r = v_rubro loop
    if (select count(*) from public.bar_productos where barberia_id = me.barberia_id) >= 100 then exit; end if;
    if not exists (select 1 from public.bar_productos p where p.barberia_id = me.barberia_id and lower(p.nombre) = lower(x.nombre)) then
      insert into public.bar_productos (barberia_id, nombre, precio, stock) values (me.barberia_id, x.nombre, x.precio, 0);
      n := n + 1;
    end if;
  end loop;
  return n;
end $$;
revoke all on function public.productos_fabrica() from public, anon;
grant execute on function public.productos_fabrica() to authenticated;

-- G92 🧾 Boleta SII del núcleo (nucleo/sql/boleta.sql): la da y la configura el dueño (es quien ve los montos de la Caja).
create or replace function public.cfx_boleta_negocio_app(p_dueno boolean) returns uuid
language sql stable security definer set search_path = '' as $$
  select me.barberia_id from public.yo_activo() me where me.role = 'owner' and me.barberia_id is not null
$$;
-- Boleta de un corte de la Caja (servicio + propina, montos desde la base). p_folio = N° anotado a mano (modo manual).
create or replace function public.bar_caja_boleta(p_id uuid, p_folio text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare n uuid := public.cfx_boleta_negocio_app(false); k public.caja;
begin
  if n is null then raise exception 'Solo el dueño da boleta'; end if;
  select * into k from public.caja where id = p_id and barberia_id = n;
  if k.id is null then raise exception 'Corte no encontrado'; end if;
  return public.cfx_boleta_crear(n, 'caja-' || k.id::text,
    jsonb_build_array(jsonb_build_object('nombre', k.servicio, 'cant', 1, 'subtotal', k.monto)) ||
      case when k.propina > 0 then jsonb_build_array(jsonb_build_object('nombre', 'Propina', 'cant', 1, 'subtotal', k.propina)) else '[]'::jsonb end,
    k.monto + coalesce(k.propina, 0), p_folio);
end $$;
-- Boleta ya emitida de un corte (para mostrarla y ponerla en el comprobante).
create or replace function public.bar_caja_boleta_ver(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('folio', b.folio, 'url', b.url) from public.cfx_boletas b
  where b.negocio_id = public.cfx_boleta_negocio_app(false) and b.ref = 'caja-' || p_id::text and b.folio is not null
$$;
revoke all on function public.cfx_boleta_negocio_app(boolean), public.bar_caja_boleta(uuid, text), public.bar_caja_boleta_ver(uuid) from public, anon;
grant execute on function public.bar_caja_boleta(uuid, text), public.bar_caja_boleta_ver(uuid) to authenticated;

-- Barberías que todavía no tienen ningún servicio: se les cargan una sola vez.
do $$ declare t record; begin
  for t in select id from public.barberias x where not exists (select 1 from public.servicios s where s.barberia_id = x.id) loop
    perform public.bar_fabrica_agregar(t.id);
  end loop;
end $$;

-- G96 b 📣 Promos en la app (módulo 'promos', núcleo anuncios.sql): sus clientes = quienes reservaron alguna vez en la barbería
-- (o la tienen como suya en el perfil). Lo ve el cliente al abrir la app, con el nombre de la barbería.
create or replace function public.cfx_promo_negocios_app(u uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((select jsonb_agg(jsonb_build_object('n', b.owner_id, 'nombre', b.nombre)) from public.barberias b
    where b.owner_id is not null and (exists (select 1 from public.reservas r where r.barberia_id = b.id and r.cliente_id = u)
      or exists (select 1 from public.profiles p where p.id = u and p.role = 'client' and p.barberia_id = b.id))), '[]')
$$;
revoke all on function public.cfx_promo_negocios_app(uuid) from public, anon, authenticated;

-- G98 ⚡ ABONO CON EL MERCADO PAGO DE LA BARBERÍA (núcleo mp_negocio.sql): el dueño lo conecta en Más → Links de pago.
-- El cliente toca "⚡ Pagar abono con Mercado Pago" en su reserva (/r/ o la app) → al confirmarlo la BASE con Mercado Pago, la hora queda AGENDADA sola.
-- G107: p_medio 'mp' | 'flow' (💳 Webpay con el Flow de la barbería); null = el que tenga.
drop function if exists public.reserva_mp_pagar(text, text);
create or replace function public.reserva_mp_pagar(p_token text, p_volver text, p_medio text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas := public.reserva_por_token(p_token); b public.barberias; x jsonb;
begin
  if r.estado <> 'esperando_abono' or r.expira_at < now() then return jsonb_build_object('ok', false, 'error', 'Esta reserva ya no espera abono'); end if;
  select * into b from public.barberias where id = r.barberia_id;
  x := public.cfx_mp_neg_cobro(b.owner_id, 'reserva:' || r.id, left('Abono ' || coalesce(b.nombre, 'barbería') || ' · ' || public.fecha_txt(r.inicio), 120),
                               r.abono, p_volver, r.expira_at, case when p_medio in ('mp', 'flow') then p_medio end);
  if (x ->> 'ok')::boolean then update public.reservas set mp_desde = coalesce(mp_desde, now()) where id = r.id; end if;
  return x;
end $$;
create or replace function public.reserva_mp_revisar(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.reservas := public.reserva_por_token(p_token);
begin
  if r.mp_desde is not null and r.estado = 'esperando_abono' then perform public.cfx_mp_neg_revisar('reserva:' || r.id); end if;
  return public.reserva_ver(p_token);
end $$;
-- Gancho del núcleo: Mercado Pago confirmó el abono. Si la hora ya se había liberado y otro la tomó → devolución pendiente (el dueño la ve).
create or replace function public.cfx_mp_neg_pagado_app(p_ref text, p_pago text, p_monto int) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.reservas; v_id uuid;
begin
  if p_ref !~ '^reserva:[0-9a-f-]{36}$' then return; end if;
  v_id := substr(p_ref, 9)::uuid;
  select * into r from public.reservas where reservas.id = v_id for update;
  if r.id is null or r.mp_pago is not null then return; end if;
  if r.estado = 'esperando_abono' or (r.estado = 'anulada' and r.motivo = 'No se abonó a tiempo') then
    begin
      update public.reservas set estado = 'agendada', pagado_con = 'link', mp_pago = p_pago, confirmada_at = now(), expira_at = null,
        anulada_at = null, motivo = null, comprobante_at = now() where reservas.id = r.id returning * into r;
      perform public.notificar_reserva(r);
      perform public.avisar(null, r.cliente_id, 'reserva', '✅ Tu hora quedó agendada', public.fecha_txt(r.inicio) || case when p_pago like 'flow:%' then ' · 💳 abono pagado con Webpay' else ' · ⚡ abono pagado con Mercado Pago' end, 'horas', r.id);
      return;
    exception when others then null;  -- la hora ya la tomó otra persona
    end;
  end if;
  update public.reservas set mp_pago = p_pago, pagado_con = coalesce(pagado_con, 'link'), abono_destino = 'devolucion', devolucion = 'pendiente'
  where reservas.id = r.id;
  perform public.avisar(null, (select owner_id from public.barberias where barberias.id = r.barberia_id), 'reserva', '⚡ Abono que llegó tarde',
    coalesce(r.cliente_nombre, 'Un cliente') || ' pagó ' || public.pesos(p_monto) || case when p_pago like 'flow:%' then ' por Webpay' else ' por Mercado Pago' end || ' cuando la hora ya estaba libre: devuélvelo.', 'agenda?r=' || r.id, r.id);
end $$;
revoke all on function public.cfx_mp_neg_pagado_app(text, text, int) from public, anon, authenticated;
revoke all on function public.reserva_mp_pagar(text, text, text), public.reserva_mp_revisar(text) from public;
grant execute on function public.reserva_mp_pagar(text, text, text), public.reserva_mp_revisar(text) to anon, authenticated;

-- G109 🔁⚡ MEMBRESÍA QUE SE PAGA SOLA: el cliente autoriza su tarjeta 1 vez en el Mercado Pago PROPIO de la barbería
--   (suscripción "preapproval", motor G106 del núcleo, ref 'memb:<id>'). Cada cobro aprobado → +1 mes + entra a la Caja.
-- La membresía del cliente que llama (por cuenta o por su teléfono).
create or replace function public._memb_mia(p_id uuid) returns public.bar_membresias
language plpgsql stable security definer set search_path = '' as $$
declare me public.profiles := public.yo_activo(); m public.bar_membresias;
begin
  select * into m from public.bar_membresias x where x.id = p_id and x.barberia_id = me.barberia_id and me.role = 'client'
    and (x.cliente_id = me.id or (x.cliente_id is null and length(x.tel) >= 8 and x.tel = public.tel_norm(me.telefono)));
  if m.id is null then raise exception 'Membresía no encontrada'; end if;
  return m;
end $$;
create or replace function public.membresia_mp_auto(p_id uuid, p_email text, p_volver text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := public.yo_activo(); m public.bar_membresias := public._memb_mia(p_id); hoy date := (now() at time zone public.tz())::date; dueno uuid;
begin
  if not public.bar_tiene('membresia', m.barberia_id) then raise exception 'Tu barbería ya no tiene membresías'; end if;
  if not m.activa then raise exception 'Tu membresía está pausada: habla con la barbería'; end if;
  if m.precio < 1 then raise exception 'Tu membresía no tiene precio: habla con la barbería'; end if;
  select owner_id into dueno from public.barberias where id = m.barberia_id;  -- el negocio del MP es el dueño
  if not public.cfx_mp_neg_mp(dueno) then raise exception 'La barbería no tiene ⚡ Mercado Pago conectado'; end if;
  if m.cliente_id is null then update public.bar_membresias set cliente_id = me.id where id = m.id; end if;
  -- Vigente → 1.er cobro 1 día antes de que venza; vencida → ahora.
  return public.cfx_mp_neg_suscribir(dueno, 'memb:' || m.id,
    left('Membresía ' || m.cortes || case when (select rubro from public.barberias where id = m.barberia_id) = 'spa' then ' sesiones/mes · ' else ' cortes/mes · ' end || coalesce((select nombre from public.barberias where id = m.barberia_id), ''), 120),
    m.precio, p_email, p_volver, case when m.hasta >= hoy then ((m.hasta - 1)::timestamp + interval '10 hours') at time zone public.tz() end);
end $$;
-- Al volver de MP (cliente) o al mirar (equipo de la barbería).
create or replace function public.membresia_mp_auto_revisar(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := public.yo_activo(); m public.bar_membresias;
begin
  if me.role = 'client' then m := public._memb_mia(p_id);
  else select * into m from public.bar_membresias where id = p_id and barberia_id = me.barberia_id and public.es_staff(me); end if;
  if m.id is null then raise exception 'Membresía no encontrada'; end if;
  perform public.cfx_mp_neg_sub_revisar_ref('memb:' || m.id);
  return public.cfx_mp_neg_sub_ver('memb:' || m.id);
end $$;
-- Apaga solo el pago automático (la membresía sigue; se cobra en la barbería como antes). Cliente o dueño.
create or replace function public.membresia_mp_auto_quitar(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := public.yo_activo(); m public.bar_membresias; dueno uuid;
begin
  if me.role = 'client' then m := public._memb_mia(p_id);
  elsif me.role = 'owner' then select * into m from public.bar_membresias where id = p_id and barberia_id = me.barberia_id; end if;
  if m.id is null then raise exception 'Membresía no encontrada'; end if;
  if not public.cfx_mp_neg_sub_cancelar('memb:' || m.id) then raise exception 'Mercado Pago no respondió. Intenta de nuevo'; end if;
  select owner_id into dueno from public.barberias where id = m.barberia_id;
  perform public.avisar(me.id, dueno, 'aviso', '⚡ Pago automático apagado', m.nombre || ' pagará su membresía en la barbería como antes', 'membresias');
  perform public.avisar(me.id, m.cliente_id, 'aviso', '⚡ Pago automático apagado', 'Tu membresía ya no se cobra sola a la tarjeta: págala en la barbería', 'inicio');
end $$;
-- Gancho del núcleo: evento de la suscripción ('activa' | 'cobro' | 'cancelada').
create or replace function public.cfx_mp_neg_sub_app(p_ref text, p_evento text, p_pago text, p_monto int) returns void
language plpgsql security definer set search_path = '' as $$
declare m public.bar_membresias; dueno uuid; plata text := public.pesos(p_monto); hoy date := (now() at time zone public.tz())::date;
begin
  if p_ref !~ '^memb:[0-9a-f-]{36}$' then return; end if;
  select * into m from public.bar_membresias where id = substr(p_ref, 6)::uuid for update;
  if m.id is null then perform public.cfx_mp_neg_sub_cancelar(p_ref); return; end if;
  select owner_id into dueno from public.barberias where id = m.barberia_id;
  if p_evento = 'activa' then
    perform public.avisar(null, dueno, 'aviso', '⚡ Membresía que se paga sola', m.nombre || ' paga ' || plata || ' cada mes a tu Mercado Pago, sin cobrarle a mano', 'membresias');
    perform public.avisar(null, m.cliente_id, 'aviso', '⚡ Listo: tu membresía se paga sola', 'Mercado Pago cobrará ' || plata || ' cada mes y tu membresía se renueva sin hacer nada', 'inicio');
    return;
  elsif p_evento = 'cancelada' then
    perform public.avisar(null, dueno, 'aviso', '⚡ Pago automático apagado', 'La membresía de ' || m.nombre || ' ya no se paga sola: cóbrala en la barbería', 'membresias');
    perform public.avisar(null, m.cliente_id, 'aviso', '⚡ Pago automático apagado', 'Tu membresía ya no se cobra sola a la tarjeta', 'inicio');
    return;
  elsif p_evento <> 'cobro' then return;
  end if;
  if not m.activa or not public.bar_tiene('membresia', m.barberia_id) then
    perform public.cfx_mp_neg_sub_cancelar(p_ref);
    perform public.avisar(null, dueno, 'aviso', '⚡ Pago automático recibido: revísalo', plata || ' de ' || m.nombre || ': su membresía está pausada, no se sumó el mes. Actívala o devuélvelo desde tu Mercado Pago', 'membresias');
    return;
  end if;
  update public.bar_membresias set hasta = (greatest(hasta, hoy - 1) + interval '1 month')::date where id = m.id returning * into m;
  insert into public.caja (barberia_id, barbero_id, servicio, monto, medio, cliente_id, cliente_nombre, nota, created_by)
  values (m.barberia_id, dueno, '🔁 Membresía ' || m.cortes || case when (select rubro from public.barberias where id = m.barberia_id) = 'spa' then ' sesiones' else ' cortes' end, p_monto, 'transferencia', m.cliente_id, m.nombre, '⚡ Pago automático Mercado Pago', dueno);
  perform public.avisar(null, dueno, 'aviso', '⚡ Membresía pagada sola', plata || ' de ' || m.nombre || ': sigue hasta el ' || to_char(m.hasta, 'DD-MM') || '. Ya está en la caja', 'membresias');
  perform public.avisar(null, m.cliente_id, 'aviso', '✅ Membresía pagada', plata || ' cobrados a tu tarjeta. Tu membresía sigue hasta el ' || to_char(m.hasta, 'DD-MM'), 'inicio');
end $$;
revoke all on function public._memb_mia(uuid), public.cfx_mp_neg_sub_app(text, text, text, int) from public, anon, authenticated;
revoke all on function public.membresia_mp_auto(uuid, text, text), public.membresia_mp_auto_revisar(uuid), public.membresia_mp_auto_quitar(uuid) from public, anon;
grant execute on function public.membresia_mp_auto(uuid, text, text), public.membresia_mp_auto_revisar(uuid), public.membresia_mp_auto_quitar(uuid) to authenticated;

select 'Barbería instalada ✅ versión ' || public.db_version() ||
       ' · liberada y avisada a ' || coalesce((select avisados from public.actualizaciones where version = public.db_version()
                                               order by created_at desc limit 1), 0) || ' persona(s)' as resultado;

-- ---------- 3.29 · G162 🔁 Compras recurrentes (núcleo sql/recurrente.sql; módulo 'suscripciones' en bar_nuevos) ----------
-- Ganchos: el nombre de la barbería en los avisos y qué cuentas son clientes de la barbería (para "Tus compras recurrentes").
create or replace function public.cfx_negocio_nombre_app(n uuid) returns text
language sql stable security definer set search_path = '' as $$ select nullif(trim(b.nombre), '') from public.barberias b where b.owner_id = n
  order by (b.id = (select p.barberia_id from public.profiles p where p.id = n)) desc limit 1 $$;
create or replace function public.cfx_recurrente_cliente_app(n uuid, c uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p join public.barberias b on b.id = p.barberia_id where p.id = c and p.role = 'client' and b.owner_id = n)
$$;
revoke all on function public.cfx_negocio_nombre_app(uuid), public.cfx_recurrente_cliente_app(uuid, uuid) from public, anon, authenticated;

-- ---------- 3.35 · 🌐 Dominio propio por tienda (rama spa-rubro, paso 6) ----------
-- Cada tienda puede usar su dominio (ej. reservas.spacalma.cl → CNAME a la app). La app detecta la tienda por el host.
alter table public.barberias add column if not exists dominio text;
create unique index if not exists barberias_dominio_uq on public.barberias (dominio) where dominio is not null;
do $$ begin
  alter table public.barberias add constraint barberias_dominio_ck
    check (dominio is null or (length(dominio) <= 253 and dominio ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$'));
exception when duplicate_object then null; end $$;

-- Normaliza lo que escribe el dueño (https://, ruta, puerto, mayúsculas, punto final) y revisa que sirva. Vacío → null.
create or replace function public.dominio_valido(p text) returns text
language plpgsql immutable set search_path = '' as $$
declare v text := lower(trim(coalesce(p, '')));
begin
  v := regexp_replace(v, '^[a-z][a-z0-9+.-]*://', '');
  v := regexp_replace(v, '[/?#].*$', '');
  v := regexp_replace(v, ':[0-9]*$', '');
  v := regexp_replace(v, '\.+$', '');
  if v = '' then return null; end if;
  if length(v) > 253 or v !~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$' then
    raise exception 'Escribe un dominio válido, por ejemplo reservas.tunegocio.cl';
  end if;
  if v ~ '(^|\.)(workers\.dev|pages\.dev|github\.io|codefix\.cl|supabase\.co|localhost)$' then
    raise exception 'Ese dominio no es tuyo: usa uno propio, por ejemplo reservas.tunegocio.cl';
  end if;
  return v;
end $$;

-- Solo el dueño lo pone, lo cambia o lo quita (vacío). Único entre todas las tiendas.
create or replace function public.guardar_dominio(p_dominio text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; v text;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null or me.role <> 'owner' or me.barberia_id is null then raise exception 'Solo el dueño puede cambiar el dominio'; end if;
  v := public.dominio_valido(p_dominio);
  if v is not null and exists (select 1 from public.barberias where id <> me.barberia_id and (dominio = v or dominio = 'www.' || v or 'www.' || dominio = v)) then
    raise exception 'Ese dominio ya lo usa otra tienda';
  end if;
  update public.barberias set dominio = v where id = me.barberia_id;
  return jsonb_build_object('dominio', v);
exception when unique_violation then raise exception 'Ese dominio ya lo usa otra tienda';
end $$;

-- Pública (sin cuenta): qué tienda tiene este host. Acepta con o sin www. Host desconocido → null (la app muestra CodeFix.cl).
create or replace function public.tienda_por_dominio(p_host text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select public.barberia_publica(b.codigo) || jsonb_build_object('dominio', b.dominio)
  from public.barberias b,
       lateral (select regexp_replace(regexp_replace(lower(trim(coalesce(p_host, ''))), ':[0-9]*$', ''), '\.+$', '') as h) x
  where x.h <> '' and b.dominio is not null and (b.dominio = x.h or 'www.' || b.dominio = x.h or b.dominio = 'www.' || x.h)
  order by (b.dominio = x.h) desc limit 1
$$;
revoke all on function public.dominio_valido(text), public.guardar_dominio(text), public.tienda_por_dominio(text) from public, anon;
grant execute on function public.dominio_valido(text), public.guardar_dominio(text), public.tienda_por_dominio(text) to authenticated;
grant execute on function public.tienda_por_dominio(text) to anon;

-- G185 c · 🎨 Colores GRATIS para todos (negocios y clientes, FREE y Premium): una sola vez se prende 'colores' en FREE
--   (después el admin puede volver a cambiarlo en el CM). La rueda de colores es un plus, no se vende.
do $$ begin
  if not exists (select 1 from public.cfx_config where clave = 'g185_colores') then
    update public.planes set free = 1 where clave = 'colores';
    insert into public.cfx_config (clave, valor) values ('g185_colores', 'true'::jsonb) on conflict do nothing;
  end if;
end $$;

-- ---------- 3.38 · 🏪 Varios negocios con el mismo correo (barbería y spa) ----------
-- Antes: un negocio por dueño (owner_id único). Ahora uno por dueño y rubro.
alter table public.barberias drop constraint if exists barberias_owner_id_key;
create unique index if not exists barberias_owner_rubro_uq on public.barberias (owner_id, rubro);
-- Si se borra un negocio y el dueño tiene otro, su perfil pasa al otro antes (si no, el borrado en cascada se llevaría su perfil y el otro negocio).
create or replace function public.barberias_antes_borrar_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare otro uuid;
begin
  select id into otro from public.barberias where owner_id = old.owner_id and id <> old.id order by created_at limit 1;
  if otro is not null then update public.profiles set barberia_id = otro where id = old.owner_id and barberia_id = old.id; end if;
  return old;
end $$;
drop trigger if exists barberias_antes_borrar on public.barberias;
create trigger barberias_antes_borrar before delete on public.barberias for each row execute function public.barberias_antes_borrar_tg();
-- Un dueño entra con su correo y elige a qué negocio (cambiar_negocio). Plan Premium, módulos y Mercado Pago/Flow son del dueño:
-- se comparten. Servicios, agenda, caja, equipo y clientes van por negocio. Máx. 1 negocio por rubro.
-- G188 🔀 El primer negocio del dueño siempre se puede usar; los demás, con el módulo otro_negocio (comprado, en prueba o venta apagada).
-- Plan Premium y módulos son del dueño: se pagan una vez y sirven para los dos.
create or replace function public.bar_negocio_ok(bid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select bid is null or bid = (select f.id from public.barberias b join public.barberias f on f.owner_id = b.owner_id where b.id = bid order by f.created_at limit 1)
    or public.bar_modulo('otro_negocio', bid)
$$;
revoke all on function public.bar_negocio_ok(uuid) from public, anon, authenticated;
-- Precio de fábrica del módulo (el CM lo cambia en Apps → 🧩 Módulos; no se pisa si ya tiene uno).
update public.cfx_config set valor = jsonb_set(valor || jsonb_build_object('precios', coalesce(valor -> 'precios', '{}'::jsonb)), '{precios,otro_negocio}', '2990')
where clave = 'modulos_venta' and not coalesce(valor -> 'precios', '{}'::jsonb) ? 'otro_negocio';
create or replace function public.cambiar_negocio(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null or me.role <> 'owner' then raise exception 'Solo el dueño'; end if;
  if not exists (select 1 from public.barberias where id = p_id and owner_id = me.id) then raise exception 'Ese negocio no es tuyo'; end if;
  if not public.bar_negocio_ok(p_id) then raise exception 'Activa el módulo 🔀 Barbería + Spa en Más → 🧩 Módulos para entrar a tu otro negocio'; end if;
  update public.profiles set barberia_id = p_id where id = me.id;
  return public.mi_cuenta();
end $$;

create or replace function public.crear_negocio(p_nombre text, p_rubro text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me public.profiles; v_r text := public.rubro_valido(p_rubro); v_n text := left(trim(coalesce(p_nombre, '')), 80); b uuid;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null or me.role <> 'owner' or me.suspended then raise exception 'Solo el dueño puede crear otro negocio'; end if;
  if lower(trim(coalesce(p_rubro, ''))) not in ('spa', 'barberia') then raise exception 'Elige barbería o spa'; end if;
  if length(v_n) < 2 then raise exception 'Escribe el nombre del negocio'; end if;
  if exists (select 1 from public.barberias where owner_id = me.id and rubro = v_r) then
    raise exception 'Ya tienes %', case when v_r = 'spa' then 'un spa' else 'una barbería' end;
  end if;
  if not public.bar_modulo('otro_negocio', me.barberia_id) then  -- G188: se compra (o prueba) en 🧩 Módulos; venta apagada = gratis
    raise exception 'Para abrir tu % activa el módulo 🔀 Barbería + Spa en Más → 🧩 Módulos', case when v_r = 'spa' then 'spa' else 'barbería' end;
  end if;
  insert into public.barberias (codigo, nombre, owner_id, whatsapp, rubro)
  values (public.nuevo_codigo(), v_n, me.id, (select whatsapp from public.barberias where id = me.barberia_id), v_r)
  returning id into b;
  update public.profiles set barberia_id = b where id = me.id;
  return public.mi_cuenta();
end $$;
revoke all on function public.cambiar_negocio(uuid), public.crear_negocio(text, text), public.del_equipo(public.profiles, uuid) from public, anon;
grant execute on function public.cambiar_negocio(uuid), public.crear_negocio(text, text) to authenticated;

-- ---------- G195 🧩 MÓDULOS COMERCIALES: las fichas de Barbería en el registro del núcleo (CM → Control → 🧩 Módulos) ----------
-- Se registran 1 vez (insert … on conflict do nothing: lo que Josué edite en el CM nunca se pisa). Orden = el de la lista.
-- ⭐ Premium de fábrica: ⏰ recordatorios · 🎟️ sellos · 📣 campañas (los mismos de G53: no se le quita nada a quien paga). Módulo nuevo: agregarlo al final de la lista (llega APAGADO, de pago, con el precio general).
do $$ begin perform public.cfx_modulos_fichas(array['recordatorios', 'sellos', 'campanas', 'espera', 'resenas', 'antifalta', 'portafolio', 'giftcards', 'membresia', 'productos', 'agenda_redes', 'promos', 'estudio', 'suscripciones', 'otro_negocio', 'cierre_caja'], array['recordatorios', 'sellos', 'campanas']); end $$;
-- G198 #20 💵 Caja universal (núcleo sql/caja.sql): lo cobrado en la caja de la barbería en el rango (cuándo se anotó).
-- Lo que entra al cajón = precio − abono pagado antes por link/transferencia + propina.
create or replace function public.cfx_caja_efectivo_app(p_neg uuid, p_desde timestamptz, p_hasta timestamptz) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('ventas', coalesce(sum(greatest(0, c.monto - c.abono) + c.propina) filter (where c.medio = 'efectivo'), 0),
    'otros', coalesce(sum(greatest(0, c.monto - c.abono) + c.propina) filter (where c.medio <> 'efectivo'), 0))
  from public.caja c where c.barberia_id in (select b.id from public.barberias b where b.owner_id = p_neg) and c.created_at >= p_desde and c.created_at < p_hasta
$$;
revoke all on function public.cfx_caja_efectivo_app(uuid, timestamptz, timestamptz) from public, anon, authenticated;
create or replace function public.cfx_modulos_app() returns text[]  -- compatibilidad: lee el registro
language sql stable security definer set search_path = '' as $$ select coalesce(array_agg(clave order by orden, clave), '{}') from public.cfx_modulos_registro $$;
revoke all on function public.cfx_modulos_app() from public, anon, authenticated;
-- G195: lo que trae Premium ya no va escrito aquí: lo dice la ficha (⭐ Incluido en Premium). El gancho queda por compatibilidad.
create or replace function public.cfx_modulo_plan_app(p_modulo text, n uuid) returns boolean
language sql stable security definer set search_path = '' as $$ select false $$;
revoke all on function public.cfx_modulo_plan_app(text, uuid) from public, anon, authenticated;

-- G198 🤝 Referidos en UN solo lugar (CM → Control → 🤝 Referidos): el núcleo (cfx_ref_lista / cfx_ref_config_guardar) lee y guarda
--   aquí los días de Premium que gana quien invita. Sin p_dias solo lee. Solo lo llama el núcleo (security definer).
create or replace function public.cfx_ref_dias_app(p_dias int default null) returns int
language plpgsql security definer set search_path = '' as $$
begin
  if p_dias is not null then
    insert into public.app_settings (key, value) values ('regla_dias_referido', greatest(0, least(p_dias, 365))::text)
      on conflict (key) do update set value = excluded.value;
  end if;
  return public.regla('dias_referido');
end $$;
revoke all on function public.cfx_ref_dias_app(int) from public, anon, authenticated;
