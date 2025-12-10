
-- Trabalho Final - Banco de Dados I (PostgreSQL)
-- Script gerado para integrar com CRUD em Python
-- Cria esquema, tabelas, dados de exemplo, funções, procedimentos.

-- LIMPAR OBJETOS SE EXISTIREM
DROP TABLE IF EXISTS aux_reservas_nao_efetivadas_segments CASCADE;
DROP TABLE IF EXISTS aux_reservas_nao_efetivadas CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS reservation_segments CASCADE;
DROP TABLE IF EXISTS reservations CASCADE;
DROP TABLE IF EXISTS flight_schedules CASCADE;
DROP TABLE IF EXISTS flights CASCADE;
DROP TABLE IF EXISTS aircraft_types CASCADE;
DROP TABLE IF EXISTS card_operators CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- TABELA: CLIENTES
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    cpf VARCHAR(14) NOT NULL UNIQUE,
    rg VARCHAR(20),
    full_name VARCHAR(200) NOT NULL,
    birth_date DATE,
    email VARCHAR(200),
    city VARCHAR(100),
    uf CHAR(2),
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now()
);

-- TIPOS DE AERONAVE
CREATE TABLE aircraft_types (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

-- VOOS
CREATE TABLE flights (
    id SERIAL PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    origin_city VARCHAR(100) NOT NULL,
    destination_city VARCHAR(100) NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now()
);

-- TRECHOS / FLIGHT SCHEDULES
CREATE TABLE flight_schedules (
    id SERIAL PRIMARY KEY,
    flight_id INT NOT NULL REFERENCES flights(id) ON DELETE CASCADE,
    departure_timestamp TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    arrival_timestamp TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    aircraft_type_id INT REFERENCES aircraft_types(id),
    seat_class VARCHAR(20) NOT NULL CHECK (seat_class IN ('ECONOMICA','EXECUTIVA','PRIMEIRA')),
    segment_order INT NOT NULL DEFAULT 1,
    UNIQUE (flight_id, departure_timestamp, segment_order)
);

-- RESERVAS
CREATE TABLE reservations (
    id SERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL CHECK (status IN ('PENDING','CONFIRMED','CANCELLED')),
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now(),
    expires_at TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    note TEXT
);

-- RESERVATION_SEGMENTS (associação)
CREATE TABLE reservation_segments (
    id SERIAL PRIMARY KEY,
    reservation_id INT NOT NULL REFERENCES reservations(id) ON DELETE CASCADE,
    flight_schedule_id INT NOT NULL REFERENCES flight_schedules(id) ON DELETE RESTRICT,
    seat_class VARCHAR(20) NOT NULL CHECK (seat_class IN ('ECONOMICA','EXECUTIVA','PRIMEIRA')),
    UNIQUE(reservation_id, flight_schedule_id)
);

-- OPERADORAS DE CARTÃO
CREATE TABLE card_operators (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

-- VENDAS
CREATE TABLE sales (
    id SERIAL PRIMARY KEY,
    reservation_id INT NOT NULL UNIQUE REFERENCES reservations(id) ON DELETE CASCADE,
    total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount >= 0),
    card_operator_id INT NOT NULL REFERENCES card_operators(id),
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now(),
    installments INT NOT NULL CHECK (installments >= 1 AND installments <= 6)
);

-- PAGAMENTOS (parcelas)
CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    sale_id INT NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
    installment_number INT NOT NULL,
    amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    paid_at TIMESTAMP WITHOUT TIME ZONE,
    UNIQUE (sale_id, installment_number)
);

-- TABELAS AUXILIARES
CREATE TABLE aux_reservas_nao_efetivadas (
    id SERIAL PRIMARY KEY,
    original_reservation_id INT,
    code VARCHAR(30),
    customer_id INT,
    status VARCHAR(20),
    created_at TIMESTAMP WITHOUT TIME ZONE,
    expires_at TIMESTAMP WITHOUT TIME ZONE,
    note TEXT
);

CREATE TABLE aux_reservas_nao_efetivadas_segments (
    id SERIAL PRIMARY KEY,
    aux_reservation_id INT,
    flight_schedule_id INT,
    seat_class VARCHAR(20)
);

-- ÍNDICES
CREATE INDEX idx_flights_code ON flights(code);
CREATE INDEX idx_flight_schedules_flight ON flight_schedules(flight_id);
CREATE INDEX idx_reservations_customer ON reservations(customer_id);
CREATE INDEX idx_sales_card_operator ON sales(card_operator_id);

-- DADOS DE EXEMPLO (INSERTS)
INSERT INTO customers (cpf, rg, full_name, birth_date, email, city, uf)
VALUES
('123.456.789-00','MG-12.345.678','João Silva','1985-03-15','joao@example.com','Porto Alegre','RS'),
('987.654.321-00','SP-98.765.432','Maria Souza','1990-12-01','maria@example.com','São Paulo','SP'),
('111.222.333-44','SC-11.222.333','Carlos Pereira','1978-06-20','carlos@example.com','Chapecó','SC');

INSERT INTO aircraft_types (name, description) VALUES
('Airbus A320','Regional single-aisle'),
('Boeing 737','Single-aisle mainline'),
('Embraer E195','Regional jet');

INSERT INTO flights (code, origin_city, destination_city) VALUES
('595','Porto Alegre','São Paulo'),
('101','São Paulo','Rio de Janeiro'),
('202','Porto Alegre','Chapecó');

