import os
from urllib.parse import quote_plus

import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from sqlalchemy import create_engine
from dotenv import load_dotenv


def get_engine():
    """
    Crea un engine de SQLAlchemy para PostgreSQL usando variables de entorno (.env).
    """
    load_dotenv()  # carga DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD, DB_SCHEMA

    user = os.getenv("DB_USER", "postgres")
    password = os.getenv("DB_PASSWORD", "")
    host = os.getenv("DB_HOST", "localhost")
    port = os.getenv("DB_PORT", "5432")
    db_name = os.getenv("DB_NAME", "dulcefacil_db")

    # escapa por si la contraseña tiene caracteres raros
    password_quoted = quote_plus(password)

    url = f"postgresql+psycopg2://{user}:{password_quoted}@{host}:{port}/{db_name}"
    engine = create_engine(url)
    return engine


def run_query(engine, sql: str, params=None) -> pd.DataFrame:
    """
    Ejecuta un SQL y devuelve un DataFrame, usando el engine de SQLAlchemy.
    """
    with engine.connect() as conn:
        df = pd.read_sql(sql, conn, params=params)
    return df


def main():
    # Configurar estilo de gráficos
    sns.set(style="whitegrid")

    # Directorio de salida para imágenes
    os.makedirs("outputs", exist_ok=True)

    # Engine de conexión
    engine = get_engine()

    # Esquema de la BD (por defecto "dulcefacil")
    schema = os.getenv("DB_SCHEMA", "dulcefacil")

    # 1) Ventas por producto
    sql_ventas_por_producto = f"""
    SELECT 
        p.nombre AS producto,
        SUM(d.subtotal) AS total_vendido,
        COUNT(DISTINCT d.id_pedido) AS num_pedidos
    FROM {schema}.detalle_pedido d
    JOIN {schema}.productos p ON p.id_producto = d.id_producto
    GROUP BY p.nombre
    ORDER BY total_vendido DESC;
    """

    df_ventas_producto = run_query(engine, sql_ventas_por_producto)
    print("=== Ventas por producto ===")
    print(df_ventas_producto)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_ventas_producto,
        x="producto",
        y="total_vendido",
        hue="producto",      # evita FutureWarning
        legend=False,
        palette="viridis",
    )
    plt.title("Total de ventas por producto")
    plt.xlabel("Producto")
    plt.ylabel("Total vendido")
    plt.xticks(rotation=30, ha="right")
    plt.tight_layout()
    plt.savefig("outputs/ventas_por_producto.png")
    plt.close()

    # 2) Pedidos y monto por cliente
    sql_pedidos_por_cliente = f"""
    SELECT 
        c.nombre AS cliente,
        COUNT(p.id_pedido) AS num_pedidos,
        SUM(p.total) AS total_compras
    FROM {schema}.pedidos p
    JOIN {schema}.clientes c ON c.id_cliente = p.id_cliente
    GROUP BY c.nombre
    ORDER BY total_compras DESC;
    """

    df_pedidos_cliente = run_query(engine, sql_pedidos_por_cliente)
    print("=== Pedidos y total por cliente ===")
    print(df_pedidos_cliente)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_pedidos_cliente,
        x="cliente",
        y="total_compras",
        hue="cliente",       # evita FutureWarning
        legend=False,
        palette="magma",
    )
    plt.title("Total de compras por cliente")
    plt.xlabel("Cliente")
    plt.ylabel("Total comprado")
    plt.xticks(rotation=30, ha="right")
    plt.tight_layout()
    plt.savefig("outputs/total_por_cliente.png")
    plt.close()

    # 3) Pedidos y monto por ruta
    sql_pedidos_por_ruta = f"""
    SELECT 
        r.nombre AS ruta,
        COUNT(p.id_pedido) AS num_pedidos,
        SUM(p.total) AS total_ruta
    FROM {schema}.pedidos p
    JOIN {schema}.rutas r ON r.id_ruta = p.id_ruta
    GROUP BY r.nombre
    ORDER BY total_ruta DESC;
    """

    df_pedidos_ruta = run_query(engine, sql_pedidos_por_ruta)
    print("=== Pedidos y total por ruta ===")
    print(df_pedidos_ruta)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_pedidos_ruta,
        x="ruta",
        y="total_ruta",
        hue="ruta",          # evita FutureWarning
        legend=False,
        palette="Blues_d",
    )
    plt.title("Total de ventas por ruta")
    plt.xlabel("Ruta")
    plt.ylabel("Total vendido")
    plt.xticks(rotation=30, ha="right")
    plt.tight_layout()
    plt.savefig("outputs/total_por_ruta.png")
    plt.close()

    # 4) Resumen por estado de pedido
    sql_resumen_estado = f"""
    SELECT 
        estado,
        COUNT(*) AS num_pedidos,
        SUM(total) AS monto_total
    FROM {schema}.pedidos
    GROUP BY estado
    ORDER BY num_pedidos DESC;
    """

    df_resumen_estado = run_query(engine, sql_resumen_estado)
    print("=== Resumen por estado de pedido ===")
    print(df_resumen_estado)
    print()

    plt.figure(figsize=(6, 4))
    sns.barplot(
        data=df_resumen_estado,
        x="estado",
        y="num_pedidos",
        hue="estado",        # evita FutureWarning
        legend=False,
        palette="Set2",
    )
    plt.title("Cantidad de pedidos por estado")
    plt.xlabel("Estado")
    plt.ylabel("Número de pedidos")
    plt.tight_layout()
    plt.savefig("outputs/pedidos_por_estado.png")
    plt.close()

    print("Gráficos generados en outputs/:")
    print(" - ventas_por_producto.png")
    print(" - total_por_cliente.png")
    print(" - total_por_ruta.png")
    print(" - pedidos_por_estado.png")


if __name__ == "__main__":
    main()