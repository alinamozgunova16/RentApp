--
-- PostgreSQL database dump
--

-- Dumped from database version 17.0
-- Dumped by pg_dump version 17.0

-- Started on 2026-04-23 12:21:01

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

--
-- TOC entry 233 (class 1255 OID 66161)
-- Name: authorize_user(character varying, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.authorize_user(IN p_login character varying, IN p_password character varying, OUT out_id_user integer, OUT out_role integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    SELECT id_user, id_role
    INTO out_id_user, out_role
    FROM "User"
    WHERE login_user = p_login AND password_user = p_password;

    IF NOT FOUND THEN
        out_id_user := NULL;
        out_role := NULL;
    END IF;
END;
$$;


ALTER PROCEDURE public.authorize_user(IN p_login character varying, IN p_password character varying, OUT out_id_user integer, OUT out_role integer) OWNER TO postgres;

--
-- TOC entry 236 (class 1255 OID 99077)
-- Name: check_place_availability(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.check_place_availability() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.number_contract IS NOT NULL AND OLD.number_contract IS NOT NULL THEN
        RAISE EXCEPTION 'Помещение уже занято другим договором';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION public.check_place_availability() OWNER TO postgres;

--
-- TOC entry 234 (class 1255 OID 66162)
-- Name: create_lease_contract(integer, integer, numeric, date, date, integer[]); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.create_lease_contract(IN p_id_administrator integer, IN p_id_tenant integer, IN p_bill_contract numeric, IN p_date_start_contract date, IN p_date_finish_contract date, IN p_place_ids integer[])
    LANGUAGE plpgsql
    AS $$
DECLARE
    new_contract_id INTEGER;
BEGIN
    -- Создание нового договора аренды
    INSERT INTO Lease_contract (
        id_administrator,
        id_tenant,
        bill_contract,
        date_start_contract,
        date_finish_contract
    )
    VALUES (
        p_id_administrator,
        p_id_tenant,
        p_bill_contract,
        p_date_start_contract,
        p_date_finish_contract
    )
    RETURNING number_contract INTO new_contract_id;

    -- Привязка площадей к новому договору
    UPDATE Place
    SET number_contract = new_contract_id
    WHERE id_place = ANY(p_place_ids);
END;
$$;


ALTER PROCEDURE public.create_lease_contract(IN p_id_administrator integer, IN p_id_tenant integer, IN p_bill_contract numeric, IN p_date_start_contract date, IN p_date_finish_contract date, IN p_place_ids integer[]) OWNER TO postgres;

--
-- TOC entry 235 (class 1255 OID 66163)
-- Name: edit_lease_contract(integer, integer, integer, numeric, date, date, integer[]); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.edit_lease_contract(IN p_number_contract integer, IN p_id_administrator integer, IN p_id_tenant integer, IN p_bill_contract numeric, IN p_date_start_contract date, IN p_date_finish_contract date, IN p_place_ids integer[])
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Обновление договора аренды
    UPDATE Lease_contract
    SET
        id_administrator = p_id_administrator,
        id_tenant = p_id_tenant,
        bill_contract = p_bill_contract,
        date_start_contract = p_date_start_contract,
        date_finish_contract = p_date_finish_contract
    WHERE number_contract = p_number_contract;

    -- Открепление старых площадей от договора
    UPDATE Place
    SET number_contract = NULL
    WHERE number_contract = p_number_contract;

    -- Привязка новых площадей к договору
    UPDATE Place
    SET number_contract = p_number_contract
    WHERE id_place = ANY(p_place_ids);
END;
$$;


ALTER PROCEDURE public.edit_lease_contract(IN p_number_contract integer, IN p_id_administrator integer, IN p_id_tenant integer, IN p_bill_contract numeric, IN p_date_start_contract date, IN p_date_finish_contract date, IN p_place_ids integer[]) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 217 (class 1259 OID 66164)
-- Name: User; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public."User" (
    id_user integer NOT NULL,
    id_role integer NOT NULL,
    name_user character varying(255) NOT NULL,
    passport_user character varying(10) NOT NULL,
    phone_user character varying(10) NOT NULL,
    email_user character varying(255),
    company_user character varying(255),
    login_user character varying(100) NOT NULL,
    password_user character varying(100) NOT NULL
);


ALTER TABLE public."User" OWNER TO postgres;

--
-- TOC entry 218 (class 1259 OID 66169)
-- Name: User_id_user_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public."User_id_user_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public."User_id_user_seq" OWNER TO postgres;

--
-- TOC entry 4898 (class 0 OID 0)
-- Dependencies: 218
-- Name: User_id_user_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public."User_id_user_seq" OWNED BY public."User".id_user;


--
-- TOC entry 219 (class 1259 OID 66170)
-- Name: lease_contract; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lease_contract (
    number_contract integer NOT NULL,
    id_administrator integer,
    id_tenant integer NOT NULL,
    bill_contract numeric(15,0) NOT NULL,
    date_conclusion_contract date DEFAULT CURRENT_DATE NOT NULL,
    date_start_contract date NOT NULL,
    date_finish_contract date NOT NULL
);


ALTER TABLE public.lease_contract OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 66174)
-- Name: place; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.place (
    id_place integer NOT NULL,
    number_contract integer,
    name_place character varying(255) NOT NULL,
    size_place integer NOT NULL,
    cost_place numeric(12,2) NOT NULL
);


ALTER TABLE public.place OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 66177)
-- Name: adminstat; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.adminstat AS
 SELECT "User".name_user AS administrator_name,
    count(DISTINCT lc.number_contract) AS contracts_count,
    count(DISTINCT place.id_place) AS total_places_leased,
    COALESCE(sum(place.cost_place), (0)::numeric) AS total_monthly_payment
   FROM ((public."User"
     LEFT JOIN public.lease_contract lc ON ((lc.id_administrator = "User".id_user)))
     JOIN public.place place ON ((place.number_contract = lc.number_contract)))
  WHERE ("User".id_role = 0)
  GROUP BY "User".name_user
  ORDER BY "User".name_user;


ALTER VIEW public.adminstat OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 66188)
-- Name: payment; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.payment (
    id_payment integer NOT NULL,
    id_tenant integer NOT NULL,
    id_pay integer NOT NULL,
    number_contract integer NOT NULL,
    date_payment date NOT NULL,
    sum_payment numeric(12,2) NOT NULL
);


