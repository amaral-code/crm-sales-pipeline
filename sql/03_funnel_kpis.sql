-- =====================================================================
-- 03_funnel_kpis.sql
-- KPIs que um gestor comercial olha toda semana.
-- Taxa de conversão (win rate) = ganhos / (ganhos + perdidos).
-- Oportunidades em aberto não entram no cálculo, porque ainda não têm desfecho.
-- =====================================================================

-- 1. Resumo geral do funil
SELECT
    COUNT(*)                                             AS oportunidades,
    SUM(CASE WHEN deal_stage = 'Prospecting' THEN 1 ELSE 0 END) AS prospeccao,
    SUM(CASE WHEN deal_stage = 'Engaging'    THEN 1 ELSE 0 END) AS em_negociacao,
    SUM(is_won)                                          AS ganhas,
    SUM(is_closed) - SUM(is_won)                         AS perdidas,
    ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)       AS win_rate_pct,
    SUM(CASE WHEN is_won = 1 THEN close_value END)       AS receita_ganha,
    ROUND(AVG(CASE WHEN is_won = 1 THEN close_value END), 0) AS ticket_medio,
    ROUND(AVG(CASE WHEN is_won = 1 THEN cycle_days END), 1)  AS ciclo_medio_ganhos_dias,
    ROUND(AVG(CASE WHEN is_closed = 1 AND is_won = 0 THEN cycle_days END), 1) AS ciclo_medio_perdidos_dias
FROM vw_opportunities;

-- 2. Receita, volume e win rate por trimestre de fechamento
SELECT close_quarter,
       SUM(is_closed)                                    AS fechadas,
       SUM(is_won)                                       AS ganhas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)    AS win_rate_pct,
       SUM(CASE WHEN is_won = 1 THEN close_value END)    AS receita_ganha
FROM vw_opportunities
WHERE is_closed = 1
GROUP BY close_quarter
ORDER BY close_quarter;

-- 3. Receita por mês (base para o gráfico de tendência)
SELECT strftime('%Y-%m', close_date)                    AS mes,
       SUM(CASE WHEN is_won = 1 THEN close_value END)   AS receita_ganha,
       SUM(is_won)                                      AS ganhas
FROM vw_opportunities
WHERE is_closed = 1
GROUP BY mes
ORDER BY mes;

-- 4. Quanto mais tempo a negociação dura, maior a chance de perder?
--    Faixas de duração do ciclo para negócios fechados.
SELECT CASE
           WHEN cycle_days <= 15 THEN '01) até 15 dias'
           WHEN cycle_days <= 30 THEN '02) 16 a 30 dias'
           WHEN cycle_days <= 60 THEN '03) 31 a 60 dias'
           WHEN cycle_days <= 90 THEN '04) 61 a 90 dias'
           ELSE                       '05) mais de 90 dias'
       END                                               AS faixa_ciclo,
       SUM(is_closed)                                    AS fechadas,
       ROUND(100.0 * SUM(is_won) / SUM(is_closed), 1)    AS win_rate_pct
FROM vw_opportunities
WHERE is_closed = 1
GROUP BY faixa_ciclo
ORDER BY faixa_ciclo;

-- 5. Ciclo mediano de ganhos e perdas, em dias.
--    A média engana aqui: poucas perdas longas puxam a média das perdas para
--    cima. O SQLite não tem MEDIAN, então pego o valor do meio de cada grupo.
WITH ordenado AS (
    SELECT CASE WHEN is_won = 1 THEN 'ganho' ELSE 'perda' END   AS desfecho,
           cycle_days,
           ROW_NUMBER() OVER (PARTITION BY is_won ORDER BY cycle_days) AS pos,
           COUNT(*)     OVER (PARTITION BY is_won)                     AS n
    FROM vw_opportunities
    WHERE is_closed = 1
)
SELECT desfecho,
       AVG(cycle_days) AS ciclo_mediano_dias,
       MAX(n)          AS negocios
FROM ordenado
WHERE pos IN ((n + 1) / 2, (n + 2) / 2)
GROUP BY desfecho
ORDER BY desfecho;
