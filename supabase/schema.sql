-- ============================================================================
-- De Carlo Beauty — schema do banco (Supabase, projeto fpbdfttdkalvjnkileik)
-- Extraído do banco em produção em 27/11/2026, só com SELECT no catálogo.
-- Contém: extensões, tabelas, constraints, índices, view, RLS, funções,
-- triggers, políticas, buckets e políticas do Storage, permissões das funções.
-- NÃO contém dados. Os segredos (push_function_url, push_secret) ficam na tabela
-- private_config e precisam ser cadastrados à parte. Edge Function: functions/send-push.
-- Gerado para documentação/recriação; não rode por cima do banco em produção.
-- ============================================================================

-- ---------- Extensões ----------
create extension if not exists "pg_stat_statements" with schema extensions; -- v1.11
create extension if not exists "uuid-ossp" with schema extensions; -- v1.1
create extension if not exists "pgcrypto" with schema extensions; -- v1.3
create extension if not exists "supabase_vault" with schema vault; -- v0.3.1
create extension if not exists "pg_net" with schema public; -- v0.20.4
create extension if not exists "pg_cron" with schema pg_catalog; -- v1.6.4

-- ---------- Tabelas ----------
create table public.announcements (
  id text not null default (gen_random_uuid())::text,
  title text not null,
  message text not null,
  audience text not null default 'all'::text,
  important boolean not null default false,
  expires_at date,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  reads jsonb not null default '{}'::jsonb
);

create table public.appointments (
  id text not null default (gen_random_uuid())::text,
  "date" date not null,
  "time" time without time zone not null,
  duration integer not null,
  barber_id text not null,
  service_ids text[] not null default '{}'::text[],
  client_id text,
  client_name text not null,
  client_phone text not null,
  total numeric not null default 0,
  status text not null default 'agendado'::text,
  source text not null default 'online'::text,
  notes text default ''::text,
  sale_id text,
  promo jsonb,
  created_at date not null default now(),
  reminded_at timestamp with time zone,
  client_reminded int4[] not null default '{}'::integer[],
  updated_at timestamp with time zone not null default now(),
  confirm_token text not null default encode(gen_random_bytes(6), 'hex'::text),
  usage jsonb not null default '{}'::jsonb
);

create table public.barbers (
  id text not null default (gen_random_uuid())::text,
  name text not null,
  phone text default ''::text,
  color text default '#1F3E66'::text,
  service_rate numeric,
  product_rate numeric,
  days_off int4[] not null default '{0}'::integer[],
  active boolean not null default true,
  bio text default ''::text,
  goal numeric not null default 0,
  service_overrides jsonb not null default '{}'::jsonb,
  service_ids text[] not null default '{}'::text[],
  lunch jsonb,
  room text,
  photo text,
  sort integer not null default 0
);

create table public.blocks (
  id text not null default (gen_random_uuid())::text,
  barber_id text not null,
  "date" date not null,
  start time without time zone,
  "end" time without time zone,
  reason text default ''::text
);

create table public.cash (
  id text not null default (gen_random_uuid())::text,
  opened_at timestamp with time zone not null default now(),
  opening_amount numeric not null default 0,
  closed_at timestamp with time zone,
  closing_amount numeric,
  note text default ''::text
);

create table public.client_files (
  id text not null default (gen_random_uuid())::text,
  client_id text not null,
  name text not null,
  path text not null,
  mime text,
  size integer,
  created_by text,
  created_at timestamp with time zone not null default now()
);

create table public.client_push (
  endpoint text not null,
  phone text not null,
  keys jsonb not null,
  user_agent text default ''::text,
  created_at timestamp with time zone not null default now()
);

create table public.clients (
  id text not null default (gen_random_uuid())::text,
  name text not null,
  phone text not null,
  notes text default ''::text,
  anamnese jsonb not null default '{}'::jsonb,
  birthday text,
  last_campaign_at date,
  created_at date not null default CURRENT_DATE,
  updated_at timestamp with time zone not null default now(),
  credit numeric,
  debt_due date,
  portal_token text default encode(gen_random_bytes(16), 'hex'::text)
);

create table public.expenses (
  id text not null default (gen_random_uuid())::text,
  month text not null,
  category text not null,
  description text default ''::text,
  amount numeric not null,
  paid_at date,
  due_date date,
  paid boolean,
  paid_with text
);

create table public.finance_config (
  id text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamp with time zone not null default now()
);

create table public.packages (
  id text not null default (gen_random_uuid())::text,
  client_id text not null,
  name text not null,
  items jsonb not null default '[]'::jsonb,
  sessions integer not null default 0,
  price numeric not null default 0,
  payment text,
  barber_id text,
  "date" date not null default CURRENT_DATE,
  active boolean not null default true,
  notes text default ''::text,
  created_at timestamp with time zone not null default now(),
  appointment_id text,
  commission_upfront boolean not null default false
);

create table public.payouts (
  id text not null default (gen_random_uuid())::text,
  barber_id text not null,
  from date not null,
  to date not null,
  amount numeric not null,
  paid_at date not null default CURRENT_DATE,
  note text default ''::text
);

create table public.photos (
  id text not null default (gen_random_uuid())::text,
  barber_id text,
  client_id text,
  appointment_id text,
  url text not null,
  caption text default ''::text,
  created_at date not null default CURRENT_DATE,
  private boolean not null default false
);

create table public.plans (
  id text not null default (gen_random_uuid())::text,
  name text not null,
  price numeric not null,
  description text default ''::text,
  service_ids text[] not null default '{}'::text[],
  "limit" integer,
  product_discount numeric not null default 0,
  featured boolean not null default false,
  active boolean not null default true,
  "order" integer default 0
);

create table public.portal_attempts (
  id bigint not null default nextval('portal_attempts_id_seq'::regclass),
  phone text not null,
  ok boolean not null,
  at timestamp with time zone not null default now()
);

create table public.private_config (
  key text not null,
  value text not null
);

create table public.products (
  id text not null default (gen_random_uuid())::text,
  name text not null,
  price numeric not null default 0,
  stock numeric not null default 0,
  commission numeric not null default 10,
  active boolean not null default true,
  category text,
  cost numeric not null default 0,
  internal boolean not null default false,
  unit text not null default 'un'::text
);

create table public.promos (
  id text not null default (gen_random_uuid())::text,
  weekdays int4[] not null,
  from text not null,
  to text not null,
  pct numeric not null,
  label text default ''::text,
  active boolean not null default true
);

create table public.push_subscriptions (
  endpoint text not null,
  user_id uuid not null,
  role text not null default 'barber'::text,
  barber_id text,
  keys jsonb not null,
  user_agent text default ''::text,
  created_at timestamp with time zone not null default now()
);

create table public.recebimentos (
  id text not null default (gen_random_uuid())::text,
  "date" date not null default CURRENT_DATE,
  client_id text,
  client_name text,
  amount numeric not null,
  payment text not null,
  note text,
  created_at timestamp with time zone not null default now()
);

create table public.reviews (
  id text not null default (gen_random_uuid())::text,
  sale_id text not null,
  barber_id text,
  client_name text,
  stars integer not null,
  comment text default ''::text,
  created_at date not null default CURRENT_DATE
);

create table public.sales (
  id text not null default (gen_random_uuid())::text,
  "date" date not null default CURRENT_DATE,
  "time" time without time zone not null default LOCALTIME,
  barber_id text not null,
  client_id text,
  client_name text default 'Cliente avulso'::text,
  appointment_id text,
  items jsonb not null default '[]'::jsonb,
  subtotal numeric not null default 0,
  discount numeric not null default 0,
  total numeric not null default 0,
  payment text not null default 'pix'::text,
  commission_total numeric not null default 0,
  benefit jsonb,
  loyalty_redeemed boolean not null default false,
  created_at timestamp with time zone not null default now(),
  installments integer,
  card_fee numeric not null default 0,
  card_machine text
);

create table public.services (
  id text not null default (gen_random_uuid())::text,
  name text not null,
  description text default ''::text,
  duration integer not null default 30,
  price numeric not null default 0,
  commission numeric not null default 50,
  active boolean not null default true,
  "order" integer default 0,
  no_room boolean not null default false,
  online boolean not null default true,
  category text
);

create table public.settings (
  id text not null default 'main'::text,
  shop_name text not null default 'De Carlo Beauty'::text,
  whatsapp text default ''::text,
  address text default ''::text,
  instagram text default ''::text,
  slot_step integer not null default 30,
  booking_days_ahead integer not null default 21,
  hours jsonb not null default '{"0": null, "1": ["09:00", "19:00"], "2": ["09:00", "19:00"], "3": ["09:00", "19:00"], "4": ["09:00", "19:00"], "5": ["09:00", "19:00"], "6": ["08:00", "17:00"]}'::jsonb,
  break_time jsonb,
  loyalty jsonb not null default '{"goal": 10, "enabled": true, "rewardServiceId": null}'::jsonb,
  birthday_discount numeric not null default 15,
  google_review_url text default ''::text,
  club_enabled boolean not null default true,
  waitlist_enabled boolean not null default true,
  messages jsonb not null default '{}'::jsonb,
  notify jsonb not null default '{"browser": true, "newBooking": true, "pollSeconds": 60, "dailySummary": true, "reminderMinutes": 15}'::jsonb,
  privacy jsonb not null default '{"hideContacts": true}'::jsonb,
  page jsonb not null default '{}'::jsonb
);

create table public.staff (
  user_id uuid not null,
  role text not null,
  name text not null,
  barber_id text,
  email text
);

create table public.subscriptions (
  id text not null default (gen_random_uuid())::text,
  client_id text not null,
  plan_id text not null,
  status text not null default 'ativo'::text,
  started_at date not null default CURRENT_DATE,
  paid_months text[] not null default '{}'::text[]
);

create table public.waitlist (
  id text not null default (gen_random_uuid())::text,
  "date" date not null,
  barber_id text,
  period text default 'qualquer'::text,
  client_name text not null,
  phone text not null,
  service_ids text[] default '{}'::text[],
  status text not null default 'aguardando'::text,
  created_at date not null default CURRENT_DATE
);

