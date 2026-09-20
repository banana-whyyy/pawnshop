BEGIN;

-- Добавление платежей по договорам залога.
INSERT INTO payments (
    contract_id,
    amount,
    payment_type,
    payment_date
)
VALUES
    (1, 12500.00, 'interest', '2026-09-15 12:00:00+03'),
    (1, 20000.00, 'principal', '2026-09-18 14:30:00+03'),
    (2, 50000.00, 'full_repayment', '2026-07-25 11:00:00+03'),
    (3, 3000.00, 'interest', '2026-06-20 16:00:00+03');

-- Добавление продажи залогового предмета.
INSERT INTO sales (
    pledged_item_id,
    employee_id,
    branch_id,
    sale_price,
    sale_date
)
VALUES (
    5,
    1,
    1,
    9500.00,
    '2026-08-10 13:00:00+03'
);

COMMIT;
