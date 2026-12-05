-- YakBazaar v0.2: merchant-confirmed pickup reservations.
-- Additive migration. Preserve all existing shops/products/sales and customer credit.
-- No automatic payment or notification service is claimed.

alter table public.products
  add column if not exists reserved_stock integer not null default 0;
alter table public.products
  add constraint products_reserved_stock_valid
  check (reserved_stock >= 0 and stock >= reserved_stock);

create table public.reservations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid references public.market_listings(id) on delete set null,
  product_id uuid not null references public.products(id) on delete restrict,
  business_id uuid not null references public.businesses(id) on delete cascade,
  customer_id uuid not null references auth.users(id) on delete cascade,
  quantity integer not null check (quantity between 1 and 20),
  quoted_price numeric(12,2) not null check (quoted_price >= 0),
  product_name text not null,
  shop_name text not null,
  status text not null default 'pending' check (
    status in ('pending','confirmed','rejected','cancelled','fulfilled')
  ),
  sale_id uuid references public.sales(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index reservations_owner_inbox on public.reservations(business_id,created_at desc);
create index reservations_customer_history on public.reservations(customer_id,created_at desc);
create unique index reservations_one_active_request on public.reservations(customer_id,listing_id)
  where listing_id is not null and status in ('pending','confirmed');

alter table public.reservations enable row level security;
create policy reservations_visible_to_customer_or_owner on public.reservations
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or exists (
      select 1 from public.businesses b
      where b.id = business_id and b.owner_id = (select auth.uid())
    )
  );

-- No direct client DML: server functions authenticate, authorize,
-- lock rows, and enforce legal status transitions.
revoke all privileges on public.reservations from PUBLIC, anon, authenticated;
grant select on public.reservations to authenticated;

create function public.request_reservation(
  p_listing uuid,
  p_quantity integer
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.market_listings%rowtype;
  v_product public.products%rowtype;
  v_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to request a reservation';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > 20 then
    raise exception 'Quantity must be between 1 and 20';
  end if;
  select * into v_listing from public.market_listings
    where id = p_listing and published = true;
  if not found or v_listing.product_id is null then
    raise exception 'This product is not accepting reservations';
  end if;

  select * into v_product from public.products
    where id = v_listing.product_id
      and business_id = v_listing.business_id
      and is_active = true;
  if not found then raise exception 'This product is no longer available'; end if;
  if (v_product.stock - v_product.reserved_stock) < p_quantity then
    raise exception 'Not enough items available. Try a smaller quantity';
  end if;

  insert into public.reservations(
    listing_id, product_id, business_id, customer_id, quantity,
    quoted_price, product_name, shop_name
  ) values (
    v_listing.id, v_product.id, v_listing.business_id, (select auth.uid()),
    p_quantity, v_listing.price, v_listing.name, v_listing.shop_name
  ) returning id into v_id;

  return v_id;
end;
$$;
revoke all on function public.request_reservation(uuid,integer) from PUBLIC,anon;
grant execute on function public.request_reservation(uuid,integer) to authenticated;

create function public.change_reservation(
  p_reservation uuid,
  p_action text
) returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_res public.reservations%rowtype;
  v_prod public.products%rowtype;
  v_owner boolean;
  v_customer boolean;
  v_sale uuid;
begin
  if (select auth.uid()) is null then raise exception 'Please sign in'; end if;
  if p_action is null or p_action not in ('confirm','reject','cancel','fulfill') then
    raise exception 'Invalid reservation action';
  end if;

  select * into v_res from public.reservations
    where id = p_reservation for update;
  if not found then raise exception 'Reservation not found'; end if;

  select exists (
    select 1 from public.businesses b
    where b.id = v_res.business_id and b.owner_id = (select auth.uid())
  ) into v_owner;
  v_customer := v_res.customer_id = (select auth.uid());

  if p_action = 'cancel' then
    if not v_owner and not v_customer then raise exception 'Not authorized'; end if;
    if v_res.status not in ('pending','confirmed') then
      raise exception 'This reservation can no longer be cancelled';
    end if;
    if v_res.status = 'confirmed' then
      select * into v_prod from public.products where id = v_res.product_id for update;
      if not found then raise exception 'Product no longer exists'; end if;
      update public.products set reserved_stock = reserved_stock - v_res.quantity
        where id = v_res.product_id and reserved_stock >= v_res.quantity;
      if not found then raise exception 'Inventory reservation mismatch'; end if;
    end if;
    update public.reservations set status='cancelled', updated_at=now()
      where id=v_res.id;
    return 'cancelled';
  end if;

  if not v_owner then raise exception 'Only the shop owner can perform this action'; end if;

  if p_action = 'reject' then
    if v_res.status <> 'pending' then raise exception 'Only pending requests can be rejected'; end if;
    update public.reservations set status='rejected', updated_at=now() where id=v_res.id;
    return 'rejected';
  end if;

  select * into v_prod from public.products where id = v_res.product_id for update;
  if not found then raise exception 'Product no longer exists'; end if;

  if p_action = 'confirm' then
    if v_res.status <> 'pending' then raise exception 'Only pending requests can be confirmed'; end if;
    if not v_prod.is_active then raise exception 'Product is no longer available'; end if;
    if v_prod.stock - v_prod.reserved_stock < v_res.quantity then
      raise exception 'Not enough unreserved stock to confirm';
    end if;
    update public.products set reserved_stock = reserved_stock + v_res.quantity
      where id=v_res.product_id;
    update public.reservations set status='confirmed', updated_at=now() where id=v_res.id;
    return 'confirmed';
  end if;

  -- Fulfill only after the owner verifies pickup and has received CASH.
  -- This atomic branch creates exactly one sale and deducts the held units.
  if v_res.status <> 'confirmed' then
    raise exception 'Only confirmed reservations can be fulfilled';
  end if;
  if v_prod.reserved_stock < v_res.quantity or v_prod.stock < v_res.quantity then
    raise exception 'Reserved inventory does not match this order';
  end if;
  insert into public.sales(business_id, subtotal, discount, total, payment_method)
    values (v_res.business_id, v_res.quoted_price * v_res.quantity, 0,
            v_res.quoted_price * v_res.quantity, 'cash')
    returning id into v_sale;
  insert into public.sale_items(sale_id, product_id, product_name, quantity, unit_price, line_total)
    values (v_sale, v_res.product_id, v_res.product_name, v_res.quantity,
            v_res.quoted_price, v_res.quoted_price * v_res.quantity);
  update public.products
    set stock=stock-v_res.quantity, reserved_stock=reserved_stock-v_res.quantity
    where id=v_res.product_id;
  update public.reservations set status='fulfilled', sale_id=v_sale,
    updated_at=now() where id=v_res.id;
  return 'fulfilled';
end;
$$;
revoke all on function public.change_reservation(uuid,text) from PUBLIC,anon;
grant execute on function public.change_reservation(uuid,text) to authenticated;

-- Protect confirmed quantities from the existing POS workflow.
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
    if v_product.stock - v_product.reserved_stock < v_qty then
      raise exception 'Insufficient unreserved stock for %', v_product.name;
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


