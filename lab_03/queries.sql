-- 1. Список заложенных предметов
CREATE VIEW pledged_items_list AS
SELECT
    id,
    name,
    appraised_value,
    status
FROM pledged_items;

SELECT *
FROM pledged_items_list
ORDER BY name, appraised_value;

-- 2. Предметы оценочной стоимостью до 20 000 рублей
CREATE VIEW pledged_items_under_20000 AS
SELECT
    id,
    name,
    appraised_value,
    status
FROM pledged_items
WHERE appraised_value <= 20000;

SELECT *
FROM pledged_items_under_20000
ORDER BY appraised_value;

-- 3. Предметы на хранении стоимостью от 15 000 до 30 000 рублей
CREATE VIEW stored_items_from_15000_to_30000 AS
SELECT
    id,
    name,
    appraised_value,
    status
FROM pledged_items
WHERE appraised_value BETWEEN 15000 AND 30000
  AND status = 'stored';

SELECT *
FROM stored_items_from_15000_to_30000
ORDER BY appraised_value;

-- 4. Поиск предметов по части названия
CREATE VIEW samsung_items AS
SELECT
    id,
    name,
    appraised_value,
    status
FROM pledged_items
WHERE name ILIKE '%Samsung%';

SELECT *
FROM samsung_items;

-- 5. Предметы и соответствующие им категории
CREATE VIEW pledged_item_details AS
SELECT
    pledged_items.id,
    pledged_items.name,
    item_categories.name category_name,
    pledged_items.appraised_value,
    pledged_items.status
FROM pledged_items
JOIN item_categories
    ON pledged_items.category_id = item_categories.id;

SELECT *
FROM pledged_item_details
ORDER BY category_name, name;

-- 6. Предметы категории «Электроника»
CREATE VIEW electronics_items AS
SELECT
    id,
    name,
    category_name,
    appraised_value,
    status
FROM pledged_item_details
WHERE category_name = 'Электроника';

SELECT *
FROM electronics_items
ORDER BY appraised_value DESC;

-- 7. Расчёт возможной суммы займа (70 % оценочной стоимости)
CREATE VIEW pledged_item_loan_values AS
SELECT
    id,
    name,
    appraised_value,
    ROUND(appraised_value * 0.70, 2) loan_amount,
    status
FROM pledged_items;

SELECT *
FROM pledged_item_loan_values
ORDER BY loan_amount DESC;

-- 8. Статистика по категориям
CREATE VIEW category_statistics AS
SELECT
    item_categories.id category_id,
    item_categories.name category_name,
    COUNT(pledged_items.id) item_count,
    COALESCE(SUM(pledged_items.appraised_value), 0) total_value,
    COALESCE(ROUND(AVG(pledged_items.appraised_value), 2), 0) average_value
FROM item_categories
LEFT JOIN pledged_items
    ON pledged_items.category_id = item_categories.id
GROUP BY
    item_categories.id,
    item_categories.name;

SELECT *
FROM category_statistics
ORDER BY total_value DESC;

-- 9. Статистика по статусам
CREATE VIEW status_statistics AS
SELECT
    status,
    COUNT(*) item_count,
    SUM(appraised_value) total_value,
    ROUND(AVG(appraised_value), 2) average_value
FROM pledged_items
GROUP BY status;

SELECT *
FROM status_statistics
ORDER BY item_count DESC, status;

-- 10. Параметризованный поиск предметов по статусу
CREATE FUNCTION find_items_by_status(p_status VARCHAR)
RETURNS TABLE (
    item_id INTEGER,
    item_name VARCHAR(150),
    appraised_value NUMERIC(12, 2),
    item_status VARCHAR(20)
)
LANGUAGE SQL
AS $$
    SELECT
        id,
        name,
        appraised_value,
        status
    FROM pledged_items
    WHERE status = p_status
    ORDER BY appraised_value DESC;
$$;

SELECT *
FROM find_items_by_status('stored');
