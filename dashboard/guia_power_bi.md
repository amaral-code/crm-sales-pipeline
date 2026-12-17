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
Calendario =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2016, 10, 1 ), DATE ( 2017, 12, 31 ) ),
    "Ano", YEAR ( [Date] ),
    "Trimestre", "T" & QUARTER ( [Date] ),
    "Mes", FORMAT ( [Date], "yyyy-mm" )
)
```
   Ajuste as datas de início e fim ao período real dos dados.

5. Relacionamentos (Exibição de modelo), todos de 1 para muitos, filtro em direção única:
   - `sales_teams[sales_agent]` → `sales_pipeline[sales_agent]`
   - `products[product_key]` → `sales_pipeline[product_key]`
   - `accounts[account]` → `sales_pipeline[account]`
   - `Calendario[Date]` → `sales_pipeline[close_date]`

## 2. Medidas DAX

Crie uma tabela vazia chamada `_Medidas` e coloque nela:

```DAX
Oportunidades = COUNTROWS ( sales_pipeline )

Ganhas = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Won" )

Perdidas = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Lost" )

Fechadas = [Ganhas] + [Perdidas]

Em Negociacao = CALCULATE ( [Oportunidades], sales_pipeline[deal_stage] = "Engaging" )

Win Rate = DIVIDE ( [Ganhas], [Fechadas] )

Receita Ganha =
CALCULATE ( SUM ( sales_pipeline[close_value] ), sales_pipeline[deal_stage] = "Won" )

Ticket Medio = DIVIDE ( [Receita Ganha], [Ganhas] )

Ciclo Medio (dias) =
AVERAGEX (
    FILTER ( sales_pipeline, sales_pipeline[deal_stage] = "Won" ),
    DATEDIFF ( sales_pipeline[engage_date], sales_pipeline[close_date], DAY )
)

Desconto Medio =
1 - AVERAGEX (
    FILTER ( sales_pipeline, sales_pipeline[deal_stage] = "Won" ),
    DIVIDE ( sales_pipeline[close_value], RELATED ( products[sales_price] ) )
)

Receita Trimestre Anterior =
CALCULATE ( [Receita Ganha], DATEADD ( Calendario[Date], -1, QUARTER ) )

Crescimento vs Trimestre Anterior =
DIVIDE ( [Receita Ganha] - [Receita Trimestre Anterior], [Receita Trimestre Anterior] )
```

Formate `Win Rate`, `Desconto Medio` e `Crescimento vs Trimestre Anterior` como porcentagem, e as medidas de receita como moeda (US$).

## 3. Layout sugerido (uma página, 16:9)

| Área | Visual | Campos |
|---|---|---|
| Topo | 4 cartões | Receita Ganha, Win Rate, Ticket Medio, Ciclo Medio (dias) |
| Topo, à direita | Segmentações | Calendario[Trimestre], sales_teams[regional_office], sales_teams[manager] |
| Meio, à esquerda | Gráfico de linhas | Eixo: Calendario[Mes] · Valor: Receita Ganha |
| Meio, à direita | Gráfico de funil ou barras | deal_stage · Oportunidades |
| Baixo, à esquerda | Barras horizontais | sales_pipeline[sales_agent] · Receita Ganha (Top 10 via filtro "N superiores") |
| Baixo, à direita | Matriz | products[product] · Ganhas, Win Rate, Receita Ganha, Desconto Medio |

Boas práticas que recrutadores notam:
- Uma cor de destaque e cinza para o resto (no projeto: azul `#257de0` e cinza `#C9CCD1`).
- Títulos que dizem a conclusão, não só o nome da métrica.
- Dica de ferramenta (tooltip) com Win Rate e Ticket Medio nos gráficos de barras.
- Salve o arquivo como `dashboard/crm_pipeline.pbix` e exporte um print para `images/painel_power_bi.png` para o README.

## 4. Conferência

Com nenhum filtro aplicado, os cartões devem mostrar os mesmos valores da seção "Resultados" do README. Se algum número não bater, confira o relacionamento de `product_key` e o tipo de dado de `close_value`.

## 5. Extra: idade do pipeline

Para mostrar o achado principal do projeto no painel, crie em `sales_pipeline` a coluna calculada:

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
    sales_pipeline[Idade (dias)] <= 30, "até 30 dias",
    sales_pipeline[Idade (dias)] <= 90, "31 a 90 dias",
    sales_pipeline[Idade (dias)] <= 180, "91 a 180 dias",
    "mais de 180 dias"
)
```

Um gráfico de colunas com `Faixa de Idade` e `Em Negociacao` mostra que a maior parte do pipeline está parada.