ALTER TABLE public.payment OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 99067)
-- Name: contractpaymentview; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.contractpaymentview AS
 SELECT lc.number_contract,
    u_tenant.name_user AS name_tenant,
    u_admin.name_user AS name_administrator,
    p.sum_payment,
    p.date_payment
   FROM (((public.lease_contract lc
     JOIN public."User" u_tenant ON ((lc.id_tenant = u_tenant.id_user)))
     JOIN public."User" u_admin ON ((lc.id_administrator = u_admin.id_user)))
     JOIN public.payment p ON ((p.number_contract = lc.number_contract)))
  ORDER BY p.date_payment;


ALTER VIEW public.contractpaymentview OWNER TO postgres;

--
-- TOC entry 232 (class 1259 OID 99072)
-- Name: contractreport; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.contractreport AS
 SELECT u_admin.name_user AS name_administrator,
    u_tenant.name_user AS name_tenant,
    count(lc.number_contract) AS count_contracts,
    min(lc.date_start_contract) AS first_contract_date,
    max(lc.date_finish_contract) AS last_contract_date
   FROM ((public.lease_contract lc
     JOIN public."User" u_admin ON ((lc.id_administrator = u_admin.id_user)))
     JOIN public."User" u_tenant ON ((lc.id_tenant = u_tenant.id_user)))
  GROUP BY u_admin.name_user, u_tenant.name_user
  ORDER BY (count(lc.number_contract)) DESC;


ALTER VIEW public.contractreport OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 66182)
-- Name: lease_contract_number_contract_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.lease_contract_number_contract_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lease_contract_number_contract_seq OWNER TO postgres;

