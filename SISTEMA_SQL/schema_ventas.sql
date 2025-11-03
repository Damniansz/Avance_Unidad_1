CREATE TABLE Clientes (
    id_cliente SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    telefono VARCHAR(20),
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT chk_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);


CREATE TABLE Sucursales (
    id_sucursal SERIAL PRIMARY KEY,
    nombre_sucursal VARCHAR(100) NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    direccion VARCHAR(200),
    telefono VARCHAR(20),
    fecha_apertura DATE DEFAULT CURRENT_DATE,
    gerente VARCHAR(100)
);



CREATE TABLE Ventas (
    id_venta SERIAL PRIMARY KEY,
    id_cliente INTEGER NOT NULL,
    id_sucursal INTEGER NOT NULL,
    fecha_venta TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_venta DECIMAL(10,2),
    metodo_pago VARCHAR(20) DEFAULT 'Efectivo',
    estado VARCHAR(20) DEFAULT 'Completada',
    
    CONSTRAINT fk_cliente FOREIGN KEY (id_cliente) 
        REFERENCES Clientes(id_cliente) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,
    CONSTRAINT fk_sucursal FOREIGN KEY (id_sucursal) 
        REFERENCES Sucursales(id_sucursal) 
        ON DELETE RESTRICT 
        ON UPDATE CASCADE,

    CONSTRAINT chk_total_positivo CHECK (total_venta >= 0),
    CONSTRAINT chk_metodo_pago CHECK (metodo_pago IN ('Efectivo', 'Tarjeta', 'Transferencia'))
);


CREATE TABLE Detalle_Ventas (
    id_detalle SERIAL PRIMARY KEY,
    id_venta INTEGER NOT NULL,
    sku_producto VARCHAR(50) NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_venta_momento DECIMAL(10,2) NOT NULL CHECK (precio_venta_momento >= 0),
    subtotal DECIMAL(10,2) GENERATED ALWAYS AS (cantidad * precio_venta_momento) STORED,
    
    CONSTRAINT fk_venta FOREIGN KEY (id_venta) 
        REFERENCES Ventas(id_venta) 
        ON DELETE CASCADE 
        ON UPDATE CASCADE
);