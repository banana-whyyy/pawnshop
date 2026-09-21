--
-- PostgreSQL database dump
--

\restrict ayWZY2k3zyfvNuSOcPQhvT9rDNxTGeOy7QLmJEScI8ie507fwCneMctBlSKzZ3Q

-- Dumped from database version 18.1
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

ALTER TABLE IF EXISTS ONLY public.sales DROP CONSTRAINT IF EXISTS sales_item_fk;
ALTER TABLE IF EXISTS ONLY public.sales DROP CONSTRAINT IF EXISTS sales_employee_fk;
ALTER TABLE IF EXISTS ONLY public.sales DROP CONSTRAINT IF EXISTS sales_branch_fk;
ALTER TABLE IF EXISTS ONLY public.pledged_items DROP CONSTRAINT IF EXISTS pledged_items_contract_fk;
ALTER TABLE IF EXISTS ONLY public.pledged_items DROP CONSTRAINT IF EXISTS pledged_items_category_id_fkey;
ALTER TABLE IF EXISTS ONLY public.pledge_contracts DROP CONSTRAINT IF EXISTS pledge_contracts_employee_fk;
ALTER TABLE IF EXISTS ONLY public.pledge_contracts DROP CONSTRAINT IF EXISTS pledge_contracts_client_fk;
ALTER TABLE IF EXISTS ONLY public.pledge_contracts DROP CONSTRAINT IF EXISTS pledge_contracts_branch_fk;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_contract_fk;
ALTER TABLE IF EXISTS ONLY public.employees DROP CONSTRAINT IF EXISTS employees_branch_fk;
ALTER TABLE IF EXISTS ONLY public.sales DROP CONSTRAINT IF EXISTS sales_pledged_item_id_key;
ALTER TABLE IF EXISTS ONLY public.sales DROP CONSTRAINT IF EXISTS sales_pkey;
ALTER TABLE IF EXISTS ONLY public.pledged_items DROP CONSTRAINT IF EXISTS pledged_items_pkey;
ALTER TABLE IF EXISTS ONLY public.pledge_contracts DROP CONSTRAINT IF EXISTS pledge_contracts_pkey;
ALTER TABLE IF EXISTS ONLY public.payments DROP CONSTRAINT IF EXISTS payments_pkey;
ALTER TABLE IF EXISTS ONLY public.item_categories DROP CONSTRAINT IF EXISTS item_categories_pkey;
ALTER TABLE IF EXISTS ONLY public.item_categories DROP CONSTRAINT IF EXISTS item_categories_name_key;
ALTER TABLE IF EXISTS ONLY public.employees DROP CONSTRAINT IF EXISTS employees_pkey;
ALTER TABLE IF EXISTS ONLY public.clients DROP CONSTRAINT IF EXISTS clients_pkey;
ALTER TABLE IF EXISTS ONLY public.clients DROP CONSTRAINT IF EXISTS clients_passport_number_key;
ALTER TABLE IF EXISTS ONLY public.branches DROP CONSTRAINT IF EXISTS branches_pkey;
ALTER TABLE IF EXISTS ONLY public.branches DROP CONSTRAINT IF EXISTS branches_name_key;
DROP VIEW IF EXISTS public.stored_items_from_15000_to_30000;
DROP VIEW IF EXISTS public.status_statistics;
DROP VIEW IF EXISTS public.samsung_items;
DROP TABLE IF EXISTS public.sales;
DROP VIEW IF EXISTS public.pledged_items_under_20000;
DROP VIEW IF EXISTS public.pledged_items_list;
DROP VIEW IF EXISTS public.pledged_item_loan_values;
DROP TABLE IF EXISTS public.pledge_contracts;
DROP TABLE IF EXISTS public.payments;
DROP TABLE IF EXISTS public.employees;
DROP VIEW IF EXISTS public.electronics_items;
DROP VIEW IF EXISTS public.pledged_item_details;
DROP TABLE IF EXISTS public.clients;
DROP VIEW IF EXISTS public.category_statistics;
DROP TABLE IF EXISTS public.pledged_items;
DROP TABLE IF EXISTS public.item_categories;
DROP TABLE IF EXISTS public.branches;
DROP PROCEDURE IF EXISTS public.sell_pledged_item(IN p_item_id integer, IN p_employee_id integer, IN p_branch_id integer, IN p_sale_price numeric);
DROP FUNCTION IF EXISTS public.find_items_by_status(p_status character varying);
DROP EXTENSION IF EXISTS pgcrypto;
--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: find_items_by_status(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.find_items_by_status(p_status character varying) RETURNS TABLE(item_id integer, item_name character varying, appraised_value numeric, item_status character varying)
    LANGUAGE sql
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


ALTER FUNCTION public.find_items_by_status(p_status character varying) OWNER TO postgres;

--
-- Name: sell_pledged_item(integer, integer, integer, numeric); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sell_pledged_item(IN p_item_id integer, IN p_employee_id integer, IN p_branch_id integer, IN p_sale_price numeric)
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


ALTER PROCEDURE public.sell_pledged_item(IN p_item_id integer, IN p_employee_id integer, IN p_branch_id integer, IN p_sale_price numeric) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: branches; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.branches (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    address character varying(255) NOT NULL,
    phone character varying(20) NOT NULL
);


ALTER TABLE public.branches OWNER TO postgres;

--
-- Name: branches_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.branches ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.branches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: item_categories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.item_categories (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    description text
);


ALTER TABLE public.item_categories OWNER TO postgres;

--
-- Name: pledged_items; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pledged_items (
    id integer NOT NULL,
    category_id integer NOT NULL,
    name character varying(150) NOT NULL,
    description text,
    appraised_value numeric(12,2) NOT NULL,
    status character varying(20) NOT NULL,
    contract_id integer NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    CONSTRAINT pledged_items_appraised_value_gt_0 CHECK ((appraised_value > (0)::numeric)),
    CONSTRAINT pledged_items_status_valid CHECK (((status)::text = ANY ((ARRAY['stored'::character varying, 'redeemed'::character varying, 'sold'::character varying, 'forfeited'::character varying])::text[]))),
    CONSTRAINT pledged_items_version_gte_1 CHECK ((version >= 1))
);


ALTER TABLE public.pledged_items OWNER TO postgres;

--
-- Name: category_statistics; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.category_statistics AS
 SELECT item_categories.id AS category_id,
    item_categories.name AS category_name,
    count(pledged_items.id) AS item_count,
    COALESCE(sum(pledged_items.appraised_value), (0)::numeric) AS total_value,
    COALESCE(round(avg(pledged_items.appraised_value), 2), (0)::numeric) AS average_value
   FROM (public.item_categories
     LEFT JOIN public.pledged_items ON ((pledged_items.category_id = item_categories.id)))
  GROUP BY item_categories.id, item_categories.name;


ALTER VIEW public.category_statistics OWNER TO postgres;

--
-- Name: clients; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clients (
    id integer NOT NULL,
    full_name character varying(150) NOT NULL,
    passport_number character varying(20) NOT NULL,
    phone character varying(20),
    birth_date date,
    registered_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.clients OWNER TO postgres;

--
-- Name: clients_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.clients ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.clients_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pledged_item_details; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.pledged_item_details AS
 SELECT pledged_items.id,
    pledged_items.name,
    item_categories.name AS category_name,
    pledged_items.appraised_value,
    pledged_items.status
   FROM (public.pledged_items
     JOIN public.item_categories ON ((pledged_items.category_id = item_categories.id)));


ALTER VIEW public.pledged_item_details OWNER TO postgres;

--
-- Name: electronics_items; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.electronics_items AS
 SELECT id,
    name,
    category_name,
    appraised_value,
    status
   FROM public.pledged_item_details
  WHERE ((category_name)::text = 'Электроника'::text);


ALTER VIEW public.electronics_items OWNER TO postgres;

--
-- Name: employees; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.employees (
    id integer NOT NULL,
    branch_id integer NOT NULL,
    full_name character varying(150) NOT NULL,
    "position" character varying(100) NOT NULL,
    phone character varying(20),
    hire_date date NOT NULL
);


ALTER TABLE public.employees OWNER TO postgres;

--
-- Name: employees_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.employees ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: item_categories_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.item_categories ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.item_categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: payments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.payments (
    id integer NOT NULL,
    contract_id integer NOT NULL,
    amount numeric(12,2) NOT NULL,
    payment_type character varying(30) NOT NULL,
    payment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT payments_type_check CHECK (((payment_type)::text = ANY ((ARRAY['interest'::character varying, 'principal'::character varying, 'full_repayment'::character varying, 'extension'::character varying])::text[])))
);


ALTER TABLE public.payments OWNER TO postgres;

--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.payments ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pledge_contracts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pledge_contracts (
    id integer NOT NULL,
    client_id integer NOT NULL,
    employee_id integer NOT NULL,
    branch_id integer NOT NULL,
    loan_amount numeric(12,2) NOT NULL,
    interest_rate numeric(5,2) NOT NULL,
    contract_date date DEFAULT CURRENT_DATE NOT NULL,
    due_date date NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    CONSTRAINT pledge_contracts_dates_check CHECK ((due_date > contract_date)),
    CONSTRAINT pledge_contracts_interest_rate_check CHECK ((interest_rate >= (0)::numeric)),
    CONSTRAINT pledge_contracts_loan_amount_check CHECK ((loan_amount > (0)::numeric)),
    CONSTRAINT pledge_contracts_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'redeemed'::character varying, 'overdue'::character varying, 'defaulted'::character varying, 'closed'::character varying])::text[])))
);