--
-- TOC entry 4899 (class 0 OID 0)
-- Dependencies: 222
-- Name: lease_contract_number_contract_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.lease_contract_number_contract_seq OWNED BY public.lease_contract.number_contract;


--
-- TOC entry 223 (class 1259 OID 66183)
-- Name: leasecontractview; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.leasecontractview AS
 SELECT lc.number_contract,
    lc.id_administrator,
    lc.id_tenant,
    lc.bill_contract,
    lc.date_conclusion_contract,
    lc.date_start_contract,
    lc.date_finish_contract,
    admin.name_user AS administrator_name,
    tenant.name_user AS tenant_name,
    tenant.company_user,
    count(pl.id_place) AS total_count,
    sum(pl.cost_place) AS total_payment
   FROM (((public.lease_contract lc
     JOIN public.place pl ON ((lc.number_contract = pl.number_contract)))
     LEFT JOIN public."User" admin ON ((lc.id_administrator = admin.id_user)))
     JOIN public."User" tenant ON ((lc.id_tenant = tenant.id_user)))
  GROUP BY lc.number_contract, lc.id_administrator, lc.id_tenant, lc.bill_contract, lc.date_conclusion_contract, lc.date_start_contract, lc.date_finish_contract, admin.name_user, tenant.name_user, tenant.company_user
  ORDER BY lc.date_conclusion_contract;


ALTER VIEW public.leasecontractview OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 66191)
-- Name: payment_id_payment_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.payment_id_payment_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.payment_id_payment_seq OWNER TO postgres;

--
-- TOC entry 4900 (class 0 OID 0)
-- Dependencies: 225
-- Name: payment_id_payment_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.payment_id_payment_seq OWNED BY public.payment.id_payment;


--
-- TOC entry 226 (class 1259 OID 66192)
-- Name: waypay; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.waypay (
    id_pay integer NOT NULL,
    name_pay character varying(100) NOT NULL
);


ALTER TABLE public.waypay OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 66195)
-- Name: paymentview; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.paymentview AS
 SELECT pay.id_payment,
    pay.id_tenant,
    pay.id_pay,
    pay.number_contract,
    pay.date_payment,
    pay.sum_payment,
    way.name_pay AS payment_method
   FROM (public.payment pay
     JOIN public.waypay way ON ((pay.id_pay = way.id_pay)))
  ORDER BY pay.date_payment;


ALTER VIEW public.paymentview OWNER TO postgres;

--
-- TOC entry 228 (class 1259 OID 66199)
-- Name: place_id_place_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.place_id_place_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.place_id_place_seq OWNER TO postgres;

--
-- TOC entry 4901 (class 0 OID 0)
-- Dependencies: 228
-- Name: place_id_place_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.place_id_place_seq OWNED BY public.place.id_place;


--
-- TOC entry 229 (class 1259 OID 66200)
-- Name: placeview; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.placeview AS
 SELECT place.id_place,
    us.company_user,
    place.name_place,
    place.size_place,
    place.cost_place,
    place.number_contract
   FROM ((public.place place
     LEFT JOIN public.lease_contract lc ON ((place.number_contract = lc.number_contract)))
     LEFT JOIN public."User" us ON ((lc.id_tenant = us.id_user)))
  ORDER BY us.company_user, place.name_place;


ALTER VIEW public.placeview OWNER TO postgres;

--
-- TOC entry 230 (class 1259 OID 66205)
-- Name: role; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.role (
    id_role integer NOT NULL,
    name_role character varying(100) NOT NULL
);


ALTER TABLE public.role OWNER TO postgres;

--
-- TOC entry 4692 (class 2604 OID 66208)
-- Name: User id_user; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public."User" ALTER COLUMN id_user SET DEFAULT nextval('public."User_id_user_seq"'::regclass);


--
-- TOC entry 4693 (class 2604 OID 66209)
-- Name: lease_contract number_contract; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lease_contract ALTER COLUMN number_contract SET DEFAULT nextval('public.lease_contract_number_contract_seq'::regclass);


