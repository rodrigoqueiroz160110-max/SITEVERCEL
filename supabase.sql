create extension if not exists pgcrypto with schema extensions;
create table if not exists public.jogadores(nome text primary key, hash text not null, rec int not null default 0);
alter table public.jogadores enable row level security;

create or replace function public.entrar(p_nome text, p_senha text) returns int
language plpgsql security definer set search_path = public, extensions as $$
declare j jogadores;
begin
  if length(trim(p_nome)) not between 3 and 16 or length(p_senha) < 4 then
    raise exception 'Nome de 3 a 16 letras e senha com 4 ou mais.'; end if;
  insert into jogadores(nome, hash) values (trim(p_nome), crypt(p_senha, gen_salt('bf'))) on conflict do nothing;
  select * into j from jogadores where nome = trim(p_nome);
  if j.hash <> crypt(p_senha, j.hash) then raise exception 'Senha errada para esse nome.'; end if;
  return j.rec;
end $$;

create or replace function public.salvar(p_nome text, p_senha text, p_dist int) returns void
language plpgsql security definer set search_path = public, extensions as $$
begin
  update jogadores set rec = greatest(rec, least(p_dist, 100000))
  where nome = trim(p_nome) and hash = crypt(p_senha, hash);
end $$;

create or replace function public.ranking() returns table(nome text, rec int)
language sql security definer set search_path = public as $$
  select nome, rec from jogadores where rec > 0 order by rec desc limit 10
$$;
