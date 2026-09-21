-- Вывод полной информации о клиентах.
SELECT *
FROM clients;

-- Отбор заложенных предметов с оценочной стоимостью не менее 10000 рублей.
SELECT id, name, appraised_value
FROM pledged_items
WHERE appraised_value >= 10000;

-- Поиск клиента по части полного имени.
SELECT id, full_name, phone
FROM clients
WHERE full_name LIKE '%Иванов%';

-- Сортировка заложенных предметов по убыванию оценочной стоимости.
SELECT id, name, appraised_value
FROM pledged_items
ORDER BY appraised_value DESC;

-- Отбор заложенных предметов по диапазону оценочной стоимости.
SELECT id, name, appraised_value
FROM pledged_items
WHERE appraised_value >= 10000
    AND appraised_value <= 25000;

-- Получение предметов и сведений о связанных договорах залога.
SELECT
    pledged_items.name,
    pledged_items.appraised_value,
    pledge_contracts.id,
    pledge_contracts.status
FROM pledged_items
JOIN pledge_contracts
    ON pledged_items.contract_id = pledge_contracts.id;

-- Получение договоров залога и данных клиентов.
SELECT
    pledge_contracts.id,
    clients.full_name,
    pledge_contracts.loan_amount,
    pledge_contracts.status
FROM pledge_contracts
JOIN clients
    ON pledge_contracts.client_id = clients.id;

-- Получение платежей по договорам с сортировкой по дате.
SELECT
    pledge_contracts.id,
    payments.payment_type,
    payments.amount,
    payments.payment_date
FROM payments
JOIN pledge_contracts
    ON payments.contract_id = pledge_contracts.id
ORDER BY payments.payment_date;
