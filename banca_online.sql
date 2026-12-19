-- Synthetic demonstration data only. Running this script resets this demo database.
DROP DATABASE IF EXISTS online_banking_demo;
CREATE DATABASE online_banking_demo;
USE online_banking_demo;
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
CREATE INDEX idx_estado_usuario ON Usuarios (Estado_Usuario);/* Index on Estado_Usuario for frequent searches. */
CREATE INDEX idx_fecha_registro ON Usuarios (Fecha_Registro);/* Index on Fecha_Registro for date-related queries. */
EXPLAIN SELECT Nombre, Apellido, Email, Telefono
FROM Usuarios WHERE Estado_Usuario = 'Activo' AND Fecha_Registro >= CURDATE() - INTERVAL 30 DAY; 
/* Retrieve all active users registered in the last 30 days. */
SELECT MONTH(Fecha_Registro) AS Mes, COUNT(*) AS Total_Usuarios FROM Usuarios WHERE YEAR(Fecha_Registro) = YEAR(CURDATE())
GROUP BY MONTH(Fecha_Registro) ORDER BY Mes; /* Count users registered in each month of the current year. */
SELECT Usuario_ID, Nombre, Apellido, Fecha_Registro FROM Usuarios WHERE Estado_Usuario = 'Inactivo' ORDER BY Fecha_Registro ASC LIMIT 1; 
/* Find the inactive user with the earliest registration date. */

create table Cuentas (
    Cuenta_ID int auto_increment primary key,
    Usuario_ID int not null,
    Numero_Cuenta varchar(20) unique not null,
    Tipo_Cuenta enum('Ahorros', 'Corriente') not null,
    Moneda varchar(3) not null, -- Examples: USD, EUR, and other currency codes.
    Saldo decimal(15, 2) not null default 0.00,
    Estado_Cuenta enum('Activa', 'Cerrada', 'Bloqueada') default 'Activa',
    Fecha_Apertura date not null,
    foreign key (Usuario_ID) references Usuarios(Usuario_ID)
    on delete cascade
    on update cascade
);

CREATE INDEX idx_estado_cuenta ON Cuentas (Estado_Cuenta); /* Index on Estado_Cuenta for frequent status queries. */
CREATE INDEX idx_moneda ON Cuentas (Moneda); /* Index on Moneda for account currency searches. */
CREATE INDEX idx_fecha_apertura ON Cuentas (Fecha_Apertura); /* Index on Fecha_Apertura for date-range queries. */
EXPLAIN SELECT u.Nombre, u.Apellido, c.Numero_Cuenta, c.Saldo FROM Usuarios u JOIN Cuentas c ON u.Usuario_ID = c.Usuario_ID
WHERE c.Estado_Cuenta = 'Activa'; /* Retrieve user names and balances for active accounts. */
EXPLAIN SELECT Tipo_Cuenta, SUM(Saldo) AS Saldo_Total FROM Cuentas GROUP BY Tipo_Cuenta; /* Calculate the total balance for each account type. */
EXPLAIN SELECT Numero_Cuenta, Tipo_Cuenta, Saldo, Fecha_Apertura FROM Cuentas WHERE Fecha_Apertura >= CURDATE() - INTERVAL 6 MONTH; 
/* Retrieve accounts opened in the last six months. */
SELECT Moneda, SUM(Saldo) AS Total_Saldo FROM Cuentas GROUP BY Moneda; /* Calculate the total balance for each currency. */
SELECT YEAR(Fecha_Apertura) AS Anio, COUNT(*) AS Total_Cuentas FROM Cuentas GROUP BY YEAR(Fecha_Apertura) ORDER BY Anio DESC; 
/* Count accounts opened in each year. */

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
CREATE INDEX idx_fecha_transaccion ON Transacciones (Fecha_Transaccion); /* Index on Fecha_Transaccion for date-range queries. */
CREATE INDEX idx_cuenta_tipo ON Transacciones (Cuenta_ID, Tipo_Transaccion);
/* Composite index on (Cuenta_ID, Tipo_Transaccion) for queries filtering on both columns. */
EXPLAIN SELECT t.Transaccion_ID, t.Tipo_Transaccion, t.Monto, t.Fecha_Transaccion, u.Nombre, u.Apellido FROM Transacciones t 
JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID WHERE t.Monto > 1000 ORDER BY t.Fecha_Transaccion DESC;
/* Retrieve transaction details together with each user's name. */
EXPLAIN SELECT Transaccion_ID, Tipo_Transaccion, Monto, Fecha_Transaccion FROM Transacciones WHERE Fecha_Transaccion >= NOW() - INTERVAL 30 DAY;
/* Retrieve transactions from the last 30 days. */
SELECT Usuario_ID, COUNT(*) AS Total_Transacciones FROM Transacciones GROUP BY Usuario_ID; 
/* Count the total number of transactions for each user. */
SELECT Cuenta_ID, MAX(Fecha_Transaccion) AS Ultima_Transaccion FROM Transacciones GROUP BY Cuenta_ID; 
/* Find the most recent transaction for each account. */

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

