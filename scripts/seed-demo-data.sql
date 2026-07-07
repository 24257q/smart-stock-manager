-- Demo seed data for Smart Stock Manager (company_id = 1)
-- Run: docker exec -i stockmanager-postgres psql -U stockmanager -d stockmanager -f - < scripts/seed-demo-data.sql

BEGIN;

-- Categories
INSERT INTO categories (company_id, name, description, created_at, updated_at)
SELECT 1, v.name, v.description, NOW(), NOW()
FROM (VALUES
  ('Electronics', 'Devices, cables and accessories'),
  ('Food & Beverages', 'Consumable food products'),
  ('Office Supplies', 'Stationery and office equipment'),
  ('Clothing', 'Apparel and textiles'),
  ('Health & Beauty', 'Personal care products')
) AS v(name, description)
WHERE NOT EXISTS (
  SELECT 1 FROM categories c WHERE c.company_id = 1 AND lower(c.name) = lower(v.name)
);

-- Products
INSERT INTO products (company_id, category_id, name, reference, barcode, price, min_threshold, unit, description, active, created_at, updated_at)
SELECT 1,
       (SELECT id FROM categories WHERE company_id = 1 AND name = v.category LIMIT 1),
       v.name, v.reference, v.barcode, v.price, v.min_threshold, v.unit, v.description, true, NOW(), NOW()
FROM (VALUES
  ('Electronics', 'USB-C Cable 2m', 'DEMO-USB-2M', '8901001001001', 12.99, 20, 'UNIT', 'Fast charging cable'),
  ('Electronics', 'Wireless Mouse', 'DEMO-MOUSE-01', '8901001001002', 24.50, 15, 'UNIT', 'Ergonomic mouse'),
  ('Electronics', 'Bluetooth Headset', 'DEMO-BT-HEAD', '8901001001003', 59.00, 10, 'UNIT', 'Noise cancelling headset'),
  ('Electronics', 'HDMI Adapter', 'DEMO-HDMI-AD', '8901001001004', 18.75, 12, 'UNIT', 'USB-C to HDMI'),
  ('Food & Beverages', 'Organic Rice 5kg', 'DEMO-RICE-5K', '8902002002001', 8.50, 30, 'BAG', 'Premium basmati rice'),
  ('Food & Beverages', 'Olive Oil 1L', 'DEMO-OIL-1L', '8902002002002', 11.20, 25, 'BOTTLE', 'Extra virgin olive oil'),
  ('Food & Beverages', 'Instant Coffee 200g', 'DEMO-COFFEE', '8902002002003', 6.80, 40, 'JAR', 'Arabica blend'),
  ('Office Supplies', 'A4 Paper Ream', 'DEMO-PAPER-A4', '8903003003001', 4.25, 50, 'REAM', '500 sheets'),
  ('Office Supplies', 'Ballpoint Pen Box', 'DEMO-PEN-BOX', '8903003003002', 3.10, 60, 'BOX', '50 pens per box'),
  ('Office Supplies', 'Stapler Heavy Duty', 'DEMO-STAPLER', '8903003003003', 9.90, 8, 'UNIT', 'Metal stapler'),
  ('Clothing', 'Cotton T-Shirt L', 'DEMO-TSHIRT-L', '8904004004001', 14.00, 20, 'UNIT', 'Unisex cotton tee'),
  ('Clothing', 'Denim Jeans 32', 'DEMO-JEANS-32', '8904004004002', 39.99, 12, 'UNIT', 'Slim fit jeans'),
  ('Health & Beauty', 'Hand Sanitizer 500ml', 'DEMO-SANITIZER', '8905005005001', 5.50, 35, 'BOTTLE', '70% alcohol'),
  ('Health & Beauty', 'Shampoo 400ml', 'DEMO-SHAMPOO', '8905005005002', 7.25, 28, 'BOTTLE', 'Daily care shampoo'),
  ('Health & Beauty', 'Toothpaste 100ml', 'DEMO-PASTE', '8905005005003', 3.75, 45, 'TUBE', 'Fluoride toothpaste')
) AS v(category, name, reference, barcode, price, min_threshold, unit, description)
WHERE NOT EXISTS (
  SELECT 1 FROM products p WHERE p.company_id = 1 AND p.reference = v.reference
);

-- Warehouse (if not exists)
INSERT INTO warehouses (company_id, name, location, active, created_at, updated_at)
SELECT 1, 'Main Depot', '100 Industrial Park, Casablanca', true, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM warehouses w WHERE w.company_id = 1 AND w.name = 'Main Depot');

