-- Создание групповых ролей
CREATE ROLE pawnshop_readers NOLOGIN INHERIT;
CREATE ROLE pawnshop_operators NOLOGIN INHERIT;


-- Назначение прав группам
GRANT USAGE ON SCHEMA public TO pawnshop_readers, pawnshop_operators;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO pawnshop_readers;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO pawnshop_operators;

GRANT INSERT, UPDATE, DELETE
ON TABLE
    branches,
    clients,
    employees,
    item_categories,
    payments,
    pledge_contracts,
    pledged_items,
    sales
TO pawnshop_operators;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public
TO pawnshop_operators;


-- Создание пользователей
CREATE ROLE pawnshop_lab14_reader
LOGIN INHERIT PASSWORD 'Reader_14!';

CREATE ROLE pawnshop_lab14_operator
LOGIN INHERIT PASSWORD 'Operator_14!';

CREATE ROLE pawnshop_lab14_specialist
LOGIN INHERIT PASSWORD 'Specialist_14!';


-- Назначение членства в группах
GRANT pawnshop_readers TO pawnshop_lab14_reader;
GRANT pawnshop_operators TO pawnshop_lab14_operator;
GRANT pawnshop_readers TO pawnshop_lab14_specialist;


-- Назначение личного права на изменение статуса договора
GRANT UPDATE (status)
ON TABLE pledge_contracts
TO pawnshop_lab14_specialist;


-- Проверка разрешенного изменения
SET ROLE pawnshop_lab14_specialist;

UPDATE pledge_contracts
SET status = status
WHERE id = (
    SELECT MIN(id)
    FROM pledge_contracts
);

RESET ROLE;


-- Проверка запрещенного изменения
SET ROLE pawnshop_lab14_specialist;

UPDATE pledge_contracts
SET loan_amount = loan_amount
WHERE id = (
    SELECT MIN(id)
    FROM pledge_contracts
);

RESET ROLE;


-- Проверка чтения данных пользователем группы читателей
SET ROLE pawnshop_lab14_reader;

SELECT
    current_role,
    id,
    name,
    appraised_value,
    status
FROM pledged_items
ORDER BY id
LIMIT 5;

RESET ROLE;


-- Проверка изменения данных пользователем группы операторов
SET ROLE pawnshop_lab14_operator;

UPDATE pledged_items
SET status = status,
    version = version
WHERE id = (
    SELECT MIN(id)
    FROM pledged_items
);

RESET ROLE;


-- Исключение оператора из группы
REVOKE pawnshop_operators FROM pawnshop_lab14_operator;


-- Проверка потери унаследованного права
SET ROLE pawnshop_lab14_operator;

UPDATE pledged_items
SET status = status
WHERE id = (
    SELECT MIN(id)
    FROM pledged_items
);

RESET ROLE;


-- Явное назначение права подключения группам
DO $$
BEGIN
    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO pawnshop_readers, pawnshop_operators',
        current_database()
    );
END
$$;


-- Отзыв стандартных разрешений PUBLIC
DO $$
BEGIN
    EXECUTE format(
        'REVOKE CONNECT ON DATABASE %I FROM PUBLIC',
        current_database()
    );
END
$$;

REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;


-- Проверка зависимости перед удалением специалиста
DROP ROLE pawnshop_lab14_specialist;


-- Удаление личного права, членства и учетной записи
REVOKE UPDATE (status)
ON TABLE pledge_contracts
FROM pawnshop_lab14_specialist;

REVOKE pawnshop_readers FROM pawnshop_lab14_specialist;
DROP ROLE pawnshop_lab14_specialist;


-- Восстановление учетной записи
CREATE ROLE pawnshop_lab14_specialist
LOGIN INHERIT PASSWORD 'Specialist_14!';


-- Повторное назначение прав восстановленной записи
GRANT pawnshop_readers TO pawnshop_lab14_specialist;

GRANT UPDATE (status)
ON TABLE pledge_contracts
TO pawnshop_lab14_specialist;


-- Проверка способа защиты паролей
SHOW password_encryption;


-- Подключение средств шифрования
CREATE EXTENSION IF NOT EXISTS pgcrypto;


-- Шифрование и расшифровка учебного паспортного номера
WITH encrypted_data AS (
    SELECT pgp_sym_encrypt(
        '4510 123456',
        'lab14_demo_key'
    ) encrypted_value
)
SELECT
    LEFT(encode(encrypted_value, 'hex'), 60) || '...' encrypted_value,
    pgp_sym_decrypt(
        encrypted_value,
        'lab14_demo_key'
    ) decrypted_value
FROM encrypted_data;
