"""Gera a versão do notebook que roda sozinha no Kaggle.

Uso:  python scripts/build_kaggle_notebook.py

No Kaggle não existem as pastas sql/ e scripts/ deste repositório. Este
script parte de notebooks/analise_pipeline.ipynb e troca só a célula de
preparação: ela passa a carregar os CSVs do dataset anexado, rodar a mesma
limpeza de scripts/load_data.py e ler as consultas de células com o
conteúdo dos arquivos .sql, um arquivo por célula. O resto do notebook fica igual, então as duas
versões sempre mostram os mesmos números.

Saída: kaggle/analise_pipeline_kaggle.ipynb (sem saídas; o Kaggle executa).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "notebooks" / "analise_pipeline.ipynb"
OUT = ROOT / "kaggle" / "analise_pipeline_kaggle.ipynb"
REPO = "https://github.com/amaral-code/crm-sales-pipeline"

SETUP_MARK = "def sql_file(name):"

LOADER = '''
# --- Carga dos dados (mesma lógica de scripts/load_data.py) ----------------
def achar_dados():
    """Procura a pasta com os CSVs: dataset anexado no Kaggle ou data/ local."""
    candidatos = sorted(Path("/kaggle/input").glob("**/sales_pipeline.csv"))
    candidatos += [p / "sales_pipeline.csv" for p in (Path("data"), Path("../data"))]
    for c in candidatos:
        if c.exists():
            return c.parent
    raise FileNotFoundError("Anexe o dataset 'CRM Sales Opportunities' ao notebook.")

TYPO_FIXES = {"sector": {"technolgy": "technology"},
              "office_location": {"Philipines": "Philippines"}}

def product_key(s):
    return s.str.replace(r"\\s+", "", regex=True).str.upper()

def carregar(con, pasta):
    frames = {}
    for nome in ["accounts", "products", "sales_teams", "sales_pipeline"]:
        df = pd.read_csv(pasta / f"{nome}.csv")
        df.columns = [c.strip().lower() for c in df.columns]
        for col in df.select_dtypes(include=["object", "string"]).columns:
            df[col] = df[col].str.strip()
        frames[nome] = df
    for col, fixes in TYPO_FIXES.items():
        frames["accounts"][col] = frames["accounts"][col].replace(fixes)
    pipe = frames["sales_pipeline"]
    for col in ["engage_date", "close_date"]:
        pipe[col] = pd.to_datetime(pipe[col], errors="coerce").dt.strftime("%Y-%m-%d")
    pipe["product_key"] = product_key(pipe["product"])
    frames["products"]["product_key"] = product_key(frames["products"]["product"])
    for nome, df in frames.items():
        df.to_sql(nome, con, index=False, if_exists="replace")
    con.executescript(SQL["01_schema.sql"])

con = sqlite3.connect(":memory:")
carregar(con, achar_dados())
print("Oportunidades carregadas:", con.execute("SELECT COUNT(*) FROM vw_opportunities").fetchone()[0])
'''


def main() -> None:
    nb = json.loads(SRC.read_text(encoding="utf-8"))
    cells = nb["cells"]

    setup_idx = next(i for i, c in enumerate(cells)
                     if c["cell_type"] == "code" and SETUP_MARK in "".join(c["source"]))
    setup = "".join(cells[setup_idx]["source"])

    sql = {p.name: p.read_text(encoding="utf-8") for p in sorted((ROOT / "sql").glob("*.sql"))}
    for name, text in sql.items():
        assert '"""' not in text and "\\" not in text, f"{name}: aspas triplas ou barra invertida"
    sql_cells = [{"cell_type": "markdown", "metadata": {},
                  "source": "### Consultas SQL\nO mesmo conteúdo dos arquivos da pasta `sql/` do repositório, "
                            "um arquivo por célula. As análises abaixo chamam cada consulta pelo número."}]
    sql_cells.append({"cell_type": "code", "metadata": {}, "execution_count": None, "outputs": [],
                      "source": "SQL = {}"})
    for name, text in sql.items():
        sql_cells.append({"cell_type": "code", "metadata": {}, "execution_count": None, "outputs": [],
                          "source": f'SQL["{name}"] = """\n{text.rstrip()}\n"""'})

    # Caminhos: no Kaggle só /kaggle/working aceita escrita
    setup = setup.replace(
        'ROOT = Path.cwd().parent if Path.cwd().name == "notebooks" else Path.cwd()\n'
        'con = sqlite3.connect(ROOT / "data" / "crm.db")\n'
        'IMG = ROOT / "images"\n',
        'IMG = Path("/kaggle/working/images") if Path("/kaggle/working").exists() else Path("images")\n',
    )
    setup = setup.replace(
        '    text = (ROOT / "sql" / name).read_text(encoding="utf-8")\n',
        '    text = SQL[name]\n',
    )
    assert "ROOT" not in setup, "a célula de preparação mudou; ajuste o build"
    head, tail = setup.split("\n\n# Estilo dos gráficos", 1)
    setup = (head + "\n" + LOADER + "\n# Estilo dos gráficos" + tail)

    cells[setup_idx] = {"cell_type": "code", "metadata": {}, "execution_count": None,
                        "outputs": [], "source": setup}

    note = {"cell_type": "markdown", "metadata": {},
            "source": (f"> Versão para o Kaggle do projeto [crm-sales-pipeline]({REPO}). "
                       "No repositório, cada consulta fica em um arquivo da pasta `sql/`; "
                       "aqui cada arquivo vira uma célula, logo no começo, sem mudar nenhuma linha. "
                       "O repositório também tem o guia do painel em Power BI.")}
    cells[setup_idx:setup_idx] = sql_cells
    cells.insert(1, note)

    for c in cells:
        c.pop("id", None)
        if c["cell_type"] == "code":
            c["outputs"], c["execution_count"] = [], None

    nb["nbformat"], nb["nbformat_minor"] = 4, 4
    nb["metadata"] = {"kernelspec": {"display_name": "Python 3", "language": "python", "name": "python3"},
                      "language_info": {"name": "python"}}
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps(nb, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Gerado: {OUT.relative_to(ROOT)} ({len(cells)} células)")


if __name__ == "__main__":
    main()
