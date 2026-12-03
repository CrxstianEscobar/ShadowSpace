-- Shadow Space: esquema inicial seguro para Supabase
-- Ejecutar en Supabase SQL Editor. No usar service_role en el navegador.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  username text unique,
  phone text,
  account_status text not null default 'pending' check (account_status in ('pending','active','suspended')),
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  video_url text not null,
  reward numeric(12,2) not null default 0 check (reward >= 0),
  active boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(12,2) not null,
  kind text not null check (kind in ('reward','withdrawal','adjustment')),
  description text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.payment_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(12,2) not null check (amount > 0),
  reference text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  admin_note text,
  created_at timestamptz not null default now()
);

create table if not exists public.withdrawal_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(12,2) not null check (amount >= 20),
  destination text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected','paid')),
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin') $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles(id, full_name, username, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name',''),
    nullif(new.raw_user_meta_data->>'username',''),
    nullif(new.raw_user_meta_data->>'phone','')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.tasks enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.payment_requests enable row level security;
alter table public.withdrawal_requests enable row level security;

create policy "Users read own profile; admins read all" on public.profiles
for select to authenticated using (id = auth.uid() or public.is_admin());
create policy "Users update limited own profile" on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid() and role = 'user');
create policy "Admins manage profiles" on public.profiles
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Authenticated users read active tasks; admins manage" on public.tasks
for select to authenticated using (active or public.is_admin());
create policy "Admins manage tasks" on public.tasks
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Users read own wallet transactions; admins read all" on public.wallet_transactions
for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy "Admins manage wallet transactions" on public.wallet_transactions
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Users create own payment requests" on public.payment_requests
for insert to authenticated with check (user_id = auth.uid() and status = 'pending');
create policy "Users read own payment requests; admins read all" on public.payment_requests
for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy "Admins manage payment requests" on public.payment_requests
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Users create own withdrawal requests" on public.withdrawal_requests
for insert to authenticated with check (user_id = auth.uid() and status = 'pending');
create policy "Users read own withdrawals; admins read all" on public.withdrawal_requests
for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy "Admins manage withdrawals" on public.withdrawal_requests
for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select on public.tasks to authenticated;
grant select on public.wallet_transactions to authenticated;
grant select, insert on public.payment_requests to authenticated;
grant select, insert on public.withdrawal_requests to authenticated;
