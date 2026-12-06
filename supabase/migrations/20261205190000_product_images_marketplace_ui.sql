-- YakBazaar storefront release: product photography, descriptions and categories.
-- Additive and non-destructive. Apply to the dedicated YakBazaar Supabase project
-- BEFORE deploying a Flutter build that saves image_url/description/category.
-- Real merchant listings remain real; no fictional products are inserted.

alter table public.products
  add column if not exists description text,
  add column if not exists image_url text;

alter table public.market_listings
  add column if not exists image_url text,
  add column if not exists category text not null default 'General';

-- Backfill the categories of already published merchant listings.
update public.market_listings ml
  set category = coalesce(nullif(trim(p.category), ''), 'General')
  from public.products p
  where ml.product_id = p.id;

-- Keep images in Supabase rather than embedding bytes in database rows.
-- An existing bucket is intentionally not reconfigured by this migration.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values (
    'yakbazaar-product-images',
    'yakbazaar-product-images',
    true,
    4194304,
    array['image/jpeg','image/png','image/webp']::text[]
  )
  on conflict (id) do nothing;

-- Paths are strictly <owner-uid>/<owned-business-id>/<unique-photo-name>.
-- Public reads use the public bucket URL; only that shop's owner may upload.
create policy "yak_product_images_insert_own_shop"
  on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'yakbazaar-product-images'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.businesses b
      where b.owner_id = (select auth.uid())
        and b.id::text = split_part(name, '/', 2)
    )
  );

create policy "yak_product_images_select_own_shop"
  on storage.objects
  for select to authenticated
  using (
    bucket_id = 'yakbazaar-product-images'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.businesses b
      where b.owner_id = (select auth.uid())
        and b.id::text = split_part(name, '/', 2)
    )
  );

create policy "yak_product_images_delete_own_shop"
  on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'yakbazaar-product-images'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.businesses b
      where b.owner_id = (select auth.uid())
        and b.id::text = split_part(name, '/', 2)
    )
  );
