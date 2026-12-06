-- Saptagiri Travels vault upgrade: enquiries + saved quotations/invoices
-- Safe to run more than once. Run in Supabase: SQL Editor > New query > paste > Run.

-- 1. Admin check (same rule as before: the first user created is the admin)
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select auth.uid() = (select id from auth.users order by created_at asc limit 1)
$$;
grant execute on function public.is_admin() to anon, authenticated;

-- 2. Enquiries (saved when a customer submits the website form)
create table if not exists public.enquiries (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  name text check (char_length(name) <= 120),
  phone text check (char_length(phone) <= 40),
  service text check (char_length(service) <= 80),
  vehicle text check (char_length(vehicle) <= 80),
  passengers text check (char_length(passengers) <= 20),
  travel_date text check (char_length(travel_date) <= 20),
  days text check (char_length(days) <= 10),
  return_date text check (char_length(return_date) <= 20),
  pickup text check (char_length(pickup) <= 200),
  destination text check (char_length(destination) <= 200),
  notes text check (char_length(notes) <= 600),
  message text not null check (char_length(message) <= 2000),
  status text not null default 'New' check (status in ('New','Quoted','Confirmed','Lost'))
);
alter table public.enquiries enable row level security;
grant insert on public.enquiries to anon;
grant select, insert, update, delete on public.enquiries to authenticated;

drop policy if exists "public can send enquiries" on public.enquiries;
create policy "public can send enquiries" on public.enquiries
  for insert to anon, authenticated
  with check (status = 'New');

drop policy if exists "admin manages enquiries" on public.enquiries;
create policy "admin manages enquiries" on public.enquiries
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 3. Saved quotations and invoices (admin only)
create table if not exists public.quotations (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  doc_type text not null default 'Quotation' check (doc_type in ('Quotation','Invoice')),
  doc_no text not null,
  customer text,
  phone text,
  total numeric(14,2) not null default 0,
  status text not null default 'Draft' check (status in ('Draft','Sent','Accepted','Rejected','Paid')),
  data jsonb not null
);
alter table public.quotations enable row level security;
grant select, insert, update, delete on public.quotations to authenticated;

drop policy if exists "admin manages quotations" on public.quotations;
create policy "admin manages quotations" on public.quotations
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());
