create database Banca;
use Banca;
/*drop database Banca;*/
create table Usuarios (
    Usuario_ID int auto_increment primary key,
    Nombre varchar(50) not null,
    Apellido varchar(50) not null,
    Email varchar(100) unique not null,
    Telefono varchar(15) unique,
    Direccion varchar(255),
    Fecha_Registro date not null,
    Estado_Usuario enum('Activo', 'Inactivo') default 'Activo'
);
CREATE INDEX idx_estado_usuario ON Usuarios (Estado_Usuario);/*Índice en `Estado_Usuario` para búsquedas frecuentes*/
CREATE INDEX idx_fecha_registro ON Usuarios (Fecha_Registro);/*Índice en `Fecha_Registro` para consultas relacionadas con fechas*/
EXPLAIN SELECT Nombre, Apellido, Email, Telefono
FROM Usuarios WHERE Estado_Usuario = 'Activo' AND Fecha_Registro >= CURDATE() - INTERVAL 30 DAY; 
/*Obtener todos los usuarios activos registrados en los últimos 30 días.*/
SELECT MONTH(Fecha_Registro) AS Mes, COUNT(*) AS Total_Usuarios FROM Usuarios WHERE YEAR(Fecha_Registro) = YEAR(CURDATE())
GROUP BY MONTH(Fecha_Registro) ORDER BY Mes; /*Obtener la cantidad de usuarios registrados por cada mes del año actual.*/
SELECT Usuario_ID, Nombre, Apellido, Fecha_Registro FROM Usuarios WHERE Estado_Usuario = 'Inactivo' ORDER BY Fecha_Registro ASC LIMIT 1; 
/*Obtener el usuario inactivo registrado hace más tiempo.*/

create table Cuentas (
    Cuenta_ID int auto_increment primary key,
    Usuario_ID int not null,
    Numero_Cuenta varchar(20) unique not null,
    Tipo_Cuenta enum('Ahorros', 'Corriente') not null,
    Moneda varchar(3) not null, -- Ejemplo: USD, EUR, etc...
    Saldo decimal(15, 2) not null default 0.00,
    Estado_Cuenta enum('Activa', 'Cerrada', 'Bloqueada') default 'Activa',
    Fecha_Apertura date not null,
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade
);

CREATE INDEX idx_estado_cuenta ON Cuentas (Estado_Cuenta); /*Índice en `Estado_Cuenta` para consultas frecuentes relacionadas con el estado*/
CREATE INDEX idx_moneda ON Cuentas (Moneda); /*Índice en `Moneda` para búsquedas frecuentes de cuentas por moneda*/
CREATE INDEX idx_fecha_apertura ON Cuentas (Fecha_Apertura); /*Índice en `Fecha_Apertura` para consultas por rango de fechas*/
EXPLAIN SELECT u.Nombre, u.Apellido, c.Numero_Cuenta, c.Saldo FROM Usuarios u JOIN Cuentas c ON u.Usuario_ID = c.Usuario_ID
WHERE c.Estado_Cuenta = 'Activa'; /*Obtener los nombres de los usuarios y los saldos de sus cuentas activas.*/
EXPLAIN SELECT Tipo_Cuenta, SUM(Saldo) AS Saldo_Total FROM Cuentas GROUP BY Tipo_Cuenta; /*Obtener el saldo total por tipo de cuenta.*/
EXPLAIN SELECT Numero_Cuenta, Tipo_Cuenta, Saldo, Fecha_Apertura FROM Cuentas WHERE Fecha_Apertura >= CURDATE() - INTERVAL 6 MONTH; 
/*Obtener cuentas abiertas en los últimos 6 meses.*/
SELECT Moneda, SUM(Saldo) AS Total_Saldo FROM Cuentas GROUP BY Moneda; /*Obtener el total de saldo agrupado por cada moneda.*/
SELECT YEAR(Fecha_Apertura) AS Anio, COUNT(*) AS Total_Cuentas FROM Cuentas GROUP BY YEAR(Fecha_Apertura) ORDER BY Anio DESC; 
/*Obtener el número de cuentas abiertas por cada año.*/

