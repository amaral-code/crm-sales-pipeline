# Análise de pipeline de vendas B2B com SQL e Python

> **English summary.** End-to-end sales pipeline analysis of 8,800 CRM opportunities (Kaggle, Maven Analytics' fictional company MavenTech). SQL for every metric, Python for charts, and a Power BI build guide. Key finding: the open pipeline looks like US$ 2.43M of expected revenue, but 93% of deals in negotiation are older than the normal sales cycle, so a realistic forecast is about US$ 249K. Revenue gaps between reps and managers come from deal size and product mix, not from win rate.

## O problema

Um gestor comercial precisa responder toda semana: quanto o time vende, onde as oportunidades travam, quem puxa o resultado e quanto do que está em negociação vai virar receita. Este projeto responde essas perguntas com os dados de CRM de uma empresa B2B que vende hardware.

**Dados:** [CRM Sales Opportunities](https://www.kaggle.com/datasets/innocentmfa/crm-sales-opportunities), no Kaggle. São 8.800 oportunidades, 30 vendedores, 6 gerentes, 3 escritórios regionais, 85 contas e 7 produtos, de outubro de 2016 a dezembro de 2017. Os valores estão em dólares.

## Principais resultados

| Indicador | Valor |
|---|---|
| Receita ganha | **US$ 10,0 milhões** |
| Negócios ganhos | 4.238 |
| Win rate (ganhos ÷ fechados) | **63,2%** |
| Ticket médio | US$ 2.361 |
| Ciclo mediano de um ganho | 57 dias |
| Ciclo mediano de uma perda | 14 dias |

### 1. O pipeline parece 10 vezes maior do que é
Pelo pipeline ponderado tradicional, as 1.589 oportunidades em negociação valeriam **US$ 2,43 milhões**. Mas 93% delas estão abertas há mais de 90 dias, e 90% dos negócios ganhos fecham em até 106 dias. Considerando só as 157 oportunidades dentro do ciclo normal, a previsão realista é de **US$ 249 mil**.

![Idade do pipeline](images/07_idade_pipeline.png)

### 2. As perdas acontecem cedo
Metade das perdas (51%) acontece nos primeiros 15 dias. Nessa faixa o win rate é de 56%; depois dela, fica entre 66% e 71%.

![Win rate por duração do ciclo](images/03_ciclo_win_rate.png)

### 3. A diferença entre vendedores está no tamanho do negócio, não na conversão
O win rate de quase todos os vendedores fica entre 55% e 70%, mas a receita varia mais de 9 vezes. Darcel Schlecht sozinho vendeu **US$ 1,15 milhão (11,5% da empresa)**, mais que o dobro do segundo colocado. Entre os gerentes, as equipes de Melvin Marxen e Dustin Brinkmann têm win rate parecido (62% e 63%), mas a primeira vendeu US$ 2,25 milhões e a segunda US$ 1,09 milhão, porque o ticket médio da equipe de Dustin é o menor da empresa (US$ 1.465).

![Top 10 vendedores](images/04_top_vendedores.png)
![Win rate x receita por vendedor](images/05_vendedores_dispersao.png)

### 4. Um produto traz 35% da receita, outro ocupa o time sem retorno
GTX Pro gerou **US$ 3,51 milhões (35%)**. MG Special responde por 18% dos negócios fechados e só **0,4% da receita**. Não há desconto: os negócios fecham pelo preço de tabela.

![Receita por produto](images/06_receita_produto.png)

### 5. Receita concentrada no fim de cada trimestre
O primeiro mês de cada trimestre é o mais fraco (abril, julho e outubro, cerca de US$ 700 mil) e o último é o mais forte (junho, setembro e dezembro, de US$ 1,13 a 1,34 milhão).

![Receita mensal](images/02_receita_mensal.png)

### Outros pontos
- **Cadastro incompleto:** 68% das oportunidades em aberto estão sem a conta preenchida no CRM.
- **Vendedores sem pipeline:** Donn Cantrell, Reed Clapper e Garret Kinder não têm nenhuma oportunidade em aberto.
- **Carteira saudável:** as 10 maiores contas somam 20,7% da receita, e o win rate varia pouco entre setores (61% a 65%).

## Recomendações

1. **Limpar o pipeline:** revisar as 1.479 oportunidades paradas há mais de 90 dias e encerrar as que não têm próximo passo.
2. **Tornar a conta obrigatória** ao abrir uma oportunidade no CRM.
3. **Trabalhar o mix de produtos:** levar as equipes de ticket baixo para GTX Pro, GTX Plus Pro e MG Advanced.
4. **Reforçar a primeira quinzena da negociação**, com melhor qualificação antes de engajar o cliente.
5. **Gerar pipeline para os três vendedores zerados** antes do próximo trimestre.

## Como rodar

```bash
pip install -r requirements.txt
# baixe os CSVs do Kaggle para a pasta data/ (veja data/README.md)
python scripts/load_data.py
jupyter notebook notebooks/analise_pipeline.ipynb
```

As consultas em `sql/` usam SQLite e também podem ser abertas em qualquer cliente SQL (DBeaver, por exemplo) apontando para `data/crm.db`. O passo a passo do painel em Power BI, com as medidas DAX, está em [`dashboard/guia_power_bi.md`](dashboard/guia_power_bi.md).

## Estrutura

```
crm-sales-pipeline/
├── data/            CSVs do Kaggle (fora do Git) e o banco SQLite gerado
├── sql/
│   ├── 01_schema.sql            view base com todas as tabelas ligadas
│   ├── 02_data_quality.sql      checagens de qualidade
│   ├── 03_funnel_kpis.sql       KPIs do funil, receita no tempo e ciclo
│   ├── 04_sales_team.sql        vendedores, gerentes e escritórios
│   ├── 05_products_accounts.sql produtos, desconto, setores e contas
│   └── 06_pipeline_forecast.sql previsão ponderada e idade do pipeline
├── scripts/load_data.py         carga e limpeza dos CSVs
├── notebooks/analise_pipeline.ipynb
├── dashboard/guia_power_bi.md
└── images/                      gráficos usados neste README
```

## Ferramentas

SQL (SQLite, CTEs e window functions) · Python (pandas, matplotlib) · Jupyter · Power BI (DAX)

## Limpeza de dados feita

- O produto "GTXPro" no pipeline não batia com "GTX Pro" no cadastro; criei uma chave normalizada para a junção.
- Corrigi "technolgy" para "technology" e "Philipines" para "Philippines" no cadastro de contas.
- Verifiquei datas invertidas, valores vazios e vendedores ou produtos sem cadastro (nenhum caso).

## Limitações

Os dados são fictícios e cobrem só 2017. Não há custo de venda nem margem, então as recomendações tratam de receita e processo comercial. O primeiro trimestre tem só o mês de março, porque os primeiros negócios fecharam em 01/03/2017.

---
Feito por Miguel Amaral · [LinkedIn](https://www.linkedin.com/in/miguel-amaral-41a51b284/) · [GitHub](https://github.com/amaral-code)
