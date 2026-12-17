-- =====================================================================
-- 05_products_accounts.sql
-- Produtos (preço de tabela x valor fechado) e contas (setores e concentração).
-- =====================================================================

-- 1. Produtos: volume, win rate, receita e preço realizado
--    Preço realizado = valor fechado / preço de tabela, só nos negócios ganhos.
--    100% = vendeu pela tabela; abaixo de 100% = vendeu com desconto.
SELECT product,
       series,
       list_price,
       SUM(is_closed)                                         AS fechadas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)         AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha,
       ROUND(AVG(CASE WHEN is_won = 1 THEN close_value END), 0) AS ticket_medio,
       ROUND(100.0 * AVG(CASE WHEN is_won = 1 THEN close_value * 1.0 / list_price END), 1) AS preco_realizado_pct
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

-- 5. Dispersão do preço: a média perto de 100% esconde negócio a negócio.
--    Conta quantos ganhos fecharam abaixo, dentro e acima de 1% da tabela.
SELECT product,
       COUNT(*)                                                             AS ganhas,
       ROUND(100.0 * AVG(close_value * 1.0 / list_price), 1)                AS preco_medio_pct,
       ROUND(100.0 * MIN(close_value * 1.0 / list_price), 1)                AS menor_pct,
       ROUND(100.0 * MAX(close_value * 1.0 / list_price), 1)                AS maior_pct,
       ROUND(100.0 * AVG(CASE WHEN close_value < 0.99 * list_price THEN 1.0 ELSE 0 END), 1) AS pct_abaixo,
       ROUND(100.0 * AVG(CASE WHEN close_value > 1.01 * list_price THEN 1.0 ELSE 0 END), 1) AS pct_acima
FROM vw_opportunities
WHERE is_won = 1
GROUP BY product
ORDER BY list_price DESC;
