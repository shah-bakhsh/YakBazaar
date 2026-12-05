-- YakBazaar v0.3 — read-only, owner-authorized assistant business metrics.
-- This function is SECURITY INVOKER: it retains the caller's table RLS.
-- It returns shop totals and product names only; no customer PII or per-customer credit details.
CREATE OR REPLACE FUNCTION public.assistant_shop_metrics(p_business uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_result jsonb;
  v_today_start timestamptz;
BEGIN
  IF (SELECT auth.uid()) IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.businesses
    WHERE id = p_business AND owner_id = (SELECT auth.uid())
  ) THEN
    RAISE EXCEPTION 'Not authorized to read these shop metrics' USING ERRCODE='42501';
  END IF;

  -- Start of the shop day in Turbat/Pakistan; future regions can use a business timezone.
  v_today_start := date_trunc('day', now() AT TIME ZONE 'Asia/Karachi') AT TIME ZONE 'Asia/Karachi';

  SELECT jsonb_build_object(
    'shop_name',
      (SELECT name FROM public.businesses WHERE id = p_business),
    'as_of', now(),
    'today_revenue',
      (SELECT coalesce(sum(total), 0) FROM public.sales
       WHERE business_id = p_business AND created_at >= v_today_start),
    'today_sales_count',
      (SELECT count(*) FROM public.sales
       WHERE business_id = p_business AND created_at >= v_today_start),
    'last7_revenue',
      (SELECT coalesce(sum(total), 0) FROM public.sales
       WHERE business_id = p_business AND created_at >= now() - interval '7 days'),
    'last7_sales_count',
      (SELECT count(*) FROM public.sales
       WHERE business_id = p_business AND created_at >= now() - interval '7 days'),
    'product_count',
      (SELECT count(*) FROM public.products
       WHERE business_id = p_business AND is_active),
    'low_stock_count',
      (SELECT count(*) FROM public.products
       WHERE business_id = p_business AND is_active
         AND stock - reserved_stock <= min_stock),
    'low_stock_products',
      (SELECT coalesce(jsonb_agg(to_jsonb(ordered)), '[]'::jsonb) FROM (
         SELECT name, stock - reserved_stock AS available, min_stock,
                greatest(min_stock * 2 - (stock - reserved_stock), 1) AS suggested_order
         FROM public.products
         WHERE business_id = p_business AND is_active
           AND stock - reserved_stock <= min_stock
         ORDER BY available ASC, name ASC LIMIT 8
       ) AS ordered),
    'top_sellers',
      (SELECT coalesce(jsonb_agg(to_jsonb(ranked)), '[]'::jsonb) FROM (
         SELECT si.product_name AS name, sum(si.quantity) AS quantity
         FROM public.sale_items si
         JOIN public.sales s ON s.id = si.sale_id
         WHERE s.business_id = p_business
           AND s.created_at >= now() - interval '7 days'
         GROUP BY si.product_name
         ORDER BY quantity DESC, name LIMIT 5
       ) AS ranked),
    'outstanding_credit',
      (SELECT coalesce(sum(CASE WHEN kind = 'charge' THEN amount ELSE -amount END), 0)
       FROM public.credit_entries WHERE business_id = p_business),
    'pending_reservations',
      (SELECT count(*) FROM public.reservations
       WHERE business_id = p_business AND status = 'pending')
  ) INTO v_result;

  RETURN v_result;
END
$$;
REVOKE ALL ON FUNCTION public.assistant_shop_metrics(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assistant_shop_metrics(uuid) TO authenticated;
