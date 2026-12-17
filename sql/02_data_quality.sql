-- =====================================================================
-- 02_data_quality.sql
-- Checagens antes da análise. Um analista que mostra que conferiu os
-- dados passa mais confiança do que um painel bonito.
-- =====================================================================

-- 1. Volume e período
SELECT COUNT(*)                         AS oportunidades,
       COUNT(DISTINCT sales_agent)      AS vendedores,
       COUNT(DISTINCT account)          AS contas,
       MIN(engage_date)                 AS primeiro_engajamento,
       MAX(close_date)                  AS ultimo_fechamento
FROM vw_opportunities;

-- 2. Oportunidades por etapa e quantas têm conta, data e valor preenchidos
SELECT deal_stage,
       COUNT(*)                                         AS oportunidades,
       SUM(CASE WHEN account     IS NULL THEN 1 ELSE 0 END) AS sem_conta,
       SUM(CASE WHEN engage_date IS NULL THEN 1 ELSE 0 END) AS sem_data_engajamento,
       SUM(CASE WHEN close_date  IS NULL THEN 1 ELSE 0 END) AS sem_data_fechamento,
       SUM(CASE WHEN close_value IS NULL THEN 1 ELSE 0 END) AS sem_valor
FROM vw_opportunities
GROUP BY deal_stage
ORDER BY oportunidades DESC;

-- 3. Produtos do pipeline que não acharam par na tabela de produtos
--    (deve voltar vazio depois da chave normalizada)
SELECT product, COUNT(*) AS oportunidades
FROM vw_opportunities
WHERE list_price IS NULL
GROUP BY product;

-- 4. Vendedores do pipeline sem cadastro na tabela de equipes
SELECT sales_agent, COUNT(*) AS oportunidades
FROM vw_opportunities
WHERE manager IS NULL
GROUP BY sales_agent;

-- 5. Negócios fechados com data de fechamento antes do engajamento
SELECT COUNT(*) AS datas_invertidas
FROM vw_opportunities
WHERE cycle_days < 0;

-- 6. Negócios ganhos com valor zero ou vazio (perdidos costumam ter 0)
SELECT deal_stage,
       SUM(CASE WHEN COALESCE(close_value, 0) = 0 THEN 1 ELSE 0 END) AS valor_zero
FROM vw_opportunities
WHERE is_closed = 1
GROUP BY deal_stage;
