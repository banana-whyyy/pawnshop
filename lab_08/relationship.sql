BEGIN;

-- Внешний ключ employees.branch_id -> branches.id.
ALTER TABLE employees
ADD CONSTRAINT employees_branch_fk
FOREIGN KEY (branch_id)
REFERENCES branches(id)
ON DELETE RESTRICT;

-- Внешний ключ pledge_contracts.client_id -> clients.id.
ALTER TABLE pledge_contracts
ADD CONSTRAINT pledge_contracts_client_fk
FOREIGN KEY (client_id)
REFERENCES clients(id)
ON DELETE RESTRICT;

-- Внешний ключ pledge_contracts.employee_id -> employees.id.
ALTER TABLE pledge_contracts
ADD CONSTRAINT pledge_contracts_employee_fk
FOREIGN KEY (employee_id)
REFERENCES employees(id)
ON DELETE RESTRICT;

-- Внешний ключ pledge_contracts.branch_id -> branches.id.
ALTER TABLE pledge_contracts
ADD CONSTRAINT pledge_contracts_branch_fk
FOREIGN KEY (branch_id)
REFERENCES branches(id)
ON DELETE RESTRICT;

-- Внешний ключ pledged_items.contract_id -> pledge_contracts.id.
ALTER TABLE pledged_items
ADD CONSTRAINT pledged_items_contract_fk
FOREIGN KEY (contract_id)
REFERENCES pledge_contracts(id)
ON DELETE RESTRICT;

-- Внешний ключ payments.contract_id -> pledge_contracts.id.
ALTER TABLE payments
ADD CONSTRAINT payments_contract_fk
FOREIGN KEY (contract_id)
REFERENCES pledge_contracts(id)
ON DELETE RESTRICT;

-- Внешний ключ sales.pledged_item_id -> pledged_items.id.
ALTER TABLE sales
ADD CONSTRAINT sales_item_fk
FOREIGN KEY (pledged_item_id)
REFERENCES pledged_items(id)
ON DELETE RESTRICT;

-- Внешний ключ sales.employee_id -> employees.id.
ALTER TABLE sales
ADD CONSTRAINT sales_employee_fk
FOREIGN KEY (employee_id)
REFERENCES employees(id)
ON DELETE RESTRICT;

-- Внешний ключ sales.branch_id -> branches.id.
ALTER TABLE sales
ADD CONSTRAINT sales_branch_fk
FOREIGN KEY (branch_id)
REFERENCES branches(id)
ON DELETE RESTRICT;

COMMIT;
