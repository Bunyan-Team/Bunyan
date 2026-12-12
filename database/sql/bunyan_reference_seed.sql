--
-- PostgreSQL database dump
--

\restrict XqzLpDb9YeQqBD5utowOhM7RlcGYUMMwiBm6tMS6dYClnpWLydG2MQ5lYl3Cvjn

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

--
-- Data for Name: categories; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.categories (id, title_ar, image_key, sort_order) VALUES ('engineering', 'هندسة ومكاتب هندسية', 'engineering', 1);
INSERT INTO public.categories (id, title_ar, image_key, sort_order) VALUES ('contracting', 'مقاولات وشركات', 'contracting', 2);
INSERT INTO public.categories (id, title_ar, image_key, sort_order) VALUES ('craftsmen', 'حرفيون', 'craftsmen', 3);
INSERT INTO public.categories (id, title_ar, image_key, sort_order) VALUES ('materials', 'توريد مواد', 'materials', 4);


--
-- Data for Name: governorates; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('amanat_alasimah', 'أمانة العاصمة', 1);
INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('sanaa_gov', 'محافظة صنعاء', 2);
INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('aden', 'عدن', 3);
INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('taiz', 'تعز', 4);
INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('ibb', 'إب', 5);
INSERT INTO public.governorates (id, name_ar, sort_order) VALUES ('hadhramaut', 'حضرموت', 6);


--
-- Data for Name: directorates; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('sabain', 'amanat_alasimah', 'السبعين', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('maeen', 'amanat_alasimah', 'معين', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('wahdah', 'amanat_alasimah', 'الوحدة', 3);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('safiyah', 'amanat_alasimah', 'الصافية', 4);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('thawrah', 'amanat_alasimah', 'الثورة', 5);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('tahrir', 'amanat_alasimah', 'التحرير', 6);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('azal', 'amanat_alasimah', 'آزال', 7);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('shuub', 'amanat_alasimah', 'شعوب', 8);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('old_sanaa', 'amanat_alasimah', 'صنعاء القديمة', 9);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('bani_alharith', 'amanat_alasimah', 'بني الحارث', 10);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('sanhan', 'sanaa_gov', 'سنحان وبني بهلول', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('hamdan', 'sanaa_gov', 'همدان', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('bani_matar', 'sanaa_gov', 'بني مطر', 3);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('arhab', 'sanaa_gov', 'أرحب', 4);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('khormaksar', 'aden', 'خور مكسر', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('mansoora', 'aden', 'المنصورة', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('sheikh_othman', 'aden', 'الشيخ عثمان', 3);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('crater', 'aden', 'كريتر', 4);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('qahirah', 'taiz', 'القاهرة', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('mudhaffar', 'taiz', 'المظفر', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('salah', 'taiz', 'صالة', 3);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('dhihar', 'ibb', 'الظهار', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('mashannah', 'ibb', 'المشنة', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('jiblah', 'ibb', 'جبلة', 3);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('mukalla', 'hadhramaut', 'المكلا', 1);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('seiyun', 'hadhramaut', 'سيئون', 2);
INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order) VALUES ('tarim', 'hadhramaut', 'تريم', 3);


--
-- Data for Name: services; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (1, 'engineering', 'تصميم مخططات معمارية وإنشائية', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (2, 'engineering', 'إشراف هندسي ميداني على التنفيذ', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (3, 'engineering', 'فحص وتقييم هندسي لمبنى قائم', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (4, 'engineering', 'حصر كميات ومواصفات فنية', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (5, 'contracting', 'بناء عظم أو تسليم مفتاح', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (6, 'contracting', 'ترميم وتوسعة مبنى سكني', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (7, 'contracting', 'إصلاح تسربات الأسطح والعزل المائي', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (8, 'contracting', 'تشطيبات متكاملة للواجهات والداخل', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (9, 'craftsmen', 'تأسيس وصيانة الكهرباء المنزلية', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (10, 'craftsmen', 'أعمال السباكة والتمديدات الصحية', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (11, 'craftsmen', 'اللياسة والبلاط والسيراميك', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (12, 'craftsmen', 'الدهانات والديكورات الجبسية والنجارة', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (13, 'materials', 'توريد حديد تسليح وإسمنت وخرسانة', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (14, 'materials', 'توريد أحجار بناء وبلك وياجور', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (15, 'materials', 'توريد مواد سباكة وكهرباء وإنارة', true);
INSERT INTO public.services (id, category_id, title_ar, is_active) VALUES (16, 'materials', 'توريد بلاط ورخام وأخشاب بناء', true);


--
-- Name: services_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.services_id_seq', 16, true);


--
-- PostgreSQL database dump complete
--

\unrestrict XqzLpDb9YeQqBD5utowOhM7RlcGYUMMwiBm6tMS6dYClnpWLydG2MQ5lYl3Cvjn