--
-- TOC entry 4696 (class 2604 OID 66210)
-- Name: payment id_payment; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment ALTER COLUMN id_payment SET DEFAULT nextval('public.payment_id_payment_seq'::regclass);


--
-- TOC entry 4695 (class 2604 OID 66211)
-- Name: place id_place; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.place ALTER COLUMN id_place SET DEFAULT nextval('public.place_id_place_seq'::regclass);


--
-- TOC entry 4883 (class 0 OID 66164)
-- Dependencies: 217
-- Data for Name: User; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public."User" (id_user, id_role, name_user, passport_user, phone_user, email_user, company_user, login_user, password_user) FROM stdin;
2	0	Петров Петр Петрович	1234567891	9000000002	petrov@mail.ru	\N	petrov	pass2
3	0	Сидорова Анна Михайловна	1234567892	9000000003	sidorova@mail.ru	\N	sidorova	pass3
4	0	Кузнецов Алексей Сергеевич	1234567893	9000000004	kuznetsov@mail.ru	\N	kuznetsov	pass4
5	0	Смирнова Ольга Владимировна	1234567894	9000000005	smirnova@mail.ru	\N	smirnova	pass5
6	1	Морозов Сергей Николаевич	2234567890	9000000011	morozov@mail.ru	ООО Ромашка	morozov	pass6
7	1	Егорова Ирина Дмитриевна	2234567891	9000000012	egorova@mail.ru	ООО Свет	egorova	pass7
8	1	Тихонов Дмитрий Александрович	2234567892	9000000013	tikhonov@mail.ru	ООО Мир	tikhonov	pass8
9	1	Алексеев Павел Олегович	2234567893	9000000014	alekseev@mail.ru	ООО Лайт	alekseev	pass9
10	1	Васильева Мария Игоревна	2234567894	9000000015	vasilieva@mail.ru	ИП Васильева	vasilieva	pass10
1	0	Иванов Иван Иванович	1234567890	9000000001	ivanov@mail.ru	\N	ivanov	ivanov
11	1	Попов Василий Юрьевич	2234567895	9000000016	popov@mail.ru	ООО Май	popov	pass11
13	1	Иванов Иван Ивановия	2124252365	9000000017	ivanov@mail.ru	ООО Море	ivan	pass17
\.


--
-- TOC entry 4885 (class 0 OID 66170)
-- Dependencies: 219
-- Data for Name: lease_contract; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lease_contract (number_contract, id_administrator, id_tenant, bill_contract, date_conclusion_contract, date_start_contract, date_finish_contract) FROM stdin;
1	1	6	150000	2024-01-01	2024-02-01	2024-12-31
2	2	7	100000	2024-02-15	2024-03-01	2025-02-28
3	3	8	80000	2024-03-01	2024-04-01	2025-03-31
4	4	9	120000	2024-03-10	2024-04-15	2025-04-14
5	5	10	95000	2024-04-05	2024-05-01	2025-04-30
6	1	6	70000	2024-05-01	2024-06-01	2025-05-31
7	2	7	60000	2024-05-15	2024-06-15	2025-06-14
8	3	8	90000	2024-06-01	2024-07-01	2025-06-30
9	4	9	100000	2024-06-10	2024-07-15	2025-07-14
10	5	10	110000	2024-07-01	2024-08-01	2025-07-31
11	2	11	12000	2025-06-02	2025-06-02	2025-10-02
12	\N	6	1020	2025-06-02	2025-06-02	2026-01-02
13	\N	6	1200	2025-06-02	2025-06-02	2025-10-26
14	2	13	1020	2025-06-02	2025-06-07	2026-01-07
\.


