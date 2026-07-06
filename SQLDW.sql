/* =====================================================
   PROYECTO: ANGELO STORE
   SOLUCIÓN DE INTELIGENCIA DE NEGOCIOS
   METODOLOGÍA: HEFESTO

   Este script contiene:
   1. Creación de la base OLTP simulada
   2. Creación del Data Warehouse
   3. Script de limpieza para SSIS
   4. Consultas de carga para dimensiones
   5. Consulta de carga para tabla de hechos
   6. Consultas de verificación
   ===================================================== */


/* =====================================================
   CREACIÓN DE BASE OLTP SIMULADA
   de Angelo Store.
   ===================================================== */

IF DB_ID('AngeloStore_OLTP') IS NOT NULL
BEGIN
    ALTER DATABASE AngeloStore_OLTP SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AngeloStore_OLTP;
END
GO

CREATE DATABASE AngeloStore_OLTP;
GO

USE AngeloStore_OLTP;
GO


/* =====================================================
    TABLA CATEGORIAS
   Guarda las categorías de los productos.
   Ejemplo: tecnología, hogar, accesorios, etc.
   ===================================================== */

CREATE TABLE Categorias (
    IdCategoria INT IDENTITY(1,1) PRIMARY KEY,
    NombreCategoria VARCHAR(100) NOT NULL,
    Descripcion VARCHAR(255)
);
GO


/* =====================================================
  TABLA PRODUCTOS
   Guarda los productos vendidos por Angelo Store.
   Cada producto pertenece a una categoría.
   ===================================================== */

CREATE TABLE Productos (
    IdProducto INT IDENTITY(1,1) PRIMARY KEY,
    NombreProducto VARCHAR(150) NOT NULL,
    IdCategoria INT NOT NULL,
    Marca VARCHAR(100),
    PrecioVenta DECIMAL(10,2) NOT NULL,
    PrecioCosto DECIMAL(10,2) NOT NULL,
    StockActual INT NOT NULL,
    Activo BIT NOT NULL DEFAULT 1,

    CONSTRAINT FK_Productos_Categorias
    FOREIGN KEY (IdCategoria) REFERENCES Categorias(IdCategoria)
);
GO


/* =====================================================
  TABLA CLIENTES
   Guarda los datos principales de los clientes.
   Esta tabla se usará para cargar dimCliente.
   ===================================================== */

CREATE TABLE Clientes (
    IdCliente INT IDENTITY(1,1) PRIMARY KEY,
    NombreCliente VARCHAR(150) NOT NULL,
    TipoCliente VARCHAR(50),
    Ciudad VARCHAR(100),
    Provincia VARCHAR(100),
    Telefono VARCHAR(20)
);
GO


/* =====================================================
   TABLA CANALES DE VENTA
   Guarda los canales por donde se realizan las ventas.
   Ejemplo: local físico, WhatsApp, Instagram, marketplace.
   ===================================================== */

CREATE TABLE CanalesVenta (
    IdCanalVenta INT IDENTITY(1,1) PRIMARY KEY,
    NombreCanal VARCHAR(100) NOT NULL,
    Descripcion VARCHAR(255)
);
GO


/* =====================================================
   TABLA METODOS DE PAGO
   Guarda las formas de pago utilizadas por los clientes.
   Ejemplo: efectivo, transferencia, tarjeta.
   ===================================================== */

CREATE TABLE MetodosPago (
    IdMetodoPago INT IDENTITY(1,1) PRIMARY KEY,
    NombreMetodoPago VARCHAR(100) NOT NULL,
    Descripcion VARCHAR(255)
);
GO


/* =====================================================
   TABLA VENTAS
   Guarda la cabecera de cada venta.
   Aquí se registra la fecha, cliente, canal,
   método de pago y estado de la venta.
   ===================================================== */

CREATE TABLE Ventas (
    IdVenta INT IDENTITY(1,1) PRIMARY KEY,
    FechaVenta DATE NOT NULL,
    IdCliente INT NOT NULL,
    IdCanalVenta INT NOT NULL,
    IdMetodoPago INT NOT NULL,
    EstadoVenta VARCHAR(50) NOT NULL,

    CONSTRAINT FK_Ventas_Clientes
    FOREIGN KEY (IdCliente) REFERENCES Clientes(IdCliente),

    CONSTRAINT FK_Ventas_CanalesVenta
    FOREIGN KEY (IdCanalVenta) REFERENCES CanalesVenta(IdCanalVenta),

    CONSTRAINT FK_Ventas_MetodosPago
    FOREIGN KEY (IdMetodoPago) REFERENCES MetodosPago(IdMetodoPago)
);
GO


