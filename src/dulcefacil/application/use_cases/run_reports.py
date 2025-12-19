import pandas as pd
from dulcefacil.infrastructure.db.postgres_connection import get_connection

def run_query(sql: str, params=None) -> pd.DataFrame:
    """Run a SQL query and return a DataFrame."""
    conn = get_connection()
    try:
        return pd.read_sql(sql, conn, params=params)
    finally:
        conn.close()
