"""Carrega os CSVs do Kaggle em um banco SQLite (data/crm.db).

Uso:  python scripts/load_data.py

O que o script faz:
1. Lê os quatro CSVs de data/.
2. Padroniza texto (remove espaços extras) e datas (formato ISO AAAA-MM-DD).
3. Cria uma chave de produto normalizada, porque o mesmo produto pode aparecer
   escrito de formas diferentes entre as tabelas (ex.: "GTX Pro" x "GTXPro").
4. Corrige erros de digitação conhecidos no cadastro de contas
   ("technolgy" -> "technology", "Philipines" -> "Philippines").
5. Grava as tabelas no SQLite e roda sql/01_schema.sql para criar as views.
"""
from pathlib import Path
import sqlite3
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
DB = DATA / "crm.db"
TABLES = ["accounts", "products", "sales_teams", "sales_pipeline"]

# Erros de digitação encontrados no cadastro de contas (accounts.csv)
TYPO_FIXES = {
    "sector": {"technolgy": "technology"},
    "office_location": {"Philipines": "Philippines"},
}


def product_key(s: pd.Series) -> pd.Series:
    """Chave de junção: sem espaços e em maiúsculas ("GTX Pro" -> "GTXPRO")."""
    return s.str.replace(r"\s+", "", regex=True).str.upper()


def main() -> None:
    frames = {}
    for name in TABLES:
        path = DATA / f"{name}.csv"
        if not path.exists():
            raise SystemExit(f"Arquivo não encontrado: {path}. Veja data/README.md")
        df = pd.read_csv(path)
        df.columns = [c.strip().lower() for c in df.columns]
        for col in df.select_dtypes(include=["object", "string"]).columns:
            df[col] = df[col].str.strip()
        frames[name] = df

    for col, fixes in TYPO_FIXES.items():
        frames["accounts"][col] = frames["accounts"][col].replace(fixes)

    pipe = frames["sales_pipeline"]
    for col in ["engage_date", "close_date"]:
        pipe[col] = pd.to_datetime(pipe[col], errors="coerce").dt.strftime("%Y-%m-%d")
    pipe["product_key"] = product_key(pipe["product"])
    frames["products"]["product_key"] = product_key(frames["products"]["product"])

    DB.unlink(missing_ok=True)
    with sqlite3.connect(DB) as con:
        for name, df in frames.items():
            df.to_sql(name, con, index=False)
        con.executescript((ROOT / "sql" / "01_schema.sql").read_text(encoding="utf-8"))
        for name in TABLES:
            n = con.execute(f"SELECT COUNT(*) FROM {name}").fetchone()[0]
            print(f"{name:15s} {n:>6,} linhas")
    print(f"Banco criado em {DB}")


if __name__ == "__main__":
    main()
