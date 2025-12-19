# DulceFácil (PostgreSQL) - Reportes con Arquitectura Limpia

Proyecto del caso **DulceFácil**: modelo físico en PostgreSQL + reportes que consultan la base y generan gráficos.

## Estructura (Clean Architecture)
- `src/dulcefacil/domain/`: modelos/reglas del negocio (sin DB)
- `src/dulcefacil/application/`: casos de uso
- `src/dulcefacil/infrastructure/`: conexión a PostgreSQL
- `src/dulcefacil/interfaces/`: CLI para ejecutar reportes

## 1) Crear DB y cargar datos
1. Crea una base de datos en PostgreSQL, por ejemplo: `dulcefacil_db`
2. Ejecuta el script:
   - `sql/DulceFacil_PostgreSQL.sql`

## 2) Configurar variables de entorno
Copia `.env.example` a `.env` y edita tus datos.

## 3) Instalar dependencias
```
python -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

## 4) Ejecutar reportes
Desde la raíz del proyecto:
```
python -m dulcefacil.interfaces.cli.run_reports
```

Los gráficos se guardan en `outputs/`.

## Seguridad
- No subas tu `.env` a GitHub (está en `.gitignore`).
