-- Aplicada no projeto Supabase "incentivabr" (sa-east-1) em 20/12/2026.
-- Perfis com CPF protegido (HMAC + 2 últimos dígitos) e tabelas da
-- sincronização Open Finance. RLS: cada pessoa lê só os próprios dados.
create extension if not exists pgcrypto with schema extensions;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(full_name) between 3 and 120),
  cpf_hmac text not null unique,
  cpf_last2 text not null check (cpf_last2 ~ '^[0-9]{2}$'),
  is_owner boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy "perfil: dono lê" on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy "perfil: dono altera nome" on public.profiles for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
revoke update on public.profiles from authenticated;
grant update (full_name) on public.profiles to authenticated;

create table public.bank_accounts (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null,
  institution text not null,
  type text not null,
  subtype text,
  name text not null,
  number_masked text,
  balance_cents bigint not null default 0,
  credit_limit_cents bigint,
  currency text not null default 'BRL',
  updated_at timestamptz not null default now()
);
create table public.bank_transactions (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  account_id text not null references public.bank_accounts(id) on delete cascade,
  date timestamptz not null,
  description text not null,
  category text,
  amount_cents bigint not null,
  status text not null default 'POSTED',
  balance_after_cents bigint
);
create index on public.bank_transactions (user_id, date desc);
create index on public.bank_transactions (account_id);
create table public.bank_bills (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  account_id text references public.bank_accounts(id) on delete cascade,
  institution text not null,
  kind text not null,
  title text not null,
  due_date date not null,
  amount_cents bigint not null,
  paid boolean not null default false
);
create index on public.bank_bills (user_id, due_date);
create table public.bank_loans (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null,
  institution text not null,
  title text not null,
  contracted_cents bigint not null default 0,
  outstanding_cents bigint not null default 0,
  installment_cents bigint not null default 0,
  installments_total int not null default 0,
  installments_left int not null default 0,
  monthly_rate numeric not null default 0
);
create table public.bank_sync_runs (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  ok boolean,
  message text
);
create index on public.bank_sync_runs (user_id, started_at desc);

do $$
declare t text;
begin
  foreach t in array array['bank_accounts','bank_transactions','bank_bills','bank_loans','bank_sync_runs'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "%s: dono lê" on public.%I for select to authenticated using ((select auth.uid()) = user_id)', t, t);
  end loop;
end $$;

create policy "bank_bills: dono marca paga" on public.bank_bills for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
revoke update on public.bank_bills from authenticated;
grant update (paid) on public.bank_bills to authenticated;
