-- =====================================================================
-- 06_pipeline_forecast.sql
-- Previsão simples e transparente da receita que ainda está no funil.
--
-- Oportunidades em aberto não têm valor fechado. Então estimamos:
--   valor esperado = preço de tabela x (1 - desconto médio do produto)
--                    x win rate histórico do produto
-- É o método de "pipeline ponderado" que muitas empresas usam no CRM.
-- Só entram as oportunidades em negociação (Engaging); prospecção ainda
-- não tem produto confirmado com o cliente na maioria dos casos.
-- =====================================================================

WITH historico AS (
    SELECT product,
           1.0 * SUM(is_won) / SUM(is_closed)                                   AS win_rate,
           AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END)    AS fator_preco
    FROM vw_opportunities
    WHERE is_closed = 1
    GROUP BY product
),
aberto AS (
    SELECT o.product,
           COUNT(*)                         AS em_negociacao,
           SUM(o.list_price)                AS valor_tabela
    FROM vw_opportunities AS o
    WHERE o.deal_stage = 'Engaging'
    GROUP BY o.product
)
SELECT a.product,
       a.em_negociacao,
       a.valor_tabela,
       ROUND(100.0 * h.win_rate, 1)                            AS win_rate_hist_pct,
       ROUND(a.valor_tabela * h.fator_preco * h.win_rate, 0)   AS receita_esperada
FROM aberto AS a
JOIN historico AS h ON h.product = a.product
ORDER BY receita_esperada DESC;

-- =====================================================================
-- Idade do pipeline: há quanto tempo cada oportunidade está em negociação,
-- contando até a última data do dataset. Uma oportunidade muito mais velha
-- que um ciclo normal de venda provavelmente já morreu e só não foi
-- atualizada no CRM, então ela infla a previsão acima.
-- =====================================================================

-- 2. Referência: em quantos dias 90% dos negócios ganhos fecham (percentil 90)
WITH ganhos AS (
    SELECT cycle_days,
           ROW_NUMBER() OVER (ORDER BY cycle_days) AS pos,
           COUNT(*)     OVER ()                    AS n
    FROM vw_opportunities
    WHERE is_won = 1
)
SELECT MIN(cycle_days) AS p90_ciclo_ganhos_dias
FROM ganhos
WHERE pos >= 0.9 * n;

-- 3. Oportunidades em negociação por faixa de idade
WITH ref AS (SELECT MAX(close_date) AS data_corte FROM vw_opportunities),
idade AS (
    SELECT o.*,
           julianday(ref.data_corte) - julianday(o.engage_date) AS idade_dias
    FROM vw_opportunities AS o, ref
    WHERE o.deal_stage = 'Engaging'
)
SELECT CASE
           WHEN idade_dias <= 30  THEN '01) até 30 dias'
           WHEN idade_dias <= 90  THEN '02) 31 a 90 dias'
           WHEN idade_dias <= 180 THEN '03) 91 a 180 dias'
           ELSE                        '04) mais de 180 dias'
       END                                     AS faixa_idade,
       COUNT(*)                                AS em_negociacao,
       SUM(list_price)                         AS valor_tabela,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_do_pipeline
FROM idade
GROUP BY faixa_idade
ORDER BY faixa_idade;

-- 4. Previsão realista: só oportunidades com idade dentro do ciclo normal
--    (até o percentil 90 do ciclo dos ganhos)
WITH ref AS (SELECT MAX(close_date) AS data_corte FROM vw_opportunities),
ganhos AS (
    SELECT cycle_days,
           ROW_NUMBER() OVER (ORDER BY cycle_days) AS pos,
           COUNT(*)     OVER ()                    AS n
    FROM vw_opportunities
    WHERE is_won = 1
),
p90 AS (SELECT MIN(cycle_days) AS dias FROM ganhos WHERE pos >= 0.9 * n),
historico AS (
    SELECT product,
           1.0 * SUM(is_won) / SUM(is_closed)                                AS win_rate,
           AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END) AS fator_preco
    FROM vw_opportunities
    WHERE is_closed = 1
    GROUP BY product
)
SELECT COUNT(*)                                                  AS em_negociacao_ativas,
       SUM(o.list_price)                                         AS valor_tabela,
       ROUND(SUM(o.list_price * h.fator_preco * h.win_rate), 0)  AS receita_esperada_realista
FROM vw_opportunities AS o
JOIN historico AS h ON h.product = o.product, ref, p90
WHERE o.deal_stage = 'Engaging'
  AND julianday(ref.data_corte) - julianday(o.engage_date) <= p90.dias;
