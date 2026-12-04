-- YakBazaar Business v0.1. Run in a NEW dedicated Supabase project.
-- Avoid applying this to an unrelated application's production database.
create extension if not exists pgcrypto;

create table if not exists public.businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) between 2 and 100),
  city text not null default 'Turbat',
  phone text,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  category text not null default 'General',
  sku text,
  price numeric(12,2) not null check (price >= 0),
  cost numeric(12,2) not null default 0 check (cost >= 0),
  stock integer not null default 0 check (stock >= 0),
  min_stock integer not null default 5 check (min_stock >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (business_id, sku)
);

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  phone text,
  created_at timestamptz not null default now()
);

create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  customer_id uuid references public.customers(id) on delete set null,
  subtotal numeric(12,2) not null default 0 check (subtotal >= 0),
  discount numeric(12,2) not null default 0 check (discount >= 0),
  total numeric(12,2) not null default 0 check (total >= 0),
  payment_method text not null check (payment_method in ('cash','credit')),
  created_at timestamptz not null default now()
);

create table if not exists public.sale_items (
  id uuid primary key default gen_random_uuid(),
  sale_id uuid not null references public.sales(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price numeric(12,2) not null check (unit_price >= 0),
  line_total numeric(12,2) not null check (line_total >= 0)
);

create table if not exists public.credit_entries (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  sale_id uuid references public.sales(id) on delete set null,
  kind text not null check (kind in ('charge','payment')),
  amount numeric(12,2) not null check (amount > 0),
  note text,
  created_at timestamptz not null default now()
);

-- Public storefront is separate from private products so private costs and inventory
-- are never accidentally exposed by public SELECT policies.
create table if not exists public.market_listings (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  product_id uuid unique references public.products(id) on delete cascade,
  shop_name text not null,
  city text not null,
  name text not null,
  description text,
  price numeric(12,2) not null check (price >= 0),
  published boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists products_by_business on public.products(business_id);
create index if not exists customers_by_business on public.customers(business_id);
create index if not exists sales_by_business_created on public.sales(business_id,created_at desc);
create index if not exists credit_by_customer on public.credit_entries(customer_id,created_at desc);
create index if not exists market_public on public.market_listings(city,name) where published;

alter table public.businesses enable row level security;
alter table public.products enable row level security;
alter table public.customers enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.credit_entries enable row level security;
alter table public.market_listings enable row level security;

-- One shop per owner in v0.1. The owner's auth user is the authorization root.
create policy businesses_select on public.businesses for select to authenticated
  using (owner_id = (select auth.uid()));
create policy businesses_insert on public.businesses for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy businesses_update on public.businesses for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

create policy products_select on public.products for select to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy products_insert on public.products for insert to authenticated
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy products_update on public.products for update to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy products_delete on public.products for delete to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));

create policy customers_select on public.customers for select to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy customers_insert on public.customers for insert to authenticated
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy customers_update on public.customers for update to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));

create policy sales_select on public.sales for select to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy sales_insert on public.sales for insert to authenticated
  with check (
    exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid()))
    and (customer_id is null or exists
      (select 1 from public.customers c where c.id = customer_id and c.business_id = business_id))
  );
create policy sales_update on public.sales for update to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));

create policy sale_items_select on public.sale_items for select to authenticated
  using (exists (select 1 from public.sales s join public.businesses b on b.id = s.business_id
                where s.id = sale_id and b.owner_id = (select auth.uid())));
create policy sale_items_insert on public.sale_items for insert to authenticated
  with check (exists (select 1 from public.sales s join public.businesses b on b.id = s.business_id
                     where s.id = sale_id and b.owner_id = (select auth.uid())));

create policy credits_select on public.credit_entries for select to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy credits_insert on public.credit_entries for insert to authenticated
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid()))
    and exists (select 1 from public.customers c where c.id = customer_id and c.business_id = business_id));

