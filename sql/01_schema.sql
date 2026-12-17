-- =====================================================================
-- 01_schema.sql
-- View base do projeto: uma linha por oportunidade, já com vendedor,
-- gerente, escritório, produto, preço de tabela e dados da conta.
-- Todas as outras consultas partem desta view.
-- Dialeto: SQLite (as funções de data usam julianday/strftime).
-- =====================================================================

DROP VIEW IF EXISTS vw_opportunities;

CREATE VIEW vw_opportunities AS
SELECT
    p.opportunity_id,
    p.deal_stage,                                   -- Prospecting, Engaging, Won, Lost
    p.sales_agent,
    t.manager,
    t.regional_office,
    COALESCE(pr.product, p.product)    AS product,     -- nome oficial do cadastro (corrige "GTXPro")
    pr.series,
    pr.sales_price                     AS list_price,
    p.account,
    a.sector,
    a.revenue                          AS account_revenue_mm,  -- receita anual da conta (milhões)
    a.employees                        AS account_employees,
    a.office_location                  AS account_country,
    p.engage_date,
    p.close_date,
    p.close_value,

    -- Indicadores derivados
    CASE WHEN p.deal_stage IN ('Won', 'Lost') THEN 1 ELSE 0 END AS is_closed,
    CASE WHEN p.deal_stage = 'Won'            THEN 1 ELSE 0 END AS is_won,
    CASE WHEN p.deal_stage IN ('Won', 'Lost')
         THEN julianday(p.close_date) - julianday(p.engage_date)
    END                                                      AS cycle_days,
    strftime('%Y', p.close_date) || '-Q' ||
        ((CAST(strftime('%m', p.close_date) AS INTEGER) + 2) / 3) AS close_quarter
FROM sales_pipeline AS p
LEFT JOIN sales_teams AS t  ON t.sales_agent  = p.sales_agent
LEFT JOIN products    AS pr ON pr.product_key = p.product_key   -- chave normalizada (ver load_data.py)
LEFT JOIN accounts    AS a  ON a.account      = p.account;