-- ---------- Constraints (PK, unique, check, FK) ----------
alter table public.announcements add constraint announcements_pkey PRIMARY KEY (id);
alter table public.appointments add constraint appointments_pkey PRIMARY KEY (id);
alter table public.barbers add constraint barbers_pkey PRIMARY KEY (id);
alter table public.blocks add constraint blocks_pkey PRIMARY KEY (id);
alter table public.cash add constraint cash_pkey PRIMARY KEY (id);
alter table public.client_files add constraint client_files_pkey PRIMARY KEY (id);
alter table public.client_push add constraint client_push_pkey PRIMARY KEY (endpoint);
alter table public.clients add constraint clients_pkey PRIMARY KEY (id);
alter table public.expenses add constraint expenses_pkey PRIMARY KEY (id);
alter table public.finance_config add constraint finance_config_pkey PRIMARY KEY (id);
alter table public.packages add constraint packages_pkey PRIMARY KEY (id);
alter table public.payouts add constraint payouts_pkey PRIMARY KEY (id);
alter table public.photos add constraint photos_pkey PRIMARY KEY (id);
alter table public.plans add constraint plans_pkey PRIMARY KEY (id);
alter table public.portal_attempts add constraint portal_attempts_pkey PRIMARY KEY (id);
alter table public.private_config add constraint private_config_pkey PRIMARY KEY (key);
alter table public.products add constraint products_pkey PRIMARY KEY (id);
alter table public.promos add constraint promos_pkey PRIMARY KEY (id);
alter table public.push_subscriptions add constraint push_subscriptions_pkey PRIMARY KEY (endpoint);
alter table public.recebimentos add constraint recebimentos_pkey PRIMARY KEY (id);
alter table public.reviews add constraint reviews_pkey PRIMARY KEY (id);
alter table public.sales add constraint sales_pkey PRIMARY KEY (id);
alter table public.services add constraint services_pkey PRIMARY KEY (id);
alter table public.settings add constraint settings_pkey PRIMARY KEY (id);
alter table public.staff add constraint staff_pkey PRIMARY KEY (user_id);
alter table public.subscriptions add constraint subscriptions_pkey PRIMARY KEY (id);
alter table public.waitlist add constraint waitlist_pkey PRIMARY KEY (id);
alter table public.clients add constraint clients_phone_key UNIQUE (phone);
alter table public.reviews add constraint reviews_sale_id_key UNIQUE (sale_id);
alter table public.appointments add constraint appointments_status_check CHECK ((status = ANY (ARRAY['agendado'::text, 'confirmado'::text, 'concluido'::text, 'faltou'::text, 'cancelado'::text])));
alter table public.recebimentos add constraint recebimentos_amount_check CHECK ((amount > (0)::numeric));
alter table public.reviews add constraint reviews_stars_check CHECK (((stars >= 1) AND (stars <= 5)));
alter table public.services add constraint services_duration_check CHECK ((duration > 0));
alter table public.staff add constraint staff_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'barber'::text, 'reception'::text])));
alter table public.subscriptions add constraint subscriptions_status_check CHECK ((status = ANY (ARRAY['ativo'::text, 'cancelado'::text])));
alter table public.appointments add constraint appointments_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.appointments add constraint appointments_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id);
alter table public.blocks add constraint blocks_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.client_files add constraint client_files_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE;
alter table public.packages add constraint packages_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.packages add constraint packages_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE;
alter table public.payouts add constraint payouts_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.photos add constraint photos_appointment_id_fkey FOREIGN KEY (appointment_id) REFERENCES appointments(id);
alter table public.photos add constraint photos_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.photos add constraint photos_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id);
alter table public.push_subscriptions add constraint push_subscriptions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.recebimentos add constraint recebimentos_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE SET NULL;
alter table public.reviews add constraint reviews_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.reviews add constraint reviews_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE;
alter table public.sales add constraint sales_appointment_id_fkey FOREIGN KEY (appointment_id) REFERENCES appointments(id);
alter table public.sales add constraint sales_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.sales add constraint sales_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id);
alter table public.staff add constraint staff_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);
alter table public.staff add constraint staff_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.subscriptions add constraint subscriptions_client_id_fkey FOREIGN KEY (client_id) REFERENCES clients(id);
alter table public.subscriptions add constraint subscriptions_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES plans(id);
alter table public.waitlist add constraint waitlist_barber_id_fkey FOREIGN KEY (barber_id) REFERENCES barbers(id);

-- ---------- Índices (fora os criados pelas constraints) ----------
CREATE INDEX appointments_date_idx ON public.appointments USING btree (date, barber_id);
CREATE INDEX appointments_phone_idx ON public.appointments USING btree (client_phone, date);
CREATE INDEX appointments_updated_idx ON public.appointments USING btree (updated_at);
CREATE INDEX client_files_client_idx ON public.client_files USING btree (client_id, created_at DESC);
CREATE INDEX client_push_phone_idx ON public.client_push USING btree (phone);
CREATE UNIQUE INDEX clients_portal_token_idx ON public.clients USING btree (portal_token);
CREATE INDEX clients_updated_idx ON public.clients USING btree (updated_at);
CREATE INDEX packages_client_idx ON public.packages USING btree (client_id);
CREATE INDEX portal_attempts_idx ON public.portal_attempts USING btree (phone, at DESC);
CREATE INDEX sales_created_idx ON public.sales USING btree (created_at);
CREATE INDEX sales_date_idx ON public.sales USING btree (date, barber_id);

-- ---------- Funções ----------
-- (antes da view e das políticas, que dependem de is_admin() / is_staff() etc.)
-- _portal_payload(c clients)
CREATE OR REPLACE FUNCTION public._portal_payload(c clients)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object(
    'token', c.portal_token,
    'client', jsonb_build_object('id', c.id, 'name', c.name, 'birthday', c.birthday),
    'upcoming', coalesce((select jsonb_agg(to_jsonb(a) - 'client_phone' - 'confirm_token' order by a.date, a.time) from appointments a
                 where a.client_id = c.id and a.date >= current_date and a.status in ('agendado','confirmado')), '[]'),
    'last', (select jsonb_build_object('service_ids', a.service_ids, 'barber_id', a.barber_id, 'date', a.date) from appointments a
             where a.client_id = c.id and a.status = 'concluido' order by a.date desc, a.time desc limit 1),
    'sales', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'date', s.date, 'client_id', s.client_id, 'items', s.items, 'benefit', s.benefit, 'loyalty_redeemed', s.loyalty_redeemed))
               from sales s where s.client_id = c.id), '[]'),
    'subscriptions', coalesce((select jsonb_agg(to_jsonb(x)) from subscriptions x where x.client_id = c.id), '[]'),
    'plans', coalesce((select jsonb_agg(to_jsonb(p)) from plans p), '[]'),
    'settings', (select jsonb_build_object('loyalty', loyalty) from settings where id = 'main'),
    'to_review', (select jsonb_build_object('id', s.id, 'date', s.date) from sales s where s.client_id = c.id and s.date >= current_date - 14
                  and not exists(select 1 from reviews r where r.sale_id = s.id) order by s.date desc limit 1)
  )
$function$;