INSERT INTO warehouses (company_id, name, location, active, created_at, updated_at)
SELECT 1, 'East Hub', '45 Logistics Avenue, Rabat', true, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM warehouses w WHERE w.company_id = 1 AND w.name = 'East Hub');

-- Initial stock levels for demo products
INSERT INTO stocks (company_id, product_id, warehouse_id, quantity, created_at, updated_at)
SELECT 1, p.id, w.id, s.qty, NOW(), NOW()
FROM products p
JOIN warehouses w ON w.company_id = 1
JOIN LATERAL (
  SELECT CASE
    WHEN w.name = 'Main Depot' THEN 80 + (p.id % 7) * 15
    ELSE 40 + (p.id % 5) * 10
  END AS qty
) s ON true
WHERE p.company_id = 1
  AND p.reference LIKE 'DEMO-%'
  AND w.name IN ('Main Depot', 'East Hub', 'sidi', 'med')
ON CONFLICT (product_id, warehouse_id) DO UPDATE
SET quantity = GREATEST(stocks.quantity, EXCLUDED.quantity),
    updated_at = NOW();

-- Historical OUT movements (90 days) for ML forecasting
INSERT INTO stock_movements (
  company_id, product_id, source_warehouse_id, destination_warehouse_id,
  user_id, type, quantity, previous_quantity, new_quantity, reason, created_at
)
SELECT
  1,
  p.id,
  w.id,
  NULL,
  2,
  'OUT'::movement_type,
  qty,
  prev_qty,
  prev_qty - qty,
  'Demo seed sale',
  ts
FROM products p
CROSS JOIN warehouses w
CROSS JOIN generate_series(
  CURRENT_DATE - INTERVAL '89 days',
  CURRENT_DATE - INTERVAL '1 day',
  INTERVAL '1 day'
) AS gs(ts)
CROSS JOIN LATERAL (
  SELECT
    CASE
      WHEN extract(dow FROM gs.ts) IN (0, 6) THEN 0
      ELSE 1 + ((p.id + w.id + extract(day FROM gs.ts)::int) % 5)
    END AS qty,
    120 + ((p.id + w.id) % 20) * 5 AS prev_qty
) AS m
WHERE p.company_id = 1
  AND p.reference LIKE 'DEMO-%'
  AND w.company_id = 1
  AND w.name IN ('Main Depot', 'East Hub', 'sidi', 'med')
  AND m.qty > 0
  AND NOT EXISTS (
    SELECT 1 FROM stock_movements sm
    WHERE sm.company_id = 1
      AND sm.product_id = p.id
      AND sm.source_warehouse_id = w.id
      AND sm.type = 'OUT'
      AND sm.reason = 'Demo seed sale'
      AND sm.created_at::date = gs.ts::date
  );

-- Historical IN movements (restocking every 2 weeks)
INSERT INTO stock_movements (
  company_id, product_id, source_warehouse_id, destination_warehouse_id,
  user_id, type, quantity, previous_quantity, new_quantity, reason, created_at
)
SELECT
  1,
  p.id,
  NULL,
  w.id,
  2,
  'IN'::movement_type,
  50 + (p.id % 10) * 5,
  60,
  60 + 50 + (p.id % 10) * 5,
  'Demo seed restock',
  gs.ts
FROM products p
CROSS JOIN warehouses w
CROSS JOIN generate_series(
  CURRENT_DATE - INTERVAL '84 days',
  CURRENT_DATE,
  INTERVAL '14 days'
) AS gs(ts)
WHERE p.company_id = 1
  AND p.reference LIKE 'DEMO-%'
  AND w.company_id = 1
  AND w.name IN ('Main Depot', 'East Hub')
  AND NOT EXISTS (
    SELECT 1 FROM stock_movements sm
    WHERE sm.company_id = 1
      AND sm.product_id = p.id
      AND sm.destination_warehouse_id = w.id
      AND sm.type = 'IN'
      AND sm.reason = 'Demo seed restock'
      AND sm.created_at::date = gs.ts::date
  );

-- Mark stale read alerts as dismissed and sync notifications
UPDATE alerts
SET dismissed = true
WHERE company_id = 1
  AND read = true
  AND dismissed = false
  AND created_at < NOW() - INTERVAL '1 day';

UPDATE notifications n
SET dismissed = true, read = true
FROM alerts a
WHERE n.entity_type = 'Alert'
  AND n.entity_id = a.id
  AND a.dismissed = true
  AND n.dismissed = false;

COMMIT;
