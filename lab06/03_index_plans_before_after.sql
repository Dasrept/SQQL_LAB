-- Лабораторная работа № 6. Планы до и после добавления индексов.
-- Каждый EXPLAIN ANALYZE реально выполняет SELECT и выводит план, строки,
-- buffers и Execution Time в клиенте PostgreSQL.

SET search_path TO marketplace, public;

ANALYZE products;
ANALYZE order_items;
ANALYZE orders;

-- Запрос из задания по фильтрации товаров: до составного B-tree.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE category_id = 5
  AND price >= 1000
  AND price < 1100
ORDER BY price;

-- Фильтр по продавцу, активности и узкому диапазону цены: до индекса.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE seller_id = 25
  AND is_active = TRUE
  AND price >= 1000
  AND price < 1100
ORDER BY price;

-- Селективный поиск фрагмента JSONB до GIN.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title
FROM products
WHERE attributes @> '{"lab6_probe": "rare"}'::jsonb;

-- Подходящие структуры под конкретные условия и сортировку.
CREATE INDEX IF NOT EXISTS products_category_price_idx
    ON products (category_id, price);

CREATE INDEX IF NOT EXISTS products_active_seller_price_idx
    ON products (seller_id, price)
    WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS products_attributes_gin_idx
    ON products USING GIN (attributes);

ANALYZE products;

-- Те же SELECT после создания индексов: сравнить узлы сканирования и время.
EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE category_id = 5
  AND price >= 1000
  AND price < 1100
ORDER BY price;

EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title, price
FROM products
WHERE seller_id = 25
  AND is_active = TRUE
  AND price >= 1000
  AND price < 1100
ORDER BY price;

EXPLAIN (ANALYZE, BUFFERS, COSTS, SUMMARY)
SELECT id, title
FROM products
WHERE attributes @> '{"lab6_probe": "rare"}'::jsonb;
