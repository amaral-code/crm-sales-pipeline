# Análise de pipeline de vendas B2B com SQL e Python

> **English summary.** End-to-end analysis of 8,800 CRM opportunities (Kaggle, Maven Analytics' fictional company MavenTech). Every business metric is in SQL; Python handles charts, statistical tests and a win/loss model. Key findings: the CRM's weighted pipeline shows US$ 2.43M of expected revenue, but 81% of open deals are older than any deal ever closed, and an age-conditional forecast puts it at about US$ 479K. Win rate does not differ significantly by rep, manager, product, office or sector (chi-square, all p > 0.26; logistic regression AUC 0.55), so revenue gaps come from deal size and product mix, not conversion.

## O problema

Um gestor comercial precisa responder toda semana: quanto o time vende, onde as oportunidades travam, quem puxa o resultado e quanto do que está em negociação vai virar receita. Este projeto responde essas perguntas com os dados de CRM de uma empresa B2B que vende hardware.

**Dados:** [CRM Sales Opportunities](https://www.kaggle.com/datasets/innocentmfa/crm-sales-opportunities), no Kaggle. São 8.800 oportunidades, 30 vendedores, 6 gerentes, 3 escritórios regionais, 85 contas e 7 produtos. Os engajamentos vão de outubro de 2016 a dezembro de 2017, e os valores estão em dólares.

## Principais resultados

| Indicador | Valor |
|---|---|
| Receita ganha | **US$ 10,0 milhões** |
| Negócios ganhos | 4.238 |
| Win rate (ganhos ÷ fechados) | **63,2%** |
| Ticket médio | US$ 2.361 |
| Ciclo mediano de um ganho | 57 dias |
| Ciclo mediano de uma perda | 14 dias |
| Previsão do pipeline em negociação | **US$ 479 mil** (o CRM mostraria US$ 2,43 milhões) |

### 1. O pipeline parece cinco vezes maior do que é
O pipeline ponderado tradicional, que aplica o win rate histórico a todas as 1.589 oportunidades em negociação, chega a **US$ 2,43 milhões**. Só que nenhum negócio do histórico, ganho ou perdido, levou mais de 138 dias para fechar, e **81% das oportunidades abertas já passaram disso**. Elas quase certamente estão mortas e só não foram atualizadas no CRM.

Usando a chance de ganho condicionada ao tempo que cada oportunidade já está aberta, a previsão cai para **US$ 479 mil**. O cenário conservador, que só conta as oportunidades com até 106 dias (o percentil 90 do ciclo dos ganhos), dá US$ 249 mil e funciona como piso.

![Idade do pipeline](images/07_idade_pipeline.png)

### 2. A conversão não depende de quem vende nem do que se vende
O win rate de quase todos os vendedores fica entre 55% e 70%, e o teste qui-quadrado não acha diferença significativa entre eles (p = 0,26). O mesmo vale para gerente, escritório, produto e setor: todos com p acima de 0,26. Uma regressão logística com todos esses atributos chega a AUC de 0,55 em validação cruzada, pouco acima de um sorteio.

A receita, por outro lado, varia mais de 9 vezes entre vendedores. Darcel Schlecht sozinho vendeu **US$ 1,15 milhão (11,5% da empresa)**, mais que o dobro do segundo colocado. As equipes de Melvin Marxen e Dustin Brinkmann têm win rate parecido (62% e 63%), mas a primeira vendeu US$ 2,25 milhões e a segunda US$ 1,09 milhão, porque o ticket médio da equipe de Dustin é o menor da empresa (US$ 1.465).

![Win rate x receita por vendedor](images/05_vendedores_dispersao.png)
![Top 10 vendedores](images/04_top_vendedores.png)

### 3. Um produto traz 35% da receita; outro ocupa o time sem retorno
GTX Pro gerou **US$ 3,51 milhões (35%)**. MG Special responde por 18% dos negócios fechados e só **0,4% da receita**.

No preço, a média engana. Cada produto fecha, em média, entre 98,5% e 100,4% da tabela, mas negócio a negócio o valor vai de 66% a 134% do preço: cerca de 47% dos ganhos fecham abaixo da tabela e 45% acima. Como a variação é simétrica, não aparece uma política de desconto.

![Receita por produto](images/06_receita_produto.png)

### 4. As perdas acontecem cedo
Metade das perdas (51%) sai nos primeiros 15 dias. Nessa faixa o win rate é de 56%; depois, fica entre 66% e 71%. Isso não quer dizer que a primeira quinzena cause as perdas, já que um cliente que não vai comprar costuma dizer não rápido. Mas mostra onde uma qualificação melhor teria mais efeito.

![Win rate por duração do ciclo](images/03_ciclo_win_rate.png)

### 5. Receita concentrada no fim de cada trimestre
O primeiro mês de cada trimestre é o mais fraco (abril, julho e outubro, cerca de US$ 700 mil) e o último é o mais forte (junho, setembro e dezembro, de US$ 1,13 a 1,34 milhão). São só três trimestres completos, então trato isso como hipótese.

![Receita mensal](images/02_receita_mensal.png)

### Outros pontos
- **Cadastro incompleto:** 68% das oportunidades em aberto estão sem a conta preenchida no CRM.
- **Vendedores sem pipeline:** Donn Cantrell, Reed Clapper e Garret Kinder não têm nenhuma oportunidade em aberto.
- **Carteira saudável:** as 10 maiores contas somam 20,7% da receita.

## Recomendações

1. **Limpar o pipeline antes de confiar na previsão:** revisar as 1.291 oportunidades abertas há mais de 138 dias e encerrar as que não têm próximo passo.
2. **Tornar a conta obrigatória** ao abrir uma oportunidade no CRM.
3. **Mexer no mix de produtos, não na conversão:** levar as equipes de ticket baixo para GTX Pro, GTX Plus Pro e MG Advanced.
4. **Testar uma qualificação melhor na primeira quinzena**, com metade do time durante um trimestre, e comparar o win rate das duas metades.
5. **Gerar pipeline para os três vendedores zerados** antes do próximo trimestre.

## Método

- **Qualidade dos dados primeiro:** volume, período, campos vazios, datas invertidas e chaves que não se ligam ([`02_data_quality.sql`](sql/02_data_quality.sql)).
- **Mediana em vez de média** para o ciclo de venda: algumas perdas longas levam a média das perdas para 41 dias, contra uma mediana de 14.
- **Teste antes de concluir:** qui-quadrado para comparar win rates e intervalos de confiança de Wilson no gráfico de vendedores.
- **Sem vazamento no modelo:** a duração do ciclo só existe depois do fechamento, então ficou fora da regressão logística.
- **Previsão condicionada à idade:** para uma oportunidade aberta há N dias, a chance de ganho é o win rate dos negócios que ficaram abertos mais de N dias ([`06_pipeline_forecast.sql`](sql/06_pipeline_forecast.sql)). A limitação e o próximo passo (Kaplan-Meier) estão descritos no notebook.

## Como rodar

```bash
pip install -r requirements.txt   # Python 3.11 ou mais novo
# baixe os CSVs do Kaggle para a pasta data/ (veja data/README.md)
python scripts/load_data.py
jupyter notebook notebooks/analise_pipeline.ipynb
```

O notebook também está publicado no Kaggle, rodando direto sobre o dataset: [Pipeline de vendas B2B: SQL, testes e previsão](https://www.kaggle.com/code/alphacreditengine/pipeline-de-vendas-b2b-sql-testes-e-previs-o). Essa versão é gerada a partir do notebook deste repositório por `python scripts/build_kaggle_notebook.py`, que transforma cada arquivo SQL em uma célula; as duas mostram os mesmos números.

As consultas em `sql/` usam SQLite e podem ser abertas em qualquer cliente SQL (DBeaver, por exemplo), apontando para `data/crm.db`. O passo a passo do painel em Power BI, com as medidas DAX, está em [`dashboard/guia_power_bi.md`](dashboard/guia_power_bi.md).

## Estrutura

```
crm-sales-pipeline/
├── data/            CSVs do Kaggle (fora do Git) e o banco SQLite gerado
├── sql/
│   ├── 01_schema.sql            view base com todas as tabelas ligadas
│   ├── 02_data_quality.sql      checagens de qualidade
│   ├── 03_funnel_kpis.sql       KPIs do funil, receita no tempo e ciclo
│   ├── 04_sales_team.sql        vendedores, gerentes e escritórios
│   ├── 05_products_accounts.sql produtos, preço, setores e contas
│   └── 06_pipeline_forecast.sql cenários de previsão e idade do pipeline
├── scripts/
│   ├── load_data.py             carga e limpeza dos CSVs
│   └── build_kaggle_notebook.py gera a versão do notebook para o Kaggle
├── notebooks/analise_pipeline.ipynb
├── kaggle/analise_pipeline_kaggle.ipynb
├── dashboard/guia_power_bi.md
└── images/                      gráficos usados neste README
```

## Ferramentas

SQL (SQLite, CTEs e window functions) · Python (pandas, matplotlib, SciPy, scikit-learn) · Jupyter · Power BI (DAX)

## Limpeza de dados feita

- O produto "GTXPro" no pipeline não batia com "GTX Pro" no cadastro; criei uma chave normalizada para a junção.
- Corrigi "technolgy" para "technology" e "Philipines" para "Philippines" no cadastro de contas.
- Verifiquei datas invertidas, valores vazios e vendedores ou produtos sem cadastro (nenhum caso).

## Limitações

Os dados são sintéticos e os fechamentos cobrem só março a dezembro de 2017. Não há custo de venda nem margem, então as recomendações tratam de receita e processo comercial. O desfecho dos negócios parece sorteado com probabilidade fixa, o que é comum em dados gerados, mas seria um alerta em dados reais.

---
Feito por Miguel Amaral · [LinkedIn](https://www.linkedin.com/in/miguel-amaral-41a51b284/) · [GitHub](https://github.com/amaral-code)
