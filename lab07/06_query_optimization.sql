-- Лабораторная работа № 7. Анализ планов до/после пользовательских индексов.
SET search_path TO marketplace, public;

ANALYZE products;
ANALYZE orders;
ANALYZE order_items;

-- До составного индекса по категории и цене.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE category_id = 5 AND price >= 1000 AND price < 1100
ORDER BY price;

-- До частичного индекса по активным товарам продавца.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE seller_id = 25
  AND is_active = TRUE
  AND price >= 1000 AND price < 1100
ORDER BY price;

-- До GIN по JSONB.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title
FROM products
WHERE attributes @> '{"lab6_probe": "rare"}'::jsonb;

CREATE INDEX IF NOT EXISTS products_category_price_idx
    ON products (category_id, price);

CREATE INDEX IF NOT EXISTS products_active_seller_price_idx
    ON products (seller_id, price)
    WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS products_attributes_gin_idx
    ON products USING GIN (attributes);

ANALYZE products;

-- Те же запросы после индексации.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE category_id = 5 AND price >= 1000 AND price < 1100
ORDER BY price;

EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE seller_id = 25
  AND is_active = TRUE
  AND price >= 1000 AND price < 1100
ORDER BY price;

EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title
FROM products
WHERE attributes @> '{"lab6_probe": "rare"}'::jsonb;