/* =====================================================
   TABLA DETALLE DE VENTAS
   Guarda los productos vendidos dentro de cada venta.
   Aquí se encuentran las medidas principales:
   Cantidad, PrecioUnitario, CostoUnitario,
   Descuento y Subtotal.
   ===================================================== */

CREATE TABLE DetalleVentas (
    IdDetalleVenta INT IDENTITY(1,1) PRIMARY KEY,
    IdVenta INT NOT NULL,
    IdProducto INT NOT NULL,
    Cantidad INT NOT NULL,
    PrecioUnitario DECIMAL(10,2) NOT NULL,
    CostoUnitario DECIMAL(10,2) NOT NULL,
    Descuento DECIMAL(10,2) NOT NULL DEFAULT 0,
    Subtotal DECIMAL(10,2) NOT NULL,

    CONSTRAINT FK_DetalleVentas_Ventas
    FOREIGN KEY (IdVenta) REFERENCES Ventas(IdVenta),

    CONSTRAINT FK_DetalleVentas_Productos
    FOREIGN KEY (IdProducto) REFERENCES Productos(IdProducto)
);
GO


/* =====================================================
   USO DE LA BASE OLTP
   Esta parte deja seleccionada la base OLTP.
   ===================================================== */

USE AngeloStore_OLTP;
GO



/* =====================================================
   CREACIÓN DEL DATA WAREHOUSE
   Base donde se guardará la información preparada
   para análisis, cubo OLAP y dashboards.
   ===================================================== */

IF DB_ID('DW_AngeloStore') IS NOT NULL
BEGIN
    ALTER DATABASE DW_AngeloStore SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DW_AngeloStore;
END
GO

CREATE DATABASE DW_AngeloStore;
GO

USE DW_AngeloStore;
GO


/* =====================================================
   DIMENSIÓN CLIENTE
   Origen: AngeloStore_OLTP.dbo.Clientes

   Esta dimensión permite analizar ventas por cliente,
   tipo de cliente, ciudad y provincia.
   ===================================================== */

CREATE TABLE dimCliente (
    pkCliente INT IDENTITY(1,1) PRIMARY KEY,
    idCliente INT NOT NULL,
    NombreCliente VARCHAR(150) NOT NULL,
    TipoCliente VARCHAR(50) NOT NULL,
    Ciudad VARCHAR(100),
    Provincia VARCHAR(100)
);
GO


/* =====================================================
   DIMENSIÓN PRODUCTO
   Origen: Productos + Categorias

   Se desnormaliza la categoría dentro de dimProducto
   para mantener el modelo estrella más directo.
   ===================================================== */

CREATE TABLE dimProducto (
    pkProducto INT IDENTITY(1,1) PRIMARY KEY,
    idProducto INT NOT NULL,
    NombreProducto VARCHAR(150) NOT NULL,
    NombreCategoria VARCHAR(100) NOT NULL,
    Marca VARCHAR(100)
);
GO


/* =====================================================
   DIMENSIÓN CANAL DE VENTA
   Origen: CanalesVenta

   Permite analizar ventas por local físico,
   WhatsApp, Instagram o marketplace.
   ===================================================== */

CREATE TABLE dimCanalVenta (
    pkCanalVenta INT IDENTITY(1,1) PRIMARY KEY,
    idCanalVenta INT NOT NULL,
    NombreCanal VARCHAR(100) NOT NULL
);
GO


/* =====================================================
   DIMENSIÓN MÉTODO DE PAGO
   Origen: MetodosPago + Ventas.EstadoVenta

   Incluye EstadoVenta para analizar ventas
   completadas, pendientes y anuladas.
   ===================================================== */

CREATE TABLE dimMetodoPago (
    pkMetodoPago INT IDENTITY(1,1) PRIMARY KEY,
    idMetodoPago INT NOT NULL,
    NombreMetodoPago VARCHAR(100) NOT NULL,
    EstadoVenta VARCHAR(30) NOT NULL
);
GO


