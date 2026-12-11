-- Лабораторная работа № 6. Цена двух дополнительных индексов при вставке.
-- Запускайте в отдельном соединении: таблицы TEMP живут только в нём.

CREATE TEMP TABLE lab6_insert_without_indexes (
    product_id BIGINT,
    seller_id  INTEGER,
    attributes JSONB
);

CREATE TEMP TABLE lab6_insert_with_indexes (
    product_id BIGINT,
    seller_id  INTEGER,
    attributes JSONB
);

CREATE INDEX lab6_insert_btree_idx
    ON lab6_insert_with_indexes (seller_id, product_id);

CREATE INDEX lab6_insert_gin_idx
    ON lab6_insert_with_indexes USING GIN (attributes);

-- Одинаковые 20 000 значений; у обоих измерений одинаковая схема столбцов.
EXPLAIN (ANALYZE, BUFFERS, SUMMARY)
INSERT INTO lab6_insert_without_indexes (product_id, seller_id, attributes)
SELECT
    g,
    1 + (g % 100)::integer,
    jsonb_build_object(
        'color', (ARRAY['black', 'white', 'blue', 'green', 'red'])[(g % 5)::integer + 1],
        'batch', g / 1000,
        'model', 'bench-' || g
    )
FROM generate_series(1, 20000) AS g;

EXPLAIN (ANALYZE, BUFFERS, SUMMARY)
INSERT INTO lab6_insert_with_indexes (product_id, seller_id, attributes)
SELECT
    g,
    1 + (g % 100)::integer,
    jsonb_build_object(
        'color', (ARRAY['black', 'white', 'blue', 'green', 'red'])[(g % 5)::integer + 1],
        'batch', g / 1000,
        'model', 'bench-' || g
    )
FROM generate_series(1, 20000) AS g;

SELECT 'without indexes' AS table_name, COUNT(*) AS inserted_rows
FROM lab6_insert_without_indexes
UNION ALL
SELECT 'with B-tree and GIN', COUNT(*)
FROM lab6_insert_with_indexes;
