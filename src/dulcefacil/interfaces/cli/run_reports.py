import os

import matplotlib.pyplot as plt
import seaborn as sns
from dotenv import load_dotenv

from dulcefacil.application.use_cases.run_reports import run_query


def main():
    load_dotenv()  # reads .env locally (not committed)

    sns.set(style="whitegrid")

    schema = os.getenv("DB_SCHEMA", "dulcefacil")
    os.makedirs("outputs", exist_ok=True)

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
    df_ventas_producto = run_query(sql_ventas_por_producto)
    print("=== Ventas por producto ===")
    print(df_ventas_producto)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_ventas_producto,
        x="producto",
        y="total_vendido",
        hue="producto",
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
    df_pedidos_cliente = run_query(sql_pedidos_por_cliente)
    print("=== Pedidos y total por cliente ===")
    print(df_pedidos_cliente)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_pedidos_cliente,
        x="cliente",
        y="total_compras",
        hue="cliente",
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
    df_pedidos_ruta = run_query(sql_pedidos_por_ruta)
    print("=== Pedidos y total por ruta ===")
    print(df_pedidos_ruta)
    print()

    plt.figure(figsize=(8, 5))
    sns.barplot(
        data=df_pedidos_ruta,
        x="ruta",
        y="total_ruta",
        hue="ruta",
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
    df_resumen_estado = run_query(sql_resumen_estado)
    print("=== Resumen por estado de pedido ===")
    print(df_resumen_estado)
    print()

    plt.figure(figsize=(6, 4))
    sns.barplot(
        data=df_resumen_estado,
        x="estado",
        y="num_pedidos",
        hue="estado",
        legend=False,
        palette="Set2",
    )
    plt.title("Cantidad de pedidos por estado")
    plt.xlabel("Estado")
    plt.ylabel("Número de pedidos")
    plt.tight_layout()
    plt.savefig("outputs/pedidos_por_estado.png")
    plt.close()

    print("Gráficos generados en outputs/: ventas_por_producto.png, total_por_cliente.png, total_por_ruta.png, pedidos_por_estado.png")


if __name__ == "__main__":
    main()
