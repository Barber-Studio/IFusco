-- Barberia Ifusco: aggiornamento listino e prezzi delle prenotazioni online/manuali.
-- Eseguire DOPO tutti gli SQL storici del progetto, in particolare supabase-v31-slot-singoli.sql.
-- Il trattamento specifico è disponibile come extra: il frontend invia il servizio base + " + Trattamento specifico".

create or replace function public.create_booking(
  p_access_token uuid, p_service text, p_booking_date date, p_booking_time time
)
returns table(booking_id uuid, booking_date date, booking_time time, service text, price numeric)
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  c public.customers%rowtype; selected_price numeric; new_booking public.bookings%rowtype;
begin
  select * into c from public.customers where access_token=p_access_token limit 1;
  if c.id is null then raise exception 'Accesso cliente non valido'; end if;
  selected_price := case p_service
    when 'Shampoo + Taglio' then 18
    when 'Shampoo + Taglio + Barba' then 23
    when 'Taglio' then 15
    when 'Taglio Baby (0-10)' then 10
    when 'Shampoo' then 8
    when 'Barba' then 7
    when 'Barba / Panno' then 10
    when 'Barba / Vapozono' then 12
    when 'Barba / Deluxe' then 15
    when 'Colore' then 15
    when 'Colore barba' then 6
    when 'Trattamento specifico' then 5
    when 'Shampoo + Taglio + Trattamento specifico' then 23
    when 'Shampoo + Taglio + Barba + Trattamento specifico' then 28
    when 'Taglio + Trattamento specifico' then 20
    when 'Taglio Baby (0-10) + Trattamento specifico' then 15
    when 'Shampoo + Trattamento specifico' then 13
    when 'Barba + Trattamento specifico' then 12
    when 'Barba / Panno + Trattamento specifico' then 15
    when 'Barba / Vapozono + Trattamento specifico' then 17
    when 'Barba / Deluxe + Trattamento specifico' then 20
    when 'Colore + Trattamento specifico' then 20
    when 'Colore barba + Trattamento specifico' then 11
    -- Compatibilità con le prenotazioni storiche già presenti.
    when 'Taglio bambino (0-10 anni)' then 12
    when 'Completo' then 22
    when 'Aggiusti vari' then 3
    else null
  end;
  if selected_price is null then raise exception 'Servizio non valido'; end if;
  if extract(minute from p_booking_time) not in (0,30) then raise exception 'Orario non valido'; end if;
  if exists(select 1 from public.closures x where p_booking_date between x.start_date and x.end_date) then raise exception 'Il salone è chiuso in questa data'; end if;
  if exists(select 1 from public.time_blocks x where x.block_date=p_booking_date and p_booking_time>=x.start_time and p_booking_time<x.end_time) then raise exception 'Questa fascia oraria è bloccata'; end if;
  insert into public.bookings(customer_id,service,price,booking_date,booking_time,status,booking_source,slot_index)
  values(c.id,p_service,selected_price,p_booking_date,p_booking_time,'confirmed','customer',null)
  returning * into new_booking;
  return query select new_booking.id,new_booking.booking_date,new_booking.booking_time,new_booking.service,new_booking.price;
end;
$$;

create or replace function public.create_booking_for_admin_slot(
  p_access_token uuid, p_first_name text, p_last_name text, p_phone text,
  p_service text, p_booking_date date, p_booking_time time,
  p_notes text default null, p_slot_index smallint default null
)
returns table(booking_id uuid, booking_date date, booking_time time, service text, price numeric)
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  clean_phone text; stored_phone text; selected_price numeric;
  saved_customer public.customers%rowtype; new_booking public.bookings%rowtype;
begin
  if not public.is_admin_token(p_access_token) then raise exception 'Accesso amministratore non autorizzato'; end if;
  if p_slot_index not in (0,1) then raise exception 'Casella non valida'; end if;
  clean_phone := regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
  if char_length(trim(coalesce(p_first_name,''))) < 2 or char_length(trim(coalesce(p_last_name,''))) < 2 then raise exception 'Nome o cognome non valido'; end if;
  if clean_phone <> '' and (char_length(clean_phone)<8 or char_length(clean_phone)>15) then raise exception 'Numero di telefono non valido'; end if;
  selected_price := case p_service
    when 'Shampoo + Taglio' then 18
    when 'Shampoo + Taglio + Barba' then 23
    when 'Taglio' then 15
    when 'Taglio Baby (0-10)' then 10
    when 'Shampoo' then 8
    when 'Barba' then 7
    when 'Barba / Panno' then 10
    when 'Barba / Vapozono' then 12
    when 'Barba / Deluxe' then 15
    when 'Colore' then 15
    when 'Colore barba' then 6
    when 'Trattamento specifico' then 5
    when 'Shampoo + Taglio + Trattamento specifico' then 23
    when 'Shampoo + Taglio + Barba + Trattamento specifico' then 28
    when 'Taglio + Trattamento specifico' then 20
    when 'Taglio Baby (0-10) + Trattamento specifico' then 15
    when 'Shampoo + Trattamento specifico' then 13
    when 'Barba + Trattamento specifico' then 12
    when 'Barba / Panno + Trattamento specifico' then 15
    when 'Barba / Vapozono + Trattamento specifico' then 17
    when 'Barba / Deluxe + Trattamento specifico' then 20
    when 'Colore + Trattamento specifico' then 20
    when 'Colore barba + Trattamento specifico' then 11
    -- Compatibilità con le prenotazioni storiche già presenti.
    when 'Taglio bambino (0-10 anni)' then 12
    when 'Completo' then 22
    when 'Aggiusti vari' then 3
    else null
  end;
  if selected_price is null then raise exception 'Servizio non valido'; end if;
  if exists(select 1 from public.slot_blocks sb where sb.block_date=p_booking_date and sb.block_time=p_booking_time and sb.slot_index=p_slot_index) then raise exception 'Questa casella è bloccata'; end if;
  if exists(select 1 from public.bookings b where b.booking_date=p_booking_date and b.booking_time=p_booking_time and b.slot_index=p_slot_index and b.status='confirmed') then raise exception 'Questa casella è già occupata'; end if;
  if clean_phone <> '' then
    stored_phone := clean_phone;
    select * into saved_customer from public.customers c where c.phone=stored_phone limit 1;
  else stored_phone := 'MANUAL-' || replace(gen_random_uuid()::text,'-',''); end if;
  if saved_customer.id is null then
    insert into public.customers(first_name,last_name,phone) values(initcap(trim(p_first_name)),initcap(trim(p_last_name)),stored_phone) returning * into saved_customer;
  else
    update public.customers set first_name=initcap(trim(p_first_name)),last_name=initcap(trim(p_last_name)) where id=saved_customer.id returning * into saved_customer;
  end if;
  insert into public.bookings(customer_id,service,price,booking_date,booking_time,status,booking_source,notes,slot_index)
  values(saved_customer.id,p_service,selected_price,p_booking_date,p_booking_time,'confirmed','salon',nullif(trim(p_notes),''),p_slot_index)
  returning * into new_booking;
  return query select new_booking.id,new_booking.booking_date,new_booking.booking_time,new_booking.service,new_booking.price;
