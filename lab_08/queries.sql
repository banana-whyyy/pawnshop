-- Получение проданных предметов и данных об их продаже.
SELECT
    pledged_items.name,
    pledged_items.status,
    sales.sale_price,
    sales.sale_date
FROM sales
JOIN pledged_items
    ON sales.pledged_item_id = pledged_items.id;