create table Transacciones (
    Transaccion_ID int auto_increment primary key,
    Cuenta_ID int not null,
    Usuario_ID int not null,
    Tipo_Transaccion enum('Deposito', 'Retiro', 'Transferencia') not null,
    Monto decimal(15, 2) not null,
    Fecha_Transaccion datetime not null,
    Descripcion varchar(255),
    foreign key (Cuenta_ID) references Cuentas(Cuenta_ID)
    on delete cascade
    on update cascade,
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade
);
CREATE INDEX idx_fecha_transaccion ON Transacciones (Fecha_Transaccion); /*Índice en Fecha_Transaccion para optimizar consultas por rango de fechas*/
CREATE INDEX idx_cuenta_tipo ON Transacciones (Cuenta_ID, Tipo_Transaccion);
/*Índice compuesto en (Cuenta_ID, Tipo_Transaccion) para consultas frecuentes que involucran ambas columnas*/
EXPLAIN SELECT t.Transaccion_ID, t.Tipo_Transaccion, t.Monto, t.Fecha_Transaccion, u.Nombre, u.Apellido FROM Transacciones t 
JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID WHERE t.Monto > 1000 ORDER BY t.Fecha_Transaccion DESC;
/*Obtener detalles de las transacciones junto con los nombres de los usuarios*/
EXPLAIN SELECT Transaccion_ID, Tipo_Transaccion, Monto, Fecha_Transaccion FROM Transacciones WHERE Fecha_Transaccion >= NOW() - INTERVAL 30 DAY;
/*Obtener transacciones realizadas en los últimos 30 días.*/
SELECT Usuario_ID, COUNT(*) AS Total_Transacciones FROM Transacciones GROUP BY Usuario_ID; 
/*Obtener el número total de transacciones realizadas por cada usuario.*/
SELECT Cuenta_ID, MAX(Fecha_Transaccion) AS Ultima_Transaccion FROM Transacciones GROUP BY Cuenta_ID; 
/*Obtener la transacción más reciente para cada cuenta.*/

create table Pagos (
    Pago_ID int auto_increment primary key,
    Usuario_ID int,
    Cuenta_ID int,
    Monto decimal(15, 2) not null,
    Fecha_Pago datetime not null,
    Descripcion varchar(255),
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete set null
    on update cascade,
    foreign key (Cuenta_ID) references Cuentas(Cuenta_ID)
    on delete cascade
    on update cascade
);

CREATE INDEX idx_cuenta_id ON Pagos (Cuenta_ID);/* Índice en Cuenta_ID para acelerar las búsquedas relacionadas con cuentas*/
CREATE INDEX idx_fecha_pago ON Pagos (Fecha_Pago);/*Índice en Fecha_Pago para optimizar consultas por rango de fechas*/
CREATE INDEX idx_usuario_cuenta ON Pagos (Usuario_ID, Cuenta_ID);/*Índice compuesto en (Usuario_ID, Cuenta_ID) para consultas que filtran por ambos*/
EXPLAIN SELECT p.Pago_ID, p.Monto, p.Fecha_Pago, p.Descripcion, u.Nombre, u.Apellido FROM Pagos p JOIN Usuarios u ON p.Usuario_ID = u.Usuario_ID
WHERE p.Monto > 1000 ORDER BY p.Fecha_Pago DESC; /*Obtener información detallada de pagos junto con el nombre del usuario.*/
EXPLAIN SELECT Cuenta_ID, SUM(Monto) AS Total_Pagos FROM Pagos GROUP BY Cuenta_ID; /*Obtener el monto total de pagos realizados por cada cuenta.*/
SELECT Usuario_ID, COUNT(*) AS Total_Pagos FROM Pagos GROUP BY Usuario_ID; /*Obtener el total de pagos realizados por cada usuario.*/
SELECT p.Pago_ID, p.Monto, p.Fecha_Pago, p.Descripcion FROM Pagos p WHERE p.Cuenta_ID = 101 ORDER BY p.Fecha_Pago DESC
LIMIT 1; /*Obtener los detalles del pago más reciente realizado en una cuenta.*/

create table Beneficiarios (
    Beneficiario_ID int auto_increment primary key,
    Usuario_ID int not null,
    Nombre varchar(50) not null,
    Relacion enum('Amigo', 'Familiar', 'Empresa', 'Otro') not null,
    Numero_Cuenta varchar(20) not null,
    Moneda varchar(3) not null,
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade
);

