--
-- PostgreSQL database dump
--

\restrict xrRAa5e380nmK7PkC1fhlhcx9JBD4GufVSC7MUBaiZ1qO3go7loq6H7Ew3CeoRK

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
-- Name: directorates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.directorates (
    id character varying(50) NOT NULL,
    governorate_id character varying(50) NOT NULL,
    name_ar character varying(100) NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL
);


--
-- Name: directorates directorates_id_governorate_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.directorates
    ADD CONSTRAINT directorates_id_governorate_unique UNIQUE (id, governorate_id);


--
-- Name: directorates directorates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.directorates
    ADD CONSTRAINT directorates_pkey PRIMARY KEY (id);


--
-- Name: directorates directorates_governorate_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.directorates
    ADD CONSTRAINT directorates_governorate_id_fkey FOREIGN KEY (governorate_id) REFERENCES public.governorates(id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict xrRAa5e380nmK7PkC1fhlhcx9JBD4GufVSC7MUBaiZ1qO3go7loq6H7Ew3CeoRK
