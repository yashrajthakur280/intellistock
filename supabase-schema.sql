-- IntelliStock Supabase schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 email text unique not null,
 full_name text,
 business_name text,
 role text not null default 'user' check (role in ('user','admin')),
 created_at timestamptz not null default now()
);

create table if not exists public.products (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 name text not null,
 sku text not null,
 category text default 'General',
 qty numeric not null default 0 check (qty >= 0),
 min numeric not null default 0 check (min >= 0),
 max numeric not null default 0 check (max >= 0),
 cost numeric not null default 0 check (cost >= 0),
 price numeric not null default 0 check (price >= 0),
 supplier text default '',
 lead numeric not null default 3 check (lead >= 0),
 created_at timestamptz not null default now(),
 unique(user_id, sku)
);

create table if not exists public.transactions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 product_id uuid not null references public.products(id) on delete restrict,
 type text not null check (type in ('sale','purchase')),
 qty numeric not null check (qty > 0),
 unit_price numeric not null check (unit_price >= 0),
 supplier text default '',
 created_at date not null default current_date
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
 insert into public.profiles(id,email,full_name,business_name,role)
 values (
  new.id,
  lower(new.email),
  coalesce(new.raw_user_meta_data->>'full_name',''),
  coalesce(new.raw_user_meta_data->>'business_name',''),
  case when lower(new.email) = 'yashrajsingh280@gmail.com' then 'admin' else 'user' end
 )
 on conflict (id) do update set email=excluded.email;
 return new;
end;
$$;

drop trigger if exists on_auth_user_created_intellistock on auth.users;
create trigger on_auth_user_created_intellistock
 after insert on auth.users
 for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.transactions enable row level security;

create policy "profile owner reads own profile" on public.profiles
 for select to authenticated using (id = auth.uid());
create policy "profile owner updates own profile" on public.profiles
 for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "users read own products" on public.products
 for select to authenticated using (user_id = auth.uid());
create policy "users insert own products" on public.products
 for insert to authenticated with check (user_id = auth.uid());
create policy "users update own products" on public.products
 for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "users delete own products" on public.products
 for delete to authenticated using (user_id = auth.uid());

create policy "users read own transactions" on public.transactions
 for select to authenticated using (user_id = auth.uid());
create policy "users insert own transactions" on public.transactions
 for insert to authenticated with check (
  user_id = auth.uid() and exists (
   select 1 from public.products p where p.id = product_id and p.user_id = auth.uid()
  )
);
create policy "users delete own transactions" on public.transactions
 for delete to authenticated using (user_id = auth.uid());

-- Admin-only function for cross-workspace profile directory.
create or replace function public.admin_list_profiles()
returns table(id uuid,email text,full_name text,business_name text,role text,created_at timestamptz)
language plpgsql security definer set search_path = public
as $$
begin
 if not exists (
  select 1 from public.profiles
  where profiles.id = auth.uid()
    and profiles.role = 'admin'
    and lower(profiles.email) = 'yashrajsingh280@gmail.com'
 ) then
  raise exception 'Not authorised';
 end if;
 return query
 select p.id,p.email,p.full_name,p.business_name,p.role,p.created_at
 from public.profiles p order by p.created_at desc;
end;
$$;
revoke all on function public.admin_list_profiles() from public;
grant execute on function public.admin_list_profiles() to authenticated;

-- Allow admin role to be read on own profile only. Do not add public profile policies.
