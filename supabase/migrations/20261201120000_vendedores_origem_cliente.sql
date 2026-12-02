-- =============================================================================
-- Agenda VEXFO Fibra — VENDEDORES, INDICAÇÕES POR VENDEDOR e ORIGEM DO CLIENTE
-- Versão: 20261201120000  (depende de 20261112120000_indicacoes_cancelamentos_troca_roteador)
--
-- ATENÇÃO: NÃO aplicar em produção sem autorização explícita do responsável.
--
-- O que esta migration faz:
--   * tabela public.sellers                — cadastro de vendedores (sem exclusão: ativar/desativar)
--   * public.referrals.seller_id           — indicação feita por um vendedor
--   * public.referrals.referrer_client_id  — deixa de ser obrigatória (indicação por vendedor
--                                            não tem cliente indicador). Regra no banco: toda
--                                            indicação tem EXATAMENTE UM indicador (cliente OU vendedor).
--   * public.service_orders.lead_source        — como o cliente chegou até a VEXFO (texto; opções no app)
--   * public.service_orders.lead_source_detail — complemento (quem indicou / qual rede social)
--   * RLS de sellers: somente administradores. Realtime em sellers.
--
-- Registros existentes não mudam: todas as indicações atuais já têm cliente indicador.
-- Idempotente. Reversão: supabase/rollbacks/20261201120000_vendedores_origem_cliente_down.sql
-- =============================================================================

-- 1. Vendedores ------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sellers (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name        text NOT NULL CHECK (length(btrim(name)) > 0),
  phone       text,
  active      boolean NOT NULL DEFAULT true,
  created_by  uuid DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS sellers_name_unique ON public.sellers (lower(btrim(name)));

DROP TRIGGER IF EXISTS trg_sellers_updated ON public.sellers;
CREATE TRIGGER trg_sellers_updated BEFORE UPDATE ON public.sellers
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.sellers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Admins view sellers" ON public.sellers;
CREATE POLICY "Admins view sellers" ON public.sellers FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "Admins insert sellers" ON public.sellers;
CREATE POLICY "Admins insert sellers" ON public.sellers FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "Admins update sellers" ON public.sellers;
CREATE POLICY "Admins update sellers" ON public.sellers FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin')) WITH CHECK (public.has_role(auth.uid(), 'admin'));

-- 2. Indicações por vendedor ------------------------------------------------------
ALTER TABLE public.referrals
  ADD COLUMN IF NOT EXISTS seller_id uuid REFERENCES public.sellers(id) ON DELETE RESTRICT;
CREATE INDEX IF NOT EXISTS referrals_seller_idx ON public.referrals (seller_id);

ALTER TABLE public.referrals ALTER COLUMN referrer_client_id DROP NOT NULL;

DO $$
BEGIN
  ALTER TABLE public.referrals ADD CONSTRAINT referrals_one_referrer
    CHECK (num_nonnulls(referrer_client_id, seller_id) = 1);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 3. Origem do cliente na OS -----------------------------------------------------------
ALTER TABLE public.service_orders ADD COLUMN IF NOT EXISTS lead_source text;
ALTER TABLE public.service_orders ADD COLUMN IF NOT EXISTS lead_source_detail text;
CREATE INDEX IF NOT EXISTS service_orders_lead_source_idx ON public.service_orders (lead_source);

COMMENT ON COLUMN public.service_orders.lead_source IS
  'Como o cliente chegou até a VEXFO (ex.: indicacao, redes_sociais). Opções definidas no app.';
COMMENT ON COLUMN public.service_orders.lead_source_detail IS
  'Complemento da origem: quem indicou, qual rede social, etc.';

-- 4. Realtime -------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'sellers'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.sellers;
  END IF;
END $$;
