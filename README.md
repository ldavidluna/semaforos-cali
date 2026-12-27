# Semáforos de Cali

Geovisor colaborativo del estado de las intersecciones semaforizadas de Cali. Cualquier persona puede consultar el mapa y reportar, por separado, si funcionan los módulos vehiculares y los peatonales.

## Archivos

- `index.html`: el geovisor.
- `base.js` y `config.js`: conexión con la base de datos (Supabase). `config.js` solo lleva la clave pública.
- `base-de-datos.sql`: tablas, permisos y límites de envío.
- `intersecciones.json`: inventario. `q` indica el origen de la ubicación: `O` capa oficial, `C` calculada con la nomenclatura vial, `A` aproximada, `S` sin ubicar. `co` es la comuna del listado oficial cuando no coincide con la ubicación.
- `comunas.json`, `vias.json`, `calles.json`: cartografía de base.

## Moderación

Para retirar un reporte falso u ofensivo: Supabase, Table Editor, tabla `reportes`, marcar `oculto`.

## Fuentes

Intersecciones semaforizadas 2025, Secretaría de Movilidad de Cali (datos.cali.gov.co, CC BY). Capas geográficas de IDESC, Alcaldía de Cali.

El listado oficial marca las 517 intersecciones como «Operativo». Aquí todas empiezan sin verificar.
