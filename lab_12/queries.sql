INSERT INTO item_categories (name)
VALUES ('Музыкальные инструменты')
RETURNING id, name;


INSERT INTO pledged_items (
    name,
    category_id,
    contract_id,
    appraised_value,
    status
)
SELECT
    'Электрогитара Yamaha',
    id,
    1,
    28000,
    'stored'
FROM item_categories
WHERE name = 'Музыкальные инструменты'
RETURNING id, name, category_id, contract_id, appraised_value, status;


UPDATE pledged_items
SET appraised_value = 30000
WHERE name = 'Электрогитара Yamaha'
RETURNING id, name, appraised_value;


UPDATE pledged_items
SET status = 'forfeited'
WHERE name = 'Электрогитара Yamaha'
  AND appraised_value > (
      SELECT AVG(appraised_value)
      FROM pledged_items
  )
RETURNING id, name, appraised_value, status;


DELETE FROM pledged_items
WHERE name = 'Электрогитара Yamaha'
RETURNING id, name, appraised_value, status;


DELETE FROM item_categories
WHERE name = 'Музыкальные инструменты'
  AND NOT EXISTS (
      SELECT 1
      FROM pledged_items
      WHERE pledged_items.category_id = item_categories.id
  )
RETURNING id, name;
