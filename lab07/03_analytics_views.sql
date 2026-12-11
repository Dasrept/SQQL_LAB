-- Лабораторная работа № 7. Представления типовых отчётов площадки.
SET search_path TO marketplace, public;

CREATE OR REPLACE VIEW v_product_catalog AS
SELECT
    p.id AS product_id,
    p.title AS product_name,
    c.name AS category_name,
    s.store_name AS seller_name,
    p.price,
    p.rating,
    p.attributes,
    p.is_active
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
JOIN sellers AS s ON s.id = p.seller_id;

CREATE OR REPLACE VIEW v_category_statistics AS
SELECT
    c.id AS category_id,
    c.name AS category_name,
    COUNT(p.id) AS products_count,
    ROUND(AVG(p.price), 2) AS average_price,
    ROUND(AVG(p.rating), 2) AS average_rating
FROM categories AS c
LEFT JOIN products AS p ON p.category_id = c.id
GROUP BY c.id, c.name;

CREATE OR REPLACE VIEW v_seller_revenue AS
SELECT
    s.id AS seller_id,
    s.store_name,
    COALESCE(
        SUM(oi.quantity * oi.unit_price) FILTER (WHERE o.id IS NOT NULL),
        0
    )::numeric(14, 2) AS revenue
FROM sellers AS s
LEFT JOIN products AS p ON p.seller_id = s.id
LEFT JOIN order_items AS oi ON oi.product_id = p.id
LEFT JOIN orders AS o
    ON o.id = oi.order_id
   AND o.status IN ('paid', 'processing', 'shipped', 'delivered')
GROUP BY s.id, s.store_name;

CREATE OR REPLACE VIEW v_inventory_movement_summary AS
SELECT
    p.id AS product_id,
    p.title AS product_name,
    COALESCE(SUM(m.quantity) FILTER (WHERE m.movement_type = 'received'), 0) AS received_qty,
    COALESCE(SUM(m.quantity) FILTER (WHERE m.movement_type = 'shipped'), 0) AS shipped_qty,
    st.quantity AS remaining_qty
FROM products AS p
JOIN stock AS st ON st.product_id = p.id
LEFT JOIN stock_movements AS m ON m.product_id = p.id
GROUP BY p.id, p.title, st.quantity;

CREATE OR REPLACE VIEW v_inventory_by_seller AS
SELECT
    s.id AS seller_id,
    s.store_name,
    COUNT(p.id) AS products_count,
    COALESCE(SUM(inv.received_qty), 0) AS received_qty,
    COALESCE(SUM(inv.shipped_qty), 0) AS shipped_qty,
    COALESCE(SUM(inv.remaining_qty), 0) AS remaining_qty
FROM sellers AS s
LEFT JOIN products AS p ON p.seller_id = s.id
LEFT JOIN v_inventory_movement_summary AS inv ON inv.product_id = p.id
GROUP BY s.id, s.store_name;

CREATE OR REPLACE VIEW v_daily_revenue AS
SELECT
    o.created_at::date AS sales_day,
    SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
GROUP BY o.created_at::date;

-- Примеры использования отчётных представлений.
SELECT * FROM v_category_statistics ORDER BY products_count DESC, category_name;
SELECT * FROM v_seller_revenue ORDER BY revenue DESC LIMIT 20;
SELECT * FROM v_inventory_by_seller ORDER BY remaining_qty DESC LIMIT 20;
SELECT * FROM v_daily_revenue ORDER BY sales_day;
