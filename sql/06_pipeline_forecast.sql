-- =====================================================================
-- 06_pipeline_forecast.sql
-- Quanto do que está em negociação deve virar receita.
--
-- Oportunidades em aberto ainda não têm valor fechado. O valor de cada uma
-- é estimado como:
--   preço de tabela x preço realizado histórico do produto x chance de ganho
--
-- A pergunta é qual chance de ganho usar. O CRM costuma usar o win rate
-- histórico para todas (pipeline ponderado). Aqui comparo esse número com
-- uma estimativa que leva em conta há quanto tempo a oportunidade está aberta.
--
-- Só entram as oportunidades em negociação (Engaging). As de prospecção
-- ainda não têm produto confirmado com o cliente na maior parte dos casos.
-- Data de corte: último fechamento do dataset (31/12/2017).
-- =====================================================================

-- 1. Pipeline ponderado tradicional, por produto
WITH historico AS (
    SELECT product,
           1.0 * SUM(is_won) / SUM(is_closed)                                   AS win_rate,
           AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END)    AS fator_preco
    FROM vw_opportunities
    WHERE is_closed = 1
    GROUP BY product
),
aberto AS (
    SELECT product,
           COUNT(*)        AS em_negociacao,
           SUM(list_price) AS valor_tabela
    FROM vw_opportunities
    WHERE deal_stage = 'Engaging'
    GROUP BY product
)
SELECT a.product,
       a.em_negociacao,
       a.valor_tabela,
       ROUND(100.0 * h.win_rate, 1)                            AS win_rate_hist_pct,
       ROUND(a.valor_tabela * h.fator_preco * h.win_rate, 0)   AS receita_esperada
FROM aberto AS a
JOIN historico AS h ON h.product = a.product
ORDER BY receita_esperada DESC;

-- 2. Referências de duração: percentil 90 do ciclo dos ganhos e o maior
--    ciclo já registrado entre todos os negócios fechados (ganhos e perdas).
WITH ganhos AS (
    SELECT cycle_days,
           ROW_NUMBER() OVER (ORDER BY cycle_days) AS pos,
           COUNT(*)     OVER ()                    AS n
    FROM vw_opportunities
    WHERE is_won = 1
)
SELECT (SELECT MIN(cycle_days) FROM ganhos WHERE pos >= 0.9 * n)          AS p90_ciclo_ganhos_dias,
       (SELECT MAX(cycle_days) FROM vw_opportunities WHERE is_closed = 1) AS maior_ciclo_fechado_dias;

-- 3. Oportunidades em negociação por idade, usando os dois cortes acima
WITH ref AS (SELECT MAX(close_date) AS data_corte FROM vw_opportunities),
idade AS (
    SELECT o.list_price,
           julianday(ref.data_corte) - julianday(o.engage_date) AS idade_dias
    FROM vw_opportunities AS o, ref
    WHERE o.deal_stage = 'Engaging'
)
SELECT CASE
           WHEN idade_dias <= 106 THEN '01) até 106 dias'
           WHEN idade_dias <= 138 THEN '02) 107 a 138 dias'
           WHEN idade_dias <= 180 THEN '03) 139 a 180 dias'
           ELSE                        '04) mais de 180 dias'
       END                                                  AS faixa_idade,
       COUNT(*)                                             AS em_negociacao,
       SUM(list_price)                                      AS valor_tabela,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)   AS pct_do_pipeline
FROM idade
GROUP BY faixa_idade
ORDER BY faixa_idade;

-- 4. Três cenários de previsão.
--    Condicional à idade: para uma oportunidade aberta há N dias, a chance de
--    ganho é o win rate dos negócios fechados que levaram mais de N dias.
--    Se nenhum negócio do histórico durou tanto, a chance é zero.
WITH ref AS (SELECT MAX(close_date) AS data_corte FROM vw_opportunities),
historico AS (
    SELECT product,
           1.0 * SUM(is_won) / SUM(is_closed)                                AS win_rate,
           AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END) AS fator_preco
    FROM vw_opportunities
    WHERE is_closed = 1
    GROUP BY product
),
fechados AS (
    SELECT cycle_days, is_won FROM vw_opportunities WHERE is_closed = 1
),
aberto AS (
    SELECT o.list_price * h.fator_preco                          AS valor_estimado,
           h.win_rate,
           julianday(ref.data_corte) - julianday(o.engage_date)  AS idade_dias
    FROM vw_opportunities AS o
    JOIN historico AS h ON h.product = o.product
    CROSS JOIN ref
    WHERE o.deal_stage = 'Engaging'
),
com_chance AS (
    SELECT a.*,
           COALESCE((SELECT AVG(f.is_won) FROM fechados AS f
                     WHERE f.cycle_days > a.idade_dias), 0)      AS chance_por_idade
    FROM aberto AS a
)
SELECT '1) Ingênuo: win rate histórico em todo o pipeline'  AS cenario,
       COUNT(*)                                              AS oportunidades,
       ROUND(SUM(valor_estimado * win_rate), 0)              AS receita_esperada
FROM com_chance
UNION ALL
SELECT '2) Conservador: só até 106 dias (p90 dos ganhos)',
       COUNT(*),
       ROUND(SUM(valor_estimado * win_rate), 0)
FROM com_chance
WHERE idade_dias <= 106
UNION ALL
SELECT '3) Condicional à idade (recomendado)',
       SUM(CASE WHEN chance_por_idade > 0 THEN 1 ELSE 0 END),
       ROUND(SUM(valor_estimado * chance_por_idade), 0)
FROM com_chance;

-- 5. Curva da chance de ganho por tempo decorrido: entre os negócios que
--    passaram de N dias abertos, quantos foram ganhos.
WITH faixas(dias) AS (
    VALUES (0), (15), (30), (60), (90), (106), (120), (130), (138)
)
SELECT f.dias                                             AS aberto_ha_mais_de,
       COUNT(o.opportunity_id)                            AS fechados_depois,
       ROUND(100.0 * AVG(o.is_won), 1)                    AS win_rate_pct
FROM faixas AS f
LEFT JOIN vw_opportunities AS o
       ON o.is_closed = 1 AND o.cycle_days > f.dias
GROUP BY f.dias
ORDER BY f.dias;
