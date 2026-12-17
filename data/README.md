# Dados

Os dados não ficam no repositório. Baixe do Kaggle e coloque os arquivos `.csv` nesta pasta:

- Dataset: [CRM Sales Opportunities](https://www.kaggle.com/datasets/innocentmfa/crm-sales-opportunities) (dados fictícios da Maven Analytics, empresa "MavenTech")
- Arquivos esperados: `accounts.csv`, `products.csv`, `sales_teams.csv`, `sales_pipeline.csv` (e `data_dictionary.csv`, opcional)

Depois rode `python scripts/load_data.py` para criar o banco `data/crm.db`.

Os dados são da Maven Analytics, publicados no Kaggle sob licença Apache 2.0. O código deste repositório usa a licença MIT (veja `LICENSE`).
