create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- Chave secreta do HMAC do CPF: gerada no próprio banco, nunca sai daqui.
create table private.app_secrets (name text primary key, value bytea not null);
insert into private.app_secrets (name, value) values ('cpf_pepper', extensions.gen_random_bytes(32));

-- Tentativas de login (trava por 15 min depois de 5 erros).
create table private.login_attempts (
  key text not null,
  at timestamptz not null default now(),
  ok boolean not null
);
create index on private.login_attempts (key, at desc);

create or replace function public.cpf_hmac(cpf text)
returns text
language sql
security definer
set search_path = ''
as $$
  select encode(extensions.hmac(convert_to(regexp_replace(cpf, '\D', '', 'g'), 'UTF8'),
                                (select value from private.app_secrets where name = 'cpf_pepper'), 'sha256'), 'hex');
$$;
revoke execute on function public.cpf_hmac(text) from public, anon, authenticated;
grant execute on function public.cpf_hmac(text) to service_role;

create or replace function public.login_locked(k text)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select count(*) >= 5 from private.login_attempts
  where key = k and not ok and at > now() - interval '15 minutes';
$$;

create or replace function public.login_attempt(k text, success boolean)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.login_attempts (key, ok) values (k, success);
$$;

revoke execute on function public.login_locked(text) from public, anon, authenticated;
revoke execute on function public.login_attempt(text, boolean) from public, anon, authenticated;
grant execute on function public.login_locked(text) to service_role;
grant execute on function public.login_attempt(text, boolean) to service_role;