CREATE INDEX idx_numero_cuenta ON Beneficiarios (Numero_Cuenta);/*Índice en Numero_Cuenta para optimizar búsquedas por número de cuenta*/
CREATE INDEX idx_usuario_relacion ON Beneficiarios (Usuario_ID, Relacion);
/*Índice compuesto en (Usuario_ID, Relacion) para consultas que filtran por usuario y tipo de relación*/
CREATE INDEX idx_moneda ON Beneficiarios (Moneda);/*Índice en Moneda para consultas que filtran por tipo de moneda*/
EXPLAIN SELECT b.Beneficiario_ID, b.Nombre, b.Relacion, b.Numero_Cuenta, b.Moneda, u.Nombre AS Usuario_Nombre, u.Apellido AS Usuario_Apellido
FROM Beneficiarios b JOIN Usuarios u ON b.Usuario_ID = u.Usuario_ID WHERE b.Relacion = 'Familiar';
/*Obtener los detalles del usuario junto con sus beneficiarios.*/
SELECT Usuario_ID, COUNT(*) AS Total_Beneficiarios FROM Beneficiarios GROUP BY Usuario_ID; /*Obtener el número total de beneficiarios que tiene cada usuario*/
SELECT Numero_Cuenta, COUNT(*) AS Total FROM Beneficiarios GROUP BY Numero_Cuenta HAVING Total > 1;
/*Identificar beneficiarios que comparten el mismo número de cuenta*/
SELECT Usuario_ID, Moneda, COUNT(*) AS Total_Beneficiarios FROM Beneficiarios WHERE Moneda = 'USD' GROUP BY Usuario_ID, Moneda
ORDER BY Total_Beneficiarios DESC LIMIT 10; /*Obtener los usuarios con la mayor cantidad de beneficiarios en una moneda específica.*/

create table Prestamos (
    Prestamo_ID int auto_increment primary key,
    Usuario_ID int not null,
    Cuenta_ID int,
    Monto_Prestamo decimal(15, 2) not null,
    Tasa_Interes decimal(5, 2) not null, -- Ejemplo: 5.25%
    Fecha_Emision date not null,
    Fecha_Vencimiento date not null,
    Estado_Prestamo enum('Activo', 'Pagado', 'Mora') default 'Activo',
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade,
    foreign key (Cuenta_ID) references Cuentas(Cuenta_ID)
    on delete set null
    on update cascade
);

CREATE INDEX idx_usuario_estado ON Prestamos (Usuario_ID, Estado_Prestamo);
/*Índice compuesto en (Usuario_ID, Estado_Prestamo) para consultas que filtran por usuario y estado*/
CREATE INDEX idx_fecha_emision ON Prestamos (Fecha_Emision);
/*Índice en Fecha_Emision para optimizar búsquedas por rango de fechas*/
CREATE INDEX idx_estado_prestamo ON Prestamos (Estado_Prestamo);
/*Índice en Estado_Prestamo para consultas frecuentes sobre el estado del préstamo*/
EXPLAIN SELECT p.Prestamo_ID, p.Monto_Prestamo, p.Tasa_Interes, p.Fecha_Emision, p.Estado_Prestamo, u.Nombre, u.Apellido, c.Numero_Cuenta
FROM Prestamos p JOIN Usuarios u ON p.Usuario_ID = u.Usuario_ID LEFT JOIN Cuentas c ON p.Cuenta_ID = c.Cuenta_ID 
WHERE p.Fecha_Emision BETWEEN '2024-01-01' AND '2024-12-31'; /*Obtener los detalles del usuario y la cuenta relacionados con un préstamo.*/
SELECT Usuario_ID, AVG(Monto_Prestamo) AS Promedio_Prestamo, MAX(Monto_Prestamo) AS Maximo_Prestamo FROM Prestamos GROUP BY Usuario_ID
ORDER BY Promedio_Prestamo DESC; /*Obtener el promedio y el monto máximo de préstamos para cada usuario*/
SELECT Prestamo_ID, Usuario_ID, Monto_Prestamo, Fecha_Vencimiento, Estado_Prestamo FROM Prestamos 
WHERE Estado_Prestamo != 'Pagado' AND Fecha_Vencimiento < CURDATE(); /*Listar todos los préstamos cuyo vencimiento ya ha pasado y no están pagados*/
SELECT YEAR(Fecha_Emision) AS Anio, COUNT(*) AS Total_Prestamos FROM Prestamos GROUP BY YEAR(Fecha_Emision) ORDER BY Anio DESC;
/*Obtener el número total de préstamos emitidos por año*/