INSERT INTO flight_schedules (flight_id, departure_timestamp, arrival_timestamp, aircraft_type_id, seat_class, segment_order)
VALUES
( (SELECT id FROM flights WHERE code='595'), '2025-12-10 08:00', '2025-12-10 09:30', 1, 'ECONOMICA', 1 ),
( (SELECT id FROM flights WHERE code='595'), '2025-12-10 10:30', '2025-12-10 12:00', 1, 'ECONOMICA', 2 ),
( (SELECT id FROM flights WHERE code='101'), '2025-11-05 14:00', '2025-11-05 15:00', 2, 'EXECUTIVA', 1 ),
( (SELECT id FROM flights WHERE code='202'), '2025-12-11 07:00', '2025-12-11 08:20', 3, 'PRIMEIRA', 1 );

INSERT INTO reservations (code, customer_id, status, created_at, expires_at, note)
VALUES
('R-0001', (SELECT id FROM customers WHERE full_name='João Silva'), 'PENDING', now(), now() + interval '15 days', 'Reserva pendente de confirmação'),
('R-0002', (SELECT id FROM customers WHERE full_name='Maria Souza'), 'CONFIRMED', now() - interval '40 days', now() - interval '10 days', 'Reserva confirmada (passagem vendida)'),
('R-0003', (SELECT id FROM customers WHERE full_name='Carlos Pereira'), 'CANCELLED', now()-interval '50 days', now()-interval '20 days', 'Reserva cancelada');

INSERT INTO reservation_segments (reservation_id, flight_schedule_id, seat_class)
VALUES
( (SELECT id FROM reservations WHERE code='R-0001'), (SELECT id FROM flight_schedules WHERE flight_id=(SELECT id FROM flights WHERE code='595') ORDER BY id LIMIT 1), 'ECONOMICA'),
( (SELECT id FROM reservations WHERE code='R-0002'), (SELECT id FROM flight_schedules WHERE flight_id=(SELECT id FROM flights WHERE code='595') ORDER BY id LIMIT 1), 'ECONOMICA'),
( (SELECT id FROM reservations WHERE code='R-0002'), (SELECT id FROM flight_schedules WHERE flight_id=(SELECT id FROM flights WHERE code='101') ORDER BY id LIMIT 1), 'EXECUTIVA');

INSERT INTO card_operators (name) VALUES ('Visa'), ('Mastercard'), ('Elo');

INSERT INTO sales (reservation_id, total_amount, card_operator_id, created_at, installments)
VALUES (
  (SELECT id FROM reservations WHERE code='R-0002'),
  1500.00,
  (SELECT id FROM card_operators WHERE name='Visa'),
  now() - interval '39 days',
  3
);

INSERT INTO payments (sale_id, installment_number, amount, paid_at)
VALUES
( (SELECT id FROM sales WHERE reservation_id=(SELECT id FROM reservations WHERE code='R-0002')), 1, 500.00, now() - interval '38 days' ),
( (SELECT id FROM sales WHERE reservation_id=(SELECT id FROM reservations WHERE code='R-0002')), 2, 500.00, now() - interval '8 days' ),
( (SELECT id FROM sales WHERE reservation_id=(SELECT id FROM reservations WHERE code='R-0002')), 3, 500.00, NULL );

-- PROCEDURE: mover reservas não efetivadas para tabela auxiliar
CREATE OR REPLACE PROCEDURE move_unconfirmed_reservations()
LANGUAGE plpgsql
AS $$
DECLARE
  rec RECORD;
  aux_id INT;
BEGIN
  FOR rec IN
    SELECT r.*
    FROM reservations r
    LEFT JOIN sales s ON s.reservation_id = r.id
    WHERE r.status <> 'CONFIRMED' OR s.id IS NULL
  LOOP
    INSERT INTO aux_reservas_nao_efetivadas (
      original_reservation_id, code, customer_id, status, created_at, expires_at, note
    ) VALUES (
      rec.id, rec.code, rec.customer_id, rec.status, rec.created_at, rec.expires_at, rec.note
    ) RETURNING id INTO aux_id;

    INSERT INTO aux_reservas_nao_efetivadas_segments (aux_reservation_id, flight_schedule_id, seat_class)
    SELECT aux_id, rs.flight_schedule_id, rs.seat_class
    FROM reservation_segments rs
    WHERE rs.reservation_id = rec.id;
  END LOOP;

  DELETE FROM reservation_segments rs
  USING reservations r
  WHERE rs.reservation_id = r.id
    AND (r.status <> 'CONFIRMED' OR NOT EXISTS (SELECT 1 FROM sales s WHERE s.reservation_id = r.id));

  DELETE FROM reservations r
  WHERE r.status <> 'CONFIRMED' OR NOT EXISTS (SELECT 1 FROM sales s WHERE s.reservation_id = r.id);

  RAISE NOTICE 'MOVE COMPLETED.';
END;
$$;

-- FUNÇÃO: idade do cliente
CREATE OR REPLACE FUNCTION client_age(p_customer_id INT)
RETURNS INT
LANGUAGE sql
AS $$
  SELECT date_part('year', age(birth_date))::int
  FROM customers
  WHERE id = p_customer_id;
$$;

-- FUNÇÃO: contar reservas por cliente em período
CREATE OR REPLACE FUNCTION count_reservations_by_customer(p_customer_id INT, p_start_date DATE, p_end_date DATE)
RETURNS INT
LANGUAGE sql
AS $$
  SELECT COUNT(*)
  FROM reservations r
  WHERE r.customer_id = p_customer_id
    AND r.created_at::date BETWEEN p_start_date AND p_end_date;
$$;

-- FIM DO SCRIPT
