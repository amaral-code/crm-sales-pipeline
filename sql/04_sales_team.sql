-- =====================================================================
-- 04_sales_team.sql
-- Desempenho da equipe: vendedores, gerentes e escritórios regionais.
-- =====================================================================

-- 1. Ranking de vendedores por receita, com win rate e ticket médio
SELECT sales_agent,
       manager,
       regional_office,
       SUM(is_closed)                                         AS fechadas,
       SUM(is_won)                                            AS ganhas,
       ROUND(100.0 * SUM(is_won) / NULLIF(SUM(is_closed), 0), 1) AS win_rate_pct,
       COALESCE(SUM(CASE WHEN is_won = 1 THEN close_value END), 0) AS receita_ganha,
       ROUND(AVG(CASE WHEN is_won = 1 THEN close_value END), 0)    AS ticket_medio,
       SUM(CASE WHEN deal_stage IN ('Prospecting', 'Engaging') THEN 1 ELSE 0 END) AS em_aberto
FROM vw_opportunities
GROUP BY sales_agent, manager, regional_office
ORDER BY receita_ganha DESC;

-- 2. Gerentes: receita da equipe e win rate médio
SELECT manager,
       regional_office,
       COUNT(DISTINCT sales_agent)                            AS vendedores,
       SUM(is_won)                                            AS ganhas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)         AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha,
       ROUND(1.0 * SUM(CASE WHEN is_won = 1 THEN close_value END)
             / COUNT(DISTINCT sales_agent), 0)                AS receita_por_vendedor
FROM vw_opportunities
GROUP BY manager, regional_office
ORDER BY receita_ganha DESC;

-- 3. Escritórios regionais
SELECT regional_office,
       COUNT(DISTINCT sales_agent)                            AS vendedores,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)         AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)         AS receita_ganha
FROM vw_opportunities
GROUP BY regional_office
ORDER BY receita_ganha DESC;

-- 4. Concentração: quanto da receita vem dos 5 melhores vendedores
WITH ranking AS (
    SELECT sales_agent,
           SUM(CASE WHEN is_won = 1 THEN close_value ELSE 0 END) AS receita,
           ROW_NUMBER() OVER (ORDER BY SUM(CASE WHEN is_won = 1 THEN close_value ELSE 0 END) DESC) AS posicao
    FROM vw_opportunities
    GROUP BY sales_agent
)
SELECT ROUND(100.0 * SUM(CASE WHEN posicao <= 5 THEN receita END) / SUM(receita), 1) AS pct_receita_top5,
       COUNT(*)                                                                      AS total_vendedores
FROM ranking;