create policy listings_public_read on public.market_listings for select to anon, authenticated
  using (published or exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())));
create policy listings_insert on public.market_listings for insert to authenticated
  with check (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid()))
    and (product_id is null or exists (select 1 from public.products p where p.id = product_id and p.business_id = business_id)));
create policy listings_update on public.market_listings for update to authenticated
  using (exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid())))
  with check (
    exists (select 1 from public.businesses b where b.id = business_id and b.owner_id = (select auth.uid()))
    and (product_id is null or exists (select 1 from public.products p where p.id = product_id and p.business_id = business_id))
  );

-- Only a transactional database RPC may create sales and decrement stock.
-- SECURITY INVOKER retains RLS enforcement for the currently authenticated owner.
create or replace function public.record_sale(
  p_business uuid,
  p_items jsonb,
  p_customer uuid default null,
  p_discount numeric default 0,
  p_payment_method text default 'cash'
) returns uuid
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_sale uuid;
  v_item jsonb;
  v_product public.products%rowtype;
  v_qty integer;
  v_subtotal numeric(12,2) := 0;
begin
  if auth.uid() is null or not exists (
    select 1 from public.businesses where id = p_business and owner_id = auth.uid()
  ) then
    raise exception 'Not authorized for this shop';
  end if;
  if p_payment_method not in ('cash','credit') then
    raise exception 'Invalid payment method';
  end if;
  if jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Sale needs at least one item';
  end if;
  if p_discount is null or p_discount < 0 then
    raise exception 'Invalid discount';
  end if;
  if p_payment_method = 'credit' and p_customer is null then
    raise exception 'Credit sale needs a customer';
  end if;
  if p_customer is not null and not exists (
    select 1 from public.customers where id = p_customer and business_id = p_business
  ) then
    raise exception 'Customer is not part of this shop';
  end if;

  insert into public.sales (business_id, customer_id, payment_method)
  values (p_business, p_customer, p_payment_method) returning id into v_sale;

  for v_item in select value from jsonb_array_elements(p_items) loop
    if coalesce(v_item->>'quantity', '') !~ '^[0-9]+$' then
      raise exception 'Invalid item quantity';
    end if;
    v_qty := (v_item->>'quantity')::integer;
    if v_qty < 1 then raise exception 'Quantity must be positive'; end if;
    select * into v_product from public.products
      where id = (v_item->>'product_id')::uuid
      and business_id = p_business and is_active = true for update;
    if not found then raise exception 'Product missing or inactive'; end if;
    if v_product.stock < v_qty then
      raise exception 'Insufficient stock for %', v_product.name;
    end if;
    update public.products set stock = stock - v_qty where id = v_product.id;
    insert into public.sale_items (sale_id, product_id, product_name, quantity, unit_price, line_total)
      values (v_sale, v_product.id, v_product.name, v_qty, v_product.price, v_qty * v_product.price);
    v_subtotal := v_subtotal + v_qty * v_product.price;
  end loop;

  if p_discount > v_subtotal then raise exception 'Discount exceeds subtotal'; end if;
  update public.sales set subtotal = v_subtotal, discount = p_discount,
      total = v_subtotal - p_discount where id = v_sale;
  if p_payment_method = 'credit' and v_subtotal > p_discount then
    insert into public.credit_entries(business_id, customer_id, sale_id, kind, amount, note)
      values(p_business, p_customer, v_sale, 'charge', v_subtotal - p_discount, 'Credit sale');
  end if;
  return v_sale;
end;
$$;

revoke all on function public.record_sale(uuid,jsonb,uuid,numeric,text) from public;
grant execute on function public.record_sale(uuid,jsonb,uuid,numeric,text) to authenticated;

grant usage on schema public to authenticated, anon;
grant select,insert,update,delete on public.businesses, public.products,
  public.customers, public.sales, public.sale_items, public.credit_entries to authenticated;
grant select,insert,update on public.market_listings to authenticated;
grant select on public.market_listings to anon;
