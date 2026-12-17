# Guia do painel no Power BI

Este guia monta o painel do projeto no Power BI Desktop, usando os mesmos CSVs do Kaggle. As medidas DAX reproduzem os números das consultas SQL, então o painel e o notebook batem.

## 1. Importar e modelar

1. **Obter dados > Texto/CSV** e importe `sales_pipeline.csv`, `sales_teams.csv`, `products.csv` e `accounts.csv`.
2. No Power Query, em `sales_pipeline`:
   - Mude `engage_date` e `close_date` para **Data** e `close_value` para **Número decimal**.
   - Crie a coluna `product_key`: **Adicionar coluna > Coluna personalizada** com
     `Text.Upper(Text.Remove([product], " "))`
3. Em `products`, crie a mesma coluna `product_key` com a mesma fórmula.
4. Crie uma tabela de calendário (Modelagem > Nova tabela):

```DAX
Calendário =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2016, 10, 1 ), DATE ( 2017, 12, 31 ) ),
    "Ano", YEAR ( [Date] ),
    "Trimestre", "T" & QUARTER ( [Date] ),
    "Mês", FORMAT ( [Date], "yyyy-mm" )
)
```
   As datas cobrem o período dos dados: engajamentos a partir de out/2016 e fechamentos até dez/2017.

5. Relacionamentos (Exibição de modelo), todos de 1 para muitos, filtro em direção única:
   - `sales_teams[sales_agent]` → `sales_pipeline[sales_agent]`
   - `products[product_key]` → `sales_pipeline[product_key]`
   - `accounts[account]` → `sales_pipeline[account]`
   - `Calendário[Date]` → `sales_pipeline[close_date]`

## 2. Medidas DAX

Crie uma tabela vazia chamada `_Medidas` e coloque nela:

```DAX
Oportunidades = COUNTROWS ( sales_pipeline )

Ganhas = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Won" )

Perdidas = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Lost" )

Fechadas = [Ganhas] + [Perdidas]

Em Negociação = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Engaging" )

Win Rate = DIVIDE ( [Ganhas], [Fechadas] )

Receita Ganha =
CALCULATE ( SUM ( sales_pipeline[close_value] ), sales_pipeline[deal_stage] = "Won" )

Ticket Médio = DIVIDE ( [Receita Ganha], [Ganhas] )

Ciclo Médio (dias) =
AVERAGEX (
    FILTER ( sales_pipeline, sales_pipeline[deal_stage] = "Won" ),
    DATEDIFF ( sales_pipeline[engage_date], sales_pipeline[close_date], DAY )
)

Ciclo Mediano (dias) =
MEDIANX (
    FILTER ( sales_pipeline, sales_pipeline[deal_stage] IN { "Won", "Lost" } ),
    DATEDIFF ( sales_pipeline[engage_date], sales_pipeline[close_date], DAY )
)

Preço Realizado =
AVERAGEX (
    FILTER ( sales_pipeline, sales_pipeline[deal_stage] = "Won" ),
    DIVIDE ( sales_pipeline[close_value], RELATED ( products[sales_price] ) )
)

Receita Trimestre Anterior =
CALCULATE ( [Receita Ganha], DATEADD ( Calendário[Date], -1, QUARTER ) )

Crescimento vs Trimestre Anterior =
DIVIDE ( [Receita Ganha] - [Receita Trimestre Anterior], [Receita Trimestre Anterior] )
```

Formate `Win Rate`, `Preço Realizado` e `Crescimento vs Trimestre Anterior` como porcentagem, e as medidas de receita como moeda (US$).

## 3. Layout sugerido (uma página, 16:9)

| Área | Visual | Campos |
|---|---|---|
| Topo | 4 cartões | Receita Ganha, Win Rate, Ticket Médio, Ciclo Mediano (dias) |
| Topo, à direita | Segmentações | Calendário[Trimestre], sales_teams[regional_office], sales_teams[manager] |
| Meio, à esquerda | Gráfico de linhas | Eixo: Calendário[Mês] · Valor: Receita Ganha |
| Meio, à direita | Gráfico de funil ou barras | deal_stage · Oportunidades |
| Baixo, à esquerda | Barras horizontais | sales_pipeline[sales_agent] · Receita Ganha (Top 10 via filtro "N superiores") |
| Baixo, à direita | Matriz | products[product] · Ganhas, Win Rate, Receita Ganha, Preço Realizado |

Escolhas de design:
- Uma cor de destaque e cinza para o resto (no projeto: azul `#257de0` e cinza `#C9CCD1`), a mesma paleta dos gráficos do notebook.
- Títulos que dizem a conclusão, não só o nome da métrica.
- Dica de ferramenta (tooltip) com Win Rate e Ticket Médio nos gráficos de barras.
- Salve o arquivo como `dashboard/crm_pipeline.pbix` e exporte um print para `images/painel_power_bi.png` para o README.

## 4. Conferência

Sem nenhum filtro aplicado, os cartões devem mostrar os mesmos valores da seção "Resultados" do README. Se algum número não bater, confira o relacionamento de `product_key` e o tipo de dado de `close_value`.

## 5. Extra: idade do pipeline

Para levar o achado principal do projeto para o painel, crie em `sales_pipeline` a coluna calculada:

```DAX
Idade (dias) =
IF (
    sales_pipeline[deal_stage] = "Engaging",
    DATEDIFF ( sales_pipeline[engage_date], DATE ( 2017, 12, 31 ), DAY )
)
```

e uma coluna de faixa:

```DAX
Faixa de Idade =
SWITCH (
    TRUE (),
    ISBLANK ( sales_pipeline[Idade (dias)] ), BLANK (),
    sales_pipeline[Idade (dias)] <= 106, "1) até 106 dias",
    sales_pipeline[Idade (dias)] <= 138, "2) 107 a 138 dias",
    sales_pipeline[Idade (dias)] <= 180, "3) 139 a 180 dias",
    "4) mais de 180 dias"
)
```

Um gráfico de colunas com `Faixa de Idade` e `Em Negociação` mostra que 81% do pipeline está aberto há mais de 138 dias, o maior ciclo de venda já registrado nos dados. Os cortes vêm da consulta 2 de `sql/06_pipeline_forecast.sql`: 106 dias é o percentil 90 do ciclo dos ganhos.