ALTER TABLE public.pledge_contracts OWNER TO postgres;

--
-- Name: pledge_contracts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.pledge_contracts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pledge_contracts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pledged_item_loan_values; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.pledged_item_loan_values AS
 SELECT id,
    name,
    appraised_value,
    round((appraised_value * 0.70), 2) AS loan_amount,
    status
   FROM public.pledged_items;


ALTER VIEW public.pledged_item_loan_values OWNER TO postgres;

--
-- Name: pledged_items_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.pledged_items ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.pledged_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pledged_items_list; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.pledged_items_list AS
 SELECT id,
    name,
    appraised_value,
    status
   FROM public.pledged_items;


ALTER VIEW public.pledged_items_list OWNER TO postgres;

--
-- Name: pledged_items_under_20000; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.pledged_items_under_20000 AS
 SELECT id,
    name,
    appraised_value,
    status
   FROM public.pledged_items
  WHERE (appraised_value <= (20000)::numeric);


ALTER VIEW public.pledged_items_under_20000 OWNER TO postgres;

--
-- Name: sales; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sales (
    id integer NOT NULL,
    pledged_item_id integer NOT NULL,
    employee_id integer NOT NULL,
    branch_id integer NOT NULL,
    sale_price numeric(12,2) NOT NULL,
    sale_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT sales_price_check CHECK ((sale_price > (0)::numeric))
);