-- adjust_sale(p_id text, p_items jsonb, p_discount numeric, p_total numeric, p_commission_total numeric, p_payment text)
CREATE OR REPLACE FUNCTION public.adjust_sale(p_id text, p_items jsonb, p_discount numeric, p_total numeric, p_commission_total numeric, p_payment text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare s sales;
begin
  if not desk_can('refund') then raise exception 'Ajuste de venda liberado só para a gestão'; end if;
  select * into s from sales where id = p_id; if not found then raise exception 'Venda não encontrada'; end if;
  update sales set items = p_items, discount = p_discount, total = p_total, commission_total = p_commission_total, payment = coalesce(p_payment, payment) where id = p_id;
  if s.appointment_id is not null then update appointments set total = p_total where id = s.appointment_id; end if;
end $function$;

-- admin_delete_client(p_id text)
CREATE OR REPLACE FUNCTION public.admin_delete_client(p_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_photos jsonb; v_files jsonb;
begin
  if not is_admin() then raise exception 'Somente a gestão pode excluir cadastros'; end if;
  if not exists(select 1 from clients where id = p_id) then raise exception 'Cliente não encontrada'; end if;
  if exists(select 1 from sales where client_id = p_id) or exists(select 1 from appointments where client_id = p_id)
     or exists(select 1 from subscriptions where client_id = p_id) then
    raise exception 'Essa cliente tem histórico (vendas, agendamentos ou Clube). Use "Apagar dados pessoais".';
  end if;
  select coalesce(jsonb_agg(url), '[]') into v_photos from photos where client_id = p_id;
  select coalesce(jsonb_agg(path), '[]') into v_files from client_files where client_id = p_id;
  delete from photos where client_id = p_id;
  delete from clients where id = p_id; -- pacotes, anexos e histórico importado saem junto (cascade)
  return jsonb_build_object('photos', v_photos, 'files', v_files);
end $function$;

-- admin_forget_client(p_id text)
CREATE OR REPLACE FUNCTION public.admin_forget_client(p_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_photos jsonb; v_files jsonb; v_name text := 'Cliente removida';
begin
  if not is_admin() then raise exception 'Somente a gestão pode apagar dados pessoais'; end if;
  if not exists(select 1 from clients where id = p_id) then raise exception 'Cliente não encontrada'; end if;
  select coalesce(jsonb_agg(url), '[]') into v_photos from photos where client_id = p_id;
  select coalesce(jsonb_agg(path), '[]') into v_files from client_files where client_id = p_id;
  delete from photos where client_id = p_id;
  delete from client_files where client_id = p_id;
  delete from waitlist where phone = (select phone from clients where id = p_id);
  update reviews set client_name = v_name where sale_id in (select id from sales where client_id = p_id);
  -- telefone é obrigatório e único: vira um marcador sem dado pessoal; link de "Meus horários" é trocado
  update clients set name = v_name, phone = 'removida-' || p_id, birthday = null, notes = '', anamnese = '{}'::jsonb,
         portal_token = replace(gen_random_uuid()::text, '-', ''), last_campaign_at = null
   where id = p_id;
  update appointments set client_name = v_name, client_phone = '', notes = '' where client_id = p_id;
  update sales set client_name = v_name where client_id = p_id;
  return jsonb_build_object('photos', v_photos, 'files', v_files);
end $function$;

-- admin_merge_clients(p_from text, p_to text)
CREATE OR REPLACE FUNCTION public.admin_merge_clients(p_from text, p_to text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a clients; b clients;
begin
  if not is_admin() then raise exception 'Somente a gestão pode juntar fichas'; end if;
  if p_from = p_to then raise exception 'Escolha outra ficha'; end if;
  select * into a from clients where id = p_from; if not found then raise exception 'Ficha não encontrada'; end if;
  select * into b from clients where id = p_to;   if not found then raise exception 'Ficha de destino não encontrada'; end if;

  update appointments set client_id = p_to, client_name = b.name,
         client_phone = case when b.phone ~ '^\d{10,}$' then b.phone else client_phone end where client_id = p_from;
  update sales set client_id = p_to, client_name = b.name where client_id = p_from;
  update subscriptions set client_id = p_to where client_id = p_from;
  update packages set client_id = p_to where client_id = p_from;
  update photos set client_id = p_to where client_id = p_from;
  update client_files set client_id = p_to where client_id = p_from;
  if to_regclass('public.recebimentos') is not null then execute 'update recebimentos set client_id = $1 where client_id = $2' using p_to, p_from; end if;

  -- cadastro: mantém o de destino e completa o que estiver vazio com o da ficha apagada; saldo e observações somam
  update clients set
    credit = coalesce(b.credit, 0) + coalesce(a.credit, 0),
    birthday = coalesce(nullif(b.birthday, ''), a.birthday),
    anamnese = case when b.anamnese is null or b.anamnese = '{}'::jsonb then a.anamnese else b.anamnese end,
    notes = trim(both E'\n' from coalesce(b.notes, '') || case when coalesce(a.notes, '') <> '' then E'\n\n' || a.notes else '' end),
    debt_due = coalesce(b.debt_due, a.debt_due)
  where id = p_to;

  delete from clients where id = p_from;
end $function$;

-- book_appointment(p_client_name text, p_client_phone text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_source text, p_notes text, p_birthday text, p_promo jsonb)
CREATE OR REPLACE FUNCTION public.book_appointment(p_client_name text, p_client_phone text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_source text DEFAULT 'online'::text, p_notes text DEFAULT ''::text, p_birthday text DEFAULT NULL::text, p_promo jsonb DEFAULT NULL::jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_client text; v_id text; v_total numeric; v_dur int; v_phone text := regexp_replace(p_client_phone, '\D', '', 'g'); v_promo jsonb;
begin
  if p_date < current_date then raise exception 'Data inválida'; end if;
  if length(v_phone) < 10 then raise exception 'WhatsApp inválido'; end if;
  if length(coalesce(trim(p_client_name), '')) < 2 or length(p_client_name) > 80 then raise exception 'Informe seu nome'; end if;
  if not exists(select 1 from barbers where id = p_barber_id and active) then raise exception 'Profissional indisponível'; end if;
  if is_staff() and not is_desk() and p_barber_id is distinct from my_barber_id() then raise exception 'Você só pode agendar na sua própria agenda'; end if;
  if is_staff() and not is_desk() and coalesce((select (privacy->'bookingBlocked') ? my_barber_id() from settings where id = 'main'), false) then raise exception 'Agendamento pelo painel bloqueado para você. Fale com a gestão.'; end if;
  if exists(select 1 from barbers where id = p_barber_id and cardinality(service_ids) > 0 and not (p_service_ids <@ service_ids)) then
    raise exception 'Essa profissional não faz esse serviço. Escolha outra, por favor.'; end if;

  -- preço e duração vêm do banco (a cliente não consegue alterar); o tempo pode ser próprio da profissional
  select coalesce(sum(s.price),0),
         coalesce(sum(coalesce(nullif(b.service_overrides->s.id->>'duration', '')::int, s.duration)),0)
    into v_total, v_dur
    from services s cross join (select service_overrides from barbers where id = p_barber_id) b
   where s.id = any(p_service_ids) and s.active;
  if v_dur = 0 then raise exception 'Serviço inválido'; end if;

  perform pg_advisory_xact_lock(hashtext(p_barber_id || p_date::text));
  if (select count(*) from appointments a
    where a.barber_id = p_barber_id and a.date = p_date and a.status not in ('cancelado','faltou')
      and p_time < a.time + make_interval(mins => a.duration)
      and p_time + make_interval(mins => v_dur) > a.time
  ) >= overlap_cap(p_barber_id) then raise exception 'Esse horário acabou de ser reservado. Escolha outro, por favor.'; end if;
  if exists(
    select 1 from appointments a join barbers b1 on b1.id = a.barber_id join barbers me on me.id = p_barber_id
    where a.barber_id <> p_barber_id and coalesce(trim(me.room), '') <> '' and lower(trim(b1.room)) = lower(trim(me.room))
      and a.date = p_date and a.status not in ('cancelado','faltou')
      and p_time < a.time + make_interval(mins => a.duration) and p_time + make_interval(mins => v_dur) > a.time
      and exists(select 1 from services s where s.id = any(a.service_ids) and not s.no_room)
      and exists(select 1 from services s where s.id = any(p_service_ids) and not s.no_room)
  ) then raise exception 'A sala está ocupada nesse horário. Escolha outro, por favor.'; end if;
  if exists(
    select 1 from blocks b where b.barber_id = p_barber_id and b.date = p_date
      and (b.start is null or (p_time < b."end" and p_time + make_interval(mins => v_dur) > b.start))
  ) then raise exception 'A profissional não atende nesse horário. Escolha outro, por favor.'; end if;

  -- ficha: cliente nova é criada; ficha que já existe só a equipe altera (nome/aniversário)
  select id into v_client from clients where phone = v_phone;
  if v_client is null then
    insert into clients(name, phone, birthday) values (trim(p_client_name), v_phone, nullif(p_birthday, ''))
    on conflict (phone) do nothing returning id into v_client;
    if v_client is null then select id into v_client from clients where phone = v_phone; end if;
  elsif is_staff() then
    update clients set name = trim(p_client_name), birthday = coalesce(nullif(p_birthday, ''), birthday) where id = v_client;
  end if;

  -- promoção: pelo site, vale a que o banco encontrar para o dia/horário (o que vier do site é ignorado)
  if is_staff() then v_promo := p_promo;
  else
    select jsonb_build_object('id', p.id, 'label', p.label, 'pct', p.pct) into v_promo from promos p
     where p.active and extract(dow from p_date)::int = any(p.weekdays) and to_char(p_time, 'HH24:MI') >= p."from" and to_char(p_time, 'HH24:MI') < p."to"
     limit 1;
  end if;

  insert into appointments(date, time, duration, barber_id, service_ids, client_id, client_name, client_phone, total, source, notes, promo)
  values (p_date, p_time, v_dur, p_barber_id, p_service_ids, v_client, trim(p_client_name), v_phone, v_total,
          case when is_staff() then coalesce(p_source,'balcao') else 'online' end, left(coalesce(p_notes,''), 500), v_promo)
  returning id into v_id;
  return v_id;
end $function$;

-- booking_profile(p_phone text)
CREATE OR REPLACE FUNCTION public.booking_profile(p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c clients;
begin
  select * into c from clients where phone = regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
  if not found then return null; end if;
  return jsonb_build_object(
    'first_name', split_part(c.name, ' ', 1),
    'has_birthday', coalesce(c.birthday, '') <> '',
    'birthday_month', coalesce(substr(c.birthday, 1, 2), '') = to_char(current_date, 'MM'),
    'last', (select jsonb_build_object('service_ids', a.service_ids, 'barber_id', a.barber_id) from appointments a
             where a.client_id = c.id and a.status = 'concluido' order by a.date desc, a.time desc limit 1),
    -- vendas resumidas: só data e se contou para fidelidade/Clube (sem nomes de procedimentos nem valores)
    'sales', coalesce((select jsonb_agg(jsonb_build_object('date', s.date,
               'svc', exists(select 1 from jsonb_array_elements(s.items) i where i->>'type' = 'service'),
               'redeemed', s.loyalty_redeemed, 'club', coalesce(s.benefit->>'kind', '') = 'club'))
             from sales s where s.client_id = c.id), '[]'),
    'subscriptions', coalesce((select jsonb_agg(jsonb_build_object('plan_id', x.plan_id, 'status', x.status, 'paid_months', x.paid_months))
             from subscriptions x where x.client_id = c.id and x.status = 'ativo'), '[]'),
    'plans', coalesce((select jsonb_agg(to_jsonb(p)) from plans p where p.active), '[]'),
    'settings', (select jsonb_build_object('loyalty', loyalty) from settings where id = 'main')
  );
end $function$;

-- client_access(p_token text, p_phone text, p_birthday text)
CREATE OR REPLACE FUNCTION public.client_access(p_token text, p_phone text, p_birthday text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c clients; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_b text := regexp_replace(coalesce(p_birthday, ''), '\D', '', 'g');
begin
  -- (C) link pessoal
  if coalesce(p_token, '') <> '' then
    select * into c from clients where portal_token = p_token;
    if found then return _portal_payload(c); end if;
    return jsonb_build_object('error', 'link');
  end if;
  -- (A) celular + aniversário (dd/mm), com limite de tentativas
  if length(v_phone) < 10 or length(v_b) <> 4 then return jsonb_build_object('error', 'dados'); end if;
  if (select count(*) from portal_attempts where phone = v_phone and not ok and at > now() - interval '1 hour') >= 5 then
    return jsonb_build_object('error', 'bloqueado');
  end if;
  select * into c from clients where phone = v_phone;
  if found and c.birthday = substr(v_b, 3, 2) || '-' || substr(v_b, 1, 2) then
    insert into portal_attempts(phone, ok) values (v_phone, true);
    return _portal_payload(c);
  end if;
  insert into portal_attempts(phone, ok) values (v_phone, false);
  delete from portal_attempts where at < now() - interval '2 days';
  -- mesma resposta para "número não existe" e "aniversário errado" (não revela quem é cliente)
  return jsonb_build_object('error', case when found and coalesce(c.birthday, '') = '' then 'semaniversario' else 'dados' end);
end $function$;

-- client_cancel(p_id text, p_phone text)
CREATE OR REPLACE FUNCTION public.client_cancel(p_id text, p_phone text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update appointments set status = 'cancelado'
  where id = p_id and client_phone = regexp_replace(p_phone, '\D', '', 'g') and status in ('agendado','confirmado') and date >= current_date;
  if not found then raise exception 'Agendamento não encontrado'; end if;
end $function$;

-- client_cancel_v2(p_id text, p_token text)
CREATE OR REPLACE FUNCTION public.client_cancel_v2(p_id text, p_token text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update appointments a set status = 'cancelado'
  from clients c
  where c.portal_token = p_token and coalesce(p_token, '') <> '' and a.id = p_id and a.client_id = c.id
    and a.status in ('agendado','confirmado') and a.date >= current_date;
  if not found then raise exception 'Agendamento não encontrado'; end if;
end $function$;

-- client_confirm(p_id text, p_token text)
CREATE OR REPLACE FUNCTION public.client_confirm(p_id text, p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a appointments;
begin
  select * into a from appointments where id = p_id and confirm_token = p_token;
  if not found then raise exception 'Link inválido'; end if;
  if a.date < current_date then raise exception 'Este horário já passou'; end if;
  update appointments set status = 'confirmado' where date = a.date and client_phone = a.client_phone and status = 'agendado';
  return confirm_info(p_id, p_token);
end $function$;

-- client_portal(p_phone text)
CREATE OR REPLACE FUNCTION public.client_portal(p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c clients; begin
  select * into c from clients where phone = regexp_replace(p_phone, '\D', '', 'g');
  if not found then return null; end if;
  return jsonb_build_object(
    'client', jsonb_build_object('id', c.id, 'name', c.name, 'birthday', c.birthday),
    'upcoming', coalesce((select jsonb_agg(to_jsonb(a) - 'client_phone' order by a.date, a.time) from appointments a
                 where a.client_id = c.id and a.date >= current_date and a.status in ('agendado','confirmado')), '[]'),
    'last', (select jsonb_build_object('service_ids', a.service_ids, 'barber_id', a.barber_id, 'date', a.date) from appointments a
             where a.client_id = c.id and a.status = 'concluido' order by a.date desc, a.time desc limit 1),
    'sales', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'date', s.date, 'client_id', s.client_id, 'items', s.items, 'benefit', s.benefit, 'loyalty_redeemed', s.loyalty_redeemed))
               from sales s where s.client_id = c.id), '[]'),
    'subscriptions', coalesce((select jsonb_agg(to_jsonb(x)) from subscriptions x where x.client_id = c.id), '[]'),
    'plans', coalesce((select jsonb_agg(to_jsonb(p)) from plans p), '[]'),
    'settings', (select jsonb_build_object('loyalty', loyalty) from settings where id = 'main'),
    'to_review', (select jsonb_build_object('id', s.id, 'date', s.date) from sales s where s.client_id = c.id and s.date >= current_date - 14
                  and not exists(select 1 from reviews r where r.sale_id = s.id) order by s.date desc limit 1)
  );
end $function$;

-- client_stages_passed(p_date date, p_time time without time zone)
CREATE OR REPLACE FUNCTION public.client_stages_passed(p_date date, p_time time without time zone)
 RETURNS integer[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce(array_agg(x), '{}') from unnest(array[1440, 60, 15]) x
  where x >= extract(epoch from ((p_date + p_time) - (now() at time zone coalesce((select value from private_config where key = 'timezone'), 'America/Sao_Paulo')))) / 60
$function$;

-- confirm_info(p_id text, p_token text)
CREATE OR REPLACE FUNCTION public.confirm_info(p_id text, p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a appointments;
begin
  select * into a from appointments where id = p_id and confirm_token = p_token;
  if not found then return null; end if;
  return jsonb_build_object('client', a.client_name, 'date', a.date, 'items', coalesce((
    select jsonb_agg(jsonb_build_object('time', to_char(x.time, 'HH24:MI'), 'status', x.status,
      'barber', split_part((select name from barbers b where b.id = x.barber_id), ' ', 1),
      'services', (select string_agg(s.name, ' + ') from services s where s.id = any(x.service_ids))) order by x.time)
    from appointments x where x.date = a.date and x.client_phone = a.client_phone and x.status in ('agendado', 'confirmado')), '[]'));
end $function$;

-- create_sale(p_sale jsonb)
CREATE OR REPLACE FUNCTION public.create_sale(p_sale jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id text; it jsonb;
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  if not is_desk() and (p_sale->>'barber_id') is distinct from my_barber_id() then raise exception 'Você só pode lançar vendas suas'; end if;
  if not is_desk() and not coalesce((select (privacy->'billingAllowed') ? my_barber_id() from settings where id = 'main'), false) then raise exception 'Cobrança liberada só para a gestão'; end if;
  if nullif(p_sale->>'appointment_id','') is not null then
    perform pg_advisory_xact_lock(hashtext('sale' || (p_sale->>'appointment_id')));
    if exists(select 1 from sales where appointment_id = p_sale->>'appointment_id') then raise exception 'Esse atendimento já foi cobrado. Veja em Caixa → Vendas.'; end if;
  end if;
  insert into sales(date, time, barber_id, client_id, client_name, appointment_id, items, subtotal, discount, total, payment, commission_total, benefit, loyalty_redeemed, installments, card_fee, card_machine)
  values (coalesce((p_sale->>'date')::date, current_date), coalesce((p_sale->>'time')::time, localtime), p_sale->>'barber_id',
          nullif(p_sale->>'client_id',''), coalesce(p_sale->>'client_name','Cliente avulso'), nullif(p_sale->>'appointment_id',''),
          coalesce(p_sale->'items','[]'), (p_sale->>'subtotal')::numeric, coalesce((p_sale->>'discount')::numeric,0),
          (p_sale->>'total')::numeric, coalesce(p_sale->>'payment','pix'), coalesce((p_sale->>'commission_total')::numeric,0),
          nullif(p_sale->'benefit', 'null'::jsonb), coalesce((p_sale->>'loyalty_redeemed')::boolean, false),
          nullif(p_sale->>'installments','')::int, coalesce(nullif(p_sale->>'card_fee','')::numeric, 0), nullif(p_sale->>'card_machine',''))
  returning id into v_id;

  for it in select * from jsonb_array_elements(coalesce(p_sale->'items','[]')) loop
    if it->>'type' in ('product', 'supply') then
      update products set stock = greatest(0, stock - (it->>'qty')::numeric) where id = it->>'refId';
    end if;
  end loop;
  perform pkg_apply(p_sale->'items', 1);

  if nullif(p_sale->>'appointment_id','') is not null then
    update appointments set status = 'concluido', sale_id = v_id, total = (p_sale->>'total')::numeric where id = p_sale->>'appointment_id';
  end if;
  return v_id;
end $function$;

-- delete_photo(p_id text)
CREATE OR REPLACE FUNCTION public.delete_photo(p_id text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p photos;
begin
  select * into p from photos where id = p_id; if not found then return null; end if;
  if not (is_admin() or (is_staff() and p.barber_id = my_barber_id())) then raise exception 'Você só pode excluir fotos suas'; end if;
  delete from photos where id = p_id;
  return nullif(split_part(p.url, '/portfolio/', 2), '');
end $function$;

-- delete_push_subscription(p_endpoint text)
CREATE OR REPLACE FUNCTION public.delete_push_subscription(p_endpoint text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  delete from push_subscriptions where endpoint = p_endpoint and user_id = auth.uid()
$function$;

-- delete_sale(p_id text)
CREATE OR REPLACE FUNCTION public.delete_sale(p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare s sales; it jsonb;
begin
  if not desk_can('refund') then raise exception 'Estorno liberado só para a gestão'; end if;
  select * into s from sales where id = p_id; if not found then return; end if;
  for it in select * from jsonb_array_elements(s.items) loop
    if it->>'type' in ('product', 'supply') then update products set stock = stock + (it->>'qty')::numeric where id = it->>'refId'; end if;
  end loop;
  perform pkg_apply(s.items, -1);
  for it in select * from jsonb_array_elements(s.items) loop
    if it->>'type' = 'package' then
      update packages set payment = 'pendente' where id = it->>'refId';
      delete from packages p where p.id = it->>'refId'
        and not exists (select 1 from jsonb_array_elements(p.items) e where coalesce((e->>'used')::int, 0) > 0);
    end if;
  end loop;
  delete from sales where id = p_id;
  if not exists(select 1 from sales where appointment_id = s.appointment_id) then
    update appointments set status = 'confirmado', sale_id = null where id = s.appointment_id;
  else
    update appointments set sale_id = (select id from sales where appointment_id = s.appointment_id limit 1) where id = s.appointment_id;
  end if;
end $function$;

-- desk_can(p_key text)
CREATE OR REPLACE FUNCTION public.desk_can(p_key text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select is_admin() or (
    exists(select 1 from staff where user_id = auth.uid() and role = 'reception')
    and coalesce(
      (select case jsonb_typeof(privacy->'reception'->p_key) when 'boolean' then (privacy->'reception'->>p_key)::boolean end from settings where id = 'main'),
      p_key in ('blocks', 'cash')
    )
  )
$function$;

-- edit_sale(p_id text, p_sale jsonb)
CREATE OR REPLACE FUNCTION public.edit_sale(p_id text, p_sale jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare s sales; it jsonb;
begin
  if not desk_can('fixSale') then raise exception 'Correção de atendimento liberada só para a gestão'; end if;
  select * into s from sales where id = p_id; if not found then raise exception 'Venda não encontrada'; end if;
  for it in select * from jsonb_array_elements(s.items) loop
    if it->>'type' in ('product', 'supply') then update products set stock = stock + (it->>'qty')::numeric where id = it->>'refId'; end if;
  end loop;
  perform pkg_apply(s.items, -1);
  for it in select * from jsonb_array_elements(coalesce(p_sale->'items','[]')) loop
    if it->>'type' in ('product', 'supply') then update products set stock = greatest(0, stock - (it->>'qty')::numeric) where id = it->>'refId'; end if;
  end loop;
  perform pkg_apply(p_sale->'items', 1);
  update sales set
    date = coalesce(nullif(p_sale->>'date','')::date, date),
    barber_id = coalesce(nullif(p_sale->>'barber_id',''), barber_id),
    items = coalesce(p_sale->'items', items),
    subtotal = coalesce((p_sale->>'subtotal')::numeric, subtotal),
    discount = coalesce((p_sale->>'discount')::numeric, 0),
    total = coalesce((p_sale->>'total')::numeric, total),
    payment = coalesce(p_sale->>'payment', payment),
    commission_total = coalesce((p_sale->>'commission_total')::numeric, 0),
    benefit = nullif(p_sale->'benefit', 'null'::jsonb)
  where id = p_id;
  if s.appointment_id is not null then
    update appointments set
      barber_id = coalesce(nullif(p_sale->>'barber_id',''), barber_id),
      total = coalesce((p_sale->>'total')::numeric, total),
      service_ids = coalesce((select array_agg(e->>'refId') from jsonb_array_elements(p_sale->'items') e where e->>'type' = 'service'), service_ids)
    where id = s.appointment_id;
  end if;
end $function$;

-- get_busy(p_date date)
CREATE OR REPLACE FUNCTION public.get_busy(p_date date)
 RETURNS TABLE(barber_id text, "time" text, duration integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select a.barber_id, to_char(a.time, 'HH24:MI'), a.duration
  from appointments a
  where a.date = p_date and a.status not in ('cancelado','faltou')
  union all
  select b.barber_id, coalesce(to_char(b.start, 'HH24:MI'), '00:00'),
         case when b.start is null then 1440 else (extract(epoch from (b."end" - b.start)) / 60)::int end
  from blocks b where b.date = p_date
  union all -- sala dividida: o horário de uma ocupa a sala para a outra
  select b2.id, to_char(a.time, 'HH24:MI'), a.duration
  from appointments a join barbers b1 on b1.id = a.barber_id
  join barbers b2 on b2.id <> b1.id and lower(trim(b2.room)) = lower(trim(b1.room))
  where a.date = p_date and a.status not in ('cancelado','faltou') and coalesce(trim(b1.room), '') <> ''
    and exists(select 1 from services s where s.id = any(a.service_ids) and not s.no_room)
$function$;

-- is_admin()
CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists(select 1 from staff where user_id = auth.uid() and role = 'admin') $function$;

-- is_desk()
CREATE OR REPLACE FUNCTION public.is_desk()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists(select 1 from staff where user_id = auth.uid() and role in ('admin', 'reception')) $function$;

-- is_staff()
CREATE OR REPLACE FUNCTION public.is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists(select 1 from staff where user_id = auth.uid()) $function$;

-- join_waitlist(p_date date, p_barber_id text, p_period text, p_name text, p_phone text, p_service_ids text[])
CREATE OR REPLACE FUNCTION public.join_waitlist(p_date date, p_barber_id text, p_period text, p_name text, p_phone text, p_service_ids text[])
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id text; begin
  if p_date < current_date then raise exception 'Data inválida'; end if;
  insert into waitlist(date, barber_id, period, client_name, phone, service_ids)
  values (p_date, nullif(p_barber_id, ''), coalesce(p_period, 'qualquer'), p_name, regexp_replace(p_phone, '\D', '', 'g'), coalesce(p_service_ids, '{}'))
  returning id into v_id; return v_id;
end $function$;

-- link_reception(p_email text, p_name text)
CREATE OR REPLACE FUNCTION public.link_reception(p_email text, p_name text DEFAULT 'Recepção'::text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
declare u uuid;
begin
  if not is_admin() then raise exception 'Somente a gestão'; end if;
  select id into u from auth.users where lower(email) = lower(trim(p_email));
  if u is null then raise exception 'Nenhum usuário com esse e-mail. Crie o acesso primeiro.'; end if;
  if exists(select 1 from staff where user_id = u and role = 'admin') then raise exception 'Esse e-mail é da gestão'; end if;
  insert into staff(user_id, role, name, barber_id, email) values (u, 'reception', coalesce(nullif(trim(p_name), ''), 'Recepção'), null, lower(trim(p_email)))
  on conflict (user_id) do update set role = 'reception', name = excluded.name, barber_id = null, email = excluded.email;
  return 'ok';
end $function$;

-- link_staff(p_email text, p_barber_id text)
CREATE OR REPLACE FUNCTION public.link_staff(p_email text, p_barber_id text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
declare u uuid; b barbers;
begin
  if not is_admin() then raise exception 'Somente a gestão'; end if;
  select id into u from auth.users where lower(email) = lower(trim(p_email));
  if u is null then raise exception 'Nenhum usuário com esse e-mail. Crie o usuário em Authentication → Users primeiro.'; end if;
  select * into b from barbers where id = p_barber_id;
  if not found then raise exception 'Profissional não encontrada'; end if;
  if exists(select 1 from staff where user_id = u and role = 'admin') then raise exception 'Esse e-mail é da gestão'; end if;
  delete from staff where barber_id = p_barber_id and user_id <> u;
  insert into staff(user_id, role, name, barber_id, email) values (u, 'barber', b.name, b.id, lower(trim(p_email)))
  on conflict (user_id) do update set role = 'barber', name = excluded.name, barber_id = excluded.barber_id, email = excluded.email;
  return 'ok';
end $function$;

-- mark_announcement_read(p_id text)
CREATE OR REPLACE FUNCTION public.mark_announcement_read(p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me text := coalesce(my_barber_id(), 'admin');
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  update announcements set reads = reads || jsonb_build_object(me, now()) where id = p_id;
end $function$;

-- my_barber_id()
CREATE OR REPLACE FUNCTION public.my_barber_id()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select barber_id from staff where user_id = auth.uid() $function$;

-- overlap_cap(p_barber_id text)
CREATE OR REPLACE FUNCTION public.overlap_cap(p_barber_id text)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select case when is_staff() and coalesce((select (privacy->'overlap'->'barbers') ? p_barber_id from settings where id = 'main'), false)
    then greatest(2, coalesce((select (privacy->'overlap'->>'max')::int from settings where id = 'main'), 2)) else 1 end
$function$;

-- pkg_apply(p_items jsonb, p_sign integer)
CREATE OR REPLACE FUNCTION public.pkg_apply(p_items jsonb, p_sign integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare it jsonb;
begin
  for it in select * from jsonb_array_elements(coalesce(p_items, '[]')) loop
    if nullif(it->>'packageId', '') is not null then
      update packages p set items = (
        select jsonb_agg(case when e->>'serviceId' = it->>'refId'
          then jsonb_set(e, '{used}', to_jsonb(greatest(0, coalesce((e->>'used')::int, 0) + p_sign * coalesce((it->>'qty')::int, 1))))
          else e end order by o)
        from jsonb_array_elements(p.items) with ordinality t(e, o))
      where p.id = it->>'packageId';
    end if;
  end loop;
end $function$;

-- pro_data(p_since timestamp with time zone)
CREATE OR REPLACE FUNCTION public.pro_data(p_since timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me text := my_barber_id(); hide boolean;
begin
  if me is null then raise exception 'Sem permissão'; end if;
  select coalesce((privacy->>'hideContacts')::boolean, true) into hide from settings where id = 'main';
  return jsonb_build_object(
    'appointments', coalesce((select jsonb_agg(case when hide then to_jsonb(a) || jsonb_build_object('client_phone', '', 'client_phone_last4', case when length(regexp_replace(a.client_phone, '\D', '', 'g')) >= 10 then right(regexp_replace(a.client_phone, '\D', '', 'g'), 4) else '' end) else to_jsonb(a) end)
                   from appointments a where a.barber_id = me and a.date >= current_date - 120 and (p_since is null or a.updated_at > p_since)), '[]'),
    'clients', coalesce((select jsonb_agg(case when hide then to_jsonb(c) || jsonb_build_object('phone', '', 'phone_last4', case when length(regexp_replace(c.phone, '\D', '', 'g')) >= 10 then right(regexp_replace(c.phone, '\D', '', 'g'), 4) else '' end) else to_jsonb(c) end)
                   from clients c where p_since is null or c.updated_at > p_since), '[]')
  );
end $function$;

-- pro_update_appointment(p_id text, p_patch jsonb)
CREATE OR REPLACE FUNCTION public.pro_update_appointment(p_id text, p_patch jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a appointments; v_date date; v_time time; v_svc text[]; v_dur int; v_total numeric;
begin
  if not exists(select 1 from appointments where id = p_id and barber_id = my_barber_id()) then raise exception 'Agendamento não encontrado'; end if;
  if p_patch ? 'status' and p_patch->>'status' not in ('agendado','confirmado','faltou','cancelado') then raise exception 'Status inválido'; end if;
  if p_patch ? 'usage' then
    if jsonb_typeof(p_patch->'usage') <> 'object' then raise exception 'Dados inválidos'; end if;
    if (select status from appointments where id = p_id) not in ('agendado', 'confirmado') then raise exception 'Esse atendimento já foi fechado'; end if;
  end if;
  -- remarcar / trocar serviços na própria agenda (preço e tempo saem do banco)
  if p_patch ?| array['date', 'time', 'service_ids'] then
    select * into a from appointments where id = p_id;
    if a.status not in ('agendado', 'confirmado') then raise exception 'Esse agendamento não pode mais ser editado'; end if;
    v_date := coalesce((p_patch->>'date')::date, a.date);
    v_time := coalesce((p_patch->>'time')::time, a.time);
    v_svc := case when p_patch ? 'service_ids' then array(select jsonb_array_elements_text(p_patch->'service_ids')) else a.service_ids end;
    if cardinality(v_svc) = 0 then v_svc := a.service_ids; end if;
    if v_date < current_date then raise exception 'Data inválida'; end if;
    if exists(select 1 from barbers where id = a.barber_id and cardinality(service_ids) > 0 and not (v_svc <@ service_ids)) then raise exception 'Você não faz esse serviço'; end if;
    select coalesce(sum(s.price),0), coalesce(sum(coalesce(nullif(b.service_overrides->s.id->>'duration', '')::int, s.duration)),0)
      into v_total, v_dur
      from services s cross join (select service_overrides from barbers where id = a.barber_id) b where s.id = any(v_svc);
    if v_dur = 0 then raise exception 'Serviço inválido'; end if;
    if (select count(*) from appointments x where x.id <> p_id and x.barber_id = a.barber_id and x.date = v_date and x.status not in ('cancelado','faltou')
      and v_time < x.time + make_interval(mins => x.duration) and v_time + make_interval(mins => v_dur) > x.time) >= overlap_cap(a.barber_id)
    then raise exception 'Conflito com outro agendamento nesse horário'; end if;
    update appointments set date = v_date, time = v_time, service_ids = v_svc, duration = v_dur, total = v_total where id = p_id;
  end if;
  update appointments set
    status = coalesce(p_patch->>'status', status),
    notes = coalesce(p_patch->>'notes', notes),
    usage = coalesce(p_patch->'usage', usage)
  where id = p_id;
end $function$;

-- pro_update_client(p_id text, p_patch jsonb)
CREATE OR REPLACE FUNCTION public.pro_update_client(p_id text, p_patch jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  update clients set
    notes = coalesce(p_patch->>'notes', notes),
    anamnese = coalesce(p_patch->'anamnese', anamnese),
    birthday = coalesce(nullif(p_patch->>'birthday', ''), birthday)
  where id = p_id;
end $function$;

-- push_client_reminders()
CREATE OR REPLACE FUNCTION public.push_client_reminders()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare tz text; local_now timestamp; r record;
begin
  if coalesce((select (notify->>'clientReminders')::boolean from settings where id = 'main'), true) = false then return; end if;
  select coalesce((select value from private_config where key = 'timezone'), 'America/Sao_Paulo') into tz;
  local_now := (now() at time zone tz);
  for r in
    select a.id, st.stage from appointments a
    cross join lateral (select min(x) as stage from unnest(array[1440, 60, 15]) x
                        where x >= extract(epoch from ((a.date + a.time) - local_now)) / 60) st
    where a.status in ('agendado', 'confirmado')
      and (a.date + a.time) > local_now and (a.date + a.time) <= local_now + interval '1 day'
      and st.stage is not null and not (st.stage = any(a.client_reminded))
      and exists(select 1 from client_push c where c.phone = a.client_phone)
  loop
    update appointments set client_reminded = array(select x from unnest(array[1440, 60, 15]) x where x >= r.stage) where id = r.id;
    perform push_dispatch('client_reminder', jsonb_build_object('id', r.id, 'stage', r.stage));
  end loop;
exception when others then raise warning 'push_client_reminders: %', sqlerrm;
end $function$;

-- push_daily_summary()
CREATE OR REPLACE FUNCTION public.push_daily_summary()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare tz text; hhmm text; local_now timestamp; last text;
begin
  select coalesce((select value from private_config where key = 'timezone'), 'America/Sao_Paulo') into tz;
  select coalesce(notify->>'summaryTime', '07:30') into hhmm from settings where id = 'main';
  if coalesce(hhmm, '') = '' then return; end if;
  local_now := (now() at time zone tz);
  if (local_now::time - hhmm::time) not between interval '0' and interval '3 hours' then return; end if;
  select value into last from private_config where key = 'summary_sent';
  if last = local_now::date::text then return; end if;
  insert into private_config(key, value) values ('summary_sent', local_now::date::text)
    on conflict (key) do update set value = excluded.value;
  perform push_dispatch('summary', jsonb_build_object('date', local_now::date));
  -- faxina diária: históricos técnicos não ocupam o espaço do banco
  begin delete from cron.job_run_details where end_time < now() - interval '3 days'; exception when others then null; end;
  begin delete from net._http_response where created < now() - interval '1 day'; exception when others then null; end;
exception when others then raise warning 'push_daily_summary: %', sqlerrm;
end $function$;

-- push_dispatch(p_type text, p_payload jsonb)
CREATE OR REPLACE FUNCTION public.push_dispatch(p_type text, p_payload jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare u text; s text;
begin
  select value into u from private_config where key = 'push_function_url';
  select value into s from private_config where key = 'push_secret';
  if u is null or s is null then return; end if;
  perform net.http_post(
    url := u,
    body := jsonb_build_object('type', p_type) || coalesce(p_payload, '{}'::jsonb),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', s)
  );
exception when others then
  raise warning 'push_dispatch: %', sqlerrm;
end $function$;

-- push_reminders()
CREATE OR REPLACE FUNCTION public.push_reminders()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare tz text; mins int; local_now timestamp; ids text[];
begin
  select coalesce((select value from private_config where key = 'timezone'), 'America/Sao_Paulo') into tz;
  select coalesce((notify->>'reminderMinutes')::int, 15) into mins from settings where id = 'main';
  perform push_daily_summary();
  perform push_client_reminders();
  if coalesce(mins, 0) <= 0 then return 0; end if;
  local_now := (now() at time zone tz);
  with due as (
    update appointments a set reminded_at = now()
    where a.date = local_now::date and a.status in ('agendado', 'confirmado') and a.reminded_at is null
      and (a.date + a.time) >= local_now and (a.date + a.time) <= local_now + make_interval(mins => mins)
    returning a.id
  ) select array_agg(id) into ids from due;
  if ids is null then return 0; end if;
  perform push_dispatch('reminder', jsonb_build_object('ids', to_jsonb(ids)));
  return coalesce(array_length(ids, 1), 0);
end $function$;

-- review_target(p_sale_id text)
CREATE OR REPLACE FUNCTION public.review_target(p_sale_id text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object('sale_id', s.id, 'client_first', split_part(s.client_name, ' ', 1), 'barber_id', s.barber_id,
    'barber_name', (select name from barbers b where b.id = s.barber_id), 'date', s.date,
    'services', (select string_agg(i->>'name', ' + ') from jsonb_array_elements(s.items) i where i->>'type' = 'service'),
    'reviewed', exists(select 1 from reviews r where r.sale_id = s.id))
  from sales s where s.id = p_sale_id
$function$;

-- save_client_push(p_endpoint text, p_keys jsonb, p_phone text, p_user_agent text)
CREATE OR REPLACE FUNCTION public.save_client_push(p_endpoint text, p_keys jsonb, p_phone text, p_user_agent text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if length(v) < 10 or not exists(select 1 from clients where phone = v) then raise exception 'Faça um agendamento com este número primeiro'; end if;
  if coalesce(p_endpoint, '') = '' or p_keys is null then raise exception 'Aparelho inválido'; end if;
  insert into client_push(endpoint, phone, keys, user_agent) values (p_endpoint, v, p_keys, left(coalesce(p_user_agent, ''), 300))
  on conflict (endpoint) do update set phone = excluded.phone, keys = excluded.keys, user_agent = excluded.user_agent;
end $function$;

-- save_client_push_v2(p_endpoint text, p_keys jsonb, p_phone text, p_token text, p_user_agent text)
CREATE OR REPLACE FUNCTION public.save_client_push_v2(p_endpoint text, p_keys jsonb, p_phone text, p_token text DEFAULT NULL::text, p_user_agent text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if coalesce(p_token, '') <> '' then
    select phone into v from clients where portal_token = p_token;
    if v is null then raise exception 'Link inválido. Peça um novo para a clínica.'; end if;
  elsif length(v) < 10 or not exists(select 1 from appointments where client_phone = v and source = 'online' and created_at > now() - interval '1 hour') then
    raise exception 'Para ativar os lembretes, entre em Meus horários pelo seu link.';
  end if;
  if coalesce(p_endpoint, '') = '' or p_keys is null then raise exception 'Aparelho inválido'; end if;
  insert into client_push(endpoint, phone, keys, user_agent) values (p_endpoint, v, p_keys, left(coalesce(p_user_agent, ''), 300))
  on conflict (endpoint) do update set phone = excluded.phone, keys = excluded.keys, user_agent = excluded.user_agent;
end $function$;

-- save_push_subscription(p_endpoint text, p_keys jsonb, p_user_agent text)
CREATE OR REPLACE FUNCTION public.save_push_subscription(p_endpoint text, p_keys jsonb, p_user_agent text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare st staff;
begin
  select * into st from staff where user_id = auth.uid();
  if not found then raise exception 'Sem permissão'; end if;
  insert into push_subscriptions(endpoint, user_id, role, barber_id, keys, user_agent)
  values (p_endpoint, st.user_id, st.role, st.barber_id, p_keys, left(coalesce(p_user_agent, ''), 300))
  on conflict (endpoint) do update set user_id = excluded.user_id, role = excluded.role, barber_id = excluded.barber_id, keys = excluded.keys, user_agent = excluded.user_agent;
end $function$;

-- server_now()
CREATE OR REPLACE FUNCTION public.server_now()
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
AS $function$ select now() $function$;

-- staff_book_client(p_client_id text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_notes text)
CREATE OR REPLACE FUNCTION public.staff_book_client(p_client_id text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_notes text DEFAULT ''::text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c clients;
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  select * into c from clients where id = p_client_id;
  if not found then raise exception 'Cliente não encontrada'; end if;
  if length(regexp_replace(c.phone, '\D', '', 'g')) < 10 then raise exception 'Essa cliente está sem WhatsApp no cadastro. Toque em "Adicionar WhatsApp" na ficha e agende de novo.'; end if;
  return book_appointment(c.name, c.phone, p_barber_id, p_service_ids, p_date, p_time, p_duration, p_total, 'balcao', coalesce(p_notes, ''), null, null);
end $function$;

-- staff_set_client_phone(p_id text, p_phone text)
CREATE OR REPLACE FUNCTION public.staff_set_client_phone(p_id text, p_phone text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare ph text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  if not is_desk() and not exists(select 1 from appointments where client_id = p_id and barber_id = my_barber_id()) then
    raise exception 'Você só pode alterar o WhatsApp de clientes da sua agenda'; end if;
  if length(ph) < 10 or length(ph) > 13 then raise exception 'WhatsApp inválido: use DDD + número'; end if;
  if not exists(select 1 from clients where id = p_id) then raise exception 'Cliente não encontrada'; end if;
  if exists(select 1 from clients where phone = ph and id <> p_id) then raise exception 'Esse WhatsApp já é de outra cliente'; end if;
  update clients set phone = ph where id = p_id;
  update appointments set client_phone = ph where client_id = p_id and date >= current_date and status in ('agendado', 'confirmado');
  return right(ph, 4);
end $function$;

-- staff_set_credit(p_id text, p_credit numeric, p_debt_due date)
CREATE OR REPLACE FUNCTION public.staff_set_credit(p_id text, p_credit numeric, p_debt_due date DEFAULT NULL::date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_old numeric;
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  select coalesce(credit, 0) into v_old from clients where id = p_id for update;
  if not found then raise exception 'Cliente não encontrada'; end if;
  if not is_admin() and p_credit > v_old then raise exception 'Só a gestão pode aumentar o saldo da cliente'; end if;
  update clients set credit = round(p_credit, 2), debt_due = coalesce(p_debt_due, debt_due) where id = p_id;
end $function$;

-- staff_set_product_unit(p_id text, p_unit text)
CREATE OR REPLACE FUNCTION public.staff_set_product_unit(p_id text, p_unit text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  if not is_desk() and not coalesce((select (privacy->'billingAllowed') ? my_barber_id() from settings where id = 'main'), false) then raise exception 'Sem permissão'; end if;
  if p_unit not in ('un', 'UI', 'ml', 'mg', 'g', 'frasco', 'ampola', 'seringa', 'par', 'cx') then raise exception 'Unidade inválida'; end if;
  update products set unit = p_unit where id = p_id;
end $function$;

-- staff_upsert_client(p_name text, p_phone text)
CREATE OR REPLACE FUNCTION public.staff_upsert_client(p_name text, p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c clients; ph text := regexp_replace(p_phone, '\D', '', 'g');
begin
  if not is_staff() then raise exception 'Sem permissão'; end if;
  if length(ph) < 10 then raise exception 'WhatsApp inválido'; end if;
  insert into clients(name, phone) values (p_name, ph) on conflict (phone) do nothing;
  select * into c from clients where phone = ph;
  return case when is_desk() or not coalesce((select (privacy->>'hideContacts')::boolean from settings where id = 'main'), true)
              then to_jsonb(c) else to_jsonb(c) || jsonb_build_object('phone', '', 'phone_last4', right(ph, 4)) end;
end $function$;

-- submit_review(p_sale_id text, p_stars integer, p_comment text)
CREATE OR REPLACE FUNCTION public.submit_review(p_sale_id text, p_stars integer, p_comment text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare s sales; begin
  select * into s from sales where id = p_sale_id; if not found then raise exception 'Atendimento não encontrado'; end if;
  if s.date < current_date - 30 then raise exception 'Este link de avaliação expirou'; end if;
  insert into reviews(sale_id, barber_id, client_name, stars, comment) values (s.id, s.barber_id, s.client_name, greatest(1, least(5, p_stars)), left(coalesce(p_comment, ''), 500));
exception when unique_violation then raise exception 'Este atendimento já foi avaliado. Obrigado!';
end $function$;

-- touch_updated_at()
CREATE OR REPLACE FUNCTION public.touch_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin new.updated_at := now(); return new; end $function$;

-- trg_client_reminded()
CREATE OR REPLACE FUNCTION public.trg_client_reminded()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin new.client_reminded := client_stages_passed(new.date, new.time); return new; end $function$;

-- trg_online_limits()
CREATE OR REPLACE FUNCTION public.trg_online_limits()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.source = 'online' then
    if (select count(*) from appointments where client_phone = new.client_phone and status in ('agendado','confirmado') and date >= current_date) >= 10 then
      raise exception 'Você já tem vários horários marcados. Para marcar mais, fale com a clínica no WhatsApp.'; end if;
    if (select count(*) from appointments where client_phone = new.client_phone and source = 'online' and created_at > now() - interval '10 minutes') >= 8 then
      raise exception 'Muitos agendamentos seguidos. Tente de novo em alguns minutos.'; end if;
    if (select count(*) from appointments where source = 'online' and created_at > now() - interval '1 minute') >= 40 then
      raise exception 'Muitos agendamentos agora. Tente de novo em instantes.'; end if;
  end if;
  return new;
end $function$;

-- trg_push_announcement()
CREATE OR REPLACE FUNCTION public.trg_push_announcement()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.active then perform push_dispatch('announcement', jsonb_build_object('id', new.id)); end if;
  return new;
end $function$;

-- trg_push_appointment()
CREATE OR REPLACE FUNCTION public.trg_push_appointment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.status in ('agendado', 'confirmado') then perform push_dispatch('appointment', jsonb_build_object('id', new.id, 'actor', auth.uid())); end if;
  return new;
end $function$;

-- trg_push_appointment_change()
CREATE OR REPLACE FUNCTION public.trg_push_appointment_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare k text;
begin
  if new.status = 'cancelado' and old.status in ('agendado', 'confirmado') then k := 'cancel';
  elsif new.status = 'faltou' and old.status <> 'faltou' then k := 'noshow';
  elsif new.status in ('agendado', 'confirmado') and old.status in ('agendado', 'confirmado')
        and (new.date <> old.date or new.time <> old.time or new.barber_id <> old.barber_id) then k := 'reschedule';
  elsif new.status = 'confirmado' and old.status = 'agendado' then k := 'confirm';
  elsif new.status in ('agendado', 'confirmado') and old.status in ('cancelado', 'faltou') then k := 'restore';
  end if;
  if k is not null then
    perform push_dispatch('change', jsonb_build_object('id', new.id, 'kind', k, 'actor', auth.uid(),
      'old_date', old.date, 'old_time', old.time, 'old_barber', old.barber_id));
  end if;
  if k = 'reschedule' then new.reminded_at := null; new.client_reminded := client_stages_passed(new.date, new.time); end if;
  return new;
end $function$;

-- trg_push_review()
CREATE OR REPLACE FUNCTION public.trg_push_review()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin perform push_dispatch('review', jsonb_build_object('id', new.id)); return new; end $function$;

-- trg_push_sale()
CREATE OR REPLACE FUNCTION public.trg_push_sale()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin perform push_dispatch('sale', jsonb_build_object('id', new.id, 'actor', auth.uid())); return new; end $function$;

-- trg_push_stock()
CREATE OR REPLACE FUNCTION public.trg_push_stock()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare lim numeric;
begin
  select coalesce((notify->>'lowStock')::numeric, 3) into lim from settings where id = 'main';
  lim := coalesce(lim, 3);
  if lim > 0 and new.active and new.stock <= lim and old.stock > lim then
    perform push_dispatch('stock', jsonb_build_object('id', new.id));
  end if;
  return new;
end $function$;

-- trg_push_waitlist()
CREATE OR REPLACE FUNCTION public.trg_push_waitlist()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin perform push_dispatch('waitlist', jsonb_build_object('id', new.id, 'actor', auth.uid())); return new; end $function$;

-- trg_waitlist_limits()
CREATE OR REPLACE FUNCTION public.trg_waitlist_limits()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_staff() and (select count(*) from waitlist where phone = new.phone and created_at = current_date) >= 3 then
    raise exception 'Você já entrou na lista de espera hoje. A clínica vai te avisar.'; end if;
  return new;
end $function$;

-- unlink_reception(p_email text)
CREATE OR REPLACE FUNCTION public.unlink_reception(p_email text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'Somente a gestão'; end if;
  delete from staff where role = 'reception' and lower(email) = lower(trim(p_email));
end $function$;

-- ---------- View ----------
create or replace view public.barbers_public as
 SELECT id,
    name,
    color,
    days_off,
    active,
    bio,
    service_ids,
    lunch,
    room,
    photo,
    COALESCE(( SELECT jsonb_object_agg(e.key, (e.value -> 'duration'::text)) AS jsonb_object_agg
           FROM jsonb_each(b.service_overrides) e(key, value)
          WHERE (COALESCE((e.value ->> 'duration'::text), ''::text) <> ''::text)), '{}'::jsonb) AS durations,
    COALESCE(( SELECT avg(r.stars) AS avg
           FROM reviews r
          WHERE (r.barber_id = b.id)), (0)::numeric) AS rating_avg,
    ( SELECT count(*) AS count
           FROM reviews r
          WHERE (r.barber_id = b.id)) AS rating_count
   FROM barbers b
  WHERE active;

-- ---------- Permissões de execução das funções ----------
revoke execute on function public._portal_payload(c clients) from public;
grant execute on function public._portal_payload(c clients) to service_role;
grant execute on function public.adjust_sale(p_id text, p_items jsonb, p_discount numeric, p_total numeric, p_commission_total numeric, p_payment text) to anon;
grant execute on function public.adjust_sale(p_id text, p_items jsonb, p_discount numeric, p_total numeric, p_commission_total numeric, p_payment text) to authenticated;
grant execute on function public.adjust_sale(p_id text, p_items jsonb, p_discount numeric, p_total numeric, p_commission_total numeric, p_payment text) to service_role;
grant execute on function public.admin_delete_client(p_id text) to anon;
grant execute on function public.admin_delete_client(p_id text) to authenticated;
grant execute on function public.admin_delete_client(p_id text) to service_role;
grant execute on function public.admin_forget_client(p_id text) to anon;
grant execute on function public.admin_forget_client(p_id text) to authenticated;
grant execute on function public.admin_forget_client(p_id text) to service_role;
grant execute on function public.admin_merge_clients(p_from text, p_to text) to anon;
grant execute on function public.admin_merge_clients(p_from text, p_to text) to authenticated;
grant execute on function public.admin_merge_clients(p_from text, p_to text) to service_role;
grant execute on function public.book_appointment(p_client_name text, p_client_phone text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_source text, p_notes text, p_birthday text, p_promo jsonb) to anon;
grant execute on function public.book_appointment(p_client_name text, p_client_phone text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_source text, p_notes text, p_birthday text, p_promo jsonb) to authenticated;
grant execute on function public.book_appointment(p_client_name text, p_client_phone text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_source text, p_notes text, p_birthday text, p_promo jsonb) to service_role;
grant execute on function public.booking_profile(p_phone text) to anon;
grant execute on function public.booking_profile(p_phone text) to authenticated;
grant execute on function public.booking_profile(p_phone text) to service_role;
grant execute on function public.client_access(p_token text, p_phone text, p_birthday text) to anon;
grant execute on function public.client_access(p_token text, p_phone text, p_birthday text) to authenticated;
grant execute on function public.client_access(p_token text, p_phone text, p_birthday text) to service_role;
revoke execute on function public.client_cancel(p_id text, p_phone text) from public;
grant execute on function public.client_cancel(p_id text, p_phone text) to service_role;
grant execute on function public.client_cancel_v2(p_id text, p_token text) to anon;
grant execute on function public.client_cancel_v2(p_id text, p_token text) to authenticated;
grant execute on function public.client_cancel_v2(p_id text, p_token text) to service_role;
grant execute on function public.client_confirm(p_id text, p_token text) to anon;
grant execute on function public.client_confirm(p_id text, p_token text) to authenticated;
grant execute on function public.client_confirm(p_id text, p_token text) to service_role;
revoke execute on function public.client_portal(p_phone text) from public;
grant execute on function public.client_portal(p_phone text) to service_role;
grant execute on function public.client_stages_passed(p_date date, p_time time without time zone) to anon;
grant execute on function public.client_stages_passed(p_date date, p_time time without time zone) to authenticated;
grant execute on function public.client_stages_passed(p_date date, p_time time without time zone) to service_role;
grant execute on function public.confirm_info(p_id text, p_token text) to anon;
grant execute on function public.confirm_info(p_id text, p_token text) to authenticated;
grant execute on function public.confirm_info(p_id text, p_token text) to service_role;
grant execute on function public.create_sale(p_sale jsonb) to anon;
grant execute on function public.create_sale(p_sale jsonb) to authenticated;
grant execute on function public.create_sale(p_sale jsonb) to service_role;
grant execute on function public.delete_photo(p_id text) to anon;
grant execute on function public.delete_photo(p_id text) to authenticated;
grant execute on function public.delete_photo(p_id text) to service_role;
grant execute on function public.delete_push_subscription(p_endpoint text) to anon;
grant execute on function public.delete_push_subscription(p_endpoint text) to authenticated;
grant execute on function public.delete_push_subscription(p_endpoint text) to service_role;
grant execute on function public.delete_sale(p_id text) to anon;
grant execute on function public.delete_sale(p_id text) to authenticated;
grant execute on function public.delete_sale(p_id text) to service_role;
grant execute on function public.desk_can(p_key text) to anon;
grant execute on function public.desk_can(p_key text) to authenticated;
grant execute on function public.desk_can(p_key text) to service_role;
grant execute on function public.edit_sale(p_id text, p_sale jsonb) to anon;
grant execute on function public.edit_sale(p_id text, p_sale jsonb) to authenticated;
grant execute on function public.edit_sale(p_id text, p_sale jsonb) to service_role;
grant execute on function public.get_busy(p_date date) to anon;
grant execute on function public.get_busy(p_date date) to authenticated;
grant execute on function public.get_busy(p_date date) to service_role;
grant execute on function public.is_admin() to anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_admin() to service_role;
grant execute on function public.is_desk() to anon;
grant execute on function public.is_desk() to authenticated;
grant execute on function public.is_desk() to service_role;
grant execute on function public.is_staff() to anon;
grant execute on function public.is_staff() to authenticated;
grant execute on function public.is_staff() to service_role;
grant execute on function public.join_waitlist(p_date date, p_barber_id text, p_period text, p_name text, p_phone text, p_service_ids text[]) to anon;
grant execute on function public.join_waitlist(p_date date, p_barber_id text, p_period text, p_name text, p_phone text, p_service_ids text[]) to authenticated;
grant execute on function public.join_waitlist(p_date date, p_barber_id text, p_period text, p_name text, p_phone text, p_service_ids text[]) to service_role;
grant execute on function public.link_reception(p_email text, p_name text) to anon;
grant execute on function public.link_reception(p_email text, p_name text) to authenticated;
grant execute on function public.link_reception(p_email text, p_name text) to service_role;
grant execute on function public.link_staff(p_email text, p_barber_id text) to anon;
grant execute on function public.link_staff(p_email text, p_barber_id text) to authenticated;
grant execute on function public.link_staff(p_email text, p_barber_id text) to service_role;
grant execute on function public.mark_announcement_read(p_id text) to anon;
grant execute on function public.mark_announcement_read(p_id text) to authenticated;
grant execute on function public.mark_announcement_read(p_id text) to service_role;
grant execute on function public.my_barber_id() to anon;
grant execute on function public.my_barber_id() to authenticated;
grant execute on function public.my_barber_id() to service_role;
grant execute on function public.overlap_cap(p_barber_id text) to anon;
grant execute on function public.overlap_cap(p_barber_id text) to authenticated;
grant execute on function public.overlap_cap(p_barber_id text) to service_role;
revoke execute on function public.pkg_apply(p_items jsonb, p_sign integer) from public;
grant execute on function public.pkg_apply(p_items jsonb, p_sign integer) to service_role;
grant execute on function public.pro_data(p_since timestamp with time zone) to anon;
grant execute on function public.pro_data(p_since timestamp with time zone) to authenticated;
grant execute on function public.pro_data(p_since timestamp with time zone) to service_role;
grant execute on function public.pro_update_appointment(p_id text, p_patch jsonb) to anon;
grant execute on function public.pro_update_appointment(p_id text, p_patch jsonb) to authenticated;
grant execute on function public.pro_update_appointment(p_id text, p_patch jsonb) to service_role;
grant execute on function public.pro_update_client(p_id text, p_patch jsonb) to anon;
grant execute on function public.pro_update_client(p_id text, p_patch jsonb) to authenticated;
grant execute on function public.pro_update_client(p_id text, p_patch jsonb) to service_role;
revoke execute on function public.push_client_reminders() from public;
grant execute on function public.push_client_reminders() to service_role;
revoke execute on function public.push_daily_summary() from public;
grant execute on function public.push_daily_summary() to service_role;
revoke execute on function public.push_dispatch(p_type text, p_payload jsonb) from public;
grant execute on function public.push_dispatch(p_type text, p_payload jsonb) to service_role;
revoke execute on function public.push_reminders() from public;
grant execute on function public.push_reminders() to service_role;
grant execute on function public.review_target(p_sale_id text) to anon;
grant execute on function public.review_target(p_sale_id text) to authenticated;
grant execute on function public.review_target(p_sale_id text) to service_role;
revoke execute on function public.save_client_push(p_endpoint text, p_keys jsonb, p_phone text, p_user_agent text) from public;
grant execute on function public.save_client_push(p_endpoint text, p_keys jsonb, p_phone text, p_user_agent text) to service_role;
grant execute on function public.save_client_push_v2(p_endpoint text, p_keys jsonb, p_phone text, p_token text, p_user_agent text) to anon;
grant execute on function public.save_client_push_v2(p_endpoint text, p_keys jsonb, p_phone text, p_token text, p_user_agent text) to authenticated;
grant execute on function public.save_client_push_v2(p_endpoint text, p_keys jsonb, p_phone text, p_token text, p_user_agent text) to service_role;
grant execute on function public.save_push_subscription(p_endpoint text, p_keys jsonb, p_user_agent text) to anon;
grant execute on function public.save_push_subscription(p_endpoint text, p_keys jsonb, p_user_agent text) to authenticated;
grant execute on function public.save_push_subscription(p_endpoint text, p_keys jsonb, p_user_agent text) to service_role;
grant execute on function public.server_now() to anon;
grant execute on function public.server_now() to authenticated;
grant execute on function public.server_now() to service_role;
grant execute on function public.staff_book_client(p_client_id text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_notes text) to anon;
grant execute on function public.staff_book_client(p_client_id text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_notes text) to authenticated;
grant execute on function public.staff_book_client(p_client_id text, p_barber_id text, p_service_ids text[], p_date date, p_time time without time zone, p_duration integer, p_total numeric, p_notes text) to service_role;
grant execute on function public.staff_set_client_phone(p_id text, p_phone text) to anon;
grant execute on function public.staff_set_client_phone(p_id text, p_phone text) to authenticated;
grant execute on function public.staff_set_client_phone(p_id text, p_phone text) to service_role;
revoke execute on function public.staff_set_credit(p_id text, p_credit numeric, p_debt_due date) from public;
grant execute on function public.staff_set_credit(p_id text, p_credit numeric, p_debt_due date) to authenticated;
grant execute on function public.staff_set_credit(p_id text, p_credit numeric, p_debt_due date) to service_role;
grant execute on function public.staff_set_product_unit(p_id text, p_unit text) to anon;
grant execute on function public.staff_set_product_unit(p_id text, p_unit text) to authenticated;
grant execute on function public.staff_set_product_unit(p_id text, p_unit text) to service_role;
grant execute on function public.staff_upsert_client(p_name text, p_phone text) to anon;
grant execute on function public.staff_upsert_client(p_name text, p_phone text) to authenticated;
grant execute on function public.staff_upsert_client(p_name text, p_phone text) to service_role;
grant execute on function public.submit_review(p_sale_id text, p_stars integer, p_comment text) to anon;
grant execute on function public.submit_review(p_sale_id text, p_stars integer, p_comment text) to authenticated;
grant execute on function public.submit_review(p_sale_id text, p_stars integer, p_comment text) to service_role;
grant execute on function public.touch_updated_at() to anon;
grant execute on function public.touch_updated_at() to authenticated;
grant execute on function public.touch_updated_at() to service_role;
grant execute on function public.trg_client_reminded() to anon;
grant execute on function public.trg_client_reminded() to authenticated;
grant execute on function public.trg_client_reminded() to service_role;
grant execute on function public.trg_online_limits() to anon;
grant execute on function public.trg_online_limits() to authenticated;
grant execute on function public.trg_online_limits() to service_role;
grant execute on function public.trg_push_announcement() to anon;
grant execute on function public.trg_push_announcement() to authenticated;
grant execute on function public.trg_push_announcement() to service_role;
grant execute on function public.trg_push_appointment() to anon;
grant execute on function public.trg_push_appointment() to authenticated;
grant execute on function public.trg_push_appointment() to service_role;
grant execute on function public.trg_push_appointment_change() to anon;
grant execute on function public.trg_push_appointment_change() to authenticated;
grant execute on function public.trg_push_appointment_change() to service_role;
grant execute on function public.trg_push_review() to anon;
grant execute on function public.trg_push_review() to authenticated;
grant execute on function public.trg_push_review() to service_role;
grant execute on function public.trg_push_sale() to anon;
grant execute on function public.trg_push_sale() to authenticated;
grant execute on function public.trg_push_sale() to service_role;
grant execute on function public.trg_push_stock() to anon;
grant execute on function public.trg_push_stock() to authenticated;
grant execute on function public.trg_push_stock() to service_role;
grant execute on function public.trg_push_waitlist() to anon;
grant execute on function public.trg_push_waitlist() to authenticated;
grant execute on function public.trg_push_waitlist() to service_role;
grant execute on function public.trg_waitlist_limits() to anon;
grant execute on function public.trg_waitlist_limits() to authenticated;
grant execute on function public.trg_waitlist_limits() to service_role;
grant execute on function public.unlink_reception(p_email text) to anon;
grant execute on function public.unlink_reception(p_email text) to authenticated;
grant execute on function public.unlink_reception(p_email text) to service_role;

-- ---------- Triggers ----------
CREATE TRIGGER push_new_announcement AFTER INSERT ON public.announcements FOR EACH ROW EXECUTE FUNCTION trg_push_announcement();
CREATE TRIGGER appointments_touch BEFORE UPDATE ON public.appointments FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE TRIGGER client_reminded_init BEFORE INSERT ON public.appointments FOR EACH ROW EXECUTE FUNCTION trg_client_reminded();
CREATE TRIGGER online_limits BEFORE INSERT ON public.appointments FOR EACH ROW EXECUTE FUNCTION trg_online_limits();
CREATE TRIGGER push_change_appointment BEFORE UPDATE ON public.appointments FOR EACH ROW WHEN (((old.status IS DISTINCT FROM new.status) OR (old.date IS DISTINCT FROM new.date) OR (old."time" IS DISTINCT FROM new."time") OR (old.barber_id IS DISTINCT FROM new.barber_id))) EXECUTE FUNCTION trg_push_appointment_change();
CREATE TRIGGER push_new_appointment AFTER INSERT ON public.appointments FOR EACH ROW EXECUTE FUNCTION trg_push_appointment();
CREATE TRIGGER clients_touch BEFORE UPDATE ON public.clients FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE TRIGGER push_low_stock AFTER UPDATE OF stock ON public.products FOR EACH ROW EXECUTE FUNCTION trg_push_stock();
CREATE TRIGGER push_new_review AFTER INSERT ON public.reviews FOR EACH ROW EXECUTE FUNCTION trg_push_review();
CREATE TRIGGER push_new_sale AFTER INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION trg_push_sale();
CREATE TRIGGER push_new_waitlist AFTER INSERT ON public.waitlist FOR EACH ROW EXECUTE FUNCTION trg_push_waitlist();
CREATE TRIGGER waitlist_limits BEFORE INSERT ON public.waitlist FOR EACH ROW EXECUTE FUNCTION trg_waitlist_limits();

-- ---------- RLS ----------
alter table public.announcements enable row level security;
alter table public.appointments enable row level security;
alter table public.barbers enable row level security;
alter table public.blocks enable row level security;
alter table public.cash enable row level security;
alter table public.client_files enable row level security;
alter table public.client_push enable row level security;
alter table public.clients enable row level security;
alter table public.expenses enable row level security;
alter table public.finance_config enable row level security;
alter table public.packages enable row level security;
alter table public.payouts enable row level security;
alter table public.photos enable row level security;
alter table public.plans enable row level security;
alter table public.portal_attempts enable row level security;
alter table public.private_config enable row level security;
alter table public.products enable row level security;
alter table public.promos enable row level security;
alter table public.push_subscriptions enable row level security;
alter table public.recebimentos enable row level security;
alter table public.reviews enable row level security;
alter table public.sales enable row level security;
alter table public.services enable row level security;
alter table public.settings enable row level security;
alter table public.staff enable row level security;
alter table public.subscriptions enable row level security;
alter table public.waitlist enable row level security;

-- ---------- Políticas (schema public) ----------
create policy "ann_admin" on public.announcements as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "ann_read" on public.announcements as permissive for select to authenticated
  using ((is_admin() OR (is_staff() AND ((audience = 'all'::text) OR (audience = my_barber_id())))));
create policy "appts_admin" on public.appointments as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "appts_desk_ins" on public.appointments as permissive for insert to authenticated
  with check (is_desk());
create policy "appts_desk_sel" on public.appointments as permissive for select to authenticated
  using (is_desk());
create policy "appts_desk_upd" on public.appointments as permissive for update to authenticated
  using (is_desk())
  with check (is_desk());
create policy "barbers_admin" on public.barbers as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "barbers_read" on public.barbers as permissive for select to authenticated
  using (is_staff());
create policy "blocks_desk_del" on public.blocks as permissive for delete to authenticated
  using (desk_can('blocks'::text));
create policy "blocks_desk_ins" on public.blocks as permissive for insert to authenticated
  with check (desk_can('blocks'::text));
create policy "blocks_desk_sel" on public.blocks as permissive for select to authenticated
  using (is_desk());
create policy "blocks_desk_upd" on public.blocks as permissive for update to authenticated
  using (desk_can('blocks'::text))
  with check (desk_can('blocks'::text));
create policy "blocks_own_del" on public.blocks as permissive for delete to authenticated
  using ((is_admin() OR (barber_id = my_barber_id())));
create policy "blocks_own_ins" on public.blocks as permissive for insert to authenticated
  with check ((is_admin() OR (barber_id = my_barber_id())));
create policy "blocks_own_upd" on public.blocks as permissive for update to authenticated
  using ((is_admin() OR (barber_id = my_barber_id())))
  with check ((is_admin() OR (barber_id = my_barber_id())));
create policy "blocks_read" on public.blocks as permissive for select to authenticated
  using (is_staff());
create policy "cash_admin" on public.cash as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "cash_desk_ins" on public.cash as permissive for insert to authenticated
  with check (desk_can('cash'::text));
create policy "cash_desk_upd" on public.cash as permissive for update to authenticated
  using (desk_can('cash'::text))
  with check (desk_can('cash'::text));
create policy "cash_read" on public.cash as permissive for select to authenticated
  using (is_staff());
create policy "client_files_admin" on public.client_files as permissive for delete to authenticated
  using (is_admin());
create policy "client_files_insert" on public.client_files as permissive for insert to authenticated
  with check (is_staff());
create policy "client_files_staff" on public.client_files as permissive for select to authenticated
  using (is_staff());
create policy "clients_admin" on public.clients as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "clients_desk_ins" on public.clients as permissive for insert to authenticated
  with check (is_desk());
create policy "clients_desk_sel" on public.clients as permissive for select to authenticated
  using (is_desk());
create policy "clients_desk_upd" on public.clients as permissive for update to authenticated
  using (is_desk())
  with check (is_desk());
create policy "expenses_admin" on public.expenses as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "finance_config_admin" on public.finance_config as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "finance_config_read" on public.finance_config as permissive for select to authenticated
  using (is_staff());
create policy "packages_admin" on public.packages as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "packages_desk_del" on public.packages as permissive for delete to authenticated
  using ((is_desk() AND (payment = 'pendente'::text)));
create policy "packages_desk_ins" on public.packages as permissive for insert to authenticated
  with check (is_desk());
create policy "packages_desk_upd" on public.packages as permissive for update to authenticated
  using (is_desk())
  with check (is_desk());
create policy "packages_read" on public.packages as permissive for select to authenticated
  using (is_staff());
create policy "payouts_admin" on public.payouts as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "payouts_read" on public.payouts as permissive for select to authenticated
  using ((is_admin() OR (barber_id = ( SELECT staff.barber_id
   FROM staff
  WHERE (staff.user_id = auth.uid())))));
create policy "photos_read" on public.photos as permissive for select to public
  using (((NOT private) OR is_staff()));
create policy "photos_staff" on public.photos as permissive for all to authenticated
  using (is_staff())
  with check (is_staff());
create policy "plans_admin" on public.plans as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "plans_read" on public.plans as permissive for select to public
  using (true);
create policy "products_admin" on public.products as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "products_read" on public.products as permissive for select to authenticated
  using (is_staff());
create policy "promos_admin" on public.promos as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "promos_read" on public.promos as permissive for select to public
  using (true);
create policy "recebimentos_admin" on public.recebimentos as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "reviews_staff" on public.reviews as permissive for select to authenticated
  using (is_staff());
create policy "sales_desk_sel" on public.sales as permissive for select to authenticated
  using (is_desk());
create policy "sales_read" on public.sales as permissive for select to authenticated
  using ((is_admin() OR (barber_id = ( SELECT staff.barber_id
   FROM staff
  WHERE (staff.user_id = auth.uid())))));
create policy "services_admin" on public.services as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "services_read" on public.services as permissive for select to public
  using (true);
create policy "settings_admin" on public.settings as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "settings_read" on public.settings as permissive for select to public
  using (true);
create policy "staff_admin" on public.staff as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "staff_self" on public.staff as permissive for select to authenticated
  using (((user_id = auth.uid()) OR is_admin()));
create policy "subs_admin" on public.subscriptions as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());
create policy "subs_read" on public.subscriptions as permissive for select to authenticated
  using (is_staff());
create policy "wait_desk" on public.waitlist as permissive for all to authenticated
  using (is_desk())
  with check (is_desk());
create policy "wait_staff" on public.waitlist as permissive for all to authenticated
  using (is_admin())
  with check (is_admin());

-- ---------- Storage: buckets ----------
insert into storage.buckets (id, name, public) values ('portfolio', 'portfolio', true) on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('anexos', 'anexos', false) on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('fotos-privadas', 'fotos-privadas', false) on conflict (id) do nothing;

-- ---------- Storage: políticas (storage.objects) ----------
create policy "portfolio_delete" on storage.objects for delete to authenticated
  using (((bucket_id = 'portfolio'::text) AND (is_admin() OR (split_part(name, '/'::text, 1) = my_barber_id()))));
create policy "fotos_priv_read" on storage.objects for select to authenticated
  using (((bucket_id = 'fotos-privadas'::text) AND is_staff()));
create policy "fotos_priv_write" on storage.objects for insert to authenticated
  with check (((bucket_id = 'fotos-privadas'::text) AND is_staff()));
create policy "fotos_priv_delete" on storage.objects for delete to authenticated
  using (((bucket_id = 'fotos-privadas'::text) AND (is_admin() OR (split_part(name, '/'::text, 1) = my_barber_id()))));
create policy "anexos_read" on storage.objects for select to authenticated
  using (((bucket_id = 'anexos'::text) AND is_staff()));
create policy "anexos_write" on storage.objects for insert to authenticated
  with check (((bucket_id = 'anexos'::text) AND is_staff()));
create policy "anexos_delete" on storage.objects for delete to authenticated
  using (((bucket_id = 'anexos'::text) AND is_admin()));
create policy "portfolio_read" on storage.objects for select to public
  using ((bucket_id = 'portfolio'::text));
create policy "portfolio_write" on storage.objects for insert to authenticated
  with check (((bucket_id = 'portfolio'::text) AND is_staff()));

-- ---------- Grants de tabela para anon/authenticated ----------
-- Todas as tabelas/views têm os grants padrão do Supabase (tudo para anon e authenticated); o controle é feito pelo RLS.

-- ---------- pg_cron ----------
-- Um único job (cron.job, jobid 2). push_reminders() chama push_client_reminders()
-- e push_daily_summary() por dentro.
select cron.schedule('decarlo-lembretes', '*/5 * * * *', 'select public.push_reminders()');
