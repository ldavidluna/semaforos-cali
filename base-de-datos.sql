-- Geovisor de semáforos de Cali: base de datos para Supabase.
-- Pegar completo en SQL Editor y ejecutar una sola vez.

create table public.reportes (
  id bigint generated always as identity primary key,
  interseccion integer not null check (interseccion between 1 and 9999),
  vehicular text check (vehicular in ('ok','int','no')),
  peatonal text check (peatonal in ('ok','no','nt')),
  nota text check (char_length(nota) <= 280),
  creado timestamptz not null default now(),
  oculto boolean not null default false,  -- marcar true para retirar un reporte falso u ofensivo
  check (vehicular is not null or peatonal is not null or nota is not null)
);
create index reportes_interseccion on public.reportes (interseccion, creado desc);

-- Intersecciones válidas y control de abuso: en un esquema que la API no expone.
create schema interno;
create table interno.intersecciones (id integer primary key);
create table interno.envios (origen text not null, interseccion integer not null, creado timestamptz not null default now());
create index envios_origen on interno.envios (origen, creado);
create table interno.sal (valor text not null);
insert into interno.sal values (gen_random_uuid()::text);
insert into interno.intersecciones select generate_series(1, 517);

-- El público lee los reportes visibles y no puede escribir en la tabla.
alter table public.reportes enable row level security;
revoke all on public.reportes from anon, authenticated;
grant select on public.reportes to anon, authenticated;
create policy "lectura publica" on public.reportes for select to anon, authenticated using (not oculto);

-- Estado vigente: lo último que se dijo de cada módulo, con los 40 reportes más recientes.
create view public.estado with (security_invoker = true) as
select interseccion as id,
  (array_agg(vehicular order by creado desc, id desc) filter (where vehicular is not null))[1] as v,
  (array_agg(peatonal order by creado desc, id desc) filter (where peatonal is not null))[1] as p,
  (extract(epoch from max(creado)) * 1000)::bigint as t,
  jsonb_agg(jsonb_strip_nulls(jsonb_build_object('t', (extract(epoch from creado) * 1000)::bigint, 'v', vehicular, 'p', peatonal, 'n', nota))
    order by creado desc, id desc) filter (where puesto <= 40) as h
from (select *, row_number() over (partition by interseccion order by creado desc, id desc) as puesto
      from public.reportes where not oculto) r
group by interseccion;
revoke all on public.estado from anon, authenticated;
grant select on public.estado to anon, authenticated;

-- Única puerta de escritura. De la conexión solo guarda una huella, y la borra al día siguiente.
create function public.reportar(interseccion integer, vehicular text default null, peatonal text default null, nota text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  cab json := nullif(current_setting('request.headers', true), '')::json;
  ip text := coalesce(cab ->> 'cf-connecting-ip', split_part(cab ->> 'x-forwarded-for', ',', 1), '');
  huella text := md5(ip || (select valor from interno.sal limit 1));
begin
  if not exists (select 1 from interno.intersecciones i where i.id = reportar.interseccion) then
    raise exception 'La interseccion no existe' using errcode = 'P0001';
  end if;
  perform pg_advisory_xact_lock(hashtext(huella));
  delete from interno.envios e where e.creado < now() - interval '1 day';
  if (select count(*) from interno.envios e where e.origen = huella and e.creado > now() - interval '1 hour') >= 30 then
    raise exception 'LIMITE' using errcode = 'P0001';
  end if;
  if (select count(*) from interno.envios e where e.origen = huella and e.interseccion = reportar.interseccion and e.creado > now() - interval '10 minutes') >= 3 then
    raise exception 'LIMITE' using errcode = 'P0001';
  end if;
  insert into interno.envios (origen, interseccion) values (huella, reportar.interseccion);
  insert into public.reportes (interseccion, vehicular, peatonal, nota)
  values (reportar.interseccion, reportar.vehicular, reportar.peatonal, nullif(btrim(reportar.nota), ''));
end $$;
revoke all on function public.reportar from public;
grant execute on function public.reportar to anon, authenticated;