ALTER TABLE public.sales OWNER TO postgres;

--
-- Name: sales_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.sales ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sales_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: samsung_items; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.samsung_items AS
 SELECT id,
    name,
    appraised_value,
    status
   FROM public.pledged_items
  WHERE ((name)::text ~~* '%Samsung%'::text);


ALTER VIEW public.samsung_items OWNER TO postgres;

--
-- Name: status_statistics; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.status_statistics AS
 SELECT status,
    count(*) AS item_count,
    sum(appraised_value) AS total_value,
    round(avg(appraised_value), 2) AS average_value
   FROM public.pledged_items
  GROUP BY status;


ALTER VIEW public.status_statistics OWNER TO postgres;

--
-- Name: stored_items_from_15000_to_30000; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.stored_items_from_15000_to_30000 AS
 SELECT id,
    name,
    appraised_value,
    status
   FROM public.pledged_items
  WHERE (((appraised_value >= (15000)::numeric) AND (appraised_value <= (30000)::numeric)) AND ((status)::text = 'stored'::text));


ALTER VIEW public.stored_items_from_15000_to_30000 OWNER TO postgres;

--
-- Data for Name: branches; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.branches (id, name, address, phone) FROM stdin;
1	Центральное отделение	г. Воронеж, ул. Ленина, д. 10	+7-473-100-10-10
\.


--
-- Data for Name: clients; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.clients (id, full_name, passport_number, phone, birth_date, registered_at) FROM stdin;
1	Иванов Иван Иванович	2001 123456	+7-900-100-20-30	1990-05-15	2026-09-20 21:46:24.208572+03
\.


--
-- Data for Name: employees; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.employees (id, branch_id, full_name, "position", phone, hire_date) FROM stdin;
1	1	Петров Пётр Сергеевич	Оценщик	+7-900-200-30-40	2024-02-01
\.


--
-- Data for Name: item_categories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.item_categories (id, name, description) FROM stdin;
1	Электроника	Ноутбуки, смартфоны и другая электронная техника
2	Ювелирные изделия	Изделия из драгоценных металлов
3	Бытовая техника	Техника для домашнего использования
4	Инструменты	Электрические и ручные инструменты
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.payments (id, contract_id, amount, payment_type, payment_date) FROM stdin;
1	1	12500.00	interest	2026-09-15 12:00:00+03
2	1	20000.00	principal	2026-09-18 14:30:00+03
3	2	50000.00	full_repayment	2026-07-25 11:00:00+03
4	3	3000.00	interest	2026-06-20 16:00:00+03
\.


