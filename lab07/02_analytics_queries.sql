-- Лабораторная работа № 7. Запросы разной сложности.
-- Запускать после 00_schema.sql и 01_seed_data.sql.

SET search_path TO marketplace, public;

-- 1. Многотабличная выборка: товар, категория, продавец и склад.
SELECT
    p.id AS product_id,
    p.title,
    c.name AS category_name,
    s.store_name,
    p.price,
    st.quantity AS stock_quantity
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
JOIN sellers AS s ON s.id = p.seller_id
JOIN stock AS st ON st.product_id = p.id
ORDER BY p.id
LIMIT 25;

-- 2. LEFT JOIN: активные товары без отзывов.
SELECT p.id, p.title, p.price
FROM products AS p
LEFT JOIN reviews AS r ON r.product_id = p.id
WHERE p.is_active = TRUE
  AND r.id IS NULL
ORDER BY p.id
LIMIT 25;

-- 3. Агрегирование: количество товаров и средняя цена категории.
SELECT
    c.id AS category_id,
    c.name AS category_name,
    COUNT(p.id) AS products_count,
    ROUND(AVG(p.price), 2) AS average_price
FROM categories AS c
LEFT JOIN products AS p ON p.category_id = c.id
GROUP BY c.id, c.name
ORDER BY products_count DESC, c.name;

-- 4. Выручка продавцов и HAVING для фильтрации результата группировки.
SELECT
    s.id AS seller_id,
    s.store_name,
    SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
FROM sellers AS s
JOIN products AS p ON p.seller_id = s.id
JOIN order_items AS oi ON oi.product_id = p.id
JOIN orders AS o ON o.id = oi.order_id
WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
GROUP BY s.id, s.store_name
HAVING SUM(oi.quantity * oi.unit_price) > 10000
ORDER BY revenue DESC, s.id;

-- 5. Скалярный подзапрос: товары дороже средней цены.
SELECT id, title, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC, id
LIMIT 25;

-- 6. IN и EXISTS: товары в дочерних категориях и продавцы с активным каталогом.
SELECT p.id, p.title, c.name AS category_name
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
WHERE p.category_id IN (
    SELECT id FROM categories WHERE parent_id IS NOT NULL
)
ORDER BY p.id
LIMIT 25;

SELECT s.id, s.store_name
FROM sellers AS s
WHERE EXISTS (
    SELECT 1
    FROM products AS p
    WHERE p.seller_id = s.id AND p.is_active = TRUE
)
ORDER BY s.id;

-- 7. CTE и оконная функция: доля продавца в общей выручке.
WITH seller_revenue AS (
    SELECT
        s.id AS seller_id,
        s.store_name,
        SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
    FROM sellers AS s
    JOIN products AS p ON p.seller_id = s.id
    JOIN order_items AS oi ON oi.product_id = p.id
    JOIN orders AS o ON o.id = oi.order_id
    WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
    GROUP BY s.id, s.store_name
)
SELECT
    seller_id,
    store_name,
    revenue,
    ROUND(100 * revenue / NULLIF(SUM(revenue) OVER (), 0), 2) AS total_revenue_share_percent
FROM seller_revenue
ORDER BY revenue DESC;

-- 8. Рекурсивный CTE строит путь по дереву категорий.
WITH RECURSIVE category_tree AS (
    SELECT id, parent_id, name, 0 AS depth, ARRAY[id] AS path
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT child.id, child.parent_id, child.name, parent.depth + 1, parent.path || child.id
    FROM categories AS child
    JOIN category_tree AS parent ON child.parent_id = parent.id
    WHERE NOT (child.id = ANY(parent.path))
)
SELECT id, parent_id, repeat('  ', depth) || name AS category_tree, depth
FROM category_tree
ORDER BY path;

-- 9. Топ-3 товаров по цене в каждой категории.
WITH ranked_products AS (
    SELECT
        c.name AS category_name,
        p.id,
        p.title,
        p.price,
        ROW_NUMBER() OVER (
            PARTITION BY p.category_id ORDER BY p.price DESC, p.id
        ) AS category_position
    FROM products AS p
    JOIN categories AS c ON c.id = p.category_id
)
SELECT category_name, id AS product_id, title, price, category_position
FROM ranked_products
WHERE category_position <= 3
ORDER BY category_name, category_position;

-- 10. Дневная выручка, накопительный итог и сравнение с предыдущим днём.
WITH daily_revenue AS (
    SELECT
        o.created_at::date AS sales_day,
        SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.id
    WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
    GROUP BY o.created_at::date
)
SELECT
    sales_day,
    revenue,
    SUM(revenue) OVER (
        ORDER BY sales_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )::numeric(14, 2) AS running_revenue,
    LAG(revenue) OVER (ORDER BY sales_day) AS previous_day_revenue,
    revenue - LAG(revenue) OVER (ORDER BY sales_day) AS change_from_previous_day
FROM daily_revenue
ORDER BY sales_day;