/* =====================================================
   DIMENSIÓN TIEMPO
   Origen: Ventas.FechaVenta

   Permite analizar las ventas por fecha,
   año, semestre, trimestre, mes y día.
   ===================================================== */

CREATE TABLE dimTiempo (
    pkTiempo INT IDENTITY(1,1) PRIMARY KEY,
    FechaVenta DATE NOT NULL,
    Anio INT NOT NULL,
    Semestre INT NOT NULL,
    Trimestre INT NOT NULL,
    Mes INT NOT NULL,
    Dia INT NOT NULL
);
GO


/* =====================================================
   TABLA DE HECHOS VENTAS
   Tabla central del modelo estrella.

   Contiene las claves de las dimensiones y las medidas:
   Subtotal, Cantidad, CostoTotal y MargenGanancia.
   ===================================================== */

CREATE TABLE Ventas (
    pkCliente INT NOT NULL,
    pkProducto INT NOT NULL,
    pkCanalVenta INT NOT NULL,
    pkMetodoPago INT NOT NULL,
    pkTiempo INT NOT NULL,

    Subtotal DECIMAL(10,2) NOT NULL,
    Cantidad INT NOT NULL,
    CostoTotal DECIMAL(10,2) NOT NULL,
    MargenGanancia DECIMAL(10,2) NOT NULL,

    CONSTRAINT FK_Ventas_dimCliente
        FOREIGN KEY (pkCliente) REFERENCES dimCliente(pkCliente),

    CONSTRAINT FK_Ventas_dimProducto
        FOREIGN KEY (pkProducto) REFERENCES dimProducto(pkProducto),

    CONSTRAINT FK_Ventas_dimCanalVenta
        FOREIGN KEY (pkCanalVenta) REFERENCES dimCanalVenta(pkCanalVenta),

    CONSTRAINT FK_Ventas_dimMetodoPago
        FOREIGN KEY (pkMetodoPago) REFERENCES dimMetodoPago(pkMetodoPago),

    CONSTRAINT FK_Ventas_dimTiempo
        FOREIGN KEY (pkTiempo) REFERENCES dimTiempo(pkTiempo)
);
GO



/* =====================================================
   LIMPIEZA DEL DATA WAREHOUSE PARA SSIS
   Esta parte va dentro de Execute SQL Task.

   Sirve para limpiar el DW antes de ejecutar una carga.
   No se debe usar GO dentro de SSIS.
   ===================================================== */

USE DW_AngeloStore;

DELETE FROM Ventas;

DELETE FROM dimCliente;
DBCC CHECKIDENT ('dimCliente', RESEED, 0);

DELETE FROM dimProducto;
DBCC CHECKIDENT ('dimProducto', RESEED, 0);

DELETE FROM dimCanalVenta;
DBCC CHECKIDENT ('dimCanalVenta', RESEED, 0);

DELETE FROM dimMetodoPago;
DBCC CHECKIDENT ('dimMetodoPago', RESEED, 0);

DELETE FROM dimTiempo;
DBCC CHECKIDENT ('dimTiempo', RESEED, 0);



/* =====================================================
   CONSULTA PARA CARGAR dimCliente
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.dimCliente

   pkCliente no se carga porque se genera solo.
   ===================================================== */

SELECT
    C.IdCliente AS idCliente,
    C.NombreCliente AS NombreCliente,
    C.TipoCliente AS TipoCliente,
    C.Ciudad AS Ciudad,
    C.Provincia AS Provincia
FROM AngeloStore_OLTP.dbo.Clientes C;



/* =====================================================
   CONSULTA PARA CARGAR dimProducto
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.dimProducto

   Se une Productos con Categorias para obtener
   NombreCategoria.
   ===================================================== */

SELECT
    P.IdProducto AS idProducto,
    P.NombreProducto AS NombreProducto,
    C.NombreCategoria AS NombreCategoria,
    P.Marca AS Marca
FROM AngeloStore_OLTP.dbo.Productos P
INNER JOIN AngeloStore_OLTP.dbo.Categorias C
    ON P.IdCategoria = C.IdCategoria;



/* =====================================================
   CONSULTA PARA CARGAR dimCanalVenta
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.dimCanalVenta
   ===================================================== */

