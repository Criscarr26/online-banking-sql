# Banca Online — Diseño de base de datos en MySQL

Proyecto final de *Base de Datos* (ITLA): diseño e implementación completa del esquema
relacional de una banca en línea.

## Contenido

- [`banca_online.sql`](banca_online.sql) — script completo: creación de tablas,
  índices, datos de ejemplo y consultas.
- [`docs/Banca_Online_BDD_Final.pdf`](docs/Banca_Online_BDD_Final.pdf) — documentación
  del proyecto con el modelo y las decisiones de diseño.

## Esquema

El modelo cubre el núcleo de una banca digital: **usuarios**, **cuentas** (ahorro y
corriente, multi-moneda), **transacciones** (depósitos, retiros y transferencias),
con integridad referencial mediante claves foráneas y acciones en cascada.

## Aspectos destacados

- **Índices estratégicos** en columnas de búsqueda frecuente (estados, fechas, moneda),
  con consultas `EXPLAIN` que verifican su uso.
- **Consultas de negocio**: usuarios activos recientes, saldos por tipo de cuenta y
  moneda, cuentas abiertas por período, entre otras.
- **Datos de ejemplo** ficticios para probar el esquema de inmediato.

## Uso

```sql
-- En MySQL 8+
SOURCE banca_online.sql;
```