CREATE INDEX idx_cuenta_id ON Pagos (Cuenta_ID);/* Index on Cuenta_ID to speed up account-related lookups. */
CREATE INDEX idx_fecha_pago ON Pagos (Fecha_Pago);/* Index on Fecha_Pago for date-range queries. */
CREATE INDEX idx_usuario_cuenta ON Pagos (Usuario_ID, Cuenta_ID);/* Composite index on (Usuario_ID, Cuenta_ID) for queries filtering on both. */
EXPLAIN SELECT p.Pago_ID, p.Monto, p.Fecha_Pago, p.Descripcion, u.Nombre, u.Apellido FROM Pagos p JOIN Usuarios u ON p.Usuario_ID = u.Usuario_ID
WHERE p.Monto > 1000 ORDER BY p.Fecha_Pago DESC; /* Retrieve payment details together with the user's name. */
EXPLAIN SELECT Cuenta_ID, SUM(Monto) AS Total_Pagos FROM Pagos GROUP BY Cuenta_ID; /* Calculate the total payment amount for each account. */
SELECT Usuario_ID, COUNT(*) AS Total_Pagos FROM Pagos GROUP BY Usuario_ID; /* Count the total payments made by each user. */
SELECT p.Pago_ID, p.Monto, p.Fecha_Pago, p.Descripcion FROM Pagos p WHERE p.Cuenta_ID = 101 ORDER BY p.Fecha_Pago DESC
LIMIT 1; /* Retrieve the latest payment made from an account. */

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

CREATE INDEX idx_numero_cuenta ON Beneficiarios (Numero_Cuenta);/* Index on Numero_Cuenta for account-number lookups. */
CREATE INDEX idx_usuario_relacion ON Beneficiarios (Usuario_ID, Relacion);
/* Composite index on (Usuario_ID, Relacion) for queries filtering by user and relationship. */
CREATE INDEX idx_moneda ON Beneficiarios (Moneda);/* Index on Moneda for currency-based beneficiary searches. */
EXPLAIN SELECT b.Beneficiario_ID, b.Nombre, b.Relacion, b.Numero_Cuenta, b.Moneda, u.Nombre AS Usuario_Nombre, u.Apellido AS Usuario_Apellido
FROM Beneficiarios b JOIN Usuarios u ON b.Usuario_ID = u.Usuario_ID WHERE b.Relacion = 'Familiar';
/* Retrieve user details together with their beneficiaries. */
SELECT Usuario_ID, COUNT(*) AS Total_Beneficiarios FROM Beneficiarios GROUP BY Usuario_ID; /* Count each user's beneficiaries. */
SELECT Numero_Cuenta, COUNT(*) AS Total FROM Beneficiarios GROUP BY Numero_Cuenta HAVING Total > 1;
/* Identify beneficiaries that share the same account number. */
SELECT Usuario_ID, Moneda, COUNT(*) AS Total_Beneficiarios FROM Beneficiarios WHERE Moneda = 'USD' GROUP BY Usuario_ID, Moneda
ORDER BY Total_Beneficiarios DESC LIMIT 10; /* Find users with the most beneficiaries in a given currency. */