SELECT
    CV.IdCanalVenta AS idCanalVenta,
    CV.NombreCanal AS NombreCanal
FROM AngeloStore_OLTP.dbo.CanalesVenta CV;



/* =====================================================
   CONSULTA PARA CARGAR dimMetodoPago
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.dimMetodoPago

   Se usa DISTINCT para evitar registros repetidos.
   Se une Ventas con MetodosPago porque usamos EstadoVenta.
   ===================================================== */

SELECT DISTINCT
    MP.IdMetodoPago AS idMetodoPago,
    MP.NombreMetodoPago AS NombreMetodoPago,
    V.EstadoVenta AS EstadoVenta
FROM AngeloStore_OLTP.dbo.Ventas V
INNER JOIN AngeloStore_OLTP.dbo.MetodosPago MP
    ON V.IdMetodoPago = MP.IdMetodoPago;



/* =====================================================
   CONSULTA PARA CARGAR dimTiempo
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.dimTiempo

   Es diferente a las demás porque genera campos nuevos
   desde FechaVenta: Anio, Semestre, Trimestre, Mes y Dia.
   ===================================================== */

SELECT DISTINCT
    V.FechaVenta AS FechaVenta,
    DATEPART(YEAR, V.FechaVenta) AS Anio,
    CASE 
        WHEN DATEPART(MONTH, V.FechaVenta) <= 6 THEN 1
        ELSE 2
    END AS Semestre,
    DATEPART(QUARTER, V.FechaVenta) AS Trimestre,
    DATEPART(MONTH, V.FechaVenta) AS Mes,
    DATEPART(DAY, V.FechaVenta) AS Dia
FROM AngeloStore_OLTP.dbo.Ventas V;



/* =====================================================
   CONSULTA PARA CARGAR TABLA DE HECHOS
   Esta consulta va en el OLE DB Source de SSIS.
   Destino: DW_AngeloStore.dbo.Ventas

   Se ejecuta después de cargar todas las dimensiones.
   Aquí se obtienen las claves pk de cada dimensión
   y se calculan CostoTotal y MargenGanancia.
   ===================================================== */

SELECT
    DC.pkCliente,
    DP.pkProducto,
    DCV.pkCanalVenta,
    DMP.pkMetodoPago,
    DT.pkTiempo,

    DV.Subtotal,
    DV.Cantidad,
    (DV.CostoUnitario * DV.Cantidad) AS CostoTotal,
    (DV.Subtotal - (DV.CostoUnitario * DV.Cantidad)) AS MargenGanancia
FROM AngeloStore_OLTP.dbo.Ventas V
INNER JOIN AngeloStore_OLTP.dbo.DetalleVentas DV
    ON V.IdVenta = DV.IdVenta
INNER JOIN DW_AngeloStore.dbo.dimCliente DC
    ON V.IdCliente = DC.idCliente
INNER JOIN DW_AngeloStore.dbo.dimProducto DP
    ON DV.IdProducto = DP.idProducto
INNER JOIN DW_AngeloStore.dbo.dimCanalVenta DCV
    ON V.IdCanalVenta = DCV.idCanalVenta
INNER JOIN DW_AngeloStore.dbo.dimMetodoPago DMP
    ON V.IdMetodoPago = DMP.idMetodoPago
   AND V.EstadoVenta = DMP.EstadoVenta
INNER JOIN DW_AngeloStore.dbo.dimTiempo DT
    ON V.FechaVenta = DT.FechaVenta;