--
-- TOC entry 4888 (class 0 OID 66188)
-- Dependencies: 224
-- Data for Name: payment; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.payment (id_payment, id_tenant, id_pay, number_contract, date_payment, sum_payment) FROM stdin;
1	6	0	1	2024-02-01	75000.00
2	6	1	1	2024-03-01	75000.00
3	7	0	2	2024-03-01	50000.00
4	7	1	2	2024-04-01	50000.00
5	8	1	3	2024-04-01	80000.00
6	9	0	4	2024-05-01	60000.00
7	9	1	4	2024-06-01	60000.00
8	10	0	5	2024-05-01	47500.00
9	10	1	5	2024-06-01	47500.00
10	6	0	6	2024-06-01	70000.00
11	7	1	7	2024-06-15	60000.00
12	8	1	8	2024-07-01	90000.00
13	9	0	9	2024-07-15	50000.00
14	9	1	9	2024-08-15	50000.00
15	10	0	10	2024-08-01	55000.00
16	10	1	10	2024-09-01	55000.00
17	6	0	1	2024-04-01	75000.00
18	7	0	2	2024-05-01	50000.00
19	9	1	4	2024-07-01	60000.00
20	10	0	5	2024-07-01	47500.00
\.


--
-- TOC entry 4886 (class 0 OID 66174)
-- Dependencies: 220
-- Data for Name: place; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.place (id_place, number_contract, name_place, size_place, cost_place) FROM stdin;
1	1	Склад A1	100	50000.00
2	1	Офис B1	50	30000.00
3	2	Магазин C1	80	40000.00
4	2	Склад A2	120	60000.00
5	3	Офис B2	60	35000.00
6	4	Магазин C2	70	42000.00
7	4	Склад A3	110	55000.00
8	5	Офис B3	65	33000.00
9	6	Магазин C3	75	41000.00
10	6	Лаборатория D1	90	47000.00
11	7	Архив E1	40	20000.00
12	8	Цех F1	150	80000.00
13	\N	Магазин С4	46	42000.00
14	11	Архив Е2	50	35000.00
15	12	Склад А4	112	100000.00
16	\N	Архив Е3	105	80000.00
17	\N	Склад А5	65	40000.00
19	\N	Лаборатория D2	95	86000.00
20	13	Цех F2	250	180000.00
18	14	Офис В3	40	55000.00
\.


--
-- TOC entry 4892 (class 0 OID 66205)
-- Dependencies: 230
-- Data for Name: role; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.role (id_role, name_role) FROM stdin;
0	Администратор
1	Арендатор
\.


--
-- TOC entry 4890 (class 0 OID 66192)
-- Dependencies: 226
-- Data for Name: waypay; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.waypay (id_pay, name_pay) FROM stdin;
0	Наличные
1	Перевод
\.


--
-- TOC entry 4902 (class 0 OID 0)
-- Dependencies: 218
-- Name: User_id_user_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public."User_id_user_seq"', 13, true);


--
-- TOC entry 4903 (class 0 OID 0)
-- Dependencies: 222
-- Name: lease_contract_number_contract_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.lease_contract_number_contract_seq', 14, true);


--
-- TOC entry 4904 (class 0 OID 0)
-- Dependencies: 225
-- Name: payment_id_payment_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.payment_id_payment_seq', 20, true);


--
-- TOC entry 4905 (class 0 OID 0)
-- Dependencies: 228
-- Name: place_id_place_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.place_id_place_seq', 20, true);


--
-- TOC entry 4706 (class 2606 OID 66213)
-- Name: lease_contract pk_lease_contract; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lease_contract
    ADD CONSTRAINT pk_lease_contract PRIMARY KEY (number_contract);


--
-- TOC entry 4717 (class 2606 OID 66215)
-- Name: payment pk_payment; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT pk_payment PRIMARY KEY (id_payment);


--
-- TOC entry 4710 (class 2606 OID 66217)
-- Name: place pk_place; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.place
    ADD CONSTRAINT pk_place PRIMARY KEY (id_place);


--
-- TOC entry 4722 (class 2606 OID 66219)
-- Name: role pk_role; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role
    ADD CONSTRAINT pk_role PRIMARY KEY (id_role);


--
-- TOC entry 4699 (class 2606 OID 66221)
-- Name: User pk_user; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT pk_user PRIMARY KEY (id_user);


--
-- TOC entry 4719 (class 2606 OID 66223)
-- Name: waypay pk_waypay; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.waypay
    ADD CONSTRAINT pk_waypay PRIMARY KEY (id_pay);


