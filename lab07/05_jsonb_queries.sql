-- Лабораторная работа № 7. JSONB характеристики итогового проекта.
SET search_path TO marketplace, public;

-- -> возвращает JSONB, ->> возвращает текст.
SELECT
    product_id,
    product_name,
    attributes -> 'screen_inches' AS screen_inches_jsonb,
    attributes ->> 'color' AS color_text,
    attributes ->> 'ram_gb' AS ram_gb_text
FROM v_product_catalog
WHERE attributes ? 'screen_inches'
ORDER BY product_id
LIMIT 20;

-- Фильтр по цвету через containment.
SELECT product_id, product_name, category_name, attributes
FROM v_product_catalog
WHERE attributes @> '{"color": "black"}'::jsonb
ORDER BY product_id
LIMIT 20;

-- Поиск редкой метки, для которой подготовлен GIN план в скрипте 06.
SELECT product_id, product_name, attributes ->> 'lab6_probe' AS probe
FROM v_product_catalog
WHERE attributes @> '{"lab6_probe": "rare"}'::jsonb
ORDER BY product_id;