--
-- Data for Name: pledge_contracts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pledge_contracts (id, client_id, employee_id, branch_id, loan_amount, interest_rate, contract_date, due_date, status) FROM stdin;
2	1	1	1	50000.00	10.00	2026-07-01	2026-08-01	redeemed
3	1	1	1	40000.00	15.00	2026-06-01	2026-07-01	defaulted
1	1	1	1	100000.00	12.50	2026-09-01	2026-10-01	active
\.


--
-- Data for Name: pledged_items; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pledged_items (id, category_id, name, description, appraised_value, status, contract_id, version) FROM stdin;
2	1	Смартфон Samsung	Смартфон с зарядным устройством	18000.00	stored	1	1
3	1	Планшет Apple iPad	Планшет с защитным чехлом	25000.00	redeemed	2	1
4	2	Золотое кольцо	Золотое кольцо 585 пробы	22000.00	stored	1	1
5	2	Серебряная цепочка	Серебряная цепочка 925 пробы	7000.00	sold	3	1
6	3	Робот-пылесос Xiaomi	Имеются следы использования	12000.00	stored	1	1
7	4	Шуруповерт Bosch	Аккумуляторный шуруповерт в комплекте	9000.00	redeemed	2	1
8	4	Перфоратор Makita	Перфоратор с кейсом	15000.00	forfeited	3	1
9	1	Фотоаппарат Canon	Цифровой фотоаппарат с объективом	21000.00	stored	1	1
1	1	Ноутбук Lenovo	Ноутбук в исправном состоянии	32000.00	sold	1	5
\.


--
-- Data for Name: sales; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.sales (id, pledged_item_id, employee_id, branch_id, sale_price, sale_date) FROM stdin;
1	5	1	1	9500.00	2026-08-10 13:00:00+03
3	1	1	1	35000.00	2026-09-21 13:17:54.491717+03
\.


--
-- Name: branches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.branches_id_seq', 1, true);


--
-- Name: clients_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.clients_id_seq', 1, true);


--
-- Name: employees_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.employees_id_seq', 1, true);


--
-- Name: item_categories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.item_categories_id_seq', 5, true);


--
-- Name: payments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.payments_id_seq', 4, true);


--
-- Name: pledge_contracts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pledge_contracts_id_seq', 3, true);


--
-- Name: pledged_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pledged_items_id_seq', 13, true);


--
-- Name: sales_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sales_id_seq', 4, true);


--
-- Name: branches branches_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_name_key UNIQUE (name);


--
-- Name: branches branches_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_pkey PRIMARY KEY (id);


--
-- Name: clients clients_passport_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT clients_passport_number_key UNIQUE (passport_number);


--
-- Name: clients clients_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT clients_pkey PRIMARY KEY (id);


--
-- Name: employees employees_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (id);


--
-- Name: item_categories item_categories_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.item_categories
    ADD CONSTRAINT item_categories_name_key UNIQUE (name);


--
-- Name: item_categories item_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.item_categories
    ADD CONSTRAINT item_categories_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: pledge_contracts pledge_contracts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledge_contracts
    ADD CONSTRAINT pledge_contracts_pkey PRIMARY KEY (id);


--
-- Name: pledged_items pledged_items_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledged_items
    ADD CONSTRAINT pledged_items_pkey PRIMARY KEY (id);


--
-- Name: sales sales_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_pkey PRIMARY KEY (id);


--
-- Name: sales sales_pledged_item_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_pledged_item_id_key UNIQUE (pledged_item_id);


--
-- Name: employees employees_branch_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT employees_branch_fk FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: payments payments_contract_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_contract_fk FOREIGN KEY (contract_id) REFERENCES public.pledge_contracts(id) ON DELETE RESTRICT;


--
-- Name: pledge_contracts pledge_contracts_branch_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledge_contracts
    ADD CONSTRAINT pledge_contracts_branch_fk FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: pledge_contracts pledge_contracts_client_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledge_contracts
    ADD CONSTRAINT pledge_contracts_client_fk FOREIGN KEY (client_id) REFERENCES public.clients(id) ON DELETE RESTRICT;


--
-- Name: pledge_contracts pledge_contracts_employee_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledge_contracts
    ADD CONSTRAINT pledge_contracts_employee_fk FOREIGN KEY (employee_id) REFERENCES public.employees(id) ON DELETE RESTRICT;


--
-- Name: pledged_items pledged_items_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledged_items
    ADD CONSTRAINT pledged_items_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.item_categories(id) ON DELETE RESTRICT;


