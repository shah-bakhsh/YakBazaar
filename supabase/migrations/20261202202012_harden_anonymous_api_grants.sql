-- Installed on YakBazaar Supabase as harden_anonymous_api_grants.
-- RLS limits rows; table-level grants limit which API operations roles can attempt.
revoke all privileges on table
  public.businesses, public.products, public.customers,
  public.sales, public.sale_items, public.credit_entries
from anon;
revoke all privileges on table public.market_listings from anon;
grant select on table public.market_listings to anon;
revoke execute on function public.record_sale(uuid,jsonb,uuid,numeric,text) from anon;