create table Prestamos (
    Prestamo_ID int auto_increment primary key,
    Usuario_ID int not null,
    Cuenta_ID int,
    Monto_Prestamo decimal(15, 2) not null,
    Tasa_Interes decimal(5, 2) not null, -- Example: 5.25%.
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
/* Composite index on (Usuario_ID, Estado_Prestamo) for queries filtering by user and loan status. */
CREATE INDEX idx_fecha_emision ON Prestamos (Fecha_Emision);
/* Index on Fecha_Emision for date-range searches. */
CREATE INDEX idx_estado_prestamo ON Prestamos (Estado_Prestamo);
/* Index on Estado_Prestamo for frequent loan-status queries. */
EXPLAIN SELECT p.Prestamo_ID, p.Monto_Prestamo, p.Tasa_Interes, p.Fecha_Emision, p.Estado_Prestamo, u.Nombre, u.Apellido, c.Numero_Cuenta
FROM Prestamos p JOIN Usuarios u ON p.Usuario_ID = u.Usuario_ID LEFT JOIN Cuentas c ON p.Cuenta_ID = c.Cuenta_ID 
WHERE p.Fecha_Emision BETWEEN '2024-01-01' AND '2024-12-31'; /* Retrieve borrower and account details for each loan. */
SELECT Usuario_ID, AVG(Monto_Prestamo) AS Promedio_Prestamo, MAX(Monto_Prestamo) AS Maximo_Prestamo FROM Prestamos GROUP BY Usuario_ID
ORDER BY Promedio_Prestamo DESC; /* Calculate each user's average and maximum loan amount. */
SELECT Prestamo_ID, Usuario_ID, Monto_Prestamo, Fecha_Vencimiento, Estado_Prestamo FROM Prestamos 
WHERE Estado_Prestamo != 'Pagado' AND Fecha_Vencimiento < CURDATE(); /* List unpaid loans past their due date. */
SELECT YEAR(Fecha_Emision) AS Anio, COUNT(*) AS Total_Prestamos FROM Prestamos GROUP BY YEAR(Fecha_Emision) ORDER BY Anio DESC;
/* Count the total number of loans issued each year. */

create table Tarjetas (
    Tarjeta_ID int auto_increment primary key,
    Usuario_ID int not null,
    Cuenta_ID int not null,
    Numero_Tarjeta varchar(16) unique not null,
    Tipo_Tarjeta enum('Credito', 'Debito') not null,
    Limite_Credito decimal(15, 2), -- Credit limit applies to credit cards only.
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

CREATE INDEX idx_estado_tarjeta ON Tarjetas (Estado_Tarjeta);/* Index on Estado_Tarjeta for frequent card-status queries. */
CREATE INDEX idx_fecha_emision ON Tarjetas (Fecha_Emision);/* Index on Fecha_Emision for date-range searches. */
CREATE INDEX idx_usuario_tipo ON Tarjetas (Usuario_ID, Tipo_Tarjeta);
/* Composite index on (Usuario_ID, Tipo_Tarjeta) for queries filtering by user and card type. */
EXPLAIN SELECT t.Tarjeta_ID, t.Numero_Tarjeta, t.Tipo_Tarjeta, t.Limite_Credito, u.Nombre, u.Apellido, c.Numero_Cuenta FROM Tarjetas t
JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID JOIN Cuentas c ON t.Cuenta_ID = c.Cuenta_ID WHERE t.Fecha_Emision BETWEEN '2023-01-01' AND '2023-12-31';
/* Retrieve user and account details for each card. */
EXPLAIN SELECT Tarjeta_ID, Numero_Tarjeta, Fecha_Emision FROM Tarjetas WHERE Estado_Tarjeta = 'Bloqueada' AND Fecha_Emision >= '2023-01-01';
/* Retrieve blocked cards issued within a specified date range. */
SELECT Usuario_ID, AVG(Limite_Credito) AS Promedio_Limite, MAX(Limite_Credito) AS Maximo_Limite FROM Tarjetas
WHERE Tipo_Tarjeta = 'Credito' AND Estado_Tarjeta = 'Activa' GROUP BY Usuario_ID ORDER BY Promedio_Limite DESC;
/* Calculate the average and maximum credit limit for each user's active credit cards. */
SELECT t.Usuario_ID, u.Nombre, u.Apellido, COUNT(*) AS Total_Tarjetas FROM Tarjetas t JOIN Usuarios u ON t.Usuario_ID = u.Usuario_ID
GROUP BY t.Usuario_ID ORDER BY Total_Tarjetas DESC; /* Count the total number of cards for each user. */

INSERT INTO Usuarios (Nombre, Apellido, Email, Telefono, Direccion, Fecha_Registro, Estado_Usuario)
VALUES
('Alex', 'Example', 'alex@example.test', NULL, 'Sample Street 1', '2024-01-15', 'Activo'),
('Sam', 'Example', 'sam@example.test', NULL, 'Sample Street 2', '2024-01-20', 'Activo'),
('Taylor', 'Example', 'taylor@example.test', NULL, 'Sample Street 3', '2024-02-01', 'Inactivo'),
('Jordan', 'Example', 'jordan@example.test', NULL, 'Sample Street 4', '2024-02-10', 'Activo'),
('Casey', 'Example', 'casey@example.test', NULL, 'Sample Street 5', '2024-02-15', 'Activo');

INSERT INTO Cuentas (Usuario_ID, Numero_Cuenta, Tipo_Cuenta, Moneda, Saldo, Estado_Cuenta, Fecha_Apertura)
VALUES
(1, '1010101010', 'Ahorros', 'USD', 5000.00, 'Activa', '2024-01-16'),
(2, '2020202020', 'Corriente', 'USD', 200.00, 'Activa', '2024-01-21'),
(3, '3030303030', 'Ahorros', 'EUR', 1000.00, 'Cerrada', '2024-02-02'),
(4, '4040404040', 'Corriente', 'USD', 1500.00, 'Bloqueada', '2024-02-11'),
(5, '5050505050', 'Ahorros', 'USD', 3000.00, 'Activa', '2024-02-16'),
(1, '6060606060', 'Ahorros', 'USD', 0.00, 'Activa', '2024-02-17');

INSERT INTO Transacciones (Cuenta_ID, Usuario_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
VALUES
(1, 1, 'Deposito', 2000.00, '2024-01-17', 'Depósito inicial'),
(2, 2, 'Retiro', 50.00, '2024-01-22', 'Sample store purchase'),
(1, 1, 'Transferencia', 500.00, '2024-01-18', 'Sample service payment'),
(3, 3, 'Deposito', 1000.00, '2024-02-03', 'Depósito inicial cuenta en EUR'),
(5, 5, 'Transferencia', 300.00, '2024-02-17', 'Sample tuition payment');

INSERT INTO Pagos (Usuario_ID, Cuenta_ID, Monto, Fecha_Pago, Descripcion)
VALUES
(1, 1, 150.00, '2024-11-01 10:15:00', 'Sample utility payment'),
(2, 2, 100.75, '2024-11-03 14:45:00', 'Sample card payment'),
(3, 3, 200.00, '2024-10-28 17:30:00', 'Sample loan payment'),
(4, 4, 50.00, '2024-11-02 11:00:00', 'Sample online purchase'),
(5, 5, 75.00, '2024-11-05 09:20:00', 'Sample bill payment');
INSERT INTO Beneficiarios (Usuario_ID, Nombre, Relacion, Numero_Cuenta, Moneda)
VALUES
(1, 'Morgan Example', 'Familiar', 'TEST-ACCOUNT-001', 'USD'),
(2, 'Riley Example', 'Amigo', 'TEST-ACCOUNT-002', 'EUR'),
(3, 'Example Company', 'Empresa', 'TEST-ACCOUNT-003', 'MXN'),
(1, 'Avery Example', 'Amigo', 'TEST-ACCOUNT-004', 'USD'),
(4, 'Jamie Example', 'Familiar', 'TEST-ACCOUNT-005', 'USD');

INSERT INTO Prestamos (Usuario_ID, Cuenta_ID, Monto_Prestamo, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento, Estado_Prestamo)
VALUES
(1, 1, 15000.00, 4.50, '2024-01-01', '2025-01-01', 'Activo'),
(2, 2, 5000.00, 5.75, '2023-06-15', '2024-06-15', 'Pagado'),
(3, 3, 20000.00, 6.25, '2024-03-10', '2026-03-10', 'Activo'),
(4, NULL, 10000.00, 4.00, '2022-10-20', '2023-10-20', 'Pagado'),
(5, 5, 3000.00, 7.50, '2023-01-05', '2024-01-05', 'Mora');


INSERT INTO Tarjetas (Usuario_ID, Cuenta_ID, Numero_Tarjeta, Tipo_Tarjeta, Limite_Credito, Fecha_Emision, Fecha_Vencimiento, Estado_Tarjeta)
VALUES
(1, 1, 'TESTC-00000001', 'Credito', 10000.00, '2022-01-15', '2026-01-15', 'Activa'),
(2, 2, 'TESTC-00000002', 'Debito', NULL, '2023-05-20', '2028-05-20', 'Activa'),
(3, 3, 'TESTC-00000003', 'Credito', 15000.00, '2021-08-10', '2025-08-10', 'Bloqueada'),
(4, 4, 'TESTC-00000004', 'Debito', NULL, '2023-03-01', '2027-03-01', 'Inactiva'),
(5, 5, 'TESTC-00000005', 'Credito', 5000.00, '2024-07-01', '2029-07-01', 'Activa'),
(1, 6, 'TESTC-00000006', 'Debito', NULL, '2022-12-12', '2026-12-12', 'Activa');

/* View showing account balances and loan statuses. */
CREATE VIEW Vista_Saldos_Prestamos AS
SELECT c.Cuenta_ID, c.Tipo_Cuenta, c.Saldo, l.Prestamo_ID, l.Monto_Prestamo, l.Estado_Prestamo
FROM Cuentas AS c
LEFT JOIN Prestamos AS l ON c.Cuenta_ID = l.Cuenta_ID;

/* View showing recent transactions for a user. */
CREATE VIEW Vista_Transacciones_Recientes AS
SELECT t.Transaccion_ID, t.Monto, t.Tipo_Transaccion, t.Fecha_Transaccion, t.Cuenta_ID
FROM Transacciones AS t
WHERE t.Fecha_Transaccion > NOW() - INTERVAL 1 MONTH;

DELIMITER $$
/* Stored procedure: make a deposit. */
CREATE PROCEDURE Realizar_Deposito(IN p_Cuenta_ID INT, IN p_Monto DECIMAL(15, 2))
BEGIN
    DECLARE v_Usuario_ID INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_Monto IS NULL OR p_Monto <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Deposit amount must be positive';
    END IF;

    START TRANSACTION;
    UPDATE Cuentas
    SET Saldo = Saldo + p_Monto
    WHERE Cuenta_ID = p_Cuenta_ID AND Estado_Cuenta = 'Activa';
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Active account was not found';
    END IF;

    SELECT Usuario_ID INTO v_Usuario_ID FROM Cuentas WHERE Cuenta_ID = p_Cuenta_ID;
    INSERT INTO Transacciones (Cuenta_ID, Usuario_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
    VALUES (p_Cuenta_ID, v_Usuario_ID, 'Deposito', p_Monto, NOW(), 'Synthetic demo deposit');
    COMMIT;
END $$

/* Stored procedure: make a withdrawal. */
CREATE PROCEDURE Realizar_Retiro(IN p_Cuenta_ID INT, IN p_Monto DECIMAL(15, 2))
BEGIN
    DECLARE v_Usuario_ID INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_Monto IS NULL OR p_Monto <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Withdrawal amount must be positive';
    END IF;

    START TRANSACTION;
    UPDATE Cuentas
    SET Saldo = Saldo - p_Monto
    WHERE Cuenta_ID = p_Cuenta_ID AND Estado_Cuenta = 'Activa' AND Saldo >= p_Monto;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Active account was not found or has insufficient funds';
    END IF;

    SELECT Usuario_ID INTO v_Usuario_ID FROM Cuentas WHERE Cuenta_ID = p_Cuenta_ID;
    INSERT INTO Transacciones (Cuenta_ID, Usuario_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
    VALUES (p_Cuenta_ID, v_Usuario_ID, 'Retiro', p_Monto, NOW(), 'Synthetic demo withdrawal');
    COMMIT;
END $$

/* Function: calculate loan interest. */
CREATE FUNCTION Calcular_Interes_Prestamo(p_Prestamo_ID INT)
RETURNS DECIMAL(15, 2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Monto DECIMAL(15, 2) DEFAULT NULL;
    DECLARE v_Tasa DECIMAL(5, 2) DEFAULT NULL;
    DECLARE v_Fecha_Emision DATE DEFAULT NULL;
    DECLARE v_Dias_Transcurridos INT;

    SELECT Monto_Prestamo, Tasa_Interes, Fecha_Emision
    INTO v_Monto, v_Tasa, v_Fecha_Emision
    FROM Prestamos
    WHERE Prestamo_ID = p_Prestamo_ID;

    IF v_Monto IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_Dias_Transcurridos = GREATEST(DATEDIFF(CURDATE(), v_Fecha_Emision), 0);
    RETURN v_Monto * (v_Tasa / 100) * (v_Dias_Transcurridos / 365);
END $$

/* Stored procedure: create a loan. */
CREATE PROCEDURE Crear_Prestamo(
    IN p_Usuario_ID INT,
    IN p_Cuenta_ID INT,
    IN p_Monto DECIMAL(15, 2),
    IN p_Tasa_Interes DECIMAL(5, 2),
    IN p_Fecha_Emision DATE,
    IN p_Fecha_Vencimiento DATE
)
BEGIN
    IF p_Monto IS NULL OR p_Monto <= 0 OR p_Tasa_Interes < 0 OR p_Fecha_Vencimiento <= p_Fecha_Emision THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan amount, rate, or dates are invalid';
    END IF;

    IF p_Cuenta_ID IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM Cuentas
        WHERE Cuenta_ID = p_Cuenta_ID AND Usuario_ID = p_Usuario_ID AND Estado_Cuenta = 'Activa'
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account must be active and owned by the user';
    END IF;

    INSERT INTO Prestamos (Usuario_ID, Cuenta_ID, Monto_Prestamo, Tasa_Interes, Fecha_Emision, Fecha_Vencimiento, Estado_Prestamo)
    VALUES (p_Usuario_ID, p_Cuenta_ID, p_Monto, p_Tasa_Interes, p_Fecha_Emision, p_Fecha_Vencimiento, 'Activo');
END $$

/* Stored procedure: create a payment. */
CREATE PROCEDURE Crear_Pago(IN p_Usuario_ID INT, IN p_Cuenta_ID INT, IN p_Monto DECIMAL(15, 2))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_Monto IS NULL OR p_Monto <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must be positive';
    END IF;

    START TRANSACTION;
    UPDATE Cuentas
    SET Saldo = Saldo - p_Monto
    WHERE Cuenta_ID = p_Cuenta_ID
      AND Usuario_ID = p_Usuario_ID
      AND Estado_Cuenta = 'Activa'
      AND Saldo >= p_Monto;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Active account was not found or has insufficient funds';
    END IF;

    INSERT INTO Pagos (Usuario_ID, Cuenta_ID, Monto, Fecha_Pago, Descripcion)
    VALUES (p_Usuario_ID, p_Cuenta_ID, p_Monto, NOW(), 'Synthetic demo payment');
    INSERT INTO Transacciones (Cuenta_ID, Usuario_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion)
    VALUES (p_Cuenta_ID, p_Usuario_ID, 'Retiro', p_Monto, NOW(), 'Synthetic demo payment');
    COMMIT;
END $$

/* Function: check whether an account is active with a positive balance. */
CREATE FUNCTION Verificar_Saldo_Activo(p_Cuenta_ID INT)
RETURNS BOOLEAN
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Activo BOOLEAN DEFAULT FALSE;
    SELECT (Saldo > 0 AND Estado_Cuenta = 'Activa') INTO v_Activo
    FROM Cuentas
    WHERE Cuenta_ID = p_Cuenta_ID;
    RETURN COALESCE(v_Activo, FALSE);
END $$

/* Stored procedure: update an account's status. */
CREATE PROCEDURE Actualizar_Estado_Cuenta(IN p_Cuenta_ID INT, IN p_Nuevo_Estado VARCHAR(20))
BEGIN
    IF p_Nuevo_Estado NOT IN ('Activa', 'Cerrada', 'Bloqueada') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unsupported account status';
    END IF;

    UPDATE Cuentas SET Estado_Cuenta = p_Nuevo_Estado WHERE Cuenta_ID = p_Cuenta_ID;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account was not found';
    END IF;
END $$
DELIMITER ;

/* Synthetic demonstration calls. */
CALL Realizar_Deposito(1, 100.00);
CALL Realizar_Retiro(1, 50.00);
CALL Crear_Prestamo(1, 1, 1000.00, 5.00, '2024-02-20', '2025-02-20');
CALL Crear_Pago(1, 1, 25.00);
CALL Actualizar_Estado_Cuenta(4, 'Cerrada');
SELECT Calcular_Interes_Prestamo(1);
SELECT Verificar_Saldo_Activo(1);

/* Retrieve the balance for an account. */
SELECT Saldo FROM Cuentas WHERE Cuenta_ID = 1;
/* Retrieve an account's transaction history. */
SELECT Transaccion_ID, Tipo_Transaccion, Monto, Fecha_Transaccion, Descripcion
FROM Transacciones WHERE Cuenta_ID = 1 ORDER BY Fecha_Transaccion DESC;
/* Retrieve a user's information. */
SELECT Usuario_ID, Nombre, Apellido, Email, Telefono, Direccion, Fecha_Registro, Estado_Usuario
FROM Usuarios WHERE Usuario_ID = 1;

/* Optional operator commands, intentionally not executed by this demo:
 * EXPLAIN SELECT * FROM Transacciones WHERE Cuenta_ID = 1;
 * OPTIMIZE TABLE Usuarios;
 * ANALYZE TABLE Prestamos;
 * CHECK TABLE Tarjetas;
 * mysqldump -u <db_user> -p online_banking_demo > online_banking_demo.sql
 * Configure least-privilege database roles and audit logging for a real deployment.
 */