--
-- TOC entry 4701 (class 2606 OID 66225)
-- Name: User uq_user_login; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT uq_user_login UNIQUE (login_user);


--
-- TOC entry 4703 (class 1259 OID 66226)
-- Name: form_fk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX form_fk ON public.lease_contract USING btree (id_administrator);


--
-- TOC entry 4712 (class 1259 OID 66227)
-- Name: have_fk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX have_fk ON public.payment USING btree (id_pay);


--
-- TOC entry 4713 (class 1259 OID 66228)
-- Name: have_fk2; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX have_fk2 ON public.payment USING btree (number_contract);


--
-- TOC entry 4697 (class 1259 OID 66229)
-- Name: have_fk3; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX have_fk3 ON public."User" USING btree (id_role);


--
-- TOC entry 4708 (class 1259 OID 66230)
-- Name: include_fk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX include_fk ON public.place USING btree (number_contract);


--
-- TOC entry 4704 (class 1259 OID 66231)
-- Name: lease_contract_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX lease_contract_pk ON public.lease_contract USING btree (number_contract);


--
-- TOC entry 4714 (class 1259 OID 66232)
-- Name: pay_fk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX pay_fk ON public.payment USING btree (id_tenant);


--
-- TOC entry 4715 (class 1259 OID 66233)
-- Name: payment_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX payment_pk ON public.payment USING btree (id_payment);


--
-- TOC entry 4711 (class 1259 OID 66234)
-- Name: place_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX place_pk ON public.place USING btree (id_place);


--
-- TOC entry 4723 (class 1259 OID 66235)
-- Name: role_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX role_pk ON public.role USING btree (id_role);


--
-- TOC entry 4707 (class 1259 OID 66236)
-- Name: sign_fk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX sign_fk ON public.lease_contract USING btree (id_tenant);


--
-- TOC entry 4702 (class 1259 OID 66237)
-- Name: user_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_pk ON public."User" USING btree (id_user);


--
-- TOC entry 4720 (class 1259 OID 66238)
-- Name: waypay_pk; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX waypay_pk ON public.waypay USING btree (id_pay);


--
-- TOC entry 4731 (class 2620 OID 99078)
-- Name: place trg_check_place; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_check_place BEFORE UPDATE ON public.place FOR EACH ROW EXECUTE FUNCTION public.check_place_availability();


--
-- TOC entry 4725 (class 2606 OID 66239)
-- Name: lease_contract fk_admin_form_contract; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lease_contract
    ADD CONSTRAINT fk_admin_form_contract FOREIGN KEY (id_administrator) REFERENCES public."User"(id_user) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4728 (class 2606 OID 66244)
-- Name: payment fk_contract_have_payment; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT fk_contract_have_payment FOREIGN KEY (number_contract) REFERENCES public.lease_contract(number_contract) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4727 (class 2606 OID 66249)
-- Name: place fk_contract_include_place; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.place
    ADD CONSTRAINT fk_contract_include_place FOREIGN KEY (number_contract) REFERENCES public.lease_contract(number_contract) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4729 (class 2606 OID 66254)
-- Name: payment fk_payment_have_waypay; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT fk_payment_have_waypay FOREIGN KEY (id_pay) REFERENCES public.waypay(id_pay) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4730 (class 2606 OID 66259)
-- Name: payment fk_user_do_payment; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment
    ADD CONSTRAINT fk_user_do_payment FOREIGN KEY (id_tenant) REFERENCES public."User"(id_user) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4724 (class 2606 OID 66264)
-- Name: User fk_user_have_role; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT fk_user_have_role FOREIGN KEY (id_role) REFERENCES public.role(id_role) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- TOC entry 4726 (class 2606 OID 66269)
-- Name: lease_contract fk_user_sign_contract; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lease_contract
    ADD CONSTRAINT fk_user_sign_contract FOREIGN KEY (id_tenant) REFERENCES public."User"(id_user) ON UPDATE CASCADE ON DELETE CASCADE;


-- Completed on 2026-04-23 12:21:01

--
-- PostgreSQL database dump complete
--

