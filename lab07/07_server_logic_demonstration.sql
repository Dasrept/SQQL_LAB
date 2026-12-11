-- Демонстрация функции заказа, функции выручки и триггеров.
-- Запускать после файлов 00–06.

SET search_path TO marketplace, public;

-- Успешная покупка: заказ и склад фиксируются атомарно.
BEGIN;
SELECT place_order(101, 2000, 1) AS created_order_id;
COMMIT;

SELECT
    o.id AS order_id,
    oi.product_id,
    oi.quantity,
    oi.unit_price,
    o.total_amount,
    st.quantity AS stock_after_order
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.id
JOIN stock AS st ON st.product_id = oi.product_id
WHERE o.id = (SELECT MAX(id) FROM orders);

-- Сводная функция возвращает выручку продавца за период.
SELECT seller_revenue_for_period(
    1,
    TIMESTAMPTZ '2000-01-01 00:00:00+00',
    TIMESTAMPTZ '2100-01-01 00:00:00+00'
) AS seller_revenue;

-- Изменение цены записывается триггером в журнал.
UPDATE products SET price = price + 1.00 WHERE id = 1500;
SELECT product_id, old_price, new_price, changed_at, changed_by
FROM product_price_audit
WHERE product_id = 1500
ORDER BY id DESC
LIMIT 1;

-- Добавление или обновление отзыва автоматически пересчитывает рейтинг.
INSERT INTO reviews (user_id, product_id, score, comment)
VALUES (101, 1500, 5, 'Проверка триггера итогового проекта')
ON CONFLICT (user_id, product_id)
DO UPDATE SET score = EXCLUDED.score,
              comment = EXCLUDED.comment;

SELECT id AS product_id, rating AS stored_rating
FROM products
WHERE id = 1500;