create table Tarjetas (
    Tarjeta_ID int auto_increment primary key,
    Usuario_ID int not null,
    Cuenta_ID int not null,
    Numero_Tarjeta varchar(16) unique not null,
    Tipo_Tarjeta enum('Credito', 'Debito') not null,
    Limite_Credito decimal(15, 2), -- Solo para tarjetas de crédito
    Fecha_Emision date not null,
    Fecha_Vencimiento date not null,
    Estado_Tarjeta enum('Activa', 'Inactiva', 'Bloqueada') default 'Activa',
    foreign key(Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade,
    foreign key (Cuenta_ID) references Cuentas(Cuenta_ID)
    on delete cascade
    on update cascade
);

CREATE INDEX idx_estado_tarjeta ON Tarjetas (Estado_Tarjeta);/*Índice en Estado_Tarjeta para consultas frecuentes sobre estado de la tarjeta*/
CREATE INDEX idx_fecha_emision ON Tarjetas (Fecha_Emision);-/*Índice en Fecha_Emision para búsquedas por rango de fechas*/
CREATE INDEX idx_usuario_tipo ON Tarjetas (Usuario_ID, Tipo_Tarjeta);
/*Índice compuesto en (Usuario_ID, Tipo_Tarjeta) para consultas que filtran por usuario y tipo de tarjeta*/
EXPLAIN SELECT t.Tarjeta_ID, t.Numero_Tarjeta, t.Tipo_Tarjeta, t.Limite_Credito, u.Nombre, u.Apellido, c.Numero_Cuenta FROM Tarjetas t
JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID JOIN Cuentas c ON t.Cuenta_ID = c.Cuenta_ID WHERE t.Fecha_Emision BETWEEN '2023-01-01' AND '2023-12-31';
/*btener detalles del usuario y la cuenta relacionados con cada tarjeta.*/
EXPLAIN SELECT Tarjeta_ID, Numero_Tarjeta, Fecha_Emision FROM Tarjetas WHERE Estado_Tarjeta = 'Bloqueada' AND Fecha_Emision >= '2023-01-01';
/*Obtener tarjetas bloqueadas emitidas en un rango de fechas específico*/
SELECT Usuario_ID, AVG(Limite_Credito) AS Promedio_Limite, MAX(Limite_Credito) AS Maximo_Limite FROM Tarjetas
WHERE Tipo_Tarjeta = 'Credito' AND Estado_Tarjeta = 'Activa' GROUP BY Usuario_ID ORDER BY Promedio_Limite DESC;
/*Obtener el límite de crédito promedio y máximo para cada usuario con tarjetas de crédito activas.*/
SELECT t.Usuario_ID, u.Nombre, u.Apellido, COUNT(*) AS Total_Tarjetas FROM Tarjetas t JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID
GROUP BY t.Usuario_ID ORDER BY Total_Tarjetas DESC; /*Obtener el número total de tarjetas por usuario.*/

INSERT INTO Usuarios (Nombre, Apellido, Email, Telefono, Direccion, Fecha_Registro, Estado_Usuario)
VALUES
('Carlos', 'González', 'carlos.gonzalez@gmail.com', '8091234567', 'Calle Luna #123', '2024-01-15', 'Activo'),
('Ana', 'Martínez', 'ana.martinez@gmail.com', '8099876543', 'Calle Sol #456', '2024-01-20', 'Activo'),
('Luis', 'Hernández', 'luis.hernandez@gmail.com', '8096543210', 'Calle Estrella #789', '2024-02-01', 'Inactivo'),
('María', 'Santos', 'maria.santos@gmail.com', '8094321098', 'Calle Viento #321', '2024-02-10', 'Activo'),
('Pedro', 'Lopez', 'pedro.lopez@gmail.com', '8093210987', 'Calle Fuego #654', '2024-02-15', 'Activo');

INSERT INTO Cuentas (Usuario_ID, Numero_Cuenta, Tipo_Cuenta, Moneda, Saldo, Estado_Cuenta, Fecha_Apertura)
VALUES
(1, '1010101010', 'Ahorros', 'USD', 5000.00, 'Activa', '2024-01-16'),
(2, '2020202020', 'Corriente', 'USD', 200.00, 'Activa', '2024-01-21'),
(3, '3030303030', 'Ahorros', 'EUR', 1000.00, 'Cerrada', '2024-02-02'),
(4, '4040404040', 'Corriente', 'USD', 1500.00, 'Bloqueada', '2024-02-11'),
(5, '5050505050', 'Ahorros', 'USD', 3000.00, 'Activa', '2024-02-16');

INSERT INTO Transacciones (Cuenta_ID, Usuario_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
VALUES
(1, 1, 'Deposito', 2000.00, '2024-01-17', 'Depósito inicial'),
(2, 2, 'Retiro', 50.00, '2024-01-22', 'Compra en tienda'),
(1, 1, 'Transferencia', 500.00, '2024-01-18', 'Pago de servicios'),
(3, 3, 'Deposito', 1000.00, '2024-02-03', 'Depósito inicial cuenta en EUR'),
(5, 5, 'Transferencia', 300.00, '2024-02-17', 'Pago de colegiatura');

SET FOREIGN_KEY_CHECKS=0;
INSERT INTO Pagos (Usuario_ID, Cuenta_ID, Monto, Fecha_Pago, Descripcion)
VALUES
(1, 101, 150.00, '2024-11-01 10:15:00', 'Pago de servicios de internet'),
(2, 102, 350.75, '2024-11-03 14:45:00', 'Pago de tarjeta de crédito'),
(3, 103, 500.00, '2024-10-28 17:30:00', 'Pago de préstamo personal'),
(4, 104, 100.00, '2024-11-02 11:00:00', 'Pago de compra en línea'),
(5, 105, 200.00, '2024-11-05 09:20:00', 'Pago de factura de electricidad');
SET GLOBAL FOREIGN_KEY_CHECKS=0;

INSERT INTO Beneficiarios (Usuario_ID, Nombre, Relacion, Numero_Cuenta, Moneda)
VALUES
(1, 'María López', 'Familiar', '1234567890', 'USD'),
(2, 'Carlos Martínez', 'Amigo', '0987654321', 'EUR'),
(3, 'Empresa ABC', 'Empresa', '1112223334', 'MXN'),
(1, 'Pedro González', 'Amigo', '5556667778', 'USD'),
(4, 'Laura Hernández', 'Familiar', '8889990001', 'USD');

INSERT INTO Prestamos (Usuario_ID, Cuenta_ID, Monto_Prestamo, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento, Estado_Prestamo)
VALUES
(1, 101, 15000.00, 4.50, '2024-01-01', '2025-01-01', 'Activo'),
(2, 102, 5000.00, 5.75, '2023-06-15', '2024-06-15', 'Pagado'),
(3, 103, 20000.00, 6.25, '2024-03-10', '2026-03-10', 'Activo'),
(4, NULL, 10000.00, 4.00, '2022-10-20', '2023-10-20', 'Pagado'),
(5, 104, 3000.00, 7.50, '2023-01-05', '2024-01-05', 'Mora');


INSERT INTO Tarjetas (Usuario_ID, Cuenta_ID, Numero_Tarjeta, Tipo_Tarjeta, Limite_Credito, Fecha_Emision, Fecha_Vencimiento, Estado_Tarjeta)
VALUES
(1, 101, '1234567812345678', 'Credito', 10000.00, '2022-01-15', '2026-01-15', 'Activa'),
(2, 102, '9876543298765432', 'Debito', NULL, '2023-05-20', '2028-05-20', 'Activa'),
(3, 103, '1111222233334444', 'Credito', 15000.00, '2021-08-10', '2025-08-10', 'Bloqueada'),
(4, 104, '5555666677778888', 'Debito', NULL, '2023-03-01', '2027-03-01', 'Inactiva'),
(5, 105, '9999000011112222', 'Credito', 5000.00, '2024-07-01', '2029-07-01', 'Activa'),
(1, 106, '3333444455556666', 'Debito', NULL, '2022-12-12', '2026-12-12', 'Activa');

CREATE VIEW Vista_Saldos_Prestamos AS SELECT Cuentas.Cuenta_ID, Cuentas.Tipo_Cuenta, Cuentas.Saldo, Prestamos.Prestamo_ID,Prestamos.Monto_Prestamo,
Prestamos.Estado_Prestamo FROM Cuentas LEFT JOIN Prestamos ON Cuentas.Cuenta_ID = Prestamos.Cuenta_ID;
/*Vista para ver el saldo de las cuentas y el estado de los préstamos*/
CREATE VIEW Vista_Transacciones_Recientes AS SELECT Transacciones.Transaccion_ID, Transacciones.Monto, Transacciones.Tipo_Transaccion, 
Transacciones.Fecha_Transaccion, Cuentas.Cuenta_ID FROM Transacciones JOIN Cuentas ON Transacciones.Cuenta_ID = Cuentas.Cuenta_ID
WHERE Transacciones.Fecha_Transaccion > NOW() - INTERVAL 1 MONTH;
/*Vista para ver las transacciones recientes de un usuario*/

SET SQL_SAFE_UPDATES = 0;
DELIMITER $$
CREATE PROCEDURE Realizar_Deposito(IN Cuenta_ID INT, IN Monto DECIMAL(15, 2))
BEGIN DECLARE saldo_actual DECIMAL(15, 2);
SELECT Saldo INTO saldo_actual FROM Cuentas WHERE Cuenta_ID = Cuenta_ID;
UPDATE Cuentas SET Saldo = saldo_actual + Monto WHERE Cuenta_ID = Cuenta_ID;
INSERT INTO Transacciones (Cuenta_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
VALUES (Cuenta_ID, 'Deposito', Monto, NOW(), 'Depósito realizado');
END $$
DELIMITER ;
/*Procedimiento para realizar un depósito*/
SET SQL_SAFE_UPDATES = 1;
CALL Realizar_Deposito(Cuenta_ID, Monto);



ALTER TABLE Cuentas ADD COLUMN Moneda VARCHAR(3) DEFAULT 'USD';/*Agregar una columna a la tabla cuentas*/
ALTER TABLE Transacciones MODIFY COLUMN Monto DECIMAL(20, 2);/*modificar el tipo de dato de la columna Monto en la tabla transacciones*/

select * from usuarios;

/*Procedimiento Almacenado: Realizar_Retiro*/
DELIMITER $$
CREATE PROCEDURE Realizar_Retiro(IN Cuenta_ID INT, IN Monto DECIMAL(15, 2))
BEGIN DECLARE saldo_actual DECIMAL(15, 2);     
SELECT Saldo INTO saldo_actual FROM Cuentas WHERE Cuenta_ID = Cuenta_ID; 
IF saldo_actual >= Monto THEN UPDATE Cuentas SET Saldo = saldo_actual - Monto WHERE Cuenta_ID = Cuenta_ID;
INSERT INTO Transacciones (Cuenta_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
VALUES (Cuenta_ID, 'Retiro', Monto, NOW(), 'Retiro realizado');
ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo insuficiente'; 
END IF;
END $$
DELIMITER ;
CALL Realizar_Retiro(Cuenta_ID, Monto);

/*Función: Calcular_Interes_Prestamo*/
DELIMITER $$
CREATE FUNCTION Calcular_Interes_Prestamo(Prestamo_ID INT) 
RETURNS DECIMAL(15, 2)
DETERMINISTIC
BEGIN
    DECLARE monto DECIMAL(15, 2);
    DECLARE tasa DECIMAL(5, 2);
    DECLARE fecha_emision DATE;
    DECLARE dias_transcurridos INT;
    DECLARE interes DECIMAL(15, 2);

SELECT Monto_Prestamo, Tasa_Interes, Fecha_Emision INTO monto, tasa, fecha_emision FROM Prestamos WHERE Prestamo_ID = Prestamo_ID;
SET dias_transcurridos = DATEDIFF(CURDATE(), fecha_emision);
SET interes = monto * (tasa / 100) * (dias_transcurridos / 365);
RETURN interes;
END $$
DELIMITER ;
SELECT Calcular_Interes_Prestamo(Prestamo_ID);

/*Procedimiento Almacenado: Crear_Prestamo*/
DELIMITER $$
CREATE PROCEDURE Crear_Prestamo(IN Usuario_ID INT, IN Cuenta_ID INT, IN Monto DECIMAL(15, 2), IN Tasa_Interes DECIMAL(5, 2), IN Fecha_Emision DATE, IN Fecha_Vencimiento DATE)
BEGIN
    INSERT INTO Prestamos (Usuario_ID, Cuenta_ID, Monto_Prestamo, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento, Estado_Prestamo)
    VALUES (Usuario_ID, Cuenta_ID, Monto, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento, 'Activo');
END $$
DELIMITER ;
CALL Crear_Prestamo(Usuario_ID, Cuenta_ID, Monto, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento);

/*Procedimiento Almacenado: Crear_Pago*/
DELIMITER $$
CREATE PROCEDURE Crear_Pago(IN Usuario_ID INT, IN Cuenta_ID INT, IN Monto DECIMAL(15, 2))
BEGIN DECLARE saldo DECIMAL(15, 2);
 SELECT Saldo INTO saldo FROM Cuentas WHERE Cuenta_ID = Cuenta_ID;
IF saldo >= Monto THEN INSERT INTO Pagos (Usuario_ID, Cuenta_ID, Monto, Fecha_Pago, Descripcion)
VALUES (Usuario_ID, cuenta_ID, Monto, NOW(), 'Pago realizado');
        UPDATE Cuentas SET Saldo = Saldo - Monto WHERE Cuenta_ID = Cuenta_ID;
    ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo insuficiente para realizar el pago';
    END IF;
END $$
DELIMITER ;
CALL Crear_Pago(Usuario_ID, Cuenta_ID, Monto);

/*Función: Verificar_Saldo_Activo*/
DELIMITER $$
CREATE FUNCTION Verificar_Saldo_Activo(Cuenta_ID INT) 
RETURNS BOOLEAN
DETERMINISTIC
BEGIN DECLARE saldo DECIMAL(15, 2);
SELECT Saldo INTO saldo FROM Cuentas WHERE Cuenta_ID = Cuenta_ID;
IF saldo > 0 THEN RETURN TRUE;
    ELSE RETURN FALSE;
    END IF;
END $$
DELIMITER ;
SELECT Verificar_Saldo_Activo(Cuenta_ID);

/*Procedimiento Almacenado: Actualizar_Estado_Cuenta*/
DELIMITER $$
CREATE PROCEDURE Actualizar_Estado_Cuenta(IN p_Cuenta_ID INT, IN p_Nuevo_Estado ENUM('Activo', 'Cerrada', 'Bloqueada'))
BEGIN UPDATE Cuentas SET Estado_Cuenta = p_Nuevo_Estado WHERE Cuenta_ID = p_Cuenta_ID;
END $$
DELIMITER ;
CALL Actualizar_Estado_Cuenta(p_Cuenta_ID, p_Nuevo_Estado);

/*Consulta para obtener el saldo de una cuenta*/
SELECT Saldo FROM Cuentas WHERE Cuenta_ID = Cuenta_ID;

/*Consulta para obtener el historial de transacciones de una cuenta*/
SELECT T.Transaccion_ID, T.Tipo_Transaccion, T.Monto, T.Fecha_Transaccion, T.Descripcion
FROM Transacciones T WHERE T.Cuenta_ID = Cuenta_ID ORDER BY T.Fecha_Transaccion DESC;

/*Consulta para obtener la información de un usuario*/
SELECT Usuario_ID, Nombre, Apellido, Email, Telefono, Direccion, Fecha_Registro, Estado_Usuario
FROM Usuarios WHERE Usuario_ID = Usuario_ID;

/*Comando de copia de seguridad completa
mysqldump -u [usuario] -p[contraseña] [nombre_base_de_datos] > [nombre_archivo].sql

estas son como herramientas internas que se pueden usar
SHOW STATUS; Proporciona estadísticas sobre las operaciones del servidor, como el número de consultas procesadas, el uso de índices, etc.
SHOW VARIABLES;Muestra los valores de configuración del servidor.
EXPLAIN SELECT * FROM Transacciones WHERE Cuenta_ID = 1;Utiliza EXPLAIN para analizar el rendimiento de las consultas SELECT, mostrando el plan de ejecución de la consulta.

OPTIMIZE TABLE Usuarios; Comando para reconstruir índices:
ANALYZE TABLE Prestamos; Comando para actualizar estadísticas
DELETE FROM transacciones WHERE fecha < NOW() - INTERVAL 6 MONTH; Comando para eliminar registros antiguos
CHECK TABLE tarjetas;Comando para verificar tablas

CREATE USER 'usuario'@'localhost' IDENTIFIED BY 'contraseña';
CREATE ROLE 'rol_admin'; 
GRANT ALL PRIVILEGES ON *.* TO 'rol_admin';
GRANT 'rol_admin' TO 'usuario'@'localhost';
REVOKE SELECT, INSERT ON base_de_datos.* FROM 'usuario'@'localhost';

para habilitarlo se usa esto
INSTALL PLUGIN audit_log SONAME 'audit_log.so';
SET GLOBAL log_error_verbosity = 3;/*cambios en las contraseñas, y otros eventos de seguridad*/

