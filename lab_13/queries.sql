-- Добавление версии записи для оптимистической блокировки
ALTER TABLE pledged_items
ADD COLUMN version integer NOT NULL DEFAULT 1;

ALTER TABLE pledged_items
ADD CONSTRAINT pledged_items_version_gte_1
CHECK (version >= 1);

-- Оптимистическое обновление с проверкой версии
UPDATE pledged_items
SET
    appraised_value = 31000,
    version = version + 1
WHERE id = 1
  AND version = 1
RETURNING
    id,
    name,
    appraised_value,
    version;

-- Попытка обновления с устаревшей версией
UPDATE pledged_items
SET
    appraised_value = 32000,
    version = version + 1
WHERE id = 1
  AND version = 1
RETURNING
    id,
    name,
    appraised_value,
    version;

-- Пессимистическая блокировка предмета
BEGIN;

SELECT
    id,
    name,
    appraised_value,
    version
FROM pledged_items
WHERE id = 1
FOR UPDATE;

UPDATE pledged_items
SET
    appraised_value = 31500,
    version = version + 1
WHERE id = 1;

-- Выполняется в другом подключении для проверки ожидания блокировки
BEGIN;

SET LOCAL lock_timeout = '5s';

UPDATE pledged_items
SET
    appraised_value = 32000,
    version = version + 1
WHERE id = 1;

-- Связанная операция продажи с последующим откатом
BEGIN;

UPDATE pledged_items
SET
    status = 'sold',
    version = version + 1
WHERE id = 1;

INSERT INTO sales (
    pledged_item_id,
    employee_id,
    branch_id,
    sale_price,
    sale_date
)
VALUES (
    1,
    1,
    1,
    35000,
    CURRENT_TIMESTAMP
);

ROLLBACK;

-- Связанная операция продажи с фиксацией
BEGIN;

UPDATE pledged_items
SET
    status = 'sold',
    version = version + 1
WHERE id = 1;

INSERT INTO sales (
    pledged_item_id,
    employee_id,
    branch_id,
    sale_price,
    sale_date
)
VALUES (
    1,
    1,
    1,
    35000,
    CURRENT_TIMESTAMP
);

COMMIT;

-- Процедура атомарной продажи заложенного предмета
CREATE OR REPLACE PROCEDURE sell_pledged_item(
    p_item_id integer,
    p_employee_id integer,
    p_branch_id integer,
    p_sale_price numeric
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status varchar;
BEGIN
    IF p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Sale price must be greater than zero';
    END IF;

    SELECT status
    INTO v_status
    FROM pledged_items
    WHERE id = p_item_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Pledged item with id % not found', p_item_id;
    END IF;

    IF v_status <> 'stored' THEN
        RAISE EXCEPTION
            'Pledged item with id % cannot be sold because its status is %',
            p_item_id,
            v_status;
    END IF;

    UPDATE pledged_items
    SET
        status = 'sold',
        version = version + 1
    WHERE id = p_item_id;

    INSERT INTO sales (
        pledged_item_id,
        employee_id,
        branch_id,
        sale_price,
        sale_date
    )
    VALUES (
        p_item_id,
        p_employee_id,
        p_branch_id,
        p_sale_price,
        CURRENT_TIMESTAMP
    );
END;
$$;

-- Проверка процедуры в общей транзакции
BEGIN;

CALL sell_pledged_item(2, 1, 1, 21000);

ROLLBACK;

-- Проверка вызова процедуры при блокировке записи выполняется в двух подключениях
BEGIN;

SELECT
    id,
    name,
    status,
    version
FROM pledged_items
WHERE id = 2
FOR UPDATE;

-- Выполняется в другом подключении
BEGIN;

SET LOCAL lock_timeout = '5s';

CALL sell_pledged_item(2, 1, 1, 21000);

