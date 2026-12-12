--
-- PostgreSQL database dump
--

\restrict P93UHl7eDNAwIEdG5UZHY1u9qtNAghjI591wFZAUwlHtDMwbSsW1UqPCvrzoEDw

-- Dumped from database version 18.2
-- Dumped by pg_dump version 18.2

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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: governorates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.governorates (
    id character varying(50) NOT NULL,
    name_ar character varying(100) NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL
);


--
-- Name: governorates governorates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.governorates
    ADD CONSTRAINT governorates_pkey PRIMARY KEY (id);


--
-- PostgreSQL database dump complete
--

\unrestrict P93UHl7eDNAwIEdG5UZHY1u9qtNAghjI591wFZAUwlHtDMwbSsW1UqPCvrzoEDw
