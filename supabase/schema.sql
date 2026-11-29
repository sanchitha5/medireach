-- MediReach AI schema. Run in the Supabase SQL editor. Not yet connected to the front end; untested here.
create extension if not exists pgcrypto;
create type user_role as enum ('patient','staff','admin');
create table profiles(id uuid primary key references auth.users on delete cascade, full_name text not null, email text, role user_role not null default 'patient', created_at timestamptz not null default now());
create table facilities(id uuid primary key default gen_random_uuid(), name text not null check(length(name)>=3), facility_type text not null, address text not null, area text, phone text, opening_hours text, description text, is_active boolean not null default true, is_demo boolean not null default true, created_at timestamptz not null default now());
create table staff_facilities(staff_id uuid references profiles on delete cascade, facility_id uuid references facilities on delete cascade, primary key(staff_id,facility_id));
create table services(id uuid primary key default gen_random_uuid(), facility_id uuid not null references facilities, name text not null, department text, letter char(1) not null default 'A', average_consultation_minutes int not null default 10 check(average_consultation_minutes between 1 and 120), is_available boolean not null default true);
create table appointments(id uuid primary key default gen_random_uuid(), patient_id uuid not null references profiles, facility_id uuid not null references facilities, service_id uuid not null references services, appointment_date date not null, appointment_time time not null, status text not null default 'Requested' check(status in('Requested','Cancelled','Completed')), is_demo boolean not null default true, created_at timestamptz not null default now());
create unique index appt_no_dup on appointments(patient_id,service_id,appointment_date,appointment_time) where status='Requested';
create table queue_tokens(id uuid primary key default gen_random_uuid(), token_number text not null, patient_id uuid references profiles, patient_name text not null, facility_id uuid not null references facilities, service_id uuid not null references services, status text not null default 'Waiting' check(status in('Waiting','Called','Serving','Completed','Skipped','Cancelled')), queue_number int not null, skip_reason text, created_at timestamptz not null default now(), called_at timestamptz, serving_at timestamptz, completed_at timestamptz, unique(service_id,queue_number));
create unique index one_active_token on queue_tokens(patient_id,service_id) where patient_id is not null and status in('Waiting','Called','Serving');
create index on queue_tokens(service_id,status,queue_number);
create table reports(id uuid primary key default gen_random_uuid(), reporter_id uuid references profiles, facility_id uuid references facilities, category text not null, description text not null, status text not null default 'open', created_at timestamptz not null default now());
create table activity_logs(id bigint generated always as identity primary key, actor_id uuid, action text not null, entity_type text, entity_id text, created_at timestamptz not null default now());
create function my_role() returns user_role language sql security definer stable set search_path=public as $$ select role from profiles where id=auth.uid() $$;
create function is_admin() returns boolean language sql security definer stable set search_path=public as $$ select coalesce(my_role()='admin',false) $$;
create function manages(f uuid) returns boolean language sql security definer stable set search_path=public as $$ select is_admin() or exists(select 1 from staff_facilities where staff_id=auth.uid() and facility_id=f) $$;
create function on_signup() returns trigger language plpgsql security definer set search_path=public as $$ begin insert into profiles(id,full_name,email) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','Patient'),new.email); return new; end $$;
create trigger t_signup after insert on auth.users for each row execute function on_signup();
create function issue_token(p_service uuid, p_name text) returns queue_tokens language plpgsql security definer set search_path=public as $$
declare s services; n int; t queue_tokens; begin
 if auth.uid() is null or length(trim(p_name))<2 then raise exception 'invalid request'; end if;
 select * into s from services where id=p_service and is_available for update;
 if not found then raise exception 'service unavailable'; end if;
 select coalesce(max(queue_number),0)+1 into n from queue_tokens where service_id=p_service;
 insert into queue_tokens(token_number,patient_id,patient_name,facility_id,service_id,queue_number) values(s.letter||lpad(n::text,3,'0'),auth.uid(),trim(p_name),s.facility_id,p_service,n) returning * into t;
 insert into activity_logs(actor_id,action,entity_type,entity_id) values(auth.uid(),'token issued','token',t.id::text); return t; end $$;
create function set_token_status(p_id uuid, p_to text, p_reason text default null) returns queue_tokens language plpgsql security definer set search_path=public as $$
declare t queue_tokens; ok boolean; own boolean; begin
 select * into t from queue_tokens where id=p_id for update; if not found then raise exception 'not found'; end if;
 ok := (t.status,p_to) in (('Waiting','Called'),('Waiting','Cancelled'),('Called','Serving'),('Called','Waiting'),('Called','Skipped'),('Serving','Completed'),('Skipped','Waiting'));
 if not ok then raise exception 'invalid transition % -> %',t.status,p_to; end if;
 own := t.patient_id=auth.uid() and p_to='Cancelled';
 if not own and not manages(t.facility_id) then raise exception 'not authorised'; end if;
 if p_to='Called' and exists(select 1 from queue_tokens where service_id=t.service_id and status in('Called','Serving')) then raise exception 'finish current patient first'; end if;
 update queue_tokens set status=p_to, skip_reason=coalesce(p_reason,skip_reason), called_at=case when p_to='Called' then now() else called_at end, serving_at=case when p_to='Serving' then now() else serving_at end, completed_at=case when p_to='Completed' then now() else completed_at end where id=p_id returning * into t;
 insert into activity_logs(actor_id,action,entity_type,entity_id) values(auth.uid(),'token '||p_to,'token',p_id::text); return t; end $$;
alter table profiles enable row level security; alter table facilities enable row level security; alter table services enable row level security; alter table staff_facilities enable row level security; alter table appointments enable row level security; alter table queue_tokens enable row level security; alter table reports enable row level security; alter table activity_logs enable row level security;
create policy p_sel on profiles for select using(id=auth.uid() or is_admin());
create policy p_upd on profiles for update using(id=auth.uid()) with check(id=auth.uid() and role=my_role());
create policy f_sel on facilities for select using(is_active or manages(id));
create policy f_adm on facilities for all using(is_admin()) with check(is_admin());
create policy s_sel on services for select using(true);
create policy s_upd on services for update using(manages(facility_id)) with check(manages(facility_id));
create policy s_ins on services for insert with check(is_admin());
create policy sf_sel on staff_facilities for select using(staff_id=auth.uid() or is_admin());
create policy sf_adm on staff_facilities for all using(is_admin()) with check(is_admin());
create policy a_sel on appointments for select using(patient_id=auth.uid() or manages(facility_id));
create policy a_ins on appointments for insert with check(patient_id=auth.uid());
create policy a_upd on appointments for update using(patient_id=auth.uid() or manages(facility_id)) with check(patient_id=auth.uid() or manages(facility_id));
create policy q_sel on queue_tokens for select using(patient_id=auth.uid() or manages(facility_id));
create policy r_ins on reports for insert with check(reporter_id=auth.uid());
create policy r_sel on reports for select using(reporter_id=auth.uid() or is_admin());
create policy r_upd on reports for update using(is_admin());
create policy l_sel on activity_logs for select using(is_admin());
create function queue_waiting(p_service uuid) returns int language sql security definer stable set search_path=public as $$ select count(*)::int from queue_tokens where service_id=p_service and status='Waiting' $$;
-- Make staff/admin: sign up, then: update profiles set role='staff' where email='...'; insert into staff_facilities values('<staff id>','<facility id>');