--
-- Name: pledged_items pledged_items_contract_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledged_items
    ADD CONSTRAINT pledged_items_contract_fk FOREIGN KEY (contract_id) REFERENCES public.pledge_contracts(id) ON DELETE RESTRICT;


--
-- Name: sales sales_branch_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_branch_fk FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: sales sales_employee_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_employee_fk FOREIGN KEY (employee_id) REFERENCES public.employees(id) ON DELETE RESTRICT;


--
-- Name: sales sales_item_fk; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales
    ADD CONSTRAINT sales_item_fk FOREIGN KEY (pledged_item_id) REFERENCES public.pledged_items(id) ON DELETE RESTRICT;


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

REVOKE USAGE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO pawnshop_readers;
GRANT USAGE ON SCHEMA public TO pawnshop_operators;


--
-- Name: TABLE branches; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.branches TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.branches TO pawnshop_operators;


--
-- Name: SEQUENCE branches_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.branches_id_seq TO pawnshop_operators;


--
-- Name: TABLE item_categories; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.item_categories TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.item_categories TO pawnshop_operators;


--
-- Name: TABLE pledged_items; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledged_items TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.pledged_items TO pawnshop_operators;


--
-- Name: TABLE category_statistics; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.category_statistics TO pawnshop_readers;
GRANT SELECT ON TABLE public.category_statistics TO pawnshop_operators;


--
-- Name: TABLE clients; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.clients TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.clients TO pawnshop_operators;


--
-- Name: SEQUENCE clients_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.clients_id_seq TO pawnshop_operators;


--
-- Name: TABLE pledged_item_details; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledged_item_details TO pawnshop_readers;
GRANT SELECT ON TABLE public.pledged_item_details TO pawnshop_operators;


--
-- Name: TABLE electronics_items; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.electronics_items TO pawnshop_readers;
GRANT SELECT ON TABLE public.electronics_items TO pawnshop_operators;


--
-- Name: TABLE employees; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.employees TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.employees TO pawnshop_operators;


--
-- Name: SEQUENCE employees_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.employees_id_seq TO pawnshop_operators;


--
-- Name: SEQUENCE item_categories_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.item_categories_id_seq TO pawnshop_operators;


--
-- Name: TABLE payments; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.payments TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.payments TO pawnshop_operators;


--
-- Name: SEQUENCE payments_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.payments_id_seq TO pawnshop_operators;


--
-- Name: TABLE pledge_contracts; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledge_contracts TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.pledge_contracts TO pawnshop_operators;


--
-- Name: COLUMN pledge_contracts.status; Type: ACL; Schema: public; Owner: postgres
--

GRANT UPDATE(status) ON TABLE public.pledge_contracts TO pawnshop_lab14_specialist;


--
-- Name: SEQUENCE pledge_contracts_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.pledge_contracts_id_seq TO pawnshop_operators;


--
-- Name: TABLE pledged_item_loan_values; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledged_item_loan_values TO pawnshop_readers;
GRANT SELECT ON TABLE public.pledged_item_loan_values TO pawnshop_operators;


--
-- Name: SEQUENCE pledged_items_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.pledged_items_id_seq TO pawnshop_operators;


--
-- Name: TABLE pledged_items_list; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledged_items_list TO pawnshop_readers;
GRANT SELECT ON TABLE public.pledged_items_list TO pawnshop_operators;


--
-- Name: TABLE pledged_items_under_20000; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.pledged_items_under_20000 TO pawnshop_readers;
GRANT SELECT ON TABLE public.pledged_items_under_20000 TO pawnshop_operators;


--
-- Name: TABLE sales; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.sales TO pawnshop_readers;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.sales TO pawnshop_operators;


--
-- Name: SEQUENCE sales_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.sales_id_seq TO pawnshop_operators;


--
-- Name: TABLE samsung_items; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.samsung_items TO pawnshop_readers;
GRANT SELECT ON TABLE public.samsung_items TO pawnshop_operators;


--
-- Name: TABLE status_statistics; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.status_statistics TO pawnshop_readers;
GRANT SELECT ON TABLE public.status_statistics TO pawnshop_operators;


--
-- Name: TABLE stored_items_from_15000_to_30000; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.stored_items_from_15000_to_30000 TO pawnshop_readers;
GRANT SELECT ON TABLE public.stored_items_from_15000_to_30000 TO pawnshop_operators;


--
-- PostgreSQL database dump complete
--

\unrestrict ayWZY2k3zyfvNuSOcPQhvT9rDNxTGeOy7QLmJEScI8ie507fwCneMctBlSKzZ3Q

