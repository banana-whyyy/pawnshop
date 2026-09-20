--
-- PostgreSQL database dump
--

\restrict vskDvcvBje3gfHa8BhXe48uKNG67M7M8Evh3IU7a9VN8xhHpsdu9oD3wM1mnE9A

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

ALTER TABLE IF EXISTS ONLY public.pledged_items DROP CONSTRAINT IF EXISTS pledged_items_category_id_fkey;
ALTER TABLE IF EXISTS ONLY public.pledged_items DROP CONSTRAINT IF EXISTS pledged_items_pkey;
ALTER TABLE IF EXISTS ONLY public.item_categories DROP CONSTRAINT IF EXISTS item_categories_pkey;
ALTER TABLE IF EXISTS ONLY public.item_categories DROP CONSTRAINT IF EXISTS item_categories_name_key;
DROP VIEW IF EXISTS public.stored_items_from_15000_to_30000;
DROP VIEW IF EXISTS public.status_statistics;
DROP VIEW IF EXISTS public.samsung_items;
DROP VIEW IF EXISTS public.pledged_items_under_20000;
DROP VIEW IF EXISTS public.pledged_items_list;
DROP VIEW IF EXISTS public.pledged_item_loan_values;
DROP VIEW IF EXISTS public.electronics_items;
DROP VIEW IF EXISTS public.pledged_item_details;
DROP VIEW IF EXISTS public.category_statistics;
DROP TABLE IF EXISTS public.pledged_items;
DROP TABLE IF EXISTS public.item_categories;
DROP FUNCTION IF EXISTS public.find_items_by_status(p_status character varying);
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

SET default_tablespace = '';

SET default_table_access_method = heap;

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
    CONSTRAINT pledged_items_appraised_value_gt_0 CHECK ((appraised_value > (0)::numeric)),
    CONSTRAINT pledged_items_status_valid CHECK (((status)::text = ANY ((ARRAY['stored'::character varying, 'redeemed'::character varying, 'sold'::character varying, 'forfeited'::character varying])::text[])))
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
-- Data for Name: item_categories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.item_categories (id, name, description) FROM stdin;
1	Электроника	Ноутбуки, смартфоны и другая электронная техника
2	Ювелирные изделия	Изделия из драгоценных металлов
3	Бытовая техника	Техника для домашнего использования
4	Инструменты	Электрические и ручные инструменты
\.


--
-- Data for Name: pledged_items; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pledged_items (id, category_id, name, description, appraised_value, status) FROM stdin;
1	1	Ноутбук Lenovo	Ноутбук в исправном состоянии	30000.00	stored
2	1	Смартфон Samsung	Смартфон с зарядным устройством	18000.00	stored
3	1	Планшет Apple iPad	Планшет с защитным чехлом	25000.00	redeemed
4	2	Золотое кольцо	Золотое кольцо 585 пробы	22000.00	stored
5	2	Серебряная цепочка	Серебряная цепочка 925 пробы	7000.00	sold
6	3	Робот-пылесос Xiaomi	Имеются следы использования	12000.00	stored
7	4	Шуруповерт Bosch	Аккумуляторный шуруповерт в комплекте	9000.00	redeemed
8	4	Перфоратор Makita	Перфоратор с кейсом	15000.00	forfeited
9	1	Фотоаппарат Canon	Цифровой фотоаппарат с объективом	21000.00	stored
\.


--
-- Name: item_categories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.item_categories_id_seq', 4, true);


--
-- Name: pledged_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pledged_items_id_seq', 9, true);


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
-- Name: pledged_items pledged_items_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledged_items
    ADD CONSTRAINT pledged_items_pkey PRIMARY KEY (id);


--
-- Name: pledged_items pledged_items_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pledged_items
    ADD CONSTRAINT pledged_items_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.item_categories(id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict vskDvcvBje3gfHa8BhXe48uKNG67M7M8Evh3IU7a9VN8xhHpsdu9oD3wM1mnE9A