/* =====================================================
   VERIFICACIÓN DE CANTIDAD DE REGISTROS
   Se ejecuta en SQL Server después de correr SSIS.

   Sirve para comprobar que las dimensiones y la tabla
   de hechos recibieron datos.
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT COUNT(*) AS TotalClientes
FROM dimCliente;

SELECT COUNT(*) AS TotalProductos
FROM dimProducto;

SELECT COUNT(*) AS TotalCanalesVenta
FROM dimCanalVenta;

SELECT COUNT(*) AS TotalMetodosPago
FROM dimMetodoPago;

SELECT COUNT(*) AS TotalTiempo
FROM dimTiempo;

SELECT COUNT(*) AS TotalVentas
FROM Ventas;



/* =====================================================
   REVISIÓN DE REGISTROS CARGADOS
   Muestra algunos registros de cada tabla del DW.
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT TOP 10 *
FROM dimCliente;

SELECT TOP 10 *
FROM dimProducto;

SELECT TOP 10 *
FROM dimCanalVenta;

SELECT TOP 10 *
FROM dimMetodoPago;

SELECT TOP 10 *
FROM dimTiempo;

SELECT TOP 10 *
FROM Ventas;



/* =====================================================
   VERIFICACIÓN DE RELACIONES
   Une la tabla de hechos con todas las dimensiones.

   Esto confirma que el modelo estrella quedó cargado
   correctamente.
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT TOP 10
    DC.NombreCliente,
    DP.NombreProducto,
    DP.NombreCategoria,
    DCV.NombreCanal,
    DMP.NombreMetodoPago,
    DMP.EstadoVenta,
    DT.FechaVenta,
    DT.Anio,
    DT.Mes,
    V.Subtotal,
    V.Cantidad,
    V.CostoTotal,
    V.MargenGanancia
FROM Ventas V
INNER JOIN dimCliente DC
    ON V.pkCliente = DC.pkCliente
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
INNER JOIN dimCanalVenta DCV
    ON V.pkCanalVenta = DCV.pkCanalVenta
INNER JOIN dimMetodoPago DMP
    ON V.pkMetodoPago = DMP.pkMetodoPago
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo;



/* =====================================================
   VERIFICACIÓN DE INDICADORES PRINCIPALES
   Calcula los indicadores definidos en HEFESTO:
   MONTO_TOTAL_VENTAS
   CANTIDAD_VENDIDA
   NUMERO_VENTAS
   MARGEN_GANANCIA
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT
    SUM(Subtotal) AS MONTO_TOTAL_VENTAS,
    SUM(Cantidad) AS CANTIDAD_VENDIDA,
    COUNT(*) AS NUMERO_VENTAS,
    SUM(MargenGanancia) AS MARGEN_GANANCIA
FROM Ventas;



/* =====================================================
   CONSULTA DE VENTAS POR PRODUCTO
   Sirve para validar análisis por producto y categoría.
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT
    DP.NombreProducto,
    DP.NombreCategoria,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS,
    SUM(V.Cantidad) AS CANTIDAD_VENDIDA,
    SUM(V.MargenGanancia) AS MARGEN_GANANCIA
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
GROUP BY
    DP.NombreProducto,
    DP.NombreCategoria
ORDER BY
    MONTO_TOTAL_VENTAS DESC;



/* =====================================================
   CONSULTA DE VENTAS POR TIEMPO
   Sirve para validar análisis por año y mes.
   ===================================================== */

USE DW_AngeloStore;
GO

SELECT
    DT.Anio,
    DT.Mes,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS,
    SUM(V.Cantidad) AS CANTIDAD_VENDIDA,
    SUM(V.MargenGanancia) AS MARGEN_GANANCIA
FROM Ventas V
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
GROUP BY
    DT.Anio,
    DT.Mes
ORDER BY
    DT.Anio,
    DT.Mes;


/* =====================================================
   CONSULTAS ADICIONALES DEL DATA WAREHOUSE
   Estas consultas sirven para presentar y validar los
   indicadores usados en el cubo OLAP y Power BI.
   ===================================================== */

USE DW_AngeloStore;
GO

-- Ventas por producto y mes
-- Sirve para responder: ¿Cuál es el monto total de ventas por producto en cada mes?
SELECT
    DP.NombreProducto,
    DT.Mes,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
GROUP BY
    DP.NombreProducto,
    DT.Mes
ORDER BY
    DP.NombreProducto,
    DT.Mes;
GO

-- Cantidad vendida por producto
-- Sirve para identificar los productos con mayor rotación.
SELECT
    DP.NombreProducto,
    SUM(V.Cantidad) AS CANTIDAD_VENDIDA
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
GROUP BY
    DP.NombreProducto
ORDER BY
    CANTIDAD_VENDIDA DESC;
GO

-- Ventas por categoría en el primer semestre
-- Sirve para comparar el monto de ventas por categoría.
SELECT
    DP.NombreCategoria,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
WHERE DT.Semestre = 1
GROUP BY
    DP.NombreCategoria
ORDER BY
    MONTO_TOTAL_VENTAS DESC;
GO

