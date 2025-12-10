#!/usr/bin/env python3
# CRUD Python integrado com banco.sql (PostgreSQL)
# Requisitos: pip install psycopg2-binary
import psycopg2
from psycopg2 import sql
import os

DB_CONFIG = {
    "host": os.getenv("PGHOST", "localhost"),
    "database": os.getenv("PGDATABASE", "sistema_passagens"),
    "user": os.getenv("PGUSER", "postgres"),
    "password": os.getenv("PGPASSWORD", "postgres"),
    "port": os.getenv("PGPORT", "5432")
}

def connect():
    return psycopg2.connect(**DB_CONFIG)

def execute_sql_file(path):
    with open(path, 'r', encoding='utf-8') as f:
        sql_text = f.read()
    conn = connect()
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute(sql_text)
    cur.close()
    conn.close()

# CRUD functions
def create_reservation(customer_id, expires_at, note=None):
    conn = connect()
    cur = conn.cursor()
    cur.execute("""
        INSERT INTO reservations (code, customer_id, status, created_at, expires_at, note)
        VALUES (
            CONCAT('RES-', nextval('reservations_id_seq')),
            %s, 'PENDING', NOW(), %s, %s
        ) RETURNING id, code;
    """, (customer_id, expires_at, note))
    res = cur.fetchone()
    conn.commit()
    cur.close()
    conn.close()
    return res

def read_reservation(reservation_id):
    conn = connect()
    cur = conn.cursor()
    cur.execute("""
        SELECT r.id, r.code, r.status, r.created_at, r.expires_at,
               c.full_name,
               fs.id AS trecho_id, f.code AS voo_codigo,
               fs.departure_timestamp, fs.arrival_timestamp, rs.seat_class
        FROM reservations r
        JOIN customers c ON c.id = r.customer_id
        LEFT JOIN reservation_segments rs ON rs.reservation_id = r.id
        LEFT JOIN flight_schedules fs ON fs.id = rs.flight_schedule_id
        LEFT JOIN flights f ON f.id = fs.flight_id
        WHERE r.id = %s;
    """, (reservation_id,))
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return rows

def update_reservation_status(reservation_id, new_status):
    if new_status not in ('PENDING','CONFIRMED','CANCELLED'):
        raise ValueError('Invalid status')
    conn = connect()
    cur = conn.cursor()
    cur.execute("UPDATE reservations SET status = %s WHERE id = %s;", (new_status, reservation_id))
    conn.commit()
    cur.close()
    conn.close()

def delete_reservation(reservation_id):
    conn = connect()
    cur = conn.cursor()
    cur.execute("DELETE FROM reservations WHERE id = %s;", (reservation_id,))
    conn.commit()
    cur.close()
    conn.close()

def add_segment_to_reservation(reservation_id, flight_schedule_id, seat_class):
    conn = connect()
    cur = conn.cursor()
    try:
        cur.execute("""
            INSERT INTO reservation_segments (reservation_id, flight_schedule_id, seat_class)
            VALUES (%s, %s, %s);
        """, (reservation_id, flight_schedule_id, seat_class))
        conn.commit()
    except psycopg2.errors.UniqueViolation:
        conn.rollback()
        print('Segment already exists for this reservation.')
    finally:
        cur.close()
        conn.close()

def list_reservations():
    conn = connect()
    cur = conn.cursor()
    cur.execute("SELECT id, code, status, customer_id, created_at, expires_at FROM reservations ORDER BY created_at;")
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return rows

def create_schema_and_seed(sql_path):
    print('Executing SQL schema...')
    execute_sql_file(sql_path)
    print('Schema executed.')

if __name__ == '__main__':
    SQL_PATH = os.path.join(os.path.dirname(__file__), 'banco.sql')
    create_schema_and_seed(SQL_PATH)
    print('Existing reservations:')
    for r in list_reservations():
        print(r)
    print('\nCreating a new reservation for customer id=1...')
    new = create_reservation(1, '2025-12-30', 'Reserva via Python')
    print('Created:', new)
    print('\nReading reservation details:')
    details = read_reservation(new[0])
    for d in details:
        print(d)
    print('\nAdding segment to reservation (if exists)...')
    add_segment_to_reservation(new[0], 1, 'ECONOMICA')
    print('\nUpdating status to CONFIRMED...')
    update_reservation_status(new[0], 'CONFIRMED')
    print('Updated.')
    print('\nDeleting created reservation...')
    delete_reservation(new[0])
    print('Deleted.')
