-- NEXORA MOBILEHUB: multi-shop foundation
-- Run this file in Supabase SQL Editor on a NEW project.
-- Never put a Supabase service-role key in frontend code.

create extension if not exists pgcrypto;

create table if not exists public.shops (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text unique,
  phone text,
  email text,
  gst_number text,
  address text,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  created_at timestamptz not null default now()
);

create table if not exists public.shop_members (
  shop_id uuid not null references public.shops(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','manager','staff','technician')),
  created_at timestamptz not null default now(),
  primary key (shop_id, user_id)
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  unique (shop_id, name)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  brand text,
  product_type text not null default 'accessory' check (product_type in ('mobile','accessory','other')),
  sku text,
  imei_or_serial text,
  purchase_price numeric(12,2) not null default 0 check (purchase_price >= 0),
  selling_price numeric(12,2) not null default 0 check (selling_price >= 0),
  stock_qty integer not null default 0 check (stock_qty >= 0),
  warranty_months integer not null default 0 check (warranty_months >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists products_shop_imei_unique
  on public.products(shop_id, imei_or_serial) where imei_or_serial is not null;
create unique index if not exists products_shop_sku_unique
  on public.products(shop_id, sku) where sku is not null;

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  name text not null,
  phone text,
  email text,
  address text,
  created_at timestamptz not null default now()
);

create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  customer_id uuid references public.customers(id) on delete set null,
  invoice_no text not null,
  subtotal numeric(12,2) not null default 0 check (subtotal >= 0),
  discount numeric(12,2) not null default 0 check (discount >= 0),
  total numeric(12,2) not null default 0 check (total >= 0),
  paid numeric(12,2) not null default 0 check (paid >= 0),
  payment_mode text check (payment_mode in ('cash','upi','card','bank','other')),
  status text not null default 'paid' check (status in ('paid','partial','unpaid')),
  created_at timestamptz not null default now(),
  unique (shop_id, invoice_no)
);

create table if not exists public.sale_items (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  sale_id uuid not null references public.sales(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  item_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price numeric(12,2) not null check (unit_price >= 0),
  line_total numeric(12,2) not null check (line_total >= 0)
);

create table if not exists public.repairs (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  customer_id uuid references public.customers(id) on delete set null,
  device_name text not null,
  imei_or_serial text,
  issue_description text,
  estimated_cost numeric(12,2) not null default 0 check (estimated_cost >= 0),
  final_cost numeric(12,2) not null default 0 check (final_cost >= 0),
  status text not null default 'received' check (status in ('received','checking','in_progress','ready','delivered','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops(id) on delete cascade,
  title text not null,
  amount numeric(12,2) not null check (amount >= 0),
  expense_date date not null default current_date,
  created_at timestamptz not null default now()
);

-- Helper functions avoid recursive RLS checks on shop_members.
create or replace function public.is_shop_member(target_shop uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.shop_members
    where shop_id = target_shop and user_id = auth.uid()
  );
$$;

create or replace function public.has_shop_role(target_shop uuid, allowed_roles text[])
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.shop_members
    where shop_id = target_shop and user_id = auth.uid() and role = any(allowed_roles)
  );
$$;

-- Create a shop and make the signed-in user its owner in one transaction.
create or replace function public.create_shop(shop_name text)
returns uuid language plpgsql security definer
set search_path = public
as $$
declare new_shop_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  if nullif(trim(shop_name), '') is null then raise exception 'Shop name is required'; end if;
  insert into public.shops(name) values (trim(shop_name)) returning id into new_shop_id;
  insert into public.shop_members(shop_id, user_id, role)
    values (new_shop_id, auth.uid(), 'owner');
  return new_shop_id;
end;
$$;

alter table public.shops enable row level security;
alter table public.profiles enable row level security;
alter table public.shop_members enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.customers enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.repairs enable row level security;
alter table public.expenses enable row level security;

drop policy if exists shops_member_read on public.shops;
create policy shops_member_read on public.shops for select using (public.is_shop_member(id));
drop policy if exists shops_owner_update on public.shops;
create policy shops_owner_update on public.shops for update using (public.has_shop_role(id, array['owner'])) with check (public.has_shop_role(id, array['owner']));

drop policy if exists profiles_self_read on public.profiles;
create policy profiles_self_read on public.profiles for select using (user_id = auth.uid());
drop policy if exists profiles_self_insert on public.profiles;
create policy profiles_self_insert on public.profiles for insert with check (user_id = auth.uid());
drop policy if exists profiles_self_update on public.profiles;
create policy profiles_self_update on public.profiles for update using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists members_shop_read on public.shop_members;
create policy members_shop_read on public.shop_members for select using (public.is_shop_member(shop_id));
drop policy if exists members_owner_manage on public.shop_members;
create policy members_owner_manage on public.shop_members for all using (public.has_shop_role(shop_id, array['owner'])) with check (public.has_shop_role(shop_id, array['owner']));

do $$
declare t text;
begin
  foreach t in array array['categories','products','customers','sales','sale_items','repairs','expenses'] loop
    execute format('drop policy if exists %I on public.%I', t || '_member_read', t);
    execute format('create policy %I on public.%I for select using (public.is_shop_member(shop_id))', t || '_member_read', t);
    execute format('drop policy if exists %I on public.%I', t || '_staff_write', t);
    execute format(
      'create policy %I on public.%I for all using (public.has_shop_role(shop_id, array[''owner'',''manager'',''staff''])) with check (public.has_shop_role(shop_id, array[''owner'',''manager'',''staff'']))',
      t || '_staff_write', t
    );
  end loop;
end $$;

grant usage on schema public to authenticated;
grant select, insert, update, delete on public.shops, public.profiles, public.shop_members,
  public.categories, public.products, public.customers, public.sales, public.sale_items,
  public.repairs, public.expenses to authenticated;
grant execute on function public.is_shop_member(uuid) to authenticated;
grant execute on function public.has_shop_role(uuid, text[]) to authenticated;
grant execute on function public.create_shop(text) to authenticated;
