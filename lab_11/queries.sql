SELECT id, name, appraised_value
FROM pledged_items
WHERE appraised_value > (
    SELECT AVG(appraised_value)
    FROM pledged_items
)
ORDER BY appraised_value DESC;


SELECT id, name, appraised_value
FROM pledged_items
WHERE appraised_value = (
    SELECT MAX(appraised_value)
    FROM pledged_items
);


SELECT id, name, appraised_value
FROM pledged_items
WHERE category_id IN (
    SELECT id
    FROM item_categories
    WHERE name = 'Электроника'
)
ORDER BY appraised_value DESC;


SELECT id, full_name, phone
FROM clients
WHERE EXISTS (
    SELECT 1
    FROM pledge_contracts
    WHERE pledge_contracts.client_id = clients.id
);


SELECT id, name, appraised_value
FROM pledged_items
WHERE NOT EXISTS (
    SELECT 1
    FROM sales
    WHERE sales.pledged_item_id = pledged_items.id
)
ORDER BY id;