-- Cantidad vendida por categoría en el primer trimestre
-- Sirve para revisar qué categorías tuvieron más movimiento al inicio del año.
SELECT
    DP.NombreCategoria,
    SUM(V.Cantidad) AS CANTIDAD_VENDIDA
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
WHERE DT.Trimestre = 1
GROUP BY
    DP.NombreCategoria
ORDER BY
    CANTIDAD_VENDIDA DESC;
GO

-- Ventas por canal y mes
-- Sirve para analizar el ingreso generado por cada canal de venta.
SELECT
    DCV.NombreCanal,
    DT.Mes,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS
FROM Ventas V
INNER JOIN dimCanalVenta DCV
    ON V.pkCanalVenta = DCV.pkCanalVenta
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
GROUP BY
    DCV.NombreCanal,
    DT.Mes
ORDER BY
    DCV.NombreCanal,
    DT.Mes;
GO

-- Número de ventas por canal en julio
-- Sirve para identificar qué canal tuvo más ventas en el mes 7.
SELECT
    DCV.NombreCanal,
    COUNT(*) AS NUMERO_VENTAS
FROM Ventas V
INNER JOIN dimCanalVenta DCV
    ON V.pkCanalVenta = DCV.pkCanalVenta
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
WHERE DT.Mes = 7
GROUP BY
    DCV.NombreCanal
ORDER BY
    NUMERO_VENTAS DESC;
GO

-- Ventas por método de pago y trimestre
-- Sirve para revisar el monto vendido según la forma de pago.
SELECT
    DMP.NombreMetodoPago,
    DT.Trimestre,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS
FROM Ventas V
INNER JOIN dimMetodoPago DMP
    ON V.pkMetodoPago = DMP.pkMetodoPago
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
GROUP BY
    DMP.NombreMetodoPago,
    DT.Trimestre
ORDER BY
    DMP.NombreMetodoPago,
    DT.Trimestre;
GO

-- Ventas por estado de venta en julio
-- Sirve para comparar ventas completadas, pendientes y anuladas.
SELECT
    DMP.EstadoVenta,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS,
    COUNT(*) AS NUMERO_VENTAS
FROM Ventas V
INNER JOIN dimMetodoPago DMP
    ON V.pkMetodoPago = DMP.pkMetodoPago
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
WHERE DT.Mes = 7
GROUP BY
    DMP.EstadoVenta
ORDER BY
    MONTO_TOTAL_VENTAS DESC;
GO

-- Productos con mayor ingreso en el segundo trimestre
-- Sirve para identificar los productos principales del periodo.
SELECT
    DP.NombreProducto,
    SUM(V.Subtotal) AS MONTO_TOTAL_VENTAS
FROM Ventas V
INNER JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
INNER JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo
WHERE DT.Trimestre = 2
GROUP BY
    DP.NombreProducto
ORDER BY
    MONTO_TOTAL_VENTAS DESC;
GO

-- Validación final del modelo estrella
-- Si las columnas VentasSin... salen en cero, las relaciones están correctas.
SELECT
    COUNT(*) AS TotalVentas,
    SUM(CASE WHEN DC.pkCliente IS NULL THEN 1 ELSE 0 END) AS VentasSinCliente,
    SUM(CASE WHEN DP.pkProducto IS NULL THEN 1 ELSE 0 END) AS VentasSinProducto,
    SUM(CASE WHEN DCV.pkCanalVenta IS NULL THEN 1 ELSE 0 END) AS VentasSinCanal,
    SUM(CASE WHEN DMP.pkMetodoPago IS NULL THEN 1 ELSE 0 END) AS VentasSinMetodoPago,
    SUM(CASE WHEN DT.pkTiempo IS NULL THEN 1 ELSE 0 END) AS VentasSinTiempo
FROM Ventas V
LEFT JOIN dimCliente DC
    ON V.pkCliente = DC.pkCliente
LEFT JOIN dimProducto DP
    ON V.pkProducto = DP.pkProducto
LEFT JOIN dimCanalVenta DCV
    ON V.pkCanalVenta = DCV.pkCanalVenta
LEFT JOIN dimMetodoPago DMP
    ON V.pkMetodoPago = DMP.pkMetodoPago
LEFT JOIN dimTiempo DT
    ON V.pkTiempo = DT.pkTiempo;
GO
