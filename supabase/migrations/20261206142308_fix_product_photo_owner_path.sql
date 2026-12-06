alter policy "yak_product_images_insert_own_shop" on storage.objects
  with check (
  bucket_id = 'yakbazaar-product-images'
  and split_part(storage.objects.name, '/', 1) = (select auth.uid())::text
  and exists (
    select 1 from public.businesses as b
    where b.owner_id = (select auth.uid())
      and b.id::text = split_part(storage.objects.name, '/', 2)
  )
);

alter policy "yak_product_images_select_own_shop" on storage.objects
  using (
  bucket_id = 'yakbazaar-product-images'
  and split_part(storage.objects.name, '/', 1) = (select auth.uid())::text
  and exists (
    select 1 from public.businesses as b
    where b.owner_id = (select auth.uid())
      and b.id::text = split_part(storage.objects.name, '/', 2)
  )
);

alter policy "yak_product_images_delete_own_shop" on storage.objects
  using (
  bucket_id = 'yakbazaar-product-images'
  and split_part(storage.objects.name, '/', 1) = (select auth.uid())::text
  and exists (
    select 1 from public.businesses as b
    where b.owner_id = (select auth.uid())
      and b.id::text = split_part(storage.objects.name, '/', 2)
  )
);
