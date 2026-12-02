-- Installed on YakBazaar Supabase as fix_marketplace_read_policies.
-- Public marketplace reads should not depend on private business ownership checks.
drop policy if exists listings_public_read on public.market_listings;
create policy listings_public_read on public.market_listings
  for select to anon using (published = true);
create policy listings_owner_read on public.market_listings
  for select to authenticated using (
    published = true or exists (
      select 1 from public.businesses b
      where b.id = business_id and b.owner_id = (select auth.uid())
    )
  );
