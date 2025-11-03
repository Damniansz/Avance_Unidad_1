
## Proyecto Avance 1: Arquitectura de Datos Fuente

### Introducción

En este informe se presenta el Avance 1: Modelado de Sistemas Operacionales (OLTP) del proyecto de Business Intelligence para TechStore, un minorista de tecnología en crecimiento.

TechStore tiene sus datos dispersos en dos sistemas: la información de productos e inventario se maneja en una base NoSQL (MongoDB), mientras que los datos de ventas, clientes y sucursales se gestionan en una base SQL (PostgreSQL). Este avance se centra en diseñar y documentar ambos sistemas operacionales, asegurando la calidad de los datos que posteriormente se utilizarán en el Data Mart de Ventas.

---

### Justificación del Modelo Dual (SQL y NoSQL)

En TechStore se ha decidido usar un modelo dual: NoSQL para productos y SQL para ventas. Esta decisión se justifica por las características de cada tipo de base de datos:

#### Base de Datos NoSQL (MongoDB) – Catálogo de Productos

MongoDB es ideal para el catálogo de productos porque permite almacenar información flexible y semi-estructurada. Los productos tecnológicos tienen especificaciones muy variables: un smartphone tiene atributos como pantalla, RAM, batería y cámara, mientras que una laptop tiene CPU, GPU, peso y tipo de almacenamiento.

Con MongoDB podemos guardar estas diferencias en un documento anidado llamado `especificaciones` sin necesidad de crear múltiples tablas o columnas que queden vacías. 

#### Base de Datos Relacional (SQL) – Transacciones de Ventas

Las bases de datos SQL como PostgreSQL son más apropiadas para manejar transacciones de ventas porque ofrecen:

- **Consistencia transaccional (ACID)**: Si una venta falla, todo se revierte automáticamente, garantizando que no se registren ventas incompletas o se cobren sin registrar el producto.
- **Relaciones entre entidades**: Las ventas involucran múltiples tablas relacionadas (Clientes, Sucursales, Ventas, Detalle_Ventas) que se conectan mediante llaves foráneas.
- **Consultas analíticas**: SQL es superior para hacer reportes con agregaciones (SUM, AVG, COUNT) y agrupar datos por diferentes criterios.

#### Conexión entre Sistemas

Ambos sistemas se relacionan mediante el campo `sku_producto` que está presente en la tabla `Detalle_Ventas` (SQL) y en la colección `productos` (MongoDB). Este campo permite vincular las ventas con la información detallada de los productos.

---

### Calidad de Datos

La calidad de los datos en los sistemas operacionales es crítica porque cualquier error afectará directamente el análisis de inteligencia de negocio. A continuación se identifican tres problemas potenciales:

#### Problema 1: SKU inexistente en MongoDB

En la tabla `Detalle_Ventas` (PostgreSQL) podría registrarse un `sku_producto` que no existe en la colección `productos` (MongoDB).

**Ejemplo**:
```sql
-- Venta registrada en PostgreSQL
INSERT INTO Detalle_Ventas (id_venta, sku_producto, cantidad, precio_venta_momento)
VALUES (10, 'PROD-INEXISTENTE', 1, 100.00);
-- Se inserta exitosamente
```
```javascript
// Búsqueda en MongoDB
db.productos.findOne({ sku: "PROD-INEXISTENTE" })
// Retorna null (no existe)
```

 No se podrán generar reportes completos que crucen datos de ventas con productos. No se sabrá qué categoría se vendió ni si hay stock suficiente.

**Solución**: Implementar validación en la aplicación de ventas para verificar que el SKU existe en MongoDB antes de registrar la venta. También se puede crear una tabla cache en PostgreSQL que sincronice los SKUs válidos cada cierto tiempo.

---

#### Problema 2: Duplicación de SKUs en MongoDB

Sin un índice único en el campo `sku`, MongoDB permite insertar múltiples productos con el mismo código.

**Ejemplo**:
```javascript
// Se pueden insertar ambos productos
db.productos.insertOne({ sku: "SM-001", nombre: "Samsung A50", precio: 250 });
db.productos.insertOne({ sku: "SM-001", nombre: "Samsung A51", precio: 300 });
// Ambos se insertan exitosamente
```

 Ambigüedad al procesar ventas (¿cuál producto se vendió realmente?). Stock total incorrecto y precios inconsistentes en reportes.

**Solución**: Crear un índice único en MongoDB:
```javascript
db.productos.createIndex({ sku: 1 }, { unique: true });
```

También implementar validación en la aplicación antes de insertar nuevos productos y realizar limpieza de datos históricos para eliminar duplicados existentes.

---

#### Problema 3: Inconsistencia en los precios entre sistemas

El `precio_venta_momento` en `Detalle_Ventas` (SQL) podría no coincidir con el `precio` actual en productos (MongoDB), causando confusión en análisis de márgenes de ganancia.

**Ejemplo**:
```javascript
// MongoDB - Precio actual del producto
db.productos.findOne({ sku: "SM-001" })
// { precio_unitario: 250.00 }
```
```sql
-- PostgreSQL - Precio al que se vendió hace 3 meses
SELECT precio_venta_momento FROM Detalle_Ventas 
WHERE sku_producto = 'SM-001' AND fecha_venta = '2024-08-01';
-- Retorna: 300.00 (precio antiguo)
```
Confusión al comparar precios históricos vs actuales, también reportes de rentabilidad incorrectos.

**Solución**: Mantener un historial de precios en MongoDB con fechas de vigencia

---

### Conclusión

El modelo dual SQL y NoSQL es apropiado para TechStore porque combina la flexibilidad de MongoDB para productos con la consistencia transaccional de PostgreSQL para ventas.

Los tres problemas identificados (SKUs inexistentes, duplicación de códigos e inconsistencia de precios) deben resolverse mediante validaciones en la aplicación, índices únicos y sincronización periódica entre sistemas. Estos controles de calidad son esenciales porque cualquier error en los datos operacionales afectará directamente los reportes y el análisis de inteligencia de negocio.

Para la siguiente fase del proyecto (ETL y Data Mart), será necesario implementar procesos de limpieza y transformación de datos que manejen estas inconsistencias antes de cargar la información al sistema.