end;
$$;

create or replace function public.create_booking_for_admin(
  p_access_token uuid, p_first_name text, p_last_name text, p_phone text,
  p_service text, p_booking_date date, p_booking_time time, p_notes text default null
)
returns table(booking_id uuid, booking_date date, booking_time time, service text, price numeric)
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  clean_phone text; stored_phone text; selected_price numeric;
  saved_customer public.customers%rowtype; new_booking public.bookings%rowtype;
begin
  if not public.is_admin_token(p_access_token) then raise exception 'Accesso amministratore non autorizzato'; end if;
  clean_phone := regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
  if char_length(trim(coalesce(p_first_name,''))) < 2 or char_length(trim(coalesce(p_last_name,''))) < 2 then raise exception 'Nome o cognome non valido'; end if;
  if clean_phone <> '' and (char_length(clean_phone)<8 or char_length(clean_phone)>15) then raise exception 'Numero di telefono non valido'; end if;
  selected_price := case p_service
    when 'Shampoo + Taglio' then 18
    when 'Shampoo + Taglio + Barba' then 23
    when 'Taglio' then 15
    when 'Taglio Baby (0-10)' then 10
    when 'Shampoo' then 8
    when 'Barba' then 7
    when 'Barba / Panno' then 10
    when 'Barba / Vapozono' then 12
    when 'Barba / Deluxe' then 15
    when 'Colore' then 15
    when 'Colore barba' then 6
    when 'Trattamento specifico' then 5
    when 'Shampoo + Taglio + Trattamento specifico' then 23
    when 'Shampoo + Taglio + Barba + Trattamento specifico' then 28
    when 'Taglio + Trattamento specifico' then 20
    when 'Taglio Baby (0-10) + Trattamento specifico' then 15
    when 'Shampoo + Trattamento specifico' then 13
    when 'Barba + Trattamento specifico' then 12
    when 'Barba / Panno + Trattamento specifico' then 15
    when 'Barba / Vapozono + Trattamento specifico' then 17
    when 'Barba / Deluxe + Trattamento specifico' then 20
    when 'Colore + Trattamento specifico' then 20
    when 'Colore barba + Trattamento specifico' then 11
    -- Compatibilità con le prenotazioni storiche già presenti.
    when 'Taglio bambino (0-10 anni)' then 12
    when 'Completo' then 22
    when 'Aggiusti vari' then 3
    else null
  end;
  if selected_price is null then raise exception 'Servizio non valido'; end if;
  if extract(minute from p_booking_time) not in (0,30) then raise exception 'Orario non valido'; end if;
  if clean_phone <> '' then
    stored_phone := clean_phone;
    select * into saved_customer from public.customers c where c.phone=stored_phone limit 1;
  else stored_phone := 'MANUAL-' || replace(gen_random_uuid()::text,'-',''); end if;
  if saved_customer.id is null then
    insert into public.customers(first_name,last_name,phone) values(initcap(trim(p_first_name)),initcap(trim(p_last_name)),stored_phone) returning * into saved_customer;
  else
    update public.customers set first_name=initcap(trim(p_first_name)),last_name=initcap(trim(p_last_name)) where id=saved_customer.id returning * into saved_customer;
  end if;
  insert into public.bookings(customer_id,service,price,booking_date,booking_time,status,booking_source,notes,slot_index)
  values(saved_customer.id,p_service,selected_price,p_booking_date,p_booking_time,'confirmed','salon',nullif(trim(p_notes),''),null)
  returning * into new_booking;
  return query select new_booking.id,new_booking.booking_date,new_booking.booking_time,new_booking.service,new_booking.price;
end;
$$;

revoke all on function public.create_booking(uuid,text,date,time) from public;
revoke all on function public.create_booking_for_admin(uuid,text,text,text,text,date,time,text) from public;
revoke all on function public.create_booking_for_admin_slot(uuid,text,text,text,text,date,time,text,smallint) from public;
grant execute on function public.create_booking(uuid,text,date,time) to anon, authenticated;
grant execute on function public.create_booking_for_admin(uuid,text,text,text,text,date,time,text) to anon, authenticated;
grant execute on function public.create_booking_for_admin_slot(uuid,text,text,text,text,date,time,text,smallint) to anon, authenticated;