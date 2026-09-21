-- Подсчёт количества заложенных предметов.
SELECT COUNT(*)
FROM pledged_items;

-- Вычисление общей суммы платежей.
SELECT SUM(amount)
FROM payments;

-- Вычисление средней оценочной стоимости предметов.
SELECT ROUND(AVG(appraised_value), 2)
FROM pledged_items;

-- Определение минимальной и максимальной оценочной стоимости предметов.
SELECT
    MIN(appraised_value),
    MAX(appraised_value)
FROM pledged_items;

-- Подсчёт предметов по статусам договоров залога.
SELECT
    pledge_contracts.status,
    COUNT(*)
FROM pledge_contracts
JOIN pledged_items
    ON pledge_contracts.id = pledged_items.contract_id
GROUP BY pledge_contracts.status
ORDER BY pledge_contracts.status;

-- Подсчёт количества и общей суммы платежей по типам.
SELECT
    payment_type,
    COUNT(*),
    SUM(amount)
FROM payments
GROUP BY payment_type
ORDER BY payment_type;

-- Отбор договоров, к которым относится больше двух предметов.
SELECT
    pledge_contracts.id,
    pledge_contracts.status,
    COUNT(*)
FROM pledge_contracts
JOIN pledged_items
    ON pledge_contracts.id = pledged_items.contract_id
GROUP BY pledge_contracts.id, pledge_contracts.status
HAVING COUNT(*) > 2;
