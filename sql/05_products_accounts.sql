-- =====================================================================
-- 05_products_accounts.sql
-- Produtos (preço de tabela x preço fechado) e contas (setores e concentração).
-- =====================================================================

-- 1. Produtos: volume, win rate, receita e desconto médio
--    Desconto = 1 - (valor fechado / preço de tabela), só para negócios ganhos.
SELECT product,
       series,
       list_price,
       SUM(is_closed)                                         AS fechadas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)         AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha,
       ROUND(AVG(CASE WHEN is_won = 1 THEN close_value END), 0) AS ticket_medio,
       ROUND(100.0 * (1 - AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END)), 1) AS desconto_medio_pct
FROM vw_opportunities
GROUP BY product, series, list_price
ORDER BY receita_ganha DESC;

-- 2. Setores das contas
SELECT sector,
       COUNT(DISTINCT account)                                AS contas,
       SUM(is_closed)                                         AS fechadas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)         AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha
FROM vw_opportunities
WHERE account IS NOT NULL
GROUP BY sector
ORDER BY receita_ganha DESC;

-- 3. Top 10 contas por receita
SELECT account,
       sector,
       account_country,
       SUM(is_won)                                            AS ganhas,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha
FROM vw_opportunities
WHERE account IS NOT NULL
GROUP BY account, sector, account_country
ORDER BY receita_ganha DESC
LIMIT 10;

-- 4. Concentração: participação das 10 maiores contas na receita
WITH por_conta AS (
    SELECT account,
           SUM(CASE WHEN is_won = 1 THEN close_value ELSE 0 END) AS receita
    FROM vw_opportunities
    WHERE account IS NOT NULL
    GROUP BY account
),
ranking AS (
    SELECT receita, ROW_NUMBER() OVER (ORDER BY receita DESC) AS posicao
    FROM por_conta
)
SELECT ROUND(100.0 * SUM(CASE WHEN posicao <= 10 THEN receita END) / SUM(receita), 1) AS pct_receita_top10_contas,
       COUNT(*)                                                                       AS total_contas
FROM ranking;
