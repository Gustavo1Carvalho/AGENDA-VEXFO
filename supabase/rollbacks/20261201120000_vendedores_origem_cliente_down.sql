-- =============================================================================
-- REVERSÃO da migration 20261201120000_vendedores_origem_cliente.sql
--
-- ATENÇÃO: APAGA DEFINITIVAMENTE os vendedores, as indicações feitas por vendedores
-- e a origem do cliente registrada nas OS. Faça backup antes.
-- Indicações por cliente, OS e demais dados não são afetados.
-- Fica FORA de supabase/migrations para nunca ser aplicado automaticamente.
-- =============================================================================

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'sellers'
  ) THEN
    ALTER PUBLICATION supabase_realtime DROP TABLE public.sellers;
  END IF;
END $$;

DROP INDEX IF EXISTS public.service_orders_lead_source_idx;
ALTER TABLE public.service_orders DROP COLUMN IF EXISTS lead_source_detail;
ALTER TABLE public.service_orders DROP COLUMN IF EXISTS lead_source;

DELETE FROM public.referrals WHERE referrer_client_id IS NULL;
ALTER TABLE public.referrals DROP CONSTRAINT IF EXISTS referrals_one_referrer;
ALTER TABLE public.referrals ALTER COLUMN referrer_client_id SET NOT NULL;
DROP INDEX IF EXISTS public.referrals_seller_idx;
ALTER TABLE public.referrals DROP COLUMN IF EXISTS seller_id;

DROP TABLE IF EXISTS public.sellers;
