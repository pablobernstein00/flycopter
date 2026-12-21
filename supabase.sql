-- =====================================================================
-- Flycopter CC-AIA · base de datos para Supabase
-- Se pega completo en Supabase > SQL Editor y se aprieta "Run".
-- Se puede volver a ejecutar sin perder datos.
-- =====================================================================

-- 1) Los 8 socios. Cada usuario toma un lugar la primera vez que entra.
create table if not exists public.socios (
  n       smallint primary key check (n between 1 and 8),
  nombre  text not null check (char_length(nombre) between 1 and 40),
  user_id uuid unique references auth.users (id) on delete set null
);
insert into public.socios (n, nombre)
select g, 'Socio ' || g from generate_series(1, 8) g
on conflict (n) do nothing;

-- El lugar (1 a 8) del usuario que está conectado, o null si aún no elige.
create or replace function public.mi_socio()
returns smallint language sql stable
set search_path = ''
as $$ select n from public.socios where user_id = auth.uid() $$;

-- 2) Reservas. Las horas van en hora de Chile, tal como se ven en el calendario.
--    socio null = mantención (helicóptero no disponible).
create table if not exists public.reservas (
  id         uuid primary key default gen_random_uuid(),
  socio      smallint references public.socios (n),
  ini        timestamp not null,
  fin        timestamp not null,
  tipo       text not null default 'normal' check (tipo in ('normal', 'verano')),
  motivo     text not null default '' check (char_length(motivo) <= 80),
  notas      text not null default '' check (char_length(notas) <= 400),
  creado_por uuid default auth.uid(),
  creado     timestamptz not null default now(),
  constraint reserva_fin_despues check (fin > ini),
  -- La base de datos no deja guardar dos reservas que se crucen, pase lo que pase en la página.
  constraint reserva_sin_cruce exclude using gist (tsrange(ini, fin) with &&)
);

-- 3) Reportes del helicóptero.
create table if not exists public.reportes (
  id             uuid primary key default gen_random_uuid(),
  socio          smallint not null references public.socios (n),
  titulo         text not null check (char_length(titulo) between 1 and 90),
  detalle        text not null default '' check (char_length(detalle) <= 1200),
  zona           text not null default 'Otro',
  gravedad       text not null default 'nota' check (gravedad in ('nota', 'revisar', 'no-volar')),
  estado         text not null default 'abierta' check (estado in ('abierta', 'resuelta')),
  fotos          text[] not null default '{}',
  resuelto_por   smallint references public.socios (n),
  resuelto_fecha date,
  resuelto_nota  text,
  creado_por     uuid default auth.uid(),
  creado         timestamptz not null default now()
);

-- 4) Vencimientos (seguro, certificados, inspecciones).
create table if not exists public.vencimientos (
  id     uuid primary key default gen_random_uuid(),
  nombre text not null check (char_length(nombre) between 1 and 60),
  fecha  date not null
);

-- 5) Permisos: solo usuarios con sesión iniciada. Quien no ha entrado no ve nada.
revoke all on public.socios, public.reservas, public.reportes, public.vencimientos from anon;
grant select on public.socios to authenticated;
grant update (nombre, user_id) on public.socios to authenticated;
grant select, insert, update, delete on public.reservas, public.reportes, public.vencimientos to authenticated;
grant execute on function public.mi_socio() to authenticated;

alter table public.socios       enable row level security;
alter table public.reservas     enable row level security;
alter table public.reportes     enable row level security;
alter table public.vencimientos enable row level security;

-- Socios: todos ven la lista; cada uno toma un lugar libre y cambia solo su nombre.
drop policy if exists socios_ver on public.socios;
create policy socios_ver on public.socios for select to authenticated using (true);
drop policy if exists socios_tomar_o_renombrar on public.socios;
create policy socios_tomar_o_renombrar on public.socios for update to authenticated
  using (user_id is null or user_id = auth.uid())
  with check (user_id = auth.uid());

-- Reservas: todos las ven; cada socio crea, cambia y borra solo las suyas.
-- La mantención (socio null) la maneja cualquier socio.
drop policy if exists reservas_ver on public.reservas;
create policy reservas_ver on public.reservas for select to authenticated using (true);
drop policy if exists reservas_crear on public.reservas;
create policy reservas_crear on public.reservas for insert to authenticated
  with check (public.mi_socio() is not null and (socio is null or socio = public.mi_socio()));
drop policy if exists reservas_cambiar on public.reservas;
create policy reservas_cambiar on public.reservas for update to authenticated
  using (public.mi_socio() is not null and (socio is null or socio = public.mi_socio()))
  with check (public.mi_socio() is not null and (socio is null or socio = public.mi_socio()));
drop policy if exists reservas_borrar on public.reservas;
create policy reservas_borrar on public.reservas for delete to authenticated
  using (public.mi_socio() is not null and (socio is null or socio = public.mi_socio()));

-- Reportes: todos los ven; cada socio reporta a su nombre; cualquier socio puede
-- editarlos o marcarlos resueltos; solo quien reportó puede borrarlo.
drop policy if exists reportes_ver on public.reportes;
create policy reportes_ver on public.reportes for select to authenticated using (true);
drop policy if exists reportes_crear on public.reportes;
create policy reportes_crear on public.reportes for insert to authenticated
  with check (socio = public.mi_socio());
drop policy if exists reportes_cambiar on public.reportes;
create policy reportes_cambiar on public.reportes for update to authenticated
  using (public.mi_socio() is not null) with check (public.mi_socio() is not null);
drop policy if exists reportes_borrar on public.reportes;
create policy reportes_borrar on public.reportes for delete to authenticated
  using (socio = public.mi_socio());

-- Vencimientos: los ve y los maneja cualquier socio.
drop policy if exists vencimientos_ver on public.vencimientos;
create policy vencimientos_ver on public.vencimientos for select to authenticated using (true);
drop policy if exists vencimientos_crear on public.vencimientos;
create policy vencimientos_crear on public.vencimientos for insert to authenticated
  with check (public.mi_socio() is not null);
drop policy if exists vencimientos_cambiar on public.vencimientos;
create policy vencimientos_cambiar on public.vencimientos for update to authenticated
  using (public.mi_socio() is not null) with check (public.mi_socio() is not null);
drop policy if exists vencimientos_borrar on public.vencimientos;
create policy vencimientos_borrar on public.vencimientos for delete to authenticated
  using (public.mi_socio() is not null);

-- 6) Fotos de los reportes: un espacio privado. Cada socio sube a su propia carpeta.
insert into storage.buckets (id, name, public)
values ('fotos', 'fotos', false)
on conflict (id) do nothing;

drop policy if exists fotos_ver on storage.objects;
create policy fotos_ver on storage.objects for select to authenticated
  using (bucket_id = 'fotos');
drop policy if exists fotos_subir on storage.objects;
create policy fotos_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'fotos' and public.mi_socio() is not null
              and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists fotos_borrar on storage.objects;
create policy fotos_borrar on storage.objects for delete to authenticated
  using (bucket_id = 'fotos' and (storage.foldername(name))[1] = auth.uid()::text);
