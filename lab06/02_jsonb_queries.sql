-- Лабораторная работа № 6. JSONB: извлечение и поиск.
-- После подготовки структуры и данных в 00_schema_from_lab01.sql и 01_seed_data_from_lab02.sql.

SET search_path TO marketplace, public;

-- -> возвращает JSONB-значение, ->> возвращает текст.
SELECT
    p.id AS product_id,
    p.title,
    p.attributes -> 'screen_inches' AS screen_inches_jsonb,
    p.attributes ->> 'color' AS color_text,
    p.attributes -> 'ram_gb' AS ram_gb_jsonb
FROM products AS p
WHERE p.attributes ? 'screen_inches'
ORDER BY p.id
LIMIT 20;

-- Фильтр по наличию фрагмента JSONB через @>.
SELECT p.id, p.title, p.attributes
FROM products AS p
WHERE p.attributes @> '{"color": "black"}'::jsonb
ORDER BY p.id
LIMIT 20;

-- Разные поля в зависимости от категории: литералы, учебники и одежда.
SELECT c.name AS category_name, p.id, p.title, p.attributes
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
WHERE p.attributes ? 'pages'
   OR p.attributes ? 'size'
ORDER BY c.name, p.id
LIMIT 30;

-- Редкий маркер назначен детерминированно каждые 2 000 товаров;
-- он используется для замера селективного JSONB-поиска и GIN.
SELECT p.id, p.title, p.attributes ->> 'lab6_probe' AS probe
FROM products AS p
WHERE p.attributes @> '{"lab6_probe": "rare"}'::jsonb
ORDER BY p.id;
