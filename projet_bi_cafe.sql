-- ============================================================
-- Projet BI : analyse des ventes d'un café
-- Réalisé par Jawher Ben Dhieb et Ayoub Zarai
-- Base : cafe_bi (PostgreSQL) | Source : cafe_sales_dirty.csv
-- ============================================================

-- 1. COUCHE RAW : copie fidèle du CSV (tout en texte)
CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS cleaned;
CREATE SCHEMA IF NOT EXISTS business;

CREATE TABLE raw.cafe_sales (
    transaction_id   text,
    item             text,
    quantity         text,
    price_per_unit   text,
    total_spent      text,
    payment_method   text,
    location         text,
    transaction_date text
);
-- (import du CSV dans raw.cafe_sales, puis contrôle)
SELECT count(*) FROM raw.cafe_sales;

-- 2. COUCHE CLEANED : table de référence des prix et catégories
CREATE TABLE cleaned.menu (
    item       text,
    unit_price numeric(10,2),
    category   text
);

INSERT INTO cleaned.menu VALUES
 ('Coffee',   2.00, 'Boissons'),
 ('Tea',      1.50, 'Boissons'),
 ('Juice',    3.00, 'Boissons'),
 ('Smoothie', 4.00, 'Boissons'),
 ('Cake',     3.00, 'Nourriture'),
 ('Cookie',   1.00, 'Nourriture'),
 ('Sandwich', 4.00, 'Nourriture'),
 ('Salad',    5.00, 'Nourriture');

-- Nettoyage : trim, ERROR/UNKNOWN -> NULL, conversion des types,
-- reconstitution des valeurs manquantes (prix, quantité, total, item),
-- "Non renseigné" pour item, paiement et lieu, suppression des
-- lignes impossibles à reconstituer.
CREATE TABLE cleaned.cafe_sales AS
WITH typed AS (
  SELECT
    trim(transaction_id) AS transaction_id,
    NULLIF(NULLIF(NULLIF(trim(item),''),'ERROR'),'UNKNOWN') AS item,
    NULLIF(NULLIF(NULLIF(trim(quantity),''),'ERROR'),'UNKNOWN')::int AS quantity,
    NULLIF(NULLIF(NULLIF(trim(price_per_unit),''),'ERROR'),'UNKNOWN')::numeric(10,2) AS unit_price,
    NULLIF(NULLIF(NULLIF(trim(total_spent),''),'ERROR'),'UNKNOWN')::numeric(10,2) AS total_spent,
    NULLIF(NULLIF(NULLIF(trim(payment_method),''),'ERROR'),'UNKNOWN') AS payment_method,
    NULLIF(NULLIF(NULLIF(trim(location),''),'ERROR'),'UNKNOWN') AS location,
    NULLIF(NULLIF(NULLIF(trim(transaction_date),''),'ERROR'),'UNKNOWN')::date AS transaction_date
  FROM raw.cafe_sales
),
step_price AS (
  SELECT t.*,
    COALESCE(t.unit_price, m.unit_price,
             CASE WHEN t.quantity > 0 THEN t.total_spent / t.quantity END)::numeric(10,2) AS price_f
  FROM typed t LEFT JOIN cleaned.menu m ON t.item = m.item
),
step_qty AS (
  SELECT *,
    COALESCE(quantity,
      CASE WHEN price_f > 0 AND total_spent IS NOT NULL
            AND round(total_spent / price_f, 6) = round(total_spent / price_f)
           THEN round(total_spent / price_f)::int END) AS qty_f
  FROM step_price
),
step_final AS (
  SELECT s.*,
    COALESCE(s.total_spent, s.qty_f * s.price_f)::numeric(10,2) AS total_f,
    COALESCE(s.item, u.item) AS item_f
  FROM step_qty s
  LEFT JOIN (SELECT unit_price, min(item) AS item FROM cleaned.menu
             GROUP BY unit_price HAVING count(*) = 1) u
         ON s.price_f = u.unit_price
)
SELECT
  transaction_id,
  COALESCE(item_f, 'Non renseigné')         AS item,
  qty_f                                     AS quantity,
  price_f                                   AS unit_price,
  total_f                                   AS total_spent,
  COALESCE(payment_method, 'Non renseigné') AS payment_method,
  COALESCE(location, 'Non renseigné')       AS location,
  transaction_date
FROM step_final
WHERE qty_f IS NOT NULL AND price_f IS NOT NULL AND total_f IS NOT NULL;

-- Contrôle : nombre de lignes et chiffre d'affaires
SELECT count(*) AS nb, sum(total_spent) AS ca FROM cleaned.cafe_sales;

-- 3. COUCHE BUSINESS : modèle en étoile
CREATE TABLE business.dim_item AS
SELECT DISTINCT c.item AS item_name,
       COALESCE(m.category, 'Non renseigné') AS category
FROM cleaned.cafe_sales c
LEFT JOIN cleaned.menu m ON c.item = m.item;

CREATE TABLE business.dim_payment AS
SELECT DISTINCT payment_method FROM cleaned.cafe_sales;

CREATE TABLE business.dim_location AS
SELECT DISTINCT location FROM cleaned.cafe_sales;

CREATE TABLE business.dim_date AS
SELECT d::date                         AS full_date,
       EXTRACT(YEAR    FROM d)::int    AS year,
       EXTRACT(QUARTER FROM d)::int    AS quarter,
       EXTRACT(MONTH   FROM d)::int    AS month_number,
       to_char(d, 'FMMonth')           AS month_name,
       EXTRACT(ISODOW  FROM d)::int    AS day_of_week,
       to_char(d, 'FMDay')             AS day_name
FROM generate_series('2023-01-01'::date, '2023-12-31'::date, interval '1 day') AS d;

CREATE TABLE business.fact_sales AS
SELECT transaction_id, transaction_date, item, payment_method, location,
       quantity, unit_price, total_spent
FROM cleaned.cafe_sales;

-- Contrôle final des volumes
SELECT 'fact_sales' AS table_name, count(*) AS nb FROM business.fact_sales
UNION ALL SELECT 'dim_item', count(*) FROM business.dim_item
UNION ALL SELECT 'dim_payment', count(*) FROM business.dim_payment
UNION ALL SELECT 'dim_location', count(*) FROM business.dim_location
UNION ALL SELECT 'dim_date', count(*) FROM business.dim_date;
