--
-- PostgreSQL database dump
--

\restrict UVkyUbI0dP4tgt8VjoZSYJKuYWULHj10JddhvakEw62Syv1Y2y3zg6WphxrsD2v

-- Dumped from database version 18.7
-- Dumped by pg_dump version 18.7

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
-- Name: activity_logs_immutable(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.activity_logs_immutable() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
    BEGIN
        IF TG_OP = 'UPDATE' THEN
            RAISE EXCEPTION 'activity_logs is an append-only audit log';
        END IF;
        IF TG_OP = 'DELETE' AND OLD.created_at > now() - interval '365 days' THEN
            RAISE EXCEPTION 'activity_logs rows must be kept for at least one year';
        END IF;
        RETURN OLD;
    END;
    $$;


ALTER FUNCTION public.activity_logs_immutable() OWNER TO postgres;

--
-- Name: set_updated_at(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.set_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.updated_at := CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$;


ALTER FUNCTION public.set_updated_at() OWNER TO postgres;

--
-- Name: user_consents_immutable(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.user_consents_immutable() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
    BEGIN
        IF TG_OP = 'UPDATE' THEN
            RAISE EXCEPTION 'user_consents is an append-only audit log';
        END IF;
        IF TG_OP = 'DELETE' AND OLD.created_at > now() - interval '365 days' THEN
            RAISE EXCEPTION 'user_consents rows must be kept for at least one year';
        END IF;
        RETURN OLD;
    END;
    $$;


ALTER FUNCTION public.user_consents_immutable() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: account_status_histories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.account_status_histories (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    action character varying(20) NOT NULL,
    old_status character varying(20),
    new_status character varying(20),
    reason text,
    until date,
    actor_id bigint,
    actor_role smallint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.account_status_histories OWNER TO postgres;

--
-- Name: account_status_histories_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.account_status_histories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.account_status_histories_id_seq OWNER TO postgres;

--
-- Name: account_status_histories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.account_status_histories_id_seq OWNED BY public.account_status_histories.id;


--
-- Name: activity_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.activity_logs (
    id bigint NOT NULL,
    user_id bigint,
    role smallint,
    event character varying(20) NOT NULL,
    area character varying(60),
    subject_id bigint,
    description character varying(255) NOT NULL,
    properties jsonb,
    method character varying(10),
    route character varying(191),
    ip_address character varying(45),
    user_agent character varying(500),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.activity_logs OWNER TO postgres;

--
-- Name: activity_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.activity_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.activity_logs_id_seq OWNER TO postgres;

--
-- Name: activity_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.activity_logs_id_seq OWNED BY public.activity_logs.id;


--
-- Name: announcements; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.announcements (
    id bigint NOT NULL,
    title character varying(255) NOT NULL,
    body text,
    link_url character varying(2048),
    attachment character varying(255),
    zcc_id bigint,
    publish_from date NOT NULL,
    publish_to date,
    status smallint DEFAULT '1'::smallint NOT NULL,
    created_by bigint,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.announcements OWNER TO postgres;

--
-- Name: announcements_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.announcements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.announcements_id_seq OWNER TO postgres;

--
-- Name: announcements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.announcements_id_seq OWNED BY public.announcements.id;


--
-- Name: art_award_masters; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_award_masters (
    id bigint NOT NULL,
    country_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(500),
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    category character varying(50) DEFAULT 'State & Other Awards'::character varying NOT NULL
);


ALTER TABLE public.art_award_masters OWNER TO postgres;

--
-- Name: art_award_masters_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_award_masters ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_award_masters_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: art_centres; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_centres (
    id bigint NOT NULL,
    name character varying(200) NOT NULL,
    centre_type character varying(60) NOT NULL,
    state_id bigint NOT NULL,
    district_id bigint,
    city character varying(100),
    address character varying(500) NOT NULL,
    pincode character varying(6),
    capacity integer,
    facilities text,
    description text,
    contact_person character varying(150),
    contact_mobile character varying(10),
    contact_email character varying(191),
    map_url character varying(2048),
    photo character varying(255),
    zcc_id bigint,
    status smallint DEFAULT '1'::smallint NOT NULL,
    created_by bigint,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.art_centres OWNER TO postgres;

--
-- Name: art_centres_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.art_centres_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.art_centres_id_seq OWNER TO postgres;

--
-- Name: art_centres_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.art_centres_id_seq OWNED BY public.art_centres.id;


--
-- Name: art_forms; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_forms (
    id bigint NOT NULL,
    parent_id bigint DEFAULT 0,
    country_id integer,
    name character varying(150) NOT NULL,
    description text,
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    sort_order integer DEFAULT 1000 NOT NULL
);


ALTER TABLE public.art_forms OWNER TO postgres;

--
-- Name: art_forms_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_forms ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_forms_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: art_group_types; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_group_types (
    id bigint NOT NULL,
    country_id bigint,
    name character varying(150) NOT NULL,
    description character varying(255),
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.art_group_types OWNER TO postgres;

--
-- Name: art_group_types_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_group_types ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_group_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: art_institution_types; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_institution_types (
    id bigint NOT NULL,
    country_id bigint,
    name character varying(150) NOT NULL,
    description character varying(255),
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.art_institution_types OWNER TO postgres;

--
-- Name: art_institution_types_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_institution_types ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_institution_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: art_languages; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_languages (
    id bigint NOT NULL,
    country_id bigint,
    name character varying(100) NOT NULL,
    iso_code character varying(10),
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    sort_order integer
);


ALTER TABLE public.art_languages OWNER TO postgres;

--
-- Name: art_languages_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_languages ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_languages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: art_regions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.art_regions (
    id bigint NOT NULL,
    country_id bigint NOT NULL,
    region_code bigint,
    name character varying(150) NOT NULL,
    short_name character varying(150),
    region_type character varying(50),
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.art_regions OWNER TO postgres;

--
-- Name: art_regions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.art_regions ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.art_regions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_account_activations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_account_activations (
    user_id bigint NOT NULL,
    token_hash character(64) NOT NULL,
    expires_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_account_activations OWNER TO postgres;

--
-- Name: artist_availabilities; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_availabilities (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    day date NOT NULL,
    status character varying(12) NOT NULL,
    note character varying(200),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_availabilities OWNER TO postgres;

--
-- Name: artist_availabilities_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_availabilities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_availabilities_id_seq OWNER TO postgres;

--
-- Name: artist_availabilities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_availabilities_id_seq OWNED BY public.artist_availabilities.id;


--
-- Name: artist_awards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_awards (
    id bigint NOT NULL,
    registration_type smallint NOT NULL,
    registration_id bigint NOT NULL,
    award_id bigint,
    award_year integer,
    certificate_path character varying(555),
    description text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    award_name character varying(255)
);


ALTER TABLE public.artist_awards OWNER TO postgres;

--
-- Name: COLUMN artist_awards.registration_type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_awards.registration_type IS '5=Individual Artist, 6=Artist Group, 7=Cultural Institution';


--
-- Name: artist_awards_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_awards ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_awards_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_group_details; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_group_details (
    id bigint NOT NULL,
    registration_type character varying(30) DEFAULT 'group'::character varying NOT NULL,
    user_id bigint,
    group_type_id bigint,
    group_name character varying(100) NOT NULL,
    group_type character varying(100) NOT NULL,
    other_group_type character varying(255),
    establishment_year integer,
    registration_number character varying(255),
    total_members integer NOT NULL,
    art_form_id character varying(255),
    other_art_form character varying(255),
    language_id text,
    group_description text,
    identity_document character varying(255),
    profile_photo character varying(255),
    portfolio_link character varying(2048),
    supporting_document text,
    awards text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    primary_art_form_id bigint,
    public_profile boolean DEFAULT false NOT NULL,
    declaration_accepted_at timestamp(0) without time zone,
    id_proof_type character varying(30)
);


ALTER TABLE public.artist_group_details OWNER TO postgres;

--
-- Name: artist_group_details_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_group_details ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_group_details_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_group_members; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_group_members (
    id bigint NOT NULL,
    group_id bigint NOT NULL,
    artist_id bigint NOT NULL,
    member_role character varying(60) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_group_members OWNER TO postgres;

--
-- Name: artist_group_members_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_group_members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_group_members_id_seq OWNER TO postgres;

--
-- Name: artist_group_members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_group_members_id_seq OWNED BY public.artist_group_members.id;


--
-- Name: artist_institution_details; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_institution_details (
    id bigint NOT NULL,
    user_id bigint,
    institution_name character varying(100) NOT NULL,
    institution_type character varying(100) NOT NULL,
    other_institution_type character varying(255),
    establishment_year integer,
    institution_registration_type character varying(100),
    registration_number character varying(255),
    art_form_id character varying(255),
    other_art_form character varying(255),
    website character varying(2048),
    institution_description text,
    identity_document character varying(255),
    authorization_letter character varying(255),
    cultural_activities text,
    training_research_activities text,
    language_id text,
    associated_artists bigint,
    institution_logo character varying(255),
    brochure_path character varying(255),
    major_events text,
    awards text,
    collaborations text,
    portfolio_link character varying(255),
    registration_certificate character varying(255),
    supporting_documents text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    sub_category character varying(150),
    hosts_programmes character varying(20),
    programme_types text,
    audience_size character varying(50),
    venue_availability character varying(100),
    venue_types text,
    venue_facilities text,
    venue_locations character varying(500),
    public_profile boolean DEFAULT false NOT NULL,
    authorisation_declared_at timestamp(0) without time zone,
    declaration_accepted_at timestamp(0) without time zone,
    id_proof_type character varying(30)
);


ALTER TABLE public.artist_institution_details OWNER TO postgres;

--
-- Name: artist_institution_details_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_institution_details ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_institution_details_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_institution_portfolio_links; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_institution_portfolio_links (
    id bigint NOT NULL,
    institution_detail_id bigint CONSTRAINT artist_institution_portfolio_lin_institution_detail_id_not_null NOT NULL,
    portfolio_link character varying(2048) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_institution_portfolio_links OWNER TO postgres;

--
-- Name: artist_institution_portfolio_links_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_institution_portfolio_links ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_institution_portfolio_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_performance_calls; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_performance_calls (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    mode character varying(10) NOT NULL,
    scheduled_at timestamp(0) without time zone NOT NULL,
    venue character varying(500),
    meeting_link character varying(2048),
    instructions text,
    status character varying(12) DEFAULT 'scheduled'::character varying NOT NULL,
    remarks text,
    created_by bigint,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    art_centre_id bigint
);


ALTER TABLE public.artist_performance_calls OWNER TO postgres;

--
-- Name: artist_performance_calls_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_performance_calls_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_performance_calls_id_seq OWNER TO postgres;

--
-- Name: artist_performance_calls_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_performance_calls_id_seq OWNED BY public.artist_performance_calls.id;


--
-- Name: artist_portfolio_links; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_portfolio_links (
    id bigint NOT NULL,
    registration_type smallint NOT NULL,
    registration_id bigint NOT NULL,
    portfolio_link character varying(2048) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_portfolio_links OWNER TO postgres;

--
-- Name: COLUMN artist_portfolio_links.registration_type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_portfolio_links.registration_type IS '5= Artist, 6 = Artist Group, 7 = Institutional Artist';


--
-- Name: artist_portfolio_links_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_portfolio_links ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_portfolio_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_profile_revision_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_profile_revision_events (
    id bigint NOT NULL,
    revision_id bigint,
    user_id bigint NOT NULL,
    actor_id bigint,
    action character varying(30) NOT NULL,
    changes jsonb,
    remarks text,
    ip_address character varying(45),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_profile_revision_events OWNER TO postgres;

--
-- Name: artist_profile_revision_events_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_profile_revision_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_profile_revision_events_id_seq OWNER TO postgres;

--
-- Name: artist_profile_revision_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_profile_revision_events_id_seq OWNED BY public.artist_profile_revision_events.id;


--
-- Name: artist_profile_revisions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_profile_revisions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    registration_type smallint NOT NULL,
    revision_number integer NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying NOT NULL,
    snapshot jsonb NOT NULL,
    submitted_by bigint,
    submitted_at timestamp(0) without time zone,
    decided_by bigint,
    decided_at timestamp(0) without time zone,
    remarks text,
    ip_address character varying(45),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_profile_revisions OWNER TO postgres;

--
-- Name: artist_profile_revisions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_profile_revisions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_profile_revisions_id_seq OWNER TO postgres;

--
-- Name: artist_profile_revisions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_profile_revisions_id_seq OWNED BY public.artist_profile_revisions.id;


--
-- Name: artist_registrations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_registrations (
    id bigint NOT NULL,
    user_id bigint,
    art_form_id bigint,
    other_art_form character varying(255),
    subgenre_id bigint,
    other_subgenre character varying(255),
    years_of_practice smallint,
    teacher_guru character varying(255),
    language_id text,
    biography text,
    institutional_affiliation character varying(255),
    profile_photo character varying(255),
    portfolio_link character varying(2048),
    identity_document character varying(255),
    awards text,
    consent smallint DEFAULT 0 NOT NULL,
    public_profile smallint DEFAULT 0 NOT NULL,
    status character varying(30) DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    stage_name character varying(150),
    art_tradition character varying(255),
    declaration_accepted_at timestamp(0) without time zone,
    id_proof_type character varying(30),
    spoken_language_id character varying(500),
    gharana character varying(255),
    subgenre_ids character varying(500)
);


ALTER TABLE public.artist_registrations OWNER TO postgres;

--
-- Name: artist_registrations_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_registrations ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_registrations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: artist_social_links; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_social_links (
    id bigint NOT NULL,
    registration_type bigint NOT NULL,
    registration_id bigint NOT NULL,
    social_link character varying(2048) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    platform character varying(30)
);


ALTER TABLE public.artist_social_links OWNER TO postgres;

--
-- Name: artist_social_links_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.artist_social_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.artist_social_links_id_seq OWNER TO postgres;

--
-- Name: artist_social_links_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.artist_social_links_id_seq OWNED BY public.artist_social_links.id;


--
-- Name: artist_status_histories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.artist_status_histories (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    registration_type smallint NOT NULL,
    old_status smallint DEFAULT 0 NOT NULL,
    new_status smallint NOT NULL,
    remarks text,
    created_by bigint,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.artist_status_histories OWNER TO postgres;

--
-- Name: COLUMN artist_status_histories.user_id; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.user_id IS 'Reference to users.id';


--
-- Name: COLUMN artist_status_histories.registration_type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.registration_type IS '5=Individual, 6=Group, 7=Institutional';


--
-- Name: COLUMN artist_status_histories.old_status; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.old_status IS '0=Pending, 1=Approved, 2=Rejected';


--
-- Name: COLUMN artist_status_histories.new_status; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.new_status IS '0=Pending, 1=Approved, 2=Rejected';


--
-- Name: COLUMN artist_status_histories.remarks; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.remarks IS 'Approval remarks or rejection reason';


--
-- Name: COLUMN artist_status_histories.created_by; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.created_by IS 'User ID who performed the action';


--
-- Name: COLUMN artist_status_histories.updated_by; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.artist_status_histories.updated_by IS 'User ID who last updated the record';


--
-- Name: artist_status_histories_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.artist_status_histories ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.artist_status_histories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: assets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.assets (
    id integer NOT NULL,
    url character varying(255) NOT NULL,
    size integer,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.assets OWNER TO postgres;

--
-- Name: COLUMN assets.url; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.assets.url IS 'Url stores for assets';


--
-- Name: assets_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.assets ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.assets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: banners; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.banners (
    id integer NOT NULL,
    priority_ordering integer DEFAULT 0,
    assets_id smallint NOT NULL,
    title text,
    active smallint DEFAULT 1 NOT NULL,
    created_by integer DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.banners OWNER TO postgres;

--
-- Name: banners_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.banners ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.banners_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: booking_matches; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.booking_matches (
    id bigint NOT NULL,
    requirement_id bigint NOT NULL,
    artist_id bigint NOT NULL,
    email_status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    notified_at timestamp(0) without time zone,
    email_error character varying(255),
    interest character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    interest_note text,
    responded_at timestamp(0) without time zone,
    booking_status character varying(20),
    confirmed_via character varying(10),
    confirmed_on date,
    agreed_fee character varying(100),
    booking_remarks text,
    booked_by bigint,
    booked_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    source character varying(20) DEFAULT 'matched'::character varying NOT NULL,
    invited_at timestamp(0) without time zone,
    invite_message text,
    saved_at timestamp(0) without time zone,
    rating smallint,
    feedback text,
    feedback_at timestamp(0) without time zone,
    partner_performed boolean,
    artist_performed boolean,
    artist_rating smallint,
    artist_feedback text,
    artist_feedback_at timestamp(0) without time zone,
    completed_by character varying(20),
    completed_at timestamp(0) without time zone
);


ALTER TABLE public.booking_matches OWNER TO postgres;

--
-- Name: booking_matches_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.booking_matches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.booking_matches_id_seq OWNER TO postgres;

--
-- Name: booking_matches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.booking_matches_id_seq OWNED BY public.booking_matches.id;


--
-- Name: booking_media; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.booking_media (
    id bigint NOT NULL,
    requirement_id bigint NOT NULL,
    uploaded_by bigint NOT NULL,
    media_type character varying(10) NOT NULL,
    path character varying(255),
    url character varying(500),
    caption character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.booking_media OWNER TO postgres;

--
-- Name: booking_media_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.booking_media_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.booking_media_id_seq OWNER TO postgres;

--
-- Name: booking_media_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.booking_media_id_seq OWNED BY public.booking_media.id;


--
-- Name: booking_requirement_slots; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.booking_requirement_slots (
    id bigint NOT NULL,
    requirement_id bigint NOT NULL,
    "position" smallint DEFAULT '0'::smallint NOT NULL,
    art_form_ids jsonb NOT NULL,
    artist_type smallint,
    sub_art_form_id bigint,
    language_id bigint,
    performers_needed integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    sub_art_form_ids jsonb
);


ALTER TABLE public.booking_requirement_slots OWNER TO postgres;

--
-- Name: booking_requirement_slots_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.booking_requirement_slots_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.booking_requirement_slots_id_seq OWNER TO postgres;

--
-- Name: booking_requirement_slots_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.booking_requirement_slots_id_seq OWNED BY public.booking_requirement_slots.id;


--
-- Name: booking_requirements; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.booking_requirements (
    id bigint NOT NULL,
    reference character varying(30) NOT NULL,
    organisation_id bigint NOT NULL,
    title character varying(200) NOT NULL,
    programme_type character varying(100),
    art_form_id bigint NOT NULL,
    sub_art_form_id bigint,
    artist_type smallint,
    language_id bigint,
    performers_needed smallint,
    event_date date NOT NULL,
    event_end_date date,
    event_time character varying(50),
    duration character varying(100),
    venue character varying(255) NOT NULL,
    city character varying(100),
    state_id bigint NOT NULL,
    district_id bigint,
    match_scope character varying(10) DEFAULT 'state'::character varying NOT NULL,
    audience_size character varying(50),
    budget character varying(150),
    description text NOT NULL,
    technical_requirements text,
    respond_by date,
    contact_name character varying(150) NOT NULL,
    contact_mobile character varying(15) NOT NULL,
    contact_email character varying(191) NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying NOT NULL,
    published_at timestamp(0) without time zone,
    closed_at timestamp(0) without time zone,
    close_reason text,
    closed_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    end_time character varying(50),
    visibility character varying(20) DEFAULT 'public'::character varying NOT NULL,
    artist_requirements text,
    additional_instructions text,
    venue_map_url character varying(500),
    contact_email_verified_at timestamp(0) without time zone,
    contact_mobile_verified_at timestamp(0) without time zone,
    selected_artist_ids character varying(255)
);


ALTER TABLE public.booking_requirements OWNER TO postgres;

--
-- Name: booking_requirements_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.booking_requirements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.booking_requirements_id_seq OWNER TO postgres;

--
-- Name: booking_requirements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.booking_requirements_id_seq OWNED BY public.booking_requirements.id;


--
-- Name: contents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.contents (
    id integer NOT NULL,
    menu_id integer,
    slug text,
    title text,
    content text,
    is_active smallint DEFAULT 1 NOT NULL,
    created_by integer,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.contents OWNER TO postgres;

--
-- Name: contents_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.contents ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.contents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: countries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.countries (
    id bigint NOT NULL,
    country_code integer,
    phone_code character varying(10),
    name character varying(150) NOT NULL,
    alpha_2 character(2),
    alpha_3 character(3),
    iso_3166_2 character varying(30),
    region character varying(100),
    sub_region character varying(100),
    intermediate_region character varying(100),
    region_code integer,
    sub_region_code integer,
    intermediate_region_code integer,
    flag_image character varying(255),
    status integer DEFAULT 1 NOT NULL,
    type integer,
    brics_flag integer,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.countries OWNER TO postgres;

--
-- Name: COLUMN countries.type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.countries.type IS '1 is BRICS Member Countries, 2 is BRICS Partner Countries';


--
-- Name: COLUMN countries.brics_flag; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.countries.brics_flag IS '0 = deactive, 1 is active';


--
-- Name: countries_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.countries ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.countries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: data_requests; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.data_requests (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    role smallint,
    type character varying(20) NOT NULL,
    fields text,
    details text,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    resolution text,
    resolved_by bigint,
    resolved_at timestamp(0) without time zone,
    ip_address character varying(45),
    user_agent character varying(500),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.data_requests OWNER TO postgres;

--
-- Name: data_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.data_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.data_requests_id_seq OWNER TO postgres;

--
-- Name: data_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.data_requests_id_seq OWNED BY public.data_requests.id;


--
-- Name: districts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.districts (
    id integer NOT NULL,
    "StateCode" integer,
    "StateName" character varying(45),
    "DistrictCode" integer NOT NULL,
    "DistrictName_copy" character varying(45),
    "CreatedBy" character varying(45),
    "CreatedOn" timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP,
    "DistrictName" character varying(45)
);


ALTER TABLE public.districts OWNER TO postgres;

--
-- Name: districts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.districts ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.districts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: documents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.documents (
    id integer NOT NULL,
    assets_id integer,
    parent_menu_id integer NOT NULL,
    title text,
    description text,
    document_type integer,
    document_url character varying(555),
    publish_start_date timestamp(0) without time zone,
    publish_end_date timestamp(0) without time zone,
    sortorder integer,
    active smallint,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.documents OWNER TO postgres;

--
-- Name: COLUMN documents.document_type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.documents.document_type IS '1 is File , 2 is URl';


--
-- Name: COLUMN documents.active; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.documents.active IS '0-Inactive,1-Active';


--
-- Name: documents_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.documents ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.documents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: email_otps; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.email_otps (
    id bigint NOT NULL,
    email character varying(255) NOT NULL,
    purpose character varying(50) NOT NULL,
    otp_hash character varying(255) NOT NULL,
    attempts smallint DEFAULT 0 NOT NULL,
    expires_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_sent_at timestamp(0) without time zone,
    verified_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.email_otps OWNER TO postgres;

--
-- Name: email_otps_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.email_otps ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.email_otps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: engagement_partner_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.engagement_partner_profiles (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    organisation_name character varying(200) NOT NULL,
    partner_type character varying(60) NOT NULL,
    contact_person text NOT NULL,
    designation character varying(100),
    description text,
    address text,
    state_id bigint,
    district_id bigint,
    city character varying(100),
    pincode character varying(6),
    official_email text,
    contact_number text,
    website character varying(255),
    logo_path character varying(255),
    document_path character varying(255),
    document_name character varying(150),
    completed_at timestamp(0) without time zone,
    verified_at timestamp(0) without time zone,
    verified_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    social_links json,
    document_no text
);


ALTER TABLE public.engagement_partner_profiles OWNER TO postgres;

--
-- Name: engagement_partner_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.engagement_partner_profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.engagement_partner_profiles_id_seq OWNER TO postgres;

--
-- Name: engagement_partner_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.engagement_partner_profiles_id_seq OWNED BY public.engagement_partner_profiles.id;


--
-- Name: event_country_states; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.event_country_states (
    country_id bigint NOT NULL,
    state_code integer NOT NULL
);


ALTER TABLE public.event_country_states OWNER TO postgres;

--
-- Name: event_media; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.event_media (
    id bigint NOT NULL,
    event_id integer NOT NULL,
    assets_id integer,
    media_type character varying(20) NOT NULL,
    video_url character varying(500),
    caption character varying(250),
    is_active smallint DEFAULT 1 NOT NULL,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    CONSTRAINT event_media_media_type_check CHECK (((media_type)::text = ANY (ARRAY[('photo'::character varying)::text, ('video'::character varying)::text, ('youtube'::character varying)::text])))
);


ALTER TABLE public.event_media OWNER TO postgres;

--
-- Name: event_media_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.event_media ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.event_media_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.events (
    id integer NOT NULL,
    country_id bigint,
    region_id integer,
    city character varying(255),
    title character varying(255) NOT NULL,
    venue character varying(255) NOT NULL,
    event_description text NOT NULL,
    event_date timestamp(0) without time zone NOT NULL,
    event_time character varying(55),
    event_end_date timestamp(0) without time zone,
    event_end_time character varying(55),
    organised_by character varying(150),
    mobile character varying(20),
    other_mobile character varying(20),
    email character varying(150),
    address text NOT NULL,
    pincode character varying(20),
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    is_active smallint DEFAULT 1 NOT NULL,
    is_deleted smallint DEFAULT 0 NOT NULL,
    deleted_by integer,
    deleted_at timestamp(0) without time zone,
    lang_id integer DEFAULT 1 NOT NULL,
    state_id integer,
    district_id integer
);


ALTER TABLE public.events OWNER TO postgres;

--
-- Name: events_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.events ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: form_field_options; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.form_field_options (
    id bigint NOT NULL,
    name character varying(255) NOT NULL,
    "values" json NOT NULL,
    active integer DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.form_field_options OWNER TO postgres;

--
-- Name: form_field_options_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.form_field_options_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.form_field_options_id_seq OWNER TO postgres;

--
-- Name: form_field_options_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.form_field_options_id_seq OWNED BY public.form_field_options.id;


--
-- Name: forms; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.forms (
    id bigint NOT NULL,
    scheme_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    scheme_icon character varying(255) NOT NULL,
    slug character varying(255) NOT NULL,
    active integer DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.forms OWNER TO postgres;

--
-- Name: forms_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.forms_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.forms_id_seq OWNER TO postgres;

--
-- Name: forms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.forms_id_seq OWNED BY public.forms.id;


--
-- Name: galleries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.galleries (
    id bigint NOT NULL,
    assets_id integer,
    type character varying(50),
    title character varying(255) NOT NULL,
    date date,
    sortorder integer DEFAULT 0 NOT NULL,
    active smallint DEFAULT 1 NOT NULL,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    is_deleted smallint DEFAULT 0 NOT NULL,
    deleted_by integer,
    deleted_at timestamp(0) without time zone,
    location character varying(150),
    video_url character varying(500)
);


ALTER TABLE public.galleries OWNER TO postgres;

--
-- Name: galleries_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.galleries ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.galleries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: institution_types; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.institution_types (
    id bigint NOT NULL,
    name character varying(255) NOT NULL,
    status smallint DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.institution_types OWNER TO postgres;

--
-- Name: institution_types_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.institution_types ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.institution_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: login_histories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.login_histories (
    id bigint NOT NULL,
    user_id bigint,
    regno character varying(255),
    ip_address character varying(45),
    user_agent text,
    device character varying(255),
    browser character varying(255),
    platform character varying(255),
    is_success smallint DEFAULT 0 NOT NULL,
    logged_in_at timestamp(0) without time zone,
    logged_out_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.login_histories OWNER TO postgres;

--
-- Name: login_histories_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.login_histories ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.login_histories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: menu_items; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.menu_items (
    id integer NOT NULL,
    title character varying(255) NOT NULL,
    target character varying(55) NOT NULL,
    url character varying(255),
    parent_id integer,
    order_index integer,
    is_main integer,
    is_footer integer,
    type integer NOT NULL,
    active integer DEFAULT 1 NOT NULL,
    created_by integer,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    footer_order integer,
    description character varying(120),
    icon character varying(40)
);


ALTER TABLE public.menu_items OWNER TO postgres;

--
-- Name: COLUMN menu_items.type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.menu_items.type IS '1-Document,2-Custom Page';


--
-- Name: COLUMN menu_items.active; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.menu_items.active IS '1-Active,0-Inactive';


--
-- Name: menu_items_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.menu_items ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.menu_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: message_templates; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.message_templates (
    id bigint NOT NULL,
    channel character varying(10) NOT NULL,
    code character varying(80) NOT NULL,
    sr_no smallint,
    module_name character varying(100) NOT NULL,
    title character varying(200) NOT NULL,
    subject character varying(255),
    body text NOT NULL,
    receiver character varying(255),
    placeholders jsonb,
    default_subject character varying(255),
    default_body text NOT NULL,
    dlt_template_id character varying(50),
    active boolean DEFAULT true NOT NULL,
    locked boolean DEFAULT false NOT NULL,
    proposed boolean DEFAULT false NOT NULL,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.message_templates OWNER TO postgres;

--
-- Name: message_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.message_templates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.message_templates_id_seq OWNER TO postgres;

--
-- Name: message_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.message_templates_id_seq OWNED BY public.message_templates.id;


--
-- Name: migrations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.migrations (
    id bigint NOT NULL,
    migration character varying(255) NOT NULL,
    batch integer NOT NULL
);


ALTER TABLE public.migrations OWNER TO postgres;

--
-- Name: migrations_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.migrations ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.migrations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ministers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ministers (
    id integer NOT NULL,
    priority_ordering integer DEFAULT 0,
    assets_id smallint NOT NULL,
    name character varying(55),
    designation character varying(55),
    active smallint DEFAULT 1 NOT NULL,
    created_by integer DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.ministers OWNER TO postgres;

--
-- Name: ministers_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.ministers ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.ministers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: mobile_otps; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.mobile_otps (
    id bigint NOT NULL,
    mobile character varying(15) NOT NULL,
    purpose character varying(40) NOT NULL,
    otp_hash character varying(255) NOT NULL,
    attempts smallint DEFAULT '0'::smallint NOT NULL,
    expires_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_sent_at timestamp(0) without time zone,
    verified_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.mobile_otps OWNER TO postgres;

--
-- Name: mobile_otps_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.mobile_otps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mobile_otps_id_seq OWNER TO postgres;

--
-- Name: mobile_otps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.mobile_otps_id_seq OWNED BY public.mobile_otps.id;


--
-- Name: modules; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.modules (
    id integer NOT NULL,
    module_id integer NOT NULL,
    parent_id integer,
    module_name character varying(255),
    page_url character varying(255),
    "position" integer NOT NULL,
    icon_name character varying(50) DEFAULT 'list-ul'::character varying NOT NULL,
    active integer DEFAULT 0 NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.modules OWNER TO postgres;

--
-- Name: modules_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.modules ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.modules_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: newsletter_notifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.newsletter_notifications (
    id bigint NOT NULL,
    category character varying(50) NOT NULL,
    reference_id bigint NOT NULL,
    newsletter_subscriber_id bigint NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    attempts smallint DEFAULT '0'::smallint NOT NULL,
    send_count smallint DEFAULT '0'::smallint NOT NULL,
    last_trigger character varying(20),
    sent_at timestamp(0) without time zone,
    last_attempt_at timestamp(0) without time zone,
    last_error character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.newsletter_notifications OWNER TO postgres;

--
-- Name: newsletter_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.newsletter_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.newsletter_notifications_id_seq OWNER TO postgres;

--
-- Name: newsletter_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.newsletter_notifications_id_seq OWNED BY public.newsletter_notifications.id;


--
-- Name: newsletter_subscribers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.newsletter_subscribers (
    id bigint NOT NULL,
    email character varying(191) NOT NULL,
    verification_token character(64),
    verification_sent_at timestamp(0) without time zone,
    is_verified boolean DEFAULT false NOT NULL,
    verified_at timestamp(0) without time zone,
    status smallint DEFAULT '0'::smallint NOT NULL,
    notify_upcoming_events boolean DEFAULT true NOT NULL,
    subscribed_at timestamp(0) without time zone,
    unsubscribed_at timestamp(0) without time zone,
    ip_address character varying(45),
    user_agent character varying(255),
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.newsletter_subscribers OWNER TO postgres;

--
-- Name: newsletter_subscribers_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.newsletter_subscribers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.newsletter_subscribers_id_seq OWNER TO postgres;

--
-- Name: newsletter_subscribers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.newsletter_subscribers_id_seq OWNED BY public.newsletter_subscribers.id;


--
-- Name: partner_shortlists; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.partner_shortlists (
    id bigint NOT NULL,
    partner_id bigint NOT NULL,
    artist_id bigint NOT NULL,
    note character varying(500),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.partner_shortlists OWNER TO postgres;

--
-- Name: partner_shortlists_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.partner_shortlists_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.partner_shortlists_id_seq OWNER TO postgres;

--
-- Name: partner_shortlists_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.partner_shortlists_id_seq OWNED BY public.partner_shortlists.id;


--
-- Name: password_reset_tokens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.password_reset_tokens (
    email character varying(255) NOT NULL,
    token character varying(255) NOT NULL,
    created_at timestamp(0) without time zone
);


ALTER TABLE public.password_reset_tokens OWNER TO postgres;

--
-- Name: permissions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.permissions (
    id integer NOT NULL,
    role_id integer NOT NULL,
    module_id integer NOT NULL,
    can_view smallint DEFAULT 0,
    can_create smallint DEFAULT 0,
    can_edit smallint DEFAULT 0,
    can_delete smallint DEFAULT 0,
    can_view_column smallint DEFAULT 0,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.permissions OWNER TO postgres;

--
-- Name: permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.permissions ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: registration_number_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.registration_number_history (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    old_regno character varying(50),
    new_regno character varying(50) NOT NULL,
    changed_at timestamp(0) without time zone NOT NULL
);


ALTER TABLE public.registration_number_history OWNER TO postgres;

--
-- Name: registration_number_history_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.registration_number_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.registration_number_history_id_seq OWNER TO postgres;

--
-- Name: registration_number_history_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.registration_number_history_id_seq OWNED BY public.registration_number_history.id;


--
-- Name: registration_number_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.registration_number_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.registration_number_seq OWNER TO postgres;

--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    id bigint NOT NULL,
    role_id integer NOT NULL,
    name character varying(255) NOT NULL,
    active integer DEFAULT 1 NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    deleted_at timestamp(0) without time zone,
    two_factor_login boolean DEFAULT false NOT NULL
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.roles ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: schemes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.schemes (
    id bigint NOT NULL,
    scheme_id integer NOT NULL,
    name character varying(255) NOT NULL,
    active integer NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.schemes OWNER TO postgres;

--
-- Name: schemes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.schemes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.schemes_id_seq OWNER TO postgres;

--
-- Name: schemes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.schemes_id_seq OWNED BY public.schemes.id;


--
-- Name: site_visits; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.site_visits (
    id bigint NOT NULL,
    visited_on date NOT NULL,
    hits bigint DEFAULT '0'::bigint NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.site_visits OWNER TO postgres;

--
-- Name: site_visits_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.site_visits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.site_visits_id_seq OWNER TO postgres;

--
-- Name: site_visits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.site_visits_id_seq OWNED BY public.site_visits.id;


--
-- Name: states; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.states (
    id integer NOT NULL,
    "StateCode" integer,
    "MapCode" character varying(100),
    "StateName" character varying(55) NOT NULL,
    "ShortName" character varying(10) NOT NULL,
    "CreatedBy" character varying(45),
    "CreatedOn" timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.states OWNER TO postgres;

--
-- Name: states_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.states ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.states_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: testimonials; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.testimonials (
    id bigint NOT NULL,
    assets_id integer,
    name character varying(150) NOT NULL,
    age smallint,
    address character varying(250),
    testimonial text NOT NULL,
    sortorder integer DEFAULT 0 NOT NULL,
    active smallint DEFAULT 1 NOT NULL,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.testimonials OWNER TO postgres;

--
-- Name: testimonials_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.testimonials ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.testimonials_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: universities; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.universities (
    id integer NOT NULL,
    rank character varying(5),
    institute_name character varying(255),
    country_code character varying(5),
    country_name character varying(255),
    year integer NOT NULL,
    score numeric(5,2),
    active integer DEFAULT 1 NOT NULL
);


ALTER TABLE public.universities OWNER TO postgres;

--
-- Name: user_consents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_consents (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    role smallint,
    purpose_code character varying(40) NOT NULL,
    notice_version character varying(20) NOT NULL,
    is_granted boolean NOT NULL,
    source character varying(40),
    ip_address character varying(45),
    user_agent character varying(500),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.user_consents OWNER TO postgres;

--
-- Name: user_consents_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_consents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_consents_id_seq OWNER TO postgres;

--
-- Name: user_consents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_consents_id_seq OWNED BY public.user_consents.id;


--
-- Name: user_notifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_notifications (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    title character varying(200) NOT NULL,
    body character varying(1000),
    url character varying(255),
    read_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.user_notifications OWNER TO postgres;

--
-- Name: user_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_notifications_id_seq OWNER TO postgres;

--
-- Name: user_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_notifications_id_seq OWNED BY public.user_notifications.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    regno character varying(100),
    role_id integer NOT NULL,
    country_id integer,
    region_id integer,
    city character varying(255),
    full_name character varying(255),
    email text,
    mobile text,
    gender text,
    dob text,
    designation character varying(255),
    address text,
    pincode character varying(55),
    password character varying(555) NOT NULL,
    email_verified_at timestamp(0) without time zone,
    mobile_verified_at timestamp(0) without time zone,
    active integer DEFAULT 0 NOT NULL,
    verified_status integer DEFAULT 0,
    last_login_at timestamp(0) without time zone,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    father_name character varying(255),
    firstname character varying(100),
    lastname character varying(100),
    state integer,
    district integer,
    account_name character varying(255),
    organisation_type character varying(100),
    terms_accepted_at timestamp(0) without time zone,
    privacy_accepted_at timestamp(0) without time zone,
    policy_version character varying(20),
    profile_completed boolean DEFAULT false NOT NULL,
    zcc_id bigint,
    registration_rejections smallint DEFAULT '0'::smallint NOT NULL,
    resubmit_after timestamp(0) without time zone,
    registration_blocked_at timestamp(0) without time zone,
    preferred_zcc_id bigint,
    assigned_zcc_id bigint,
    owner_user_id bigint,
    email_hash character varying(64),
    phone_hash character varying(64),
    account_status character varying(20),
    account_status_reason text,
    account_status_until date,
    account_status_at timestamp(0) without time zone,
    account_status_by bigint
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: COLUMN users.active; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.users.active IS '0 is inactive, 1 is active';


--
-- Name: COLUMN users.verified_status; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.users.verified_status IS '0 is pending, 1 is varivired, 2 is rejected';


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.users ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: videos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.videos (
    id bigint NOT NULL,
    title character varying(255) NOT NULL,
    video_type smallint NOT NULL,
    video_url character varying(500),
    assets_id integer,
    date date,
    sortorder integer DEFAULT 0 NOT NULL,
    active smallint DEFAULT 1 NOT NULL,
    created_by integer,
    updated_by integer,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    is_deleted smallint DEFAULT 0 NOT NULL,
    deleted_by integer,
    deleted_at timestamp(0) without time zone
);


ALTER TABLE public.videos OWNER TO postgres;

--
-- Name: COLUMN videos.video_type; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.videos.video_type IS '1=YouTube, 2=Uploaded MP4';


--
-- Name: videos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.videos ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.videos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: workshops; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.workshops (
    id bigint NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    art_form_ids character varying(1000) NOT NULL,
    state_id bigint NOT NULL,
    district_id bigint,
    venue character varying(500) NOT NULL,
    map_url character varying(2048),
    starts_at timestamp(0) without time zone NOT NULL,
    ends_at timestamp(0) without time zone NOT NULL,
    seats integer,
    contact_person character varying(150),
    contact_mobile character varying(10),
    contact_email character varying(191),
    attachment character varying(255),
    zcc_id bigint,
    status smallint DEFAULT '1'::smallint NOT NULL,
    created_by bigint,
    updated_by bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.workshops OWNER TO postgres;

--
-- Name: workshops_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.workshops_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.workshops_id_seq OWNER TO postgres;

--
-- Name: workshops_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.workshops_id_seq OWNED BY public.workshops.id;


--
-- Name: zcc_states; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.zcc_states (
    id bigint NOT NULL,
    zcc_id bigint NOT NULL,
    state_id bigint NOT NULL,
    region_id bigint,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.zcc_states OWNER TO postgres;

--
-- Name: zcc_states_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.zcc_states_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.zcc_states_id_seq OWNER TO postgres;

--
-- Name: zcc_states_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.zcc_states_id_seq OWNED BY public.zcc_states.id;


--
-- Name: zcc_status_corrections; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.zcc_status_corrections (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    old_status smallint NOT NULL,
    new_status smallint NOT NULL,
    corrected_at timestamp(0) without time zone NOT NULL
);


ALTER TABLE public.zcc_status_corrections OWNER TO postgres;

--
-- Name: zcc_status_corrections_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.zcc_status_corrections_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.zcc_status_corrections_id_seq OWNER TO postgres;

--
-- Name: zcc_status_corrections_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.zcc_status_corrections_id_seq OWNED BY public.zcc_status_corrections.id;


--
-- Name: zcc_transfers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.zcc_transfers (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    from_zcc_id bigint,
    to_zcc_id bigint NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    reason text NOT NULL,
    requested_by bigint NOT NULL,
    decided_by bigint,
    decided_at timestamp(0) without time zone,
    decision_remarks text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


ALTER TABLE public.zcc_transfers OWNER TO postgres;

--
-- Name: zcc_transfers_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.zcc_transfers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.zcc_transfers_id_seq OWNER TO postgres;

--
-- Name: zcc_transfers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.zcc_transfers_id_seq OWNED BY public.zcc_transfers.id;


--
-- Name: zonal_cultural_centres; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.zonal_cultural_centres (
    id bigint NOT NULL,
    code character varying(10) NOT NULL,
    name character varying(150) NOT NULL,
    headquarters character varying(100) NOT NULL,
    contact_person character varying(150),
    contact_designation character varying(150),
    contact_mobile character varying(15),
    contact_mobile_alt character varying(15),
    contact_email character varying(191),
    "position" smallint DEFAULT '0'::smallint NOT NULL,
    status smallint DEFAULT '1'::smallint NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    building_photo character varying(255),
    kind character varying(20) DEFAULT 'zcc'::character varying NOT NULL
);


ALTER TABLE public.zonal_cultural_centres OWNER TO postgres;

--
-- Name: zonal_cultural_centres_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.zonal_cultural_centres_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.zonal_cultural_centres_id_seq OWNER TO postgres;

--
-- Name: zonal_cultural_centres_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.zonal_cultural_centres_id_seq OWNED BY public.zonal_cultural_centres.id;


--
-- Name: account_status_histories id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_status_histories ALTER COLUMN id SET DEFAULT nextval('public.account_status_histories_id_seq'::regclass);


--
-- Name: activity_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.activity_logs ALTER COLUMN id SET DEFAULT nextval('public.activity_logs_id_seq'::regclass);


--
-- Name: announcements id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.announcements ALTER COLUMN id SET DEFAULT nextval('public.announcements_id_seq'::regclass);


--
-- Name: art_centres id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_centres ALTER COLUMN id SET DEFAULT nextval('public.art_centres_id_seq'::regclass);


--
-- Name: artist_availabilities id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_availabilities ALTER COLUMN id SET DEFAULT nextval('public.artist_availabilities_id_seq'::regclass);


--
-- Name: artist_group_members id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_members ALTER COLUMN id SET DEFAULT nextval('public.artist_group_members_id_seq'::regclass);


--
-- Name: artist_performance_calls id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_performance_calls ALTER COLUMN id SET DEFAULT nextval('public.artist_performance_calls_id_seq'::regclass);


--
-- Name: artist_profile_revision_events id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revision_events ALTER COLUMN id SET DEFAULT nextval('public.artist_profile_revision_events_id_seq'::regclass);


--
-- Name: artist_profile_revisions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revisions ALTER COLUMN id SET DEFAULT nextval('public.artist_profile_revisions_id_seq'::regclass);


--
-- Name: artist_social_links id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_social_links ALTER COLUMN id SET DEFAULT nextval('public.artist_social_links_id_seq'::regclass);


--
-- Name: booking_matches id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_matches ALTER COLUMN id SET DEFAULT nextval('public.booking_matches_id_seq'::regclass);


--
-- Name: booking_media id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_media ALTER COLUMN id SET DEFAULT nextval('public.booking_media_id_seq'::regclass);


--
-- Name: booking_requirement_slots id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirement_slots ALTER COLUMN id SET DEFAULT nextval('public.booking_requirement_slots_id_seq'::regclass);


--
-- Name: booking_requirements id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirements ALTER COLUMN id SET DEFAULT nextval('public.booking_requirements_id_seq'::regclass);


--
-- Name: data_requests id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.data_requests ALTER COLUMN id SET DEFAULT nextval('public.data_requests_id_seq'::regclass);


--
-- Name: engagement_partner_profiles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.engagement_partner_profiles ALTER COLUMN id SET DEFAULT nextval('public.engagement_partner_profiles_id_seq'::regclass);


--
-- Name: form_field_options id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.form_field_options ALTER COLUMN id SET DEFAULT nextval('public.form_field_options_id_seq'::regclass);


--
-- Name: forms id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forms ALTER COLUMN id SET DEFAULT nextval('public.forms_id_seq'::regclass);


--
-- Name: message_templates id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_templates ALTER COLUMN id SET DEFAULT nextval('public.message_templates_id_seq'::regclass);


--
-- Name: mobile_otps id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mobile_otps ALTER COLUMN id SET DEFAULT nextval('public.mobile_otps_id_seq'::regclass);


--
-- Name: newsletter_notifications id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_notifications ALTER COLUMN id SET DEFAULT nextval('public.newsletter_notifications_id_seq'::regclass);


--
-- Name: newsletter_subscribers id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_subscribers ALTER COLUMN id SET DEFAULT nextval('public.newsletter_subscribers_id_seq'::regclass);


--
-- Name: partner_shortlists id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.partner_shortlists ALTER COLUMN id SET DEFAULT nextval('public.partner_shortlists_id_seq'::regclass);


--
-- Name: registration_number_history id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.registration_number_history ALTER COLUMN id SET DEFAULT nextval('public.registration_number_history_id_seq'::regclass);


--
-- Name: schemes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.schemes ALTER COLUMN id SET DEFAULT nextval('public.schemes_id_seq'::regclass);


--
-- Name: site_visits id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.site_visits ALTER COLUMN id SET DEFAULT nextval('public.site_visits_id_seq'::regclass);


--
-- Name: user_consents id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_consents ALTER COLUMN id SET DEFAULT nextval('public.user_consents_id_seq'::regclass);


--
-- Name: user_notifications id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_notifications ALTER COLUMN id SET DEFAULT nextval('public.user_notifications_id_seq'::regclass);


--
-- Name: workshops id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.workshops ALTER COLUMN id SET DEFAULT nextval('public.workshops_id_seq'::regclass);


--
-- Name: zcc_states id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_states ALTER COLUMN id SET DEFAULT nextval('public.zcc_states_id_seq'::regclass);


--
-- Name: zcc_status_corrections id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_status_corrections ALTER COLUMN id SET DEFAULT nextval('public.zcc_status_corrections_id_seq'::regclass);


--
-- Name: zcc_transfers id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_transfers ALTER COLUMN id SET DEFAULT nextval('public.zcc_transfers_id_seq'::regclass);


--
-- Name: zonal_cultural_centres id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zonal_cultural_centres ALTER COLUMN id SET DEFAULT nextval('public.zonal_cultural_centres_id_seq'::regclass);


--
-- Data for Name: account_status_histories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.account_status_histories (id, user_id, action, old_status, new_status, reason, until, actor_id, actor_role, created_at) FROM stdin;
15	145	suspended	active	suspended	sdfsdf	\N	128	8	2026-12-18 14:58:11
16	145	reinstated	suspended	active	\N	\N	128	8	2026-12-18 15:00:01
17	141	revoked	active	revoked	Revoke testing	\N	128	8	2026-12-18 15:02:01
18	141	restored	revoked	active	\N	\N	1	1	2026-12-18 15:02:44
29	114	suspended	active	suspended	Testing	\N	155	12	2026-12-18 16:56:53
30	114	reinstated	suspended	active	\N	\N	155	12	2026-12-18 16:57:14
31	150	suspended	active	suspended	Testing	\N	128	8	2026-12-23 18:04:02
32	150	reinstated	suspended	active	\N	\N	128	8	2026-12-23 18:08:51
33	150	suspended	active	suspended	adsds	\N	128	8	2026-12-23 18:09:07
34	150	reinstated	suspended	active	\N	\N	128	8	2026-12-23 18:11:18
35	150	suspended	active	suspended	sdfsd	\N	1	1	2026-12-23 18:11:45
36	150	reinstated	suspended	active	\N	\N	1	1	2026-12-23 18:11:52
37	150	suspended	active	suspended	gh	\N	128	8	2026-12-23 18:16:50
38	150	reinstated	suspended	active	\N	\N	128	8	2026-12-23 18:17:27
39	145	suspended	active	suspended	Suspend Testing	\N	128	8	2026-12-23 18:18:32
40	145	reinstated	suspended	active	\N	\N	1	1	2026-12-24 16:02:15
\.


--
-- Data for Name: activity_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.activity_logs (id, user_id, role, event, area, subject_id, description, properties, method, route, ip_address, user_agent, created_at) FROM stdin;
90	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:56:25
91	155	12	suspended	account-status	114	Suspended the account #114	{"role": 11, "reason": "Testing"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-18 16:56:53
94	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:57:16
95	155	12	viewed	bookings	25	Viewed bookings #25	{"client": "web", "status": 200}	GET	/api/v1/bookings/{id}	10.18.97.186	node	2026-12-18 16:57:43
96	1	1	updated	message-templates	8	Updated message templates #8	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	PUT	/api/v1/message-templates/{id}	127.0.0.1	Symfony	2026-12-21 15:28:27
97	1	1	updated	message-templates	8	Updated message templates #8 (preview)	{"client": "web", "fields": ["body"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	127.0.0.1	Symfony	2026-12-21 15:28:27
108	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:39:42
117	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 17:38:03
118	1	1	updated	message-templates	93	Updated message templates #93 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/message-templates/{id}/status	192.168.56.1	node	2026-12-21 17:43:26
10	150	6	created	artist/profile	\N	Created artist › profile	{"client": "web", "fields": ["full_name", "mobile", "state_id", "district_id", "city", "pincode", "language_ids", "id_proof_type", "public_profile", "declaration", "privacy", "designation", "address", "group_name", "group_type_id", "total_members", "primary_art_form_id", "other_art_form_ids", "group_description", "social_links", "action"], "status": 200}	POST	/api/v1/artist/profile	::1	node	2026-12-18 13:20:31
11	150	6	created	artist/profile	\N	Created artist › profile	{"client": "web", "fields": ["city", "mobile", "address", "pincode", "privacy", "state_id", "full_name", "group_name", "declaration", "designation", "district_id", "language_ids", "group_type_id", "id_proof_type", "total_members", "public_profile", "group_description", "other_art_form_ids", "primary_art_form_id", "social_links", "action"], "status": 200}	POST	/api/v1/artist/profile	::1	node	2026-12-18 13:20:37
12	150	6	updated	public/visitors	\N	Updated public › visitors (hit)	{"client": "web", "status": 200}	POST	/api/v1/public/visitors/hit	::1	node	2026-12-18 14:13:37
13	128	8	viewed	profile-updates	26	Viewed profile updates #26	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	10.18.97.186	node	2026-12-18 14:19:27
14	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 14:19:45
119	1	1	updated	message-templates	63	Updated message templates #63 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/message-templates/{id}/status	192.168.56.1	node	2026-12-21 17:43:31
120	1	1	updated	message-templates	63	Updated message templates #63 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/message-templates/{id}/status	192.168.56.1	node	2026-12-21 17:43:45
121	1	1	updated	masters/artist-languages	2	Updated masters › artist languages #2	{"client": "web", "fields": ["country_id", "name", "iso_code", "status", "id", "created_at", "updated_at"], "status": 200}	POST	/api/v1/masters/artist-languages/{id}	192.168.56.1	node	2026-12-22 11:06:11
123	145	5	updated	public/visitors	\N	Updated public › visitors (hit)	{"client": "web", "status": 200}	POST	/api/v1/public/visitors/hit	::1	node	2026-12-22 11:17:17
124	1	1	updated	content	46	Updated content #46	{"client": "web", "fields": ["title", "menu", "cktext", "status", "id"], "status": 200}	POST	/api/v1/content/{id}	192.168.56.1	node	2026-12-22 12:51:35
125	1	1	updated	content	46	Updated content #46	{"client": "web", "fields": ["title", "menu", "cktext", "status", "id"], "status": 200}	POST	/api/v1/content/{id}	192.168.56.1	node	2026-12-22 12:52:01
130	1	1	updated	banners	9	Updated banners #9	{"client": "web", "fields": ["title", "ordering", "status", "file"], "status": 200}	POST	/api/v1/banners/{id}	192.168.56.1	node	2026-12-22 16:10:53
131	1	1	updated	banners	10	Updated banners #10	{"client": "web", "fields": ["title", "ordering", "status", "file"], "status": 200}	POST	/api/v1/banners/{id}	192.168.56.1	node	2026-12-22 16:11:11
133	1	1	updated	banners	10	Updated banners #10	{"client": "web", "fields": ["title", "ordering", "status"], "status": 200}	POST	/api/v1/banners/{id}	192.168.56.1	node	2026-12-22 16:12:09
134	1	1	updated	banners	7	Updated banners #7 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:12:16
135	1	1	updated	banners	8	Updated banners #8 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:12:21
138	128	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	192.168.56.1	node	2026-12-23 10:30:49
143	103	7	created	artist/group-members	\N	Created artist › group members	{"client": "web", "fields": ["regno", "member_role"], "status": 201}	POST	/api/v1/artist/group-members	10.18.97.186	node	2026-12-23 12:46:58
144	103	7	created	artist/group-members	\N	Created artist › group members	{"client": "web", "fields": ["regno", "member_role"], "status": 201}	POST	/api/v1/artist/group-members	10.18.97.186	node	2026-12-23 12:47:05
145	145	5	updated	privacy	\N	Updated privacy (directory)	{"client": "web", "fields": ["enabled"], "status": 200}	POST	/api/v1/privacy/directory	::1	node	2026-12-23 12:49:28
146	145	5	updated	privacy	\N	Updated privacy (directory)	{"client": "web", "fields": ["enabled"], "status": 200}	POST	/api/v1/privacy/directory	::1	node	2026-12-23 12:49:37
92	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:56:55
93	155	12	reinstated	account-status	114	Reinstated the account #114	{"role": 11}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-18 16:57:14
98	1	1	updated	message-templates	8	Updated message templates #8	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	PUT	/api/v1/message-templates/{id}	127.0.0.1	Symfony	2026-12-21 15:28:34
99	1	1	updated	message-templates	8	Updated message templates #8 (preview)	{"client": "web", "fields": ["body"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	127.0.0.1	Symfony	2026-12-21 15:28:34
109	1	1	updated	message-templates	2	Updated message templates #2	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	PUT	/api/v1/message-templates/{id}	127.0.0.1	Symfony	2026-12-21 15:40:58
110	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "status": 200}	POST	/api/v1/message-templates/{id}/preview	127.0.0.1	Symfony	2026-12-21 15:40:59
111	1	1	updated	message-templates	2	Updated message templates #2 (reset)	{"client": "web", "status": 200}	POST	/api/v1/message-templates/{id}/reset	127.0.0.1	Symfony	2026-12-21 15:40:59
122	1	1	updated	masters/artist-languages	2	Updated masters › artist languages #2	{"client": "web", "fields": ["country_id", "name", "iso_code", "status", "id", "created_at", "updated_at", "sort_order"], "status": 200}	POST	/api/v1/masters/artist-languages/{id}	192.168.56.1	node	2026-12-22 11:14:07
136	1	1	updated	banners	7	Updated banners #7 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:53:48
137	1	1	updated	banners	8	Updated banners #8 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:54:05
139	128	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	192.168.56.1	node	2026-12-23 11:47:24
43	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:25:38
44	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:25:43
45	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:25:46
46	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:25:58
47	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:26:27
48	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:26:53
53	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 14:57:55
55	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 14:58:20
56	128	8	reinstated	account-status	145	Reinstated the account #145	{"role": 5}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-18 15:00:01
61	1	1	viewed	artists	141	Viewed artists #141	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-18 15:02:21
62	1	1	restored	account-status	141	Restored the account #141	{"role": 5}	POST	/api/v1/account-status/{id}	192.168.56.1	node	2026-12-18 15:02:44
67	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 16:05:48
68	128	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:07:04
147	145	5	updated	artist/opportunities	25	Updated artist › opportunities #25 (feedback)	{"client": "web", "fields": ["performed", "rating", "feedback"], "status": 200}	POST	/api/v1/artist/opportunities/{id}/feedback	::1	node	2026-12-23 12:53:00
148	145	5	updated	privacy	\N	Updated privacy (requests)	{"client": "web", "fields": ["type", "confirm"], "status": 201}	POST	/api/v1/privacy/requests	::1	node	2026-12-23 12:55:32
149	1	1	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 12:56:59
150	1	1	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 12:57:35
152	128	8	viewed	data-requests	10	Viewed data requests #10	{"client": "web", "status": 200}	GET	/api/v1/data-requests/{id}	192.168.56.1	node	2026-12-23 12:59:43
153	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 13:00:30
159	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:09:28
160	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:09:56
161	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:09:58
162	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:10:00
49	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:35:45
50	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-18 14:36:05
51	128	8	viewed	artists	148	Viewed artists #148	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 14:50:46
57	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 15:00:03
59	128	8	revoked	account-status	141	Revoked the account #141	{"role": 5, "reason": "Revoke testing"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-18 15:02:02
64	128	8	viewed	artists	141	Viewed artists #141	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 15:02:53
66	1	1	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	192.168.56.1	node	2026-12-18 15:18:35
74	155	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:09:36
82	155	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:44:16
100	1	1	updated	message-templates	8	Updated message templates #8	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	PUT	/api/v1/message-templates/{id}	127.0.0.1	Symfony	2026-12-21 15:28:50
101	1	1	updated	message-templates	8	Updated message templates #8 (preview)	{"client": "web", "fields": ["body"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	127.0.0.1	Symfony	2026-12-21 15:28:51
102	1	1	updated	message-templates	8	Updated message templates #8 (test)	{"client": "web", "fields": ["to"], "status": 200}	POST	/api/v1/message-templates/{id}/test	127.0.0.1	Symfony	2026-12-21 15:28:51
103	1	1	updated	message-templates	8	Updated message templates #8 (reset)	{"client": "web", "status": 200}	POST	/api/v1/message-templates/{id}/reset	127.0.0.1	Symfony	2026-12-21 15:28:51
104	1	1	updated	message-templates	71	Updated message templates #71 (preview)	{"client": "web", "status": 200}	POST	/api/v1/message-templates/{id}/preview	127.0.0.1	Symfony	2026-12-21 15:28:51
105	1	1	updated	message-templates	75	Updated message templates #75 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/message-templates/{id}/status	127.0.0.1	Symfony	2026-12-21 15:28:51
106	1	1	updated	message-templates	75	Updated message templates #75 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/message-templates/{id}/status	127.0.0.1	Symfony	2026-12-21 15:28:51
112	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:48:16
116	1	1	updated	message-templates	27	Updated message templates #27 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 16:17:07
126	1	1	updated	banners	7	Updated banners #7 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:00:00
140	103	7	created	artist/profile	\N	Created artist › profile	{"client": "web", "fields": ["full_name", "mobile", "state_id", "district_id", "city", "pincode", "language_ids", "id_proof_type", "declaration", "privacy", "designation", "address", "institution_name", "category", "sub_category", "establishment_year", "website", "institution_description", "hosts_programmes", "programme_types", "authorisation", "social_links", "action", "identity_document"], "status": 200}	POST	/api/v1/artist/profile	10.18.97.186	node	2026-12-23 12:26:45
151	128	8	viewed	artists	146	Viewed artists #146	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 12:58:55
154	145	5	updated	privacy	10	Updated privacy #10 (withdraw)	{"client": "web", "status": 200}	POST	/api/v1/privacy/requests/{id}/withdraw	::1	node	2026-12-23 13:01:22
163	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:10:05
171	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:31
172	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:33
173	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:36
174	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:52
175	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:55
176	128	8	viewed	profile-updates	26	Viewed profile updates #26	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	10.18.97.186	node	2026-12-23 18:02:44
177	128	8	updated	profile-updates	26	Updated profile updates #26 (decision)	{"client": "web", "fields": ["decision", "remarks"], "status": 200}	POST	/api/v1/profile-updates/{id}/decision	10.18.97.186	node	2026-12-23 18:02:53
178	128	8	viewed	profile-updates	26	Viewed profile updates #26	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	10.18.97.186	node	2026-12-23 18:02:55
52	1	1	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-18 14:55:43
54	128	8	suspended	account-status	145	Suspended the account #145	{"role": 5, "reason": "sdfsdf"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-18 14:58:11
58	128	8	viewed	artists	141	Viewed artists #141	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 15:01:19
60	128	8	viewed	artists	141	Viewed artists #141	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-18 15:02:04
63	1	1	viewed	artists	141	Viewed artists #141	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-18 15:02:46
65	128	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 15:18:20
107	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:38:40
113	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:49:27
114	1	1	updated	message-templates	2	Updated message templates #2 (preview)	{"client": "web", "fields": ["subject", "body", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:49:57
115	1	1	updated	message-templates	83	Updated message templates #83 (preview)	{"client": "web", "fields": ["body", "dlt_template_id", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-21 15:55:07
127	1	1	updated	banners	7	Updated banners #7 (status)	{"client": "web", "fields": ["status"], "status": 200}	PATCH	/api/v1/banners/{id}/status	192.168.56.1	node	2026-12-22 16:06:06
128	1	1	updated	banners	7	Updated banners #7	{"client": "web", "fields": ["title", "ordering", "status", "file"], "status": 200}	POST	/api/v1/banners/{id}	192.168.56.1	node	2026-12-22 16:09:39
129	1	1	updated	banners	8	Updated banners #8	{"client": "web", "fields": ["title", "ordering", "status", "file"], "status": 200}	POST	/api/v1/banners/{id}	192.168.56.1	node	2026-12-22 16:10:06
132	1	1	created	banners	\N	Created banners	{"client": "web", "fields": ["title", "ordering", "status", "file"], "status": 201}	POST	/api/v1/banners	192.168.56.1	node	2026-12-22 16:11:41
141	103	7	created	artist/group-members	\N	Created artist › group members	{"client": "web", "fields": ["regno", "member_role"], "status": 201}	POST	/api/v1/artist/group-members	10.18.97.186	node	2026-12-23 12:31:25
142	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 12:44:04
155	1	1	updated	message-templates	83	Updated message templates #83 (preview)	{"client": "web", "fields": ["body", "dlt_template_id", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-23 14:46:02
81	155	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:41:16
83	155	8	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:45:32
84	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:45:56
85	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:46:32
156	1	1	updated	message-templates	82	Updated message templates #82 (preview)	{"client": "web", "fields": ["body", "dlt_template_id", "active"], "status": 200}	POST	/api/v1/message-templates/{id}/preview	192.168.56.1	node	2026-12-23 14:50:17
157	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 14:51:49
158	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:00:52
89	155	12	viewed	engagement-partners	114	Viewed engagement partners #114	{"client": "web", "status": 200}	GET	/api/v1/engagement-partners/{id}	10.18.97.186	node	2026-12-18 16:47:31
164	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:10:56
165	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:11:04
166	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:11:08
167	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:11:18
168	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:11:51
169	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:12
170	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-23 15:12:17
179	128	8	viewed	profile-updates	27	Viewed profile updates #27	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	10.18.97.186	node	2026-12-23 18:03:07
180	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:03:31
181	128	8	suspended	account-status	150	Suspended the account #150	{"role": 6, "reason": "Testing"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:04:02
182	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:06:17
183	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:08:28
184	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:08:42
185	128	8	reinstated	account-status	150	Reinstated the account #150	{"role": 6}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:08:51
186	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:08:53
187	128	8	suspended	account-status	150	Suspended the account #150	{"role": 6, "reason": "adsds"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:09:07
188	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:09:51
189	128	8	reinstated	account-status	150	Reinstated the account #150	{"role": 6}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:11:18
190	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:11:24
191	1	1	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 18:11:37
192	1	1	suspended	account-status	150	Suspended the account #150	{"role": 6, "reason": "sdfsd"}	POST	/api/v1/account-status/{id}	192.168.56.1	node	2026-12-23 18:11:45
193	1	1	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 18:11:48
194	1	1	reinstated	account-status	150	Reinstated the account #150	{"role": 6}	POST	/api/v1/account-status/{id}	192.168.56.1	node	2026-12-23 18:11:52
195	1	1	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-23 18:11:54
196	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:16:17
197	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:16:43
198	128	8	suspended	account-status	150	Suspended the account #150	{"role": 6, "reason": "gh"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:16:50
199	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:16:51
200	128	8	reinstated	account-status	150	Reinstated the account #150	{"role": 6}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:17:27
201	128	8	viewed	artists	150	Viewed artists #150	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:17:30
202	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:17:59
204	128	8	suspended	account-status	145	Suspended the account #145	{"role": 5, "reason": "Suspend Testing"}	POST	/api/v1/account-status/{id}	10.18.97.186	node	2026-12-23 18:18:32
205	128	8	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	10.18.97.186	node	2026-12-23 18:18:35
206	145	5	updated	privacy	\N	Updated privacy (directory)	{"client": "web", "fields": ["enabled"], "status": 200}	POST	/api/v1/privacy/directory	::1	node	2026-12-23 18:20:50
207	145	5	updated	privacy	\N	Updated privacy (directory)	{"client": "web", "fields": ["enabled"], "status": 200}	POST	/api/v1/privacy/directory	::1	node	2026-12-23 18:20:53
208	1	1	updated	content	44	Updated content #44	{"client": "web", "fields": ["title", "menu", "cktext", "status", "id"], "status": 200}	POST	/api/v1/content/{id}	192.168.56.1	node	2026-12-24 13:00:41
209	1	1	updated	content	47	Updated content #47	{"client": "web", "fields": ["title", "menu", "cktext", "status", "id"], "status": 200}	POST	/api/v1/content/{id}	192.168.56.1	node	2026-12-24 13:03:14
210	1	1	updated	content	45	Updated content #45	{"client": "web", "fields": ["title", "menu", "cktext", "status", "id"], "status": 200}	POST	/api/v1/content/{id}	192.168.56.1	node	2026-12-24 13:08:31
211	1	1	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-24 16:02:10
212	1	1	reinstated	account-status	145	Reinstated the account #145	{"role": 5}	POST	/api/v1/account-status/{id}	192.168.56.1	node	2026-12-24 16:02:15
213	1	1	viewed	artists	145	Viewed artists #145	{"client": "web", "status": 200}	GET	/api/v1/artists/{id}	192.168.56.1	node	2026-12-24 16:02:16
214	145	5	created	artist/profile	\N	Created artist › profile	{"client": "web", "fields": ["full_name", "mobile", "state_id", "district_id", "city", "pincode", "id_proof_type", "public_profile", "declaration", "privacy", "stage_name", "art_form_id", "subgenre_ids", "years_of_practice", "spoken_language_ids", "biography", "social_links", "action"], "status": 200}	POST	/api/v1/artist/profile	::1	node	2026-12-24 16:02:35
215	1	1	viewed	profile-updates	28	Viewed profile updates #28	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	192.168.56.1	node	2026-12-24 16:10:13
216	1	1	updated	profile-updates	28	Updated profile updates #28 (decision)	{"client": "web", "fields": ["decision", "remarks"], "status": 200}	POST	/api/v1/profile-updates/{id}/decision	192.168.56.1	node	2026-12-24 16:10:19
217	1	1	viewed	profile-updates	28	Viewed profile updates #28	{"client": "web", "status": 200}	GET	/api/v1/profile-updates/{id}	192.168.56.1	node	2026-12-24 16:10:21
218	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-24 16:11:30
219	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-24 16:11:44
220	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-24 16:11:56
221	1	1	updated	permissions	\N	Updated permissions	{"client": "web", "fields": ["role_id", "module_id", "permission", "status"], "status": 200}	PATCH	/api/v1/permissions	192.168.56.1	node	2026-12-24 16:12:26
222	145	5	updated	public/visitors	\N	Updated public › visitors (hit)	{"client": "web", "status": 200}	POST	/api/v1/public/visitors/hit	::1	node	2026-12-28 12:15:33
\.


--
-- Data for Name: announcements; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.announcements (id, title, body, link_url, attachment, zcc_id, publish_from, publish_to, status, created_by, updated_by, created_at, updated_at) FROM stdin;
3	Artist registration open: complete your profile for ZCC verification	All registered artists are requested to complete their profile with a photograph, identity proof and a performance link. Only completed profiles are reviewed by the respective Zonal Cultural Centre.	\N	\N	\N	2026-12-03	\N	1	1	1	2026-12-03 16:07:44	2026-12-03 16:07:44
4	NCZCC invites folk and tribal artists for the upcoming cultural festival	Artists from the member States / UTs of the North Central Zone Cultural Centre can apply through Find Opportunities on the Opportunity Hub portal.	\N	\N	6	2026-12-03	2027-01-03	1	128	128	2026-12-03 16:07:44	2026-12-03 16:24:39
\.


--
-- Data for Name: art_award_masters; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_award_masters (id, country_id, name, description, status, created_at, updated_at, category) FROM stdin;
18	104	Sahitya Akademi Bhasha Samman	Sahitya Akademi award for contribution to Indian languages and literature	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
4	104	Sangeet Natak Akademi Award	Recognition for contribution to performing arts	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Akademi Awards
11	104	Sangeet Natak Akademi Fellowship (Akademi Ratna)	Highest honour of the Sangeet Natak Akademi for the performing arts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
12	104	Ustad Bismillah Khan Yuva Puraskar	Sangeet Natak Akademi award for young artists of the performing arts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
7	104	Lalit Kala Akademi Award	Recognition for contribution to visual arts	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Akademi Awards
13	104	Lalit Kala Akademi Fellowship (Lalit Kala Ratna)	Highest honour of the Lalit Kala Akademi for the visual arts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
5	104	Sahitya Akademi Award	Recognition for outstanding literary work	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Akademi Awards
14	104	Sahitya Akademi Fellowship	Highest honour of the Sahitya Akademi for literature	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
15	104	Sahitya Akademi Yuva Puraskar	Sahitya Akademi award for young writers	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
16	104	Sahitya Akademi Bal Sahitya Puraskar	Sahitya Akademi award for children's literature	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
17	104	Sahitya Akademi Translation Prize	Sahitya Akademi award for literary translation	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Akademi Awards
19	104	Bharat Ratna	Highest civilian award of India	1	2026-12-16 16:29:22	2026-12-16 16:29:53	Civilian Awards
3	104	Padma Vibhushan	Civilian award for exceptional and distinguished service	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Civilian Awards
2	104	Padma Bhushan	Civilian award for distinguished service of high order	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Civilian Awards
1	104	Padma Shri	Civilian award for distinguished contribution	1	2026-10-25 13:39:52	2026-12-16 16:29:53	Civilian Awards
6	104	National Film Award	Recognition for achievement in Indian cinema	1	2026-10-25 13:39:52	2026-12-16 16:29:53	National Awards
20	104	Dadasaheb Phalke Award	Highest national award for contribution to Indian cinema	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
21	104	Tagore Award for Cultural Harmony	Government of India award for promoting cultural harmony	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
22	104	Shilp Guru Award	National award for master craftspersons of handicrafts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
23	104	National Handicrafts Award	National award for outstanding craftsmanship in handicrafts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
24	104	Sant Kabir Award	National award for outstanding handloom weavers	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
25	104	National Handloom Award	National award for excellence in handloom weaving	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
26	104	Pradhan Mantri Rashtriya Bal Puraskar	National award for children, including for art and culture	1	2026-12-16 16:29:22	2026-12-16 16:29:53	National Awards
8	104	State Cultural Award	Recognition for contribution to culture at state level	1	2026-10-25 13:39:52	2026-12-16 16:29:53	State & Other Awards
27	104	Tansen Samman	Madhya Pradesh Government award for Hindustani music	1	2026-12-16 16:29:22	2026-12-16 16:29:53	State & Other Awards
28	104	Kalidas Samman	Madhya Pradesh Government award for classical music, dance, theatre and plastic arts	1	2026-12-16 16:29:22	2026-12-16 16:29:53	State & Other Awards
32	104	Young Talented Artists	The Scheme “Young Talented Artists” is carried out to encourage and recognize the young talents especially in the field of rare art forms. Talented youngsters of the age group of 18-30 years are selected.	1	2026-12-17 10:32:51	2026-12-17 10:46:41	State & Other Awards
\.


--
-- Data for Name: art_centres; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_centres (id, name, centre_type, state_id, district_id, city, address, pincode, capacity, facilities, description, contact_person, contact_mobile, contact_email, map_url, photo, zcc_id, status, created_by, updated_by, created_at, updated_at) FROM stdin;
3	Demo Centre 1	Auditorium / Performance Hall	9	161	\N	NOIDA	\N	\N	\N	\N	\N	\N	\N	\N	\N	6	1	128	128	2026-12-09 18:19:32	2026-12-09 18:19:32
4	Demo Centre 2	Training / Workshop Centre	9	140	\N	Azamgarh	\N	\N	\N	\N	\N	\N	\N	\N	\N	6	1	128	128	2026-12-09 18:20:18	2026-12-09 18:20:18
\.


--
-- Data for Name: art_forms; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_forms (id, parent_id, country_id, name, description, status, created_at, updated_at, sort_order) FROM stdin;
1	0	104	Classical & Traditional Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
2	0	104	Classical Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
3	0	104	Folk Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
4	0	104	Literature & Recitation	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
5	0	104	Modern / Contemporary Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
6	0	104	Semi-Classical, Light & Modern Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
7	0	104	Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
8	0	104	Traditional Martial & Physical Arts	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
9	0	104	Visual Arts, Crafts & Handloom	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
10	1	104	Banaras Gharana Kathak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
11	1	104	Bharatanatyam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
12	1	104	Jaipur Gharana Kathak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
13	1	104	Kathak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
14	1	104	Kathakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
15	1	104	Kuchipudi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
16	1	104	Lucknow Gharana Kathak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
17	1	104	Manipuri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
18	1	104	Mohiniyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
19	1	104	Odissi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
20	1	104	Sattriya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
21	1	104	Chhau	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
22	1	104	Chilkigarh Chhau	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
23	1	104	Gotipua Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
24	1	104	Khamba Thoibi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
25	1	104	Leima Jagoi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
26	1	104	Mahari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
27	1	104	Manipuri Ras Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
28	1	104	Aangi Gair	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
29	1	104	Aati Kalanja	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
30	1	104	Ahir Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
31	1	104	Ahir Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
32	1	104	Ahirai Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
33	1	104	Badhai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
34	1	104	Bagha Nacha (tiger body paint)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
35	1	104	Baghai Shinnai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
36	1	104	Bajnia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
37	1	104	Bam Rasiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
38	1	104	Bamboo Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
39	1	104	Banati Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	30
40	1	104	Banchari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	31
41	1	104	Bangrori	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	32
42	1	104	Barada Nati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	33
43	1	104	Baredi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	34
44	1	104	Bash Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	35
45	1	104	Baunsa Rani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	36
46	1	104	Beda Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	37
47	1	104	Bhagoria	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	38
48	1	104	Bharni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	39
49	1	104	Bhawada/Bohada Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	40
50	1	104	Bhojpuri Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	41
51	1	104	Bhortal Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	42
52	1	104	Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	43
53	1	104	Brahmanippattu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	44
54	1	104	Bull Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	45
55	1	104	Bundeli Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	46
56	1	104	Chadheiya-Chadheiyani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	47
57	1	104	Chaibari Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	48
58	1	104	Chakri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	49
59	1	104	Chanchari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	50
60	1	104	Chang Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	51
61	1	104	Changu Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	52
62	1	104	Chari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	53
63	1	104	Charkula	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	54
64	1	104	Chena Guda Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	55
65	1	104	Chhapeli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	56
66	1	104	Chhathi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	57
67	1	104	Chhilolai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	58
68	1	104	Chitkor	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	59
69	1	104	Chutkay	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	60
70	1	104	Chutku Chuta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	61
71	1	104	Community Harvest Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	62
72	1	104	Dala mankudi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	63
73	1	104	Dalkhai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	64
74	1	104	Danda	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	65
75	1	104	Dandari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	66
76	1	104	Dandiya Gair	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	67
77	1	104	Dangi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	68
78	1	104	Daph Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	69
79	1	104	Dauri Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	70
80	1	104	Dekhani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	71
81	1	104	Deru Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	72
82	1	104	Devarattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	73
83	1	104	Dhakke Bali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	74
84	1	104	Dhalo Fugdi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	75
85	1	104	Dhamail	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	76
86	1	104	Dhamal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	77
87	1	104	Dhamali Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	78
88	1	104	Dhana Koila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	79
89	1	104	Dhana Koila (Kalatirtha, Badamba)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	80
90	1	104	Dhangeda - Dhangigedi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	81
91	1	104	Dhap	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	82
92	1	104	Dhap Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	83
93	1	104	Dhobiya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	84
94	1	104	Dhol Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	85
95	1	104	Dhuduki Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	86
96	1	104	Dinda Dhangedi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	87
97	1	104	Diwari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	88
98	1	104	Dollu Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	89
99	1	104	Domkach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	90
100	1	104	Domphu Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	91
101	1	104	Dondahalia Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	92
102	1	104	Dubu Duba Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	93
103	1	104	Dudra Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	94
104	1	104	Dulduli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	95
105	1	104	Dulha Biha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	96
106	1	104	Edaya nritham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	97
107	1	104	Fagua Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	98
108	1	104	Fire Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	99
109	1	104	Folk Wedding Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	100
110	1	104	Gabharu Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	101
111	1	104	Gair	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	102
112	1	104	Gair Ghoomra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	103
113	1	104	Gamira Khel	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	104
114	1	104	Gangaur	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	105
115	1	104	Garadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	106
116	1	104	Garba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	107
117	1	104	Garhwali Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	108
118	1	104	Gaur Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	109
119	1	104	Gha To Kito	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	110
120	1	104	Ghat Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	111
121	1	104	Ghode Modni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	112
122	1	104	Ghoomar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	113
123	1	104	Ghudka	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	114
124	1	104	Ghumura	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	115
125	1	104	Giddha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	116
126	1	104	Gindad	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	117
127	1	104	Goff	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	118
128	1	104	Gola Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	119
129	1	104	Gola Nata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	120
130	1	104	Gopal Laudi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	121
131	1	104	Grida Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	122
132	1	104	Gujjar Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	123
133	1	104	Hanoghora Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	124
134	1	104	Haran Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	125
135	1	104	Harvest	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	126
136	1	104	Haryanvi Ghoomar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	127
137	1	104	Hengdang Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	128
138	1	104	Holi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	129
139	1	104	Hudak Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	130
140	1	104	Hudo Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	131
141	1	104	Huma Bouli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	132
142	1	104	Humo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	133
143	1	104	Husori Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	134
144	1	104	Jaiphula	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	135
145	1	104	Jamera Ghoda Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	136
146	1	104	Janhiphula	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	137
147	1	104	Jat Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	138
148	1	104	Jat-Jatin	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	139
149	1	104	Jawara Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	140
150	1	104	Jeng Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	141
151	1	104	Jhijhiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	142
152	1	104	Jhipa nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	143
153	1	104	Jhoomer	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	144
154	1	104	Jhora	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	145
155	1	104	Jhumar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	146
156	1	104	Jhumeila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	147
157	1	104	Jodu Haligi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	148
158	1	104	Jura Juri Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	149
159	1	104	Kachhi Ghodi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	150
160	1	104	Kaduva kali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	151
161	1	104	Kaisilambu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	152
162	1	104	Kajari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	153
163	1	104	Kalakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	154
164	1	104	Kalashi Fugdi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	155
165	1	104	Kalbelia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	156
166	1	104	Kalesi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	157
167	1	104	Kalikettu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	158
168	1	104	Kamrupi Dhuliya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	159
169	1	104	Kanniyarkali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	160
170	1	104	Karadi Majalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	161
171	1	104	Kathi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	162
172	1	104	Kaura	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	163
173	1	104	Keisabadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	164
174	1	104	Kela Keluni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	165
175	1	104	Khanjani Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	166
176	1	104	Khoria Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	167
177	1	104	Khuliya Bhavaria	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	168
178	1	104	Koch Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	169
179	1	104	Kokkali kattai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	170
180	1	104	Koli Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	171
181	1	104	Koothamuriyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	172
182	1	104	Krahenda	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	173
183	1	104	Kud	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	174
184	1	104	Kukri Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	175
185	1	104	Kummi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	176
186	1	104	Lahankari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	177
187	1	104	Langkhon Fuja Mishawa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	178
188	1	104	Langvir Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	179
189	1	104	Lariha Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	180
190	1	104	Laudi and Ogal Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	181
191	1	104	Lava	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	182
192	1	104	Lavani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	183
193	1	104	Lehangi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	184
194	1	104	Leto	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	185
195	1	104	Loor	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	186
196	1	104	Lota Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	187
197	1	104	Luddi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	188
198	1	104	Maadu aattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	189
199	1	104	Machi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	190
200	1	104	Madli Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	191
201	1	104	Magahi Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	192
202	1	104	Mahasu Nati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	193
203	1	104	Malwai Giddha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	194
204	1	104	Malwi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	195
205	1	104	Mando	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	196
206	1	104	Mangla Gauri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	197
207	1	104	Maniharo Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	198
208	1	104	Manjira Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	199
209	1	104	Maruni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	200
210	1	104	Matia Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	201
211	1	104	Matki	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	202
212	1	104	Mavalia (Kathori)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	203
213	1	104	Mayilattam (Peacock Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	204
214	1	104	Mayla Jada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	205
215	1	104	Mayur Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	206
216	1	104	Mer Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	207
217	1	104	Moran Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	208
218	1	104	Muan Dance (Paralakhemundi)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	209
219	1	104	Nachar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	210
220	1	104	Nachni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	211
221	1	104	Nachnia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	212
222	1	104	Nandikolu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	213
223	1	104	Natua	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	214
224	1	104	Natwari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	215
225	1	104	Nepali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	216
226	1	104	Newar Guti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	217
227	1	104	Nimari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	218
228	1	104	Norta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	219
229	1	104	Nuni Bhuasen	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	220
230	1	104	Oggu Dollu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	221
231	1	104	Oppana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	222
232	1	104	Oyilattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	223
233	1	104	Painri Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	224
234	1	104	Panihari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	225
235	1	104	Panthi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	226
236	1	104	Parbha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	227
237	1	104	Parichakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	228
238	1	104	Parichamuttu kali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	229
239	1	104	Parva Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	230
240	1	104	Pasumukha Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	231
241	1	104	Patta kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	232
242	1	104	Pawarai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	233
243	1	104	Phag Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	234
244	1	104	Phulpati Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	235
245	1	104	Phummaniyan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	236
246	1	104	Pitha khia Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	237
247	1	104	Poikkal Kuthirai (Dummy Horse)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	238
248	1	104	Porathukali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	239
249	1	104	Puliyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	240
250	1	104	Punjabi Bhangra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	241
251	1	104	Rai Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	242
252	1	104	Ranappa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	243
253	1	104	Rasarkeli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	244
254	1	104	Rasiya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	245
255	1	104	Raut Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	246
256	1	104	Rouf	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	247
257	1	104	Sakhi Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	248
258	1	104	Sama Chakeva	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	249
259	1	104	Samai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	250
260	1	104	Sammi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	251
261	1	104	Samprada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	252
262	1	104	Sanchar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	253
263	1	104	Sangha kali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	254
264	1	104	Shankariya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	255
265	1	104	Sua Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	256
266	1	104	Sufi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	257
267	1	104	Suggi Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	258
268	1	104	Sulaha Bharni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	259
269	1	104	Surdha Gombe Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	260
270	1	104	Suwa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	261
271	1	104	Taali Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	262
272	1	104	Tandi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	263
273	1	104	Teej Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	264
274	1	104	Terah Taali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	265
275	1	104	Tertali Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	266
276	1	104	Thabal Chongba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	267
277	1	104	Thadiya Chaunphula	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	268
278	1	104	Thali Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	269
279	1	104	Thappattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	270
280	1	104	Thappumela kali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	271
281	1	104	Thavalakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	272
282	1	104	Thiruvathirakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	273
283	1	104	Tippani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	274
284	1	104	Toka Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	275
285	1	104	Tuila Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	276
286	1	104	Tukel Ghumura	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	277
287	1	104	Ujhar Naach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	278
288	1	104	Vanya Nach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	279
289	1	104	Vattakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	280
290	1	104	Vela kali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	281
291	1	104	Vithuchoriyal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	282
292	1	104	Walar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	283
293	1	104	Zimma Phugdi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	284
294	1	104	Abuj Madia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	285
295	1	104	Akhvù Kelashù	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	286
296	1	104	Alley Yato	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	287
297	1	104	Ango Tsüngsang (Fish Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	288
298	1	104	Angushu Kighikile	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	289
299	1	104	Antipong rara (Cock Fight)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	290
300	1	104	Aphilo Kuwo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	291
301	1	104	Atitidoh	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	292
302	1	104	Bagurumba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	293
303	1	104	Bahuwa Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	294
304	1	104	Baidima	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	295
305	1	104	Baiga Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	296
306	1	104	Baiga Karma	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	297
307	1	104	Baiga Pardhouni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	298
308	1	104	Balti Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	299
309	1	104	Bambalpita Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	300
310	1	104	Banjara Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	301
311	1	104	Barat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	302
312	1	104	Bardwisikhla	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	303
313	1	104	Bhil Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	304
314	1	104	Bhotiya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	305
315	1	104	Bhotiya Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	306
316	1	104	Biju	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	307
317	1	104	Bishu Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	308
318	1	104	Bonda Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	309
319	1	104	Buiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	310
320	1	104	Buksa Tribal Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	311
321	1	104	Chabskya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	312
322	1	104	Chad Pliang	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	313
323	1	104	Chad Sukra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	314
324	1	104	Chai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	315
325	1	104	Chalo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	316
326	1	104	Chang Lo performance tradition	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	317
327	1	104	Chawnglaizawn	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	318
328	1	104	Cheraw	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	319
329	1	104	Chheihlam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	320
330	1	104	Chicken Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	321
331	1	104	Chishok Lamshok	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	322
332	1	104	Chomangkan Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	323
333	1	104	Chu-Faat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	324
334	1	104	Chyap-Brung	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	325
335	1	104	Dailo Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	326
336	1	104	Damor Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	327
337	1	104	Dances of the Great Andamanese	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	328
338	1	104	Dang Adivasi Holi Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	329
339	1	104	Daosri Delai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	330
340	1	104	Dar Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	331
341	1	104	Deer Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	332
342	1	104	Delong	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	333
343	1	104	Deori Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	334
344	1	104	Deori Bisu Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	335
345	1	104	Dhangar Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	336
346	1	104	Dhimsa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	337
347	1	104	Dindi nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	338
348	1	104	Ditna Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	339
349	1	104	Domahi Kikan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	340
350	1	104	Doralu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	341
351	1	104	Durua Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	342
352	1	104	Ematha Sharu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	343
353	1	104	Eza-Za-Eh	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	344
354	1	104	Farkanti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	345
355	1	104	Firkal dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	346
356	1	104	Flower Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	347
357	1	104	Gaan-Ngai Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	348
358	1	104	Gadaba Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	349
359	1	104	Gaddi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	350
360	1	104	Galamuchamo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	351
361	1	104	Gangte Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	352
362	1	104	Garasia Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	353
363	1	104	Garia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	354
364	1	104	Gaur Maria	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	355
365	1	104	Gedi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	356
366	1	104	Gojri Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	357
367	1	104	Gojri Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	358
368	1	104	Gond Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	359
369	1	104	Gumrag So:nam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	360
370	1	104	Gussadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	361
371	1	104	Hahvet Moihman	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	362
372	1	104	Hai-Hak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	363
373	1	104	Hal Ngai Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	364
374	1	104	Hamjar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	365
375	1	104	Hanglei-Lim	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	366
376	1	104	Hmar Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	367
377	1	104	Ho-Ho Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	368
378	1	104	Hojagiri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	369
379	1	104	Hurkani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	370
380	1	104	Idu Mishmi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	371
381	1	104	Igo Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	372
382	1	104	Irula Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	373
383	1	104	Jabro	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	374
384	1	104	Jakhamara	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	375
385	1	104	Jakoi Bedanga	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	376
386	1	104	Jakoi Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	377
387	1	104	Jali Kikan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	378
388	1	104	Jaunsari Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	379
389	1	104	Jaunsari Harul	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	380
390	1	104	Jaunsari Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	381
391	1	104	Jhum Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	382
392	1	104	Jhumur	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	383
393	1	104	Jonbeel Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	384
394	1	104	Juang Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	385
395	1	104	Juju-Jaja	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	386
396	1	104	Jujutsong	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	387
397	1	104	Kaa Kingnara Kingnari (Peacock Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	388
398	1	104	Kaa Kong Tou Kai (Cock Fight)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	389
399	1	104	Kabui Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	390
400	1	104	Kadar Nritham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	391
401	1	104	Kagiuna Lin	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	392
402	1	104	Kaherwa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	393
403	1	104	Kaksar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	394
404	1	104	Kamau Phom Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	395
405	1	104	Kandha Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	396
406	1	104	Karen Bamboo Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	397
407	1	104	Karma Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	398
408	1	104	Karma Saila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	399
409	1	104	Kharia Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	400
410	1	104	Khrokechü	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	401
411	1	104	Khuallam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	402
412	1	104	Khupele or Khupielili	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	403
413	1	104	Kinnauri Nati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	404
414	1	104	Kisan Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	405
415	1	104	Kol Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	406
416	1	104	Kom Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	407
417	1	104	Kombat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	408
418	1	104	Korba Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	409
419	1	104	Korku Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	410
420	1	104	Koya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	411
421	1	104	Kudubi’s holi dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	412
422	1	104	Kui Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	413
423	1	104	Kunbi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	414
424	1	104	Kurukh Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	415
425	1	104	La La	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	416
426	1	104	Laho / Lahoo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	417
427	1	104	Lalilang Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	418
428	1	104	Lambadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	419
429	1	104	Lanjia Saura Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	420
430	1	104	Lankhun Misawa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	421
431	1	104	Lanur Tsüngsang (Youth Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	422
432	1	104	Lebang Boomani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	423
433	1	104	Leseri Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	424
434	1	104	Lewatana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	425
435	1	104	Lingo Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	426
436	1	104	Lion and Peacock Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	427
437	1	104	Litho Shele Pheta (Group Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	428
438	1	104	Losar Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	429
439	1	104	Luivat Pheizak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	430
440	1	104	Maku Hi Nichi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	431
441	1	104	Malhar Koli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	432
442	1	104	Malsum Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	433
443	1	104	Mamita	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	434
444	1	104	Mangar Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	435
445	1	104	Mao Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	436
446	1	104	Maram Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	437
447	1	104	Masak Sulmani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	438
448	1	104	Mathuri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	439
449	1	104	Mech Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	440
450	1	104	Meena Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	441
451	1	104	Melophita	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	442
452	1	104	Mewasi Chandla Sagai Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	443
453	1	104	Mhatho Shele Pheta (Working Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	444
454	1	104	Mising Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	445
455	1	104	Mulla Kurumba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	446
456	1	104	Munda Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	447
457	1	104	Mungyanta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	448
458	1	104	Muriya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	449
459	1	104	Muyimru	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	450
460	1	104	Muzhajem Khwing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	451
461	1	104	Müji-the	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	452
462	1	104	Na Fisa Misawa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	453
463	1	104	Na Gurnai Maswanai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	454
464	1	104	Nagari Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	455
465	1	104	Nat Lei	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	456
466	1	104	Nayakpod	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	457
467	1	104	Nicobarese Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	458
468	1	104	Nongkrem dance-drama traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	459
469	1	104	Nzanta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	460
470	1	104	Ohjei-Shao	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	461
471	1	104	Oklong kishon (bamboo)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	462
472	1	104	Oraon Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	463
473	1	104	Owa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	464
474	1	104	Ozele	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	465
475	1	104	Paite Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	466
476	1	104	Par Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	467
477	1	104	Paraja Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	468
478	1	104	Paraja Saura Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	469
479	1	104	Pasi Kongki	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	470
480	1	104	Patara Saura	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	471
481	1	104	Paudi Bhuyan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	472
482	1	104	Pelegho	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	473
483	1	104	Phom moonyiu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	474
484	1	104	Phomla	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	475
485	1	104	Phugri pinga	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	476
486	1	104	Pochu Rula Kuzuwa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	477
487	1	104	Ponung	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	478
488	1	104	Pooja Karma	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	479
489	1	104	Popir	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	480
490	1	104	Prachü/Ruole	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	481
491	1	104	Rabha Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	482
492	1	104	Rabha Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	483
493	1	104	Rajbanshi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	484
494	1	104	Rallu Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	485
495	1	104	Rata Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	486
496	1	104	Rathwa Tribal Nritya/ Holi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	487
497	1	104	Rayan Nritya- Garasia Gair	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	488
498	1	104	Rechungma	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	489
499	1	104	Ret kinong	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	490
500	1	104	Reviving Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	491
501	1	104	Rikhampada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	492
502	1	104	Rikhyo Khen	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	493
503	1	104	Rinjha Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	494
504	1	104	Roppi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	495
505	1	104	Ruga	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	496
506	1	104	Rulawa Eh	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	497
507	1	104	Ruoshü Pfhe	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	498
508	1	104	Sahariya Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	499
509	1	104	Saila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	500
510	1	104	Salin Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	501
511	1	104	Sangrai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	502
512	1	104	Santhal Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	503
513	1	104	Sapang Atuba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	504
514	1	104	Sapit Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	505
515	1	104	Sarhul	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	506
516	1	104	Sarlamkai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	507
517	1	104	Savara	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	508
518	1	104	Shad Beh Sier	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	509
519	1	104	Shad Kynthei	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	510
520	1	104	Shad Mastieh	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	511
521	1	104	Shad Nongkrem	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	512
522	1	104	Shad Suk Mynsiem	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	513
523	1	104	Shikari Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	514
524	1	104	Shondol	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	515
525	1	104	Sibnai Mwsanai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	516
526	1	104	Siddi Dhamal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	517
527	1	104	Singpho Traditional Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	518
528	1	104	Solakia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	519
529	1	104	Sololo solalo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	520
530	1	104	Sonowal Bihu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	521
531	1	104	Spawo Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	522
532	1	104	Sükhunki	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	523
533	1	104	Taapu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	524
534	1	104	Tamang Selo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	525
535	1	104	Tarpa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	526
536	1	104	Tarpa Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	527
537	1	104	Tashi Pa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	528
538	1	104	Tati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	529
539	1	104	Tendong Lho Rum Faat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	530
540	1	104	Tenem Tsüngsang (Hornbill Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	531
541	1	104	Terhüketa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	532
542	1	104	Thadou Folk Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	533
543	1	104	Tharu Buksa Tribal Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	534
544	1	104	Tharu Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	535
545	1	104	Theai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	536
546	1	104	Thekhwe Rülou	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	537
547	1	104	Thevü Pheta (Chicken Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	538
548	1	104	Tlanglam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	539
549	1	104	Toda Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	540
550	1	104	Tokhu Sharu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	541
551	1	104	Tribal dance of Tetisingi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	542
552	1	104	Tsaho Kroko	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	543
553	1	104	Tssoktsu Khen	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	544
554	1	104	Tsupong-Ghotsutsongho	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	545
555	1	104	Tsupongho Tsutsongho Chonwi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	546
556	1	104	Ummattat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	547
557	1	104	Waikep Lam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	548
558	1	104	Wangala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	549
559	1	104	Worochure	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	550
560	1	104	Zeliang traditional performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	551
561	1	104	Zeliangrong Butterfly Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	552
562	1	104	Zo-Mal-Lok	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	553
563	1	104	Aji Lhamu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	554
564	1	104	Bagpa Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	555
565	1	104	Behdienkhlam dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	556
566	1	104	Bhoot Keli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	557
567	1	104	Bhoot Keli Dance (Kasinagar)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	558
568	1	104	Bonalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	559
569	1	104	Chaiti Ghoda	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	560
570	1	104	Christian Jagar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	561
571	1	104	Danda Nata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	562
572	1	104	Demon Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	563
573	1	104	Denong-Neh-Nah	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	564
574	1	104	Deodhani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	565
575	1	104	Devi Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	566
576	1	104	Dhangari Gaja	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	567
577	1	104	Dhol Cholom	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	568
578	1	104	Dhunuchi Naach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	569
579	1	104	Gajan Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	570
580	1	104	Garagalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	571
581	1	104	Gawda Jagar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	572
582	1	104	Ghanta Patua	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	573
583	1	104	Ghantu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	574
584	1	104	Gondhal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	575
585	1	104	Goravara Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	576
586	1	104	Gugga Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	577
587	1	104	Jagar (Goa)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	578
588	1	104	Jagar Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	579
589	1	104	Jhamu Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	580
590	1	104	Jogati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	581
591	1	104	Kagyed Chham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	582
592	1	104	Kalika Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	583
593	1	104	Kalikapatri dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	584
594	1	104	Kaliyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	585
595	1	104	Kamdev Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	586
596	1	104	Kamsale	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	587
597	1	104	Karagattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	588
598	1	104	Kartal Cholom	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	589
599	1	104	Kavadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	590
600	1	104	Khampti Mask Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	591
601	1	104	Kherai Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	592
602	1	104	Kummatti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	593
603	1	104	Lai Haraoba	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	594
604	1	104	Maibi Jagoi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	595
605	1	104	Mask Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	596
606	1	104	Mask Dance (Cham)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	597
607	1	104	Medha Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	598
608	1	104	Mudiyettu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	599
609	1	104	Mukha Naach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	600
610	1	104	Mukhota Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	601
611	1	104	Naba Durga Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	602
612	1	104	Nandi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	603
613	1	104	Ojapali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	604
614	1	104	Padayani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	605
615	1	104	Pandav Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	606
616	1	104	Pangtoed Chham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	607
617	1	104	Pooja Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	608
618	1	104	Potraj	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	609
619	1	104	Pung Cholom	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	610
620	1	104	Sabda Nrutya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	611
621	1	104	Sevaiyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	612
622	1	104	Singhi Chham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	613
623	1	104	Soman Kunitha Dance Drama	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	614
624	1	104	Somana Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	615
625	1	104	Songi Mukhawate	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	616
626	1	104	Ta-Shi-Yang-Ku	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	617
627	1	104	Tejaji Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	618
628	1	104	Theyyam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	619
629	1	104	Vasudev	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	620
630	1	104	Veerabhadra Kunitha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	621
631	1	104	Veerabhadra Natyam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	622
632	1	104	Veeragase	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	623
633	1	104	Veeranatyam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	624
634	1	104	Veerbhadra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	625
635	1	104	Velichappadu thullal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	626
636	1	104	Waghya Murali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	627
637	1	104	Yak Chham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	628
638	1	104	Arr Tsüngsang (War Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	629
639	1	104	Chholiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	630
640	1	104	Dandiya Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	631
641	1	104	Dhal Talwar Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	632
642	1	104	Dhal Thungri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	633
643	1	104	Ha-o	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	634
644	1	104	Kalanga Danda	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	635
645	1	104	Kalki - Tura	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	636
646	1	104	Karangolu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	637
647	1	104	Kathi Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	638
648	1	104	Kolattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	639
649	1	104	Kolkali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	640
650	1	104	Konyak War Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	641
651	1	104	Kuchi Kolattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	642
652	1	104	Laudi Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	643
653	1	104	Naga Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	644
654	1	104	Paika Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	645
655	1	104	Riwhü Shele Pheta (War Dance)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	646
656	1	104	Sangtam War Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	647
657	1	104	Stick Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	648
658	1	104	Wancho Warrior Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	649
659	1	104	War Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	650
660	1	104	Other Major Traditions of Dance and Dance Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	651
661	2	104	Bansuri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
662	2	104	Bishnupur Dhrupad	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
663	2	104	Classical Flute Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
664	2	104	Classical Instrumental Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
665	2	104	Dhamar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
666	2	104	Dhrupad	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
667	2	104	Dhrupad-Dhamar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
668	2	104	Gwalior Gharana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
669	2	104	Hindustani Classical Vocal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
670	2	104	Hindustani Instrumental	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
671	2	104	Khayal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
672	2	104	Maihar Gharana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
673	2	104	Pakhawaj	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
674	2	104	Sarod	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
675	2	104	Sitar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
676	2	104	Tabla Solo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
677	2	104	Tarana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
678	2	104	Carnatic Instrumental	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
679	2	104	Carnatic Vocal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
680	3	104	Allah Song	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
681	3	104	Baul	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
682	3	104	Chautara Gayan (Nirguni hajan)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
683	3	104	Dahaka Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
684	3	104	Devi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
685	3	104	Devi Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
686	3	104	Devotional Jagar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
687	3	104	Dholki Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
688	3	104	Dhop Kirtan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
689	3	104	Gayan Bayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
690	3	104	Gorakhnathr Gaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
691	3	104	Jagar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
692	3	104	Jas Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
693	3	104	Kabir Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
694	3	104	Kachhi Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
695	3	104	Languria Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
696	3	104	Nirgun	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
697	3	104	Pachra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
698	3	104	Ramdevji Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
699	3	104	Sufi Folk Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
700	3	104	Viddapat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
701	3	104	Zikir	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
702	3	104	Aanchalik Lok Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
703	3	104	Angika Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
704	3	104	Bagheli Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
705	3	104	Baiga Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
706	3	104	Bajjika Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
707	3	104	Bamlehri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
708	3	104	Bhil Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
709	3	104	Bhojpuri Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	30
710	3	104	Bhotiya Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	31
711	3	104	Bidesia Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	32
712	3	104	Bundeli Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	33
713	3	104	Chhakri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	34
714	3	104	Dadariya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	35
715	3	104	Dahaka Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	36
716	3	104	Davli Mand	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	37
717	3	104	Dayro	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	38
718	3	104	Dhobiya Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	39
719	3	104	Folk Song	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	40
720	3	104	Geetru	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	41
721	3	104	Giti Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	42
722	3	104	Goalpariya Lokageet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	43
723	3	104	Gond Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	44
724	3	104	Jadukalicha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	45
725	3	104	Jaunsari Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	46
726	3	104	Kachhiyai (Singing style in Bundelkhand Region)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	47
727	3	104	Karadi Majalu Geet Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	48
728	3	104	Kumaoni Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	49
729	3	104	Magahi Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	50
730	3	104	Maganer Gaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	51
731	3	104	Maithili Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	52
732	3	104	Male Gan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	53
733	3	104	Malwi Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	54
734	3	104	Marwari Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	55
735	3	104	Mewari Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	56
736	3	104	Mewati Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	57
737	3	104	Morulo	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	58
738	3	104	Nardi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	59
739	3	104	Nimari Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	60
740	3	104	Panihari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	61
741	3	104	Perni Jagor	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	62
742	3	104	Punjabi Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	63
743	3	104	Purbi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	64
744	3	104	Purbi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	65
745	3	104	Ragini	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	66
746	3	104	Rai Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	67
747	3	104	Rasiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	68
748	3	104	Saang Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	69
749	3	104	Shekhawati Lokgeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	70
750	3	104	Tarja	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	71
751	3	104	Tharu Folk Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	72
752	3	104	Tukka Gan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	73
753	3	104	Western Music –Katra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	74
754	3	104	Zot Sakarat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	75
755	3	104	Badhai Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	76
756	3	104	Bair	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	77
757	3	104	Bajuband	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	78
758	3	104	Banna-Banni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	79
759	3	104	Barahmasa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	80
760	3	104	Basanti Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	81
761	3	104	Bhadu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	82
762	3	104	Bhagoria Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	83
763	3	104	Chaitwar Chait	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	84
764	3	104	Chang Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	85
765	3	104	Chhath Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	86
766	3	104	Chhopati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	87
767	3	104	Dewar Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	88
768	3	104	Dhamal Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	89
769	3	104	Dhankul Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	90
770	3	104	Domkach Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	91
771	3	104	Fagua	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	92
772	3	104	Gangaur Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	93
773	3	104	Garhwali Holi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	94
774	3	104	Gari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	95
775	3	104	Gorband	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	96
776	3	104	Halia Geeta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	97
777	3	104	Hichki	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	98
778	3	104	Holi Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	99
779	3	104	Jachcha Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	100
780	3	104	Jantsaar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	101
781	3	104	Jat-Jatin Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	102
782	3	104	Jhijhiya Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	103
783	3	104	Jhumar Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	104
784	3	104	Jhumeila Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	105
785	3	104	Karma Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	106
786	3	104	Kesariya Balam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	107
787	3	104	Khuded	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	108
788	3	104	Kumaoni Holi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	109
789	3	104	Kumar purnima Gita	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	110
790	3	104	Lamtera (Singing style in Bundelkhand Region)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	111
791	3	104	Loor Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	112
792	3	104	Maipi Kandana Geeta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	113
793	3	104	Malita Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	114
794	3	104	Mangal Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	115
795	3	104	Nangalee Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	116
796	3	104	Nyoli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	117
797	3	104	Ovi wedding songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	118
798	3	104	Phag	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	119
799	3	104	Phooldei Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	120
800	3	104	Raja Doli Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	121
801	3	104	Ritu Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	122
802	3	104	Ropani Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	123
803	3	104	Sama-Chakeva Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	124
804	3	104	Samdaun	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	125
805	3	104	Sanjha Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	126
806	3	104	Sarhul Songs	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	127
807	3	104	Shetkari Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	128
808	3	104	Sohar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	129
809	3	104	Sohar Khelwana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	130
810	3	104	Teej Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	131
811	3	104	Tokari & Dehebichar Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	132
812	3	104	Traditional Mangalik geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	133
813	3	104	Tusu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	134
814	3	104	Been Jogi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	135
815	3	104	Bhopa-Bhopi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	136
816	3	104	Damami Singers	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	137
817	3	104	Dholi Singers	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	138
818	3	104	Jangam Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	139
819	3	104	Jogi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	140
820	3	104	Jogiya Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	141
821	3	104	Langa Singing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	142
902	4	104	Heed Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
822	3	104	Manganiyar / Langa Singing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	143
823	3	104	Manganiyar Singing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	144
824	3	104	Mirasi Singers	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	145
825	3	104	Aadhimelam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	146
826	3	104	Bajasal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	147
827	3	104	Banabadi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	148
828	3	104	Bans Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	149
829	3	104	Bhapang Vadan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	150
830	3	104	Bhor Dhol	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	151
831	3	104	Bir Badya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	152
832	3	104	Bir Badya (war time drumming)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	153
833	3	104	Chendamelam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	154
834	3	104	Chit mela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	155
835	3	104	Daff (Traditional Instrument)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	156
836	3	104	Daffumuttu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	157
837	3	104	Damiyan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	158
838	3	104	Dappu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	159
839	3	104	Dhaki Naach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	160
840	3	104	Dhepa Dhol	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	161
841	3	104	Gudum Baja	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	162
842	3	104	Halige Thuramyi Mela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	163
843	3	104	Hejje Mela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	164
844	3	104	Jimpla melam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	165
845	3	104	Jodi Nagara	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	166
846	3	104	Jodi Shankha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	167
847	3	104	Joy Dhol	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	168
848	3	104	Kamaycha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	169
849	3	104	Kiupong (Traditional Instrument)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	170
850	3	104	Kombu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	171
851	3	104	Nagada Wadan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	172
852	3	104	Naiyandi melam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	173
853	3	104	Naumati	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	174
854	3	104	Naumati Baza	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	175
855	3	104	Pambai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	176
856	3	104	Periyamelam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	177
857	3	104	Ravanhatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	178
858	3	104	Singarimelam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	179
859	3	104	Singha Badya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	180
860	3	104	Surna	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	181
861	3	104	Tribal Drum Performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	182
862	3	104	Tribal Instrumental Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	183
863	3	104	Turri Barot instruments	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	184
864	3	104	Udukkai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	185
865	3	104	Other Major Traditions of Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	186
866	3	104	Adiwasi Powani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	187
867	3	104	Baiga Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	188
868	3	104	Bhilala Tribal Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	189
869	3	104	Gugga Pir Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	190
870	3	104	Kathodi Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	191
871	3	104	Meo Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	192
872	3	104	Musahar Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	193
873	3	104	Other Traditional/Folk/Tribal Music/Dance and Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	194
874	3	104	Raji Oral Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	195
875	3	104	Raji Tribal Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	196
876	3	104	Sahariya Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	197
877	3	104	Van Gujjar Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	198
878	3	104	Wagad Folk Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	199
879	3	104	Bhagoria Festival Traditions	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	200
880	3	104	Mamulia (A flower festival in Bundelkhand Region)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	201
881	3	104	Marbat (Nagpur)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	202
882	4	104	Gorakh Bani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
883	4	104	Ramcharitmanas Path	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
884	4	104	Alha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
885	4	104	Bach-e-Nagma	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
886	4	104	Bhakhan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
887	4	104	Bharotri Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
888	4	104	Bhartari Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
889	4	104	Birha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
890	4	104	Chandravali Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
891	4	104	Char Bait (Tonk)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
892	4	104	Dhadi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
893	4	104	Dhola Maru	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
894	4	104	Dhuduki Geeta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
895	4	104	Dhumpa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
896	4	104	Dhumpa Song	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
897	4	104	Galaleng Gatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
898	4	104	Gangi and Mona Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
899	4	104	Gondwana Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
900	4	104	Gugga Pir Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
901	4	104	Harul	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
903	4	104	Jikhadi Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
904	4	104	Kavishri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
905	4	104	Kendara Gita	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
906	4	104	Kissa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
907	4	104	Kissa Chandraval	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
908	4	104	Kissa Gopichand	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
909	4	104	Kissa Puranmal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
910	4	104	Kissa Raja Harishchandra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
911	4	104	Lok Gatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	30
912	4	104	Lorigayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	31
913	4	104	Pabuji Ki Katha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	32
914	4	104	Pandav Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	33
915	4	104	Pandavani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	34
916	4	104	Pandun ka Kada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	35
917	4	104	Powada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	36
918	4	104	Raja Gopichand ke Bharat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	37
919	4	104	Shivji ka Yavla	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	38
920	4	104	Tal Bandi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	39
921	4	104	Tejaji ki Bharat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	40
922	4	104	Vagadi lok Gayan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	41
923	4	104	Baindla Kathalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	42
924	4	104	Batposhi (Story Telling)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	43
925	4	104	Battu Kathalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	44
926	4	104	Bhopa-Bhopi Performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	45
927	4	104	Burrakatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	46
928	4	104	Dasakathia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	47
929	4	104	Dastangoi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	48
930	4	104	Devnarayan Ki Phad Performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	49
931	4	104	Folk Storytelling	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	50
932	4	104	Goawan Khanhani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	51
933	4	104	Gondi Oral Storytelling	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	52
934	4	104	Harikatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	53
935	4	104	Kakipadigela patam katha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	54
936	4	104	Kaniyan Koothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	55
937	4	104	Kathi Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	56
938	4	104	Katho Katha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	57
939	4	104	Katipapalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	58
940	4	104	Maan Bhat Akhyan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	59
941	4	104	Oggu Katha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	60
942	4	104	Pabuji ki Phad	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	61
943	4	104	Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	62
944	4	104	Pala Gaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	63
945	4	104	Pinguli Chitrakathi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	64
946	4	104	Sakhi Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	65
947	4	104	Sarada kathalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	66
948	4	104	Traditional Folk Storytelling	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	67
949	4	104	Traditional Katha Vachan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	68
950	4	104	Tribal Oral Narration	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	69
951	4	104	Tribal Oral Storytelling	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	70
952	4	104	Village Storytelling	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	71
953	4	104	Villupattu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	72
954	4	104	Women Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	73
955	4	104	Playwriting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	74
956	5	104	Creative and Experimental Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
957	6	104	Baithaki Gaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
958	6	104	Chaiti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
959	6	104	Dadra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
960	6	104	Ghazal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
961	6	104	Haveli Sangeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
962	6	104	Hori	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
963	6	104	Kajri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
964	6	104	Maand	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
965	6	104	Maithili Semi-Classical Singing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
966	6	104	Natya Sangeet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
967	6	104	Tappa	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
968	6	104	Thumri	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
969	6	104	Abhang	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
970	6	104	Arayar Sevai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
971	6	104	Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
972	6	104	Bulleh Shah Kalaam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
973	6	104	Classical Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
974	6	104	Devotional Temple Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
975	6	104	Kirtan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
976	6	104	Meera Bhajan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
977	6	104	Odissi Kirtan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
978	6	104	Qawwali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
979	6	104	Sankirtana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
980	6	104	Sufi Kalam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
981	6	104	Sufi Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
982	6	104	Sufiana Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
983	6	104	Vidyapati Geet	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
984	6	104	Creative and Experimental Music	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
985	6	104	Music for Dance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
986	7	104	Bhagavata Mela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
987	7	104	Chakyar Koothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
988	7	104	Koodiyattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
989	7	104	Krishnanattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
990	7	104	Kuchipudi dance-drama	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
991	7	104	Kuchipudi Yakshaganam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
992	7	104	Nangiar Koothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
993	7	104	Ramanattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
994	7	104	Sanskrit Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
995	7	104	Ankiya Naat / Bhaona	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
996	7	104	Arjuna Nritham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
997	7	104	Bayalata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
998	7	104	Bharat Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
999	7	104	Chindu Bhagavatam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
1000	7	104	Chindu Yakshagana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
1001	7	104	Chiratala Ramayana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
1002	7	104	Dashavatar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
1003	7	104	Dhuliya Bhaona	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
1004	7	104	Doddata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
1005	7	104	Kakkarissi Natakam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
1006	7	104	Kirtaniya Natak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
1007	7	104	Krishna Parijatha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
1008	7	104	Kuravanji	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
1009	7	104	Kushan Gaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
1010	7	104	Moodalapaya Yakshagana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
1011	7	104	Ottan Thullal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
1012	7	104	Porattu Natakam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
1013	7	104	Prahlada Nataka	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
1014	7	104	Sannata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
1015	7	104	Srikrishna Sandhana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	30
1016	7	104	Tala Maddale	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	31
1017	7	104	Yakshagana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	32
1018	7	104	Ali Bakshi Khyal (Alwar)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	33
1019	7	104	Alkap Art Forms & Sub Art Forms	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	34
1020	7	104	Bahura Godin	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	35
1021	7	104	Balan Folk Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	36
1022	7	104	Banbibir Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	37
1023	7	104	Banthra (Folk Theatre)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	38
1024	7	104	Bhagat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	39
1025	7	104	Bhagat and Karyala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	40
1026	7	104	Bharigaan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	41
1027	7	104	Bharud	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	42
1028	7	104	Bhavad	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	43
1029	7	104	Bhavai	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	44
1030	7	104	Bhawai – Singing Waman Madi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	45
1031	7	104	Bhikhari Thakur Theatre Tradition	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	46
1032	7	104	Bhotiya Folk Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	47
1033	7	104	Bidesia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	48
1034	7	104	Bihula-Bishahari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	49
1035	7	104	Bohada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	50
1036	7	104	Bolan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	51
1037	7	104	Chhahur	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	52
1038	7	104	Chor Chuni Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	53
1039	7	104	Choupahara	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	54
1040	7	104	Dandar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	55
1041	7	104	Dhop Jatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	56
1042	7	104	Dhuria Swang	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	57
1043	7	104	Domni	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	58
1044	7	104	Fari Khela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	59
1045	7	104	Folk Opera	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	60
1046	7	104	Gambhira	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	61
1047	7	104	Gammat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	62
1048	7	104	Garba-based theatrical performances	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	63
1049	7	104	Ghagari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	64
1050	7	104	Giti Natya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	65
1051	7	104	Gondhali Veedhi Bhagotham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	66
1052	7	104	Gouda Nata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	67
1053	7	104	Gudaliya Gani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	68
1054	7	104	Hela Khyal (Shekhawati)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	69
1055	7	104	Hiljatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	70
1056	7	104	Intramenz	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	71
1057	7	104	Jaipur Tamasha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	72
1058	7	104	Jat-Jatin Folk Drama	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	73
1059	7	104	Jatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	74
1060	7	104	Kamrupi Lokageet-based theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	75
1061	7	104	Kattaikkuttu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	76
1062	7	104	Kervano Vesh	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	77
1063	7	104	Khadi Gammat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	78
1064	7	104	Khon Pala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	79
1065	7	104	Khortha folk theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	80
1066	7	104	Khyal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	81
1067	7	104	Kuchamani Khyal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	82
1068	7	104	Launda Naach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	83
1069	7	104	Maach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	84
1070	7	104	Madalia	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	85
1071	7	104	Maithili Folk Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	86
1072	7	104	Mughal Tamasha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	87
1073	7	104	Nacha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	88
1074	7	104	Nautanki	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	89
1075	7	104	Raibenshe	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	90
1076	7	104	Raja Salhes Folk Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	91
1077	7	104	Rajasthani Folk Opera	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	92
1078	7	104	Rammat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	93
1079	7	104	Ranmale	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	94
1080	7	104	Rasdhari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	95
1081	7	104	Rawlo ki Rammat	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	96
1082	7	104	Saharia swang	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	97
1083	7	104	Sangeet Natak	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	98
1084	7	104	Shumang Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	99
1085	7	104	Surabhi Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	100
1086	7	104	Swang	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	101
1087	7	104	Tamasha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	102
1088	7	104	Therukoothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	103
1089	7	104	Tiatr	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	104
1090	7	104	Traditional Folk Drama	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	105
1091	7	104	Turra-Kalangi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	106
1092	7	104	Veedhi Natakam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	107
1093	7	104	Ao Naga ritual performances	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	108
1094	7	104	Bhagoria Dramatic Performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	109
1095	7	104	Braj Raas	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	110
1096	7	104	Dev Jatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	111
1097	7	104	Dhanu Yatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	112
1098	7	104	Gavari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	113
1099	7	104	Jagar Performance	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	114
1100	7	104	Kaniyan Attam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	115
1101	7	104	Krishna Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	116
1102	7	104	Krushna Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	117
1103	7	104	Lai Lung Kham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	118
1104	7	104	Mukhota Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	119
1105	7	104	Narsingh Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	120
1106	7	104	Pandav Lila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	121
1107	7	104	Radha Prema Leela	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	122
1108	7	104	Ramlila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	123
1109	7	104	Raslila	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	124
1110	7	104	Ritual Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	125
1111	7	104	Sahi Jatra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	126
1112	7	104	Tribal ritual performances	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	127
1113	7	104	Tribal Ritual Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	128
1114	7	104	Bahurupiya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	130
1115	7	104	Bahurupiye	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	131
1116	7	104	Bahurupulu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	132
1117	7	104	Bhand	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	133
1118	7	104	Bhand Pather	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	134
1119	7	104	Naqal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	135
1120	7	104	Pagati Veshalu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	136
1121	7	104	Pulivesham	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	137
1122	7	104	Tappeta Gullu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	138
1123	7	104	Alternative Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	139
1124	7	104	Applied Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	140
1125	7	104	Children's Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	141
1126	7	104	Community Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	142
1127	7	104	Dalit Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	143
1128	7	104	Devised Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	144
1129	7	104	Documentary Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	145
1130	7	104	Educational Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	146
1131	7	104	Experimental Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	147
1132	7	104	Feminist Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	148
1133	7	104	Forum Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	149
1134	7	104	Interactive Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	150
1135	7	104	Major Traditions of Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	151
1136	7	104	People's Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	152
1137	7	104	Physical Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	153
1138	7	104	Political Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	154
1139	7	104	Proscenium Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	155
1140	7	104	Site-Specific Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	156
1141	7	104	Street Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	157
1142	7	104	Third Theatre Page 9	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	158
1143	7	104	Tribal Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	159
1144	7	104	Acting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	160
1145	7	104	Allied Theatre Arts	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	161
1146	7	104	Costumes/Make-up	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	162
1147	7	104	Direction	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	163
1148	7	104	Lighting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	164
1149	7	104	Music for Theatre	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	165
1150	7	104	Scenic Design	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	166
1151	7	104	Bommalattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	167
1152	7	104	Gombeyata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	168
1153	7	104	Kathputli	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	169
1154	7	104	Sutrachalita Kandhei (String Puppetry)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	170
1155	7	104	Kandhei Nacha (Puppetry)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	171
1156	7	104	Kathi Kandhei (Rod Puppetry)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	172
1157	7	104	Putola Nach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	173
1158	7	104	Putul Nach	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	174
1159	7	104	Gulabo-Sitabo Puppetry	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	175
1160	7	104	Pavai Koothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	176
1161	7	104	Pavakathakali	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	177
1162	7	104	Chekka Bommalata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	178
1163	7	104	Ravana Chhaya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	179
1164	7	104	Thol Bommalattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	180
1165	7	104	Tholpavakoothu	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	181
1166	7	104	Tholu Bommalata	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	182
1167	7	104	Togalu Gombeyata (Leather Puppetry)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	183
1168	7	104	Gudiya Nritya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	184
1169	7	104	Puppetry	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	185
1170	8	104	Gatka	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
1171	8	104	Musal Khel	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
1172	8	104	Stick Dance (Martial arts)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
1173	8	104	Thoda (Himachal)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
1174	8	104	Paika Akhada	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
1175	8	104	Shabda Vadh (Martial Art Form)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
1176	8	104	Silambattam	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
1177	8	104	Thang-Ta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
1178	8	104	Bazigar	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
1179	8	104	Traditional Kushti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
1180	9	104	Puppetry/Mime/Allied Arts of traditional forms, e.g. Instrument making and Mask making	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	1
1181	9	104	Tribal Mask Making	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	2
1182	9	104	Bhil Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	3
1183	9	104	Bithi Kala	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	4
1184	9	104	Bitti Chitra Painting (Mural)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	5
1185	9	104	Bundeli Wall Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	6
1186	9	104	Ganjapa Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	7
1187	9	104	Garhwal Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	8
1188	9	104	Gond Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	9
1189	9	104	Kalighat Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	10
1190	9	104	Kumaon Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	11
1191	9	104	Madhubani Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	12
1192	9	104	Malwa Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	13
1193	9	104	Mithila Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	14
1194	9	104	Nirmal Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	15
1195	9	104	Paitkar Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	16
1196	9	104	Pithora Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	17
1197	9	104	Saura painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	18
1198	9	104	Traditional Wall Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	19
1199	9	104	Warli Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	20
1200	9	104	Cherial Scroll Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	21
1201	9	104	Manjusha Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	22
1202	9	104	Patachitra (Bengal)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	23
1203	9	104	Pattachitra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	24
1204	9	104	Phad Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	25
1205	9	104	Bundi Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	26
1206	9	104	Delhi Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	27
1207	9	104	Kishangarh Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	28
1208	9	104	Kota Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	29
1209	9	104	Marwar Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	30
1210	9	104	Mewar Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	31
1211	9	104	Mughal Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	32
1212	9	104	Mysore Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	33
1213	9	104	Pahari Miniature Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	34
1214	9	104	Surpur Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	35
1215	9	104	Pichwai Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	36
1216	9	104	Sanchipat Manuscript Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	37
1217	9	104	Shekhawati Fresco Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	38
1218	9	104	Thangka Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	39
1219	9	104	Usta Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	40
1220	9	104	Aipan	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	41
1221	9	104	Alpana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	42
1222	9	104	Bar Boond Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	43
1223	9	104	Chowk-Purana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	44
1305	9	104	Ringal Basketry	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	126
1224	9	104	Jhoti Chita (Floor Painting)	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	45
1225	9	104	Likhai Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	46
1226	9	104	Mandana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	47
1227	9	104	Mandana-style Regional Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	48
1228	9	104	Sanjha	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	49
1229	9	104	Sanjhi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	50
1230	9	104	Tribal Mandana	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	51
1231	9	104	Dusadh Godna Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	52
1232	9	104	Godna Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	53
1233	9	104	Godna Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	54
1234	9	104	Traditional Tattoo Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	55
1235	9	104	Calligraphy	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	56
1236	9	104	Drawing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	57
1237	9	104	Other Visual Arts	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	58
1238	9	104	Painting	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	59
1239	9	104	Tikuli Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	60
1240	9	104	Banarasi Brocade	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	61
1241	9	104	Bhadohi Carpet Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	62
1242	9	104	Bhotiya Wool Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	63
1243	9	104	Chanderi Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	64
1244	9	104	Dhurrie Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	65
1245	9	104	Durrie Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	66
1246	9	104	Handloom Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	67
1247	9	104	Maheshwari Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	68
1248	9	104	Sari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	69
1249	9	104	Thulma Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	70
1250	9	104	Woollen Weaving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	71
1251	9	104	Appliqueart	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	72
1252	9	104	Chikankari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	73
1253	9	104	Embroidery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	74
1254	9	104	Gotapatti	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	75
1255	9	104	Khatwa Applique	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	76
1256	9	104	Sujani Embroidery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	77
1257	9	104	Textile Embroidery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	78
1258	9	104	Traditional Textile Embroidery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	79
1259	9	104	Zardozi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	80
1260	9	104	Zari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	81
1261	9	104	Bagh Print	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	82
1262	9	104	Bagru Printing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	83
1263	9	104	Bandhani	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	84
1264	9	104	Batik	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	85
1265	9	104	Batik Printing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	86
1266	9	104	Block Printing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	87
1267	9	104	Dabu Printing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	88
1268	9	104	Kalamkari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	89
1269	9	104	Leheriya	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	90
1270	9	104	Sanganeri Printing	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	91
1271	9	104	Bel Metal Fish Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	92
1272	9	104	Bell Metal Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	93
1273	9	104	Black Metal	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	94
1274	9	104	Brass Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	95
1275	9	104	Copper Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	96
1276	9	104	Dhokra	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	97
1277	9	104	Filigree	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	98
1278	9	104	Gulabi Meenakari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	99
1279	9	104	Koftgari Metal Work	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	100
1280	9	104	Meenakari	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	101
1281	9	104	Metal Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	102
1282	9	104	Moradabad Brassware	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	103
1283	9	104	Tarkashi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	104
1284	9	104	Thewa Art	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	105
1285	9	104	Black earthenware	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	106
1286	9	104	Blue Pottery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	107
1287	9	104	Gorakhpur Terracotta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	108
1288	9	104	Khurja Pottery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	109
1289	9	104	Molela Terracotta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	110
1290	9	104	Nizamabad Black Pottery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	111
1291	9	104	Pottery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	112
1292	9	104	Terracotta	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	113
1293	9	104	Marble Carving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	114
1294	9	104	Pathar par Nakashi	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	115
1295	9	104	Saharanpur Wood Carving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	116
1296	9	104	Stone Carving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	117
1297	9	104	Wood Carving	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	118
1298	9	104	Wood Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	119
1299	9	104	Bamboo Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	120
1300	9	104	Cane Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	121
1301	9	104	Coconut Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	122
1302	9	104	Horn Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	123
1303	9	104	Moonj Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	124
1304	9	104	Ringal Bamboo Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	125
1306	9	104	Sea Shell	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	127
1307	9	104	Sholapith	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	128
1308	9	104	Sikki Grass Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	129
1309	9	104	Firozabad Glass Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	130
1310	9	104	Kondapalli Toys	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	131
1311	9	104	Lac Bangles	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	132
1312	9	104	Lacquer Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	133
1313	9	104	Nirmal Toys	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	134
1314	9	104	Paper Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	135
1315	9	104	Traditional Jewellery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	136
1316	9	104	Tribal Jewellery	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	137
1317	9	104	Varanasi Wooden Toy Craft	\N	1	2026-12-24 11:38:14	2026-12-24 11:38:14	138
\.


--
-- Data for Name: art_group_types; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_group_types (id, country_id, name, description, status, created_at, updated_at) FROM stdin;
1	104	Band / Music Ensemble	Music bands and instrumental or vocal ensembles	1	2026-10-19 17:10:19	2026-10-19 17:10:19
2	104	Dance Troupe	Groups performing classical, folk or contemporary dance	1	2026-10-19 17:10:19	2026-10-19 17:10:19
3	104	Theatre Company	Groups performing theatre, drama and stage productions	1	2026-10-19 17:10:19	2026-10-19 17:10:19
4	104	Folk Collective	Groups preserving and performing folk arts and traditions	1	2026-10-19 17:10:19	2026-10-19 17:10:19
5	104	Craft Collective	Groups working in traditional crafts and handicrafts	1	2026-10-19 17:10:19	2026-10-19 17:10:19
6	104	Cultural Troupe	Groups performing cultural programmes and events	1	2026-10-19 17:10:19	2026-10-19 17:10:19
7	104	Traditional Art Group	Groups practicing and promoting traditional art forms	1	2026-10-19 17:10:19	2026-10-19 17:10:19
8	104	Multidisciplinary Art Group	Groups working across multiple art forms	1	2026-10-19 17:10:19	2026-10-19 17:10:19
9	104	Literary Group	Groups engaged in poetry, literature and storytelling	1	2026-10-19 17:10:19	2026-10-19 17:10:19
11	104	Informal Artist Group	\N	1	2026-11-13 14:36:16	2026-11-13 14:36:16
12	104	Registered Cultural Group	\N	1	2026-11-13 14:36:16	2026-11-13 14:36:16
13	104	Performing Arts Troupe	\N	1	2026-11-13 14:36:16	2026-11-13 14:36:16
14	104	Folk or Traditional Art Group	\N	1	2026-11-13 14:36:16	2026-11-13 14:36:16
10	104	Other	Other types of artist groups	1	2026-10-19 17:10:19	2026-11-13 14:36:16
\.


--
-- Data for Name: art_institution_types; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_institution_types (id, country_id, name, description, status, created_at, updated_at) FROM stdin;
1	104	Cultural Centre	Cultural and artistic activities centre	1	2026-10-21 06:07:10	2026-10-21 06:07:10
2	104	Academy / School	Arts academy or school	1	2026-10-21 06:07:10	2026-10-21 06:07:10
3	\N	University / Research Institute	University or research institute	1	2026-10-21 06:07:10	2026-10-21 06:07:10
4	\N	Museum / Gallery	Museum or art gallery	1	2026-10-21 06:07:10	2026-10-21 06:07:10
5	\N	Arts Organization	Arts and cultural organization	1	2026-10-21 06:07:10	2026-10-21 06:07:10
6	\N	Other	Other institution type	0	2026-10-21 06:07:10	2026-10-21 06:07:10
\.


--
-- Data for Name: art_languages; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_languages (id, country_id, name, iso_code, status, created_at, updated_at, sort_order) FROM stdin;
1	104	English	en	1	2026-10-19 15:42:59	2026-12-22 11:13:29	1
13	104	Assamese (অসমীয়া)	as	1	2026-10-19 15:42:59	2026-12-22 11:13:29	2
3	104	Bengali (বাংলা)	bn	1	2026-10-19 15:42:59	2026-12-22 11:13:29	3
80	104	Bodo (बड़ो)	brx	1	2026-12-22 11:09:21	2026-12-22 11:13:29	4
81	104	Dogri (डोगरी)	doi	1	2026-12-22 11:09:21	2026-12-22 11:13:29	5
82	104	Goan Konkani (गोवा कोंकणी)	kok	1	2026-12-22 11:09:21	2026-12-22 11:13:29	6
7	104	Gujarati (ગુજરાતી)	gu	1	2026-10-19 15:42:59	2026-12-22 11:13:29	7
10	104	Kannada (ಕನ್ನಡ)	kn	1	2026-10-19 15:42:59	2026-12-22 11:13:29	9
83	104	Kashmiri (कश्मीरी)	ks	1	2026-12-22 11:09:21	2026-12-22 11:13:29	10
84	104	Maithili (मैथिली)	mai	1	2026-12-22 11:09:21	2026-12-22 11:13:29	11
11	104	Malayalam (മലയാളം)	ml	1	2026-10-19 15:42:59	2026-12-22 11:13:29	12
85	104	Manipuri (মণিপুরী)	mni	1	2026-12-22 11:09:21	2026-12-22 11:13:29	13
6	104	Marathi (मराठी)	mr	1	2026-10-19 15:42:59	2026-12-22 11:13:29	14
14	104	Nepali (नेपाली)	ne	1	2026-10-19 15:42:59	2026-12-22 11:13:29	15
12	104	Odia (ଓଡ଼ିଆ)	or	1	2026-10-19 15:42:59	2026-12-22 11:13:29	16
8	104	Punjabi (ਪੰਜਾਬੀ)	pa	1	2026-10-19 15:42:59	2026-12-22 11:13:29	17
15	104	Sanskrit (संस्कृत)	sa	1	2026-10-19 15:42:59	2026-12-22 11:13:29	18
86	104	Santali (संताली)	sat	1	2026-12-22 11:09:21	2026-12-22 11:13:29	19
87	104	Sindhi (سنڌي)	sd	1	2026-12-22 11:09:21	2026-12-22 11:13:29	20
4	104	Tamil (தமிழ்)	ta	1	2026-10-19 15:42:59	2026-12-22 11:13:29	21
5	104	Telugu (తెలుగు)	te	1	2026-10-19 15:42:59	2026-12-22 11:13:29	22
9	104	Urdu (اردو)	ur	1	2026-10-19 15:42:59	2026-12-22 11:13:29	23
2	104	Hindi (हिन्दी)	hi	1	2026-10-19 15:42:59	2026-12-22 11:14:07	8
\.


--
-- Data for Name: art_regions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.art_regions (id, country_id, region_code, name, short_name, region_type, status, created_at, updated_at) FROM stdin;
1	104	1	Jammu And Kashmir	JK	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
2	104	2	Himachal Pradesh	HP	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
3	104	3	Punjab	PB	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
4	104	4	Chandigarh	CH	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
5	104	5	Uttarakhand	UT	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
6	104	6	Haryana	HR	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
7	104	7	Delhi	DL	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
8	104	8	Rajasthan	RJ	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
9	104	9	Uttar Pradesh	UP	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
10	104	10	Bihar	BR	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
11	104	11	Sikkim	SK	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
12	104	12	Arunachal Pradesh	AR	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
13	104	37	Ladakh	LK	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
14	104	14	Manipur	MN	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
15	104	31	Lakshadweep	LD	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
16	104	16	Tripura	TR	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
17	104	18	Assam	AS	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
18	104	19	West Bengal	WB	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
19	104	20	Jharkhand	JH	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
20	104	21	Odisha	OD	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
21	104	22	Chhattisgarh	CG	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
22	104	23	Madhya Pradesh	MP	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
23	104	24	Gujarat	GJ	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
24	104	27	Maharashtra	MH	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
25	104	28	Andhra Pradesh	AP	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
26	104	29	Karnataka	KR	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
27	104	30	Goa	GA	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
28	104	38	The Dadra And Nagar Haveli And Daman And Diu	DN	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
29	104	32	Kerala	KL	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
30	104	33	Tamil Nadu	TN	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
31	104	34	Puducherry	PD	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
32	104	36	Telangana	TL	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
33	104	35	Andaman And Nicobar Islands	AN	Union Territory	1	2026-10-19 16:30:28	2026-10-19 16:30:28
34	104	13	Nagaland	NL	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
35	104	17	Meghalaya	ML	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
36	104	15	Mizoram	MZ	State	1	2026-10-19 16:30:28	2026-10-19 16:30:28
\.


--
-- Data for Name: artist_account_activations; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_account_activations (user_id, token_hash, expires_at, created_at, updated_at) FROM stdin;
92	ee3ea2d652724af2a4d1cc8f8821564cc3cca54b4adaaa72367de92639e28cff	2026-11-06 12:48:18	2026-11-05 12:48:18	2026-11-05 12:48:18
93	b285217e5c5a9709dc213d021191b6ee2ad7f26f5f2da844e025f6feb2bc0398	2026-11-07 06:46:13	2026-11-06 06:46:13	2026-11-06 06:46:13
94	ee21ea1257b13b08cb2f319e09bbbf1f9fe77c1490f313c8a57c0cfdbd098ec1	2026-11-07 08:19:48	2026-11-06 08:19:48	2026-11-06 08:19:48
95	a0623cdbcaca02e581aec89ea42a115c7cc2775776f3ced430fbfc9f111077e2	2026-11-10 17:55:40	2026-11-09 17:55:40	2026-11-09 17:55:40
\.


--
-- Data for Name: artist_availabilities; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_availabilities (id, user_id, day, status, note, created_at, updated_at) FROM stdin;
16	141	2027-12-31	unavailable	\N	2026-12-01 18:05:54	2026-12-01 18:05:54
6	141	2026-12-01	available	\N	2026-12-01 18:04:08	2026-12-01 18:24:40
7	141	2026-12-02	available	\N	2026-12-01 18:04:08	2026-12-01 18:24:40
8	141	2026-12-03	available	\N	2026-12-01 18:04:08	2026-12-01 18:24:40
9	141	2026-12-04	available	\N	2026-12-01 18:04:08	2026-12-01 18:24:40
10	141	2026-12-05	available	\N	2026-12-01 18:04:48	2026-12-01 18:24:40
15	141	2026-12-06	available	\N	2026-12-01 18:05:17	2026-12-01 18:24:40
29	141	2026-12-07	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
17	141	2026-12-08	available	\N	2026-12-01 18:19:30	2026-12-01 18:24:40
18	141	2026-12-09	available	\N	2026-12-01 18:19:30	2026-12-01 18:24:40
19	141	2026-12-10	available	\N	2026-12-01 18:19:30	2026-12-01 18:24:40
33	141	2026-12-11	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
34	141	2026-12-12	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
35	141	2026-12-13	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
36	141	2026-12-14	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
37	141	2026-12-15	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
38	141	2026-12-16	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
20	141	2026-12-17	available	\N	2026-12-01 18:24:09	2026-12-01 18:24:40
21	141	2026-12-18	available	\N	2026-12-01 18:24:09	2026-12-01 18:24:40
22	141	2026-12-19	available	\N	2026-12-01 18:24:09	2026-12-01 18:24:40
42	141	2026-12-20	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
43	141	2026-12-21	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
44	141	2026-12-22	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
45	141	2026-12-23	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
46	141	2026-12-24	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
47	141	2026-12-25	available	\N	2026-12-01 18:24:40	2026-12-01 18:24:40
\.


--
-- Data for Name: artist_awards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_awards (id, registration_type, registration_id, award_id, award_year, certificate_path, description, created_at, updated_at, award_name) FROM stdin;
1	5	10	6	1811	artist-awards/9jYhH824QcMoKnTP3I44NAGrOGIJbQgFA7wiWKRt.pdf	sunt auctus vulpes	2026-10-25 18:47:19	2026-10-25 18:47:19	\N
2	5	10	4	1837	artist-awards/IZo4wEolva7CFsgeBG3GMJqWlKmvX3AxHBOxqydj.pdf	tabesco verbera cuppedia	2026-10-25 18:47:19	2026-10-25 18:47:19	\N
3	5	10	7	2024	artist-awards/62Xuu5OE12hLB8ExlpON2yDdifa1QMfIbuGaRfvE.pdf	Description	2026-10-25 18:47:19	2026-10-25 18:47:19	\N
4	5	11	7	2001	artist-awards/mWbC4gk7d87NVLJYOEk0GXnh9GiGQe2wfufaLtPa.pdf	Aspernatur Nam vel blanditiis lorem aliquam doloremque dolore velit nesciunt atque amet illum voluptatem ullamco error a et et necessitatibus first	2026-10-26 06:12:29	2026-11-04 06:32:35	\N
5	5	11	6	2002	artist-awards/9YSvOtPh64PyZsPzQcJOe0OY8PJ9raZ10i7M535j.pdf	Aspernatur Nam vel blanditiis lorem aliquam doloremque dolore velit nesciunt atque amet illum voluptatem ullamco error a et et necessitatibusAspernatur Nam vel blanditiis lorem aliquam doloremque dolore velit nesciunt atque amet illum voluptatem ullamco error a et et necessitatibus second	2026-10-26 06:12:29	2026-11-04 06:32:35	\N
6	6	4	4	2005	artist-awards/LDOdn3zwp8bk49yOJAJoQ7PUCu6iQhgGk5KFSUev.pdf	Dolores velit pariatur Sequi ipsa laboris in inventore repudiandae cumque qui culpa sed commodo iure dolore aliquid dolorem	2026-10-26 06:15:18	2026-11-04 07:03:42	\N
7	6	4	2	2006	artist-awards/u5QRu7WnJ2yPmR307u4gKRkAnUCk7EQWRm70ewIV.pdf	Dolores velit pariatur Sequi ipsa laboris in inventore repudiandae cumque qui culpa sed commodo iure dolore aliquid dolorem	2026-10-26 06:15:18	2026-11-04 07:03:42	\N
8	7	3	5	2010	artist-awards/MKcxGS4Qacls1Ce6Jv90i2xi1Stf7XEKzw8ILlD8.pdf	Magni dolores voluptas eum nisi incidunt autem eu odio itaque in	2026-10-26 06:19:57	2026-11-04 07:08:48	\N
9	7	3	2	2009	artist-awards/QFZ0WbzbrjjdVbsRy1inryHZiTTdLvCg5uvzIOHT.pdf	Libero quia a tenetur sint est veniam qui voluptas et libero non laborum quo sit nostrum reprehenderit dicta	2026-10-26 06:19:57	2026-11-04 07:08:48	\N
10	7	3	8	2012	artist-awards/Js1U4bEbJWHLXbNFfs4ho7QBZJgGex8NCkbJZOfw.pdf	Vel dignissimos libero ex aperiam rerum	2026-10-26 06:19:57	2026-11-04 07:08:48	\N
11	7	4	7	1870	\N	compono volup tergum	2026-10-27 08:39:51	2026-10-27 08:39:51	\N
12	5	12	2	1869	\N	aggredior ademptio umbra	2026-10-27 08:43:12	2026-10-27 08:43:12	\N
13	5	13	5	1894	\N	absum vivo trepide	2026-10-27 10:10:29	2026-10-27 10:11:24	\N
14	5	13	5	1974	\N	tremo trepide succurro	2026-10-27 10:10:29	2026-10-27 10:11:24	\N
15	5	13	2	1853	\N	voco blanditiis adsidue	2026-10-27 10:10:29	2026-10-27 10:11:24	\N
21	5	19	5	2025	\N	adear test	2026-10-27 18:05:06	2026-10-27 18:05:06	\N
22	5	19	4	2024	\N	adear dens seconf	2026-10-27 18:05:06	2026-10-27 18:05:06	\N
23	5	19	2	2005	\N	awarddescthird	2026-10-27 18:05:06	2026-10-27 18:05:06	\N
24	5	20	6	2024	artist-awards/KFcqhlUszn27PfrcCvsH2GNa96iwPANzZt9Q7pJg.pdf	Description Description Description Description	2026-10-28 06:37:49	2026-10-28 08:26:12	\N
25	5	28	2	2013	\N	Padma Bhushan	2026-10-29 13:35:36	2026-10-29 13:35:36	\N
26	5	28	1	2002	\N	Padma Shri	2026-10-29 13:35:36	2026-10-29 13:35:36	\N
27	5	42	1	2006	\N	Padma Shri	2026-10-29 13:36:03	2026-10-29 13:36:03	\N
28	5	11	2	2003	artist-awards/6F5RIYn65WP0xxfZdTFYtkJEnIZBAhfqDDqcMz5y.pdf	Announcement and official submission guidelines relating to the 65th National Exhibition of Art under the Lalit Kala Akademi, Ministry of Culture third	2026-11-04 06:32:35	2026-11-04 06:32:35	\N
29	5	11	1	2004	artist-awards/Xu6CEUUXl9vB35cUAGx4q2OFYsEaMT6gsoiwrqYj.pdf	\N	2026-11-04 06:32:35	2026-11-04 06:32:35	\N
30	6	4	3	2007	artist-awards/el8Sxq8rUcp48Sj69gNgz26COQX1INGDeF88oDMy.pdf	Dolores velit pariatur Sequi ipsa laboris in inventore repudiandae cumque qui culpa sed commodo iure dolore aliquid dolorem	2026-11-04 07:03:42	2026-11-04 07:03:42	\N
31	6	4	5	2008	artist-awards/mICSh7wvW9lLqmd1BIHqmA2mVPOH6xlyjBNNiL5Q.pdf	Dolores velit pariatur Sequi ipsa laboris in inventore repudiandae cumque qui culpa sed commodo iure dolore aliquid dolorem	2026-11-04 07:03:42	2026-11-04 07:03:42	\N
32	7	3	4	2013	artist-awards/6ptCM2r8fv12ujBudvywbnCvOG92us0QL7Ad8Sq9.pdf	Vel dignissimos libero ex aperiam rerum	2026-11-04 07:08:48	2026-11-04 07:08:48	\N
33	5	52	1	1986	\N	crapula optio dolore	2026-11-05 12:48:18	2026-11-05 12:48:18	\N
34	5	52	2	2005	\N	\N	2026-11-05 12:48:18	2026-11-05 12:48:18	\N
35	5	53	7	1929	\N	astrum adfectus abutor	2026-11-06 06:46:13	2026-11-06 06:46:13	\N
36	5	54	3	1810	\N	arguo occaecati cedo	2026-11-06 08:19:48	2026-11-06 08:19:48	\N
\.


--
-- Data for Name: artist_group_details; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_group_details (id, registration_type, user_id, group_type_id, group_name, group_type, other_group_type, establishment_year, registration_number, total_members, art_form_id, other_art_form, language_id, group_description, identity_document, profile_photo, portfolio_link, supporting_document, awards, created_at, updated_at, primary_art_form_id, public_profile, declaration_accepted_at, id_proof_type) FROM stdin;
2	group	17	5	Demo gn	Craft Collective	\N	2022	reggroup-000001	10	85	\N	\N	The BRICS Artist Registry is intended to provide a platform for registration and listing of eligible artists, performers, practitioners and recognised arts and cultural organisations/institutions.\r\n\r\nRegistration and listing are subject to the applicable eligibility requirements and verification/authentication by the designated Nodal Agency of the respective country.	\N	\N	https://bricsartist.celervsystems.in/	\N	The BRICS Artist Registry is intended to provide a platform for registration and listing of eligible artists, performers, practitioners and recognised arts and cultural organisations/institutions.\r\n\r\nRegistration and listing are subject to the applicable eligibility requirements and verification/authentication by the designated Nodal Agency of the respective country.	2026-10-21 08:30:31	2026-10-21 08:30:31	\N	f	\N	\N
4	group	32	1	Rigel Best	Band / Music Ensemble	\N	1998	604	27093	71,91,86	\N	13,3,1	Through a searchable digital directory, it aims to enhance visibility, foster professional connections, and promote cultural exchange and collaboration among creative communities.	kyc/artists/9ygmE0CF1JDi04DIVM5pwOmlGy4ZgJyd5RumRhBV.pdf	artists/1yuRy4CafVepfUzwEgzxdV4jPdLmGTnMF1zzAQhv.png	\N	artists/n2Zt23WzaDnWzMlIiqbsfegD2aI3KTwL4O0RRA52.pdf,artists/RuOgGV09kpkouxySwTs7alH3Y4IMluwrr6pAxa2e.pdf	\N	2026-10-26 06:15:18	2026-11-04 07:03:42	\N	f	\N	\N
10	group	148	2	Song Dance Group 1	Dance Troupe	\N	\N	\N	100	59,70,71,76,85,86,575,620,632	\N	1,2,3,4,5,6,7,8,9,10,11,12,13	The group's style, cultural practice and performance focus.	kyc/artists/51pbjq0vEvhmqVJmWy3T9oGPuBiheEplnQTNWicN.pdf	artists/qBIdlzB74AZPwfzllLFsTy5K5ug1Ly8XjSUdzzgV.jpg	\N	\N	\N	2026-12-14 15:51:55	2026-12-14 15:51:55	59	t	2026-12-14 15:51:55	Driving Licence
3	group	20	9	Mamie Frami	Literary Group	\N	1873	243	51036	71,86	\N	13	Perspiciatis corroboro beatus thymbra. Universe testimonium adeptio suus carus aranea venio. Approbo vulnero vacuus vulgaris amicitia iure.	\N	artists/shuwsPmPljEEhJFbc4xajJ6c6AvZZaKY8htg1Ks5.png	Decens abstergo numquam.	artists/AQzzEspp6OjpcYt7fA8c2SbcUfKM3LDU1B0HLZqn.pdf	aegre patria sollicito	2026-10-21 12:24:46	2026-10-21 12:24:46	\N	f	\N	\N
11	group	150	6	Ajay Artist Group 1	Cultural Troupe	\N	\N	\N	100	86,59,71,85	\N	1,2,3,4,5,6,7,8,9,10,11,12,13	The group's style, cultural practice and performance focus.	kyc/artists/8r3yqhibKYWPZl6Y49Dh7E9RMyPmrMEgETlET5Fv.pdf	artists/7G6sP4F8tqSsihqK2NZod6muLuxMeU3M1BcVR3aj.jpg	\N	\N	\N	2026-12-14 17:04:22	2026-12-23 18:02:53	86	t	2026-12-23 18:02:53	Voter ID
\.


--
-- Data for Name: artist_group_members; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_group_members (id, group_id, artist_id, member_role, created_at, updated_at) FROM stdin;
3	148	141	Artist Member	2026-12-14 15:58:13	2026-12-14 15:58:13
4	148	142	Artist Member	2026-12-14 15:59:15	2026-12-14 15:59:15
6	148	145	Lead Artist	2026-12-14 16:00:46	2026-12-14 16:00:46
8	150	145	Lead Artist	2026-12-14 17:00:39	2026-12-14 17:00:39
9	150	122	Artist Member	2026-12-14 17:10:57	2026-12-14 17:10:57
10	151	145	Lead Artist	2026-12-14 18:31:15	2026-12-14 18:31:15
13	150	143	Artist Member	2026-12-16 14:46:17	2026-12-16 14:46:17
14	150	147	Artist Member	2026-12-16 14:46:25	2026-12-16 14:46:25
15	150	102	Dancer	2026-12-17 17:26:02	2026-12-17 17:26:02
17	103	102	Artist Member	2026-12-23 12:31:25	2026-12-23 12:31:25
18	103	115	Artist Member	2026-12-23 12:46:58	2026-12-23 12:46:58
19	103	141	Artist Member	2026-12-23 12:47:05	2026-12-23 12:47:05
\.


--
-- Data for Name: artist_institution_details; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_institution_details (id, user_id, institution_name, institution_type, other_institution_type, establishment_year, institution_registration_type, registration_number, art_form_id, other_art_form, website, institution_description, identity_document, authorization_letter, cultural_activities, training_research_activities, language_id, associated_artists, institution_logo, brochure_path, major_events, awards, collaborations, portfolio_link, registration_certificate, supporting_documents, created_at, updated_at, sub_category, hosts_programmes, programme_types, audience_size, venue_availability, venue_types, venue_facilities, venue_locations, public_profile, authorisation_declared_at, declaration_accepted_at, id_proof_type) FROM stdin;
4	34	Institution name	Academy / School	\N	2024	\N	\N	71,91	\N	\N	Institution Description	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-10-27 08:39:51	2026-10-27 08:39:51	\N	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N
10	103	Cultural Dance Academy	Cultural Institution	\N	2021	\N	\N	\N	\N	https://www.youtube.com/	Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation	\N	\N	\N	\N	1,2	\N	artists/h8YJGark4WsQIol3NXEur4VOgtyBbctGSRe4V8e0.jpg	\N	\N	\N	\N	\N	\N	\N	2026-11-23 15:35:22	2026-11-25 10:06:33	Akademi	yes	Cultural festivals,School / college events,Government programmes	\N	\N	\N	\N	\N	f	2026-11-25 10:06:33	2026-11-25 10:06:33	\N
3	33	Maite Reyes	Cultural Centre	\N	1973	Pariatur Ut quae un	454	71,91,86	\N	https://bricsartist.celervsystems.in	Announcement and official submission guidelines relating to the 65th National Exhibition of Art under the Lalit Kala Akademi, Ministry of Culture. Institution Description	kyc/artists/XgqRkKnokvwWz5uRIO2cuMlidluLDjtJkTftM6uY.pdf	artists/ZWvOXDJBgnLVLrRcRJR1tAhCh45OsC8AWjQYyTRV.pdf	Announcement and official submission guidelines relating to the 65th National Exhibition of Art under the Lalit Kala Akademi, Ministry of Culture. Cultural Activities	Announcement and official submission guidelines relating to the 65th National Exhibition of Art under the Lalit Kala Akademi, Ministry of Culture. Research Activities	\N	20	artists/o1y4a5ZDgis2ihDo4tk9WPbKxfnHg4mbrRtQqrlN.png	artists/jN28bVncaKgtR4Um63pcZ6ZwkfPbSdFqU39p8KSP.pdf	Proident sequi qui	\N	Fugiat dicta porro v	\N	artists/e1GTTFgJsHNvMWfpD6qsdC4ODu3CKvyVcqPoXG2r.pdf	artists/Kd9ZhENAxqoXzifNS0lKy4AcTzXy6hLEiU146bBH.pdf,artists/ETAeSaAPzL3yrNW8Ki92PWBiWWkl1qLhnVToz4Jf.pdf	2026-10-26 06:19:57	2026-11-04 07:08:48	\N	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N
1	21	Andres Jenkins	Arts Organization	\N	1925	Ullam vere angelus debeo custodia abbas quisquam.	514	59,91	\N	https://www.google.com/	Aeger subnecto virtus adulatio tabgo depereo. Calculus circumvenio explicabo spoliatio solitudo. Civis dens vinculum comburo animadverto facere advenio deleniti atrox.	\N	\N	Universe cornu reprehenderit cultura despecto alii occaecati agnosco sto.	Curiositas vitiosus aureus avarus.	\N	519	artists/KiK0yVp8LJNV4a9JyF39MmnPdCenYSBNa2VKtVT7.png	artists/bq3ShW7hvix3Db8ImHgRmS829Bfwn89s1wJk4kDA.pdf	Fuga defungo socius.	tremo tenax trucido	Beatus carus quia condico tracto.	\N	\N	artists/pkUeIDHRbmwlXvOTIjJB8QVg48Svi8V1DppjrsBx.pdf	2026-10-21 12:27:58	2026-10-21 12:27:58	\N	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N
2	22	Sonny Little	Arts Organization	\N	1924	Demitto eveniet audacia civis volo tremo brevis tum veniam.	243	\N	Other art form	https://moc.tagbin.in	Vox mollitia undique curriculum cursim. Degenero tabernus cultura vulpes callide textilis adulatio antea curia laudantium. Cursim aro voro.	kyc/artists/85kAPWTKKYbV1Sq5PIBeS5IyJhWUVIs9FklnurA6.pdf	artists/gy3hQ4RymxuRmVNb9kQSSY1Lpqmr2mQ3K2OpU4dG.pdf	Solum approbo adsidue arcus nihil bestia curiositas.	Vulpes dolorem correptius desipio advenio dolor addo.	\N	42	artists/EC4mhLPjVTeufdCWxA8iRpHD3LrjgMOrK2d703gT.png	artists/jq8ewMNmYZepMA1o1D8rkSFo9yGannSBBwcJoGAE.pdf	Amaritudo est pel totus verto universe circumvenio.	dedico coadunatio placeat	Aequus adflicto ancilla creta aedificium terga conservo cinis tracto.	\N	artists/8l9egTSSunojuuvAxeiQfU8X4u9XPjJwIaJywopU.pdf	artists/d7HHiPsGEJbj830Yc3SaOwQwEVYb6euM84UUJqHL.pdf	2026-10-21 12:35:17	2026-10-21 12:35:17	\N	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N
\.


--
-- Data for Name: artist_institution_portfolio_links; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_institution_portfolio_links (id, institution_detail_id, portfolio_link, created_at, updated_at) FROM stdin;
1	1	https://bricsartist.celervsystems.in/	2026-10-21 12:27:58	2026-10-21 12:27:58
2	1	https://moc.tagbin.in/	2026-10-21 12:27:58	2026-10-21 12:27:58
3	1	https://www.google.com/	2026-10-21 12:27:58	2026-10-21 12:27:58
4	2	https://www.google.com/?zx=1792585626450	2026-10-21 12:35:17	2026-10-21 12:35:17
5	2	https://moc.tagbin.in/	2026-10-21 12:35:17	2026-10-21 12:35:17
\.


--
-- Data for Name: artist_performance_calls; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_performance_calls (id, user_id, mode, scheduled_at, venue, meeting_link, instructions, status, remarks, created_by, updated_by, created_at, updated_at, art_centre_id) FROM stdin;
11	145	online	2026-12-04 16:14:00	\N	https://developers.facebook.com/docs/graph-api	\N	completed	\N	128	128	2026-12-04 16:11:56	2026-12-04 16:14:49	\N
12	146	online	2026-12-08 12:16:00	\N	https://support.microsoft.com/en-us/teams/personal/meetings-calls/create-a-meeting-in-microsoft-teams-personal	\N	cancelled	canceled	128	128	2026-12-08 12:15:36	2026-12-10 11:38:35	\N
13	148	physical	2026-12-14 16:56:00	Demo Centre 1\nNOIDA, Gautam Buddha Nagar, Uttar Pradesh	\N	\N	completed	Performed	128	128	2026-12-14 16:55:47	2026-12-14 16:56:26	3
14	147	physical	2026-12-14 16:58:00	Demo Centre 2\nAzamgarh, Uttar Pradesh	\N	\N	completed	performance completed	128	128	2026-12-14 16:57:14	2026-12-14 16:59:17	4
15	150	physical	2026-12-14 17:07:00	Demo Centre 1\nNOIDA, Gautam Buddha Nagar, Uttar Pradesh	\N	\N	completed	\N	128	128	2026-12-14 17:06:10	2026-12-14 17:08:15	3
\.


--
-- Data for Name: artist_portfolio_links; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_portfolio_links (id, registration_type, registration_id, portfolio_link, created_at, updated_at) FROM stdin;
1	5	4	https://coreui.io	2026-10-25 15:22:19	2026-10-25 15:22:19
2	5	4	https://www.google.com/	2026-10-25 15:22:19	2026-10-25 15:22:19
3	5	4	https://www.facebook.com/	2026-10-25 15:22:19	2026-10-25 15:22:19
4	5	4	https://www.microsoft.com/	2026-10-25 15:22:19	2026-10-25 15:22:19
5	5	5	https://coreui.io/	2026-10-25 15:26:10	2026-10-25 15:26:10
6	5	5	https://www.microsoft.com/	2026-10-25 15:26:10	2026-10-25 15:26:10
9	5	10	http://localhost/brics/artist-registration	2026-10-25 18:47:19	2026-10-25 18:47:19
18	7	4	http://localhost/brics/cp/artist/create	2026-10-27 08:39:51	2026-10-27 08:39:51
19	5	12	http://localhost/brics/cp/artist/create	2026-10-27 08:43:12	2026-10-27 08:43:12
23	5	13	http://localhost/brics/cp/artist/createaaaa	2026-10-27 10:11:24	2026-10-27 10:11:24
24	5	13	http://localhost/brics/cp/artist/createbbb	2026-10-27 10:11:24	2026-10-27 10:11:24
25	5	13	http://localhost/brics/cp/artist/createccc	2026-10-27 10:11:24	2026-10-27 10:11:24
36	5	19	http://localhost/brics/cp/artist	2026-10-27 18:05:06	2026-10-27 18:05:06
39	5	20	http://localhost/brics/artist-registration	2026-10-28 08:26:12	2026-10-28 08:26:12
40	5	20	http://localhost/brics/artist-registrationtest	2026-10-28 08:26:12	2026-10-28 08:26:12
41	5	21	https://youtu.be/AMuFnlnDd60	2026-10-29 13:35:22	2026-10-29 13:35:22
42	5	21	https://youtu.be/pXmRBe-qb5g	2026-10-29 13:35:22	2026-10-29 13:35:22
43	5	22	https://www.youtube.com/watch?v=VCrIHAuIcww	2026-10-29 13:35:24	2026-10-29 13:35:24
44	5	22	https://www.youtube.com/watch?v=0hMkcKXLDtU	2026-10-29 13:35:24	2026-10-29 13:35:24
45	5	22	https://www.youtube.com/watch?v=20Uq5k-QQdI	2026-10-29 13:35:24	2026-10-29 13:35:24
46	5	23	https://youtu.be/CyrB_6pdF78	2026-10-29 13:35:26	2026-10-29 13:35:26
47	5	23	https://www.youtube.com/watch?v=rLY3YFCr8DI	2026-10-29 13:35:26	2026-10-29 13:35:26
48	5	23	https://www.youtube.com/watch?v=wcbeHFB2J1c	2026-10-29 13:35:26	2026-10-29 13:35:26
49	5	23	https://www.youtube.com/watch?v=bFYiNVyOdrs	2026-10-29 13:35:26	2026-10-29 13:35:26
50	5	23	https://www.youtube.com/watch?v=ME8HGFBHTDw	2026-10-29 13:35:26	2026-10-29 13:35:26
51	5	24	https://www.youtube.com/watch?v=C-gXLk3LvfY	2026-10-29 13:35:28	2026-10-29 13:35:28
52	5	24	https://youtu.be/ZQiuYbskquU	2026-10-29 13:35:28	2026-10-29 13:35:28
53	5	24	https://www.youtube.com/watch?v=nGQh7ibutrQ	2026-10-29 13:35:28	2026-10-29 13:35:28
54	5	24	https://youtu.be/1qK29PdfUD8	2026-10-29 13:35:28	2026-10-29 13:35:28
55	5	24	https://www.youtube.com/watch?v=DpQdMw4Esnc	2026-10-29 13:35:28	2026-10-29 13:35:28
56	5	24	https://www.youtube.com/watch?v=80iZE2Ur_hE	2026-10-29 13:35:28	2026-10-29 13:35:28
57	5	24	https://youtu.be/0vydy9dLYMA	2026-10-29 13:35:28	2026-10-29 13:35:28
58	5	24	https://www.youtube.com/watch?v=CNChnZxQ5Z8	2026-10-29 13:35:28	2026-10-29 13:35:28
59	5	24	https://www.youtube.com/watch?v=GtHQrKnp3kw	2026-10-29 13:35:28	2026-10-29 13:35:28
60	5	24	https://www.youtube.com/watch?v=yuuaQzppS8I	2026-10-29 13:35:28	2026-10-29 13:35:28
61	5	25	https://www.youtube.com/watch?v=JzwIiB	2026-10-29 13:35:30	2026-10-29 13:35:30
62	5	26	https://youtu.be/GdLfxWaNYdM	2026-10-29 13:35:32	2026-10-29 13:35:32
63	5	26	https://youtu.be/tma0eiJCke0	2026-10-29 13:35:32	2026-10-29 13:35:32
64	5	27	https://drive.google.com/file/d/0B6UO-	2026-10-29 13:35:34	2026-10-29 13:35:34
65	5	28	https://youtu.be/03dnhaeH4hAExcerpts	2026-10-29 13:35:36	2026-10-29 13:35:36
66	5	29	https://youtu.be/tLGPbr0VzIQ	2026-10-29 13:35:38	2026-10-29 13:35:38
67	5	29	https://youtu.be/LyHxC41pzNo	2026-10-29 13:35:38	2026-10-29 13:35:38
68	5	29	https://youtu.be/865ELOgifqc	2026-10-29 13:35:38	2026-10-29 13:35:38
69	5	29	https://youtu.be/q53kGL8OWpE	2026-10-29 13:35:38	2026-10-29 13:35:38
70	5	30	https://www.youtube.com/anweshadasdancer	2026-10-29 13:35:39	2026-10-29 13:35:39
71	5	31	https://www.youtube.com/watch?v=yc1A8Q75WJg	2026-10-29 13:35:41	2026-10-29 13:35:41
72	5	31	https://www.youtube.com/watch?v=SMbwqHd4R-c	2026-10-29 13:35:41	2026-10-29 13:35:41
73	5	31	https://www.youtube.com/watch?v=x9a2E8tJyVk	2026-10-29 13:35:41	2026-10-29 13:35:41
74	5	31	https://www.youtube.com/watch?v=xKxv4j-IqKg	2026-10-29 13:35:41	2026-10-29 13:35:41
75	5	31	https://www.youtube.com/watch?v=Z-	2026-10-29 13:35:41	2026-10-29 13:35:41
76	5	32	https://www.youtube.com/watch?v=awp_yIblFfU&feature=youtu.be	2026-10-29 13:35:43	2026-10-29 13:35:43
77	5	32	https://www.youtube.com/watch?v=P_4C-qUrUV8&feature=youtu.be	2026-10-29 13:35:43	2026-10-29 13:35:43
78	5	33	https://www.youtube.com/watch?v=e2PJ9NQe8Zg	2026-10-29 13:35:45	2026-10-29 13:35:45
79	5	34	https://www.youtube.com/watch?v=jyrqwvub_dsKANAKAKINIKINI	2026-10-29 13:35:47	2026-10-29 13:35:47
80	5	34	https://www.youtube.com/watch?v=O3ABtZ3bH7oJINAPATHA	2026-10-29 13:35:47	2026-10-29 13:35:47
81	5	34	https://www.youtube.com/watch?v=IX5enMrmg5oSHIVAPATHA	2026-10-29 13:35:47	2026-10-29 13:35:47
82	5	34	https://www.youtube.com/watch?v=qIw6d2LMwWQKAVYAKANNIKA	2026-10-29 13:35:47	2026-10-29 13:35:47
83	5	34	https://www.youtube.com/watch?v=NBJ0rTMOCPc	2026-10-29 13:35:47	2026-10-29 13:35:47
84	5	35	https://youtu.be/O0tFprmaI5g	2026-10-29 13:35:49	2026-10-29 13:35:49
85	5	35	https://youtu.be/kd0-Yermi80	2026-10-29 13:35:49	2026-10-29 13:35:49
86	5	36	https://www.youtube.com/watch?v=XH5bfLk9DCI	2026-10-29 13:35:51	2026-10-29 13:35:51
87	5	36	https://www.youtube.com/watch?v=58C_b8U7EaA	2026-10-29 13:35:51	2026-10-29 13:35:51
88	5	36	https://www.youtube.com/watch?v=BmohRdk1NPc	2026-10-29 13:35:51	2026-10-29 13:35:51
89	5	36	https://www.youtube.com/watch?v=SIjaFi2HXY8	2026-10-29 13:35:51	2026-10-29 13:35:51
90	5	37	https://youtu.be/l5AnjpmpTPI	2026-10-29 13:35:53	2026-10-29 13:35:53
91	5	37	https://www.youtube.com/shared?ci=X37lGDQwSoo	2026-10-29 13:35:53	2026-10-29 13:35:53
92	5	38	https://www.youtube.com/watch?v=0Hoh8laA01E	2026-10-29 13:35:55	2026-10-29 13:35:55
93	5	38	https://www.youtube.com/watch?v=ET6sD6331Vs	2026-10-29 13:35:55	2026-10-29 13:35:55
94	5	39	Https://youtu.be/cboltivdfag	2026-10-29 13:35:57	2026-10-29 13:35:57
95	5	40	https://www.youtube.com/watch?v=ebX5IsuFtFk	2026-10-29 13:35:59	2026-10-29 13:35:59
96	5	40	https://www.youtube.com/watch?v=2a-kyDJwzWw	2026-10-29 13:35:59	2026-10-29 13:35:59
97	5	40	https://www.youtube.com/watch?v=2LOKPQju4nU	2026-10-29 13:35:59	2026-10-29 13:35:59
98	5	41	https://www.youtube.com/watch?v=TmSvJ0SDikE	2026-10-29 13:36:01	2026-10-29 13:36:01
99	5	41	https://www.youtube.com/watch?v=-hebkRT5a3Q	2026-10-29 13:36:01	2026-10-29 13:36:01
100	5	41	https://www.youtube.com/channel/UCkp8RyMJtNjdZPJ-1lRTaxQ	2026-10-29 13:36:01	2026-10-29 13:36:01
101	5	42	https://www.youtube.com/watch?v=Ap58T2zwppk	2026-10-29 13:36:03	2026-10-29 13:36:03
102	5	42	https://www.youtube.com/watch?v=OhmXbq5PrZM	2026-10-29 13:36:03	2026-10-29 13:36:03
103	5	42	https://www.youtube.com/watch?v=I-Rd90pMiRYPanchalingam	2026-10-29 13:36:03	2026-10-29 13:36:03
104	5	42	https://www.youtube.com/watch?v=UuT5-EIxFDU	2026-10-29 13:36:03	2026-10-29 13:36:03
105	5	43	http://www.lavanyasankar.com/	2026-10-29 13:36:05	2026-10-29 13:36:05
106	5	43	https://m.youtube.com/watch?v=6USbUIuGOZQ	2026-10-29 13:36:05	2026-10-29 13:36:05
107	5	43	https://www.youtube.com/watch?v=7_t315WKNMM&sns=em	2026-10-29 13:36:05	2026-10-29 13:36:05
108	5	43	https://www.youtube.com/watch?v=9cmyyGS9iCM&sns=em	2026-10-29 13:36:05	2026-10-29 13:36:05
109	5	43	https://youtu.be/39IzqiaHN2M	2026-10-29 13:36:05	2026-10-29 13:36:05
110	5	44	https://youtu.be/cwqafmleeeu	2026-10-29 13:36:07	2026-10-29 13:36:07
111	5	44	https://livestream.com/shaalelive/heritage/vid	2026-10-29 13:36:07	2026-10-29 13:36:07
112	5	45	https://www.youtube.com/watch?v=lRmkJCe1Ius	2026-10-29 13:36:09	2026-10-29 13:36:09
113	5	45	https://www.youtube.com/watch?v=lRmkJCe1Ius&authuser=0	2026-10-29 13:36:09	2026-10-29 13:36:09
114	5	46	https://www.youtube.com/watch?v=HRj0_U2gSxQ&t=2632s	2026-10-29 13:36:11	2026-10-29 13:36:11
115	5	46	https://www.youtube.com/watch?v=pKRTYFIGs1o	2026-10-29 13:36:11	2026-10-29 13:36:11
116	5	46	https://www.facebook.com/ameyadance/video	2026-10-29 13:36:11	2026-10-29 13:36:11
117	5	47	https://www.youtube.com/watch?v=A60lUbzztd8	2026-10-29 13:36:13	2026-10-29 13:36:13
118	5	47	https://www.youtube.com/watch?v=jgtfLkG7EF	2026-10-29 13:36:13	2026-10-29 13:36:13
119	5	47	https://www.youtube.com/watch?v=cU_IElAU9Ys	2026-10-29 13:36:13	2026-10-29 13:36:13
120	5	47	https://www.youtube.com/watch?v=fRZFPU9Elqc	2026-10-29 13:36:13	2026-10-29 13:36:13
121	5	47	https://www.youtube.com/watch?v=rn2IYgxM5-M	2026-10-29 13:36:13	2026-10-29 13:36:13
122	5	47	https://www.youtube.com/watch?v=VjGRozQz-nw	2026-10-29 13:36:13	2026-10-29 13:36:13
123	5	47	https://www.youtube.com/watch?v=g11MZ-wNN3A	2026-10-29 13:36:13	2026-10-29 13:36:13
124	5	47	https://www.youtube.com/watch?v=GxRm3E64mnQ	2026-10-29 13:36:13	2026-10-29 13:36:13
125	5	47	https://www.youtube.com/watch?v=MozPGahdf_A	2026-10-29 13:36:13	2026-10-29 13:36:13
126	5	48	https://www.youtube.com/watch?v=bJQSPFHsNoo	2026-10-29 13:36:14	2026-10-29 13:36:14
127	5	48	https://www.youtube.com/watch?v=l9-vqLRwf0Q	2026-10-29 13:36:14	2026-10-29 13:36:14
128	5	48	https://www.youtube.com/watch?v=whH32g3Ck1U	2026-10-29 13:36:14	2026-10-29 13:36:14
129	5	48	https://www.youtube.com/watch?v=cjOMHg1f9L0	2026-10-29 13:36:14	2026-10-29 13:36:14
130	5	48	https://www.youtube.com/watch?v=9hSRS9d0FPc	2026-10-29 13:36:14	2026-10-29 13:36:14
131	5	49	https://www.youtube.com/watch?v=ZBiyNJf5G7U	2026-10-29 13:36:16	2026-10-29 13:36:16
132	5	49	https://www.youtube.com/watch?v=0s3rdW9xynE	2026-10-29 13:36:16	2026-10-29 13:36:16
133	5	49	https://www.youtube.com/watch?v=K5HflWSQjE0	2026-10-29 13:36:16	2026-10-29 13:36:16
134	5	49	https://www.youtube.com/watch?v=AhURuTcdrnA	2026-10-29 13:36:16	2026-10-29 13:36:16
135	5	50	https://www.youtube.com/watch?v=00OndF9fwCYSAARINI	2026-10-29 13:36:18	2026-10-29 13:36:18
136	5	50	https://www.youtube.com/watch?v=ntmqhf8cpb4MANJARI	2026-10-29 13:36:18	2026-10-29 13:36:18
137	5	50	https://www.youtube.com/watch?v=4e9J6F8XeGs&t=60s	2026-10-29 13:36:18	2026-10-29 13:36:18
138	5	50	https://www.youtube.com/watch?v=qUle9qCGFog	2026-10-29 13:36:18	2026-10-29 13:36:18
139	5	50	https://www.youtube.com/watch?v=Ciz3nLT-jy4	2026-10-29 13:36:18	2026-10-29 13:36:18
140	5	50	https://www.youtube.com/watch?v=Cd_-bfm7h8g	2026-10-29 13:36:18	2026-10-29 13:36:18
141	5	51	https://youtu.be/wteyj_-jHMU	2026-10-29 13:36:20	2026-10-29 13:36:20
142	5	51	https://youtu.be/qvClopM3p2c	2026-10-29 13:36:20	2026-10-29 13:36:20
143	5	51	https://youtu.be/XkJZFBcuNZI	2026-10-29 13:36:20	2026-10-29 13:36:20
144	5	51	https://youtu.be/VCi06LHCCNU	2026-10-29 13:36:20	2026-10-29 13:36:20
145	5	51	https://youtu.be/kR5eus6E-6s	2026-10-29 13:36:20	2026-10-29 13:36:20
146	5	51	https://youtu.be/2IVk0tKFHT8	2026-10-29 13:36:20	2026-10-29 13:36:20
147	5	51	https://youtu.be/RShJwfOSryU	2026-10-29 13:36:20	2026-10-29 13:36:20
148	5	51	https://youtu.be/NzD3WeDJo84	2026-10-29 13:36:20	2026-10-29 13:36:20
149	5	11	https://bricsartist.celervsystems.in/bulletin	2026-11-04 06:32:35	2026-11-04 06:32:35
150	5	11	https://bricsartist.celervsystems.in/bulletin-aa	2026-11-04 06:32:35	2026-11-04 06:32:35
151	5	11	https://bricsartist.celervsystems.in/bulletin-bb	2026-11-04 06:32:35	2026-11-04 06:32:35
152	5	11	https://bricsartist.celervsystems.in/bulletin-cc	2026-11-04 06:32:35	2026-11-04 06:32:35
153	5	11	https://bricsartist.celervsystems.in/bulletin-dd	2026-11-04 06:32:35	2026-11-04 06:32:35
154	6	4	https://bricsartist.celervsystems.in/gallery	2026-11-04 07:03:42	2026-11-04 07:03:42
155	6	4	https://bricsartist.celervsystems.in/gallery-aa	2026-11-04 07:03:42	2026-11-04 07:03:42
156	6	4	https://bricsartist.celervsystems.in/gallery-bb	2026-11-04 07:03:42	2026-11-04 07:03:42
157	6	4	https://bricsartist.celervsystems.in/gallery-cc	2026-11-04 07:03:42	2026-11-04 07:03:42
158	7	3	https://bricsartist.celervsystems.in/contact-us	2026-11-04 07:08:48	2026-11-04 07:08:48
159	7	3	https://bricsartist.celervsystems.in/contact-us-aa	2026-11-04 07:08:48	2026-11-04 07:08:48
160	7	3	https://bricsartist.celervsystems.in/contact-us-bb	2026-11-04 07:08:48	2026-11-04 07:08:48
161	7	3	https://bricsartist.celervsystems.in/contact-us-cc	2026-11-04 07:08:48	2026-11-04 07:08:48
162	5	52	http://localhost/brics/artist-registration	2026-11-05 12:48:18	2026-11-05 12:48:18
163	5	52	http://localhost/brics/artist-registration	2026-11-05 12:48:18	2026-11-05 12:48:18
164	5	52	http://localhost/brics/artist-registration	2026-11-05 12:48:18	2026-11-05 12:48:18
165	5	53	http://localhost/brics/artist-registration	2026-11-06 06:46:13	2026-11-06 06:46:13
166	5	54	http://localhost/brics/artist-registration	2026-11-06 08:19:48	2026-11-06 08:19:48
177	5	64	https://www.youtube.com/watch?v=MTGWvywzzEU	2026-12-08 11:56:22	2026-12-08 11:56:22
178	5	64	https://www.youtube.com/watch?v=LjIbgZh-Rs0	2026-12-08 11:56:22	2026-12-08 11:56:22
\.


--
-- Data for Name: artist_profile_revision_events; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_profile_revision_events (id, revision_id, user_id, actor_id, action, changes, remarks, ip_address, created_at, updated_at) FROM stdin;
9	5	102	\N	baseline	\N	\N	\N	2026-11-23 12:18:54	2026-11-23 12:18:54
10	6	102	102	draft_saved	[]	\N	::1	2026-11-23 12:18:54	2026-11-23 12:18:54
11	6	102	102	submitted	[]	\N	::1	2026-11-23 12:19:17	2026-11-23 12:19:17
12	6	102	7	approved	[]	Approved Your Profile	::1	2026-11-23 12:40:37	2026-11-23 12:40:37
13	7	103	\N	baseline	\N	\N	\N	2026-11-23 15:29:26	2026-11-23 15:29:26
14	8	103	103	submitted	[{"after": "Akademi", "field": "sub_category", "label": "Sub-category", "before": ""}, {"after": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation", "field": "institution_description", "label": "About the Organisation", "before": ""}, {"after": "Kartavy Bhawan", "field": "address", "label": "Office Address", "before": ""}, {"after": "Yes", "field": "hosts_programmes", "label": "Hosts Cultural Programmes", "before": ""}, {"after": "Cultural festivals, School / college events, Government programmes", "field": "programme_types", "label": "Programme Types", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "Central", "field": "district_id", "label": "District", "before": ""}, {"after": "New Delhi", "field": "city", "label": "City / Town", "before": ""}, {"after": "110045", "field": "pincode", "label": "PIN Code", "before": ""}]	\N	::1	2026-11-23 15:29:26	2026-11-23 15:29:26
15	8	103	7	approved	[{"after": "Akademi", "field": "sub_category", "label": "Sub-category", "before": ""}, {"after": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation", "field": "institution_description", "label": "About the Organisation", "before": ""}, {"after": "Kartavy Bhawan", "field": "address", "label": "Office Address", "before": ""}, {"after": "Yes", "field": "hosts_programmes", "label": "Hosts Cultural Programmes", "before": ""}, {"after": "Cultural festivals, School / college events, Government programmes", "field": "programme_types", "label": "Programme Types", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "Central", "field": "district_id", "label": "District", "before": ""}, {"after": "New Delhi", "field": "city", "label": "City / Town", "before": ""}, {"after": "110045", "field": "pincode", "label": "PIN Code", "before": ""}]	Approved	::1	2026-11-23 15:35:22	2026-11-23 15:35:22
16	9	103	103	submitted	[{"after": "https://culture.gov.in/", "field": "website", "label": "Website", "before": ""}, {"after": "English, Hindi", "field": "language_ids", "label": "Languages", "before": ""}]	\N	::1	2026-11-23 15:39:13	2026-11-23 15:39:13
17	9	103	7	approved	[{"after": "https://culture.gov.in/", "field": "website", "label": "Website", "before": ""}, {"after": "English, Hindi", "field": "language_ids", "label": "Languages", "before": ""}]	Website and Language are approved	::1	2026-11-23 15:41:20	2026-11-23 15:41:20
18	10	102	102	submitted	[{"after": "Classical Dance", "field": "art_form_id", "label": "Primary Art Category", "before": "Literature & Poetry"}, {"after": "Bharatanatyam", "field": "subgenre_id", "label": "Specific Art Form", "before": "Ghazal"}]	\N	::1	2026-11-23 15:50:41	2026-11-23 15:50:41
19	10	102	7	approved	[{"after": "Classical Dance", "field": "art_form_id", "label": "Primary Art Category", "before": "Literature & Poetry"}, {"after": "Bharatanatyam", "field": "subgenre_id", "label": "Specific Art Form", "before": "Ghazal"}]	Approved	::1	2026-11-23 15:52:49	2026-11-23 15:52:49
20	11	103	103	submitted	[{"after": "Amit Kumar Singh", "field": "full_name", "label": "Contact Person", "before": "First Name Last Name"}, {"after": "Cultural Dance Coordinator", "field": "designation", "label": "Designation", "before": "Culture"}]	\N	::1	2026-11-24 20:27:55	2026-11-24 20:27:55
21	11	103	7	approved	[{"after": "Amit Kumar Singh", "field": "full_name", "label": "Contact Person", "before": "First Name Last Name"}, {"after": "Cultural Dance Coordinator", "field": "designation", "label": "Designation", "before": "Culture"}]	Name and designation approved	::1	2026-11-24 20:30:18	2026-11-24 20:30:18
22	12	103	103	submitted	[{"after": "Cultural Dance Academy", "field": "institution_name", "label": "Organisation Name", "before": "Culture"}, {"after": "2021", "field": "establishment_year", "label": "Year of Establishment", "before": ""}, {"after": "https://www.youtube.com/", "field": "website", "label": "Website", "before": "https://culture.gov.in/"}, {"after": "h8YJGark4WsQIol3NXEur4VOgtyBbctGSRe4V8e0.jpg", "field": "institution_logo", "label": "Organisation Logo", "before": ""}]	\N	::1	2026-11-25 10:02:59	2026-11-25 10:02:59
23	12	103	7	approved	[{"after": "Cultural Dance Academy", "field": "institution_name", "label": "Organisation Name", "before": "Culture"}, {"after": "2021", "field": "establishment_year", "label": "Year of Establishment", "before": ""}, {"after": "https://www.youtube.com/", "field": "website", "label": "Website", "before": "https://culture.gov.in/"}, {"after": "h8YJGark4WsQIol3NXEur4VOgtyBbctGSRe4V8e0.jpg", "field": "institution_logo", "label": "Organisation Logo", "before": ""}]	Approved	::1	2026-11-25 10:06:33	2026-11-25 10:06:33
24	13	115	\N	baseline	\N	\N	\N	2026-11-26 17:28:19	2026-11-26 17:28:19
25	14	115	115	submitted	[{"after": "Folk Music & Dance", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Bhangra", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "Multiple language performer", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "New Delhi", "field": "district_id", "label": "District", "before": ""}, {"after": "New Delhi", "field": "city", "label": "City / Town", "before": ""}, {"after": "110001", "field": "pincode", "label": "PIN Code", "before": ""}, {"after": "Assamese, Bengali, English, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu, Urdu", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "rLGYBfdOBc7HMzdxAId6vZnM42VpBkT3wgvpybBk.png", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	\N	::1	2026-11-26 17:28:19	2026-11-26 17:28:19
55	28	145	1	approved	[{"after": "Classical & Traditional Dance", "field": "art_form_id", "label": "Art Form", "before": "Chanchari"}, {"after": "Bharatanatyam, Bharni, Gabharu Bihu, Sulaha Bharni", "field": "subgenre_ids", "label": "Sub Art Form", "before": "Chang Dance"}, {"after": "English, Gujarati (ગુજરાતી), Hindi (हिन्दी)", "field": "spoken_language_ids", "label": "Spoken Languages", "before": ""}]	\N	192.168.56.1	2026-12-24 16:10:19	2026-12-24 16:10:19
26	14	115	7	approved	[{"after": "Folk Music & Dance", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Bhangra", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "Multiple language performer", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "New Delhi", "field": "district_id", "label": "District", "before": ""}, {"after": "New Delhi", "field": "city", "label": "City / Town", "before": ""}, {"after": "110001", "field": "pincode", "label": "PIN Code", "before": ""}, {"after": "Assamese, Bengali, English, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu, Urdu", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "rLGYBfdOBc7HMzdxAId6vZnM42VpBkT3wgvpybBk.png", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	First Update profile, Approved	::1	2026-11-26 17:31:42	2026-11-26 17:31:42
27	15	122	\N	baseline	\N	\N	\N	2026-11-27 10:56:00	2026-11-27 10:56:00
28	16	122	122	submitted	[{"after": "Classical Music", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Hindustani Classical", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "A short public introduction for organisers browsing artist profile", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "New Delhi", "field": "district_id", "label": "District", "before": ""}, {"after": "110001", "field": "pincode", "label": "PIN Code", "before": ""}, {"after": "Assamese, English, Hindi, Kannada, Malayalam", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "7ft6MYDP4xTeT7ncfeIzo9gREg9hDaCTW9KGUDuB.png", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	\N	::1	2026-11-27 10:56:00	2026-11-27 10:56:00
29	16	122	7	approved	[{"after": "Classical Music", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Hindustani Classical", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "A short public introduction for organisers browsing artist profile", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Delhi", "field": "state_id", "label": "State / UT", "before": ""}, {"after": "New Delhi", "field": "district_id", "label": "District", "before": ""}, {"after": "110001", "field": "pincode", "label": "PIN Code", "before": ""}, {"after": "Assamese, English, Hindi, Kannada, Malayalam", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "7ft6MYDP4xTeT7ncfeIzo9gREg9hDaCTW9KGUDuB.png", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	First Approved	::1	2026-11-27 10:57:57	2026-11-27 10:57:57
30	17	141	\N	baseline	\N	\N	\N	2026-12-01 18:30:49	2026-12-01 18:30:49
31	18	141	141	submitted	[{"after": "usqaAbCz38zgbDwpQqfVeBkbCScxY8TC89R048fL.jpg", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	\N	::1	2026-12-01 18:30:49	2026-12-01 18:30:49
32	18	141	128	approved	[{"after": "usqaAbCz38zgbDwpQqfVeBkbCScxY8TC89R048fL.jpg", "field": "profile_photo", "label": "Profile Photograph", "before": ""}]	Approved	::1	2026-12-01 18:33:05	2026-12-01 18:33:05
33	19	141	141	submitted	[]	\N	::1	2026-12-02 16:31:54	2026-12-02 16:31:54
34	19	141	128	approved	[]	Approved Profile Pic	::1	2026-12-02 17:43:34	2026-12-02 17:43:34
35	\N	145	145	profile_submitted	[{"after": "Ajay", "field": "stage_name", "label": "Stage Name", "before": ""}, {"after": "Classical & Traditional Dance Form", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Kathak", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "5", "field": "years_of_practice", "label": "Years of Practice", "before": ""}, {"after": "A short public introduction for organisers browsing artist profiles.", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Voter ID", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "8x6yw401yFlsZWSxmLwIOCMMKNL7E07IawaMb4ka.jpg", "field": "profile_photo", "label": "Profile Photograph", "before": ""}, {"after": "MSHnxEU59uwmwjdXYrYjXqZsbBubyZpO6K2HRy1V.pdf", "field": "identity_document", "label": "Identity Proof Document", "before": ""}]	\N	192.168.56.1	2026-12-04 15:30:03	2026-12-04 15:30:03
36	\N	145	145	profile_updated	[{"after": "https://developers.facebook.com/docs/graph-api", "field": "portfolio_links", "label": "Performance Link", "before": ""}]	\N	192.168.56.1	2026-12-04 15:30:50	2026-12-04 15:30:50
37	\N	145	145	profile_updated	[{"after": "https://www.youtube.com/watch?v=7dO_MS9tZ5E\\nhttps://www.youtube.com/watch?v=b8If5tXWelg\\nhttps://www.youtube.com/watch?v=sCIiVN0zIGE", "field": "portfolio_links", "label": "Performance Link", "before": "https://developers.facebook.com/docs/graph-api"}, {"after": "Facebook: https://developers.facebook.com/docs/graph-api", "field": "social_links", "label": "Social Media Link", "before": ""}]	\N	192.168.56.1	2026-12-04 16:09:19	2026-12-04 16:09:19
38	\N	146	146	profile_submitted	[{"after": "Sunil", "field": "stage_name", "label": "Stage Name", "before": ""}, {"after": "Male", "field": "gender", "label": "Gender", "before": ""}, {"after": "Classical & Traditional Dance Form", "field": "art_form_id", "label": "Primary Art Category", "before": ""}, {"after": "Manipuri", "field": "subgenre_id", "label": "Specific Art Form", "before": ""}, {"after": "5", "field": "years_of_practice", "label": "Years of Practice", "before": ""}, {"after": "A short public introduction for organisers browsing artist profiles.", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Voter ID", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "FVLivQDaOsARLRhva3zDJcpOR4pqQEFQLqKazwJh.jpg", "field": "profile_photo", "label": "Profile Photograph", "before": ""}, {"after": "j3Z2z21UAbX6td1AhlfBpvgnU2ffTTGdCJpEPew4.pdf", "field": "identity_document", "label": "Identity Proof Document", "before": ""}]	\N	::1	2026-12-08 11:28:45	2026-12-08 11:28:45
39	\N	146	146	profile_updated	[]	\N	::1	2026-12-08 11:29:17	2026-12-08 11:29:17
40	\N	146	146	profile_updated	[{"after": "https://www.youtube.com/watch?v=MTGWvywzzEU\\nhttps://www.youtube.com/watch?v=LjIbgZh-Rs0", "field": "portfolio_links", "label": "Performance Link", "before": ""}]	\N	::1	2026-12-08 11:56:22	2026-12-08 11:56:22
41	\N	147	147	profile_submitted	[{"after": "Krishna", "field": "stage_name", "label": "Stage Name", "before": ""}, {"after": "Male", "field": "gender", "label": "Gender", "before": ""}, {"after": "Classical & Traditional Dance", "field": "art_form_id", "label": "Art Form", "before": ""}, {"after": "Bharatanatyam", "field": "subgenre_id", "label": "Sub Art Form", "before": ""}, {"after": "10", "field": "years_of_practice", "label": "Years of Practice", "before": ""}, {"after": "Assamese, Bengali, English, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu, Urdu", "field": "spoken_language_ids", "label": "Spoken Languages", "before": ""}, {"after": "A short public introduction for organisers browsing artist profiles.", "field": "biography", "label": "Artist Introduction", "before": ""}, {"after": "Voter ID", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "7atKnFJJm1CcidClE7G0YWNfcaAoOD8ETO5TgnJV.jpg", "field": "profile_photo", "label": "Profile Photograph", "before": ""}, {"after": "7iteZSfcCmi2Au3jTff5yobb5I7ugiYS0YwEevnU.pdf", "field": "identity_document", "label": "Identity Proof Document", "before": ""}]	\N	10.18.97.186	2026-12-14 15:36:06	2026-12-14 15:36:06
42	\N	148	148	profile_submitted	[{"after": "Dance Troupe", "field": "group_type_id", "label": "Group Type", "before": ""}, {"after": "100", "field": "total_members", "label": "Total Members", "before": ""}, {"after": "Classical & Traditional Dance", "field": "primary_art_form_id", "label": "Primary Art Form", "before": ""}, {"after": "Classical Music, Folk Art, Literature & Recitation, Modern / Contemporary Dance, Semi-Classical, Light & Modern Music, Theatre, Traditional Martial & Physical Arts, Visual Arts, Crafts & Handloom", "field": "other_art_form_ids", "label": "Other Art Forms", "before": ""}, {"after": "The group's style, cultural practice and performance focus.", "field": "group_description", "label": "Group Description", "before": ""}, {"after": "Group Leader", "field": "designation", "label": "Designation / Role", "before": ""}, {"after": "Mubarkpur, Azamgarh", "field": "address", "label": "Address", "before": ""}, {"after": "Assamese, Bengali, English, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu, Urdu", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Driving Licence", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "qBIdlzB74AZPwfzllLFsTy5K5ug1Ly8XjSUdzzgV.jpg", "field": "profile_photo", "label": "Group Photograph", "before": ""}, {"after": "51pbjq0vEvhmqVJmWy3T9oGPuBiheEplnQTNWicN.pdf", "field": "identity_document", "label": "Identity Proof (Representative)", "before": ""}]	\N	10.18.97.186	2026-12-14 15:51:55	2026-12-14 15:51:55
43	\N	150	150	profile_submitted	[{"after": "Cultural Troupe", "field": "group_type_id", "label": "Group Type", "before": ""}, {"after": "100", "field": "total_members", "label": "Total Members", "before": ""}, {"after": "Folk Art", "field": "primary_art_form_id", "label": "Primary Art Form", "before": ""}, {"after": "Classical & Traditional Dance, Classical Music, Literature & Recitation, Modern / Contemporary Dance, Semi-Classical, Light & Modern Music, Theatre, Traditional Martial & Physical Arts, Visual Arts, Crafts & Handloom", "field": "other_art_form_ids", "label": "Other Art Forms", "before": ""}, {"after": "The group's style, cultural practice and performance focus.", "field": "group_description", "label": "Group Description", "before": ""}, {"after": "Manager", "field": "designation", "label": "Designation / Role", "before": ""}, {"after": "Gunjarpar, Mubarakpur, Azamgarh", "field": "address", "label": "Address", "before": ""}, {"after": "Assamese, Bengali, English, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu, Urdu", "field": "language_ids", "label": "Languages", "before": ""}, {"after": "Voter ID", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "Yes", "field": "public_profile", "label": "Public Profile Consent", "before": "No"}, {"after": "7G6sP4F8tqSsihqK2NZod6muLuxMeU3M1BcVR3aj.jpg", "field": "profile_photo", "label": "Group Photograph", "before": ""}, {"after": "8r3yqhibKYWPZl6Y49Dh7E9RMyPmrMEgETlET5Fv.pdf", "field": "identity_document", "label": "Identity Proof (Representative)", "before": ""}]	\N	192.168.56.1	2026-12-14 17:04:22	2026-12-14 17:04:22
44	22	145	\N	baseline	\N	\N	\N	2026-12-16 16:07:56	2026-12-16 16:07:56
45	23	145	145	submitted	[{"after": "", "field": "portfolio_links", "label": "Performance Link", "before": "https://www.youtube.com/watch?v=7dO_MS9tZ5E\\nhttps://www.youtube.com/watch?v=b8If5tXWelg\\nhttps://www.youtube.com/watch?v=sCIiVN0zIGE"}]	\N	::1	2026-12-16 16:07:56	2026-12-16 16:07:56
46	23	145	128	approved	[{"after": "", "field": "portfolio_links", "label": "Performance Link", "before": "https://www.youtube.com/watch?v=7dO_MS9tZ5E\\nhttps://www.youtube.com/watch?v=b8If5tXWelg\\nhttps://www.youtube.com/watch?v=sCIiVN0zIGE"}]	\N	192.168.56.1	2026-12-16 16:32:00	2026-12-16 16:32:00
47	24	150	\N	baseline	\N	\N	\N	2026-12-17 10:59:44	2026-12-17 10:59:44
48	25	150	150	submitted	[{"after": "Classical & Traditional Dance, Classical Music, Theatre", "field": "other_art_form_ids", "label": "Other Art Forms", "before": "Classical & Traditional Dance, Classical Music, Literature & Recitation, Modern / Contemporary Dance, Semi-Classical, Light & Modern Music, Theatre, Traditional Martial & Physical Arts, Visual Arts, Crafts & Handloom"}]	\N	::1	2026-12-17 10:59:44	2026-12-17 10:59:44
49	25	150	128	approved	[{"after": "Classical & Traditional Dance, Classical Music, Theatre", "field": "other_art_form_ids", "label": "Other Art Forms", "before": "Classical & Traditional Dance, Classical Music, Literature & Recitation, Modern / Contemporary Dance, Semi-Classical, Light & Modern Music, Theatre, Traditional Martial & Physical Arts, Visual Arts, Crafts & Handloom"}]	\N	10.18.97.186	2026-12-18 12:58:23	2026-12-18 12:58:23
50	26	150	150	draft_saved	[]	\N	::1	2026-12-18 13:20:31	2026-12-18 13:20:31
51	26	150	150	submitted	[]	\N	::1	2026-12-18 13:20:37	2026-12-18 13:20:37
52	27	103	103	submitted	[{"after": "Driving Licence", "field": "id_proof_type", "label": "Identity Proof", "before": ""}, {"after": "z8VF7UVTeiRbMME3jvPmm7zQPKa7qIwcYwgFdH37.pdf", "field": "identity_document", "label": "Identity Proof (Contact Person)", "before": ""}]	\N	10.18.97.186	2026-12-23 12:26:45	2026-12-23 12:26:45
53	26	150	128	approved	[]	\N	10.18.97.186	2026-12-23 18:02:53	2026-12-23 18:02:53
54	28	145	145	submitted	[{"after": "Classical & Traditional Dance", "field": "art_form_id", "label": "Art Form", "before": "Chanchari"}, {"after": "Bharatanatyam, Bharni, Gabharu Bihu, Sulaha Bharni", "field": "subgenre_ids", "label": "Sub Art Form", "before": "Chang Dance"}, {"after": "English, Gujarati (ગુજરાતી), Hindi (हिन्दी)", "field": "spoken_language_ids", "label": "Spoken Languages", "before": ""}]	\N	::1	2026-12-24 16:02:34	2026-12-24 16:02:34
\.


--
-- Data for Name: artist_profile_revisions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_profile_revisions (id, user_id, registration_type, revision_number, status, snapshot, submitted_by, submitted_at, decided_by, decided_at, remarks, ip_address, created_at, updated_at) FROM stdin;
5	102	5	1	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "delhi", "gender": "1", "mobile": "7835945603", "pincode": "110045", "state_id": "7", "biography": "Multi language singer", "full_name": "Abc Xyz", "stage_name": "", "art_form_id": "76", "declaration": true, "district_id": "95", "subgenre_id": "77", "language_ids": [1, 2, 3, 4, 5, 7, 9, 10, 13], "art_tradition": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "years_of_practice": "6", "institutional_affiliation": ""}}	\N	\N	\N	2026-11-23 12:18:54	Approved profile (starting point for updates).	\N	2026-11-23 12:18:54	2026-11-23 12:18:54
6	102	5	2	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "delhi", "gender": "1", "mobile": "7835945603", "pincode": "110045", "privacy": false, "state_id": "7", "biography": "Multi language singer", "full_name": "Abc Xyz", "stage_name": "", "art_form_id": "76", "declaration": true, "district_id": "95", "subgenre_id": "77", "language_ids": [1, 2, 3, 4, 5, 7, 9, 10, 13], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": false, "portfolio_links": [], "years_of_practice": "6", "institutional_affiliation": ""}}	102	2026-11-23 12:19:17	7	2026-11-23 12:40:37	Approved Your Profile	::1	2026-11-23 12:18:54	2026-11-23 12:40:37
7	103	7	1	approved	{"type": "organisation", "files": {"brochure": null, "institution_logo": null, "supporting_documents": []}, "awards": [], "values": {"city": "", "mobile": "9315172298", "address": "", "pincode": "", "privacy": true, "website": "", "category": "Cultural Institution", "state_id": "", "full_name": "First Name Last Name", "declaration": false, "designation": "Culture", "district_id": "", "venue_types": [], "art_form_ids": [], "language_ids": [], "major_events": "", "sub_category": "", "audience_size": "", "authorisation": false, "collaborations": "", "public_profile": false, "portfolio_links": [], "programme_types": [], "venue_locations": "", "hosts_programmes": "", "institution_name": "Culture", "venue_facilities": [], "establishment_year": "", "venue_availability": "", "registration_number": "", "institution_description": ""}}	\N	\N	\N	2026-11-23 15:29:26	Approved profile (starting point for updates).	\N	2026-11-23 15:29:26	2026-11-23 15:29:26
13	115	5	1	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "", "gender": "", "mobile": "7835945613", "pincode": "", "state_id": "", "biography": "", "full_name": "Hari Kumar", "stage_name": "", "art_form_id": "", "declaration": false, "district_id": "", "subgenre_id": "", "language_ids": [], "art_tradition": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "years_of_practice": "", "institutional_affiliation": ""}}	\N	\N	\N	2026-11-26 17:28:19	Approved profile (starting point for updates).	\N	2026-11-26 17:28:19	2026-11-26 17:28:19
8	103	7	2	approved	{"type": "organisation", "files": {"brochure": null, "institution_logo": null, "supporting_documents": []}, "awards": [], "values": {"city": "New Delhi", "mobile": "9315172298", "address": "Kartavy Bhawan", "pincode": "110045", "privacy": true, "website": "", "category": "Cultural Institution", "state_id": "7", "full_name": "First Name Last Name", "declaration": true, "designation": "Culture", "district_id": "91", "venue_types": [], "art_form_ids": [], "language_ids": [], "major_events": "", "sub_category": "Akademi", "audience_size": "", "authorisation": true, "collaborations": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "programme_types": ["Cultural festivals", "School / college events", "Government programmes"], "venue_locations": "", "hosts_programmes": "yes", "institution_name": "Culture", "venue_facilities": [], "establishment_year": "", "venue_availability": "", "registration_number": "", "institution_description": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation"}}	103	2026-11-23 15:29:26	7	2026-11-23 15:35:22	Approved	::1	2026-11-23 15:29:26	2026-11-23 15:35:22
9	103	7	3	approved	{"type": "organisation", "files": {"brochure": null, "institution_logo": null, "supporting_documents": []}, "awards": [], "values": {"city": "New Delhi", "mobile": "9315172298", "address": "Kartavy Bhawan", "pincode": "110045", "privacy": true, "website": "https://culture.gov.in/", "category": "Cultural Institution", "state_id": "7", "full_name": "First Name Last Name", "declaration": true, "designation": "Culture", "district_id": "91", "venue_types": [], "art_form_ids": [], "language_ids": [1, 2], "major_events": "", "sub_category": "Akademi", "audience_size": "", "authorisation": true, "collaborations": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "programme_types": ["Cultural festivals", "School / college events", "Government programmes"], "venue_locations": "", "hosts_programmes": "yes", "institution_name": "Culture", "venue_facilities": [], "establishment_year": "", "venue_availability": "", "registration_number": "", "institution_description": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation"}}	103	2026-11-23 15:39:13	7	2026-11-23 15:41:20	Website and Language are approved	::1	2026-11-23 15:39:13	2026-11-23 15:41:20
10	102	5	3	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "delhi", "gender": "1", "mobile": "7835945603", "pincode": "110045", "privacy": false, "state_id": "7", "biography": "Multi language singer", "full_name": "Abc Xyz", "stage_name": "", "art_form_id": "59", "declaration": true, "district_id": "95", "subgenre_id": "62", "language_ids": [1, 2, 3, 4, 5, 7, 9, 10, 13], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": false, "portfolio_links": [], "years_of_practice": "6", "institutional_affiliation": ""}}	102	2026-11-23 15:50:41	7	2026-11-23 15:52:49	Approved	::1	2026-11-23 15:50:41	2026-11-23 15:52:49
19	141	5	3	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/usqaAbCz38zgbDwpQqfVeBkbCScxY8TC89R048fL.jpg"}, "awards": [], "values": {"dob": "", "city": "Demo", "gender": "", "mobile": "7887878787", "pincode": "575757", "privacy": false, "state_id": "10", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Harish Kumar Sharma", "stage_name": "Harish Sharma", "art_form_id": "71", "declaration": true, "district_id": "210", "subgenre_id": "73", "language_ids": [], "social_links": [], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "10", "institutional_affiliation": ""}}	141	2026-12-02 16:31:54	128	2026-12-02 17:43:34	Approved Profile Pic	::1	2026-12-02 16:31:54	2026-12-02 17:43:34
11	103	7	4	approved	{"type": "organisation", "files": {"brochure": null, "institution_logo": null, "supporting_documents": []}, "awards": [], "values": {"city": "New Delhi", "mobile": "9315172298", "address": "Kartavy Bhawan", "pincode": "110045", "privacy": true, "website": "https://culture.gov.in/", "category": "Cultural Institution", "state_id": "7", "full_name": "Amit Kumar Singh", "declaration": true, "designation": "Cultural Dance Coordinator", "district_id": "91", "venue_types": [], "art_form_ids": [], "language_ids": [1, 2], "major_events": "", "sub_category": "Akademi", "audience_size": "", "authorisation": true, "collaborations": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "programme_types": ["Cultural festivals", "School / college events", "Government programmes"], "venue_locations": "", "hosts_programmes": "yes", "institution_name": "Culture", "venue_facilities": [], "establishment_year": "", "venue_availability": "", "registration_number": "", "institution_description": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation"}}	103	2026-11-24 20:27:55	7	2026-11-24 20:30:18	Name and designation approved	::1	2026-11-24 20:27:55	2026-11-24 20:30:18
12	103	7	5	approved	{"type": "organisation", "files": {"brochure": null, "institution_logo": "artists/h8YJGark4WsQIol3NXEur4VOgtyBbctGSRe4V8e0.jpg", "supporting_documents": []}, "awards": [], "values": {"city": "New Delhi", "mobile": "9315172298", "address": "Kartavy Bhawan", "pincode": "110045", "privacy": true, "website": "https://www.youtube.com/", "category": "Cultural Institution", "state_id": "7", "full_name": "Amit Kumar Singh", "declaration": true, "designation": "Cultural Dance Coordinator", "district_id": "91", "venue_types": [], "art_form_ids": [], "language_ids": [1, 2], "major_events": "", "sub_category": "Akademi", "audience_size": "", "authorisation": true, "collaborations": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "programme_types": ["Cultural festivals", "School / college events", "Government programmes"], "venue_locations": "", "hosts_programmes": "yes", "institution_name": "Cultural Dance Academy", "venue_facilities": [], "establishment_year": "2021", "venue_availability": "", "registration_number": "", "institution_description": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation"}}	103	2026-11-25 10:02:59	7	2026-11-25 10:06:33	Approved	::1	2026-11-25 10:02:59	2026-11-25 10:06:33
14	115	5	2	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/rLGYBfdOBc7HMzdxAId6vZnM42VpBkT3wgvpybBk.png"}, "awards": [], "values": {"dob": "", "city": "New Delhi", "gender": "", "mobile": "7835945613", "pincode": "110001", "privacy": false, "state_id": "7", "biography": "Multiple language performer", "full_name": "Hari Kumar", "stage_name": "", "art_form_id": "86", "declaration": true, "district_id": "93", "subgenre_id": "88", "language_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "", "institutional_affiliation": ""}}	115	2026-11-26 17:28:19	7	2026-11-26 17:31:42	First Update profile, Approved	::1	2026-11-26 17:28:19	2026-11-26 17:31:42
15	122	5	1	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "", "gender": "", "mobile": "7878787878", "pincode": "", "state_id": "", "biography": "", "full_name": "Ramesh Kemar", "stage_name": "", "art_form_id": "", "declaration": false, "district_id": "", "subgenre_id": "", "language_ids": [], "art_tradition": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "years_of_practice": "", "institutional_affiliation": ""}}	\N	\N	\N	2026-11-27 10:56:00	Approved profile (starting point for updates).	\N	2026-11-27 10:56:00	2026-11-27 10:56:00
16	122	5	2	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/7ft6MYDP4xTeT7ncfeIzo9gREg9hDaCTW9KGUDuB.png"}, "awards": [], "values": {"dob": "", "city": "", "gender": "", "mobile": "7878787878", "pincode": "110001", "privacy": false, "state_id": "7", "biography": "A short public introduction for organisers browsing artist profile", "full_name": "Ramesh Kemar", "stage_name": "", "art_form_id": "71", "declaration": true, "district_id": "93", "subgenre_id": "72", "language_ids": [1, 2, 10, 11, 13], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "", "institutional_affiliation": ""}}	122	2026-11-27 10:56:00	7	2026-11-27 10:57:57	First Approved	::1	2026-11-27 10:56:00	2026-11-27 10:57:57
17	141	5	1	approved	{"type": "individual", "files": {"profile_photo": null}, "awards": [], "values": {"dob": "", "city": "Demo", "gender": "", "mobile": "7887878787", "pincode": "575757", "state_id": "10", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Harish Kumar Sharma", "stage_name": "Harish Sharma", "art_form_id": "71", "declaration": true, "district_id": "210", "subgenre_id": "73", "language_ids": [], "social_links": [], "art_tradition": "", "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "10", "institutional_affiliation": ""}}	\N	\N	\N	2026-12-01 18:30:49	Approved profile (starting point for updates).	\N	2026-12-01 18:30:49	2026-12-01 18:30:49
18	141	5	2	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/usqaAbCz38zgbDwpQqfVeBkbCScxY8TC89R048fL.jpg"}, "awards": [], "values": {"dob": "", "city": "Demo", "gender": "", "mobile": "7887878787", "pincode": "575757", "privacy": false, "state_id": "10", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Harish Kumar Sharma", "stage_name": "Harish Sharma", "art_form_id": "71", "declaration": true, "district_id": "210", "subgenre_id": "73", "language_ids": [], "social_links": [], "art_tradition": "", "authorisation": false, "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "10", "institutional_affiliation": ""}}	141	2026-12-01 18:30:49	128	2026-12-01 18:33:05	Approved	::1	2026-12-01 18:30:49	2026-12-01 18:33:05
22	145	5	1	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/8x6yw401yFlsZWSxmLwIOCMMKNL7E07IawaMb4ka.jpg", "identity_document": "kyc/artist-registrations/MSHnxEU59uwmwjdXYrYjXqZsbBubyZpO6K2HRy1V.pdf"}, "awards": [], "values": {"dob": "", "city": "Gunjarpar", "gender": "", "mobile": "8989898989", "zcc_id": "", "gharana": "", "pincode": "276404", "state_id": "9", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Ajay Singh", "stage_name": "Ajay", "art_form_id": "59", "declaration": true, "district_id": "140", "subgenre_id": "60", "language_ids": [], "social_links": [{"value": "https://developers.facebook.com/docs/graph-api", "platform": "facebook"}], "teacher_guru": "", "art_tradition": "", "id_proof_type": "Voter ID", "other_subgenre": "", "public_profile": true, "portfolio_links": ["https://www.youtube.com/watch?v=7dO_MS9tZ5E", "https://www.youtube.com/watch?v=b8If5tXWelg", "https://www.youtube.com/watch?v=sCIiVN0zIGE"], "years_of_practice": "5", "spoken_language_ids": [], "institutional_affiliation": ""}}	\N	\N	\N	2026-12-16 16:07:56	Verified profile (starting point for updates).	\N	2026-12-16 16:07:56	2026-12-16 16:07:56
24	150	6	1	approved	{"type": "group", "files": {"profile_photo": "artists/7G6sP4F8tqSsihqK2NZod6muLuxMeU3M1BcVR3aj.jpg", "identity_document": "kyc/artists/8r3yqhibKYWPZl6Y49Dh7E9RMyPmrMEgETlET5Fv.pdf", "supporting_documents": []}, "awards": [], "values": {"city": "Gunjarpar", "mobile": "8989898989", "zcc_id": "", "address": "Gunjarpar, Mubarakpur, Azamgarh", "pincode": "276404", "privacy": true, "state_id": "9", "full_name": "Ajay Singh", "group_name": "Ajay Artist Group 1", "declaration": true, "designation": "Manager", "district_id": "140", "language_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], "social_links": [], "group_type_id": "6", "id_proof_type": "Voter ID", "total_members": "100", "public_profile": true, "portfolio_links": [], "other_group_type": "", "group_description": "The group's style, cultural practice and performance focus.", "establishment_year": "", "other_art_form_ids": [59, 70, 71, 76, 85, 575, 620, 632], "primary_art_form_id": "86", "registration_number": ""}}	\N	\N	\N	2026-12-17 10:59:44	Verified profile (starting point for updates).	\N	2026-12-17 10:59:44	2026-12-17 10:59:44
23	145	5	2	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/8x6yw401yFlsZWSxmLwIOCMMKNL7E07IawaMb4ka.jpg", "identity_document": "kyc/artist-registrations/MSHnxEU59uwmwjdXYrYjXqZsbBubyZpO6K2HRy1V.pdf"}, "awards": [], "values": {"dob": "", "city": "Gunjarpar", "gender": "", "mobile": "8989898989", "zcc_id": "", "gharana": "", "pincode": "276404", "privacy": false, "state_id": "9", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Ajay Singh", "stage_name": "Ajay", "art_form_id": "59", "declaration": true, "district_id": "140", "subgenre_id": "60", "language_ids": [], "social_links": [{"value": "https://developers.facebook.com/docs/graph-api", "platform": "facebook"}], "teacher_guru": "", "art_tradition": "", "authorisation": false, "id_proof_type": "Voter ID", "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "5", "spoken_language_ids": [], "institutional_affiliation": ""}}	145	2026-12-16 16:07:56	128	2026-12-16 16:32:00	\N	::1	2026-12-16 16:07:56	2026-12-16 16:32:00
25	150	6	2	approved	{"type": "group", "files": {"profile_photo": "artists/7G6sP4F8tqSsihqK2NZod6muLuxMeU3M1BcVR3aj.jpg", "identity_document": "kyc/artists/8r3yqhibKYWPZl6Y49Dh7E9RMyPmrMEgETlET5Fv.pdf", "supporting_documents": []}, "awards": [], "values": {"city": "Gunjarpar", "mobile": "8989898989", "zcc_id": "", "address": "Gunjarpar, Mubarakpur, Azamgarh", "pincode": "276404", "privacy": true, "state_id": "9", "full_name": "Ajay Singh", "group_name": "Ajay Artist Group 1", "declaration": true, "designation": "Manager", "district_id": "140", "language_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], "social_links": [], "authorisation": false, "group_type_id": "6", "id_proof_type": "Voter ID", "total_members": "100", "other_subgenre": "", "public_profile": true, "portfolio_links": [], "other_group_type": "", "group_description": "The group's style, cultural practice and performance focus.", "establishment_year": "", "other_art_form_ids": [59, 71, 85], "primary_art_form_id": "86", "registration_number": ""}}	150	2026-12-17 10:59:44	128	2026-12-18 12:58:23	\N	::1	2026-12-17 10:59:44	2026-12-18 12:58:23
27	103	7	6	submitted	{"type": "organisation", "files": {"brochure": null, "institution_logo": "artists/h8YJGark4WsQIol3NXEur4VOgtyBbctGSRe4V8e0.jpg", "identity_document": "kyc/identity/z8VF7UVTeiRbMME3jvPmm7zQPKa7qIwcYwgFdH37.pdf", "supporting_documents": []}, "awards": [], "values": {"city": "New Delhi", "mobile": "9315172298", "zcc_id": "", "address": "Kartavy Bhawan", "pincode": "110045", "privacy": true, "website": "https://www.youtube.com/", "category": "Cultural Institution", "state_id": "7", "full_name": "Amit Kumar Singh", "declaration": true, "designation": "Cultural Dance Coordinator", "district_id": "91", "venue_types": [], "art_form_ids": [], "language_ids": [1, 2], "major_events": "", "social_links": [], "sub_category": "Akademi", "audience_size": "", "authorisation": true, "id_proof_type": "Driving Licence", "collaborations": "", "other_subgenre": "", "public_profile": false, "portfolio_links": [], "programme_types": ["Cultural festivals", "School / college events", "Government programmes"], "venue_locations": "", "hosts_programmes": "yes", "institution_name": "Cultural Dance Academy", "venue_facilities": [], "establishment_year": "2021", "venue_availability": "", "registration_number": "", "institution_description": "Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation Testing About the Organisation"}}	103	2026-12-23 12:26:45	\N	\N	\N	10.18.97.186	2026-12-23 12:26:45	2026-12-23 12:26:45
26	150	6	3	approved	{"type": "group", "files": {"profile_photo": "artists/7G6sP4F8tqSsihqK2NZod6muLuxMeU3M1BcVR3aj.jpg", "identity_document": "kyc/artists/8r3yqhibKYWPZl6Y49Dh7E9RMyPmrMEgETlET5Fv.pdf", "supporting_documents": []}, "awards": [], "values": {"city": "Gunjarpar", "mobile": "8989898989", "zcc_id": "", "address": "Gunjarpar, Mubarakpur, Azamgarh", "pincode": "276404", "privacy": true, "state_id": "9", "full_name": "Ajay Singh", "group_name": "Ajay Artist Group 1", "declaration": true, "designation": "Manager", "district_id": "140", "language_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], "social_links": [], "authorisation": false, "group_type_id": "6", "id_proof_type": "Voter ID", "total_members": "100", "other_subgenre": "", "public_profile": true, "portfolio_links": [], "other_group_type": "", "group_description": "The group's style, cultural practice and performance focus.", "establishment_year": "", "other_art_form_ids": [59, 71, 85], "primary_art_form_id": "86", "registration_number": ""}}	150	2026-12-18 13:20:37	128	2026-12-23 18:02:53	\N	::1	2026-12-18 13:20:31	2026-12-23 18:02:53
28	145	5	3	approved	{"type": "individual", "files": {"profile_photo": "artist-registrations/8x6yw401yFlsZWSxmLwIOCMMKNL7E07IawaMb4ka.jpg", "identity_document": "kyc/artist-registrations/MSHnxEU59uwmwjdXYrYjXqZsbBubyZpO6K2HRy1V.pdf"}, "awards": [], "values": {"dob": "", "city": "Gunjarpar", "gender": "", "mobile": "8989898989", "zcc_id": "", "gharana": "", "pincode": "276404", "privacy": true, "state_id": "9", "biography": "A short public introduction for organisers browsing artist profiles.", "full_name": "Ajay Singh", "stage_name": "Ajay", "art_form_id": "1", "declaration": true, "district_id": "140", "social_links": [{"value": "https://developers.facebook.com/docs/graph-api", "platform": "facebook"}], "subgenre_ids": ["11", "48", "110", "268"], "teacher_guru": "", "art_tradition": "", "authorisation": false, "id_proof_type": "Voter ID", "other_subgenre": "", "public_profile": true, "portfolio_links": [], "years_of_practice": "5", "spoken_language_ids": [1, 2, 7], "institutional_affiliation": ""}}	145	2026-12-24 16:02:34	1	2026-12-24 16:10:19	\N	::1	2026-12-24 16:02:34	2026-12-24 16:10:19
\.


--
-- Data for Name: artist_registrations; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_registrations (id, user_id, art_form_id, other_art_form, subgenre_id, other_subgenre, years_of_practice, teacher_guru, language_id, biography, institutional_affiliation, profile_photo, portfolio_link, identity_document, awards, consent, public_profile, status, created_at, updated_at, stage_name, art_tradition, declaration_accepted_at, id_proof_type, spoken_language_id, gharana, subgenre_ids) FROM stdin;
6	26	59	\N	\N	\N	\N	\N	\N	Artist Statement Artist Statement Artist Statement Artist Statement	\N	\N	\N	\N	\N	1	1	pending	2026-10-25 18:02:24	2026-10-25 18:02:24	\N	\N	\N	\N	\N	\N	\N
12	35	91	Ulciscor tergum tendo derelinquo aegre cognomen.	\N	Balbus advoco corporis decerno crapula cernuus celo.	59	Advenio antea tyrannus suffoco.	\N	Caelum beatus cado decretum. Tardus virga acceptus terreo adfectus fugit cuppedia demonstro vicinus basium. Comedo qui suppono curiositas.	Bellum attonbitus reprehenderit demum stipes sol uter verus coadunatio.	\N	\N	\N	\N	0	1	pending	2026-10-27 08:43:12	2026-10-27 08:43:12	\N	\N	\N	\N	\N	\N	\N
1	18	59	\N	62	\N	11	Teacher	1,2	The BRICS Artist Registry is intended to provide a platform for registration and listing of eligible artists, performers, practitioners and recognised arts and cultural organisations/institutions.\r\n\r\nRegistration and listing are subject to the applicable eligibility requirements and verification/authentication by the designated Nodal Agency of the respective country.	Institutional Affiliation	artist-registrations/1YsmyMjFzT6QqMnYU5pH08xh8uGeG6WiRdWbpPtE.png	https://bricsartist.celervsystems.in/	artist-registrations/17lHwvyy1yVlTOX96alNZLWYKGjb0NsTu7DyjFoc.pdf	The BRICS Artist Registry is intended to provide a platform for registration and listing of eligible artists, performers, practitioners and recognised arts and cultural organisations/institutions.\r\nRegistration and listing are subject to the applicable eligibility requirements and verification/authentication by the designated Nodal Agency of the respective country.\r\nThe BRICS Artist Registry is intended to provide a platform for registration and listing of eligible artists, performers, practitioners and recognised arts and cultural organisations/institutions.\r\nRegistration and listing are subject to the applicable eligibility requirements and verification/authentication by the designated Nodal Agency of the respective country.	1	1	pending	2026-10-21 08:46:07	2026-10-21 08:46:07	\N	\N	\N	\N	\N	\N	62
19	57	86	\N	89	\N	10	Teacher Guru	3,8	Biography	Institutional Affiliation	\N	\N	\N	\N	0	0	pending	2026-10-27 18:05:06	2026-10-27 18:05:06	\N	\N	\N	\N	\N	\N	89
21	61	59	\N	62	\N	\N	\N	\N	Senior Fellowship of MoC & B grade Artist of; Delhi Doordarshan	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:22	2026-10-29 13:35:22	\N	\N	\N	\N	\N	\N	62
22	62	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:24	2026-10-29 13:35:24	\N	\N	\N	\N	\N	\N	62
23	63	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:26	2026-10-29 13:35:26	\N	\N	\N	\N	\N	\N	62
24	64	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:28	2026-10-29 13:35:28	\N	\N	\N	\N	\N	\N	62
55	95	59	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	1	1	pending	2026-11-09 17:55:40	2026-11-09 17:55:40	\N	\N	\N	\N	\N	\N	\N
25	65	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:30	2026-10-29 13:35:30	\N	\N	\N	\N	\N	\N	62
13	36	71	\N	\N	\N	41	Adimpleo sit cado aegre.	\N	Coniuratio ab calamitas turbo quisquam. Confero audio eligendi blanditiis aestivus amita depraedor. Benigne civitas provident sub sursum deleniti dens triumphus.	Barba consectetur suscipio clementia velit arma confero cibus validus volva.	\N	\N	\N	\N	0	1	pending	2026-10-27 10:10:29	2026-10-27 10:11:24	\N	\N	\N	\N	\N	\N	\N
52	92	59	\N	\N	\N	93	Patria cena defluo.	10,12,8,9	Mississippi	Subvenio fuga callide totidem.	\N	\N	\N	\N	1	1	pending	2026-11-05 12:48:18	2026-11-05 12:48:18	\N	\N	\N	\N	\N	\N	\N
26	66	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:32	2026-10-29 13:35:32	\N	\N	\N	\N	\N	\N	62
2	19	91	\N	\N	\N	13	Consequatur coadunatio reprehenderit tumultus volva impedit.	\N	Ohio	Teres spectaculum denuncio acies ex tempore.	artists/yXHnCdiFzt1DoPtUiShFQIRlKq968826CefeSKo1.png	https://moc.tagbin.in/	kyc/artists/ho6UhiGbhqbvmZqyCBXhZ5lpt9bFiGD7K7qc2ttk.pdf	delego minima color	1	1	pending	2026-10-21 12:01:36	2026-10-21 12:01:36	\N	\N	\N	\N	\N	\N	\N
27	67	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:34	2026-10-29 13:35:34	\N	\N	\N	\N	\N	\N	62
28	68	59	\N	62	\N	\N	\N	\N	Classical Dance Bharatanatyam; Padma Shri (2002); Padma Bhushan (2013)	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:36	2026-10-29 13:35:36	\N	\N	\N	\N	\N	\N	62
29	69	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:38	2026-10-29 13:35:38	\N	\N	\N	\N	\N	\N	62
30	70	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:39	2026-10-29 13:35:39	\N	\N	\N	\N	\N	\N	62
31	71	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:41	2026-10-29 13:35:41	\N	\N	\N	\N	\N	\N	62
32	72	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:43	2026-10-29 13:35:43	\N	\N	\N	\N	\N	\N	62
33	73	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:45	2026-10-29 13:35:45	\N	\N	\N	\N	\N	\N	62
34	74	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:47	2026-10-29 13:35:47	\N	\N	\N	\N	\N	\N	62
35	75	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:49	2026-10-29 13:35:49	\N	\N	\N	\N	\N	\N	62
36	76	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:51	2026-10-29 13:35:51	\N	\N	\N	\N	\N	\N	62
37	77	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:53	2026-10-29 13:35:53	\N	\N	\N	\N	\N	\N	62
38	78	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:55	2026-10-29 13:35:55	\N	\N	\N	\N	\N	\N	62
39	79	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:57	2026-10-29 13:35:57	\N	\N	\N	\N	\N	\N	62
40	80	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:35:59	2026-10-29 13:35:59	\N	\N	\N	\N	\N	\N	62
41	81	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:01	2026-10-29 13:36:01	\N	\N	\N	\N	\N	\N	62
42	82	59	\N	62	\N	\N	\N	\N	Padma shri  Awardee (2006)	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:03	2026-10-29 13:36:03	\N	\N	\N	\N	\N	\N	62
43	83	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:05	2026-10-29 13:36:05	\N	\N	\N	\N	\N	\N	62
44	84	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:07	2026-10-29 13:36:07	\N	\N	\N	\N	\N	\N	62
45	85	59	\N	62	\N	\N	\N	\N	(Bharathanatyam dancing couple)	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:09	2026-10-29 13:36:09	\N	\N	\N	\N	\N	\N	62
46	86	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:11	2026-10-29 13:36:11	\N	\N	\N	\N	\N	\N	62
47	87	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:13	2026-10-29 13:36:13	\N	\N	\N	\N	\N	\N	62
3	23	59	\N	62	\N	49	Spoliatio decimus volva nihil attero denuo audio cohors.	3	Missouri	Conspergo vulgivagus combibo asporto caveo deinde apto reiciendis eum.	\N	https://moc.tagbin.in/	\N	velociter deprecator demum	1	1	pending	2026-10-21 12:44:49	2026-10-21 12:44:49	\N	\N	\N	\N	\N	\N	62
4	24	59	\N	60	\N	61	Alienus aegrotatio viscus tristis angustus sonitus.	3,1,7,2,6,12,8	Artist Statement	Somniculosus carbo bellum calcar ter explicabo crastinus derelinquo.	artists/n6h8bmO6hTivFMIu9cSegX6mzaYNC1vxlm97q4ca.png	\N	\N	denego complectus atque	1	1	pending	2026-10-25 15:22:19	2026-10-25 15:22:19	\N	\N	\N	\N	\N	\N	60
7	27	71	\N	74	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	1	1	pending	2026-10-25 18:04:26	2026-10-25 18:04:26	\N	\N	\N	\N	\N	\N	74
10	30	71	\N	72	\N	98	Admitto deficio apostolus pel amor magnam.	3,7,2,10,11,6,14,8,15,4,9	Florida	Confero admoveo ultio villa verumtamen.	\N	\N	\N	\N	1	1	approved	2026-10-25 18:47:19	2026-10-27 05:12:21	\N	\N	\N	\N	\N	\N	72
48	88	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:14	2026-10-29 13:36:14	\N	\N	\N	\N	\N	\N	62
49	89	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:16	2026-10-29 13:36:16	\N	\N	\N	\N	\N	\N	62
50	90	59	\N	62	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:18	2026-10-29 13:36:18	\N	\N	\N	\N	\N	\N	62
51	91	59	\N	62	\N	\N	\N	\N	â€˜Aâ€™ Grade artist in Doordarshan	\N	\N	\N	\N	\N	0	0	pending	2026-10-29 13:36:20	2026-10-29 13:36:20	\N	\N	\N	\N	\N	\N	62
53	93	71	\N	72	\N	10	Abduco defluo canto verto crur.	\N	Rhode Island	Tracto ars cruentus audax constans curiositas amicitia ait desparatus bis.	\N	\N	\N	\N	1	1	pending	2026-11-06 06:46:13	2026-11-06 06:46:13	\N	\N	\N	\N	\N	\N	72
57	102	59	\N	62	\N	6	\N	1,2,3,4,5,7,9,10,13	Multi language singer	\N	\N	\N	\N	\N	1	0	pending	2026-11-13 14:53:43	2026-11-23 15:52:49	\N	\N	2026-11-23 15:52:49	\N	\N	\N	62
58	115	86	\N	88	\N	\N	\N	1,2,3,4,5,6,7,8,9,10,11,12,13	Multiple language performer	\N	artist-registrations/rLGYBfdOBc7HMzdxAId6vZnM42VpBkT3wgvpybBk.png	\N	\N	\N	1	1	pending	2026-11-26 17:31:42	2026-11-26 17:31:42	\N	\N	2026-11-26 17:31:42	\N	\N	\N	88
59	122	71	\N	72	\N	\N	\N	1,2,10,11,13	A short public introduction for organisers browsing artist profile	\N	artist-registrations/7ft6MYDP4xTeT7ncfeIzo9gREg9hDaCTW9KGUDuB.png	\N	\N	\N	1	1	pending	2026-11-27 10:57:57	2026-11-27 10:57:57	\N	\N	2026-11-27 10:57:57	\N	\N	\N	72
60	140	71	\N	72	\N	\N	\N	\N	A short public introduction for organisers browsing artist profiles.	\N	\N	\N	\N	\N	1	1	pending	2026-11-28 21:18:41	2026-11-28 21:18:41	\N	\N	2026-11-28 21:18:41	\N	\N	\N	72
62	142	59	\N	60	\N	5	\N	\N	A short public introduction for organisers browsing artist profiles. A short public introduction for organisers browsing artist profiles. A short public introduction for organisers browsing artist profiles. A short public introduction for organisers browsing artist profiles.	\N	\N	\N	\N	\N	1	1	pending	2026-11-30 17:47:23	2026-11-30 17:47:50	\N	\N	2026-11-30 17:47:50	\N	\N	\N	60
61	141	71	\N	73	\N	10	\N	\N	A short public introduction for organisers browsing artist profiles.	\N	artist-registrations/usqaAbCz38zgbDwpQqfVeBkbCScxY8TC89R048fL.jpg	\N	\N	\N	1	1	pending	2026-11-29 18:49:14	2026-12-02 17:43:34	Harish Sharma	\N	2026-12-02 17:43:34	\N	\N	\N	73
5	25	86	\N	89	\N	44	Curis voro vapulus amo turba ea solium.	1,2,10,6,8,15,4,5,9	rtist Statement	Coruscus crastinus cursim tandem quaerat vindico utilis templum.	artists/goAbD1EEK5LbeDEprecs03MvJkiCqP6M2C4Ke4jG.png	\N	kyc/artists/iJSXoWFvB18AYIhhYweDnR020Rkl94eZST1wY3RW.pdf	colo coepi nulla	1	1	pending	2026-10-25 15:26:10	2026-10-25 15:26:10	\N	\N	\N	\N	\N	\N	89
11	31	71	\N	72	\N	14	Dolorum amet molest	2	Perferendis aut adipisci labore eveniet aut facilis sunt officiis perferendis deleniti eius nulla voluptates magna velit aliqua	Mollitia et vel corr	artists/Nv3LkXpJCP3AcrsFX7K85cTKcJur5FNV5y8Xwp4t.png	\N	kyc/artists/Q0I1RT4X8K4BSNGMO5BNSTHXRlbiUJe9XM6sJ38q.pdf	\N	1	1	rejected	2026-10-26 06:12:29	2026-11-04 06:32:35	\N	\N	\N	\N	\N	\N	72
20	58	71	\N	72	\N	5	Dummy teacher	1,2	Connecting cultural leaders and creative communities under India's BRICS Chairship 2026.	\N	artists/Wg7yj3Wl3D7RUPAcbJ4SlbumXbDVhtxjToqLTQCa.png	\N	kyc/artists/IlnmtHmgccAqXkgakQzrqdEt8mdxnNPSuokDwONw.pdf	\N	1	1	pending	2026-10-28 06:37:49	2026-10-28 08:26:12	\N	\N	\N	\N	\N	\N	72
64	146	59	\N	65	\N	5	\N	\N	A short public introduction for organisers browsing artist profiles.	\N	artist-registrations/FVLivQDaOsARLRhva3zDJcpOR4pqQEFQLqKazwJh.jpg	\N	kyc/artist-registrations/j3Z2z21UAbX6td1AhlfBpvgnU2ffTTGdCJpEPew4.pdf	\N	1	1	pending	2026-12-08 11:28:45	2026-12-08 11:56:22	Sunil	\N	2026-12-08 11:56:22	Voter ID	\N	\N	65
65	147	59	\N	62	\N	10	\N	\N	A short public introduction for organisers browsing artist profiles.	\N	artist-registrations/7atKnFJJm1CcidClE7G0YWNfcaAoOD8ETO5TgnJV.jpg	\N	kyc/artist-registrations/7iteZSfcCmi2Au3jTff5yobb5I7ugiYS0YwEevnU.pdf	\N	1	1	pending	2026-12-14 15:36:06	2026-12-14 15:36:06	Krishna	\N	2026-12-14 15:36:06	Voter ID	1,2,3,4,5,6,7,8,9,10,11,12,13	\N	62
54	94	71	\N	72	\N	11	Utilis versus voluntarius termes amplexus paulatim cinis abbas.	7,10,15,4	Virginia	Tabernus tener trepide carpo argumentum quae.	\N	\N	\N	\N	1	1	pending	2026-11-06 08:19:48	2026-11-06 08:19:48	\N	\N	\N	\N	\N	\N	72
63	145	1	\N	11	\N	5	\N	\N	A short public introduction for organisers browsing artist profiles.	\N	artist-registrations/8x6yw401yFlsZWSxmLwIOCMMKNL7E07IawaMb4ka.jpg	\N	kyc/artist-registrations/MSHnxEU59uwmwjdXYrYjXqZsbBubyZpO6K2HRy1V.pdf	\N	1	1	pending	2026-12-04 15:30:03	2026-12-24 16:10:19	Ajay	\N	2026-12-24 16:10:19	Voter ID	1,2,7	\N	11,48,110,268
\.


--
-- Data for Name: artist_social_links; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_social_links (id, registration_type, registration_id, social_link, created_at, updated_at, platform) FROM stdin;
9	5	63	https://developers.facebook.com/docs/graph-api	2026-12-24 16:10:19	2026-12-24 16:10:19	facebook
\.


--
-- Data for Name: artist_status_histories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.artist_status_histories (id, user_id, registration_type, old_status, new_status, remarks, created_by, updated_by, created_at, updated_at) FROM stdin;
1	91	5	0	1	\N	7	7	2026-10-29 13:38:10	2026-10-29 13:38:10
2	90	5	0	1	\N	7	7	2026-10-29 14:10:07	2026-10-29 14:10:07
3	89	5	0	1	\N	7	7	2026-10-29 14:10:28	2026-10-29 14:10:28
4	88	5	0	1	\N	7	7	2026-10-29 14:16:15	2026-10-29 14:16:15
5	87	5	0	1	\N	7	7	2026-10-29 14:16:28	2026-10-29 14:16:28
6	86	5	0	1	\N	7	7	2026-10-29 14:16:35	2026-10-29 14:16:35
7	85	5	0	1	\N	7	7	2026-10-29 14:16:42	2026-10-29 14:16:42
8	84	5	0	1	\N	7	7	2026-10-29 14:16:48	2026-10-29 14:16:48
9	83	5	0	1	\N	7	7	2026-10-29 14:16:55	2026-10-29 14:16:55
10	82	5	0	1	\N	7	7	2026-10-29 14:17:03	2026-10-29 14:17:03
19	140	5	0	1	\N	128	128	2026-11-29 17:51:30	2026-11-29 17:51:30
20	141	5	0	1	\N	128	128	2026-11-29 18:57:45	2026-11-29 18:57:45
24	92	5	0	1	\N	128	128	2026-11-30 17:25:40	2026-11-30 17:25:40
25	142	5	0	1	\N	128	128	2026-11-30 17:49:20	2026-11-30 17:49:20
29	145	5	0	1	\N	128	128	2026-12-04 16:14:58	2026-12-04 16:14:58
30	148	6	0	1	\N	128	128	2026-12-14 16:56:35	2026-12-14 16:56:35
31	147	5	0	1	\N	128	128	2026-12-14 16:59:22	2026-12-14 16:59:22
32	150	6	0	1	\N	128	128	2026-12-14 17:08:19	2026-12-14 17:08:19
\.


--
-- Data for Name: assets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.assets (id, url, size, created_at, updated_at) FROM stdin;
3	uploads/images/ministers/1768899832_virendra-kumar.png	59095	2026-01-20 09:03:52	2026-08-11 09:22:00
4	uploads/images/ministers/1768899861_virendra-kumar.png	59095	2026-01-20 09:04:21	2026-08-11 09:22:00
5	uploads/images/ministers/1768900081_ramdas-athawale.png	97872	2026-01-20 09:08:01	2026-08-11 09:22:42
12	uploads/documents/1768902957_faq-hindi.pdf	319475	2026-01-20 09:55:57	2026-08-11 09:23:25
20	uploads/testimonial/1790761002_avatar.jpg	14529	2026-09-30 09:36:43	2026-09-30 09:36:43
23	uploads/videos/1790767570_samplevideo-1280x720-1mb.mp4	1055736	2026-09-30 11:26:10	2026-09-30 11:26:10
26	uploads/events/1792150835_upcoming1.png	715455	2026-10-16 11:40:35	2026-10-16 11:40:35
27	uploads/events/1792150885_upcoming2.png	532264	2026-10-16 11:41:25	2026-10-16 11:41:25
28	uploads/events/1792151132_upcoming4.png	708678	2026-10-16 11:45:32	2026-10-16 11:45:32
29	uploads/events/1792151149_upcoming2.png	532264	2026-10-16 11:45:49	2026-10-16 11:45:49
30	uploads/events/1792151277_upcoming5.png	814993	2026-10-16 11:47:58	2026-10-16 11:47:58
31	uploads/events/1793219654_p7.jpg	1150784	2026-10-28 20:34:14	2026-10-28 20:34:14
32	uploads/events/1793219683_file-example-mp4-480-1-5mg.mp4	1570024	2026-10-28 20:34:43	2026-10-28 20:34:43
33	uploads/documents/1793360969_c89eb7288471bf43a96d6039fed8a8b1.pdf	6900300	2026-10-30 11:49:29	2026-10-30 11:49:29
38	uploads/events/1793612972_1793219683-file-example-mp4-480-1-5mg.mp4	1570024	2026-11-02 09:49:32	2026-11-02 09:49:32
39	uploads/events/1793703579_upcoming2.png	2017942	2026-11-03 10:59:40	2026-11-03 10:59:40
40	uploads/events/1793703695_1792151132-upcoming4.png	708678	2026-11-03 11:01:35	2026-11-03 11:01:35
41	uploads/events/1793703715_1792151277-upcoming5.png	814993	2026-11-03 11:01:55	2026-11-03 11:01:55
42	uploads/gallery/1794549054_magic-illusion-act.jpg	31959	2026-11-13 11:20:54	2026-11-13 11:20:54
43	uploads/gallery/1794549054_street-theatre-showcase.jpg	107941	2026-11-13 11:20:54	2026-11-13 11:20:54
44	uploads/gallery/1794549054_republic-day-programme.jpg	102570	2026-11-13 11:20:54	2026-11-13 11:20:54
45	uploads/gallery/1794549054_classical-dance-recital.jpg	28915	2026-11-13 11:20:54	2026-11-13 11:20:54
46	uploads/gallery/1794549054_folk-troupe-performance.jpg	43992	2026-11-13 11:20:54	2026-11-13 11:20:54
47	uploads/gallery/1794549054_wedding-sangeet-reel.jpg	41663	2026-11-13 11:20:54	2026-11-13 11:20:54
48	uploads/gallery/1794549054_live-sufi-night.jpg	149325	2026-11-13 11:20:54	2026-11-13 11:20:54
55	uploads/images/banners/1796041518_1-banner.jpeg	295255	2026-11-30 17:55:18	2026-11-30 17:55:18
57	uploads/images/banners/1796041952_3jpg.jpeg	775442	2026-11-30 18:02:34	2026-11-30 18:02:34
58	uploads/images/banners/1796042069_4jpg.jpeg	501222	2026-11-30 18:04:29	2026-11-30 18:04:29
56	uploads/images/banners/1796043676_oph-banner-2-1850x500.jpg	442473	2026-11-30 18:00:21	2026-11-30 18:31:17
51	uploads/images/banners/1797935979_banner-1-yuva-nirthya-utsav.png	1059220	2026-11-13 15:38:33	2026-12-22 16:09:39
52	uploads/images/banners/1797936006_banner-2-kathakali-festival.png	1068914	2026-11-13 15:39:47	2026-12-22 16:10:06
53	uploads/images/banners/1797936053_banner-3-folk-festival.png	1131273	2026-11-13 15:40:50	2026-12-22 16:10:54
54	uploads/images/banners/1797936071_banner-4-kala-mela.png	951618	2026-11-13 15:42:04	2026-12-22 16:11:11
59	uploads/images/banners/1797936101_banner-5-sunadam-festival.png	1252136	2026-12-22 16:11:41	2026-12-22 16:11:41
\.


--
-- Data for Name: banners; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.banners (id, priority_ordering, assets_id, title, active, created_by, created_at, updated_at) FROM stdin;
15	4	58	\N	1	1	2026-11-30 18:04:29	2026-12-01 14:52:07
11	1	55	\N	1	1	2026-11-30 17:55:18	2026-11-30 18:05:22
12	2	56	\N	1	1	2026-11-30 18:00:21	2026-11-30 18:05:22
13	3	57	\N	1	1	2026-11-30 18:02:35	2026-11-30 18:05:22
9	7	53	\N	0	1	2026-11-13 15:40:50	2026-12-22 16:10:54
16	9	59	\N	0	1	2026-12-22 16:11:41	2026-12-22 16:11:41
10	8	54	\N	0	1	2026-11-13 15:42:04	2026-12-22 16:12:09
7	5	51	\N	0	1	2026-11-13 15:38:33	2026-12-22 16:53:49
8	6	52	\N	0	1	2026-11-13 15:39:47	2026-12-22 16:54:05
\.


--
-- Data for Name: booking_matches; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.booking_matches (id, requirement_id, artist_id, email_status, notified_at, email_error, interest, interest_note, responded_at, booking_status, confirmed_via, confirmed_on, agreed_fee, booking_remarks, booked_by, booked_at, created_at, updated_at, source, invited_at, invite_message, saved_at, rating, feedback, feedback_at, partner_performed, artist_performed, artist_rating, artist_feedback, artist_feedback_at, completed_by, completed_at) FROM stdin;
31	16	103	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-25 12:14:56	2026-11-25 12:15:38	invited	2026-11-25 12:14:56	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
30	16	102	failed	\N	Email could not be sent.	interested	\N	2026-11-26 15:44:16	\N	\N	\N	\N	\N	\N	\N	2026-11-25 11:49:47	2026-11-26 15:44:16	matched	2026-11-25 12:14:56	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
33	17	102	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-27 11:08:31	2026-11-27 11:10:28	invited	2026-11-27 11:09:45	Any body can perform	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
34	17	103	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-27 11:08:31	2026-11-27 11:10:49	invited	2026-11-27 11:09:45	Any body can perform	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
32	17	122	sent	2026-11-28 21:07:24	\N	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-27 11:07:01	2026-11-28 21:07:24	matched	2026-11-28 21:07:19	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
35	17	115	sent	2026-11-28 21:07:26	\N	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-27 11:08:31	2026-11-28 21:07:26	invited	2026-11-28 21:07:19	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
36	22	122	sent	2026-11-29 19:37:14	\N	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 19:37:10	2026-11-29 19:37:14	matched	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
37	23	102	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-12-02 16:09:46	2026-12-02 16:09:46	matched	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
38	23	142	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-12-02 16:09:46	2026-12-02 16:09:46	matched	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
44	25	140	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-12-10 14:56:29	2026-12-10 14:56:29	invited	2026-12-10 14:56:29	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
45	25	122	failed	\N	Email could not be sent.	pending	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-12-10 14:56:29	2026-12-10 14:56:29	invited	2026-12-10 14:56:29	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
9	3	102	failed	\N	Email could not be sent.	pending	\N	\N	completed	call	2026-11-23	\N	\N	103	2026-11-23 16:21:25	2026-11-23 15:55:46	2026-12-10 14:57:08	matched	\N	\N	2026-11-26 16:09:40	\N	\N	\N	\N	\N	\N	\N	\N	auto	2026-12-10 14:57:08
43	25	141	failed	\N	Email could not be sent.	interested	I will be available there	2026-12-10 15:00:20	completed	email	2026-12-10	\N	\N	114	2026-12-10 15:01:43	2026-12-10 14:56:29	2026-12-16 17:24:57	invited	2026-12-10 14:56:29	\N	\N	5	Nice performance by artist	2026-12-16 17:24:57	t	\N	\N	\N	\N	partner	2026-12-16 17:23:08
54	25	145	failed	\N	Email could not be sent.	interested	\N	2026-12-16 14:08:18	completed	call	2026-12-16	\N	\N	114	2026-12-16 14:08:41	2026-12-16 14:07:52	2026-12-23 12:53:00	invited	2026-12-16 14:07:52	\N	\N	\N	\N	\N	\N	t	4	\N	2026-12-23 12:53:00	auto	2026-12-23 12:24:05
\.


--
-- Data for Name: booking_media; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.booking_media (id, requirement_id, uploaded_by, media_type, path, url, caption, created_at, updated_at) FROM stdin;
9	23	114	photo	event-media/cWJ426QVEIGqxR4v5bKWRu3uituqMVpb3DDK4kXp.jpg	\N	\N	2026-12-02 16:16:55	2026-12-02 16:16:55
10	23	114	photo	event-media/Zvf5oNTbu4WAbogQ6gSVeULl7va3GiZgb7bn6bu5.jpg	\N	\N	2026-12-02 16:17:08	2026-12-02 16:17:08
\.


--
-- Data for Name: booking_requirement_slots; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.booking_requirement_slots (id, requirement_id, "position", art_form_ids, artist_type, sub_art_form_id, language_id, performers_needed, created_at, updated_at, sub_art_form_ids) FROM stdin;
2	16	0	[59]	\N	\N	\N	\N	2026-11-29 12:39:42	2026-11-29 12:39:42	\N
3	17	0	[71]	\N	\N	\N	\N	2026-11-29 12:39:42	2026-11-29 12:39:42	\N
1	3	0	[59]	\N	62	2	5	2026-11-29 12:39:42	2026-11-29 12:39:42	[62]
12	22	0	[71]	5	72	2	3	2026-11-29 19:54:31	2026-11-29 19:54:31	[72, 74, 73]
13	22	1	[76]	7	78	\N	5	2026-11-29 19:54:31	2026-11-29 19:54:31	[78]
14	23	0	[59]	\N	60	\N	\N	2026-12-02 16:09:46	2026-12-02 16:09:46	[60, 61, 62, 63, 64, 65]
15	23	1	[71]	6	72	\N	20	2026-12-02 16:09:46	2026-12-02 16:09:46	[72, 73, 74]
16	24	0	[85]	7	\N	\N	50	2026-12-02 18:18:11	2026-12-02 18:18:11	[]
22	25	0	[71]	5	72	2	\N	2026-12-16 11:45:15	2026-12-16 11:45:15	[72, 73, 74, 75]
\.


--
-- Data for Name: booking_requirements; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.booking_requirements (id, reference, organisation_id, title, programme_type, art_form_id, sub_art_form_id, artist_type, language_id, performers_needed, event_date, event_end_date, event_time, duration, venue, city, state_id, district_id, match_scope, audience_size, budget, description, technical_requirements, respond_by, contact_name, contact_mobile, contact_email, status, published_at, closed_at, close_reason, closed_by, created_at, updated_at, end_time, visibility, artist_requirements, additional_instructions, venue_map_url, contact_email_verified_at, contact_mobile_verified_at, selected_artist_ids) FROM stdin;
3	BR-2026-00003	103	Dance party for Annual Day	Annual functions	59	62	\N	2	5	2026-11-23	2026-11-25	6:00 PM	45 Minuts	KB	New Delhi	7	91	india	501â€“1,000	\N	Testing Testing Testing Testing Testing Testing Testing Testing Testing Testing Testing Testing Testing Testing	\N	\N	First Name Last Name	9315172298	omjisingh42@gmail.com	booked	2026-11-23 15:55:46	\N	\N	\N	2026-11-23 15:55:46	2026-11-23 16:21:25	\N	public	\N	\N	\N	2026-11-23 16:21:25	2026-11-23 16:21:25	\N
16	OP-2026-00016	114	Folk Evening for Hotal Gests	Cultural festivals	59	\N	\N	\N	\N	2026-11-26	2026-11-30	23:47	\N	Jankpuri	Dwarka	7	98	state	\N	\N	Demo Event Description Demo Event Description Demo Event Description Demo Event Description Demo Event Description	\N	\N	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	open	2026-11-25 11:49:47	\N	\N	\N	2026-11-25 11:49:03	2026-11-25 11:49:47	\N	public	\N	\N	\N	2026-11-25 11:49:47	2026-11-25 11:49:47	\N
17	OP-2026-00017	114	Testing Opportunity	School / college events	71	\N	\N	\N	\N	2026-11-28	2026-11-29	12:03	3 Hours	Delhi Public School	Dwarka	7	98	india	\N	\N	Demo Event Description Demo Event Description Demo Event Description Demo Event Description Demo Event Description Demo Event Description	\N	\N	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	open	2026-11-27 11:07:01	\N	\N	\N	2026-11-27 11:07:01	2026-11-27 11:07:01	\N	public	\N	\N	\N	2026-11-27 11:07:01	2026-11-27 11:07:01	\N
22	OP-2026-00022	114	Event Demo Title	Cultural festivals	71	72	\N	2	8	2026-12-01	2026-12-04	09:30	\N	New Delhi	Dwarka	7	98	india	\N	\N	About the Event About the Event About the Event	\N	2026-11-30	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	cancelled	2026-11-29 19:37:10	2026-11-29 19:56:13	DEmo Canceled	114	2026-11-29 19:37:10	2026-11-29 19:56:13	\N	public	\N	\N	\N	2026-11-29 19:56:13	2026-11-29 19:56:13	\N
23	OP-2026-00023	114	Testing Opportunity Title	Cultural festivals	59	60	\N	\N	20	2026-12-10	2026-12-12	10:02	\N	Venue Place	Dwarka	7	98	india	\N	\N	Testing About the Event	\N	\N	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	open	2026-12-02 16:09:46	\N	\N	\N	2026-12-02 16:09:46	2026-12-02 16:09:46	17:02	public	\N	\N	\N	2026-12-02 16:09:46	2026-12-02 16:09:46	\N
24	OP-2026-00024	114	Dwarka Event Nights	Cultural festivals	85	\N	7	\N	50	2026-12-15	2026-12-19	09:15	\N	Palam Dwarka	Dwarka	7	98	india	\N	\N	About the Event & Instructions	\N	\N	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	open	2026-12-02 18:18:11	\N	\N	\N	2026-12-02 18:18:11	2026-12-02 18:18:11	18:15	public	\N	\N	\N	2026-12-02 18:18:11	2026-12-02 18:18:11	\N
25	OP-2026-00025	114	Dwarka Event Nights 2	Annual functions	71	72	5	2	\N	2026-12-16	2026-12-16	11:18	\N	Dwarka Event Nights 2	Dwarka	7	98	india	\N	\N	About the Event & Instructions	\N	\N	Rajesh Kumar	7835945612	omjisingh42ep@gmail.com	booked	2026-12-10 14:56:29	\N	\N	\N	2026-12-02 18:20:20	2026-12-16 11:45:15	11:45	invite_only	\N	\N	\N	2026-12-02 18:20:20	2026-12-02 18:20:20	122,141,140
\.


--
-- Data for Name: contents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.contents (id, menu_id, slug, title, content, is_active, created_by, created_at, updated_at) FROM stdin;
1	33	copyright-policy	Copyright Policy	Material featured on this site may be reproduced free of charge in any format or media without requiring specific permission. This is subject to the material being reproduced accurately and not being used in a derogatory manner or in a misleading context. Where the material is being published or issued to others, the source must be prominently acknowledged. However, the permission to reproduce this material does not extend to any material on this site, which could be  the copyright of a third party. Authorization to reproduce such material must be obtained from the copyright holders concerned and the NCBC would not be liable for any violation by visitors to this site in this regard.	1	56	2026-09-09 06:42:32	2026-09-09 06:38:30
4	36	hyperlinking-policy	Hyperlinking Policy	<p>Links to external websites/portals</p><p>&nbsp;</p><p>At many places in this website, you may find links to other websites/portals. This links have been placed for your convenience. NCBC is not responsible for the accuracy of the contents and reliability of the linked websites and does not necessarily endorse the views expressed in them. Mere presence of the links or its listing on this portal should not be assumed as endorsement of any kind. We cannot guarantee that these links will work all the time and we have no control over availability of linked pages.</p><p>&nbsp;</p><p>&nbsp;</p><p>Links to NCBC website by other websites/portals.</p><p>&nbsp;</p><p>NCBC does not object to you linking directly to the information that is hosted on this portal and no prior permission is required for the same. However , we should like you to inform us about any links provided to this website so that you can be informed of any changes or updates therein. Also,we do not permit our pages to be loaded into frames on your site. The pages belonging to this website must load into a newly opened browser window of the user.</p><p>&nbsp;</p><p>&nbsp;</p>	1	56	2026-09-09 08:58:51	2026-09-09 08:58:51
39	6	about-us	About Us	<p><strong>Opportunity Hub for Indian Artists</strong> is a one-stop platform connecting Indian artists with performance opportunities at hotels, weddings, festivals and government programmes across the country.</p>\n<h2>A digital platform for registration, accreditation and engagement</h2>\n<p>Connecting talent with opportunities &mdash; across India, across art forms, across generations.</p>\n<ol>\n<li><strong>Register your profile</strong> as an individual artist, a group or an organisation / institute.</li>\n<li><strong>Get verified and accredited.</strong></li>\n<li><strong>Discover opportunities</strong> that match your art form and location.</li>\n<li><strong>Engage and perform</strong> at events, ceremonies and cultural programmes.</li>\n<li><strong>Avail scheme benefits.</strong></li>\n</ol>\n<h2>For organizers</h2>\n<p>Hotels, event organizers, institutions and government departments can find the right artists and groups for their events, and connect, communicate and confirm performances in one place.</p>\n<p>An initiative of the Ministry of Culture, Government of India.</p>	1	\N	2026-11-13 10:30:40	2026-11-13 10:30:40
40	24	contact-us	Contact Us	<p>For assistance related to registration, artist profiles, opportunities, technical issues and other matters concerning the portal, please contact the teams below.</p>\n<h2>Help &amp; Assistance</h2>\n<p><strong>Technical Support Team &ndash; Portal Helpdesk</strong><br>Phone: +91-11-2307 8000<br>Monday &ndash; Friday, 9:30 AM &ndash; 6:00 PM (IST)</p>\n<h2>Registry Management</h2>\n<p><strong>Administrative Secretariat &ndash; Central Administration</strong><br>Central Nodal Officer<br>Ministry of Culture, Government of India</p>	1	\N	2026-11-13 10:30:40	2026-11-13 10:30:40
41	40	help-centre	Help Centre	<h2>Creating your account</h2>\n<ol>\n<li>Open <a href="/register">Register</a> and choose the account type: <strong>Individual Artist</strong>, <strong>Group (Leader Details)</strong> or <strong>Organisation / Institute</strong>.</li>\n<li>Fill in the basic details. Verify your mobile number and email address with the one-time password (OTP) sent to them, when asked.</li>\n<li>Create a password of at least 8 characters with both letters and numbers, accept the Terms &amp; Conditions and Privacy Policy, and enter the security code shown.</li>\n</ol>\n<h2>Signing in</h2>\n<p>Use <a href="/login">Login</a> with your registered mobile number or email address and your password. Detailed profile information is completed from your dashboard after you sign in.</p>\n<h2>Security code (CAPTCHA)</h2>\n<p>Type the characters shown in the image; it is not case-sensitive. If it is hard to read, use the refresh button to get a new one. Each code works once and expires after 5 minutes.</p>\n<h2>Need more help?</h2>\n<p>Contact the Portal Helpdesk on +91-11-2307 8000 (Monday &ndash; Friday, 9:30 AM &ndash; 6:00 PM IST) or see <a href="/contact-us">Contact Us</a>.</p>	1	\N	2026-11-13 10:30:40	2026-11-13 10:30:40
5	37	disclaimer	Disclaimer's	<ul><li>Opportunity Hub is an engagement platform developed under the Ministry of Culture, Government of India, to connect Artists, Artist Groups and Engagement Partners for cultural and performance opportunities.</li><li>The portal acts only as a facilitator between Artists and Engagement Partners.</li><li>The Ministry of Culture is not responsible for any payment, performance fees, advance payments or financial transactions between Artists and Engagement Partners.</li><li>Travel, accommodation, food, stay and other logistical arrangements shall be mutually decided and managed by the Artists and Engagement Partners.</li><li>The Ministry of Culture is not responsible for any performance-related issues, cancellations, delays, rescheduling or non-fulfilment of commitments between the parties.</li><li>Artists and Engagement Partners are responsible for mutually agreeing upon the terms and conditions of their engagement.</li><li>Registration on the portal does not guarantee any performance opportunity, booking, employment or financial benefit from the Ministry of Culture.</li><li>Any disputes arising between Artists and Engagement Partners shall be resolved directly between the concerned parties, in accordance with applicable laws.</li><li>Users are advised to verify all engagement details and mutually agreed terms before confirming any booking or performance.</li></ul>	1	56	2026-10-23 12:32:35	2026-11-29 14:06:42
2	34	privacy-policy	Privacy Policy	<p><strong>Opportunity Hub – For Indian Artists</strong><br>Ministry of Culture, Government of India</p><p>Opportunity Hub values user privacy and aims to protect personal information provided through the portal.</p><ol><li data-list-item-id="eb5ff83f8b432fd3e1503725835761e45"><strong>Information Collection:</strong> The portal may collect users' names, email addresses, mobile numbers, locations, artist details, photographs and registration information.</li><li data-list-item-id="efdf5f0adcbe67079eb869f0b72df18b3"><strong>Use of Information:</strong> Collected information is used for registration, profile management, verification, artist discovery and booking-related services.</li><li data-list-item-id="eb7c1979be79f6324ced693aec895ffa9"><strong>Data Sharing:</strong> Relevant profile information may be accessible to authorised administrators, verification officials and organisations as required for portal services.</li><li data-list-item-id="ea4c12cd42d3c3631e15126810356a88c"><strong>Data Security:</strong> Appropriate security measures should be used to protect personal information from unauthorised access.</li><li data-list-item-id="e78de4b534194c168944ba5ac1a6576a8"><strong>User Information:</strong> Registered users can view and update their profile information through the portal, subject to applicable verification rules.</li><li data-list-item-id="e59c154a9f43421f30b3842124cc68366"><strong>Cookies:</strong> The portal may use essential cookies for login sessions and website functionality.</li><li data-list-item-id="eef78f52e48e2a29bc25c9cb0c5bdde33"><strong>External Links:</strong> The portal may contain links to other websites with their own privacy policies.</li><li data-list-item-id="e6f96a83ed024dab7b198879d3f91d2ea"><strong>Policy Updates:</strong> This Privacy Policy may be updated when required.</li></ol><p>For privacy-related questions, users may contact the designated Opportunity Hub helpdesk.</p><p><i>Disclaimer: This Privacy Policy is for demonstration purposes only and does not represent an officially approved government policy.</i></p>	1	56	2026-10-26 06:03:00	2026-12-10 16:57:53
3	35	terms-conditions	Terms & Conditions	<p><strong>Opportunity Hub – For Indian Artists</strong><br>Ministry of Culture, Government of India</p><p>Welcome to Opportunity Hub, a digital platform designed to connect Indian artists, artist groups and organisations.</p><ol><li data-list-item-id="e33ed4486b6047c95c1e1ea24c3650d70"><strong>Registration:</strong> Users must provide correct and complete information during registration.</li><li data-list-item-id="e57b7eae8060e4da61feb52a0621b1cf2"><strong>Account Security:</strong> Users are responsible for keeping their login credentials confidential.</li><li data-list-item-id="e8d5985ba1efebe3acd7bedd5610d0c8e"><strong>Artist Profiles:</strong> Artists can create and manage their profiles, upload photographs and provide details of their artistic experience.</li><li data-list-item-id="ec2be6be928d1815a7b91f6caf97a9929"><strong>Verification:</strong> Artist profiles may be verified by authorised officials. Registration does not guarantee approval or accreditation.</li><li data-list-item-id="e972d2c902aaf08a5c54b1b4a40919f5d"><strong>Opportunities &amp; Bookings:</strong> Organisations can post cultural opportunities and send booking requests. Artists can accept, reject or request changes to bookings.</li><li data-list-item-id="eaa6aa192991db781a985816b0cdfb8e4"><strong>User Responsibilities:</strong> Users must not upload false information, inappropriate content or misuse the portal.</li><li data-list-item-id="e6fa023bbaf7196e8e65d3e8b4b9c818a"><strong>Portal Services:</strong> Opportunity Hub provides a platform for connecting artists and organisers but does not guarantee bookings or employment.</li><li data-list-item-id="ead28c345be1d0cc9bbdc2e37135e63a8"><strong>Changes:</strong> Portal services and these Terms &amp; Conditions may be updated when required.</li></ol><p>By using Opportunity Hub, users agree to follow the applicable rules and guidelines of the portal.</p><p><i>Disclaimer: This content is for demonstration purposes only and is not an officially approved government policy.</i></p>	1	56	2026-09-09 06:42:32	2026-12-10 16:59:58
43	51	zonal-cultural-centres-zcc	About Zonal Cultural Centres (ZCCs)	<p>The <strong>Zonal Cultural Centres (ZCCs)</strong> were established in the mid-1980s as autonomous organisations with the objective of preserving, promoting and developing India's rich and diverse cultural heritage. These centres play a significant role in safeguarding traditional art forms, including folk arts, tribal arts, traditional dance, music, theatre, handicrafts and other regional cultural expressions.</p><p>India has <strong>seven Zonal Cultural Centres</strong>, each dedicated to promoting cultural activities and strengthening the cultural identity of different regions. Through various cultural programmes, festivals, exhibitions and artist development initiatives, ZCCs encourage cultural exchange and foster a spirit of national integration and unity in diversity.</p><h2>Objectives of Zonal Cultural Centres</h2><p>The major objectives of the Zonal Cultural Centres are as follows:</p><ul><li data-list-item-id="e4a6283af06123fb4fedc4654ed5d3b79">To preserve, promote and protect India's rich and diverse cultural heritage.</li><li data-list-item-id="e151732688531ed8fbb8f798b819263bd">To encourage and promote regional, folk, tribal and traditional art forms.</li><li data-list-item-id="eded8f50f27e68cff30f5f1eeb602672a">To identify, support and encourage young and talented artists.</li><li data-list-item-id="ed3eeac227f1706347f451af8a1295ab7">To safeguard rare, endangered and disappearing traditional art forms.</li><li data-list-item-id="e66d10255c6d94431ed8b30b196454e76">To facilitate cultural exchange and interaction among different regions of India.</li><li data-list-item-id="e44926f78c0ffbaa94c9b51b94b6af6ff">To promote awareness and appreciation of India's cultural diversity among future generations.</li></ul><h2>Zonal Cultural Centres in India</h2><p>India has seven Zonal Cultural Centres operating across different geographical regions of the country. Their names and respective headquarters are listed below:</p><figure class="table"><table><thead><tr><th>S. No.</th><th>Zonal Cultural Centre</th><th>Headquarters</th></tr></thead><tbody><tr><td><strong>1</strong></td><td>North Zone Cultural Centre (NZCC)</td><td>Patiala</td></tr><tr><td><strong>2</strong></td><td>Eastern Zonal Cultural Centre (EZCC)</td><td>Kolkata</td></tr><tr><td><strong>3</strong></td><td>South Zone Cultural Centre (SZCC)</td><td>Thanjavur</td></tr><tr><td><strong>4</strong></td><td>West Zone Cultural Centre (WZCC)</td><td>Udaipur</td></tr><tr><td><strong>5</strong></td><td>South Central Zone Cultural Centre (SCZCC)</td><td>Nagpur</td></tr><tr><td><strong>6</strong></td><td>North Central Zone Cultural Centre (NCZCC)</td><td>Prayagraj</td></tr><tr><td><strong>7</strong></td><td>North East Zone Cultural Centre (NEZCC)</td><td>Dimapur</td></tr></tbody></table></figure><h2>Major Schemes and Programmes</h2><p>To achieve their objectives, Zonal Cultural Centres implement various schemes and programmes aimed at supporting artists, preserving traditional knowledge and promoting India's cultural heritage.</p><figure class="table"><table><thead><tr><th>Scheme / Programme</th><th>Purpose and Key Activities</th></tr></thead><tbody><tr><td><strong>Award to Young Talented Artistes</strong></td><td>Recognises and encourages promising young artists for their contribution to traditional and contemporary art forms.</td></tr><tr><td><strong>Guru Shishya Parampara</strong></td><td>Preserves traditional art forms by facilitating training and knowledge transfer from experienced Gurus to deserving disciples.</td></tr><tr><td><strong>Theatre Rejuvenation</strong></td><td>Encourages theatre activities through performances, training programmes, workshops and other theatrical initiatives.</td></tr><tr><td><strong>Research and Documentation</strong></td><td>Supports research, documentation and preservation of rare, traditional and disappearing art forms.</td></tr><tr><td><strong>Shilpgram</strong></td><td>Provides a platform for promoting folk arts, traditional handicrafts, rural artisans and indigenous craftsmanship.</td></tr><tr><td><strong>Octave</strong></td><td>Showcases and promotes the rich cultural heritage, traditions, music and dance of North-Eastern India.</td></tr><tr><td><strong>National Cultural Exchange Programme</strong></td><td>Promotes interaction and cultural exchange among different regions through festivals, exhibitions and artistic performances.</td></tr></tbody></table></figure><h2>Role and Contributions of Zonal Cultural Centres</h2><p>Zonal Cultural Centres provide valuable opportunities for artists, folk performers, traditional artisans and cultural organisations to showcase their talent and creativity at regional, national and international platforms.</p><p>Through cultural festivals, exhibitions, workshops, seminars, training programmes and live performances, these centres help preserve India's traditional knowledge and artistic practices. They also encourage the participation of younger generations in cultural activities and create opportunities for the sustainable development of traditional art forms.</p><p>By bringing together diverse cultural traditions from different parts of the country, ZCCs strengthen mutual understanding, promote national integration and contribute significantly to preserving India's identity as a nation of rich cultural diversity.</p>	1	1	2026-11-27 17:49:49	2026-12-14 17:58:56
42	27	faq	Frequently Asked Questions	<h3>What is Opportunity Hub?</h3><p>Opportunity Hub is a platform of the Ministry of Culture, Government of India, that connects Indian artists, artist groups and cultural institutions with performance opportunities at events, festivals, hotels and government programmes.</p><h3>Who can register?</h3><p>Individual artists, artist groups and organisations / institutes can register. Choose the matching account type on the Register page.</p><h3>Is registration free?</h3><p>Yes. Registering and maintaining a profile on Opportunity Hub is free of charge.</p><h3>How do I complete my profile?</h3><p>After you sign in, open <strong>My Profile</strong> from the top-right menu, fill in your details, art forms, location and work samples, and save.</p><h3>How long does verification take?</h3><p>Your registration is reviewed by the department. You can see the current status (Under review, Verified or Rejected) on your My Profile page.</p><h3>I forgot my password. What should I do?</h3><p>Use the <strong>Forgot Password</strong> link on the login page to reset it with your registered email address.</p><h3>Who do I contact for help?</h3><p>Please see the <a href="/help-centre">Help Centre</a> or the <a href="/contact-us">Contact Us</a> page.</p>	1	\N	2026-11-20 15:16:34	2026-11-20 15:16:34
47	59	sangeet-natak-akademi-sna	Sangeet Natak Akademi (SNA)	<p>Sangeet Natak Akademi, the apex body in the field of performing arts in the country, was set up in 1953 for the preservation and promotion of the vast intangible heritage of India’s diverse culture expressed in forms of music, dance and drama. The management of the Akademi vests in its General Council. The Chairman of the Akademi is appointed by the President of India for a term of five years. The functions of the Akademi are set down in the Akademi’s Memorandum of Association, adopted at its registration as a society on 11 September 1961. The registered office of the Akademi is at Rabindra Bhavan, 35 Feroze Shah Road, New Delhi. Sangeet Natak Akademi is an autonomous body of the Ministry of Culture, Government of India.&nbsp;</p><p>Sangeet Natak Akademi now has three constituent units, two of these being dance-teaching institutions: the Jawaharlal Nehru Manipur Dance Academy (JNMDA) at Imphal, and Kathak Kendra in Delhi. JNMDA has its origin in the Manipur Dance College established by the Government of India in April 1954. Funded by the Akademi since its inception, it became a constituent unit of the Akademi in 1957. Similarly Kathak Kendra is one of the leading teaching institutions in Kathak dance. &nbsp;Located in Delhi, it offers courses at various levels in Kathak dance and in vocal music and Pakhawaj.&nbsp;</p><p>Besides the constituent units, the Akademi presently has five centres:</p><ol><li data-list-item-id="ef2262d18c6175d67ec6b33138a8da26b">Kutiyattam Kendra, Thiruvananthapuram for preserving and promoting the age-old Sanskrit theatre of Kerala, Kutiyattam.</li><li data-list-item-id="e30d0f5804525d7ebf9af0376a3cf3d5f">Sattriya Kendra, Guwahati for promoting the Sattriya traditions of Assam.</li><li data-list-item-id="e10c9b9baf7b9d7d8b539f8c2508bb0e6">North-East Centre, Guwahati for preserving the traditional and folk performing art traditions of north-eastern India.</li><li data-list-item-id="e936f46fa26c898de48e26db7860716a2">North-East Documentation Centre, Agartala for festival and field documentation in the North-east.</li><li data-list-item-id="e65ba19d74b3717252712aa70557099b1">Chhau Kendra, Chandankiyari for promoting the Chhau Dances of eastern India</li></ol><p>The Sangeet Natak Akademi Awards are the highest national recognition conferred on practising artists. The Akademi also confers Fellowships on eminent artists and scholars of music, dance and drama; and has in 2006 instituted annual awards to young artists – the Ustad Bismillah Khan Yuva Puraskar. The Akademi’s archive, comprising audio and video tapes, photographs, and films is one of the largest in the country and is extensively drawn upon for research in the performing arts.</p>	1	1	2026-12-14 18:09:22	2026-12-24 13:03:14
46	58	national-school-of-drama-nsd	National School of Drama (NSD)	<p>The National School of Drama is one of the foremost theatre training institutions in the world and the only one of its kind in India. It was set up by the Sangeet Natak Akademi as one of its constituent units in 1959. In 1975, it became an independent entity and was registered as an autonomous organization under the Societies Registration Act XXI of 1860, fully financed by the Ministry of Culture, Government of India.</p><p>Training in the School is highly intensive and is based on a thorough, comprehensive, carefully planned syllabus which covers every aspect of theatre and in which theory is related to practice. As a part of their training, students are required to produce plays which are then performed before the public.</p>	1	1	2026-12-14 18:08:58	2026-12-22 12:52:01
44	56	centre-for-cultural-resources-and-training-ccrt	Centre for Cultural Resources and Training (CCRT)	<p>Centre for Cultural Resources and Training (CCRT) is a Government of India autonomous organization under the Ministry of Culture, established in 1979. The institution was conceptualized by Smt. Kamaladevi Chattopadhyay and Dr. Kapila Vatsyayan, with the core objective of integrating culture with education and strengthening the cultural fabric of the nation.</p><p>The Centre for Cultural Resources and Training (CCRT) is one of the premier institutions working in the field of linking education with culture. Established in 1979, pioneered by Smt. Kamaladevi Chattopadhyay and Dr. Kapila Vatsyayan, it functions as an autonomous organization under the aegis of Ministry of Culture, Government of India. At the philosophical core of the CCRT lies a commitment to holistic education, encompassing the cognitive, emotional and spiritual development of children. To this end the CCRT conducts education grounded in cultural knowledge and understanding as conducive to clarity, creativity, independence of thought, tolerance and compassion.</p><p>CCRT has been contributing to the strengthening of the foundation of the nation by making education culture based and meaningful. The CCRT has its headquarters in New Delhi and Four Regional Centres at Udaipur in the west, Hyderabad in the south, Guwahati in the north-east and Damoh in Central India to facilitate the widespread dissemination of Indian art and culture. The CCRT revitalizes the education system by creating an understanding and awareness among teachers, students and educational administrators about the plurality of the regional cultures of India and integrating this knowledge with education.</p>	1	1	2026-12-14 18:02:57	2026-12-24 13:00:41
45	57	kalakshetra-foundation	Kalakshetra Foundation	<p>Kalakshetra, as the name suggests, is a centre for artistic endeavour. Founded in 1936 by the vibrant visionary Rukmini Devi Arundale, the Institution stands testimony to her dream of creating a space where the essence of Indian thought would find expression through artistic education. An institution she established with the vision “of imparting to the young the true spirit of Art, devoid of vulgarity and commercialism.” Spread over almost 100 acres by the seashore in Chennai, the Kalakshetra Foundation, as it is known today, is a vital centre for the study and performance of fine arts.</p><p>What dance is in movement, music is in sound, painting is in colour, sculpture and architecture are in form. They are essentially one… the influence of spirit upon matter. The Kalakshetra educational experience is a hallmark of excellence, marked by simplicity, elegance, and formal rigour. Known for its adherence to classicism, students of the Institution learn the nuances of Bharatanatyam, Carnatic music (both vocal and instrumental) and Visual arts with exacting standards in theoretical study and practise. Kalakshetra offers a range of options for the needs of every individual interested in learning music, dance or art, from its schools to its college, to the flexible evening course options.</p>	1	1	2026-12-14 18:07:49	2026-12-24 13:08:31
\.


--
-- Data for Name: countries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.countries (id, country_code, phone_code, name, alpha_2, alpha_3, iso_3166_2, region, sub_region, intermediate_region, region_code, sub_region_code, intermediate_region_code, flag_image, status, type, brics_flag, created_at, updated_at) FROM stdin;
1	4	+93	Afghanistan	AF	AFG	ISO 3166-2:AF	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
2	248	+358	Ãƒâ€¦land Islands	AX	ALA	ISO 3166-2:AX	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
3	8	+355	Albania	AL	ALB	ISO 3166-2:AL	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
4	12	+213	Algeria	DZ	DZA	ISO 3166-2:DZ	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
5	16	+1	American Samoa	AS	ASM	ISO 3166-2:AS	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
6	20	+376	Andorra	AD	AND	ISO 3166-2:AD	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
7	24	+244	Angola	AO	AGO	ISO 3166-2:AO	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
8	660	+1	Anguilla	AI	AIA	ISO 3166-2:AI	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
9	10	\N	Antarctica	AQ	ATA	ISO 3166-2:AQ	\N	\N	\N	\N	\N	\N	\N	0	0	0	2026-10-15 12:10:51	2026-10-28 10:32:14
10	28	+1	Antigua and Barbuda	AG	ATG	ISO 3166-2:AG	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
11	32	+54	Argentina	AR	ARG	ISO 3166-2:AR	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
12	51	+374	Armenia	AM	ARM	ISO 3166-2:AM	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
13	533	+297	Aruba	AW	ABW	ISO 3166-2:AW	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
14	36	+61	Australia	AU	AUS	ISO 3166-2:AU	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
15	40	+43	Austria	AT	AUT	ISO 3166-2:AT	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
16	31	+994	Azerbaijan	AZ	AZE	ISO 3166-2:AZ	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
17	44	+1	Bahamas	BS	BHS	ISO 3166-2:BS	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
18	48	+973	Bahrain	BH	BHR	ISO 3166-2:BH	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
19	50	+880	Bangladesh	BD	BGD	ISO 3166-2:BD	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
20	52	+1	Barbados	BB	BRB	ISO 3166-2:BB	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
21	112	+375	Belarus	BY	BLR	ISO 3166-2:BY	Europe	Eastern Europe	\N	150	151	\N	belarus.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
22	56	+32	Belgium	BE	BEL	ISO 3166-2:BE	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
23	84	+501	Belize	BZ	BLZ	ISO 3166-2:BZ	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
24	204	+229	Benin	BJ	BEN	ISO 3166-2:BJ	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
25	60	+1	Bermuda	BM	BMU	ISO 3166-2:BM	Americas	Northern America	\N	19	21	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
26	64	+975	Bhutan	BT	BTN	ISO 3166-2:BT	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
27	68	+591	Bolivia	BO	BOL	ISO 3166-2:BO	Americas	Latin America and the Caribbean	South America	19	419	5	bolivia.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
28	535	+599	Bonaire, Sint Eustatius and Saba	BQ	BES	ISO 3166-2:BQ	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
29	70	+387	Bosnia and Herzegovina	BA	BIH	ISO 3166-2:BA	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
30	72	+267	Botswana	BW	BWA	ISO 3166-2:BW	Africa	Sub-Saharan Africa	Southern Africa	2	202	18	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
31	74	\N	Bouvet Island	BV	BVT	ISO 3166-2:BV	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-10-28 10:32:14
32	76	+55	Brazil	BR	BRA	ISO 3166-2:BR	Americas	Latin America and the Caribbean	South America	19	419	5	brazil.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
33	86	+246	British Indian Ocean Territory	IO	IOT	ISO 3166-2:IO	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
34	96	+673	Brunei Darussalam	BN	BRN	ISO 3166-2:BN	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
35	100	+359	Bulgaria	BG	BGR	ISO 3166-2:BG	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
36	854	+226	Burkina Faso	BF	BFA	ISO 3166-2:BF	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
37	108	+257	Burundi	BI	BDI	ISO 3166-2:BI	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
38	132	+238	Cabo Verde	CV	CPV	ISO 3166-2:CV	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
39	116	+855	Cambodia	KH	KHM	ISO 3166-2:KH	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
40	120	+237	Cameroon	CM	CMR	ISO 3166-2:CM	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
41	124	+1	Canada	CA	CAN	ISO 3166-2:CA	Americas	Northern America	\N	19	21	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
42	136	+1	Cayman Islands	KY	CYM	ISO 3166-2:KY	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
43	140	+236	Central African Republic	CF	CAF	ISO 3166-2:CF	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
44	148	+235	Chad	TD	TCD	ISO 3166-2:TD	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
45	152	+56	Chile	CL	CHL	ISO 3166-2:CL	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
46	156	+86	China	CN	CHN	ISO 3166-2:CN	Asia	Eastern Asia	\N	142	30	\N	china.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
47	162	+61	Christmas Island	CX	CXR	ISO 3166-2:CX	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
48	166	+61	Cocos (Keeling) Islands	CC	CCK	ISO 3166-2:CC	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
49	170	+57	Colombia	CO	COL	ISO 3166-2:CO	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
50	174	+269	Comoros	KM	COM	ISO 3166-2:KM	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
51	178	+242	Congo	CG	COG	ISO 3166-2:CG	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
52	180	+243	Congo, Democratic Republic of the	CD	COD	ISO 3166-2:CD	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
53	184	+682	Cook Islands	CK	COK	ISO 3166-2:CK	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
54	188	+506	Costa Rica	CR	CRI	ISO 3166-2:CR	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
55	384	+225	CÃ´te d'Ivoire	CI	CIV	ISO 3166-2:CI	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
56	191	+385	Croatia	HR	HRV	ISO 3166-2:HR	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
57	192	+53	Cuba	CU	CUB	ISO 3166-2:CU	Americas	Latin America and the Caribbean	Caribbean	19	419	29	cuba.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
58	531	+599	CuraÃ§ao	CW	CUW	ISO 3166-2:CW	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
59	196	+357	Cyprus	CY	CYP	ISO 3166-2:CY	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
60	203	+420	Czechia	CZ	CZE	ISO 3166-2:CZ	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
61	208	+45	Denmark	DK	DNK	ISO 3166-2:DK	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
62	262	+253	Djibouti	DJ	DJI	ISO 3166-2:DJ	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
63	212	+1	Dominica	DM	DMA	ISO 3166-2:DM	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
64	214	+1	Dominican Republic	DO	DOM	ISO 3166-2:DO	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
65	218	+593	Ecuador	EC	ECU	ISO 3166-2:EC	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
66	818	+20	Egypt	EG	EGY	ISO 3166-2:EG	Africa	Northern Africa	\N	2	15	\N	egypt.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
67	222	+503	El Salvador	SV	SLV	ISO 3166-2:SV	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
68	226	+240	Equatorial Guinea	GQ	GNQ	ISO 3166-2:GQ	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
69	232	+291	Eritrea	ER	ERI	ISO 3166-2:ER	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
70	233	+372	Estonia	EE	EST	ISO 3166-2:EE	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
71	748	+268	Eswatini	SZ	SWZ	ISO 3166-2:SZ	Africa	Sub-Saharan Africa	Southern Africa	2	202	18	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
72	231	+251	Ethiopia	ET	ETH	ISO 3166-2:ET	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	ethiopia.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
73	238	+500	Falkland Islands (Malvinas)	FK	FLK	ISO 3166-2:FK	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
74	234	+298	Faroe Islands	FO	FRO	ISO 3166-2:FO	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
75	242	+679	Fiji	FJ	FJI	ISO 3166-2:FJ	Oceania	Melanesia	\N	9	54	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
76	246	+358	Finland	FI	FIN	ISO 3166-2:FI	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
77	250	+33	France	FR	FRA	ISO 3166-2:FR	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
78	254	+594	French Guiana	GF	GUF	ISO 3166-2:GF	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
79	258	+689	French Polynesia	PF	PYF	ISO 3166-2:PF	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
80	260	\N	French Southern Territories	TF	ATF	ISO 3166-2:TF	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-10-28 10:32:14
81	266	+241	Gabon	GA	GAB	ISO 3166-2:GA	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
82	270	+220	Gambia	GM	GMB	ISO 3166-2:GM	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
83	268	+995	Georgia	GE	GEO	ISO 3166-2:GE	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
84	276	+49	Germany	DE	DEU	ISO 3166-2:DE	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
85	288	+233	Ghana	GH	GHA	ISO 3166-2:GH	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
86	292	+350	Gibraltar	GI	GIB	ISO 3166-2:GI	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
87	300	+30	Greece	GR	GRC	ISO 3166-2:GR	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
88	304	+299	Greenland	GL	GRL	ISO 3166-2:GL	Americas	Northern America	\N	19	21	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
89	308	+1	Grenada	GD	GRD	ISO 3166-2:GD	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
90	312	+590	Guadeloupe	GP	GLP	ISO 3166-2:GP	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
91	316	+1	Guam	GU	GUM	ISO 3166-2:GU	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
92	320	+502	Guatemala	GT	GTM	ISO 3166-2:GT	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
93	831	+44	Guernsey	GG	GGY	ISO 3166-2:GG	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
94	324	+224	Guinea	GN	GIN	ISO 3166-2:GN	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
95	624	+245	Guinea-Bissau	GW	GNB	ISO 3166-2:GW	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
96	328	+592	Guyana	GY	GUY	ISO 3166-2:GY	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
97	332	+509	Haiti	HT	HTI	ISO 3166-2:HT	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
98	334	\N	Heard Island and McDonald Islands	HM	HMD	ISO 3166-2:HM	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-10-28 10:32:14
99	336	+39	Holy See	VA	VAT	ISO 3166-2:VA	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
153	104	+95	Myanmar	MM	MMR	ISO 3166-2:MM	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
100	340	+504	Honduras	HN	HND	ISO 3166-2:HN	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
101	344	+852	Hong Kong	HK	HKG	ISO 3166-2:HK	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
102	348	+36	Hungary	HU	HUN	ISO 3166-2:HU	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
103	352	+354	Iceland	IS	ISL	ISO 3166-2:IS	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
104	356	+91	India	IN	IND	ISO 3166-2:IN	Asia	Southern Asia	\N	142	34	\N	india.jpg	1	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
105	360	+62	Indonesia	ID	IDN	ISO 3166-2:ID	Asia	South-eastern Asia	\N	142	35	\N	indonesia.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
106	364	+98	Iran	IR	IRN	ISO 3166-2:IR	Asia	Southern Asia	\N	142	34	\N	iran.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
107	368	+964	Iraq	IQ	IRQ	ISO 3166-2:IQ	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
108	372	+353	Ireland	IE	IRL	ISO 3166-2:IE	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
109	833	+44	Isle of Man	IM	IMN	ISO 3166-2:IM	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
110	376	+972	Israel	IL	ISR	ISO 3166-2:IL	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
111	380	+39	Italy	IT	ITA	ISO 3166-2:IT	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
112	388	+1	Jamaica	JM	JAM	ISO 3166-2:JM	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
113	392	+81	Japan	JP	JPN	ISO 3166-2:JP	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
114	832	+44	Jersey	JE	JEY	ISO 3166-2:JE	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
115	400	+962	Jordan	JO	JOR	ISO 3166-2:JO	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
116	398	+7	Kazakhstan	KZ	KAZ	ISO 3166-2:KZ	Asia	Central Asia	\N	142	143	\N	kazakhstan.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
117	404	+254	Kenya	KE	KEN	ISO 3166-2:KE	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
118	296	+686	Kiribati	KI	KIR	ISO 3166-2:KI	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
119	408	+850	Korea, Democratic People's Republic of	KP	PRK	ISO 3166-2:KP	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
120	410	+82	Korea, Republic of	KR	KOR	ISO 3166-2:KR	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
121	414	+965	Kuwait	KW	KWT	ISO 3166-2:KW	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
122	417	+996	Kyrgyzstan	KG	KGZ	ISO 3166-2:KG	Asia	Central Asia	\N	142	143	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
123	418	+856	Lao People's Democratic Republic	LA	LAO	ISO 3166-2:LA	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
124	428	+371	Latvia	LV	LVA	ISO 3166-2:LV	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
125	422	+961	Lebanon	LB	LBN	ISO 3166-2:LB	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
126	426	+266	Lesotho	LS	LSO	ISO 3166-2:LS	Africa	Sub-Saharan Africa	Southern Africa	2	202	18	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
127	430	+231	Liberia	LR	LBR	ISO 3166-2:LR	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
128	434	+218	Libya	LY	LBY	ISO 3166-2:LY	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
129	438	+423	Liechtenstein	LI	LIE	ISO 3166-2:LI	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
130	440	+370	Lithuania	LT	LTU	ISO 3166-2:LT	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
131	442	+352	Luxembourg	LU	LUX	ISO 3166-2:LU	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
132	446	+853	Macao	MO	MAC	ISO 3166-2:MO	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
133	450	+261	Madagascar	MG	MDG	ISO 3166-2:MG	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
134	454	+265	Malawi	MW	MWI	ISO 3166-2:MW	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
135	458	+60	Malaysia	MY	MYS	ISO 3166-2:MY	Asia	South-eastern Asia	\N	142	35	\N	malaysia.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
136	462	+960	Maldives	MV	MDV	ISO 3166-2:MV	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
137	466	+223	Mali	ML	MLI	ISO 3166-2:ML	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
138	470	+356	Malta	MT	MLT	ISO 3166-2:MT	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
139	584	+692	Marshall Islands	MH	MHL	ISO 3166-2:MH	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
140	474	+596	Martinique	MQ	MTQ	ISO 3166-2:MQ	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
141	478	+222	Mauritania	MR	MRT	ISO 3166-2:MR	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
142	480	+230	Mauritius	MU	MUS	ISO 3166-2:MU	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
143	175	+262	Mayotte	YT	MYT	ISO 3166-2:YT	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
144	484	+52	Mexico	MX	MEX	ISO 3166-2:MX	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
145	583	+691	Micronesia, Federated States of	FM	FSM	ISO 3166-2:FM	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
146	498	+373	Moldova, Republic of	MD	MDA	ISO 3166-2:MD	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
147	492	+377	Monaco	MC	MCO	ISO 3166-2:MC	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
148	496	+976	Mongolia	MN	MNG	ISO 3166-2:MN	Asia	Eastern Asia	\N	142	30	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
149	499	+382	Montenegro	ME	MNE	ISO 3166-2:ME	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
150	500	+1	Montserrat	MS	MSR	ISO 3166-2:MS	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
151	504	+212	Morocco	MA	MAR	ISO 3166-2:MA	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
152	508	+258	Mozambique	MZ	MOZ	ISO 3166-2:MZ	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
154	516	+264	Namibia	\N	NAM	ISO 3166-2:NA	Africa	Sub-Saharan Africa	Southern Africa	2	202	18	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
155	520	+674	Nauru	NR	NRU	ISO 3166-2:NR	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
156	524	+977	Nepal	NP	NPL	ISO 3166-2:NP	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
157	528	+31	Netherlands, Kingdom of the	NL	NLD	ISO 3166-2:NL	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
158	540	+687	New Caledonia	NC	NCL	ISO 3166-2:NC	Oceania	Melanesia	\N	9	54	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
159	554	+64	New Zealand	NZ	NZL	ISO 3166-2:NZ	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
160	558	+505	Nicaragua	NI	NIC	ISO 3166-2:NI	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
161	562	+227	Niger	NE	NER	ISO 3166-2:NE	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
162	566	+234	Nigeria	NG	NGA	ISO 3166-2:NG	Africa	Sub-Saharan Africa	Western Africa	2	202	11	nigeria.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
163	570	+683	Niue	NU	NIU	ISO 3166-2:NU	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
164	574	+672	Norfolk Island	NF	NFK	ISO 3166-2:NF	Oceania	Australia and New Zealand	\N	9	53	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
165	807	+389	North Macedonia	MK	MKD	ISO 3166-2:MK	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
166	580	+1	Northern Mariana Islands	MP	MNP	ISO 3166-2:MP	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
167	578	+47	Norway	NO	NOR	ISO 3166-2:NO	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
168	512	+968	Oman	OM	OMN	ISO 3166-2:OM	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
169	586	+92	Pakistan	PK	PAK	ISO 3166-2:PK	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
170	585	+680	Palau	PW	PLW	ISO 3166-2:PW	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
171	275	+970	Palestine, State of	PS	PSE	ISO 3166-2:PS	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
172	591	+507	Panama	PA	PAN	ISO 3166-2:PA	Americas	Latin America and the Caribbean	Central America	19	419	13	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
173	598	+675	Papua New Guinea	PG	PNG	ISO 3166-2:PG	Oceania	Melanesia	\N	9	54	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
174	600	+595	Paraguay	PY	PRY	ISO 3166-2:PY	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
175	604	+51	Peru	PE	PER	ISO 3166-2:PE	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
176	608	+63	Philippines	PH	PHL	ISO 3166-2:PH	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
177	612	+64	Pitcairn	PN	PCN	ISO 3166-2:PN	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
178	616	+48	Poland	PL	POL	ISO 3166-2:PL	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
179	620	+351	Portugal	PT	PRT	ISO 3166-2:PT	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
180	630	+1	Puerto Rico	PR	PRI	ISO 3166-2:PR	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
181	634	+974	Qatar	QA	QAT	ISO 3166-2:QA	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
182	638	+262	RÃ©union	RE	REU	ISO 3166-2:RE	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
183	642	+40	Romania	RO	ROU	ISO 3166-2:RO	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
184	643	+7	Russia	RU	RUS	ISO 3166-2:RU	Europe	Eastern Europe	\N	150	151	\N	russia.png	1	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
185	646	+250	Rwanda	RW	RWA	ISO 3166-2:RW	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
186	652	+590	Saint BarthÃ©lemy	BL	BLM	ISO 3166-2:BL	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
187	654	+290	Saint Helena, Ascension and Tristan da Cunha	SH	SHN	ISO 3166-2:SH	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
188	659	+1	Saint Kitts and Nevis	KN	KNA	ISO 3166-2:KN	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
189	662	+1	Saint Lucia	LC	LCA	ISO 3166-2:LC	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
190	663	+590	Saint Martin (French part)	MF	MAF	ISO 3166-2:MF	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
191	666	+508	Saint Pierre and Miquelon	PM	SPM	ISO 3166-2:PM	Americas	Northern America	\N	19	21	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
192	670	+1	Saint Vincent and the Grenadines	VC	VCT	ISO 3166-2:VC	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
193	882	+685	Samoa	WS	WSM	ISO 3166-2:WS	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
194	674	+378	San Marino	SM	SMR	ISO 3166-2:SM	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
195	678	+239	Sao Tome and Principe	ST	STP	ISO 3166-2:ST	Africa	Sub-Saharan Africa	Middle Africa	2	202	17	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
196	682	+966	Saudi Arabia	SA	SAU	ISO 3166-2:SA	Asia	Western Asia	\N	142	145	\N	saudi-arabia.png	0	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
197	686	+221	Senegal	SN	SEN	ISO 3166-2:SN	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
198	688	+381	Serbia	RS	SRB	ISO 3166-2:RS	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
199	690	+248	Seychelles	SC	SYC	ISO 3166-2:SC	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
200	694	+232	Sierra Leone	SL	SLE	ISO 3166-2:SL	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
201	702	+65	Singapore	SG	SGP	ISO 3166-2:SG	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
202	534	+1	Sint Maarten (Dutch part)	SX	SXM	ISO 3166-2:SX	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
203	703	+421	Slovakia	SK	SVK	ISO 3166-2:SK	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
204	705	+386	Slovenia	SI	SVN	ISO 3166-2:SI	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
205	90	+677	Solomon Islands	SB	SLB	ISO 3166-2:SB	Oceania	Melanesia	\N	9	54	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
206	706	+252	Somalia	SO	SOM	ISO 3166-2:SO	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
207	710	+27	South Africa	ZA	ZAF	ISO 3166-2:ZA	Africa	Sub-Saharan Africa	Southern Africa	2	202	18	south-Africa.png	1	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
208	239	\N	South Georgia and the South Sandwich Islands	GS	SGS	ISO 3166-2:GS	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-10-28 10:32:14
209	728	+211	South Sudan	SS	SSD	ISO 3166-2:SS	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
210	724	+34	Spain	ES	ESP	ISO 3166-2:ES	Europe	Southern Europe	\N	150	39	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
211	144	+94	Sri Lanka	LK	LKA	ISO 3166-2:LK	Asia	Southern Asia	\N	142	34	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
212	729	+249	Sudan	SD	SDN	ISO 3166-2:SD	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
213	740	+597	Suriname	SR	SUR	ISO 3166-2:SR	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
214	744	+47	Svalbard and Jan Mayen	SJ	SJM	ISO 3166-2:SJ	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
215	752	+46	Sweden	SE	SWE	ISO 3166-2:SE	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
216	756	+41	Switzerland	CH	CHE	ISO 3166-2:CH	Europe	Western Europe	\N	150	155	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
217	760	+963	Syrian Arab Republic	SY	SYR	ISO 3166-2:SY	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
218	158	+886	Taiwan, Province of China	TW	TWN	ISO 3166-2:TW	\N	\N	\N	\N	\N	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
219	762	+992	Tajikistan	TJ	TJK	ISO 3166-2:TJ	Asia	Central Asia	\N	142	143	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
220	834	+255	Tanzania, United Republic of	TZ	TZA	ISO 3166-2:TZ	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
221	764	+66	Thailand	TH	THA	ISO 3166-2:TH	Asia	South-eastern Asia	\N	142	35	\N	thailand.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
222	626	+670	Timor-Leste	TL	TLS	ISO 3166-2:TL	Asia	South-eastern Asia	\N	142	35	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
223	768	+228	Togo	TG	TGO	ISO 3166-2:TG	Africa	Sub-Saharan Africa	Western Africa	2	202	11	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
224	772	+690	Tokelau	TK	TKL	ISO 3166-2:TK	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
225	776	+676	Tonga	TO	TON	ISO 3166-2:TO	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
226	780	+1	Trinidad and Tobago	TT	TTO	ISO 3166-2:TT	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
227	788	+216	Tunisia	TN	TUN	ISO 3166-2:TN	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
228	792	+90	TÃ¼rkiye	TR	TUR	ISO 3166-2:TR	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
229	795	+993	Turkmenistan	TM	TKM	ISO 3166-2:TM	Asia	Central Asia	\N	142	143	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
230	796	+1	Turks and Caicos Islands	TC	TCA	ISO 3166-2:TC	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
231	798	+688	Tuvalu	TV	TUV	ISO 3166-2:TV	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
232	800	+256	Uganda	UG	UGA	ISO 3166-2:UG	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	uganda.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
233	804	+380	Ukraine	UA	UKR	ISO 3166-2:UA	Europe	Eastern Europe	\N	150	151	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
234	784	+971	United Arab Emirates	AE	ARE	ISO 3166-2:AE	Asia	Western Asia	\N	142	145	\N	uae.png	1	1	1	2026-10-15 12:10:51	2026-11-09 11:47:10
235	826	+44	United Kingdom of Great Britain and Northern Ireland	GB	GBR	ISO 3166-2:GB	Europe	Northern Europe	\N	150	154	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
236	840	+1	United States of America	US	USA	ISO 3166-2:US	Americas	Northern America	\N	19	21	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
237	581	+1	United States Minor Outlying Islands	UM	UMI	ISO 3166-2:UM	Oceania	Micronesia	\N	9	57	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
238	858	+598	Uruguay	UY	URY	ISO 3166-2:UY	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
239	860	+998	Uzbekistan	UZ	UZB	ISO 3166-2:UZ	Asia	Central Asia	\N	142	143	\N	uzbekistan.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
240	548	+678	Vanuatu	VU	VUT	ISO 3166-2:VU	Oceania	Melanesia	\N	9	54	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
241	862	+58	Venezuela, Bolivarian Republic of	VE	VEN	ISO 3166-2:VE	Americas	Latin America and the Caribbean	South America	19	419	5	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
242	704	+84	Vietnam	VN	VNM	ISO 3166-2:VN	Asia	South-eastern Asia	\N	142	35	\N	vietnam.png	0	2	1	2026-10-15 12:10:51	2026-11-09 11:47:10
243	92	+1	Virgin Islands (British)	VG	VGB	ISO 3166-2:VG	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
244	850	+1	Virgin Islands (U.S.)	VI	VIR	ISO 3166-2:VI	Americas	Latin America and the Caribbean	Caribbean	19	419	29	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
245	876	+681	Wallis and Futuna	WF	WLF	ISO 3166-2:WF	Oceania	Polynesia	\N	9	61	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
246	732	+212	Western Sahara	EH	ESH	ISO 3166-2:EH	Africa	Northern Africa	\N	2	15	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
247	887	+967	Yemen	YE	YEM	ISO 3166-2:YE	Asia	Western Asia	\N	142	145	\N	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
248	894	+260	Zambia	ZM	ZMB	ISO 3166-2:ZM	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
249	716	+263	Zimbabwe	ZW	ZWE	ISO 3166-2:ZW	Africa	Sub-Saharan Africa	Eastern Africa	2	202	14	\N	0	0	0	2026-10-15 12:10:51	2026-11-09 11:47:10
\.


--
-- Data for Name: data_requests; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.data_requests (id, user_id, role, type, fields, details, status, resolution, resolved_by, resolved_at, ip_address, user_agent, created_at, updated_at) FROM stdin;
10	145	5	erasure	\N	\N	withdrawn	\N	\N	2026-12-23 13:01:22	::1	node	2026-12-23 12:55:32	2026-12-23 13:01:22
\.


--
-- Data for Name: districts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.districts (id, "StateCode", "StateName", "DistrictCode", "DistrictName_copy", "CreatedBy", "CreatedOn", "DistrictName") FROM stdin;
1	1	JAMMU AND KASHMIR	1	ANANTNAG	Administrator	2020-09-16 07:30:05	Anantnag
2	1	JAMMU AND KASHMIR	2	BUDGAM	Administrator	2020-09-16 07:30:05	Budgam
3	1	JAMMU AND KASHMIR	3	BARAMULLA	Administrator	2020-09-16 07:30:05	Baramulla
4	1	JAMMU AND KASHMIR	4	DODA	Administrator	2020-09-16 07:30:05	Doda
5	1	JAMMU AND KASHMIR	5	JAMMU	Administrator	2020-09-16 07:30:05	Jammu
6	1	JAMMU AND KASHMIR	7	KATHUA	Administrator	2020-09-16 07:30:05	Kathua
7	1	JAMMU AND KASHMIR	8	KUPWARA	Administrator	2020-09-16 07:30:05	Kupwara
8	1	JAMMU AND KASHMIR	10	POONCH	Administrator	2020-09-16 07:30:05	Poonch
9	1	JAMMU AND KASHMIR	11	PULWAMA	Administrator	2020-09-16 07:30:05	Pulwama
10	1	JAMMU AND KASHMIR	12	RAJOURI	Administrator	2020-09-16 07:30:05	Rajouri
11	1	JAMMU AND KASHMIR	13	SRINAGAR	Administrator	2020-09-16 07:30:05	Srinagar
12	1	JAMMU AND KASHMIR	14	UDHAMPUR	Administrator	2020-09-16 07:30:05	Udhampur
13	1	JAMMU AND KASHMIR	620	KISHTWAR	Administrator	2020-09-16 07:30:05	Kishtwar
14	1	JAMMU AND KASHMIR	621	RAMBAN	Administrator	2020-09-16 07:30:05	Ramban
15	1	JAMMU AND KASHMIR	622	KULGAM	Administrator	2020-09-16 07:30:05	Kulgam
16	1	JAMMU AND KASHMIR	623	BANDIPORA	Administrator	2020-09-16 07:30:05	Bandipora
17	1	JAMMU AND KASHMIR	624	SAMBA	Administrator	2020-09-16 07:30:05	Samba
18	1	JAMMU AND KASHMIR	625	SHOPIAN	Administrator	2020-09-16 07:30:05	Shopian
19	1	JAMMU AND KASHMIR	626	GANDERBAL	Administrator	2020-09-16 07:30:05	Ganderbal
20	1	JAMMU AND KASHMIR	627	REASI	Administrator	2020-09-16 07:30:05	Reasi
21	2	HIMACHAL PRADESH	15	BILASPUR	Administrator	2020-09-16 07:30:05	Bilaspur
22	2	HIMACHAL PRADESH	16	CHAMBA	Administrator	2020-09-16 07:30:05	Chamba
23	2	HIMACHAL PRADESH	17	HAMIRPUR	Administrator	2020-09-16 07:30:05	Hamirpur
24	2	HIMACHAL PRADESH	18	KANGRA	Administrator	2020-09-16 07:30:05	Kangra
25	2	HIMACHAL PRADESH	19	KINNAUR	Administrator	2020-09-16 07:30:05	Kinnaur
26	2	HIMACHAL PRADESH	20	KULLU	Administrator	2020-09-16 07:30:05	Kullu
27	2	HIMACHAL PRADESH	21	LAHUL AND SPITI	Administrator	2020-09-16 07:30:05	Lahaul And Spiti
28	2	HIMACHAL PRADESH	22	MANDI	Administrator	2020-09-16 07:30:05	Mandi
29	2	HIMACHAL PRADESH	23	SHIMLA	Administrator	2020-09-16 07:30:05	Shimla
30	2	HIMACHAL PRADESH	24	SIRMAUR	Administrator	2020-09-16 07:30:05	Sirmaur
31	2	HIMACHAL PRADESH	25	SOLAN	Administrator	2020-09-16 07:30:05	Solan
32	2	HIMACHAL PRADESH	26	UNA	Administrator	2020-09-16 07:30:05	Una
33	3	PUNJAB	27	AMRITSAR	Administrator	2020-09-16 07:30:05	Amritsar
34	3	PUNJAB	28	BATHINDA	Administrator	2020-09-16 07:30:05	Bathinda
35	3	PUNJAB	29	FARIDKOT	Administrator	2020-09-16 07:30:05	Faridkot
36	3	PUNJAB	30	FATEHGARH SAHIB	Administrator	2020-09-16 07:30:05	Fatehgarh Sahib
37	3	PUNJAB	31	FIROZEPUR	Administrator	2020-09-16 07:30:05	Ferozepur
38	3	PUNJAB	32	GURDASPUR	Administrator	2020-09-16 07:30:05	Gurdaspur
39	3	PUNJAB	33	HOSHIARPUR	Administrator	2020-09-16 07:30:05	Hoshiarpur
40	3	PUNJAB	34	JALANDHAR	Administrator	2020-09-16 07:30:05	Jalandhar
41	3	PUNJAB	35	KAPURTHALA	Administrator	2020-09-16 07:30:05	Kapurthala
42	3	PUNJAB	36	LUDHIANA	Administrator	2020-09-16 07:30:05	Ludhiana
43	3	PUNJAB	37	MANSA	Administrator	2020-09-16 07:30:05	Mansa
44	3	PUNJAB	38	MOGA	Administrator	2020-09-16 07:30:05	Moga
45	3	PUNJAB	39	SRI MUKTSAR SAHIB	Administrator	2020-09-16 07:30:05	Sri Muktsar Sahib
46	3	PUNJAB	40	SHAHID BHAGAT SINGH NAGAR	Administrator	2020-09-16 07:30:05	Shahid Bhagat Singh Nagar
47	3	PUNJAB	41	PATIALA	Administrator	2020-09-16 07:30:05	Patiala
48	3	PUNJAB	42	RUPNAGAR	Administrator	2020-09-16 07:30:05	Rupnagar
49	3	PUNJAB	43	SANGRUR	Administrator	2020-09-16 07:30:05	Sangrur
50	3	PUNJAB	605	BARNALA	Administrator	2020-09-16 07:30:05	Barnala
51	3	PUNJAB	608	S.A.S NAGAR	Administrator	2020-09-16 07:30:05	S.A.S Nagar
52	3	PUNJAB	609	TARN TARAN	Administrator	2020-09-16 07:30:05	Tarn Taran
53	3	PUNJAB	651	FAZILKA	Administrator	2020-09-16 07:30:05	Fazilka
54	3	PUNJAB	662	PATHANKOT	Administrator	2020-09-16 07:30:05	Pathankot
55	4	CHANDIGARH	44	CHANDIGARH	Administrator	2020-09-16 07:30:05	Chandigarh
56	5	UTTARAKHAND	45	ALMORA	Administrator	2020-09-16 07:30:05	Almora
57	5	UTTARAKHAND	46	BAGESHWAR	Administrator	2020-09-16 07:30:05	Bageshwar
58	5	UTTARAKHAND	47	CHAMOLI	Administrator	2020-09-16 07:30:05	Chamoli
59	5	UTTARAKHAND	48	CHAMPAWAT	Administrator	2020-09-16 07:30:05	Champawat
60	5	UTTARAKHAND	49	DEHRADUN	Administrator	2020-09-16 07:30:05	Dehradun
61	5	UTTARAKHAND	50	HARIDWAR	Administrator	2020-09-16 07:30:05	Haridwar
62	5	UTTARAKHAND	51	NAINITAL	Administrator	2020-09-16 07:30:05	Nainital
63	5	UTTARAKHAND	52	PAURI GARHWAL	Administrator	2020-09-16 07:30:05	Pauri Garhwal
64	5	UTTARAKHAND	53	PITHORAGARH	Administrator	2020-09-16 07:30:05	Pithoragarh
65	5	UTTARAKHAND	54	RUDRA PRAYAG	Administrator	2020-09-16 07:30:05	Rudra Prayag
66	5	UTTARAKHAND	55	TEHRI GARHWAL	Administrator	2020-09-16 07:30:05	Tehri Garhwal
67	5	UTTARAKHAND	56	UDAM SINGH NAGAR	Administrator	2020-09-16 07:30:05	Udam Singh Nagar
68	5	UTTARAKHAND	57	UTTAR KASHI	Administrator	2020-09-16 07:30:05	Uttar Kashi
69	6	HARYANA	58	AMBALA	Administrator	2020-09-16 07:30:05	Ambala
70	6	HARYANA	59	BHIWANI	Administrator	2020-09-16 07:30:05	Bhiwani
71	6	HARYANA	60	FARIDABAD	Administrator	2020-09-16 07:30:05	Faridabad
72	6	HARYANA	61	FATEHABAD	Administrator	2020-09-16 07:30:05	Fatehabad
73	6	HARYANA	62	GURUGRAM	Administrator	2020-09-16 07:30:05	Gurugram
74	6	HARYANA	63	HISAR	Administrator	2020-09-16 07:30:05	Hisar
75	6	HARYANA	64	JHAJJAR	Administrator	2020-09-16 07:30:05	Jhajjar
76	6	HARYANA	65	JIND	Administrator	2020-09-16 07:30:05	Jind
77	6	HARYANA	66	KAITHAL	Administrator	2020-09-16 07:30:05	Kaithal
78	6	HARYANA	67	KARNAL	Administrator	2020-09-16 07:30:05	Karnal
79	6	HARYANA	68	KURUKSHETRA	Administrator	2020-09-16 07:30:05	Kurukshetra
80	6	HARYANA	69	MAHENDRAGARH	Administrator	2020-09-16 07:30:05	Mahendragarh
81	6	HARYANA	70	PANCHKULA	Administrator	2020-09-16 07:30:05	Panchkula
82	6	HARYANA	71	PANIPAT	Administrator	2020-09-16 07:30:05	Panipat
83	6	HARYANA	72	REWARI	Administrator	2020-09-16 07:30:05	Rewari
84	6	HARYANA	73	ROHTAK	Administrator	2020-09-16 07:30:05	Rohtak
85	6	HARYANA	74	SIRSA	Administrator	2020-09-16 07:30:05	Sirsa
86	6	HARYANA	75	SONIPAT	Administrator	2020-09-16 07:30:05	Sonipat
87	6	HARYANA	76	YAMUNANAGAR	Administrator	2020-09-16 07:30:05	Yamunanagar
88	6	HARYANA	604	NUH	Administrator	2020-09-16 07:30:05	Nuh
89	6	HARYANA	619	PALWAL	Administrator	2020-09-16 07:30:05	Palwal
90	6	HARYANA	701	CHARKI DADRI	Administrator	2020-09-16 07:30:05	Charki Dadri
91	7	DELHI	77	CENTRAL	Administrator	2020-09-16 07:30:05	Central
92	7	DELHI	78	EAST	Administrator	2020-09-16 07:30:05	East
93	7	DELHI	79	NEW DELHI	Administrator	2020-09-16 07:30:05	New Delhi
94	7	DELHI	80	NORTH	Administrator	2020-09-16 07:30:05	North
95	7	DELHI	81	NORTH EAST	Administrator	2020-09-16 07:30:05	North East
96	7	DELHI	82	NORTH WEST	Administrator	2020-09-16 07:30:05	North West
97	7	DELHI	83	SOUTH	Administrator	2020-09-16 07:30:05	South
98	7	DELHI	84	SOUTH WEST	Administrator	2020-09-16 07:30:05	South West
99	7	DELHI	85	WEST	Administrator	2020-09-16 07:30:05	West
100	7	DELHI	670	SOUTH EAST	Administrator	2020-09-16 07:30:05	South East
101	7	DELHI	671	SHAHDARA	Administrator	2020-09-16 07:30:05	Shahdara
102	8	RAJASTHAN	86	AJMER	Administrator	2020-09-16 07:30:05	Ajmer
103	8	RAJASTHAN	87	ALWAR	Administrator	2020-09-16 07:30:05	Alwar
104	8	RAJASTHAN	88	BANSWARA	Administrator	2020-09-16 07:30:05	Banswara
105	8	RAJASTHAN	89	BARAN	Administrator	2020-09-16 07:30:05	Baran
106	8	RAJASTHAN	90	BARMER	Administrator	2020-09-16 07:30:05	Barmer
107	8	RAJASTHAN	91	BHARATPUR	Administrator	2020-09-16 07:30:05	Bharatpur
108	8	RAJASTHAN	92	BHILWARA	Administrator	2020-09-16 07:30:05	Bhilwara
109	8	RAJASTHAN	93	BIKANER	Administrator	2020-09-16 07:30:05	Bikaner
110	8	RAJASTHAN	94	BUNDI	Administrator	2020-09-16 07:30:05	Bundi
111	8	RAJASTHAN	95	CHITTORGARH	Administrator	2020-09-16 07:30:05	Chittorgarh
112	8	RAJASTHAN	96	CHURU	Administrator	2020-09-16 07:30:05	Churu
113	8	RAJASTHAN	97	DAUSA	Administrator	2020-09-16 07:30:05	Dausa
114	8	RAJASTHAN	98	DHOLPUR	Administrator	2020-09-16 07:30:05	Dholpur
115	8	RAJASTHAN	99	DUNGARPUR	Administrator	2020-09-16 07:30:05	Dungarpur
116	8	RAJASTHAN	100	GANGANAGAR	Administrator	2020-09-16 07:30:05	Ganganagar
117	8	RAJASTHAN	101	HANUMANGARH	Administrator	2020-09-16 07:30:05	Hanumangarh
118	8	RAJASTHAN	102	JAIPUR	Administrator	2020-09-16 07:30:05	Jaipur
119	8	RAJASTHAN	103	JAISALMER	Administrator	2020-09-16 07:30:05	Jaisalmer
120	8	RAJASTHAN	104	JALORE	Administrator	2020-09-16 07:30:05	Jalore
121	8	RAJASTHAN	105	JHALAWAR	Administrator	2020-09-16 07:30:05	Jhalawar
122	8	RAJASTHAN	106	JHUNJHUNU	Administrator	2020-09-16 07:30:05	Jhunjhunu
123	8	RAJASTHAN	107	JODHPUR	Administrator	2020-09-16 07:30:05	Jodhpur
124	8	RAJASTHAN	108	KARAULI	Administrator	2020-09-16 07:30:05	Karauli
125	8	RAJASTHAN	109	KOTA	Administrator	2020-09-16 07:30:05	Kota
126	8	RAJASTHAN	110	NAGAUR	Administrator	2020-09-16 07:30:05	Nagaur
127	8	RAJASTHAN	111	PALI	Administrator	2020-09-16 07:30:05	Pali
128	8	RAJASTHAN	112	RAJSAMAND	Administrator	2020-09-16 07:30:05	Rajsamand
129	8	RAJASTHAN	113	SAWAI MADHOPUR	Administrator	2020-09-16 07:30:05	Sawai Madhopur
130	8	RAJASTHAN	114	SIKAR	Administrator	2020-09-16 07:30:05	Sikar
131	8	RAJASTHAN	115	SIROHI	Administrator	2020-09-16 07:30:05	Sirohi
132	8	RAJASTHAN	116	TONK	Administrator	2020-09-16 07:30:05	Tonk
133	8	RAJASTHAN	117	UDAIPUR	Administrator	2020-09-16 07:30:05	Udaipur
134	8	RAJASTHAN	629	PRATAPGARH	Administrator	2020-09-16 07:30:05	Pratapgarh
135	9	UTTAR PRADESH	118	AGRA	Administrator	2020-09-16 07:30:05	Agra
136	9	UTTAR PRADESH	119	ALIGARH	Administrator	2020-09-16 07:30:05	Aligarh
137	9	UTTAR PRADESH	120	PRAYAGRAJ	Administrator	2020-09-16 07:30:05	Prayagraj
138	9	UTTAR PRADESH	121	AMBEDKAR NAGAR	Administrator	2020-09-16 07:30:05	Ambedkar Nagar
139	9	UTTAR PRADESH	122	AURAIYA	Administrator	2020-09-16 07:30:05	Auraiya
140	9	UTTAR PRADESH	123	AZAMGARH	Administrator	2020-09-16 07:30:05	Azamgarh
141	9	UTTAR PRADESH	124	BAGHPAT	Administrator	2020-09-16 07:30:05	Baghpat
142	9	UTTAR PRADESH	125	BAHRAICH	Administrator	2020-09-16 07:30:05	Bahraich
143	9	UTTAR PRADESH	126	BALLIA	Administrator	2020-09-16 07:30:05	Ballia
144	9	UTTAR PRADESH	127	BALRAMPUR	Administrator	2020-09-16 07:30:05	Balrampur
145	9	UTTAR PRADESH	128	BANDA	Administrator	2020-09-16 07:30:05	Banda
146	9	UTTAR PRADESH	129	BARABANKI	Administrator	2020-09-16 07:30:05	Bara Banki
147	9	UTTAR PRADESH	130	BAREILLY	Administrator	2020-09-16 07:30:05	Bareilly
148	9	UTTAR PRADESH	131	BASTI	Administrator	2020-09-16 07:30:05	Basti
149	9	UTTAR PRADESH	132	BIJNOR	Administrator	2020-09-16 07:30:05	Bijnor
150	9	UTTAR PRADESH	133	BUDAUN	Administrator	2020-09-16 07:30:05	Budaun
151	9	UTTAR PRADESH	134	BULANDSHAHR	Administrator	2020-09-16 07:30:05	Bulandshahr
152	9	UTTAR PRADESH	135	CHANDAULI	Administrator	2020-09-16 07:30:05	Chandauli
153	9	UTTAR PRADESH	136	CHITRAKOOT	Administrator	2020-09-16 07:30:05	Chitrakoot
154	9	UTTAR PRADESH	137	DEORIA	Administrator	2020-09-16 07:30:05	Deoria
155	9	UTTAR PRADESH	138	ETAH	Administrator	2020-09-16 07:30:05	Etah
156	9	UTTAR PRADESH	139	ETAWAH	Administrator	2020-09-16 07:30:05	Etawah
157	9	UTTAR PRADESH	140	AYODHYA	Administrator	2020-09-16 07:30:05	Ayodhya
158	9	UTTAR PRADESH	141	FARRUKHABAD	Administrator	2020-09-16 07:30:05	Farrukhabad
159	9	UTTAR PRADESH	142	FATEHPUR	Administrator	2020-09-16 07:30:05	Fatehpur
160	9	UTTAR PRADESH	143	FIROZABAD	Administrator	2020-09-16 07:30:05	Firozabad
161	9	UTTAR PRADESH	144	GAUTAM BUDDHA NAGAR	Administrator	2020-09-16 07:30:05	Gautam Buddha Nagar
162	9	UTTAR PRADESH	145	GHAZIABAD	Administrator	2020-09-16 07:30:05	Ghaziabad
163	9	UTTAR PRADESH	146	GHAZIPUR	Administrator	2020-09-16 07:30:05	Ghazipur
164	9	UTTAR PRADESH	147	GONDA	Administrator	2020-09-16 07:30:05	Gonda
165	9	UTTAR PRADESH	148	GORAKHPUR	Administrator	2020-09-16 07:30:05	Gorakhpur
166	9	UTTAR PRADESH	149	HAMIRPUR	Administrator	2020-09-16 07:30:05	Hamirpur
167	9	UTTAR PRADESH	150	HARDOI	Administrator	2020-09-16 07:30:05	Hardoi
168	9	UTTAR PRADESH	151	JALAUN	Administrator	2020-09-16 07:30:05	Jalaun
169	9	UTTAR PRADESH	152	JAUNPUR	Administrator	2020-09-16 07:30:05	Jaunpur
170	9	UTTAR PRADESH	153	JHANSI	Administrator	2020-09-16 07:30:05	Jhansi
171	9	UTTAR PRADESH	154	AMROHA	Administrator	2020-09-16 07:30:05	Amroha
172	9	UTTAR PRADESH	155	KANNAUJ	Administrator	2020-09-16 07:30:05	Kannauj
173	9	UTTAR PRADESH	156	KANPUR DEHAT	Administrator	2020-09-16 07:30:05	Kanpur Dehat
174	9	UTTAR PRADESH	157	KANPUR NAGAR	Administrator	2020-09-16 07:30:05	Kanpur Nagar
175	9	UTTAR PRADESH	158	KAUSHAMBI	Administrator	2020-09-16 07:30:05	Kaushambi
176	9	UTTAR PRADESH	159	KHERI	Administrator	2020-09-16 07:30:05	Kheri
177	9	UTTAR PRADESH	160	KUSHI NAGAR	Administrator	2020-09-16 07:30:05	Kushinagar
178	9	UTTAR PRADESH	161	LALITPUR	Administrator	2020-09-16 07:30:05	Lalitpur
179	9	UTTAR PRADESH	162	LUCKNOW	Administrator	2020-09-16 07:30:05	Lucknow
180	9	UTTAR PRADESH	163	HATHRAS	Administrator	2020-09-16 07:30:05	Hathras
181	9	UTTAR PRADESH	164	MAHARAJGANJ	Administrator	2020-09-16 07:30:05	Mahrajganj
182	9	UTTAR PRADESH	165	MAHOBA	Administrator	2020-09-16 07:30:05	Mahoba
183	9	UTTAR PRADESH	166	MAINPURI	Administrator	2020-09-16 07:30:05	Mainpuri
184	9	UTTAR PRADESH	167	MATHURA	Administrator	2020-09-16 07:30:05	Mathura
185	9	UTTAR PRADESH	168	MAU	Administrator	2020-09-16 07:30:05	Mau
186	9	UTTAR PRADESH	169	MEERUT	Administrator	2020-09-16 07:30:05	Meerut
187	9	UTTAR PRADESH	170	MIRZAPUR	Administrator	2020-09-16 07:30:05	Mirzapur
188	9	UTTAR PRADESH	171	MORADABAD	Administrator	2020-09-16 07:30:05	Moradabad
189	9	UTTAR PRADESH	172	MUZAFFARNAGAR	Administrator	2020-09-16 07:30:05	Muzaffarnagar
190	9	UTTAR PRADESH	173	PILIBHIT	Administrator	2020-09-16 07:30:05	Pilibhit
191	9	UTTAR PRADESH	174	PRATAPGARH	Administrator	2020-09-16 07:30:05	Pratapgarh
192	9	UTTAR PRADESH	175	RAE BARELI	Administrator	2020-09-16 07:30:05	Rae Bareli
193	9	UTTAR PRADESH	176	RAMPUR	Administrator	2020-09-16 07:30:05	Rampur
194	9	UTTAR PRADESH	177	SAHARANPUR	Administrator	2020-09-16 07:30:05	Saharanpur
195	9	UTTAR PRADESH	178	SANT KABEER NAGAR	Administrator	2020-09-16 07:30:05	Sant Kabir Nagar
196	9	UTTAR PRADESH	179	BHADOHI	Administrator	2020-09-16 07:30:05	Bhadohi
197	9	UTTAR PRADESH	180	SHAHJAHANPUR	Administrator	2020-09-16 07:30:05	Shahjahanpur
198	9	UTTAR PRADESH	181	SHRAVASTI	Administrator	2020-09-16 07:30:05	Shrawasti
199	9	UTTAR PRADESH	182	SIDDHARTH NAGAR	Administrator	2020-09-16 07:30:05	Siddharthnagar
200	9	UTTAR PRADESH	183	SITAPUR	Administrator	2020-09-16 07:30:05	Sitapur
201	9	UTTAR PRADESH	184	SONBHADRA	Administrator	2020-09-16 07:30:05	Sonbhadra
202	9	UTTAR PRADESH	185	SULTANPUR	Administrator	2020-09-16 07:30:05	Sultanpur
203	9	UTTAR PRADESH	186	UNNAO	Administrator	2020-09-16 07:30:05	Unnao
204	9	UTTAR PRADESH	187	VARANASI	Administrator	2020-09-16 07:30:05	Varanasi
205	9	UTTAR PRADESH	633	KASGANJ	Administrator	2020-09-16 07:30:05	Kasganj
206	9	UTTAR PRADESH	640	AMETHI	Administrator	2020-09-16 07:30:05	Amethi
207	9	UTTAR PRADESH	659	SAMBHAL	Administrator	2020-09-16 07:30:05	Sambhal
208	9	UTTAR PRADESH	660	SHAMLI	Administrator	2020-09-16 07:30:05	Shamli
209	9	UTTAR PRADESH	661	HAPUR	Administrator	2020-09-16 07:30:05	Hapur
210	10	BIHAR	188	ARARIA	Administrator	2020-09-16 07:30:05	Araria
211	10	BIHAR	189	AURANGABAD	Administrator	2020-09-16 07:30:05	Aurangabad
212	10	BIHAR	190	BANKA	Administrator	2020-09-16 07:30:05	Banka
213	10	BIHAR	191	BEGUSARAI	Administrator	2020-09-16 07:30:05	Begusarai
214	10	BIHAR	192	BHAGALPUR	Administrator	2020-09-16 07:30:05	Bhagalpur
215	10	BIHAR	193	BHOJPUR	Administrator	2020-09-16 07:30:05	Bhojpur
216	10	BIHAR	194	BUXAR	Administrator	2020-09-16 07:30:05	Buxar
217	10	BIHAR	195	DARBHANGA	Administrator	2020-09-16 07:30:05	Darbhanga
218	10	BIHAR	196	GAYA	Administrator	2020-09-16 07:30:05	Gaya
219	10	BIHAR	197	GOPALGANJ	Administrator	2020-09-16 07:30:05	Gopalganj
220	10	BIHAR	198	JAMUI	Administrator	2020-09-16 07:30:05	Jamui
221	10	BIHAR	199	JEHANABAD	Administrator	2020-09-16 07:30:05	Jehanabad
222	10	BIHAR	200	KAIMUR (BHABUA)	Administrator	2020-09-16 07:30:05	Kaimur (Bhabua)
223	10	BIHAR	201	KATIHAR	Administrator	2020-09-16 07:30:05	Katihar
224	10	BIHAR	202	KHAGARIA	Administrator	2020-09-16 07:30:05	Khagaria
225	10	BIHAR	203	KISHANGANJ	Administrator	2020-09-16 07:30:05	Kishanganj
226	10	BIHAR	204	LAKHISARAI	Administrator	2020-09-16 07:30:05	Lakhisarai
227	10	BIHAR	205	MADHEPURA	Administrator	2020-09-16 07:30:05	Madhepura
228	10	BIHAR	206	MADHUBANI	Administrator	2020-09-16 07:30:05	Madhubani
229	10	BIHAR	207	MUNGER	Administrator	2020-09-16 07:30:05	Munger
230	10	BIHAR	208	MUZAFFARPUR	Administrator	2020-09-16 07:30:05	Muzaffarpur
231	10	BIHAR	209	NALANDA	Administrator	2020-09-16 07:30:05	Nalanda
232	10	BIHAR	210	NAWADA	Administrator	2020-09-16 07:30:05	Nawada
233	10	BIHAR	211	PASHCHIM CHAMPARAN	Administrator	2020-09-16 07:30:05	Pashchim Champaran
234	10	BIHAR	212	PATNA	Administrator	2020-09-16 07:30:05	Patna
235	10	BIHAR	213	PURBI CHAMPARAN	Administrator	2020-09-16 07:30:05	Purbi Champaran
236	10	BIHAR	214	PURNIA	Administrator	2020-09-16 07:30:05	Purnia
237	10	BIHAR	215	ROHTAS	Administrator	2020-09-16 07:30:05	Rohtas
238	10	BIHAR	216	SAHARSA	Administrator	2020-09-16 07:30:05	Saharsa
239	10	BIHAR	217	SAMASTIPUR	Administrator	2020-09-16 07:30:05	Samastipur
240	10	BIHAR	218	SARAN	Administrator	2020-09-16 07:30:05	Saran
241	10	BIHAR	219	SHEIKHPURA	Administrator	2020-09-16 07:30:05	Sheikhpura
242	10	BIHAR	220	SHEOHAR	Administrator	2020-09-16 07:30:05	Sheohar
243	10	BIHAR	221	SITAMARHI	Administrator	2020-09-16 07:30:05	Sitamarhi
244	10	BIHAR	222	SIWAN	Administrator	2020-09-16 07:30:05	Siwan
245	10	BIHAR	223	SUPAUL	Administrator	2020-09-16 07:30:05	Supaul
246	10	BIHAR	224	VAISHALI	Administrator	2020-09-16 07:30:05	Vaishali
247	10	BIHAR	611	ARWAL	Administrator	2020-09-16 07:30:05	Arwal
248	11	SIKKIM	225	GANGTOK	Administrator	2020-09-16 07:30:05	Gangtok
249	11	SIKKIM	226	MANGAN\r\n	Administrator	2020-09-16 07:30:05	Mangan
250	11	SIKKIM	227	NAMCHI	Administrator	2020-09-16 07:30:05	Namchi
251	11	SIKKIM	228	GYALSHING	Administrator	2020-09-16 07:30:05	Gyalshing
288	14	MANIPUR	252	BISHNUPUR	Administrator	2020-09-16 07:30:05	Bishnupur
289	14	MANIPUR	253	CHANDEL	Administrator	2020-09-16 07:30:05	Chandel
290	14	MANIPUR	254	CHURACHANDPUR	Administrator	2020-09-16 07:30:05	Churachandpur
291	14	MANIPUR	255	IMPHAL EAST	Administrator	2020-09-16 07:30:05	Imphal East
292	14	MANIPUR	256	IMPHAL WEST	Administrator	2020-09-16 07:30:05	Imphal West
293	14	MANIPUR	257	SENAPATI	Administrator	2020-09-16 07:30:05	Senapati
294	14	MANIPUR	258	TAMENGLONG	Administrator	2020-09-16 07:30:05	Tamenglong
295	14	MANIPUR	259	THOUBAL	Administrator	2020-09-16 07:30:05	Thoubal
296	14	MANIPUR	260	UKHRUL	Administrator	2020-09-16 07:30:05	Ukhrul
297	14	MANIPUR	711	KAKCHING	Administrator	2020-09-16 07:30:05	Kakching
298	14	MANIPUR	712	KANGPOKPI	Administrator	2020-09-16 07:30:05	Kangpokpi
299	14	MANIPUR	713	JIRIBAM	Administrator	2020-09-16 07:30:05	Jiribam
300	14	MANIPUR	714	NONEY	Administrator	2020-09-16 07:30:05	Noney
301	14	MANIPUR	715	PHERZAWL	Administrator	2020-09-16 07:30:05	Pherzawl
302	14	MANIPUR	716	TENGNOUPAL	Administrator	2020-09-16 07:30:05	Tengnoupal
303	14	MANIPUR	717	KAMJONG	Administrator	2020-09-16 07:30:05	Kamjong
315	16	TRIPURA	269	DHALAI	Administrator	2020-09-16 07:30:05	Dhalai
316	16	TRIPURA	270	NORTH TRIPURA	Administrator	2020-09-16 07:30:05	North Tripura
317	16	TRIPURA	271	SOUTH TRIPURA	Administrator	2020-09-16 07:30:05	South Tripura
318	16	TRIPURA	272	WEST TRIPURA	Administrator	2020-09-16 07:30:05	West Tripura
319	16	TRIPURA	652	KHOWAI	Administrator	2020-09-16 07:30:05	Khowai
320	16	TRIPURA	653	SEPAHIJALA	Administrator	2020-09-16 07:30:05	Sepahijala
321	16	TRIPURA	654	GOMATI	Administrator	2020-09-16 07:30:05	Gomati
322	16	TRIPURA	655	UNAKOTI	Administrator	2020-09-16 07:30:05	Unakoti
334	18	ASSAM	280	BARPETA	Administrator	2020-09-16 07:30:05	Barpeta
335	18	ASSAM	281	BONGAIGAON	Administrator	2020-09-16 07:30:05	Bongaigaon
336	18	ASSAM	282	CACHAR	Administrator	2020-09-16 07:30:05	Cachar
337	18	ASSAM	283	DARRANG	Administrator	2020-09-16 07:30:05	Darrang
338	18	ASSAM	284	DHEMAJI	Administrator	2020-09-16 07:30:05	Dhemaji
339	18	ASSAM	285	DHUBRI	Administrator	2020-09-16 07:30:05	Dhubri
340	18	ASSAM	286	DIBRUGARH	Administrator	2020-09-16 07:30:05	Dibrugarh
341	18	ASSAM	287	GOALPARA	Administrator	2020-09-16 07:30:05	Goalpara
342	18	ASSAM	288	GOLAGHAT	Administrator	2020-09-16 07:30:05	Golaghat
343	18	ASSAM	289	HAILAKANDI	Administrator	2020-09-16 07:30:05	Hailakandi
344	18	ASSAM	290	JORHAT	Administrator	2020-09-16 07:30:05	Jorhat
345	18	ASSAM	291	KAMRUP	Administrator	2020-09-16 07:30:05	Kamrup
346	18	ASSAM	292	KARBI ANGLONG	Administrator	2020-09-16 07:30:05	Karbi Anglong
347	18	ASSAM	293	KARIMGANJ	Administrator	2020-09-16 07:30:05	Karimganj
348	18	ASSAM	294	KOKRAJHAR	Administrator	2020-09-16 07:30:05	Kokrajhar
349	18	ASSAM	295	LAKHIMPUR	Administrator	2020-09-16 07:30:05	Lakhimpur
350	18	ASSAM	296	MARIGAON	Administrator	2020-09-16 07:30:05	Marigaon
351	18	ASSAM	297	NAGAON	Administrator	2020-09-16 07:30:05	Nagaon
352	18	ASSAM	298	NALBARI	Administrator	2020-09-16 07:30:05	Nalbari
353	18	ASSAM	299	DIMA HASAO	Administrator	2020-09-16 07:30:05	Dima Hasao
354	18	ASSAM	300	SIVASAGAR	Administrator	2020-09-16 07:30:05	Sivasagar
355	18	ASSAM	301	SONITPUR	Administrator	2020-09-16 07:30:05	Sonitpur
356	18	ASSAM	302	TINSUKIA	Administrator	2020-09-16 07:30:05	Tinsukia
357	18	ASSAM	612	CHIRANG	Administrator	2020-09-16 07:30:05	Chirang
358	18	ASSAM	616	BAKSA	Administrator	2020-09-16 07:30:05	Baksa
359	18	ASSAM	617	UDALGURI	Administrator	2020-09-16 07:30:05	Udalguri
360	18	ASSAM	618	KAMRUP METRO	Administrator	2020-09-16 07:30:05	Kamrup Metro
361	18	ASSAM	705	BISWANATH	Administrator	2020-09-16 07:30:05	Biswanath
362	18	ASSAM	706	MAJULI	Administrator	2020-09-16 07:30:05	Majuli
363	18	ASSAM	707	SOUTH SALMARA MANCACHAR	Administrator	2020-09-16 07:30:05	South Salmara Mancachar
364	18	ASSAM	708	CHARAIDEO	Administrator	2020-09-16 07:30:05	Charaideo
365	18	ASSAM	709	HOJAI	Administrator	2020-09-16 07:30:05	Hojai
366	18	ASSAM	710	WEST KARBI ANGLONG	Administrator	2020-09-16 07:30:05	West Karbi Anglong
367	19	WEST BENGAL	303	24 PARAGANAS NORTH	Administrator	2020-09-16 07:30:05	North 24 Parganas
368	19	WEST BENGAL	304	24 PARAGANAS SOUTH	Administrator	2020-09-16 07:30:05	South 24 Parganas
369	19	WEST BENGAL	305	BANKURA	Administrator	2020-09-16 07:30:05	Bankura
370	19	WEST BENGAL	306	PURBA BARDHAMAN	Administrator	2020-09-16 07:30:05	Purba Bardhaman
371	19	WEST BENGAL	307	BIRBHUM	Administrator	2020-09-16 07:30:05	Birbhum
372	19	WEST BENGAL	308	COOCHBEHAR	Administrator	2020-09-16 07:30:05	Cooch Behar
373	19	WEST BENGAL	309	DARJEELING	Administrator	2020-09-16 07:30:05	Darjeeling
374	19	WEST BENGAL	310	DINAJPUR DAKSHIN	Administrator	2020-09-16 07:30:05	Dakshin Dinajpur
375	19	WEST BENGAL	311	DINAJPUR UTTAR	Administrator	2020-09-16 07:30:05	Uttar Dinajpur
376	19	WEST BENGAL	312	HOOGHLY	Administrator	2020-09-16 07:30:05	Hooghly
377	19	WEST BENGAL	313	HOWRAH	Administrator	2020-09-16 07:30:05	Howrah
378	19	WEST BENGAL	314	JALPAIGURI	Administrator	2020-09-16 07:30:05	Jalpaiguri
379	19	WEST BENGAL	315	KOLKATA	Administrator	2020-09-16 07:30:05	Kolkata
380	19	WEST BENGAL	316	MALDAH	Administrator	2020-09-16 07:30:05	Malda
381	19	WEST BENGAL	317	MEDINIPUR EAST	Administrator	2020-09-16 07:30:05	Purba Medinipur
382	19	WEST BENGAL	318	MEDINIPUR WEST	Administrator	2020-09-16 07:30:05	Paschim Medinipur
383	19	WEST BENGAL	319	MURSHIDABAD	Administrator	2020-09-16 07:30:05	Murshidabad
384	19	WEST BENGAL	320	NADIA	Administrator	2020-09-16 07:30:05	Nadia
385	19	WEST BENGAL	321	PURULIA	Administrator	2020-09-16 07:30:05	Purulia
550	24	GUJARAT	668	CHHOTAUDEPUR	Administrator	2020-09-16 07:30:05	Chhotaudepur
386	19	WEST BENGAL	664	ALIPURDUAR	Administrator	2020-09-16 07:30:05	Alipurduar
387	19	WEST BENGAL	702	KALIMPONG	Administrator	2020-09-16 07:30:05	Kalimpong
388	19	WEST BENGAL	703	JHARGRAM	Administrator	2020-09-16 07:30:05	Jhargram
389	19	WEST BENGAL	704	PASCHIM BARDHAMAN	Administrator	2020-09-16 07:30:05	Paschim Bardhaman
390	20	JHARKHAND	322	BOKARO	Administrator	2020-09-16 07:30:05	Bokaro
391	20	JHARKHAND	323	CHATRA	Administrator	2020-09-16 07:30:05	Chatra
392	20	JHARKHAND	324	DEOGHAR	Administrator	2020-09-16 07:30:05	Deoghar
393	20	JHARKHAND	325	DHANBAD	Administrator	2020-09-16 07:30:05	Dhanbad
394	20	JHARKHAND	326	DUMKA	Administrator	2020-09-16 07:30:05	Dumka
395	20	JHARKHAND	327	EAST SINGHBUM	Administrator	2020-09-16 07:30:05	East Singhbum
396	20	JHARKHAND	328	GARHWA	Administrator	2020-09-16 07:30:05	Garhwa
397	20	JHARKHAND	329	GIRIDIH	Administrator	2020-09-16 07:30:05	Giridih
398	20	JHARKHAND	330	GODDA	Administrator	2020-09-16 07:30:05	Godda
399	20	JHARKHAND	331	GUMLA	Administrator	2020-09-16 07:30:05	Gumla
400	20	JHARKHAND	332	HAZARIBAGH	Administrator	2020-09-16 07:30:05	Hazaribagh
401	20	JHARKHAND	333	JAMTARA	Administrator	2020-09-16 07:30:05	Jamtara
402	20	JHARKHAND	334	KODERMA	Administrator	2020-09-16 07:30:05	Koderma
403	20	JHARKHAND	335	LATEHAR	Administrator	2020-09-16 07:30:05	Latehar
404	20	JHARKHAND	336	LOHARDAGA	Administrator	2020-09-16 07:30:05	Lohardaga
405	20	JHARKHAND	337	PAKUR	Administrator	2020-09-16 07:30:05	Pakur
406	20	JHARKHAND	338	PALAMU	Administrator	2020-09-16 07:30:05	Palamu
407	20	JHARKHAND	339	RANCHI	Administrator	2020-09-16 07:30:05	Ranchi
408	20	JHARKHAND	340	SAHEBGANJ	Administrator	2020-09-16 07:30:05	Sahebganj
409	20	JHARKHAND	341	SARAIKELA KHARSAWAN	Administrator	2020-09-16 07:30:05	Saraikela Kharsawan
410	20	JHARKHAND	342	SIMDEGA	Administrator	2020-09-16 07:30:05	Simdega
411	20	JHARKHAND	343	WEST SINGHBHUM	Administrator	2020-09-16 07:30:05	West Singhbhum
412	20	JHARKHAND	606	KHUNTI	Administrator	2020-09-16 07:30:05	Khunti
413	20	JHARKHAND	607	RAMGARH	Administrator	2020-09-16 07:30:05	Ramgarh
414	21	ODISHA	344	ANUGUL	Administrator	2020-09-16 07:30:05	Anugul
415	21	ODISHA	345	BALANGIR	Administrator	2020-09-16 07:30:05	Balangir
416	21	ODISHA	346	BALESHWAR	Administrator	2020-09-16 07:30:05	Baleshwar
417	21	ODISHA	347	BARGARH	Administrator	2020-09-16 07:30:05	Bargarh
418	21	ODISHA	348	BHADRAK	Administrator	2020-09-16 07:30:05	Bhadrak
419	21	ODISHA	349	BOUDH	Administrator	2020-09-16 07:30:05	Boudh
420	21	ODISHA	350	CUTTACK	Administrator	2020-09-16 07:30:05	Cuttack
421	21	ODISHA	351	DEOGARH	Administrator	2020-09-16 07:30:05	Deogarh
422	21	ODISHA	352	DHENKANAL	Administrator	2020-09-16 07:30:05	Dhenkanal
423	21	ODISHA	353	GAJAPATI	Administrator	2020-09-16 07:30:05	Gajapati
424	21	ODISHA	354	GANJAM	Administrator	2020-09-16 07:30:05	Ganjam
425	21	ODISHA	355	JAGATSINGHAPUR	Administrator	2020-09-16 07:30:05	Jagatsinghapur
426	21	ODISHA	356	JAJAPUR	Administrator	2020-09-16 07:30:05	Jajapur
427	21	ODISHA	357	JHARSUGUDA	Administrator	2020-09-16 07:30:05	Jharsuguda
428	21	ODISHA	358	KALAHANDI	Administrator	2020-09-16 07:30:05	Kalahandi
429	21	ODISHA	359	KANDHAMAL	Administrator	2020-09-16 07:30:05	Kandhamal
430	21	ODISHA	360	KENDRAPARA	Administrator	2020-09-16 07:30:05	Kendrapara
431	21	ODISHA	361	KENDUJHAR	Administrator	2020-09-16 07:30:05	Kendujhar
432	21	ODISHA	362	KHORDHA	Administrator	2020-09-16 07:30:05	Khordha
433	21	ODISHA	363	KORAPUT	Administrator	2020-09-16 07:30:05	Koraput
434	21	ODISHA	364	MALKANGIRI	Administrator	2020-09-16 07:30:05	Malkangiri
435	21	ODISHA	365	MAYURBHANJ	Administrator	2020-09-16 07:30:05	Mayurbhanj
436	21	ODISHA	366	NABARANGPUR	Administrator	2020-09-16 07:30:05	Nabarangpur
437	21	ODISHA	367	NAYAGARH	Administrator	2020-09-16 07:30:05	Nayagarh
438	21	ODISHA	368	NUAPADA	Administrator	2020-09-16 07:30:05	Nuapada
439	21	ODISHA	369	PURI	Administrator	2020-09-16 07:30:05	Puri
440	21	ODISHA	370	RAYAGADA	Administrator	2020-09-16 07:30:05	Rayagada
441	21	ODISHA	371	SAMBALPUR	Administrator	2020-09-16 07:30:05	Sambalpur
442	21	ODISHA	372	SONEPUR	Administrator	2020-09-16 07:30:05	Sonepur
443	21	ODISHA	373	SUNDARGARH	Administrator	2020-09-16 07:30:05	Sundargarh
444	22	CHHATTISGARH	374	BASTAR	Administrator	2020-09-16 07:30:05	Bastar
445	22	CHHATTISGARH	375	BILASPUR	Administrator	2020-09-16 07:30:05	Bilaspur
446	22	CHHATTISGARH	376	DANTEWADA	Administrator	2020-09-16 07:30:05	Dakshin Bastar Dantewada
447	22	CHHATTISGARH	377	DHAMTARI	Administrator	2020-09-16 07:30:05	Dhamtari
448	22	CHHATTISGARH	378	DURG	Administrator	2020-09-16 07:30:05	Durg
449	22	CHHATTISGARH	379	JANJGIR-CHAMPA	Administrator	2020-09-16 07:30:05	Janjgir-Champa
450	22	CHHATTISGARH	380	JASHPUR	Administrator	2020-09-16 07:30:05	Jashpur
451	22	CHHATTISGARH	381	KANKER	Administrator	2020-09-16 07:30:05	Uttar Bastar Kanker
452	22	CHHATTISGARH	382	KABIRDHAM	Administrator	2020-09-16 07:30:05	Kabeerdham
453	22	CHHATTISGARH	383	KORBA	Administrator	2020-09-16 07:30:05	Korba
454	22	CHHATTISGARH	384	KOREA	Administrator	2020-09-16 07:30:05	Korea
455	22	CHHATTISGARH	385	MAHASAMUND	Administrator	2020-09-16 07:30:05	Mahasamund
456	22	CHHATTISGARH	386	RAIGARH	Administrator	2020-09-16 07:30:05	Raigarh
457	22	CHHATTISGARH	387	RAIPUR	Administrator	2020-09-16 07:30:05	Raipur
458	22	CHHATTISGARH	388	RAJNANDGAON	Administrator	2020-09-16 07:30:05	Rajnandgaon
459	22	CHHATTISGARH	389	SURGUJA	Administrator	2020-09-16 07:30:05	Surguja
460	22	CHHATTISGARH	636	BIJAPUR	Administrator	2020-09-16 07:30:05	Bijapur
461	22	CHHATTISGARH	637	NARAYANPUR	Administrator	2020-09-16 07:30:05	Narayanpur
462	22	CHHATTISGARH	642	SUKMA	Administrator	2020-09-16 07:30:05	Sukma
463	22	CHHATTISGARH	643	KONDAGAON	Administrator	2020-09-16 07:30:05	Kondagaon
464	22	CHHATTISGARH	644	BALODA BAZAR	Administrator	2020-09-16 07:30:05	Balodabazar-Bhatapara
465	22	CHHATTISGARH	645	GARIYABAND	Administrator	2020-09-16 07:30:05	Gariyaband
466	22	CHHATTISGARH	646	BALOD	Administrator	2020-09-16 07:30:05	Balod
467	22	CHHATTISGARH	647	MUNGELI	Administrator	2020-09-16 07:30:05	Mungeli
468	22	CHHATTISGARH	648	SURAJPUR	Administrator	2020-09-16 07:30:05	Surajpur
469	22	CHHATTISGARH	649	BALRAMPUR	Administrator	2020-09-16 07:30:05	Balrampur-Ramanujganj
470	22	CHHATTISGARH	650	BEMETARA	Administrator	2020-09-16 07:30:05	Bemetara
471	22	CHHATTISGARH	734	GAURELLA PENDRA MARWAHI	Administrator	2020-09-16 07:30:05	Gaurela-Pendra-Marwahi
472	23	MADHYA PRADESH	390	ANUPPUR	Administrator	2020-09-16 07:30:05	Anuppur
473	23	MADHYA PRADESH	391	ASHOKNAGAR	Administrator	2020-09-16 07:30:05	Ashoknagar
474	23	MADHYA PRADESH	392	BALAGHAT	Administrator	2020-09-16 07:30:05	Balaghat
475	23	MADHYA PRADESH	393	BARWANI	Administrator	2020-09-16 07:30:05	Barwani
476	23	MADHYA PRADESH	394	BETUL	Administrator	2020-09-16 07:30:05	Betul
477	23	MADHYA PRADESH	395	BHIND	Administrator	2020-09-16 07:30:05	Bhind
478	23	MADHYA PRADESH	396	BHOPAL	Administrator	2020-09-16 07:30:05	Bhopal
479	23	MADHYA PRADESH	397	BURHANPUR	Administrator	2020-09-16 07:30:05	Burhanpur
480	23	MADHYA PRADESH	398	CHHATARPUR	Administrator	2020-09-16 07:30:05	Chhatarpur
481	23	MADHYA PRADESH	399	CHHINDWARA	Administrator	2020-09-16 07:30:05	Chhindwara
482	23	MADHYA PRADESH	400	DAMOH	Administrator	2020-09-16 07:30:05	Damoh
483	23	MADHYA PRADESH	401	DATIA	Administrator	2020-09-16 07:30:05	Datia
484	23	MADHYA PRADESH	402	DEWAS	Administrator	2020-09-16 07:30:05	Dewas
485	23	MADHYA PRADESH	403	DHAR	Administrator	2020-09-16 07:30:05	Dhar
486	23	MADHYA PRADESH	404	DINDORI	Administrator	2020-09-16 07:30:05	Dindori
487	23	MADHYA PRADESH	405	EAST NIMAR	Administrator	2020-09-16 07:30:05	Khandwa (East Nimar)
488	23	MADHYA PRADESH	406	GUNA	Administrator	2020-09-16 07:30:05	Guna
489	23	MADHYA PRADESH	407	GWALIOR	Administrator	2020-09-16 07:30:05	Gwalior
490	23	MADHYA PRADESH	408	HARDA	Administrator	2020-09-16 07:30:05	Harda
491	23	MADHYA PRADESH	409	HOSHANGABAD	Administrator	2020-09-16 07:30:05	Narmadapuram
492	23	MADHYA PRADESH	410	INDORE	Administrator	2020-09-16 07:30:05	Indore
493	23	MADHYA PRADESH	411	JABALPUR	Administrator	2020-09-16 07:30:05	Jabalpur
494	23	MADHYA PRADESH	412	JHABUA	Administrator	2020-09-16 07:30:05	Jhabua
495	23	MADHYA PRADESH	413	KATNI	Administrator	2020-09-16 07:30:05	Katni
496	23	MADHYA PRADESH	414	KHARGONE	Administrator	2020-09-16 07:30:05	Khargone (West Nimar)
497	23	MADHYA PRADESH	415	MANDLA	Administrator	2020-09-16 07:30:05	Mandla
498	23	MADHYA PRADESH	416	MANDSAUR	Administrator	2020-09-16 07:30:05	Mandsaur
499	23	MADHYA PRADESH	417	MORENA	Administrator	2020-09-16 07:30:05	Morena
500	23	MADHYA PRADESH	418	NARSINGHPUR	Administrator	2020-09-16 07:30:05	Narsimhapur
501	23	MADHYA PRADESH	419	NEEMUCH	Administrator	2020-09-16 07:30:05	Neemuch
502	23	MADHYA PRADESH	420	PANNA	Administrator	2020-09-16 07:30:05	Panna
503	23	MADHYA PRADESH	421	RAISEN	Administrator	2020-09-16 07:30:05	Raisen
504	23	MADHYA PRADESH	422	RAJGARH	Administrator	2020-09-16 07:30:05	Rajgarh
505	23	MADHYA PRADESH	423	RATLAM	Administrator	2020-09-16 07:30:05	Ratlam
506	23	MADHYA PRADESH	424	REWA	Administrator	2020-09-16 07:30:05	Rewa
507	23	MADHYA PRADESH	425	SAGAR	Administrator	2020-09-16 07:30:05	Sagar
508	23	MADHYA PRADESH	426	SATNA	Administrator	2020-09-16 07:30:05	Satna
509	23	MADHYA PRADESH	427	SEHORE	Administrator	2020-09-16 07:30:05	Sehore
510	23	MADHYA PRADESH	428	SEONI	Administrator	2020-09-16 07:30:05	Seoni
511	23	MADHYA PRADESH	429	SHAHDOL	Administrator	2020-09-16 07:30:05	Shahdol
512	23	MADHYA PRADESH	430	SHAJAPUR	Administrator	2020-09-16 07:30:05	Shajapur
513	23	MADHYA PRADESH	431	SHEOPUR	Administrator	2020-09-16 07:30:05	Sheopur
514	23	MADHYA PRADESH	432	SHIVPURI	Administrator	2020-09-16 07:30:05	Shivpuri
515	23	MADHYA PRADESH	433	SIDHI	Administrator	2020-09-16 07:30:05	Sidhi
516	23	MADHYA PRADESH	434	TIKAMGARH	Administrator	2020-09-16 07:30:05	Tikamgarh
517	23	MADHYA PRADESH	435	UJJAIN	Administrator	2020-09-16 07:30:05	Ujjain
518	23	MADHYA PRADESH	436	UMARIA	Administrator	2020-09-16 07:30:05	Umaria
519	23	MADHYA PRADESH	437	VIDISHA	Administrator	2020-09-16 07:30:05	Vidisha
520	23	MADHYA PRADESH	638	SINGRAULI	Administrator	2020-09-16 07:30:05	Singrauli
521	23	MADHYA PRADESH	639	ALIRAJPUR	Administrator	2020-09-16 07:30:05	Alirajpur
522	23	MADHYA PRADESH	667	AGAR MALWA	Administrator	2020-09-16 07:30:05	Agar-Malwa
523	23	MADHYA PRADESH	722	NIWARI	Administrator	2020-09-16 07:30:05	Niwari
524	24	GUJARAT	438	AHMADABAD	Administrator	2020-09-16 07:30:05	Ahmedabad
525	24	GUJARAT	439	AMRELI	Administrator	2020-09-16 07:30:05	Amreli
526	24	GUJARAT	440	ANAND	Administrator	2020-09-16 07:30:05	Anand
527	24	GUJARAT	441	BANAS KANTHA	Administrator	2020-09-16 07:30:05	Banas Kantha
528	24	GUJARAT	442	BHARUCH	Administrator	2020-09-16 07:30:05	Bharuch
529	24	GUJARAT	443	BHAVNAGAR	Administrator	2020-09-16 07:30:05	Bhavnagar
530	24	GUJARAT	444	DANG	Administrator	2020-09-16 07:30:05	Dangs
531	24	GUJARAT	445	DOHAD	Administrator	2020-09-16 07:30:05	Dahod
532	24	GUJARAT	446	GANDHINAGAR	Administrator	2020-09-16 07:30:05	Gandhinagar
533	24	GUJARAT	447	JAMNAGAR	Administrator	2020-09-16 07:30:05	Jamnagar
534	24	GUJARAT	448	JUNAGADH	Administrator	2020-09-16 07:30:05	Junagadh
535	24	GUJARAT	449	KACHCHH	Administrator	2020-09-16 07:30:05	Kachchh
536	24	GUJARAT	450	KHEDA	Administrator	2020-09-16 07:30:05	Kheda
537	24	GUJARAT	451	MAHESANA	Administrator	2020-09-16 07:30:05	Mahesana
538	24	GUJARAT	452	NARMADA	Administrator	2020-09-16 07:30:05	Narmada
539	24	GUJARAT	453	NAVSARI	Administrator	2020-09-16 07:30:05	Navsari
540	24	GUJARAT	454	PANCH MAHALS	Administrator	2020-09-16 07:30:05	Panch Mahals
541	24	GUJARAT	455	PATAN	Administrator	2020-09-16 07:30:05	Patan
542	24	GUJARAT	456	PORBANDAR	Administrator	2020-09-16 07:30:05	Porbandar
543	24	GUJARAT	457	RAJKOT	Administrator	2020-09-16 07:30:05	Rajkot
544	24	GUJARAT	458	SABAR KANTHA	Administrator	2020-09-16 07:30:05	Sabar Kantha
545	24	GUJARAT	459	SURAT	Administrator	2020-09-16 07:30:05	Surat
546	24	GUJARAT	460	SURENDRANAGAR	Administrator	2020-09-16 07:30:05	Surendranagar
547	24	GUJARAT	461	VADODARA	Administrator	2020-09-16 07:30:05	Vadodara
548	24	GUJARAT	462	VALSAD	Administrator	2020-09-16 07:30:05	Valsad
549	24	GUJARAT	641	TAPI	Administrator	2020-09-16 07:30:05	Tapi
551	24	GUJARAT	669	MAHISAGAR	Administrator	2020-09-16 07:30:05	Mahisagar
552	24	GUJARAT	672	ARVALLI	Administrator	2020-09-16 07:30:05	Arvalli
553	24	GUJARAT	673	MORBI	Administrator	2020-09-16 07:30:05	Morbi
554	24	GUJARAT	674	DEVBHUMI DWARKA	Administrator	2020-09-16 07:30:05	Devbhumi Dwarka
555	24	GUJARAT	675	GIR SOMNATH	Administrator	2020-09-16 07:30:05	Gir Somnath
556	24	GUJARAT	676	BOTAD	Administrator	2020-09-16 07:30:05	Botad
557	27	MAHARASHTRA	466	AHMEDNAGAR	Administrator	2020-09-16 07:30:05	Ahmednagar
558	27	MAHARASHTRA	467	AKOLA	Administrator	2020-09-16 07:30:05	Akola
559	27	MAHARASHTRA	468	AMRAVATI	Administrator	2020-09-16 07:30:05	Amravati
560	27	MAHARASHTRA	469	AURANGABAD	Administrator	2020-09-16 07:30:05	Chhatrapati Sambhajinagar
561	27	MAHARASHTRA	470	BEED	Administrator	2020-09-16 07:30:05	Beed
562	27	MAHARASHTRA	471	BHANDARA	Administrator	2020-09-16 07:30:05	Bhandara
563	27	MAHARASHTRA	472	BULDHANA	Administrator	2020-09-16 07:30:05	Buldhana
564	27	MAHARASHTRA	473	CHANDRAPUR	Administrator	2020-09-16 07:30:05	Chandrapur
565	27	MAHARASHTRA	474	DHULE	Administrator	2020-09-16 07:30:05	Dhule
566	27	MAHARASHTRA	475	GADCHIROLI	Administrator	2020-09-16 07:30:05	Gadchiroli
567	27	MAHARASHTRA	476	GONDIA	Administrator	2020-09-16 07:30:05	Gondia
568	27	MAHARASHTRA	477	HINGOLI	Administrator	2020-09-16 07:30:05	Hingoli
569	27	MAHARASHTRA	478	JALGAON	Administrator	2020-09-16 07:30:05	Jalgaon
570	27	MAHARASHTRA	479	JALNA	Administrator	2020-09-16 07:30:05	Jalna
571	27	MAHARASHTRA	480	KOLHAPUR	Administrator	2020-09-16 07:30:05	Kolhapur
572	27	MAHARASHTRA	481	LATUR	Administrator	2020-09-16 07:30:05	Latur
573	27	MAHARASHTRA	482	MUMBAI	Administrator	2020-09-16 07:30:05	Mumbai
574	27	MAHARASHTRA	483	MUMBAI SUBURBAN	Administrator	2020-09-16 07:30:05	Mumbai Suburban
575	27	MAHARASHTRA	484	NAGPUR	Administrator	2020-09-16 07:30:05	Nagpur
576	27	MAHARASHTRA	485	NANDED	Administrator	2020-09-16 07:30:05	Nanded
577	27	MAHARASHTRA	486	NANDURBAR	Administrator	2020-09-16 07:30:05	Nandurbar
578	27	MAHARASHTRA	487	NASHIK	Administrator	2020-09-16 07:30:05	Nashik
579	27	MAHARASHTRA	488	OSMANABAD	Administrator	2020-09-16 07:30:05	Dharashiv
580	27	MAHARASHTRA	489	PARBHANI	Administrator	2020-09-16 07:30:05	Parbhani
581	27	MAHARASHTRA	490	PUNE	Administrator	2020-09-16 07:30:05	Pune
582	27	MAHARASHTRA	491	RAIGAD	Administrator	2020-09-16 07:30:05	Raigad
583	27	MAHARASHTRA	492	RATNAGIRI	Administrator	2020-09-16 07:30:05	Ratnagiri
584	27	MAHARASHTRA	493	SANGLI	Administrator	2020-09-16 07:30:05	Sangli
585	27	MAHARASHTRA	494	SATARA	Administrator	2020-09-16 07:30:05	Satara
586	27	MAHARASHTRA	495	SINDHUDURG	Administrator	2020-09-16 07:30:05	Sindhudurg
587	27	MAHARASHTRA	496	SOLAPUR	Administrator	2020-09-16 07:30:05	Solapur
588	27	MAHARASHTRA	497	THANE	Administrator	2020-09-16 07:30:05	Thane
589	27	MAHARASHTRA	498	WARDHA	Administrator	2020-09-16 07:30:05	Wardha
590	27	MAHARASHTRA	499	WASHIM	Administrator	2020-09-16 07:30:05	Washim
591	27	MAHARASHTRA	500	YAVATMAL	Administrator	2020-09-16 07:30:05	Yavatmal
592	27	MAHARASHTRA	665	PALGHAR	Administrator	2020-09-16 07:30:05	Palghar
593	28	ANDHRA PRADESH	502	ANANTAPUR	Administrator	2020-09-16 07:30:05	Ananthapuramu
594	28	ANDHRA PRADESH	503	CHITTOOR	Administrator	2020-09-16 07:30:05	Chittoor
595	28	ANDHRA PRADESH	504	Y.S.R.	Administrator	2020-09-16 07:30:05	Y.S.R.
596	28	ANDHRA PRADESH	505	EAST GODAVARI	Administrator	2020-09-16 07:30:05	East Godavari
597	28	ANDHRA PRADESH	506	GUNTUR	Administrator	2020-09-16 07:30:05	Guntur
598	28	ANDHRA PRADESH	510	KRISHNA	Administrator	2020-09-16 07:30:05	Krishna
599	28	ANDHRA PRADESH	511	KURNOOL	Administrator	2020-09-16 07:30:05	Kurnool
600	28	ANDHRA PRADESH	515	SPSR NELLORE	Administrator	2020-09-16 07:30:05	Sri Potti Sriramulu Nellore
601	28	ANDHRA PRADESH	517	PRAKASAM	Administrator	2020-09-16 07:30:05	Prakasam
602	28	ANDHRA PRADESH	519	SRIKAKULAM	Administrator	2020-09-16 07:30:05	Srikakulam
603	28	ANDHRA PRADESH	520	VISAKHAPATANAM	Administrator	2020-09-16 07:30:05	Visakhapatnam
604	28	ANDHRA PRADESH	521	VIZIANAGARAM	Administrator	2020-09-16 07:30:05	Vizianagaram
605	28	ANDHRA PRADESH	523	WEST GODAVARI	Administrator	2020-09-16 07:30:05	West Godavari
606	29	KARNATAKA	524	BAGALKOTE	Administrator	2020-09-16 07:30:05	Bagalkote
607	29	KARNATAKA	525	BENGALURU URBAN	Administrator	2020-09-16 07:30:05	Bengaluru Urban
608	29	KARNATAKA	526	BENGALURU RURAL	Administrator	2020-09-16 07:30:05	Bengaluru Rural
609	29	KARNATAKA	527	BELAGAVI	Administrator	2020-09-16 07:30:05	Belagavi
610	29	KARNATAKA	528	BALLARI	Administrator	2020-09-16 07:30:05	Ballari
611	29	KARNATAKA	529	BIDAR	Administrator	2020-09-16 07:30:05	Bidar
612	29	KARNATAKA	530	VIJAYAPURA	Administrator	2020-09-16 07:30:05	Vijayapura
613	29	KARNATAKA	531	CHAMARAJANAGARA	Administrator	2020-09-16 07:30:05	Chamarajanagara
614	29	KARNATAKA	532	CHIKKAMAGALURU	Administrator	2020-09-16 07:30:05	Chikkamagaluru
615	29	KARNATAKA	533	CHITRADURGA	Administrator	2020-09-16 07:30:05	Chitradurga
616	29	KARNATAKA	534	DAKSHINA KANNADA	Administrator	2020-09-16 07:30:05	Dakshina Kannada
617	29	KARNATAKA	535	DAVANGERE	Administrator	2020-09-16 07:30:05	Davangere
618	29	KARNATAKA	536	DHARWAD	Administrator	2020-09-16 07:30:05	Dharwad
619	29	KARNATAKA	537	GADAG	Administrator	2020-09-16 07:30:05	Gadag
620	29	KARNATAKA	538	KALABURAGI	Administrator	2020-09-16 07:30:05	Kalaburagi
621	29	KARNATAKA	539	HASSAN	Administrator	2020-09-16 07:30:05	Hassan
622	29	KARNATAKA	540	HAVERI	Administrator	2020-09-16 07:30:05	Haveri
623	29	KARNATAKA	541	KODAGU	Administrator	2020-09-16 07:30:05	Kodagu
624	29	KARNATAKA	542	KOLAR	Administrator	2020-09-16 07:30:05	Kolar
625	29	KARNATAKA	543	KOPPAL	Administrator	2020-09-16 07:30:05	Koppal
626	29	KARNATAKA	544	MANDYA	Administrator	2020-09-16 07:30:05	Mandya
627	29	KARNATAKA	545	MYSURU	Administrator	2020-09-16 07:30:05	Mysuru
628	29	KARNATAKA	546	RAICHUR	Administrator	2020-09-16 07:30:05	Raichur
629	29	KARNATAKA	547	SHIVAMOGGA	Administrator	2020-09-16 07:30:05	Shivamogga
630	29	KARNATAKA	548	TUMAKURU	Administrator	2020-09-16 07:30:05	Tumakuru
631	29	KARNATAKA	549	UDUPI	Administrator	2020-09-16 07:30:05	Udupi
632	29	KARNATAKA	550	UTTARA KANNADA	Administrator	2020-09-16 07:30:05	Uttara Kannada
633	29	KARNATAKA	630	CHIKKABALLAPURA	Administrator	2020-09-16 07:30:05	Chikkaballapura
634	29	KARNATAKA	631	RAMANAGARA	Administrator	2020-09-16 07:30:05	Ramanagara
635	29	KARNATAKA	635	YADGIR	Administrator	2020-09-16 07:30:05	Yadgir
636	30	GOA	551	NORTH GOA	Administrator	2020-09-16 07:30:05	North Goa
637	30	GOA	552	SOUTH GOA	Administrator	2020-09-16 07:30:05	South Goa
639	32	KERALA	554	ALAPPUZHA	Administrator	2020-09-16 07:30:05	Alappuzha
640	32	KERALA	555	ERNAKULAM	Administrator	2020-09-16 07:30:05	Ernakulam
641	32	KERALA	556	IDUKKI	Administrator	2020-09-16 07:30:05	Idukki
642	32	KERALA	557	KANNUR	Administrator	2020-09-16 07:30:05	Kannur
643	32	KERALA	558	KASARAGOD	Administrator	2020-09-16 07:30:05	Kasaragod
644	32	KERALA	559	KOLLAM	Administrator	2020-09-16 07:30:05	Kollam
645	32	KERALA	560	KOTTAYAM	Administrator	2020-09-16 07:30:05	Kottayam
646	32	KERALA	561	KOZHIKODE	Administrator	2020-09-16 07:30:05	Kozhikode
647	32	KERALA	562	MALAPPURAM	Administrator	2020-09-16 07:30:05	Malappuram
648	32	KERALA	563	PALAKKAD	Administrator	2020-09-16 07:30:05	Palakkad
649	32	KERALA	564	PATHANAMTHITTA	Administrator	2020-09-16 07:30:05	Pathanamthitta
650	32	KERALA	565	THIRUVANANTHAPURAM	Administrator	2020-09-16 07:30:05	Thiruvananthapuram
651	32	KERALA	566	THRISSUR	Administrator	2020-09-16 07:30:05	Thrissur
652	32	KERALA	567	WAYANAD	Administrator	2020-09-16 07:30:05	Wayanad
653	33	TAMIL NADU	568	CHENNAI	Administrator	2020-09-16 07:30:05	Chennai
654	33	TAMIL NADU	569	COIMBATORE	Administrator	2020-09-16 07:30:05	Coimbatore
655	33	TAMIL NADU	570	CUDDALORE	Administrator	2020-09-16 07:30:05	Cuddalore
656	33	TAMIL NADU	571	DHARMAPURI	Administrator	2020-09-16 07:30:05	Dharmapuri
657	33	TAMIL NADU	572	DINDIGUL	Administrator	2020-09-16 07:30:05	Dindigul
658	33	TAMIL NADU	573	ERODE	Administrator	2020-09-16 07:30:05	Erode
659	33	TAMIL NADU	574	KANCHIPURAM	Administrator	2020-09-16 07:30:05	Kancheepuram
660	33	TAMIL NADU	575	KANNIYAKUMARI	Administrator	2020-09-16 07:30:05	Kanniyakumari
661	33	TAMIL NADU	576	KARUR	Administrator	2020-09-16 07:30:05	Karur
662	33	TAMIL NADU	577	KRISHNAGIRI	Administrator	2020-09-16 07:30:05	Krishnagiri
663	33	TAMIL NADU	578	MADURAI	Administrator	2020-09-16 07:30:05	Madurai
664	33	TAMIL NADU	579	NAGAPATTINAM	Administrator	2020-09-16 07:30:05	Nagapattinam
665	33	TAMIL NADU	580	NAMAKKAL	Administrator	2020-09-16 07:30:05	Namakkal
666	33	TAMIL NADU	581	PERAMBALUR	Administrator	2020-09-16 07:30:05	Perambalur
667	33	TAMIL NADU	582	PUDUKKOTTAI	Administrator	2020-09-16 07:30:05	Pudukkottai
668	33	TAMIL NADU	583	RAMANATHAPURAM	Administrator	2020-09-16 07:30:05	Ramanathapuram
669	33	TAMIL NADU	584	SALEM	Administrator	2020-09-16 07:30:05	Salem
670	33	TAMIL NADU	585	SIVAGANGA	Administrator	2020-09-16 07:30:05	Sivaganga
671	33	TAMIL NADU	586	THANJAVUR	Administrator	2020-09-16 07:30:05	Thanjavur
672	33	TAMIL NADU	587	THE NILGIRIS	Administrator	2020-09-16 07:30:05	The Nilgiris
673	33	TAMIL NADU	588	THENI	Administrator	2020-09-16 07:30:05	Theni
674	33	TAMIL NADU	589	THIRUVALLUR	Administrator	2020-09-16 07:30:05	Thiruvallur
675	33	TAMIL NADU	590	THIRUVARUR	Administrator	2020-09-16 07:30:05	Thiruvarur
676	33	TAMIL NADU	591	TIRUCHIRAPPALLI	Administrator	2020-09-16 07:30:05	Tiruchirappalli
677	33	TAMIL NADU	592	TIRUNELVELI	Administrator	2020-09-16 07:30:05	Tirunelveli
678	33	TAMIL NADU	593	TIRUVANNAMALAI	Administrator	2020-09-16 07:30:05	Tiruvannamalai
679	33	TAMIL NADU	594	TUTICORIN	Administrator	2020-09-16 07:30:05	Thoothukkudi
680	33	TAMIL NADU	595	VELLORE	Administrator	2020-09-16 07:30:05	Vellore
681	33	TAMIL NADU	596	VILLUPURAM	Administrator	2020-09-16 07:30:05	Viluppuram
682	33	TAMIL NADU	597	VIRUDHUNAGAR	Administrator	2020-09-16 07:30:05	Virudhunagar
683	33	TAMIL NADU	610	ARIYALUR	Administrator	2020-09-16 07:30:05	Ariyalur
684	33	TAMIL NADU	634	TIRUPPUR	Administrator	2020-09-16 07:30:05	Tiruppur
685	33	TAMIL NADU	729	KALLAKURICHI	Administrator	2020-09-16 07:30:05	Kallakurichi
686	33	TAMIL NADU	730	CHENGALPATTU	Administrator	2020-09-16 07:30:05	Chengalpattu
687	33	TAMIL NADU	731	RANIPET	Administrator	2020-09-16 07:30:05	Ranipet
688	33	TAMIL NADU	732	TIRUPATHUR	Administrator	2020-09-16 07:30:05	Tirupathur
689	33	TAMIL NADU	733	TENKASI	Administrator	2020-09-16 07:30:05	Tenkasi
690	34	PUDUCHERRY	598	KARAIKAL	Administrator	2020-09-16 07:30:05	Karaikal
691	34	PUDUCHERRY	599	MAHE	Administrator	2020-09-16 07:30:05	Mahe
692	34	PUDUCHERRY	600	PONDICHERRY	Administrator	2020-09-16 07:30:05	Pondicherry
693	34	PUDUCHERRY	601	YANAM	Administrator	2020-09-16 07:30:05	Yanam
697	36	TELANGANA	501	ADILABAD	Administrator	2020-09-16 07:30:05	Adilabad
698	36	TELANGANA	507	HYDERABAD	Administrator	2020-09-16 07:30:05	Hyderabad
699	36	TELANGANA	508	KARIMNAGAR	Administrator	2020-09-16 07:30:05	Karimnagar
700	36	TELANGANA	509	KHAMMAM	Administrator	2020-09-16 07:30:05	Khammam
701	36	TELANGANA	512	MAHABUBNAGAR	Administrator	2020-09-16 07:30:05	Mahabubnagar
702	36	TELANGANA	513	MEDAK	Administrator	2020-09-16 07:30:05	Medak
703	36	TELANGANA	514	NALGONDA	Administrator	2020-09-16 07:30:05	Nalgonda
704	36	TELANGANA	516	NIZAMABAD	Administrator	2020-09-16 07:30:05	Nizamabad
705	36	TELANGANA	518	RANGA REDDY	Administrator	2020-09-16 07:30:05	Ranga Reddy
706	36	TELANGANA	522	WARANGAL RURAL	Administrator	2020-09-16 07:30:05	Warangal
707	36	TELANGANA	680	NIRMAL	Administrator	2020-09-16 07:30:05	Nirmal
708	36	TELANGANA	681	JAGITIAL	Administrator	2020-09-16 07:30:05	Jagitial
709	36	TELANGANA	682	PEDDAPALLI	Administrator	2020-09-16 07:30:05	Peddapalli
710	36	TELANGANA	683	RAJANNA SIRCILLA	Administrator	2020-09-16 07:30:05	Rajanna Sircilla
711	36	TELANGANA	684	MANCHERIAL	Administrator	2020-09-16 07:30:05	Mancherial
712	36	TELANGANA	685	KAMAREDDY	Administrator	2020-09-16 07:30:05	Kamareddy
713	36	TELANGANA	686	WARANGAL URBAN	Administrator	2020-09-16 07:30:05	Hanumakonda
714	36	TELANGANA	687	JAYASHANKAR BHUPALAPALLY	Administrator	2020-09-16 07:30:05	Jayashankar Bhupalapally
715	36	TELANGANA	688	MAHABUBABAD	Administrator	2020-09-16 07:30:05	Mahabubabad
716	36	TELANGANA	689	JANGOAN	Administrator	2020-09-16 07:30:05	Jangoan
717	36	TELANGANA	690	BHADRADRI KOTHAGUDEM	Administrator	2020-09-16 07:30:05	Bhadradri Kothagudem
718	36	TELANGANA	691	SANGAREDDY	Administrator	2020-09-16 07:30:05	Sangareddy
719	36	TELANGANA	692	SIDDIPET	Administrator	2020-09-16 07:30:05	Siddipet
720	36	TELANGANA	693	WANAPARTHY	Administrator	2020-09-16 07:30:05	Wanaparthy
721	36	TELANGANA	694	NAGARKURNOOL	Administrator	2020-09-16 07:30:05	Nagarkurnool
722	36	TELANGANA	695	JOGULAMBA GADWAL	Administrator	2020-09-16 07:30:05	Jogulamba Gadwal
723	36	TELANGANA	696	SURYAPET	Administrator	2020-09-16 07:30:05	Suryapet
724	36	TELANGANA	697	YADADRI BHUVANAGIRI	Administrator	2020-09-16 07:30:05	Yadadri Bhuvanagiri
725	36	TELANGANA	698	VIKARABAD	Administrator	2020-09-16 07:30:05	Vikarabad
726	36	TELANGANA	699	KUMURAM BHEEM ASIFABAD	Administrator	2020-09-16 07:30:05	Kumuram Bheem Asifabad
727	36	TELANGANA	700	MEDCHAL MALKAJGIRI	Administrator	2020-09-16 07:30:05	Medchal Malkajgiri
728	36	TELANGANA	720	MULUGU	Administrator	2020-09-16 07:30:05	Mulugu
729	36	TELANGANA	721	NARAYANPET	Administrator	2020-09-16 07:30:05	Narayanpet
735	3	PUNJAB	737	MALERKOTLA	Administrator	2020-09-16 07:30:05	Malerkotla
736	11	SIKKIM	741	PAKYONG	Administrator	2022-08-19 18:09:01	Pakyong
737	11	SIKKIM	742	SORENG	Administrator	2022-08-19 18:09:43	Soreng
738	28	ANDHRA PRADESH	754	SRI SATHYA SAI	Administrator	2022-08-24 17:40:19	Sri Sathya Sai
739	28	ANDHRA PRADESH	745	ALLURI SITHARAMA RAJU	Administrator	2022-08-24 17:56:16	Alluri Sitharama Raju
740	28	ANDHRA PRADESH	744	ANAKAPALLI	Administrator	2022-08-24 17:57:16	Anakapalli
741	28	ANDHRA PRADESH	753	ANNAMAYYA	Administrator	2022-08-24 18:21:15	Annamayya
742	28	ANDHRA PRADESH	750	BAPATLA	Administrator	2022-08-24 18:22:29	Bapatla
743	28	ANDHRA PRADESH	748	ELURU	Administrator	2022-08-24 18:23:19	Eluru
744	28	ANDHRA PRADESH	746	KAKINADA	Administrator	2022-08-24 18:25:48	Kakinada
745	28	ANDHRA PRADESH	747	KONASEEMA	Administrator	2022-08-24 18:27:34	Dr. B.R. Ambedkar Konaseema
746	28	ANDHRA PRADESH	755	NANDYAL	Administrator	2022-08-24 18:29:24	Nandyal
747	28	ANDHRA PRADESH	749	NTR	Administrator	2022-08-24 18:30:18	Ntr
748	28	ANDHRA PRADESH	751	PALNADU	Administrator	2022-08-24 18:31:19	Palnadu
749	28	ANDHRA PRADESH	743	PARVATHIPURAM MANYAM	Administrator	2022-08-24 18:32:24	Parvathipuram Manyam
750	28	ANDHRA PRADESH	752	TIRUPATI	Administrator	2022-08-24 18:33:57	Tirupati
751	33	TAMIL NADU	735	MAYILADUTHURAI	Administrator	2022-09-14 17:48:25	Mayiladuthurai
752	13	NAGALAND	758	Chumoukedima	\N	2022-12-23 02:58:25	Chumoukedima
753	13	NAGALAND	244	DIMAPUR	\N	2022-12-23 02:58:25	Dimapur
754	13	NAGALAND	614	KIPHIRE	\N	2022-12-23 02:58:25	Kiphire
755	13	NAGALAND	245	KOHIMA	\N	2022-12-23 02:58:25	Kohima
756	13	NAGALAND	615	LONGLENG	\N	2022-12-23 02:58:25	Longleng
757	13	NAGALAND	246	MOKOKCHUNG	\N	2022-12-23 02:58:25	Mokokchung
758	13	NAGALAND	247	MON	\N	2022-12-23 02:58:25	Mon
759	13	NAGALAND	764	Niuland	\N	2022-12-23 02:58:25	Niuland
760	13	NAGALAND	736	Noklak	\N	2022-12-23 02:58:25	Noklak
761	13	NAGALAND	613	PEREN	\N	2022-12-23 02:58:25	Peren
762	13	NAGALAND	248	PHEK	\N	2022-12-23 02:58:25	Phek
763	13	NAGALAND	757	Tseminyu	\N	2022-12-23 02:58:25	Tseminyu
764	13	NAGALAND	249	TUENSANG	\N	2022-12-23 02:58:25	Tuensang
765	13	NAGALAND	250	WOKHA	\N	2022-12-23 02:58:25	Wokha
766	13	NAGALAND	251	ZUNHEBOTO	\N	2022-12-23 02:58:25	Zunheboto
767	15	Mizoram	261	Aizawl	\N	2024-02-26 08:27:11	Aizawl
768	15	Mizoram	262	Champhai	\N	2024-02-26 08:27:11	Champhai
769	15	Mizoram	726	Hnahthial	\N	2024-02-26 08:27:11	Hnahthial
770	15	Mizoram	728	Khawzawl	\N	2024-02-26 08:27:11	Khawzawl
771	15	Mizoram	263	Kolasib	\N	2024-02-26 08:27:11	Kolasib
772	15	Mizoram	264	Lawngtlai	\N	2024-02-26 08:27:11	Lawngtlai
773	15	Mizoram	265	Lunglei	\N	2024-02-26 08:27:11	Lunglei
774	15	Mizoram	266	Mamit	\N	2024-02-26 08:27:11	Mamit
775	15	Mizoram	727	Saitual	\N	2024-02-26 08:27:11	Saitual
776	15	Mizoram	268	Serchhip	\N	2024-02-26 08:27:11	Serchhip
777	15	Mizoram	267	Siaha	\N	2024-02-26 08:27:11	Siaha
778	17	Meghalaya	740	Eastern West Khasi Hills	\N	2024-02-26 08:27:11	Eastern West Khasi Hills
779	17	Meghalaya	273	East Garo Hills	\N	2024-02-26 08:27:11	East Garo Hills
780	17	Meghalaya	657	East Jaintia Hills	\N	2024-02-26 08:27:11	East Jaintia Hills
781	17	Meghalaya	274	East Khasi Hills	\N	2024-02-26 08:27:11	East Khasi Hills
782	17	Meghalaya	656	North Garo Hills	\N	2024-02-26 08:27:11	North Garo Hills
783	17	Meghalaya	276	Ri Bhoi	\N	2024-02-26 08:27:11	Ri Bhoi
784	17	Meghalaya	277	South Garo Hills	\N	2024-02-26 08:27:11	South Garo Hills
785	17	Meghalaya	663	South West Garo Hills	\N	2024-02-26 08:27:11	South West Garo Hills
786	17	Meghalaya	658	South West Khasi Hills	\N	2024-02-26 08:27:11	South West Khasi Hills
787	17	Meghalaya	278	West Garo Hills	\N	2024-02-26 08:27:11	West Garo Hills
788	17	Meghalaya	275	West Jaintia Hills	\N	2024-02-26 08:27:11	West Jaintia Hills
789	17	Meghalaya	279	West Khasi Hills	\N	2024-02-26 08:27:11	West Khasi Hills
790	35	Andaman And Nicobar Islands	603	Nicobars	\N	2024-05-09 12:50:43	Nicobars
791	35	Andaman And Nicobar Islands	632	North And Middle Andaman	\N	2024-05-09 12:50:43	North And Middle Andaman
792	35	Andaman And Nicobar Islands	602	South Andamans	\N	2024-05-09 12:50:43	South Andamans
793	12	Arunachal Pradesh	628	Anjaw	\N	2024-05-09 12:50:43	Anjaw
794	12	Arunachal Pradesh	229	Changlang	\N	2024-05-09 12:50:43	Changlang
795	12	Arunachal Pradesh	230	Dibang Valley	\N	2024-05-09 12:50:43	Dibang Valley
796	12	Arunachal Pradesh	231	East Kameng	\N	2024-05-09 12:50:43	East Kameng
797	12	Arunachal Pradesh	232	East Siang	\N	2024-05-09 12:50:43	East Siang
798	12	Arunachal Pradesh	718	Kamle	\N	2024-05-09 12:50:43	Kamle
799	12	Arunachal Pradesh	677	Kra Daadi	\N	2024-05-09 12:50:43	Kra Daadi
800	12	Arunachal Pradesh	233	Kurung Kumey	\N	2024-05-09 12:50:43	Kurung Kumey
801	12	Arunachal Pradesh	724	Leparada	\N	2024-05-09 12:50:43	Leparada
802	12	Arunachal Pradesh	234	Lohit	\N	2024-05-09 12:50:43	Lohit
803	12	Arunachal Pradesh	666	Longding	\N	2024-05-09 12:50:43	Longding
804	12	Arunachal Pradesh	235	Lower Dibang Valley	\N	2024-05-09 12:50:43	Lower Dibang Valley
805	12	Arunachal Pradesh	719	Lower Siang	\N	2024-05-09 12:50:43	Lower Siang
806	12	Arunachal Pradesh	236	Lower Subansiri	\N	2024-05-09 12:50:43	Lower Subansiri
807	12	Arunachal Pradesh	678	Namsai	\N	2024-05-09 12:50:43	Namsai
808	12	Arunachal Pradesh	723	Pakke Kessang	\N	2024-05-09 12:50:43	Pakke Kessang
809	12	Arunachal Pradesh	237	Papum Pare	\N	2024-05-09 12:50:43	Papum Pare
810	12	Arunachal Pradesh	725	Shi Yomi	\N	2024-05-09 12:50:43	Shi Yomi
811	12	Arunachal Pradesh	679	Siang	\N	2024-05-09 12:50:43	Siang
812	12	Arunachal Pradesh	238	Tawang	\N	2024-05-09 12:50:43	Tawang
813	12	Arunachal Pradesh	239	Tirap	\N	2024-05-09 12:50:43	Tirap
814	12	Arunachal Pradesh	240	Upper Siang	\N	2024-05-09 12:50:43	Upper Siang
815	12	Arunachal Pradesh	241	Upper Subansiri	\N	2024-05-09 12:50:43	Upper Subansiri
816	12	Arunachal Pradesh	242	West Kameng	\N	2024-05-09 12:50:43	West Kameng
817	12	Arunachal Pradesh	243	West Siang	\N	2024-05-09 12:50:43	West Siang
818	37	Ladakh	6	Kargil	\N	2024-05-09 12:50:43	Kargil
819	37	Ladakh	9	Leh Ladakh	\N	2024-05-09 12:50:43	Leh Ladakh
820	31	Lakshadweep	553	Lakshadweep District	\N	2024-05-09 12:50:43	Lakshadweep District
821	38	The Dadra And Nagar Haveli And Daman And Diu	465	Dadra And Nagar Haveli	\N	2024-05-09 12:55:27	Dadra And Nagar Haveli
822	38	The Dadra And Nagar Haveli And Daman And Diu	463	Daman	\N	2024-05-09 12:55:27	Daman
823	38	The Dadra And Nagar Haveli And Daman And Diu	464	Diu	\N	2024-05-09 12:55:27	Diu
824	18	Assam	739	Bajali	\N	2024-05-16 04:49:07	Bajali
825	18	Assam	756	Tamulpur	\N	2024-05-16 04:49:07	Tamulpur
826	22	Chhattisgarh	759	Khairagarh Chhuikhadan Gandai	\N	2024-05-16 04:49:07	Khairagarh-Chhuikhadan-Gandai
827	22	Chhattisgarh	760	Manendragarh Chirmiri Bharatpur Mcb	\N	2024-05-16 04:49:07	Manendragarh-Chirmiri-Bharatpur(M C B)
828	22	Chhattisgarh	761	Mohla Manpur Ambagarh Chouki	\N	2024-05-16 04:49:07	Mohla-Manpur-Ambagarh Chouki
829	22	Chhattisgarh	762	Sakti	\N	2024-05-16 04:49:07	Sakti
830	22	Chhattisgarh	763	Sarangarh Bilaigarh	\N	2024-05-16 04:49:07	Sarangarh-Bilaigarh
831	29	Karnataka	738	Vijayanagar	\N	2024-05-16 04:49:07	Vijayanagar
832	23	Madhya Pradesh	784	Maihar	\N	2024-05-16 04:49:07	Maihar
833	23	Madhya Pradesh	766	MAUGANJ	\N	2024-05-16 04:49:07	MAUGANJ
834	23	Madhya Pradesh	785	Pandhurna	\N	2024-05-16 04:49:07	Pandhurna
835	13	Nagaland	765	Shamator	\N	2024-05-16 04:49:07	Shamator
836	8	Rajasthan	776	Anupgarh	\N	2024-05-16 04:49:07	Anupgarh
837	8	Rajasthan	775	Balotra	\N	2024-05-16 04:49:07	Balotra
838	8	Rajasthan	774	Beawar	\N	2024-05-16 04:49:07	Beawar
839	8	Rajasthan	767	Deeg	\N	2024-05-16 04:49:07	Deeg
840	8	Rajasthan	768	Didwana-Kuchaman	\N	2024-05-16 04:49:07	Didwana-Kuchaman
841	8	Rajasthan	769	Dudu	\N	2024-05-16 04:49:07	Dudu
842	8	Rajasthan	771	Gangapurcity	\N	2024-05-16 04:49:08	Gangapurcity
843	8	Rajasthan	783	Jaipur (Gramin)	\N	2024-05-16 04:49:08	Jaipur (Gramin)
844	8	Rajasthan	778	Jodhpur (Gramin)	\N	2024-05-16 04:49:08	Jodhpur (Gramin)
845	8	Rajasthan	781	Kekri	\N	2024-05-16 04:49:08	Kekri
846	8	Rajasthan	770	Khairthal-Tijara	\N	2024-05-16 04:49:08	Khairthal-Tijara
847	8	Rajasthan	782	Kotputli-Behror	\N	2024-05-16 04:49:08	Kotputli-Behror
848	8	Rajasthan	773	Neem Ka Thana	\N	2024-05-16 04:49:08	Neem Ka Thana
849	8	Rajasthan	772	Phalodi	\N	2024-05-16 04:49:08	Phalodi
850	8	Rajasthan	777	Salumbar	\N	2024-05-16 04:49:08	Salumbar
851	8	Rajasthan	779	Sanchore	\N	2024-05-16 04:49:08	Sanchore
852	8	Rajasthan	780	Shahpura	\N	2024-05-16 04:49:08	Shahpura
\.


--
-- Data for Name: documents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.documents (id, assets_id, parent_menu_id, title, description, document_type, document_url, publish_start_date, publish_end_date, sortorder, active, created_by, updated_by, created_at, updated_at) FROM stdin;
6	12	2	FAQ Hindi	\N	1	\N	\N	\N	\N	0	1	\N	2026-01-20 15:25:57	2026-10-30 08:00:09
2	\N	2	Iran Cultural Week in Russia	The Iran National Orchestra opened Iran Cultural Week at Moscowâ€™s Bolshoi Theater, presenting Iranian musical heritage alongside classic compositions, fine handicrafts, and visual arts.	2	https://www.tehrantimes.com/news/530558/Iran-National-Orchestra-opens-Iran-Cultural-Week-at-Moscow-s	2026-10-30 07:50:00	2027-12-30 07:50:00	\N	0	1	1	2026-01-20 15:21:40	2026-12-08 14:09:48
3	33	2	LKA 65th National Exhibition of Art	Announcement and official submission guidelines relating to the 65th National Exhibition of Art under the Lalit Kala Akademi, Ministry of Culture.	1	\N	2026-10-30 07:52:00	2027-12-30 07:52:00	\N	0	1	1	2026-01-20 15:23:22	2026-12-08 14:09:53
4	\N	2	BRICS Theatre Festival 2026	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2	https://nsd.gov.in/delhi/index.php/brics-theatre-festival-2026/	2026-10-12 07:52:00	2027-11-30 07:53:00	\N	0	1	1	2026-01-20 15:24:34	2026-12-08 14:09:58
\.


--
-- Data for Name: email_otps; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.email_otps (id, email, purpose, otp_hash, attempts, expires_at, last_sent_at, verified_at, created_at, updated_at) FROM stdin;
6	ashiku03@gmail.com	registration	$2y$12$fNxXW2cQ/V.2SPkQP3kPTOf.cmQselkxiDrz4IQh0HxlRTBuXb6Di	0	2026-11-09 12:35:30	2026-11-09 12:25:30	\N	2026-11-09 12:23:48	2026-11-09 12:25:30
7	ashi@gmial.com	registration	$2y$12$EbRQd.o3mE6jaGuhDuziwu31qNUqUDqkm6MfvTRzryNPTRS2Jp.p.	0	2026-11-09 12:36:27	2026-11-09 12:26:27	\N	2026-11-09 12:26:27	2026-11-09 12:26:27
8	rest@gmial.com	registration	$2y$12$dErM3tuTb6z4rHpAqn8MAOlau9M5Jkb0VBhzS2eJ2JO2sJI/lLfWe	0	2026-11-09 12:38:30	2026-11-09 12:28:30	\N	2026-11-09 12:28:30	2026-11-09 12:28:30
9	test@hmial.com	registration	$2y$12$uv5LIMGuWKq1dOmRGh8TOOdalITveGzTQZnNLtVM7sZpfpfIdG1Yi	0	2026-11-09 12:41:34	2026-11-09 12:31:34	\N	2026-11-09 12:30:31	2026-11-09 12:31:34
10	tesr@gmail.com	registration	$2y$12$Fy4BtMUvjGjB6v0ddV7lyeiH/b.IuaO40UMYzirzfwrY0vgGh9T7m	0	2026-11-09 16:21:03	2026-11-09 16:11:03	\N	2026-11-09 16:11:03	2026-11-09 16:11:03
11	test@gmial.com	registration	$2y$12$EGgtxpqss2vdEqdNsVOby.wNKLgNzaujpDDt9LIq6coxF0YMKc0Dy	0	2026-11-09 17:54:28	2026-11-09 17:54:17	2026-11-09 17:54:28	2026-11-09 16:13:02	2026-11-09 17:54:28
13	dishankshrma.ba@gmail.com	registration	$2y$12$9syHcHhA/fQVbzO4jkRymuxNPju2zp/ScvWzIMzS6/1/OMaF6B8OK	0	2026-11-12 18:44:42	2026-11-12 18:34:42	2026-11-12 18:34:59	2026-11-12 18:34:42	2026-11-12 18:34:59
21	fhsdfsdfjhsdhfhs@gmail.com	registration	$2y$12$B63T6jz.OEyrAqTTzZlC.Ona0X6yZPrDbUkftoT/Izs8EhtzI2S5G	0	2026-11-28 11:19:24	2026-11-28 11:09:24	\N	2026-11-28 11:09:24	2026-11-28 11:09:24
22	fdgdfgd@gmail.com	registration	$2y$12$L0NGCo1Bhc6jUe992pIJTeRuY7atY0AZCdM1beVfR4b5fZ8UCxDTm	0	2026-11-28 11:29:20	2026-11-28 11:19:20	2026-11-28 11:21:13	2026-11-28 11:19:20	2026-11-28 11:21:13
23	ghfghfghfghfgh@gma.com	registration	$2y$12$kJeTwUT0UUcl4trQLpMjUu1WpJqRmr2KJgrEBO.05OPYlJ50Ki0oG	0	2026-11-28 19:53:27	2026-11-28 19:43:27	2026-11-28 19:43:41	2026-11-28 19:43:27	2026-11-28 19:43:41
24	dfdgdfgfd@gma.in	registration	$2y$12$iKazGhxXpOseuuy6PazCwu.M5TjvEVUzcewttAtMYFemeahhZ6dly	0	2026-11-28 20:57:58	2026-11-28 20:47:58	2026-11-28 20:48:07	2026-11-28 20:47:58	2026-11-28 20:48:07
33	dfgjkdfghjdfj@gdfg.fgh	registration	$2y$12$sKOLnhQunywo7WCCWze8jePMiM3dzR3rPPRMebhdzjZa4E.geGPVu	0	2026-12-02 15:10:57	2026-12-02 15:00:57	2026-12-02 15:01:02	2026-12-02 14:59:48	2026-12-02 15:01:02
94	singhom896@gmail.com	account_deletion	$2y$12$Kk28U0NRP8c4K0Px9fKPnOZE1nnoIpNg3e95S808qYXs76QNW.B.m	0	2026-12-22 17:34:56	2026-12-22 17:24:56	\N	2026-12-22 17:24:56	2026-12-22 17:24:56
\.


--
-- Data for Name: engagement_partner_profiles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.engagement_partner_profiles (id, user_id, organisation_name, partner_type, contact_person, designation, description, address, state_id, district_id, city, pincode, official_email, contact_number, website, logo_path, document_path, document_name, completed_at, verified_at, verified_by, created_at, updated_at, social_links, document_no) FROM stdin;
6	114	APR Grand Hotel	Event Organiser	eyJpdiI6IjlIVUQ1RUc5eHFIODhqQnFIWHBETHc9PSIsInZhbHVlIjoiTWU2eE5mZFZaOHZIVHJXcTloU1Fndz09IiwibWFjIjoiNzE5OWM0NjNlNmVmNWFkNTgzYzJhMmZjMTJkYTJjZjNhOGY0OTFlMGJkNjFlNDVhY2EwYzY0OTJlYWM3MjJlZiIsInRhZyI6IiJ9	Event Manager	demo Organisation Description demo Organisation Description demo Organisation Description	eyJpdiI6Ijl0MG5mRlgrbi9acUU3RVBKMzhUN3c9PSIsInZhbHVlIjoibmVtazVtWGVQMytNdFVPTnFZUGhPTVloZ2FlWTNLeitvUDcyMmNDRnd5dz0iLCJtYWMiOiI0MWMxNjYxNWJmNjgwMTkxM2Y3NzFiMTE3YWU4YmYxYjZlYmQ4MzIyYzBjNjU5MDRhMzIxYWFiYTkyZmQ1NzAwIiwidGFnIjoiIn0=	7	98	Dwarka	110045	eyJpdiI6IkVMKzI1T3ErNXRGOWQ2ZWpiQVUwMmc9PSIsInZhbHVlIjoiVk9OZURmUWZjQUdoWXZhL1ZSaVRVdm9rM2JUVWRNdlhTREVFeHdzdTNyZz0iLCJtYWMiOiJmZDhiNWI5YWFlMDc5NjMzNGY4ODk3MmRkYWNlZWYxNjA5MjU3ODM4NjJlOWY2NDhiOWFmY2M3NmM4NmQwYjUxIiwidGFnIjoiIn0=	eyJpdiI6IjV2SHJ3T1UrczNqdHBEbTdxUUJMVUE9PSIsInZhbHVlIjoiUzlpMHV3b1E3WW5JMndBSVdLQ25jZz09IiwibWFjIjoiMjQ2MTI0NWFiMWE0NzUyNDNhMzQxYjA2OGJlMDM3ZWQyOWZlMmFmMzNhOTQyY2U2Nzg5MWExMDRlZTYxYzNkYiIsInRhZyI6IiJ9	\N	partners/B4saSLMp8Tml8jxLHWLU9Jd5Pfaf0XMwHfancWCP.webp	kyc/partners/Osy4fsXckcSq0Z4tLulw6cJXSgFuGKAQXOzShAGy.pdf	any	2026-11-25 10:38:41	2026-12-01 14:57:41	1	2026-11-25 10:33:36	2026-12-16 11:18:47	\N	eyJpdiI6IjI3YzkvTUZlTE8yb2xGNlBGUWxNZEE9PSIsInZhbHVlIjoiYTh1Q1NSYUJ4SlZWTTM4QXNac1pqZz09IiwibWFjIjoiNGNkMjU1MzNjNjY3N2JiNDYwMWM2ZDQ5MWFiMTc5NWY4NzBjZWM5YWQzY2YzMzkxN2I4YjJkNWRiOWQwNmFkYSIsInRhZyI6IiJ9
\.


--
-- Data for Name: event_country_states; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.event_country_states (country_id, state_code) FROM stdin;
104	1
104	2
104	3
104	4
104	5
104	6
104	7
104	8
104	9
104	10
104	11
104	12
104	13
104	14
104	15
104	16
104	17
104	18
104	19
104	20
104	21
104	22
104	23
104	24
104	27
104	28
104	29
104	30
104	31
104	32
104	33
104	34
104	35
104	36
104	37
104	38
\.


--
-- Data for Name: event_media; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.event_media (id, event_id, assets_id, media_type, video_url, caption, is_active, created_by, updated_by, created_at, updated_at) FROM stdin;
3	1	26	photo	\N	BRICS Youth Art Festival	1	1	\N	2026-10-16 11:40:35	2026-10-16 11:40:35
4	2	27	photo	\N	BRICS Film Forum	1	1	\N	2026-10-16 11:41:25	2026-10-16 11:41:25
5	4	28	photo	\N	BRICS Visual Arts Exhibition	1	1	\N	2026-10-16 11:45:32	2026-10-16 11:45:32
6	3	29	photo	\N	BRICS Traditional Music Conclave	1	1	\N	2026-10-16 11:45:49	2026-10-16 11:45:49
7	5	30	photo	\N	BRICS Film Forum	1	1	\N	2026-10-16 11:47:58	2026-10-16 11:47:58
8	8	31	photo	\N	Caption	0	7	7	2026-10-28 20:34:14	2026-10-28 20:34:54
9	8	32	video	\N	Caption	0	7	7	2026-10-28 20:34:43	2026-10-28 20:34:51
10	1	38	video	\N	Event Media	1	1	\N	2026-11-02 09:49:32	2026-11-02 09:49:32
11	1	\N	youtube	zq8rolkJD4Y	BRICS OPENING: 13 October, 2026	1	1	\N	2026-11-02 09:51:01	2026-11-02 09:51:01
12	1	39	photo	\N	Test 2	1	1	\N	2026-11-03 10:59:40	2026-11-03 10:59:40
13	1	40	photo	\N	BRICS Youth Art Festival fourth	1	1	\N	2026-11-03 11:01:35	2026-11-03 11:01:35
14	1	41	photo	\N	BRICS Youth Art Festival Five	1	1	\N	2026-11-03 11:01:55	2026-11-03 11:01:55
15	1	\N	youtube	tLQKELJl-88	BRICS Summit 2026	1	1	\N	2026-11-03 11:03:57	2026-11-03 11:03:57
16	1	\N	youtube	zq8rolkJD4Y	BRICS OPENING: 13 October, 2026	1	1	\N	2026-11-03 11:05:28	2026-11-03 11:05:28
\.


--
-- Data for Name: events; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.events (id, country_id, region_id, city, title, venue, event_description, event_date, event_time, event_end_date, event_end_time, organised_by, mobile, other_mobile, email, address, pincode, created_by, updated_by, created_at, updated_at, is_active, is_deleted, deleted_by, deleted_at, lang_id, state_id, district_id) FROM stdin;
7	104	6	yttt	Forward Interactions Director	Stella labore adopto usus denuo praesentium viriliter abutor.	<p style="margin-left:0px;">A significant initiative of Indiaâ€™s BRICS Chairship in 2026 was to create and develop an Artist Registry on a pilot basis for voluntarily participating BRICS members. The initiative was adopted by BRICS Member and Partner Countries through the Declaration of the XI BRICS Culture Ministersâ€™ Meeting, adopted in Bhopal on 8 August 2026. It was subsequently reflected in the New Delhi Declaration adopted by BRICS Leaders at the XVIII BRICS Summit on 12 September 2026.</p><p style="margin-left:0px;">&nbsp;</p><p style="margin-left:0px;">The BRICS Artist Registry is a pilot initiative designed to connect artists, performers, craftspeople and cultural organisations across participating BRICS countries. It provides a voluntary digital space to discover artistic talent, enhance professional visibility, and encourage cultural exchange and collaboration.</p>	2026-02-23 16:24:00	16:24	2026-10-29 00:00:00	02:23	Lonnie_Schiller78	638	\N	your.email+fakedata59624@gmail.com	8385 Lee Street	53396-0609	7	7	2026-10-28 20:23:30	2026-10-28 20:54:17	0	1	7	2026-10-29 02:24:17	1	\N	\N
1	104	\N	\N	BRICS Youth Art Festival	BRICS Youth Art Festival	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2027-09-10 12:27:00	12:27	\N	\N	Organised	9876543210	\N	test@gmail.com	Kartavya Bhavan - 2, New Delhi	110001	1	1	2026-10-16 05:57:54	2026-11-29 16:50:37	0	1	1	2026-11-29 16:50:37	1	7	77
3	104	\N	\N	BRICS Traditional Music Conclave	BRICS Traditional Music Conclave	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2027-10-05 12:27:00	12:27	\N	\N	Organised	9876543210	\N	test@gmail.com	Kartavya Bhavan - 2, New Delhi	110001	1	1	2026-10-16 05:57:54	2026-11-29 16:50:41	0	1	1	2026-11-29 16:50:41	1	11	225
2	104	\N	\N	BRICS Film Forum	BRICS Film Forum	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2027-09-22 12:27:00	12:27	\N	\N	Organised	9876543210	\N	test@gmail.com	Kartavya Bhavan - 2, New Delhi	110001	1	1	2026-10-16 05:57:54	2026-11-29 16:50:45	0	1	1	2026-11-29 16:50:45	1	27	482
4	104	\N	\N	BRICS Visual Arts Exhibition	BRICS Visual Arts Exhibition	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2027-10-18 12:27:00	12:27	\N	\N	Organised	9876543210	\N	test@gmail.com	Kartavya Bhavan - 2, New Delhi	110001	1	1	2026-10-16 05:57:54	2026-11-29 16:50:49	0	1	1	2026-11-29 16:50:49	1	7	77
5	104	\N	\N	BRICS Creative Entrepreneurs Meet	BRICS Creative Entrepreneurs Meet	The Ministry of Culture, Government of India, presents the BRICS Theatre Festival 2026, bringing theatrical traditions, contemporary expressions and cultural narratives from BRICS Member and Partner Countries to one shared stage.	2027-11-30 12:27:00	12:27	\N	\N	Organised	9876543210	\N	test@gmail.com	Kartavya Bhavan - 2, New Delhi	110001	1	1	2026-10-16 05:57:54	2026-11-29 16:50:54	0	1	1	2026-11-29 16:50:54	1	30	551
8	104	26	Rancho Cordova	Investor Intranet Administrator	Deduco bis tamquam sumo corrigo valeo.	<p style="margin-left:0px;">A significant initiative of Indiaâ€™s BRICS Chairship in 2026 was to create and develop an Artist Registry on a pilot basis for voluntarily participating BRICS members. The initiative was adopted by BRICS Member and Partner Countries through the Declaration of the XI BRICS Culture Ministersâ€™ Meeting, adopted in Bhopal on 8 August 2026. It was subsequently reflected in the New Delhi Declaration adopted by BRICS Leaders at the XVIII BRICS Summit on 12 September 2026.</p><p style="margin-left:0px;">&nbsp;</p><p style="margin-left:0px;">The BRICS Artist Registry is a pilot initiative designed to connect artists, performers, craftspeople and cultural organisations across participating BRICS countries. It provides a voluntary digital space to discover artistic talent, enhance professional visibility, and encourage cultural exchange and collaboration.</p>	2027-01-03 01:32:00	01:32	2027-09-27 00:00:00	14:11	Grace62	382	\N	your.email+fakedata16721@gmail.com	25509 Cathrine Fork	48446-8134	7	128	2026-10-28 20:30:47	2026-12-03 18:23:21	1	0	\N	\N	1	\N	\N
6	104	\N	\N	Product Applications Manager	Consequuntur perspiciatis solitudo correptius vobis utpote angustus.	<p style="margin-left:0px;">A significant initiative of Indiaâ€™s BRICS Chairship in 2026 was to create and develop an Artist Registry on a pilot basis for voluntarily participating BRICS members. The initiative was adopted by BRICS Member and Partner Countries through the Declaration of the XI BRICS Culture Ministersâ€™ Meeting, adopted in Bhopal on 8 August 2026. It was subsequently reflected in the New Delhi Declaration adopted by BRICS Leaders at the XVIII BRICS Summit on 12 September 2026.</p><p style="margin-left:0px;">The BRICS Artist Registry is a pilot initiative designed to connect artists, performers, craftspeople and cultural organisations across participating BRICS countries. It provides a voluntary digital space to discover artistic talent, enhance professional visibility, and encourage cultural exchange and collaboration.</p>	2026-02-19 02:59:00	02:59	\N	\N	Elian32	590	\N	your.email+fakedata82439@gmail.com	4371 6 Avenue	97866-4420	7	128	2026-10-28 20:22:26	2026-12-08 14:38:57	0	0	\N	\N	1	\N	\N
\.


--
-- Data for Name: form_field_options; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.form_field_options (id, name, "values", active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: forms; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.forms (id, scheme_id, name, scheme_icon, slug, active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: galleries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.galleries (id, assets_id, type, title, date, sortorder, active, created_by, updated_by, created_at, updated_at, is_deleted, deleted_by, deleted_at, location, video_url) FROM stdin;
2	22	Type	Title	2026-09-26	11	1	1	\N	2026-09-30 10:10:09	2026-09-30 10:10:13	1	1	2026-09-30 10:10:13	\N	\N
7	42	\N	Magic & Illusion Act	\N	0	1	\N	\N	2026-11-13 11:20:54	2026-11-13 11:20:54	0	\N	\N	New Delhi	\N
8	43	\N	Street Theatre Showcase	\N	0	1	\N	\N	2026-11-13 11:20:54	2026-11-13 11:20:54	0	\N	\N	Mumbai	\N
9	44	\N	Republic Day Cultural Programme	\N	0	1	\N	\N	2026-11-13 11:20:54	2026-11-13 11:20:54	0	\N	\N	Ministry of Culture, New Delhi	\N
10	45	\N	Classical Dance Recital	\N	0	1	\N	\N	2026-11-13 11:20:54	2026-11-13 11:20:54	0	\N	\N	Kalakshetra, Chennai	\N
11	46	\N	Folk Troupe Performance	\N	0	1	\N	\N	2026-11-13 11:20:54	2026-11-13 11:20:54	0	\N	\N	Bhopal Cultural Festival	\N
1	21	Album	BRICS Film Forum	2026-10-30	1	1	1	1	2026-09-30 10:02:57	2026-11-13 11:28:46	1	1	2026-11-13 11:28:46	\N	\N
3	34	Album	BRICS Youth Art Festival	\N	0	1	1	\N	2026-11-02 07:55:42	2026-11-13 11:29:04	1	1	2026-11-13 11:29:04	\N	\N
4	35	\N	BRICS Traditional Music Conclave	\N	0	1	1	\N	2026-11-02 07:56:22	2026-11-13 11:29:44	1	1	2026-11-13 11:29:44	\N	\N
5	36	\N	BRICS Visual Arts Exhibition	\N	0	1	1	\N	2026-11-02 07:58:10	2026-11-13 11:29:52	1	1	2026-11-13 11:29:52	\N	\N
6	37	\N	BRICS Creative Entrepreneurs Meet	\N	0	1	1	\N	2026-11-02 07:58:23	2026-11-13 11:30:02	1	1	2026-11-13 11:30:02	\N	\N
13	48	\N	Live Sufi Night	\N	0	1	\N	1	2026-11-13 11:20:54	2026-12-17 15:16:42	0	\N	\N	Hotel Grand Palace, Jaipur	\N
12	47	\N	Wedding Sangeet Reel	\N	0	1	\N	1	2026-11-13 11:20:54	2026-12-17 15:16:49	0	\N	\N	The Royal Garden, Lucknow	\N
\.


--
-- Data for Name: institution_types; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.institution_types (id, name, status, created_at, updated_at) FROM stdin;
1	Cultural Centre	1	2026-10-21 05:20:04	2026-10-21 05:20:04
2	Academy / School	1	2026-10-21 05:20:04	2026-10-21 05:20:04
3	University / Research Institute	1	2026-10-21 05:20:04	2026-10-21 05:20:04
4	Museum / Gallery	1	2026-10-21 05:20:04	2026-10-21 05:20:04
5	Arts Organization	1	2026-10-21 05:20:04	2026-10-21 05:20:04
6	Other	1	2026-10-21 05:20:04	2026-10-21 05:20:04
\.


--
-- Data for Name: login_histories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.login_histories (id, user_id, regno, ip_address, user_agent, device, browser, platform, is_success, logged_in_at, logged_out_at, created_at, updated_at) FROM stdin;
1	2	NOS0002202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	\N	\N	\N	1	2025-12-29 10:07:11	2026-01-23 10:49:36	2025-12-29 10:07:11	2026-01-23 10:49:36
2	2	NOS0002202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-29 10:11:10	2026-01-23 10:49:36	2025-12-29 10:11:10	2026-01-23 10:49:36
3	2	NOS0002202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-29 12:06:24	2026-01-23 10:49:36	2025-12-29 12:06:24	2026-01-23 10:49:36
4	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 06:19:18	2025-12-30 11:24:12	2025-12-30 06:19:18	2025-12-30 11:24:12
5	2	NOS0002202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 09:12:36	2026-01-23 10:49:36	2025-12-30 09:12:36	2026-01-23 10:49:36
6	2	NOS0002202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 10:29:53	2026-01-23 10:49:36	2025-12-30 10:29:53	2026-01-23 10:49:36
7	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 11:11:14	2025-12-30 11:24:12	2025-12-30 11:11:14	2025-12-30 11:24:12
8	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 11:24:01	2025-12-30 11:24:12	2025-12-30 11:24:01	2025-12-30 11:24:12
9	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-30 11:24:59	2025-12-30 12:32:42	2025-12-30 11:24:59	2025-12-30 12:32:42
10	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-31 04:57:24	2025-12-31 11:46:01	2025-12-31 04:57:24	2025-12-31 11:46:01
11	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2025-12-31 11:44:38	2025-12-31 11:46:01	2025-12-31 11:44:38	2025-12-31 11:46:01
12	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-01 10:36:55	2026-01-01 11:34:30	2026-01-01 10:36:55	2026-01-01 11:34:30
13	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-01 10:37:29	2026-01-01 11:34:30	2026-01-01 10:37:29	2026-01-01 11:34:30
14	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-01 10:52:25	2026-01-01 11:34:30	2026-01-01 10:52:25	2026-01-01 11:34:30
15	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-01 11:05:24	2026-01-01 11:34:30	2026-01-01 11:05:24	2026-01-01 11:34:30
16	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 04:46:52	2026-01-14 07:11:08	2026-01-14 04:46:52	2026-01-14 07:11:08
17	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 06:23:59	2026-01-14 07:11:08	2026-01-14 06:23:59	2026-01-14 07:11:08
18	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 09:58:06	2026-01-14 10:25:22	2026-01-14 09:58:06	2026-01-14 10:25:22
19	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 10:26:00	2026-01-14 10:26:42	2026-01-14 10:26:00	2026-01-14 10:26:42
20	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 10:27:21	2026-01-14 12:23:40	2026-01-14 10:27:21	2026-01-14 12:23:40
21	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 10:28:15	2026-01-14 12:23:40	2026-01-14 10:28:15	2026-01-14 12:23:40
22	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 11:47:10	2026-01-14 12:23:40	2026-01-14 11:47:10	2026-01-14 12:23:40
23	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-14 12:24:06	2026-01-15 06:35:03	2026-01-14 12:24:06	2026-01-15 06:35:03
24	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 04:30:19	2026-01-15 06:35:03	2026-01-15 04:30:19	2026-01-15 06:35:03
25	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 06:35:35	2026-01-15 06:41:04	2026-01-15 06:35:35	2026-01-15 06:41:04
26	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 06:41:33	2026-01-15 07:17:24	2026-01-15 06:41:33	2026-01-15 07:17:24
27	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 07:17:46	2026-01-15 07:24:31	2026-01-15 07:17:46	2026-01-15 07:24:31
28	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 07:25:07	2026-01-15 09:25:52	2026-01-15 07:25:07	2026-01-15 09:25:52
29	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 09:26:10	2026-01-15 09:26:53	2026-01-15 09:26:10	2026-01-15 09:26:53
30	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 09:27:21	2026-01-15 09:41:53	2026-01-15 09:27:21	2026-01-15 09:41:53
31	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 09:42:33	2026-01-15 09:42:36	2026-01-15 09:42:33	2026-01-15 09:42:36
32	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 09:43:08	2026-01-15 09:43:42	2026-01-15 09:43:08	2026-01-15 09:43:42
33	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-15 09:45:19	2026-01-15 12:18:29	2026-01-15 09:45:19	2026-01-15 12:18:29
34	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-16 04:26:51	2026-01-16 04:48:00	2026-01-16 04:26:51	2026-01-16 04:48:00
35	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0	0	Firefox	Windows	1	2026-01-16 04:49:10	2026-01-16 05:15:58	2026-01-16 04:49:10	2026-01-16 05:15:58
36	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-16 04:55:06	2026-01-16 05:15:58	2026-01-16 04:55:06	2026-01-16 05:15:58
37	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-16 10:20:04	2026-01-16 10:46:35	2026-01-16 10:20:04	2026-01-16 10:46:35
38	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-16 10:46:51	2026-01-19 12:21:28	2026-01-16 10:46:51	2026-01-19 12:21:28
39	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-19 04:33:40	2026-01-19 12:21:28	2026-01-19 04:33:40	2026-01-19 12:21:28
40	1	\N	10.22.13.223	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-19 06:08:19	2026-01-19 12:21:28	2026-01-19 06:08:19	2026-01-19 12:21:28
41	1	\N	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-19 06:54:21	2026-01-19 12:21:28	2026-01-19 06:54:21	2026-01-19 12:21:28
42	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-19 09:04:39	2026-01-19 12:21:28	2026-01-19 09:04:39	2026-01-19 12:21:28
43	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-20 04:46:39	2026-01-20 10:59:14	2026-01-20 04:46:39	2026-01-20 10:59:14
44	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-20 08:47:01	2026-01-20 10:59:14	2026-01-20 08:47:01	2026-01-20 10:59:14
45	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-20 10:59:40	2026-01-20 11:01:06	2026-01-20 10:59:40	2026-01-20 11:01:06
46	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-20 11:01:36	2026-01-20 12:35:48	2026-01-20 11:01:36	2026-01-20 12:35:48
47	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-21 04:41:00	2026-01-21 05:25:22	2026-01-21 04:41:00	2026-01-21 05:25:22
48	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-21 05:26:22	2026-01-21 05:39:14	2026-01-21 05:26:22	2026-01-21 05:39:14
49	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-21 05:39:34	2026-01-21 05:42:11	2026-01-21 05:39:34	2026-01-21 05:42:11
50	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-21 05:42:41	2026-01-21 06:25:46	2026-01-21 05:42:41	2026-01-21 06:25:46
51	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-21 05:56:54	2026-01-21 06:25:46	2026-01-21 05:56:54	2026-01-21 06:25:46
52	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-21 06:26:03	2026-01-21 12:31:59	2026-01-21 06:26:03	2026-01-21 12:31:59
53	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-22 04:30:43	2026-01-22 06:03:23	2026-01-22 04:30:43	2026-01-22 06:03:23
54	3	NOS0003202526	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-22 06:04:09	2026-01-22 06:05:11	2026-01-22 06:04:09	2026-01-22 06:05:11
55	1	\N	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:147.0) Gecko/20100101 Firefox/147.0	0	Firefox	Windows	1	2026-01-22 06:05:26	2026-01-22 10:52:22	2026-01-22 06:05:26	2026-01-22 10:52:22
56	5	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-22 09:57:03	2026-01-22 10:13:57	2026-01-22 09:57:03	2026-01-22 10:13:57
57	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 10:43:26	2026-01-23 10:49:05	2026-01-23 10:43:26	2026-01-23 10:49:05
58	1	\N	10.22.13.204	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 10:48:31	2026-01-23 10:49:05	2026-01-23 10:48:31	2026-01-23 10:49:05
59	2	NOS0002202526	10.22.13.204	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 10:49:15	2026-01-23 10:49:36	2026-01-23 10:49:15	2026-01-23 10:49:36
60	5	\N	10.22.13.204	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 10:51:03	\N	2026-01-23 10:51:03	2026-01-23 10:51:03
61	4	\N	10.22.13.204	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 10:52:37	2026-01-23 10:57:22	2026-01-23 10:52:37	2026-01-23 10:57:22
62	1	\N	10.22.13.213	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 11:03:45	2026-01-23 11:05:10	2026-01-23 11:03:45	2026-01-23 11:05:10
63	2	NOS0002202526	10.22.13.213	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-23 11:06:32	2026-01-23 11:26:19	2026-01-23 11:06:32	2026-01-23 11:26:19
64	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-28 04:50:40	2026-01-28 11:06:01	2026-01-28 04:50:40	2026-01-28 11:06:01
65	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-28 11:06:20	2026-01-28 12:37:34	2026-01-28 11:06:20	2026-01-28 12:37:34
66	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-28 11:45:54	2026-01-29 04:26:31	2026-01-28 11:45:54	2026-01-29 04:26:31
67	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 04:26:14	2026-01-29 04:26:31	2026-01-29 04:26:14	2026-01-29 04:26:31
68	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 04:26:45	2026-01-29 05:20:46	2026-01-29 04:26:45	2026-01-29 05:20:46
69	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 05:21:07	2026-01-29 09:15:27	2026-01-29 05:21:07	2026-01-29 09:15:27
70	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 06:52:30	2026-02-02 06:35:27	2026-01-29 06:52:30	2026-02-02 06:35:27
71	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 08:41:59	2026-01-29 09:15:27	2026-01-29 08:41:59	2026-01-29 09:15:27
72	1	\N	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 08:44:16	2026-02-02 06:35:27	2026-01-29 08:44:16	2026-02-02 06:35:27
73	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-29 09:16:33	2026-01-29 12:31:40	2026-01-29 09:16:33	2026-01-29 12:31:40
74	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-30 04:02:35	2026-02-02 06:35:27	2026-01-30 04:02:35	2026-02-02 06:35:27
75	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-30 04:02:51	2026-01-30 12:28:17	2026-01-30 04:02:51	2026-01-30 12:28:17
76	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-01-30 10:43:04	2026-02-02 06:35:27	2026-01-30 10:43:04	2026-02-02 06:35:27
77	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 04:37:15	2026-02-03 12:33:51	2026-02-02 04:37:15	2026-02-03 12:33:51
78	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 06:24:03	2026-02-02 06:35:27	2026-02-02 06:24:03	2026-02-02 06:35:27
79	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 06:35:52	2026-02-02 06:51:24	2026-02-02 06:35:52	2026-02-02 06:51:24
80	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 06:38:01	2026-02-02 06:51:24	2026-02-02 06:38:01	2026-02-02 06:51:24
81	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 07:26:27	2026-02-02 12:34:41	2026-02-02 07:26:27	2026-02-02 12:34:41
82	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-02 10:06:20	2026-02-03 12:33:51	2026-02-02 10:06:20	2026-02-03 12:33:51
83	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-03 04:35:44	2026-02-03 06:21:57	2026-02-03 04:35:44	2026-02-03 06:21:57
84	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-03 06:05:21	2026-02-03 12:33:51	2026-02-03 06:05:21	2026-02-03 12:33:51
85	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-03 06:22:13	2026-02-03 12:33:51	2026-02-03 06:22:13	2026-02-03 12:33:51
86	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-03 06:45:38	2026-08-04 07:28:34	2026-02-03 06:45:38	2026-08-04 07:28:34
87	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-04 04:32:14	2026-02-04 12:07:38	2026-02-04 04:32:14	2026-02-04 12:07:38
88	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-04 12:00:37	2026-02-04 12:07:38	2026-02-04 12:00:37	2026-02-04 12:07:38
89	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-05 04:23:18	2026-02-05 10:52:32	2026-02-05 04:23:18	2026-02-05 10:52:32
90	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-05 10:38:01	2026-02-05 10:52:32	2026-02-05 10:38:01	2026-02-05 10:52:32
91	1	\N	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-05 10:52:53	2026-08-04 07:28:34	2026-02-05 10:52:53	2026-08-04 07:28:34
92	3	NOS0003202526	10.22.13.202	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-05 10:58:43	2026-02-06 12:25:31	2026-02-05 10:58:43	2026-02-06 12:25:31
93	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-05 11:20:05	2026-02-06 12:25:31	2026-02-05 11:20:05	2026-02-06 12:25:31
94	3	NOS0003202526	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-02-06 04:26:48	2026-02-06 12:25:31	2026-02-06 04:26:48	2026-02-06 12:25:31
95	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/146.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-03-27 08:23:08	2026-08-04 07:28:34	2026-03-27 08:23:08	2026-08-04 07:28:34
96	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-03 09:15:56	2026-08-04 07:28:34	2026-08-03 09:15:56	2026-08-04 07:28:34
97	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-04 06:03:58	2026-08-04 07:28:34	2026-08-04 06:03:58	2026-08-04 07:28:34
98	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-04 07:29:50	2026-08-04 09:54:00	2026-08-04 07:29:50	2026-08-04 09:54:00
99	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-04 09:54:33	2026-08-06 11:46:55	2026-08-04 09:54:33	2026-08-06 11:46:55
100	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-05 06:30:11	2026-08-06 11:46:55	2026-08-05 06:30:11	2026-08-06 11:46:55
101	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-06 05:10:30	2026-08-06 11:46:55	2026-08-06 05:10:30	2026-08-06 11:46:55
102	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-06 09:51:14	2026-08-06 11:46:55	2026-08-06 09:51:14	2026-08-06 11:46:55
103	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-06 11:47:23	2026-08-11 12:02:12	2026-08-06 11:47:23	2026-08-11 12:02:12
104	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-07 09:44:16	2026-08-11 12:02:12	2026-08-07 09:44:16	2026-08-11 12:02:12
105	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-10 06:40:43	2026-08-11 12:02:12	2026-08-10 06:40:43	2026-08-11 12:02:12
106	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-10 09:04:35	2026-08-11 12:02:12	2026-08-10 09:04:35	2026-08-11 12:02:12
107	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-11 07:30:46	2026-08-11 12:02:12	2026-08-11 07:30:46	2026-08-11 12:02:12
108	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-11 12:02:27	2026-09-16 07:05:15	2026-08-11 12:02:27	2026-09-16 07:05:15
109	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-12 04:39:41	2026-09-16 07:05:15	2026-08-12 04:39:41	2026-09-16 07:05:15
110	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-12 12:08:04	2026-09-16 07:05:15	2026-08-12 12:08:04	2026-09-16 07:05:15
111	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-13 08:39:04	2026-09-16 07:05:15	2026-08-13 08:39:04	2026-09-16 07:05:15
112	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-14 11:05:22	2026-09-16 07:05:15	2026-08-14 11:05:22	2026-09-16 07:05:15
113	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-17 05:21:15	2026-09-16 07:05:15	2026-08-17 05:21:15	2026-09-16 07:05:15
114	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-17 11:57:27	2026-09-16 07:05:15	2026-08-17 11:57:27	2026-09-16 07:05:15
115	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-18 06:35:15	2026-09-16 07:05:15	2026-08-18 06:35:15	2026-09-16 07:05:15
116	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-20 09:01:13	2026-09-16 07:05:15	2026-08-20 09:01:13	2026-09-16 07:05:15
117	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-25 05:54:40	2026-09-16 07:05:15	2026-08-25 05:54:40	2026-09-16 07:05:15
118	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-27 05:53:50	2026-09-16 07:05:15	2026-08-27 05:53:50	2026-09-16 07:05:15
119	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-27 08:22:33	2026-09-16 07:05:15	2026-08-27 08:22:33	2026-09-16 07:05:15
120	1	\N	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-28 05:33:00	2026-09-16 07:05:15	2026-08-28 05:33:00	2026-09-16 07:05:15
121	1	REG001-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-28 08:49:54	2026-09-16 07:05:15	2026-08-28 08:49:54	2026-09-16 07:05:15
122	1	REG001-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-31 05:55:16	2026-09-16 07:05:15	2026-08-31 05:55:16	2026-09-16 07:05:15
123	1	REG001-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-08-31 09:21:59	2026-09-16 07:05:15	2026-08-31 09:21:59	2026-09-16 07:05:15
124	1	REG001-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-01 05:11:36	2026-09-16 07:05:15	2026-09-01 05:11:36	2026-09-16 07:05:15
125	2	REG1787909690-000002	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-01 05:25:19	2026-10-08 22:15:48	2026-09-01 05:25:19	2026-10-08 22:15:48
126	2	REG1787909690-000002	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-01 06:18:47	2026-10-08 22:15:48	2026-09-01 06:18:47	2026-10-08 22:15:48
127	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-01 10:23:55	2026-09-16 07:05:15	2026-09-01 10:23:55	2026-09-16 07:05:15
128	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-07 09:29:54	2026-09-16 07:05:15	2026-09-07 09:29:54	2026-09-16 07:05:15
129	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-07 12:22:04	2026-09-16 07:05:15	2026-09-07 12:22:04	2026-09-16 07:05:15
130	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-08 10:25:30	2026-09-16 07:05:15	2026-09-08 10:25:30	2026-09-16 07:05:15
131	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-09 04:23:38	2026-09-16 07:05:15	2026-09-09 04:23:38	2026-09-16 07:05:15
132	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-11 15:20:36	2026-09-16 07:05:15	2026-09-11 15:20:36	2026-09-16 07:05:15
133	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-11 17:58:03	2026-09-16 07:05:15	2026-09-11 17:58:03	2026-09-16 07:05:15
134	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-12 06:55:58	2026-09-16 07:05:15	2026-09-12 06:55:58	2026-09-16 07:05:15
135	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-12 13:26:51	2026-09-16 07:05:15	2026-09-12 13:26:51	2026-09-16 07:05:15
136	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-16 06:36:15	2026-09-16 07:05:15	2026-09-16 06:36:15	2026-09-16 07:05:15
137	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-16 09:36:27	2026-09-16 09:36:32	2026-09-16 09:36:27	2026-09-16 09:36:32
138	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-16 09:36:58	2026-09-16 09:37:01	2026-09-16 09:36:58	2026-09-16 09:37:01
139	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-16 12:35:24	2026-09-30 13:02:56	2026-09-16 12:35:24	2026-09-30 13:02:56
140	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-17 06:52:47	2026-09-30 13:02:56	2026-09-17 06:52:47	2026-09-30 13:02:56
141	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-21 08:49:40	2026-09-30 13:02:56	2026-09-21 08:49:40	2026-09-30 13:02:56
142	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-25 05:31:11	2026-09-30 13:02:56	2026-09-25 05:31:11	2026-09-30 13:02:56
143	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-30 08:46:53	2026-09-30 13:02:56	2026-09-30 08:46:53	2026-09-30 13:02:56
144	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/153.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-09-30 13:08:15	2026-10-08 00:35:07	2026-09-30 13:08:15	2026-10-08 00:35:07
145	1	REG1787909690-000001	27.6.192.39	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 00:32:33	2026-10-08 00:35:07	2026-10-08 00:32:33	2026-10-08 00:35:07
146	1	REG1787909690-000001	27.6.192.39	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 00:33:48	2026-10-08 00:35:07	2026-10-08 00:33:48	2026-10-08 00:35:07
147	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 21:21:06	2026-10-08 21:21:11	2026-10-08 21:21:06	2026-10-08 21:21:11
148	2	REG1787909690-000002	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 21:42:54	2026-10-08 22:15:48	2026-10-08 21:42:54	2026-10-08 22:15:48
149	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 21:44:57	2026-10-08 21:48:24	2026-10-08 21:44:57	2026-10-08 21:48:24
150	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 22:12:39	2026-10-08 22:15:38	2026-10-08 22:12:39	2026-10-08 22:15:38
151	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 22:16:35	2026-10-08 22:16:45	2026-10-08 22:16:35	2026-10-08 22:16:45
152	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 22:19:24	2026-10-08 22:22:35	2026-10-08 22:19:24	2026-10-08 22:22:35
153	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 23:12:30	2026-10-08 23:16:28	2026-10-08 23:12:30	2026-10-08 23:16:28
154	1	REG1787909690-000001	27.5.25.77	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-08 23:28:09	2026-10-09 06:28:20	2026-10-08 23:28:09	2026-10-09 06:28:20
155	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-09 06:27:12	2026-10-09 06:28:20	2026-10-09 06:27:12	2026-10-09 06:28:20
156	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-10 08:09:51	2026-10-10 08:55:33	2026-10-10 08:09:51	2026-10-10 08:55:33
157	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-10 11:22:04	2026-10-19 07:54:40	2026-10-10 11:22:04	2026-10-19 07:54:40
159	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-15 09:32:27	2026-10-19 07:54:40	2026-10-15 09:32:27	2026-10-19 07:54:40
160	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-15 18:23:54	2026-10-19 07:54:40	2026-10-15 18:23:54	2026-10-19 07:54:40
161	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-16 05:03:02	2026-10-19 07:54:40	2026-10-16 05:03:02	2026-10-19 07:54:40
162	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Code/1.142.0 Chrome/150.0.7871.250 Electron/43.7.7 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-16 06:13:36	2026-10-19 07:54:40	2026-10-16 06:13:36	2026-10-19 07:54:40
163	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-18 09:05:58	2026-10-19 07:54:40	2026-10-18 09:05:58	2026-10-19 07:54:40
164	15	NOS0015202627	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-19 06:08:46	2026-10-19 07:54:44	2026-10-19 06:08:46	2026-10-19 07:54:44
165	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-19 06:09:26	2026-10-19 07:54:40	2026-10-19 06:09:26	2026-10-19 07:54:40
166	15	NOS0015202627	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-19 06:11:00	2026-10-19 07:54:44	2026-10-19 06:11:00	2026-10-19 07:54:44
167	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-19 07:55:12	2026-10-28 07:52:57	2026-10-19 07:55:12	2026-10-28 07:52:57
169	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-22 05:07:56	2026-10-28 07:52:57	2026-10-22 05:07:56	2026-10-28 07:52:57
171	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-23 08:41:21	2026-10-28 07:52:57	2026-10-23 08:41:21	2026-10-28 07:52:57
172	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-23 15:19:32	2026-10-28 07:52:57	2026-10-23 15:19:32	2026-10-28 07:52:57
176	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-24 03:35:57	2026-10-28 07:52:57	2026-10-24 03:35:57	2026-10-28 07:52:57
178	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 05:44:16	2026-10-28 07:52:57	2026-10-26 05:44:16	2026-10-28 07:52:57
179	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 05:44:37	2026-10-28 07:52:57	2026-10-26 05:44:37	2026-10-28 07:52:57
180	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 05:45:00	2026-10-28 07:52:57	2026-10-26 05:45:00	2026-10-28 07:52:57
181	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 05:45:44	2026-10-28 07:52:57	2026-10-26 05:45:44	2026-10-28 07:52:57
182	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 05:46:32	2026-10-28 07:52:57	2026-10-26 05:46:32	2026-10-28 07:52:57
183	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 06:00:17	2026-10-28 07:52:57	2026-10-26 06:00:17	2026-10-28 07:52:57
186	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 11:07:16	2026-10-28 07:52:57	2026-10-26 11:07:16	2026-10-28 07:52:57
189	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-27 05:35:06	2026-10-28 07:52:57	2026-10-27 05:35:06	2026-10-28 07:52:57
191	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-27 12:13:27	2026-10-28 07:52:57	2026-10-27 12:13:27	2026-10-28 07:52:57
194	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 07:00:22	2026-10-28 07:52:57	2026-10-28 07:00:22	2026-10-28 07:52:57
195	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 08:34:01	2026-10-28 08:50:57	2026-10-28 08:34:01	2026-10-28 08:50:57
197	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 10:16:37	2026-10-28 16:21:20	2026-10-28 10:16:37	2026-10-28 16:21:20
198	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 16:21:14	2026-10-28 16:21:20	2026-10-28 16:21:14	2026-10-28 16:21:20
200	1	REG1787909690-000001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 17:58:44	2026-10-29 07:05:00	2026-10-28 17:58:44	2026-10-29 07:05:00
202	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 04:57:32	2026-10-29 07:05:00	2026-10-29 04:57:32	2026-10-29 07:05:00
229	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 15:50:48	2026-11-12 17:59:49	2026-11-12 15:50:48	2026-11-12 17:59:49
218	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-10 15:52:24	2026-11-10 15:54:04	2026-11-10 15:52:24	2026-11-10 15:54:04
219	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-10 16:42:36	2026-11-10 20:21:29	2026-11-10 16:42:36	2026-11-10 20:21:29
221	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-10 20:23:52	2026-11-10 21:02:35	2026-11-10 20:23:52	2026-11-10 21:02:35
222	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-11 11:34:00	2026-11-11 12:56:09	2026-11-11 11:34:00	2026-11-11 12:56:09
206	1	IND-S-00001	164.100.46.99	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 15:28:11	2026-11-12 11:22:26	2026-10-29 15:28:11	2026-11-12 11:22:26
207	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-31 20:40:42	2026-11-12 11:22:26	2026-10-31 20:40:42	2026-11-12 11:22:26
208	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-02 07:30:01	2026-11-12 11:22:26	2026-11-02 07:30:01	2026-11-12 11:22:26
209	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-03 07:11:52	2026-11-12 11:22:26	2026-11-03 07:11:52	2026-11-12 11:22:26
214	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-04 10:42:59	2026-11-12 11:22:26	2026-11-04 10:42:59	2026-11-12 11:22:26
224	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 11:20:02	2026-11-12 11:22:26	2026-11-12 11:20:02	2026-11-12 11:22:26
231	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 22:39:16	2026-11-13 11:52:09	2026-11-12 22:39:16	2026-11-13 11:52:09
232	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 11:54:00	2026-11-13 14:27:52	2026-11-13 11:54:00	2026-11-13 14:27:52
234	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 14:57:05	2026-11-13 14:57:46	2026-11-13 14:57:05	2026-11-13 14:57:46
236	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 14:59:20	2026-11-13 15:01:56	2026-11-13 14:59:20	2026-11-13 15:01:56
237	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 15:19:41	2026-11-13 15:27:35	2026-11-13 15:19:41	2026-11-13 15:27:35
238	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 15:36:31	2026-11-13 16:28:44	2026-11-13 15:36:31	2026-11-13 16:28:44
241	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:03:32	2026-11-13 17:11:31	2026-11-13 17:03:32	2026-11-13 17:11:31
242	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:12:46	2026-11-13 17:14:19	2026-11-13 17:12:46	2026-11-13 17:14:19
228	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 15:39:09	2026-11-12 15:49:22	2026-11-12 15:39:09	2026-11-12 15:49:22
245	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:18:57	2026-11-13 17:26:34	2026-11-13 17:18:57	2026-11-13 17:26:34
246	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:26:52	2026-11-13 17:27:17	2026-11-13 17:26:52	2026-11-13 17:27:17
250	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:29:34	2026-11-13 17:29:47	2026-11-13 17:29:34	2026-11-13 17:29:47
252	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:30:54	2026-11-13 17:50:31	2026-11-13 17:30:54	2026-11-13 17:50:31
254	1	IND-S-00001	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-20 14:22:06	2026-11-20 18:18:41	2026-11-20 14:22:06	2026-11-20 18:18:41
220	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-10 20:21:45	2026-11-10 20:23:38	2026-11-10 20:21:45	2026-11-10 20:23:38
226	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 12:43:07	2026-11-12 13:57:00	2026-11-12 12:43:07	2026-11-12 13:57:00
227	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 14:29:40	\N	2026-11-12 14:29:40	2026-11-12 14:29:40
230	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 22:18:44	2026-11-12 22:20:51	2026-11-12 22:18:44	2026-11-12 22:20:51
233	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 14:28:13	2026-11-13 14:56:26	2026-11-13 14:28:13	2026-11-13 14:56:26
235	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 14:58:02	2026-11-13 14:58:58	2026-11-13 14:58:02	2026-11-13 14:58:58
243	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:14:59	2026-11-13 17:16:26	2026-11-13 17:14:59	2026-11-13 17:16:26
248	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:28:17	2026-11-13 17:28:26	2026-11-13 17:28:17	2026-11-13 17:28:26
249	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:28:40	2026-11-13 17:28:54	2026-11-13 17:28:40	2026-11-13 17:28:54
251	102	OH-AI-00056	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:30:08	2026-11-13 17:30:38	2026-11-13 17:30:08	2026-11-13 17:30:38
255	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 11:18:10	2026-11-23 12:38:16	2026-11-23 11:18:10	2026-11-23 12:38:16
257	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 12:41:56	2026-11-23 14:44:54	2026-11-23 12:41:56	2026-11-23 14:44:54
260	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 15:49:37	2026-11-23 15:51:32	2026-11-23 15:49:37	2026-11-23 15:51:32
258	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 14:50:01	2026-11-24 19:42:53	2026-11-23 14:50:01	2026-11-24 19:42:53
268	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-24 20:22:02	2026-11-24 20:28:32	2026-11-24 20:22:02	2026-11-24 20:28:32
270	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-24 20:31:05	2026-11-25 10:05:30	2026-11-24 20:31:05	2026-11-25 10:05:30
272	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:07:24	2026-11-25 10:12:53	2026-11-25 10:07:24	2026-11-25 10:12:53
274	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:17:38	2026-11-25 10:22:32	2026-11-25 10:17:38	2026-11-25 10:22:32
275	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:34:03	2026-11-25 10:44:58	2026-11-25 10:34:03	2026-11-25 10:44:58
276	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:49:02	2026-11-25 11:40:40	2026-11-25 10:49:02	2026-11-25 11:40:40
277	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 11:41:02	2026-11-25 11:51:42	2026-11-25 11:41:02	2026-11-25 11:51:42
278	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 11:52:09	2026-11-25 11:53:40	2026-11-25 11:52:09	2026-11-25 11:53:40
279	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 11:54:06	2026-11-25 12:19:58	2026-11-25 11:54:06	2026-11-25 12:19:58
280	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 12:20:25	2026-11-25 12:27:36	2026-11-25 12:20:25	2026-11-25 12:27:36
281	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 12:28:01	2026-11-25 12:36:11	2026-11-25 12:28:01	2026-11-25 12:36:11
282	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 12:52:05	2026-11-26 12:52:38	2026-11-26 12:52:05	2026-11-26 12:52:38
283	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 12:53:01	2026-11-26 12:55:10	2026-11-26 12:53:01	2026-11-26 12:55:10
284	121	OH-AI-00060	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 14:32:37	2026-11-26 14:37:13	2026-11-26 14:32:37	2026-11-26 14:37:13
285	121	OH-AI-00060	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 14:37:32	2026-11-26 14:41:07	2026-11-26 14:37:32	2026-11-26 14:41:07
286	121	OH-AI-00060	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 14:41:26	2026-11-26 14:57:08	2026-11-26 14:41:26	2026-11-26 14:57:08
287	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 14:57:31	2026-11-26 14:57:52	2026-11-26 14:57:31	2026-11-26 14:57:52
288	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 14:58:10	2026-11-26 17:05:17	2026-11-26 14:58:10	2026-11-26 17:05:17
289	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 17:13:17	2026-11-26 17:24:22	2026-11-26 17:13:17	2026-11-26 17:24:22
290	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 17:24:52	2026-11-26 17:30:22	2026-11-26 17:24:52	2026-11-26 17:30:22
292	121	OH-AI-00060	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 17:33:20	2026-11-26 17:33:35	2026-11-26 17:33:20	2026-11-26 17:33:35
293	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 17:33:53	\N	2026-11-26 17:33:53	2026-11-26 17:33:53
294	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 10:31:22	2026-11-27 10:46:45	2026-11-27 10:31:22	2026-11-27 10:46:45
296	122	OH-AI-00061	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 10:52:38	2026-11-27 10:56:40	2026-11-27 10:52:38	2026-11-27 10:56:40
298	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 11:00:33	2026-11-27 11:10:19	2026-11-27 11:00:33	2026-11-27 11:10:19
299	122	OH-AI-00061	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 14:34:54	2026-11-27 14:52:01	2026-11-27 14:34:54	2026-11-27 14:52:01
300	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 17:11:00	2026-11-27 17:23:31	2026-11-27 17:11:00	2026-11-27 17:23:31
301	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 17:45:03	\N	2026-11-27 17:45:03	2026-11-27 17:45:03
302	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 07:57:43	2026-11-28 08:26:32	2026-11-28 07:57:43	2026-11-28 08:26:32
158	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-10 11:35:51	2026-10-23 17:17:52	2026-10-10 11:35:51	2026-10-23 17:17:52
168	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-19 07:55:53	2026-10-23 17:17:52	2026-10-19 07:55:53	2026-10-23 17:17:52
170	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/155.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-22 05:21:38	2026-10-23 17:17:52	2026-10-22 05:21:38	2026-10-23 17:17:52
173	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-23 17:11:26	2026-10-23 17:17:52	2026-10-23 17:11:26	2026-10-23 17:17:52
174	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-23 17:18:11	2026-10-27 12:13:11	2026-10-23 17:18:11	2026-10-27 12:13:11
175	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-23 17:51:08	2026-10-27 12:13:11	2026-10-23 17:51:08	2026-10-27 12:13:11
177	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-24 05:32:36	2026-10-27 12:13:11	2026-10-24 05:32:36	2026-10-27 12:13:11
184	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 06:27:01	2026-10-27 12:13:11	2026-10-26 06:27:01	2026-10-27 12:13:11
185	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 10:11:40	2026-10-27 12:13:11	2026-10-26 10:11:40	2026-10-27 12:13:11
187	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-26 18:22:41	2026-10-27 12:13:11	2026-10-26 18:22:41	2026-10-27 12:13:11
188	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-27 04:50:41	2026-10-27 12:13:11	2026-10-27 04:50:41	2026-10-27 12:13:11
190	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-27 12:13:00	2026-10-27 12:13:11	2026-10-27 12:13:00	2026-10-27 12:13:11
192	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-27 17:49:48	2026-10-28 08:55:16	2026-10-27 17:49:48	2026-10-28 08:55:16
193	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 05:00:06	2026-10-28 08:55:16	2026-10-28 05:00:06	2026-10-28 08:55:16
291	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-26 17:30:42	2026-11-26 17:32:40	2026-11-26 17:30:42	2026-11-26 17:32:40
295	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 10:47:09	2026-11-27 10:50:09	2026-11-27 10:47:09	2026-11-27 10:50:09
297	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-27 10:57:08	2026-11-27 11:00:03	2026-11-27 10:57:08	2026-11-27 11:00:03
303	123	OH-ZCC-00123	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 09:20:10	2026-11-28 10:53:42	2026-11-28 09:20:10	2026-11-28 10:53:42
196	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 08:55:11	2026-10-28 08:55:16	2026-10-28 08:55:11	2026-10-28 08:55:16
199	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-28 16:21:37	2026-10-29 15:26:07	2026-10-28 16:21:37	2026-10-29 15:26:07
201	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 04:54:30	2026-10-29 15:26:07	2026-10-29 04:54:30	2026-10-29 15:26:07
203	7	OH-ZCC-00007	164.100.46.99	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 13:31:04	2026-10-29 15:26:07	2026-10-29 13:31:04	2026-10-29 15:26:07
204	7	OH-ZCC-00007	164.100.46.99	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 15:16:20	2026-10-29 15:26:07	2026-10-29 15:16:20	2026-10-29 15:26:07
205	7	OH-ZCC-00007	164.100.46.99	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-10-29 15:17:08	2026-10-29 15:26:07	2026-10-29 15:17:08	2026-10-29 15:26:07
210	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-03 07:12:49	2026-11-03 07:46:36	2026-11-03 07:12:49	2026-11-03 07:46:36
211	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-03 07:47:08	2026-11-03 07:47:14	2026-11-03 07:47:08	2026-11-03 07:47:14
212	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-03 08:09:38	2026-11-04 08:57:37	2026-11-03 08:09:38	2026-11-04 08:57:37
213	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-04 06:27:49	2026-11-04 08:57:37	2026-11-04 06:27:49	2026-11-04 08:57:37
223	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-11 12:58:41	2026-11-12 10:00:33	2026-11-11 12:58:41	2026-11-12 10:00:33
225	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-12 11:38:55	2026-11-12 12:21:56	2026-11-12 11:38:55	2026-11-12 12:21:56
239	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 16:32:21	2026-11-13 16:55:07	2026-11-13 16:32:21	2026-11-13 16:55:07
240	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:01:57	2026-11-13 17:02:59	2026-11-13 17:01:57	2026-11-13 17:02:59
244	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:16:50	2026-11-13 17:18:32	2026-11-13 17:16:50	2026-11-13 17:18:32
247	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:27:40	2026-11-13 17:27:59	2026-11-13 17:27:40	2026-11-13 17:27:59
253	7	OH-ZCC-00007	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-13 17:50:58	\N	2026-11-13 17:50:58	2026-11-13 17:50:58
256	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 12:38:53	2026-11-23 12:41:22	2026-11-23 12:38:53	2026-11-23 12:41:22
259	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 15:33:46	2026-11-23 15:49:12	2026-11-23 15:33:46	2026-11-23 15:49:12
261	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 15:51:54	2026-11-23 15:53:20	2026-11-23 15:51:54	2026-11-23 15:53:20
269	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-24 20:29:03	2026-11-24 20:30:42	2026-11-24 20:29:03	2026-11-24 20:30:42
271	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:05:56	2026-11-25 10:07:03	2026-11-25 10:05:56	2026-11-25 10:07:03
273	7	OH-ZCC-00007	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-25 10:13:22	2026-11-25 10:14:46	2026-11-25 10:13:22	2026-11-25 10:14:46
304	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 11:42:12	2026-11-28 13:05:30	2026-11-28 11:42:12	2026-11-28 13:05:30
305	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 18:14:08	2026-11-28 19:34:00	2026-11-28 18:14:08	2026-11-28 19:34:00
306	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 19:44:48	2026-11-28 19:49:03	2026-11-28 19:44:48	2026-11-28 19:49:03
307	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 19:51:27	2026-11-28 19:54:58	2026-11-28 19:51:27	2026-11-28 19:54:58
308	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 20:10:24	2026-11-28 20:46:52	2026-11-28 20:10:24	2026-11-28 20:46:52
309	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 20:54:46	2026-11-28 21:11:29	2026-11-28 20:54:46	2026-11-28 21:11:29
310	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 21:12:15	2026-11-28 21:14:31	2026-11-28 21:12:15	2026-11-28 21:14:31
311	140	OH-AI-00070	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 21:16:52	2026-11-28 21:23:29	2026-11-28 21:16:52	2026-11-28 21:23:29
312	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-28 21:25:18	\N	2026-11-28 21:25:18	2026-11-28 21:25:18
313	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 10:56:33	2026-11-29 11:01:52	2026-11-29 10:56:33	2026-11-29 11:01:52
314	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 11:07:08	2026-11-29 13:59:35	2026-11-29 11:07:08	2026-11-29 13:59:35
315	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 14:00:19	2026-11-29 14:07:47	2026-11-29 14:00:19	2026-11-29 14:07:47
316	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 15:06:10	2026-11-29 15:08:42	2026-11-29 15:06:10	2026-11-29 15:08:42
317	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 16:49:12	2026-11-29 16:53:21	2026-11-29 16:49:12	2026-11-29 16:53:21
318	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 16:53:55	2026-11-29 16:55:17	2026-11-29 16:53:55	2026-11-29 16:55:17
319	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 17:00:08	2026-11-29 17:44:26	2026-11-29 17:00:08	2026-11-29 17:44:26
320	123	OH-ZCC-00123	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 17:45:34	2026-11-29 17:47:13	2026-11-29 17:45:34	2026-11-29 17:47:13
321	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 17:48:16	2026-11-29 18:12:54	2026-11-29 17:48:16	2026-11-29 18:12:54
322	140	OH-AI-00070	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 18:19:36	2026-11-29 18:26:43	2026-11-29 18:19:36	2026-11-29 18:26:43
323	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 18:37:34	2026-11-29 18:52:13	2026-11-29 18:37:34	2026-11-29 18:52:13
324	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 18:52:52	2026-11-29 18:58:03	2026-11-29 18:52:52	2026-11-29 18:58:03
325	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 19:00:46	2026-11-29 19:59:45	2026-11-29 19:00:46	2026-11-29 19:59:45
326	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 20:00:10	2026-11-29 20:01:21	2026-11-29 20:00:10	2026-11-29 20:01:21
327	115	OH-AI-00059	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 20:01:46	2026-11-29 20:02:41	2026-11-29 20:01:46	2026-11-29 20:02:41
328	140	OH-AI-00070	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 20:03:07	2026-11-29 20:05:07	2026-11-29 20:03:07	2026-11-29 20:05:07
329	140	OH-AI-00070	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-29 20:12:13	2026-11-29 20:13:59	2026-11-29 20:12:13	2026-11-29 20:13:59
330	122	OH-AI-00061	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 12:28:14	2026-11-30 12:29:44	2026-11-30 12:28:14	2026-11-30 12:29:44
332	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 12:31:00	2026-11-30 12:31:29	2026-11-30 12:31:00	2026-11-30 12:31:29
333	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 12:33:08	2026-11-30 12:53:02	2026-11-30 12:33:08	2026-11-30 12:53:02
343	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 17:51:26	2026-11-30 18:20:58	2026-11-30 17:51:26	2026-11-30 18:20:58
345	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 18:30:47	\N	2026-11-30 18:30:47	2026-11-30 18:30:47
346	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 10:11:26	2026-12-01 10:15:27	2026-12-01 10:11:26	2026-12-01 10:15:27
347	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 10:15:49	2026-12-01 11:07:36	2026-12-01 10:15:49	2026-12-01 11:07:36
353	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 14:55:31	2026-12-02 14:55:56	2026-12-02 14:55:31	2026-12-02 14:55:56
359	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 14:44:24	2026-12-03 14:46:17	2026-12-03 14:44:24	2026-12-03 14:46:17
363	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 15:21:49	2026-12-03 16:56:59	2026-12-03 15:21:49	2026-12-03 16:56:59
368	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-04 14:15:58	2026-12-04 14:29:17	2026-12-04 14:15:58	2026-12-04 14:29:17
372	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 12:23:12	2026-12-07 12:37:56	2026-12-07 12:23:12	2026-12-07 12:37:56
386	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 18:19:56	\N	2026-12-07 18:19:56	2026-12-07 18:19:56
387	146	OH-AI-00075	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-08 11:26:08	2026-12-08 12:07:45	2026-12-08 11:26:08	2026-12-08 12:07:45
391	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-09 15:26:06	\N	2026-12-09 15:26:06	2026-12-09 15:26:06
394	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 10:43:46	\N	2026-12-10 10:43:46	2026-12-10 10:43:46
403	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-11 15:23:50	\N	2026-12-11 15:23:50	2026-12-11 15:23:50
331	140	OH-AI-00070	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 12:30:13	2026-11-30 12:30:28	2026-11-30 12:30:13	2026-11-30 12:30:28
334	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 12:53:29	2026-11-30 13:05:20	2026-11-30 12:53:29	2026-11-30 13:05:20
335	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 15:51:51	2026-11-30 16:19:01	2026-11-30 15:51:51	2026-11-30 16:19:01
348	143	OH-AI-00073	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 11:10:29	2026-12-01 11:12:15	2026-12-01 11:10:29	2026-12-01 11:12:15
351	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 17:13:05	\N	2026-12-01 17:13:05	2026-12-01 17:13:05
354	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 15:01:46	2026-12-02 16:20:21	2026-12-02 15:01:46	2026-12-02 16:20:21
360	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 14:46:35	2026-12-03 15:20:09	2026-12-03 14:46:35	2026-12-03 15:20:09
367	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 18:55:32	\N	2026-12-03 18:55:32	2026-12-03 18:55:32
369	103	OH-AO-00057	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-04 14:35:10	2026-12-04 15:03:40	2026-12-04 14:35:10	2026-12-04 15:03:40
371	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-04 15:09:53	\N	2026-12-04 15:09:53	2026-12-04 15:09:53
373	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 12:46:00	2026-12-07 14:58:32	2026-12-07 12:46:00	2026-12-07 14:58:32
375	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 15:00:24	2026-12-07 16:50:32	2026-12-07 15:00:24	2026-12-07 16:50:32
383	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 17:06:10	2026-12-07 17:14:44	2026-12-07 17:06:10	2026-12-07 17:14:44
385	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 17:29:07	2026-12-07 18:19:25	2026-12-07 17:29:07	2026-12-07 18:19:25
388	128	OH-ZCC-00128	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-08 11:30:34	\N	2026-12-08 11:30:34	2026-12-08 11:30:34
392	124	OH-ZCC-00124	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-09 18:05:34	2026-12-09 18:13:41	2026-12-09 18:05:34	2026-12-09 18:13:41
395	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 11:49:01	2026-12-10 12:02:38	2026-12-10 11:49:01	2026-12-10 12:02:38
399	103	OH-AO-00057	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 14:31:36	2026-12-10 14:34:15	2026-12-10 14:31:36	2026-12-10 14:34:15
336	123	OH-ZCC-00123	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 16:19:21	2026-11-30 16:31:06	2026-11-30 16:19:21	2026-11-30 16:31:06
337	123	OH-ZCC-00123	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 16:31:26	2026-11-30 16:43:58	2026-11-30 16:31:26	2026-11-30 16:43:58
341	142	OH-AI-00072	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 17:45:57	2026-11-30 17:48:29	2026-11-30 17:45:57	2026-11-30 17:48:29
349	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 11:12:53	2026-12-01 14:50:02	2026-12-01 11:12:53	2026-12-01 14:50:02
355	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 16:23:53	\N	2026-12-02 16:23:53	2026-12-02 16:23:53
361	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 15:07:27	2026-12-03 16:31:39	2026-12-03 15:07:27	2026-12-03 16:31:39
370	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-04 14:36:33	\N	2026-12-04 14:36:33	2026-12-04 14:36:33
374	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 14:58:52	2026-12-07 14:59:55	2026-12-07 14:58:52	2026-12-07 14:59:55
380	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 16:59:47	2026-12-07 16:59:52	2026-12-07 16:59:47	2026-12-07 16:59:52
381	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 17:02:44	2026-12-07 17:04:37	2026-12-07 17:02:44	2026-12-07 17:04:37
389	146	OH-AI-00075	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-08 12:08:24	\N	2026-12-08 12:08:24	2026-12-08 12:08:24
393	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-09 18:14:21	\N	2026-12-09 18:14:21	2026-12-09 18:14:21
396	103	OH-AO-00057	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 12:03:15	2026-12-10 12:46:28	2026-12-10 12:03:15	2026-12-10 12:46:28
338	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 16:44:31	2026-11-30 16:45:40	2026-11-30 16:44:31	2026-11-30 16:45:40
344	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 18:21:19	2026-11-30 18:30:28	2026-11-30 18:21:19	2026-11-30 18:30:28
350	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 14:50:30	2026-12-01 16:40:26	2026-12-01 14:50:30	2026-12-01 16:40:26
356	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 17:26:05	2026-12-02 17:46:11	2026-12-02 17:26:05	2026-12-02 17:46:11
358	114	OH-EP-00058	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 17:50:47	\N	2026-12-02 17:50:47	2026-12-02 17:50:47
362	121	OH-AI-00060	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 15:20:54	2026-12-03 15:21:27	2026-12-03 15:20:54	2026-12-03 15:21:27
376	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 16:53:25	2026-12-07 16:54:56	2026-12-07 16:53:25	2026-12-07 16:54:56
390	1	IND-S-00001	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-08 12:29:52	2026-12-08 18:16:18	2026-12-08 12:29:52	2026-12-08 18:16:18
339	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 16:47:41	2026-11-30 17:28:00	2026-11-30 16:47:41	2026-11-30 17:28:00
352	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-01 18:32:26	\N	2026-12-01 18:32:26	2026-12-01 18:32:26
357	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-02 17:46:37	2026-12-02 17:50:18	2026-12-02 17:46:37	2026-12-02 17:50:18
364	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 17:00:39	2026-12-03 18:04:37	2026-12-03 17:00:39	2026-12-03 18:04:37
398	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 14:29:58	2026-12-10 14:30:48	2026-12-10 14:29:58	2026-12-10 14:30:48
401	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 15:47:20	2026-12-10 17:57:43	2026-12-10 15:47:20	2026-12-10 17:57:43
409	102	OH-AI-00056	127.0.0.1	Dart/3.14 (dart:io)	OHP mobile app	OHP Mobile App	Mobile	1	2026-12-13 00:58:16	2026-12-13 01:00:31	2026-12-13 00:58:16	2026-12-13 01:00:31
340	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 17:28:28	2026-11-30 17:43:08	2026-11-30 17:28:28	2026-11-30 17:43:08
342	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-30 17:48:55	2026-11-30 17:50:56	2026-11-30 17:48:55	2026-11-30 17:50:56
365	3	IND-M-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 17:40:05	2026-12-03 17:43:11	2026-12-03 17:40:05	2026-12-03 17:43:11
366	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-03 17:55:27	2026-12-03 18:55:10	2026-12-03 17:55:27	2026-12-03 18:55:10
400	114	OH-EP-00058	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 14:34:55	2026-12-10 15:46:44	2026-12-10 14:34:55	2026-12-10 15:46:44
379	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 16:59:14	2026-12-07 16:59:22	2026-12-07 16:59:14	2026-12-07 16:59:22
384	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-07 17:15:47	2026-12-07 17:28:37	2026-12-07 17:15:47	2026-12-07 17:28:37
402	114	OH-EP-00058	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 17:58:13	\N	2026-12-10 17:58:13	2026-12-10 17:58:13
262	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-11-23 15:54:18	2026-12-12 01:22:27	2026-11-23 15:54:18	2026-12-12 01:22:27
410	1	IND-S-00001	127.0.0.1	Dart/3.14 (dart:io)	OHP mobile app	OHP Mobile App	Mobile	1	2026-12-13 01:01:00	2026-12-13 01:07:45	2026-12-13 01:01:00	2026-12-13 01:07:45
404	1	IND-S-00001	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-12 02:19:20	2026-12-12 02:20:14	2026-12-12 02:19:20	2026-12-12 02:20:14
405	1	IND-S-00001	127.0.0.1	Dart/3.14 (dart:io)	OHP mobile app	OHP Mobile App	Mobile	1	2026-12-12 02:20:35	2026-12-12 02:21:29	2026-12-12 02:20:35	2026-12-12 02:21:29
406	102	OH-AI-00056	127.0.0.1	Dart/3.14 (dart:io)	OHP mobile app	OHP Mobile App	Mobile	1	2026-12-12 02:25:04	\N	2026-12-12 02:25:04	2026-12-12 02:25:04
407	102	OH-AI-00056	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-12 02:26:13	2026-12-12 02:40:47	2026-12-12 02:26:13	2026-12-12 02:40:47
408	1	IND-S-00001	127.0.0.1	Dart/3.14 (dart:io)	OHP mobile app	OHP Mobile App	Mobile	1	2026-12-12 22:31:48	2026-12-12 22:39:51	2026-12-12 22:31:48	2026-12-12 22:39:51
411	123	OH-ZCC-00123	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 15:12:43	2026-12-14 16:53:50	2026-12-14 15:12:43	2026-12-14 16:53:50
419	128	OH-ZCC-00128	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 16:54:27	\N	2026-12-14 16:54:27	2026-12-14 16:54:27
418	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 16:51:40	2026-12-14 17:00:42	2026-12-14 16:51:40	2026-12-14 17:00:42
424	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:09:52	2026-12-14 17:36:21	2026-12-14 17:09:52	2026-12-14 17:36:21
430	151	OH-AG-00080	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:31:27	2026-12-14 18:53:32	2026-12-14 18:31:27	2026-12-14 18:53:32
431	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:53:32	2026-12-14 18:53:53	2026-12-14 18:53:32	2026-12-14 18:53:53
438	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 10:49:59	2026-12-16 11:19:40	2026-12-16 10:49:59	2026-12-16 11:19:40
439	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:19:40	2026-12-16 11:21:56	2026-12-16 11:19:41	2026-12-16 11:21:56
447	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:42:10	2026-12-16 11:46:16	2026-12-16 11:42:10	2026-12-16 11:46:16
450	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:57:53	2026-12-16 13:05:33	2026-12-16 11:57:53	2026-12-16 13:05:33
436	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 10:46:39	2026-12-16 13:11:05	2026-12-16 10:46:39	2026-12-16 13:11:05
453	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 14:04:22	2026-12-16 14:05:45	2026-12-16 14:04:22	2026-12-16 14:05:45
454	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 14:05:45	2026-12-16 14:39:27	2026-12-16 14:05:45	2026-12-16 14:39:27
462	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 10:29:16	2026-12-17 12:33:55	2026-12-17 10:29:16	2026-12-17 12:33:55
468	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 11:09:58	2026-12-18 11:10:52	2026-12-18 11:09:58	2026-12-18 11:10:52
469	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 11:10:52	2026-12-18 11:31:59	2026-12-18 11:10:52	2026-12-18 11:31:59
477	155	OH-ZCC-00155	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 16:09:15	\N	2026-12-18 16:09:15	2026-12-18 16:09:15
476	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 15:00:28	2026-12-18 17:16:20	2026-12-18 15:00:28	2026-12-18 17:16:20
479	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-21 14:54:48	\N	2026-12-21 14:54:48	2026-12-21 14:54:48
480	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-22 10:56:05	\N	2026-12-22 10:56:05	2026-12-22 10:56:05
482	128	OH-ZCC-00128	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 10:30:15	2026-12-23 12:38:53	2026-12-23 10:30:15	2026-12-23 12:38:53
487	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:44:14	2026-12-23 12:48:59	2026-12-23 12:44:14	2026-12-23 12:48:59
493	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 14:52:08	2026-12-23 15:01:23	2026-12-23 14:52:08	2026-12-23 15:01:23
494	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 15:01:23	2026-12-23 15:26:06	2026-12-23 15:01:23	2026-12-23 15:26:06
496	151	OH-AG-00080	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 15:27:59	2026-12-23 18:02:00	2026-12-23 15:27:59	2026-12-23 18:02:00
499	151	OH-AG-00080	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:17:04	2026-12-23 18:17:10	2026-12-23 18:17:04	2026-12-23 18:17:10
500	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:17:10	2026-12-23 18:17:14	2026-12-23 18:17:10	2026-12-23 18:17:14
501	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:17:14	2026-12-23 18:17:34	2026-12-23 18:17:14	2026-12-23 18:17:34
505	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:18:56	2026-12-23 18:19:01	2026-12-23 18:18:56	2026-12-23 18:19:01
506	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:19:01	2026-12-23 18:24:39	2026-12-23 18:19:01	2026-12-23 18:24:39
508	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:27:18	2026-12-23 18:30:42	2026-12-23 18:27:18	2026-12-23 18:30:42
509	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:30:42	2026-12-23 18:31:06	2026-12-23 18:30:42	2026-12-23 18:31:06
511	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:33:28	2026-12-23 18:33:42	2026-12-23 18:33:28	2026-12-23 18:33:42
412	147	OH-AI-00076	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 15:32:23	2026-12-14 15:36:32	2026-12-14 15:32:23	2026-12-14 15:36:32
420	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:00:42	2026-12-14 17:08:50	2026-12-14 17:00:42	2026-12-14 17:08:50
427	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:30:32	2026-12-14 18:30:46	2026-12-14 18:30:32	2026-12-14 18:30:46
428	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:30:46	2026-12-14 18:30:57	2026-12-14 18:30:46	2026-12-14 18:30:57
432	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:53:53	2026-12-14 18:54:28	2026-12-14 18:53:53	2026-12-14 18:54:28
433	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:54:28	2026-12-14 18:55:11	2026-12-14 18:54:28	2026-12-14 18:55:11
434	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:55:11	2026-12-14 18:55:14	2026-12-14 18:55:11	2026-12-14 18:55:14
435	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:55:14	\N	2026-12-14 18:55:14	2026-12-14 18:55:14
437	114	OH-EP-00058	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 10:48:06	\N	2026-12-16 10:48:06	2026-12-16 10:48:06
445	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:31:26	2026-12-16 11:42:03	2026-12-16 11:31:26	2026-12-16 11:42:03
459	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 16:08:07	2026-12-16 16:16:36	2026-12-16 16:08:07	2026-12-16 16:16:36
463	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 10:47:36	2026-12-17 10:57:59	2026-12-17 10:47:36	2026-12-17 10:57:59
465	3	IND-M-00001	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 11:07:56	\N	2026-12-17 11:07:56	2026-12-17 11:07:56
467	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 13:03:43	\N	2026-12-17 13:03:43	2026-12-17 13:03:43
470	114	OH-EP-00058	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 11:12:49	2026-12-18 12:36:31	2026-12-18 11:12:49	2026-12-18 12:36:31
471	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 11:32:00	2026-12-18 12:57:08	2026-12-18 11:32:00	2026-12-18 12:57:08
481	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-22 11:01:06	\N	2026-12-22 11:01:06	2026-12-22 11:01:06
483	103	OH-AO-00057	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:20:48	2026-12-23 18:02:05	2026-12-23 12:20:48	2026-12-23 18:02:05
512	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:33:42	2026-12-23 18:34:19	2026-12-23 18:33:42	2026-12-23 18:34:19
513	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:34:19	2026-12-23 18:34:54	2026-12-23 18:34:19	2026-12-23 18:34:54
516	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:36:17	\N	2026-12-23 18:36:17	2026-12-23 18:36:17
525	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 16:13:40	\N	2026-12-24 16:13:40	2026-12-24 16:13:40
413	148	OH-AG-00077	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 15:39:52	\N	2026-12-14 15:39:52	2026-12-14 15:39:52
421	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:08:50	2026-12-14 17:09:03	2026-12-14 17:08:50	2026-12-14 17:09:03
422	150	OH-AG-00079	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:09:03	2026-12-14 17:09:31	2026-12-14 17:09:03	2026-12-14 17:09:31
423	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:09:31	2026-12-14 17:09:52	2026-12-14 17:09:31	2026-12-14 17:09:52
425	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:36:21	2026-12-14 17:37:08	2026-12-14 17:36:21	2026-12-14 17:37:08
440	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:21:56	2026-12-16 11:22:00	2026-12-16 11:21:56	2026-12-16 11:22:00
441	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:22:00	2026-12-16 11:25:27	2026-12-16 11:22:00	2026-12-16 11:25:27
455	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 14:39:27	2026-12-16 15:59:42	2026-12-16 14:39:27	2026-12-16 15:59:42
460	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 16:16:36	2026-12-16 17:31:51	2026-12-16 16:16:36	2026-12-16 17:31:51
464	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 10:57:59	\N	2026-12-17 10:57:59	2026-12-17 10:57:59
466	114	OH-EP-00058	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-17 12:34:30	2026-12-17 13:03:09	2026-12-17 12:34:30	2026-12-17 13:03:09
472	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 12:37:26	\N	2026-12-18 12:37:26	2026-12-18 12:37:26
484	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:30:07	2026-12-23 12:30:18	2026-12-23 12:30:07	2026-12-23 12:30:18
485	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:30:18	2026-12-23 12:44:14	2026-12-23 12:30:18	2026-12-23 12:44:14
488	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:48:59	2026-12-23 12:49:06	2026-12-23 12:48:59	2026-12-23 12:49:06
486	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:43:16	2026-12-23 12:57:52	2026-12-23 12:43:16	2026-12-23 12:57:52
489	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:49:06	2026-12-23 13:06:22	2026-12-23 12:49:06	2026-12-23 13:06:22
492	151	OH-AG-00080	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 13:06:22	2026-12-23 14:52:08	2026-12-23 13:06:22	2026-12-23 14:52:08
495	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 15:26:06	2026-12-23 15:27:59	2026-12-23 15:26:06	2026-12-23 15:27:59
517	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 10:24:17	2026-12-24 11:11:38	2026-12-24 10:24:17	2026-12-24 11:11:38
520	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:12:28	2026-12-24 11:12:44	2026-12-24 11:12:28	2026-12-24 11:12:44
526	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 10:22:37	\N	2026-12-28 10:22:37	2026-12-28 10:22:37
528	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 12:13:05	2026-12-28 12:13:28	2026-12-28 12:13:05	2026-12-28 12:13:28
532	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-29 17:19:36	\N	2026-12-29 17:19:36	2026-12-29 17:19:36
533	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-29 17:22:09	\N	2026-12-29 17:22:09	2026-12-29 17:22:09
414	103	OH-AO-00057	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 15:53:50	2026-12-14 15:54:34	2026-12-14 15:53:50	2026-12-14 15:54:34
426	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 17:37:56	2026-12-14 18:28:54	2026-12-14 17:37:56	2026-12-14 18:28:54
442	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:25:27	2026-12-16 11:25:35	2026-12-16 11:25:27	2026-12-16 11:25:35
444	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:26:08	2026-12-16 11:31:26	2026-12-16 11:26:08	2026-12-16 11:31:26
461	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 17:31:51	\N	2026-12-16 17:31:51	2026-12-16 17:31:51
473	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 12:44:56	2026-12-18 16:07:24	2026-12-18 12:44:56	2026-12-18 16:07:24
490	128	OH-ZCC-00128	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 12:58:35	2026-12-23 13:00:44	2026-12-23 12:58:35	2026-12-23 13:00:44
491	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 13:01:06	\N	2026-12-23 13:01:06	2026-12-23 13:01:06
518	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:11:38	2026-12-24 11:12:01	2026-12-24 11:11:38	2026-12-24 11:12:01
519	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:12:01	2026-12-24 11:12:28	2026-12-24 11:12:01	2026-12-24 11:12:28
527	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 12:06:21	2026-12-28 12:13:05	2026-12-28 12:06:21	2026-12-28 12:13:05
529	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 12:13:28	2026-12-28 13:02:05	2026-12-28 12:13:28	2026-12-28 13:02:05
534	114	OH-EP-00058	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-29 17:23:36	\N	2026-12-29 17:23:36	2026-12-29 17:23:36
415	141	OH-AI-00071	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 15:57:00	2026-12-14 16:08:47	2026-12-14 15:57:00	2026-12-14 16:08:47
443	151	OH-AG-00080	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:25:35	2026-12-16 11:26:08	2026-12-16 11:25:35	2026-12-16 11:26:08
448	151	OH-AG-00080	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:46:16	2026-12-16 11:46:24	2026-12-16 11:46:16	2026-12-16 11:46:24
449	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:46:24	2026-12-16 11:57:53	2026-12-16 11:46:24	2026-12-16 11:57:53
452	128	OH-ZCC-00128	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 13:11:31	\N	2026-12-16 13:11:31	2026-12-16 13:11:31
456	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 15:59:42	2026-12-16 16:00:08	2026-12-16 15:59:42	2026-12-16 16:00:08
474	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 12:57:08	2026-12-18 14:13:57	2026-12-18 12:57:08	2026-12-18 14:13:57
478	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 17:17:10	\N	2026-12-18 17:17:10	2026-12-18 17:17:10
497	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:02:00	2026-12-23 18:17:04	2026-12-23 18:02:00	2026-12-23 18:17:04
502	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:17:34	2026-12-23 18:17:38	2026-12-23 18:17:34	2026-12-23 18:17:38
503	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:17:38	2026-12-23 18:18:15	2026-12-23 18:17:38	2026-12-23 18:18:15
521	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:12:44	2026-12-24 11:30:52	2026-12-24 11:12:44	2026-12-24 11:30:52
522	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:30:52	2026-12-24 11:31:35	2026-12-24 11:30:52	2026-12-24 11:31:35
531	103	OH-AO-00057	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 13:05:11	\N	2026-12-28 13:05:11	2026-12-28 13:05:11
530	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-28 13:02:05	2026-12-28 17:44:07	2026-12-28 13:02:05	2026-12-28 17:44:07
397	141	OH-AI-00071	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-10 12:48:36	2026-12-14 16:29:34	2026-12-10 12:48:36	2026-12-14 16:29:34
417	141	OH-AI-00071	127.0.0.1	curl/8.23.0	0	0	0	1	2026-12-14 16:29:45	\N	2026-12-14 16:29:45	2026-12-14 16:29:45
429	145	OH-AI-00074	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-14 18:30:57	2026-12-14 18:31:27	2026-12-14 18:30:57	2026-12-14 18:31:27
446	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 11:42:03	2026-12-16 11:42:10	2026-12-16 11:42:03	2026-12-16 11:42:10
451	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 13:05:33	2026-12-16 14:04:22	2026-12-16 13:05:33	2026-12-16 14:04:22
457	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 16:00:09	2026-12-16 16:03:33	2026-12-16 16:00:09	2026-12-16 16:03:33
458	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-16 16:03:33	2026-12-16 16:08:07	2026-12-16 16:03:33	2026-12-16 16:08:07
475	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-18 14:27:55	\N	2026-12-18 14:27:55	2026-12-18 14:27:55
498	128	OH-ZCC-00128	10.18.97.186	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:02:23	\N	2026-12-23 18:02:23	2026-12-23 18:02:23
504	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:18:15	2026-12-23 18:18:56	2026-12-23 18:18:15	2026-12-23 18:18:56
507	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:24:39	2026-12-23 18:27:18	2026-12-23 18:24:39	2026-12-23 18:27:18
510	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:31:06	2026-12-23 18:33:28	2026-12-23 18:31:06	2026-12-23 18:33:28
514	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:34:54	2026-12-23 18:35:47	2026-12-23 18:34:54	2026-12-23 18:35:47
515	150	OH-AG-00079	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-23 18:35:47	2026-12-23 18:36:17	2026-12-23 18:35:47	2026-12-23 18:36:17
524	1	IND-S-00001	192.168.56.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 12:58:02	\N	2026-12-24 12:58:02	2026-12-24 12:58:02
523	145	OH-AI-00074	::1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36	WebKit	Chrome	Windows	1	2026-12-24 11:31:35	2026-12-24 16:13:40	2026-12-24 11:31:35	2026-12-24 16:13:40
\.


--
-- Data for Name: menu_items; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.menu_items (id, title, target, url, parent_id, order_index, is_main, is_footer, type, active, created_by, created_at, updated_at, footer_order, description, icon) FROM stdin;
1	Home	_self	/	\N	1	1	0	1	1	1	2026-01-22 11:24:16	2026-12-09 15:33:01	\N	\N	\N
5	Artists	_self	/artist-list	\N	5	1	0	1	1	1	2026-08-04 12:24:34	2026-12-09 15:33:01	\N	\N	\N
3	Art Forms	_self	/art-forms	\N	6	1	0	1	1	1	2026-01-20 18:04:42	2026-12-09 15:33:01	\N	\N	\N
27	FAQ	_self	/faq	54	10	1	0	2	1	1	2026-01-20 11:56:57	2026-12-09 15:33:01	\N	Answers to common questions	bi-question-circle
38	Photos & Videos	_self	/gallery	4	12	1	0	1	1	1	2026-11-04 16:17:55	2026-12-09 15:33:01	\N	Photos and videos from performances	bi-images
39	Events	_self	/events	4	13	1	0	1	1	1	2026-11-04 16:18:58	2026-12-09 15:33:01	\N	Cultural events across India	bi-calendar-event
52	About Us	_self	#	\N	2	1	0	1	1	1	2026-11-28 12:14:03	2026-12-09 15:33:01	\N	The Ministry of Culture's portal connecting Indian artists with opportunities to perform.	bi-info-circle
54	Resources	_self	#	\N	7	1	0	1	1	1	2026-12-09 15:28:11	2026-12-09 15:33:01	\N	Workshops, updates and answers to help artists and organisers.	bi-journal-text
4	Media	_self	#	\N	11	1	0	1	1	1	2026-08-04 12:20:36	2026-12-09 15:33:01	\N	Artists and events bringing India's heritage to the stage.	bi-camera-video
2	Announcements	_self	/announcements	54	9	1	0	3	1	1	2026-08-03 18:51:15	2026-12-14 17:29:16	\N	News, notices and updates	bi-newspaper
35	Terms Conditions	_self	/content/terms-conditions	\N	15	0	1	2	1	1	2026-09-09 12:04:10	2026-12-17 13:11:06	10	\N	\N
37	Disclaimer's	_self	/content/disclaimer	\N	16	0	1	2	1	1	2026-09-09 12:11:44	2026-12-17 13:11:06	11	\N	\N
34	Privacy Policy	_self	/content/privacy-policy	\N	17	0	1	2	1	1	2026-09-09 12:03:10	2026-12-17 13:11:06	12	\N	\N
33	Copyright Policy	_self	/content/copyright-policy	\N	18	0	1	2	1	1	2026-09-09 12:02:26	2026-12-17 13:11:06	13	\N	\N
36	Hyperlinking Policy	_self	/content/hyperlinking-policy	\N	19	0	1	2	1	1	2026-09-09 12:05:21	2026-12-17 13:11:06	14	\N	\N
59	Sangeet Natak Akademi (SNA)	_self	/content/sangeet-natak-akademi-sna	52	54	1	0	2	1	1	2026-12-14 17:56:46	2026-12-17 13:15:42	7	\N	\N
58	National School of Drama (NSD)	_self	/content/national-school-of-drama-nsd	52	52	1	0	2	1	1	2026-12-14 17:47:58	2026-12-17 13:16:05	6	\N	\N
57	Kalakshetra Foundation	_self	/content/kalakshetra-foundation	52	51	1	0	2	1	1	2026-12-14 17:46:23	2026-12-17 13:18:29	5	\N	\N
56	Centre for Cultural Resources and Training (CCRT)	_self	/content/centre-for-cultural-resources-and-training-ccrt	52	50	1	0	2	1	1	2026-12-14 17:43:18	2026-12-17 13:18:51	4	\N	\N
6	Opportunity Hub	_self	/about-us	52	3	1	1	2	1	1	2026-08-03 18:54:43	2026-12-17 13:11:06	1	Our mission and how the portal works	bi-stars
51	Zonal Cultural Centres (ZCC)	_self	/content/zonal-cultural-centres-zcc	52	4	1	1	2	1	1	2026-11-27 17:47:50	2026-12-17 13:11:06	2	The seven centres that verify artists	bi-geo-alt
40	Help Centre	_self	/content/help-centre	\N	20	0	1	2	0	\N	2026-11-13 10:30:40	2026-12-17 13:11:06	3	\N	\N
55	Workshop	_self	/workshop	54	8	1	1	1	1	1	2026-12-09 15:32:09	2026-12-17 13:11:06	8	Upcoming workshops by the ZCCs	bi-easel
24	Contact Us	_self	/contact-us	\N	14	1	1	2	1	1	2026-01-20 12:09:51	2026-12-17 13:11:06	9	\N	\N
\.


--
-- Data for Name: message_templates; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.message_templates (id, channel, code, sr_no, module_name, title, subject, body, receiver, placeholders, default_subject, default_body, dlt_template_id, active, locked, proposed, updated_by, created_at, updated_at) FROM stdin;
4	email	registration_success_organisation	4	Registration	Organisation registration successful	Opportunity Hub | Organisation registration successful	<p>Dear [Recipient Name],</p><p>Your organisation account has been created on Opportunity Hub. Registration ID: [Registration ID].<br>\nKindly log in to complete or review your organisation profile.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Organisation / Institute	["Recipient Name", "Registration ID", "Login Link"]	Opportunity Hub | Organisation registration successful	<p>Dear [Recipient Name],</p><p>Your organisation account has been created on Opportunity Hub. Registration ID: [Registration ID].<br>\nKindly log in to complete or review your organisation profile.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
71	sms	mobile_otp	1	Registration	Mobile Verification OTP	\N	Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP. Team OHP - Ministry of Culture	All Users	["OTP", "Validity"]	\N	Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP. Team OHP - Ministry of Culture	\N	t	t	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
30	email	opportunity_invitation	28	Find Opportunities	Invitation to a performance opportunity	Opportunity Hub | Invitation to a performance opportunity	<p>Dear [Recipient Name],</p><p>You have received an invitation from [Organiser] for [Event Name] (Event ID: [Event ID]).<br>\nEvent date: [Date]<br>\nVenue: [Venue]<br>\nMessage: [Message]<br>\nKindly log in to review the requirements and respond by [Response Deadline]: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Organiser", "Event Name", "Event ID", "Date", "Venue", "Message", "Response Deadline", "View Link"]	Opportunity Hub | Invitation to a performance opportunity	<p>Dear [Recipient Name],</p><p>You have received an invitation from [Organiser] for [Event Name] (Event ID: [Event ID]).<br>\nEvent date: [Date]<br>\nVenue: [Venue]<br>\nMessage: [Message]<br>\nKindly log in to review the requirements and respond by [Response Deadline]: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
46	email	booking_cancelled	31	Booking Management	Booking cancelled	Opportunity Hub | Booking cancelled	<p>Dear [Recipient Name],</p><p>Your booking for [Event Name] (Event ID: [Event ID]) has been cancelled.<br>\nRemarks: [Remarks]<br>\nPlease log in to review the current status. Any mutually agreed arrangements should be addressed directly between the parties.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist	["Recipient Name", "Event Name", "Event ID", "Remarks", "Date", "Venue", "Organiser", "View Link"]	Opportunity Hub | Booking cancelled	<p>Dear [Recipient Name],</p><p>Your booking for [Event Name] (Event ID: [Event ID]) has been cancelled.<br>\nRemarks: [Remarks]<br>\nPlease log in to review the current status. Any mutually agreed arrangements should be addressed directly between the parties.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
77	sms	profile_approved	7	Artist Verification	Profile Approved	\N	Your profile [Registration ID] has been verified on Opportunity Hub. Log in to explore performance opportunities. Team OHP - Ministry of Culture	Artist	["Registration ID", "Recipient Name"]	\N	Your profile [Registration ID] has been verified on Opportunity Hub. Log in to explore performance opportunities. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
5	email	registration_success_partner	5	Registration	Engagement Partner registration successful	Opportunity Hub | Engagement Partner registration successful	<p>Dear [Recipient Name],</p><p>Your Engagement Partner account has been created successfully. Registration ID: [Registration ID].<br>\nYou may log in to explore artist profiles and post performance opportunities.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Engagement Partner	["Recipient Name", "Registration ID", "Login Link"]	Opportunity Hub | Engagement Partner registration successful	<p>Dear [Recipient Name],</p><p>Your Engagement Partner account has been created successfully. Registration ID: [Registration ID].<br>\nYou may log in to explore artist profiles and post performance opportunities.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
86	email	account_setup_link	6	Registration	Set your password	Opportunity Hub | Set your password	<p>Dear User,</p><p>An Opportunity Hub account has been created for you. Use this link to set your password and activate your account:<br>\n[Set Password Link]<br>\nThe link is valid for 24 hours. If you did not expect this email, you can ignore it.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist registered by an official / bulk import	["Set Password Link"]	Opportunity Hub | Set your password	<p>Dear User,</p><p>An Opportunity Hub account has been created for you. Use this link to set your password and activate your account:<br>\n[Set Password Link]<br>\nThe link is valid for 24 hours. If you did not expect this email, you can ignore it.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	t	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
87	email	login_otp	7	Login / Forgot Password	Login verification code	Opportunity Hub | Login verification code	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub login verification code is [OTP]. It is valid for [Validity] minutes.<br>\nDo not share this code. If you did not try to log in, please change your password.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Registered User (2-step login)	["Recipient Name", "OTP", "Validity"]	Opportunity Hub | Login verification code	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub login verification code is [OTP]. It is valid for [Validity] minutes.<br>\nDo not share this code. If you did not try to log in, please change your password.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	t	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
88	email	password_reset_link	8	Login / Forgot Password	Reset your password	Opportunity Hub | Reset your password	<p>Dear [Recipient Name],</p><p>We received a request to reset your Opportunity Hub password. Use this link to set a new password:<br>\n[Reset Link]<br>\nThe link is valid for [Validity] minutes. If you did not request a reset, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Registered User	["Recipient Name", "Reset Link", "Validity"]	Opportunity Hub | Reset your password	<p>Dear [Recipient Name],</p><p>We received a request to reset your Opportunity Hub password. Use this link to set a new password:<br>\n[Reset Link]<br>\nThe link is valid for [Validity] minutes. If you did not request a reset, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	t	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
7	email	password_reset_success	9	Login / Forgot Password	Password reset successful	Opportunity Hub | Password reset successful	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub password has been reset successfully.<br>\nIf you did not make this change, please contact portal support immediately.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Registered User	["Recipient Name", "Login Link"]	Opportunity Hub | Password reset successful	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub password has been reset successfully.<br>\nIf you did not make this change, please contact portal support immediately.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
8	email	password_changed	10	Account Management	Password changed	Opportunity Hub | Password changed	<p>Dear [Recipient Name],</p><p>Your account password was changed on [Date] at [Time].<br>\nIf you did not authorise this change, please contact portal support immediately.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Registered User	["Recipient Name", "Date", "Time"]	Opportunity Hub | Password changed	<p>Dear [Recipient Name],</p><p>Your account password was changed on [Date] at [Time].<br>\nIf you did not authorise this change, please contact portal support immediately.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	1	2026-12-21 15:26:15	2026-12-21 16:13:57
89	email	account_suspended	11	Account Management	Account suspended	Opportunity Hub | Account suspended	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been suspended until [Until].<br>\nReason: [Reason]<br>\nFor clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Account holder	["Recipient Name", "Registration ID", "Until", "Reason"]	Opportunity Hub | Account suspended	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been suspended until [Until].<br>\nReason: [Reason]<br>\nFor clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
90	email	account_reinstated	12	Account Management	Account reinstated	Opportunity Hub | Account reinstated	<p>Dear [Recipient Name],</p><p>The suspension of your Opportunity Hub account [Registration ID] has been lifted. You can log in again: [Login Link]<br>\nRemarks: [Reason]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Account holder	["Recipient Name", "Registration ID", "Login Link", "Reason"]	Opportunity Hub | Account reinstated	<p>Dear [Recipient Name],</p><p>The suspension of your Opportunity Hub account [Registration ID] has been lifted. You can log in again: [Login Link]<br>\nRemarks: [Reason]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
73	sms	password_reset_otp	3	Login	Forgot Password OTP	\N	Your OTP to reset your Opportunity Hub password is [OTP]. Do not share this OTP with anyone. Team OHP - Ministry of Culture	All Users	["OTP", "Validity"]	\N	Your OTP to reset your Opportunity Hub password is [OTP]. Do not share this OTP with anyone. Team OHP - Ministry of Culture	\N	t	t	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
91	email	account_revoked	13	Account Management	Account revoked	Opportunity Hub | Account revoked	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been revoked.<br>\nReason: [Reason]<br>\nFor clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Account holder	["Recipient Name", "Registration ID", "Reason"]	Opportunity Hub | Account revoked	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been revoked.<br>\nReason: [Reason]<br>\nFor clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
92	email	account_restored	14	Account Management	Account restored	Opportunity Hub | Account restored	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been restored. You can log in again: [Login Link]<br>\nRemarks: [Reason]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Account holder	["Recipient Name", "Registration ID", "Login Link", "Reason"]	Opportunity Hub | Account restored	<p>Dear [Recipient Name],</p><p>Your Opportunity Hub account [Registration ID] has been restored. You can log in again: [Login Link]<br>\nRemarks: [Reason]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
13	email	profile_approved	15	Artist Verification	Artist profile approved	Opportunity Hub | Artist profile approved	<p>Dear [Recipient Name],</p><p>Your profile [Registration ID] has been approved by the authorised ZCC.<br>\nYou may log in to view your verified profile and explore relevant opportunities. Approval does not guarantee a booking or financial benefit.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "Remarks", "Login Link"]	Opportunity Hub | Artist profile approved	<p>Dear [Recipient Name],</p><p>Your profile [Registration ID] has been approved by the authorised ZCC.<br>\nYou may log in to view your verified profile and explore relevant opportunities. Approval does not guarantee a booking or financial benefit.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
14	email	profile_not_approved	16	Artist Verification	Artist profile not approved	Opportunity Hub | Artist profile not approved	<p>Dear [Recipient Name],</p><p>Your profile [Registration ID] has not been approved following review.<br>\nRemarks: [Remarks]<br>\nKindly log in to My Application to view the decision, correct the details and resubmit. For clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "Remarks", "Login Link"]	Opportunity Hub | Artist profile not approved	<p>Dear [Recipient Name],</p><p>Your profile [Registration ID] has not been approved following review.<br>\nRemarks: [Remarks]<br>\nKindly log in to My Application to view the decision, correct the details and resubmit. For clarification, please contact portal support.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
15	email	profile_corrections_required	17	Artist Verification	Corrections required in your profile	Opportunity Hub | Corrections required in your profile	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] requires certain corrections.<br>\nRemarks: [Remarks]<br>\nKindly log in to My Application, review the remarks and resubmit the updated profile for verification.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "Remarks", "Login Link"]	Opportunity Hub | Corrections required in your profile	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] requires certain corrections.<br>\nRemarks: [Remarks]<br>\nKindly log in to My Application, review the remarks and resubmit the updated profile for verification.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
16	email	profile_resubmitted	18	My Application	Artist profile resubmitted	Opportunity Hub | Artist profile resubmitted	<p>Dear [Recipient Name],</p><p>Your updated profile [Registration ID] has been resubmitted to [ZCC Name] for review.<br>\nYou may track the status on your dashboard.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "ZCC Name", "Login Link"]	Opportunity Hub | Artist profile resubmitted	<p>Dear [Recipient Name],</p><p>Your updated profile [Registration ID] has been resubmitted to [ZCC Name] for review.<br>\nYou may track the status on your dashboard.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
18	email	update_request_submitted	19	Update Requests	Profile update request submitted	Opportunity Hub | Profile update request submitted	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] has been submitted to [ZCC Name] for review.<br>\nKindly track the request status through your dashboard.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "ZCC Name", "Login Link"]	Opportunity Hub | Profile update request submitted	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] has been submitted to [ZCC Name] for review.<br>\nKindly track the request status through your dashboard.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
19	email	update_request_approved	20	Update Requests	Profile update request approved	Opportunity Hub | Profile update request approved	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] has been approved.<br>\nPlease log in to view your updated profile.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Registration ID", "Remarks", "Login Link"]	Opportunity Hub | Profile update request approved	<p>Dear [Recipient Name],</p><p>Your profile update request for [Registration ID] has been approved.<br>\nPlease log in to view your updated profile.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
74	sms	password_reset_success	4	Login	Password Reset Successful	\N	Your Opportunity Hub password has been reset successfully. Team OHP - Ministry of Culture	All Users	["Recipient Name"]	\N	Your Opportunity Hub password has been reset successfully. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
59	email	zcc_profile_resubmitted	21	Artist Management	Artist profile resubmitted for review	Opportunity Hub | Artist profile resubmitted for review	<p>Respected Sir/Madam,</p><p>Artist profile [Registration ID] ([Artist Name]) has been resubmitted to your ZCC for verification.<br>\nKindly review the updated application through the authorised dashboard: [Review Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Authorised ZCC Official	["Registration ID", "Artist Name", "Review Link"]	Opportunity Hub | Artist profile resubmitted for review	<p>Respected Sir/Madam,</p><p>Artist profile [Registration ID] ([Artist Name]) has been resubmitted to your ZCC for verification.<br>\nKindly review the updated application through the authorised dashboard: [Review Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
60	email	zcc_update_request	22	Update Requests	Artist profile update request awaiting review	Opportunity Hub | Artist profile update request awaiting review	<p>Respected Sir/Madam,</p><p>A profile update request for [Registration ID] ([Artist Name]) is awaiting review.<br>\nKindly log in to the authorised ZCC dashboard to review the details and take appropriate action: [Review Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Authorised ZCC Official	["Registration ID", "Artist Name", "Review Link"]	Opportunity Hub | Artist profile update request awaiting review	<p>Respected Sir/Madam,</p><p>A profile update request for [Registration ID] ([Artist Name]) is awaiting review.<br>\nKindly log in to the authorised ZCC dashboard to review the details and take appropriate action: [Review Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
23	email	assessment_invitation	23	Performance Assessment	Invitation for performance assessment	Opportunity Hub | Invitation for performance assessment	<p>Dear [Recipient Name],</p><p>You are invited by your ZCC for a performance assessment ([Mode]).<br>\nDate and time: [Date], [Time]<br>\nVenue / meeting link: [Venue]<br>\nInstructions: [Instructions]<br>\nPlease log in for reporting instructions and required documents.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Mode", "Date", "Time", "Venue", "Instructions", "Registration ID", "Login Link"]	Opportunity Hub | Invitation for performance assessment	<p>Dear [Recipient Name],</p><p>You are invited by your ZCC for a performance assessment ([Mode]).<br>\nDate and time: [Date], [Time]<br>\nVenue / meeting link: [Venue]<br>\nInstructions: [Instructions]<br>\nPlease log in for reporting instructions and required documents.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
25	email	assessment_rescheduled	24	Performance Assessment	Performance assessment rescheduled	Opportunity Hub | Performance assessment rescheduled	<p>Dear [Recipient Name],</p><p>Your performance assessment has been rescheduled to [Date] at [Time].<br>\nVenue / meeting link: [Venue]<br>\nKindly log in to review the revised venue and instructions.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Date", "Time", "Venue", "Registration ID", "Mode", "Instructions", "Login Link"]	Opportunity Hub | Performance assessment rescheduled	<p>Dear [Recipient Name],</p><p>Your performance assessment has been rescheduled to [Date] at [Time].<br>\nVenue / meeting link: [Venue]<br>\nKindly log in to review the revised venue and instructions.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
26	email	assessment_cancelled	25	Performance Assessment	Performance assessment cancelled	Opportunity Hub | Performance assessment cancelled	<p>Dear [Recipient Name],</p><p>Your scheduled performance assessment on [Date] has been cancelled.<br>\nReason: [Reason]<br>\nKindly check the portal for further instructions from the respective ZCC.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Date", "Reason", "Registration ID", "Time", "Login Link"]	Opportunity Hub | Performance assessment cancelled	<p>Dear [Recipient Name],</p><p>Your scheduled performance assessment on [Date] has been cancelled.<br>\nReason: [Reason]<br>\nKindly check the portal for further instructions from the respective ZCC.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
27	email	event_contact_email_otp	26	Post an Opportunity	Verify event contact email	Opportunity Hub | Verify event contact email	<p>Dear [Recipient Name],</p><p>Your verification code for the event contact email on Opportunity Hub is [OTP]. It is valid for [Validity] minutes.<br>\nPlease do not share this code. If you did not request it, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Designated event contact	["Recipient Name", "OTP", "Validity"]	Opportunity Hub | Verify event contact email	<p>Dear [Recipient Name],</p><p>Your verification code for the event contact email on Opportunity Hub is [OTP]. It is valid for [Validity] minutes.<br>\nPlease do not share this code. If you did not request it, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	t	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
29	email	new_opportunity_match	27	Find Opportunities	New performance opportunity	Opportunity Hub | New performance opportunity	<p>Dear [Recipient Name],</p><p>A new performance opportunity matching your selected art form and location preferences is available.<br>\nEvent: [Event Name]<br>\nEvent ID: [Event ID]<br>\nEvent date: [Date]<br>\nVenue: [Venue]<br>\nLast date to respond: [Response Deadline]<br>\nKindly log in to review the details and respond if interested: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist / Group Leader / Organisation	["Recipient Name", "Event Name", "Event ID", "Date", "Venue", "Response Deadline", "View Link", "Organiser"]	Opportunity Hub | New performance opportunity	<p>Dear [Recipient Name],</p><p>A new performance opportunity matching your selected art form and location preferences is available.<br>\nEvent: [Event Name]<br>\nEvent ID: [Event ID]<br>\nEvent date: [Date]<br>\nVenue: [Venue]<br>\nLast date to respond: [Response Deadline]<br>\nKindly log in to review the details and respond if interested: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
1	email	registration_email_otp	1	Registration	Verify your email address	Opportunity Hub | Verify your email address	<p>Dear User,</p><p>Your email verification code for Opportunity Hub registration is [OTP]. This code is valid for [Validity] minutes.<br>\nPlease do not share this code. If you did not request it, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Applicant	["OTP", "Validity"]	Opportunity Hub | Verify your email address	<p>Dear User,</p><p>Your email verification code for Opportunity Hub registration is [OTP]. This code is valid for [Validity] minutes.<br>\nPlease do not share this code. If you did not request it, ignore this email.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	t	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
31	email	artist_response_received	29	My Opportunities	Artist response received	Opportunity Hub | Artist response received	<p>Dear [Recipient Name],</p><p>[Artist Name] has responded to your opportunity [Event Name] ([Event ID]).<br>\nResponse: [Response]<br>\nNote: [Message]<br>\nKindly log in to review the response and coordinate with the artist if suitable: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Engagement Partner	["Recipient Name", "Artist Name", "Event Name", "Event ID", "Response", "Message", "View Link", "Date"]	Opportunity Hub | Artist response received	<p>Dear [Recipient Name],</p><p>[Artist Name] has responded to your opportunity [Event Name] ([Event ID]).<br>\nResponse: [Response]<br>\nNote: [Message]<br>\nKindly log in to review the response and coordinate with the artist if suitable: [View Link]</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
44	email	booking_confirmed	30	Booking Management	Booking confirmed	Opportunity Hub | Booking confirmed	<p>Dear [Recipient Name],</p><p>Your booking for [Event Name] is confirmed.<br>\nEvent ID: [Event ID]<br>\nDate and time: [Date]<br>\nVenue: [Venue]<br>\nPlease log in to review the confirmed details and coordinate the arrangements: [View Link]</p><p>Opportunity Hub facilitates engagement only. Payment, travel, accommodation and performance arrangements are to be agreed directly between the parties, subject to applicable law.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Artist	["Recipient Name", "Event Name", "Event ID", "Date", "Venue", "View Link", "Organiser", "Remarks"]	Opportunity Hub | Booking confirmed	<p>Dear [Recipient Name],</p><p>Your booking for [Event Name] is confirmed.<br>\nEvent ID: [Event ID]<br>\nDate and time: [Date]<br>\nVenue: [Venue]<br>\nPlease log in to review the confirmed details and coordinate the arrangements: [View Link]</p><p>Opportunity Hub facilitates engagement only. Payment, travel, accommodation and performance arrangements are to be agreed directly between the parties, subject to applicable law.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
62	email	alerts_confirm_subscription	32	Newsletter	Confirm your email subscription	Opportunity Hub | Confirm your email subscription	<p>Dear Subscriber,</p><p>Thank you for subscribing to Opportunity Hub updates.<br>\nPlease confirm your subscription using this link: [Confirmation Link]<br>\nThe link is valid for [Validity] hours. If you did not request these updates, no action is required.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Email Subscriber	["Confirmation Link", "Validity"]	Opportunity Hub | Confirm your email subscription	<p>Dear Subscriber,</p><p>Thank you for subscribing to Opportunity Hub updates.<br>\nPlease confirm your subscription using this link: [Confirmation Link]<br>\nThe link is valid for [Validity] hours. If you did not request these updates, no action is required.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
75	sms	password_changed	5	Login	Password Changed	\N	Your Opportunity Hub password was changed on [Date] at [Time]. If you did not do this, please contact portal support. Team OHP - Ministry of Culture	All Users	["Date", "Time", "Recipient Name"]	\N	Your Opportunity Hub password was changed on [Date] at [Time]. If you did not do this, please contact portal support. Team OHP - Ministry of Culture	\N	t	f	f	1	2026-12-21 15:26:15	2026-12-21 16:13:57
93	email	newsletter_upcoming_event	34	Newsletter	Upcoming event: [Event Name]	Opportunity Hub | Upcoming event: [Event Name]	<p>Dear Subscriber,</p><p>A new event is coming up on Opportunity Hub.<br>\nEvent: [Event Name]<br>\nDate: [Date]<br>\nVenue: [Venue]<br>\n[Description]<br>\nView the details: [View Link]<br>\nTo stop receiving these updates, use [Unsubscribe Link].</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Email Subscriber	["Event Name", "Date", "Venue", "Description", "View Link", "Unsubscribe Link"]	Opportunity Hub | Upcoming event: [Event Name]	<p>Dear Subscriber,</p><p>A new event is coming up on Opportunity Hub.<br>\nEvent: [Event Name]<br>\nDate: [Date]<br>\nVenue: [Venue]<br>\n[Description]<br>\nView the details: [View Link]<br>\nTo stop receiving these updates, use [Unsubscribe Link].</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	f	f	f	1	2026-12-21 16:10:48	2026-12-21 17:43:26
63	email	alerts_subscription_confirmed	33	Newsletter	Subscription confirmed	Opportunity Hub | Subscription confirmed	<p>Dear Subscriber,</p><p>Your subscription to Opportunity Hub updates has been confirmed.<br>\nYou will receive updates about upcoming events. To stop receiving these updates, use [Unsubscribe Link].</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Email Subscriber	["Unsubscribe Link"]	Opportunity Hub | Subscription confirmed	<p>Dear Subscriber,</p><p>Your subscription to Opportunity Hub updates has been confirmed.<br>\nYou will receive updates about upcoming events. To stop receiving these updates, use [Unsubscribe Link].</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	1	2026-12-21 15:26:15	2026-12-21 17:43:45
3	email	registration_success_group	3	Registration	Artist group registration successful	Opportunity Hub | Artist group registration successful	<p>Dear [Recipient Name],</p><p>Your artist group has been registered on Opportunity Hub. Registration ID: [Registration ID].<br>\nKindly log in to review the group profile and complete the required details.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Group Leader	["Recipient Name", "Registration ID", "Login Link"]	Opportunity Hub | Artist group registration successful	<p>Dear [Recipient Name],</p><p>Your artist group has been registered on Opportunity Hub. Registration ID: [Registration ID].<br>\nKindly log in to review the group profile and complete the required details.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
72	sms	registration_success	2	Registration	Registration Successful (Artist / Group Leader / Organisation / Engagement Partner)	\N	Your registration on the Opportunity Hub digital platform is successful. Your Registration ID is [Registration ID]. Please log in to complete your profile and access the available services. Team OHP - Ministry of Culture	Artist / Group Leader / Organisation / Engagement Partner	["Registration ID", "Recipient Name"]	\N	Your registration on the Opportunity Hub digital platform is successful. Your Registration ID is [Registration ID]. Please log in to complete your profile and access the available services. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
76	sms	profile_submitted	6	Artist Profile	Profile Submitted	\N	Your profile [Registration ID] has been submitted to the [ZCC Name] for verification on Opportunity Hub. Team OHP - Ministry of Culture	Artist	["Registration ID", "ZCC Name"]	\N	Your profile [Registration ID] has been submitted to the [ZCC Name] for verification on Opportunity Hub. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
78	sms	profile_returned	8	Artist Verification	Profile Returned	\N	Your profile [Registration ID] has been returned to you for modification. Log in to review. Team OHP - Ministry of Culture	Artist	["Registration ID", "Recipient Name"]	\N	Your profile [Registration ID] has been returned to you for modification. Log in to review. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
79	sms	profile_locked	9	Profile Management	Profile Locked	\N	Sorry, you have not passed the performance test. Please try again after 6 months. Team OHP - Ministry of Culture	Artist	[]	\N	Sorry, you have not passed the performance test. Please try again after 6 months. Team OHP - Ministry of Culture	\N	t	f	t	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
80	sms	profile_lock_ended	10	Profile Management	Profile Locking Period Completed	\N	Your profile is active for resubmission / updates. Please log in to resubmit. Team OHP - Ministry of Culture	Artist	[]	\N	Your profile is active for resubmission / updates. Please log in to resubmit. Team OHP - Ministry of Culture	\N	t	f	t	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
81	sms	assessment_invitation	11	Performance Assessment	Call for Performance Assessment	\N	You are invited for a performance assessment by your ZCC on [Date], [Time] at [Venue]. Log in to Opportunity Hub for details. Team OHP - Ministry of Culture	Artist	["Date", "Time", "Venue"]	\N	You are invited for a performance assessment by your ZCC on [Date], [Time] at [Venue]. Log in to Opportunity Hub for details. Team OHP - Ministry of Culture	\N	t	f	t	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
82	sms	assessment_rescheduled	12	Performance Assessment	Assessment Rescheduled	\N	Your performance assessment has been rescheduled to [Date]. Log in to Opportunity Hub for details. Team OHP - Ministry of Culture	Artist (sent when the ZCC reschedules)	["Date"]	\N	Your performance assessment has been rescheduled to [Date]. Log in to Opportunity Hub for details. Team OHP - Ministry of Culture	\N	t	f	t	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
83	sms	event_contact_mobile_otp	13	Post an Opportunity	Event Contact Verification OTP	\N	Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP. Team OHP - Ministry of Culture	Engagement Partner	["OTP", "Validity"]	\N	Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP. Team OHP - Ministry of Culture	\N	t	t	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
94	sms	opportunity_invitation	14	Engagement Requests	Engagement Request to an Artist	\N	[Organiser] has sent you an engagement request for "[Event Name]" on [Date]. Please accept or decline: [View Link] Team OHP - Ministry of Culture	Invited Artist	["Organiser", "Event Name", "Date", "View Link"]	\N	[Organiser] has sent you an engagement request for "[Event Name]" on [Date]. Please accept or decline: [View Link] Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 16:10:48	2026-12-21 16:13:57
84	sms	booking_interest_summary	15	Engagement Requests	Artists Interested (daily summary)	\N	A total of [Count] artist(s)/group(s) have shown interest in your event against your booking ID [Booking ID]. Please sign in to see details. Team OHP - Ministry of Culture	Engagement Partner (one message, 1 day before)	["Count", "Booking ID"]	\N	A total of [Count] artist(s)/group(s) have shown interest in your event against your booking ID [Booking ID]. Please sign in to see details. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
85	sms	booking_confirmed	16	Booking Management	Booking Confirmed	\N	Your booking for [Event Name] ([Event ID]) is confirmed for [Date]. Log in to Opportunity Hub for performance details. Team OHP - Ministry of Culture	Artist	["Event Name", "Event ID", "Date", "Recipient Name"]	\N	Your booking for [Event Name] ([Event ID]) is confirmed for [Date]. Log in to Opportunity Hub for performance details. Team OHP - Ministry of Culture	\N	t	f	f	\N	2026-12-21 15:26:15	2026-12-21 16:13:57
2	email	registration_success_individual	2	Registration	Individual artist registration successful	Opportunity Hub | Individual artist registration successful	<p>Dear [Recipient Name],</p><p>Thank you for registering on Opportunity Hub. Your Registration ID is [Registration ID].<br>\nPlease log in to complete or review your profile. Registration does not guarantee profile approval or performance opportunities.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	Individual Artist	["Recipient Name", "Registration ID", "Login Link"]	Opportunity Hub | Individual artist registration successful	<p>Dear [Recipient Name],</p><p>Thank you for registering on Opportunity Hub. Your Registration ID is [Registration ID].<br>\nPlease log in to complete or review your profile. Registration does not guarantee profile approval or performance opportunities.</p><p>Regards,<br>\nOpportunity Hub Team<br>\nMinistry of Culture, Government of India</p>	\N	t	f	f	1	2026-12-21 15:26:15	2026-12-21 16:13:57
\.


--
-- Data for Name: migrations; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.migrations (id, migration, batch) FROM stdin;
3	2026_10_16_000001_add_country_relationship_to_events_table	2
12	2026_10_09_000000_create_artist_registrations_table	3
13	2026_10_18_000000_extend_artist_registrations_for_types	4
14	2026_10_18_000001_add_supporting_documents_to_artist_institutions	5
15	2026_10_21_000000_extend_artist_registration_relations	6
16	2026_10_22_000000_adjust_artist_registration_schema	7
17	2026_11_04_152443_create_password_reset_tokens_table	8
18	2026_11_05_000000_create_email_otps_table	9
19	2026_11_12_000001_add_registration_fields_to_users_table	10
20	2026_11_12_000002_create_mobile_otps_table	11
21	2026_11_13_000001_add_website_content_pages	12
22	2026_11_13_000002_add_location_and_video_url_to_galleries	13
23	2026_11_14_000001_add_artist_profile_fields	14
24	2026_11_14_000002_add_suggested_artist_group_types	15
25	2026_11_14_000003_hide_countries_module	16
27	2026_11_20_000002_add_faq_content_page	17
28	2026_11_23_000001_create_artist_application_and_newsletter	18
29	2025_06_01_165835_create_schemes_table	19
30	2025_06_02_170111_create_forms_table	19
31	2025_06_04_170112_create_form_field_options_table	19
32	2026_11_24_000001_create_booking_system	20
33	2026_11_24_100000_engagement_partner_module	21
34	2026_11_25_000001_standardise_registration_numbers	22
35	2026_11_28_000001_create_zonal_cultural_centres	23
38	2026_11_28_000002_zcc_registration_numbers	24
39	2026_11_28_000003_add_footer_order_to_menu_items	25
40	2026_11_28_000004_festival_of_india_art_forms	26
41	2026_11_29_000001_merge_partner_profile_into_update_profile	27
42	2026_11_29_000002_add_social_links_to_engagement_partner_profiles	28
43	2026_11_29_000003_requirement_artist_slots_and_venue_map	29
44	2026_11_29_000004_merge_search_artists_into_my_opportunities	30
45	2026_11_29_000005_merge_partner_reports_into_dashboard	31
46	2026_11_29_000006_add_sub_art_form_ids_to_requirement_slots	32
47	2026_11_30_000001_create_artist_social_links_table	33
48	2026_11_30_000002_create_artist_performance_calls_table	34
49	2026_11_30_000003_rename_artist_registration_module	35
50	2026_12_01_000001_create_artist_availability	36
51	2026_12_02_000001_engagement_partner_social_links_list	37
52	2026_12_02_000002_add_document_no_to_engagement_partner_profiles	38
53	2026_12_02_000003_profile_events_without_revision	39
54	2026_12_02_000004_add_platform_to_artist_social_links	40
55	2026_12_02_000005_add_contact_verified_to_booking_requirements	41
56	2026_12_03_000001_portal_review_changes	42
57	2026_12_04_000001_create_art_centres	43
58	2026_12_04_000002_zcc_workshops_and_preferred_zcc	44
59	2026_12_07_000001_create_site_visits_table	45
61	2026_12_07_000002_add_two_factor_login_to_roles	46
62	2026_12_08_000001_create_zcc_transfers	47
63	2026_12_10_000001_rename_art_centres_module	48
64	2026_12_10_000002_move_art_centres_under_data_management	49
65	2026_12_10_000003_add_art_centre_to_artist_performance_calls	50
66	2026_12_10_000004_add_spoken_languages_to_artist_registrations	51
67	2026_12_10_000005_add_gharana_to_artist_registrations	52
68	2026_12_10_000006_import_art_forms_list	53
69	2026_12_10_000007_add_selected_artists_to_booking_requirements	54
70	2026_12_10_000008_add_performance_feedback_to_booking_matches	55
71	2026_12_10_000009_rename_artist_performance_centres_module	56
72	2026_12_11_000001_add_description_and_icon_to_menu_items	57
73	2026_12_11_000002_add_mega_menu_intro_to_parent_menus	58
74	2026_12_14_000001_add_owner_user_id_and_my_groups_module	59
75	2026_12_14_000002_add_reviewing_institutions	60
76	2026_12_16_000001_restore_search_artists_module	61
77	2026_12_16_000002_approved_to_verified_in_faq	62
79	2026_12_16_000003_add_category_to_art_award_masters	63
80	2026_12_16_000004_rename_zcc_transfers_module	64
81	2026_12_18_000001_dpdp_consents_requests_and_privacy_module	65
82	2026_12_18_000002_add_data_requests_module	66
83	2026_12_18_000003_dpdp_encrypt_personal_data_columns	67
84	2026_12_18_000004_create_activity_logs	68
85	2026_12_18_000005_add_account_suspension_and_revocation	69
86	2026_12_18_000006_rename_duplicate_module_names	70
87	2026_12_18_000007_create_cultural_centre_role	71
88	2026_12_21_000001_create_message_templates_table	72
89	2026_12_21_000002_email_templates_to_html	73
90	2026_12_21_000003_sync_message_templates	74
91	2026_12_21_000004_renumber_message_templates	75
92	2026_12_22_000001_bhashini_languages_only	76
93	2026_12_22_000002_art_languages_sort_order	77
94	2026_12_22_000003_art_languages_native_names	78
95	2026_12_23_000001_organisation_members	79
97	2026_12_23_000002_group_sidebar_menus	80
98	2026_12_23_000003_multiple_sub_art_forms	81
99	2026_12_24_000001_import_art_forms_from_pdf	82
100	2026_12_29_000001_centres_post_opportunities	83
\.


--
-- Data for Name: ministers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ministers (id, priority_ordering, assets_id, name, designation, active, created_by, created_at, updated_at) FROM stdin;
1	1	4	Dr Virendra Kumar	\N	1	1	2026-01-20 09:04:21	2026-08-04 09:52:10
2	2	5	Shri Ramdas Athawale	\N	1	1	2026-01-20 09:08:01	2026-02-02 11:49:34
\.


--
-- Data for Name: mobile_otps; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.mobile_otps (id, mobile, purpose, otp_hash, attempts, expires_at, last_sent_at, verified_at, created_at, updated_at) FROM stdin;
2	7835945604	registration	$2y$12$zdlKaNOpLQp2cUQ6mGxfJ.CHbbFAHz588cxzSZ84Y75YBlkVdW6Zq	0	2026-11-12 18:43:41	2026-11-12 18:33:41	2026-11-12 18:33:58	2026-11-12 18:33:41	2026-11-12 18:33:58
7	9943534535	registration	$2y$12$TyiMHeCs7ZXXoFdelFsnvexJxXIdzNGEKLYIRsjSNMUU4A4LXeNsK	0	2026-11-27 10:39:51	2026-11-27 10:29:51	\N	2026-11-27 10:29:51	2026-11-27 10:29:51
9	7835945655	registration	$2y$12$Kre1lEl6dFKX8QYqKQgCnesrReim228OCqDA93ypvFtGaPjqnI5e.	0	2026-11-28 11:18:46	2026-11-28 11:08:46	2026-11-28 11:08:58	2026-11-28 11:08:46	2026-11-28 11:08:58
10	7656546546	registration	$2y$12$V1JAyAopPEmwmmpI47Y3TOapHkC8htZZAmPd0wbtL85tbmOtocPvC	0	2026-11-28 19:53:04	2026-11-28 19:43:04	2026-11-28 19:43:14	2026-11-28 19:43:04	2026-11-28 19:43:14
11	8787756664	registration	$2y$12$L97uj5qkMVcEWhmN.UyEq.9u1mrvATl8mY3GtAqcAJ7g9YJK9vgY.	0	2026-11-28 20:57:32	2026-11-28 20:47:32	2026-11-28 20:47:39	2026-11-28 20:47:32	2026-11-28 20:47:39
20	7878979879	registration	$2y$12$4n.lZT9Cw2APdT08WC6O0.1G8i7K1u2T9OH6dmXUgWbSw.FVD/tq2	0	2026-12-02 15:09:39	2026-12-02 14:59:39	2026-12-02 14:59:55	2026-12-02 14:59:39	2026-12-02 14:59:55
31	7987972323	registration	$2y$12$QHFZeffxOh7XTqj19sOTvegKi74tdbQdBLJKBrMW9JfnM/JyYHznK	0	2026-12-21 16:58:42	2026-12-21 16:48:42	2026-12-21 16:48:48	2026-12-21 16:48:22	2026-12-21 16:48:48
32	6675675675	registration	$2y$12$nPJZLvhkvNr4viaY2dT6IO9SZTa/mZQjEszqW2M/2bOcqo5L1hOdm	0	2026-12-21 16:59:06	2026-12-21 16:49:06	2026-12-21 16:49:11	2026-12-21 16:49:06	2026-12-21 16:49:11
33	7835945603	account_deletion	$2y$12$CvCRjFSrSuPr9Po.BLPm/eHvmxhSmONCvAMS.j8k6iCOgwYxp0lBu	0	2026-12-22 17:35:44	2026-12-22 17:25:44	\N	2026-12-22 17:25:44	2026-12-22 17:25:44
\.


--
-- Data for Name: modules; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.modules (id, module_id, parent_id, module_name, page_url, "position", icon_name, active, created_by, created_at, updated_at) FROM stdin;
1	1	\N	Dashboard	/dashboard	1	bi bi-speedometer2	1	1	2021-05-23 12:24:58	2026-10-26 17:41:05
3	3	\N	Audit Trail & Logs	#	7	bi-bar-chart-line	0	1	2021-05-23 12:24:58	2026-10-08 22:14:30
7	4	2	Art Forms	/art-forms	1	bi bi-palette	1	1	2021-05-23 12:24:58	2026-11-01 03:15:46
10	7	20	Menus	/menus	1	bi-card-checklist	1	1	2021-05-23 12:24:58	2026-10-26 17:41:05
11	8	6	Banner	/banners	1	bi-images	1	1	2021-05-23 12:24:58	2026-10-26 17:41:05
12	9	6	Ministers	/ministers	7	bi-receipt-cutoff	0	1	2021-05-23 12:24:58	2026-10-08 22:15:25
13	10	6	Document	/documents	3	bi-file-earmark-text	1	1	2021-05-23 12:24:58	2026-10-26 17:41:05
48	11	20	Modules	/modules	2	bi-list-ul	1	1	2026-01-20 16:19:29	2026-10-26 17:41:05
49	12	5	Users	/users	1	bi-person-plus-fill	1	1	2026-01-20 17:53:20	2026-10-26 17:41:05
50	13	20	Role	/role	3	bi-person-gear	1	1	2026-01-20 17:53:20	2026-10-26 17:41:05
51	14	20	Role Permissions	/permissions	4	bi-shield-check	1	1	2026-01-20 17:53:20	2026-10-26 17:41:05
52	15	2	Artist Group	/artist-groups	3	bi bi-people-fill	1	1	2026-02-02 11:59:19	2026-11-01 03:32:13
53	16	3	Login History	/logs	1	bi-clock-history	0	1	2026-02-02 14:44:58	2026-10-08 22:14:23
54	17	2	Artist Institution	/artist-institution	4	bi bi-building	1	1	2026-02-02 18:00:16	2026-11-01 03:27:42
55	18	2	Artist Languages	/artist-languages	5	bi bi-translate	1	1	2026-02-02 18:01:57	2026-11-01 03:05:36
56	19	2	Regions	/regions	6	bi bi-geo-alt	1	1	2026-03-27 16:59:30	2026-10-26 17:41:05
58	21	\N	FAQs Management	#	6	bi bi-question-circle	0	1	2026-08-25 17:47:47	2026-10-10 17:11:27
59	22	6	Gallery	/gallery	5	bi bi-images	1	1	2026-08-28 17:07:19	2026-10-26 17:41:05
60	23	6	Video	/video	6	bi bi-camera-video	1	1	2026-08-28 17:07:52	2026-10-26 17:41:05
61	24	6	Content	/content	2	bi bi-file-earmark-text	1	1	2026-08-28 17:09:03	2026-10-26 17:41:05
62	25	6	Testimonial	/testimonial	4	bi bi-chat-quote	1	1	2026-08-28 17:10:55	2026-10-26 17:41:05
65	28	21	FAQs	/faqs	1	bi bi-question-circle	0	1	2026-08-28 17:28:39	2026-10-10 17:11:20
66	29	33	Pending Registrations	/artist/pending-registrations	2	bi bi-hourglass-split	0	1	2026-10-10 16:56:20	2026-10-27 11:06:41
67	30	33	Approved Artists	/artist/approved-artists	3	bi bi-patch-check	0	1	2026-10-10 16:58:11	2026-10-27 11:06:37
68	31	33	Rejected Applications	/artist/rejected-applications	4	bi bi-x-circle	0	1	2026-10-10 16:59:49	2026-10-27 11:06:34
72	35	2	Artist Awards	/artist-awards	2	bi bi-award	1	1	2026-10-26 12:02:24	2026-10-26 17:41:05
71	34	2	Countries	/countries	7	bi bi-globe-americas	0	1	2026-10-23 23:14:32	2026-11-13 17:45:47
75	38	33	Update Requests	/profile-updates	5	bi bi-patch-check	1	1	2026-11-23 11:54:07	2026-11-23 11:54:07
76	39	6	Newsletter	/newsletter	8	bi bi-envelope-paper	1	1	2026-11-23 11:54:07	2026-11-23 11:54:07
86	49	\N	Notifications	/notifications	9	bi bi-bell	1	1	2026-11-24 19:35:39	2026-11-24 19:35:39
73	36	33	Registered Artist	/artist	1	bi-palette-fill	1	1	2026-10-26 17:38:34	2026-11-30 16:27:33
97	60	2	Zonal Cultural Centres	/zcc-master	8	bi bi-bank	1	1	2026-12-03 15:10:57	2026-12-03 15:10:57
102	65	33	Transfer of Profile	/zcc-transfers	6	bi bi-arrow-left-right	1	1	2026-12-08 11:48:26	2026-12-16 16:57:00
105	68	\N	Privacy & Data Settings	/privacy-settings	98	bi bi-shield-lock	1	1	2026-12-18 11:45:13	2026-12-18 11:45:13
106	69	33	Data Requests (DPDP)	/data-requests	7	bi bi-shield-exclamation	1	1	2026-12-18 12:26:42	2026-12-18 12:26:42
107	70	3	Activity Log	/activity-logs	2	bi bi-journal-text	1	1	2026-12-18 13:03:36	2026-12-18 13:03:36
74	37	72	My Application	/application	1	bi bi-journal-richtext	1	1	2026-11-23 11:54:07	2026-12-23 15:00:40
84	47	72	Registration Card	/registration-card	2	bi bi-person-vcard	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
85	48	72	Members	/group-members	3	bi bi-people	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
103	66	72	My Artist Groups	/my-groups	4	bi bi-people	1	1	2026-12-14 16:25:55	2026-12-23 15:00:40
101	64	\N	Upcoming Workshops	/upcoming-workshops	11	bi bi-easel	1	1	2026-12-04 16:01:48	2026-12-18 16:04:23
98	61	2	Manage Performance Centres	/art-centres	9	bi bi-building	1	1	2026-12-04 15:56:28	2026-12-18 16:04:23
99	62	\N	Browse Performance Centres	/performance-centres	10	bi bi-building	1	1	2026-12-04 15:56:28	2026-12-18 16:04:23
108	71	20	Email & SMS Templates	/message-templates	5	bi bi-envelope-paper	1	1	2026-12-21 15:26:15	2026-12-21 15:26:15
78	41	73	Find Opportunities	/opportunities	1	bi bi-search	1	1	2026-11-23 14:48:44	2026-12-23 15:00:40
82	45	73	Saved Opportunities	/saved-opportunities	2	bi bi-bookmark-heart	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
80	43	73	Booking Requests	/booking-requests	3	bi bi-envelope-open	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
95	58	74	My Calendar	/calendar	1	bi bi-calendar3	1	1	2026-12-01 18:00:50	2026-12-23 15:00:40
81	44	74	Confirmed Performances	/performances	2	bi bi-calendar2-check	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
83	46	74	Engagement History	/engagement-history	3	bi bi-clock-history	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
104	67	75	Search Artists	/find-artists	1	bi bi-search	1	1	2026-12-16 11:08:45	2026-12-23 15:00:40
89	52	75	Shortlisted Artists	/shortlist	2	bi bi-star	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
77	40	76	My Opportunities	/requirements	1	bi bi-megaphone	1	1	2026-11-23 14:48:44	2026-12-23 15:00:40
90	53	76	Engagement Requests	/engagements	2	bi bi-send-check	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
91	54	76	Bookings & History	/partner-bookings	3	bi bi-calendar2-check	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
79	42	77	Booking Management	/bookings	1	bi bi-calendar2-check	1	1	2026-11-23 14:48:44	2026-12-23 15:00:40
93	56	77	Engagement Partners	/engagement-partners	2	bi bi-buildings	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
64	27	26	Event	/event	1	bi bi-calendar-event	1	1	2026-08-28 17:24:50	2026-12-23 15:00:40
69	32	26	Test	/event	1	bi bi-calendar-event	0	1	2026-10-16 10:35:59	2026-12-23 15:00:40
100	63	26	Manage Workshops	/workshops	2	bi bi-easel	1	1	2026-12-04 16:01:48	2026-12-23 15:00:40
96	59	26	Announcements	/announcements	3	bi bi-megaphone	1	1	2026-12-03 15:10:57	2026-12-23 15:00:40
94	57	\N	Reports & MIS	/reports	5	bi bi-graph-up-arrow	1	1	2026-11-24 19:35:39	2026-12-23 15:00:40
115	72	\N	My Profile	#	2	bi bi-person-badge	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
116	73	\N	Opportunities	#	3	bi bi-briefcase	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
117	74	\N	My Performances	#	4	bi bi-calendar2-check	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
118	75	\N	Find Artists	#	2	bi bi-search	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
119	76	\N	Engagements	#	3	bi bi-send-check	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
120	77	\N	Bookings & Partners	#	3	bi bi-calendar2-check	1	1	2026-12-23 15:00:40	2026-12-23 15:00:40
70	33	\N	Artist Management	#	2	bi bi-palette	1	1	2026-10-23 20:54:47	2026-12-23 15:00:40
63	26	\N	Events & Workshops	#	4	bi bi-calendar2-week	1	1	2026-08-28 17:24:00	2026-12-23 15:00:40
2	2	\N	Data Management	#	6	bi bi-database-gear	1	1	2021-05-23 12:24:58	2026-12-23 15:00:40
9	6	\N	CMS Management	#	7	bi bi-gear-wide-connected	1	1	2021-05-23 12:24:58	2026-12-23 15:00:40
8	5	\N	User Management	#	8	bi bi-people	1	1	2021-05-23 12:24:58	2026-12-23 15:00:40
57	20	\N	Administration	#	9	bi bi-shield-lock	1	1	2026-08-06 15:28:38	2026-12-23 15:00:40
\.


--
-- Data for Name: newsletter_notifications; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.newsletter_notifications (id, category, reference_id, newsletter_subscriber_id, status, attempts, send_count, last_trigger, sent_at, last_attempt_at, last_error, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: newsletter_subscribers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.newsletter_subscribers (id, email, verification_token, verification_sent_at, is_verified, verified_at, status, notify_upcoming_events, subscribed_at, unsubscribed_at, ip_address, user_agent, updated_by, created_at, updated_at) FROM stdin;
3	singhom896@gmail.com	c5346a4f62202a5291d7e5a9031c9e99f01148af0da9ec23dd55a5b0905035d9	2026-11-28 20:22:52	f	\N	0	t	\N	\N	::1	node	\N	2026-11-26 14:27:00	2026-11-28 20:22:52
\.


--
-- Data for Name: partner_shortlists; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.partner_shortlists (id, partner_id, artist_id, note, created_at, updated_at) FROM stdin;
12	114	102	\N	2026-12-01 14:48:52	2026-12-01 14:48:52
15	114	142	\N	2026-12-01 14:49:07	2026-12-01 14:49:07
16	114	141	\N	2026-12-02 18:22:39	2026-12-02 18:22:39
17	114	103	\N	2026-12-02 18:22:44	2026-12-02 18:22:44
18	114	140	\N	2026-12-02 18:22:48	2026-12-02 18:22:48
19	114	115	\N	2026-12-02 18:22:52	2026-12-02 18:22:52
\.


--
-- Data for Name: password_reset_tokens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.password_reset_tokens (email, token, created_at) FROM stdin;
demo1@demo.com	$2y$12$NJt6Zwkno1hCk3y3blBpeOZHIW8Tn06Ag1WVT7GlfpGlaQKJTaccm	2026-11-04 12:38:04
singhom896@gmail.com	$2y$12$S8FM8Mp4wHWCvXWna611JueHip5HPtWbLJ/4VYzMiB7yHUhTBkL5G	2026-11-20 18:52:40
\.


--
-- Data for Name: permissions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.permissions (id, role_id, module_id, can_view, can_create, can_edit, can_delete, can_view_column, created_at, updated_at) FROM stdin;
1	1	1	1	1	1	1	0	2026-01-28 08:55:32	2026-08-18 12:31:28
2	2	2	1	1	1	1	0	2026-01-28 08:55:29	2026-08-18 10:27:49
3	2	1	1	1	1	1	0	2026-01-28 08:55:21	2026-10-08 21:45:31
5	1	3	1	1	1	1	0	2026-01-28 08:55:18	2026-08-18 12:31:12
6	1	4	1	1	1	1	0	2026-01-28 08:55:14	2026-08-18 12:31:12
7	1	5	1	1	1	1	0	2026-01-28 08:55:11	2026-08-18 12:31:12
8	1	6	1	1	1	1	0	2026-01-28 08:55:07	2026-08-18 12:31:12
9	1	7	1	1	1	1	0	2026-01-28 08:55:04	2026-08-18 12:31:12
10	1	8	1	1	1	1	0	2026-01-28 08:55:00	2026-08-18 12:31:12
11	1	9	1	1	1	1	0	2026-01-28 08:54:56	2026-08-18 12:31:12
12	1	10	1	1	1	1	0	2026-01-28 08:54:51	2026-08-18 12:31:12
13	1	11	1	1	1	1	0	2026-01-28 08:54:49	2026-08-18 12:31:12
14	1	12	1	1	1	1	0	2026-01-28 08:54:45	2026-08-18 12:31:12
15	1	13	1	1	1	1	0	2026-01-28 08:54:41	2026-08-18 12:31:12
16	1	14	1	1	1	1	0	2026-01-28 08:54:35	2026-08-18 12:31:12
19	1	15	1	1	1	1	0	2026-02-02 06:31:01	2026-08-18 12:31:12
20	1	16	1	1	1	1	0	2026-02-02 09:18:51	2026-08-18 12:31:12
21	1	17	1	1	1	1	0	2026-02-02 12:30:35	2026-08-18 12:31:12
22	1	18	1	1	1	1	0	2026-02-02 12:32:07	2026-08-18 12:31:12
23	1	20	1	1	1	1	0	2026-08-06 11:57:22	2026-08-18 12:31:12
24	1	19	1	1	1	1	0	2026-08-06 12:10:01	2026-10-29 05:53:42
25	4	1	1	1	1	1	0	2026-08-18 08:39:21	2026-08-18 10:12:28
26	1	2	1	1	1	1	0	2026-08-18 08:40:49	2026-10-28 19:03:27
27	2	18	1	1	1	1	0	2026-08-18 09:04:28	2026-10-08 21:45:31
28	3	6	1	1	0	0	0	2026-08-18 10:12:36	2026-09-01 06:03:20
29	2	3	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
30	2	4	1	1	1	1	0	2026-08-18 10:18:57	2026-08-18 10:27:49
31	2	5	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
32	2	6	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
33	2	7	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
34	2	8	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
35	2	9	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
36	2	10	1	1	1	1	0	2026-08-18 10:18:57	2026-10-08 21:45:31
37	2	11	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
38	2	12	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
39	2	13	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
40	2	14	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
41	2	15	1	0	0	0	0	2026-08-18 10:18:58	2026-09-01 06:05:00
42	2	16	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
43	2	17	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
44	2	20	1	1	1	1	0	2026-08-18 10:18:58	2026-10-08 21:45:31
45	3	1	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
46	3	2	1	1	1	0	0	2026-08-18 11:44:06	2026-08-18 12:01:36
47	3	3	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
48	3	4	1	1	1	0	0	2026-08-18 11:44:06	2026-08-18 12:01:36
49	3	5	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
50	3	7	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
51	3	8	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
52	3	9	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
53	3	10	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
54	3	11	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
55	3	12	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
56	3	13	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
57	3	14	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
58	3	15	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
59	3	16	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
60	3	17	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
61	3	18	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
62	3	20	1	1	0	0	0	2026-08-18 11:44:06	2026-09-01 06:03:20
63	4	2	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
64	4	3	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
65	4	4	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
66	4	5	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
67	4	6	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
68	4	7	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
69	4	8	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
70	4	9	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
71	4	10	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
72	4	11	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
73	4	12	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
74	4	13	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
75	4	14	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
76	4	15	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
77	4	16	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
78	4	17	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
79	4	18	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
80	4	19	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
81	4	20	1	0	0	0	0	2026-08-25 05:55:31	2026-08-25 05:55:31
82	1	23	1	1	1	1	0	2026-08-28 11:41:16	2026-08-28 11:41:39
83	1	24	1	1	1	1	0	2026-08-28 11:41:16	2026-08-28 11:41:39
84	1	25	1	1	1	1	0	2026-08-28 11:41:16	2026-08-28 11:41:39
85	1	22	1	1	1	1	0	2026-08-28 11:42:14	2026-08-28 11:42:22
86	1	21	1	1	1	1	0	2026-08-28 11:59:17	2026-08-28 11:59:24
87	1	26	1	1	1	1	0	2026-08-28 11:59:17	2026-10-29 15:34:29
88	1	27	1	1	1	1	0	2026-08-28 11:59:17	2026-10-29 15:34:03
89	1	28	1	1	1	1	0	2026-08-28 11:59:17	2026-08-28 11:59:24
90	3	21	1	1	0	0	0	2026-09-01 05:25:31	2026-09-01 06:03:20
91	3	22	1	1	0	0	0	2026-09-01 05:25:31	2026-09-01 06:03:20
92	3	23	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
93	3	24	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
94	3	25	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
95	3	26	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
96	3	27	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
97	3	28	1	1	0	0	0	2026-09-01 05:25:32	2026-09-01 06:03:20
98	2	21	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
99	2	22	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
100	2	23	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
101	2	24	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
102	2	25	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
103	2	26	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
104	2	27	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
105	2	28	1	1	1	1	0	2026-09-01 06:04:30	2026-10-08 21:45:31
106	5	1	1	1	1	1	0	2026-10-10 11:25:03	2026-10-10 11:25:03
107	6	1	1	1	1	1	0	2026-10-10 11:25:11	2026-10-10 11:25:11
108	7	1	1	1	1	1	0	2026-10-10 11:25:18	2026-10-10 11:25:18
109	8	1	1	1	1	1	0	2026-10-10 11:25:25	2026-10-10 11:25:25
110	8	29	0	0	0	0	0	2026-10-10 11:27:03	2026-10-27 05:36:24
111	8	30	0	0	0	0	0	2026-10-10 11:30:08	2026-10-27 05:36:30
112	8	31	0	0	0	0	0	2026-10-10 11:30:11	2026-10-27 05:36:16
113	8	27	1	1	1	1	0	2026-10-22 05:08:35	2026-10-23 17:12:14
114	1	29	1	1	1	1	0	2026-10-23 15:22:43	2026-10-23 15:22:55
115	1	30	1	1	1	1	0	2026-10-23 15:22:43	2026-10-23 15:22:55
116	1	31	1	1	1	1	0	2026-10-23 15:22:43	2026-10-23 15:22:55
117	1	33	1	1	1	1	0	2026-10-23 15:26:16	2026-10-31 21:58:59
118	8	33	1	1	1	1	0	2026-10-23 17:16:01	2026-10-23 17:16:01
119	8	26	1	1	1	1	0	2026-10-23 17:16:31	2026-10-23 17:16:31
120	1	34	1	1	1	1	0	2026-10-23 17:47:15	2026-10-23 17:47:15
121	8	2	1	1	1	1	0	2026-10-23 17:49:59	2026-10-23 17:49:59
123	8	34	0	0	0	0	0	2026-10-23 17:51:50	2026-10-29 06:08:01
124	8	4	1	1	1	1	0	2026-10-23 17:51:56	2026-10-23 17:51:56
125	8	15	1	1	1	1	0	2026-10-23 17:52:03	2026-10-23 17:52:03
126	8	17	1	1	1	1	0	2026-10-23 17:52:06	2026-10-23 17:52:06
128	8	35	1	1	1	1	0	2026-10-26 06:32:38	2026-10-26 06:32:38
129	8	36	1	1	1	1	0	2026-10-26 12:09:05	2026-10-26 12:09:05
130	1	35	1	1	1	1	0	2026-10-31 21:58:34	2026-10-31 21:58:34
131	1	36	1	1	1	1	0	2026-10-31 21:58:45	2026-10-31 21:58:45
132	5	37	1	0	0	0	0	2026-11-23 11:54:07	2026-11-23 11:54:07
133	6	37	1	0	0	0	0	2026-11-23 11:54:07	2026-11-23 11:54:07
134	7	37	1	0	0	0	0	2026-11-23 11:54:07	2026-11-23 11:54:07
135	1	38	1	1	1	1	0	2026-11-23 11:54:07	2026-11-23 11:54:07
136	2	38	1	1	1	1	0	2026-11-23 11:54:07	2026-11-23 11:54:07
137	8	38	1	0	1	0	0	2026-11-23 11:54:07	2026-11-23 11:54:07
138	1	39	1	1	1	1	0	2026-11-23 11:54:07	2026-11-23 11:54:07
139	2	39	1	1	1	1	0	2026-11-23 11:54:07	2026-11-23 11:54:07
141	5	41	1	0	1	0	0	2026-11-23 14:48:44	2026-11-23 14:48:44
142	6	41	1	0	1	0	0	2026-11-23 14:48:44	2026-11-23 14:48:44
143	1	42	1	1	1	1	0	2026-11-23 14:48:44	2026-11-23 14:48:44
144	2	42	1	1	1	1	0	2026-11-23 14:48:44	2026-11-23 14:48:44
145	8	42	1	0	0	0	0	2026-11-23 14:48:44	2026-11-23 14:48:44
146	11	40	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
147	7	41	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
148	11	1	1	0	0	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
149	5	43	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
150	6	43	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
151	7	43	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
152	5	44	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
153	6	44	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
154	7	44	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
155	5	45	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
156	6	45	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
157	7	45	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
158	5	46	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
159	6	46	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
160	7	46	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
161	5	47	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
162	6	47	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
163	7	47	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
164	6	48	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
171	11	52	1	0	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
172	11	53	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
173	11	54	1	0	1	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
175	1	56	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
176	2	56	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
177	8	56	1	0	0	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
178	1	57	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
179	2	57	1	1	1	1	0	2026-11-24 19:35:39	2026-11-24 19:35:39
180	8	57	1	0	0	0	0	2026-11-24 19:35:39	2026-11-24 19:35:39
181	5	58	1	0	1	0	0	2026-12-01 18:00:50	2026-12-01 18:00:50
182	6	58	1	0	1	0	0	2026-12-01 18:00:50	2026-12-01 18:00:50
183	7	58	1	0	1	0	0	2026-12-01 18:00:50	2026-12-01 18:00:50
184	1	59	1	1	1	1	0	2026-12-03 15:10:57	2026-12-03 15:10:57
185	2	59	1	1	1	1	0	2026-12-03 15:10:57	2026-12-03 15:10:57
186	3	59	1	1	1	1	0	2026-12-03 15:10:57	2026-12-03 15:10:57
187	4	59	1	1	1	1	0	2026-12-03 15:10:57	2026-12-03 15:10:57
188	8	59	1	1	1	1	0	2026-12-03 15:10:57	2026-12-03 15:10:57
189	1	60	1	0	1	0	0	2026-12-03 15:10:57	2026-12-03 15:10:57
190	2	60	1	0	1	0	0	2026-12-03 15:10:57	2026-12-03 15:10:57
191	1	61	1	1	1	1	0	2026-12-04 15:56:28	2026-12-04 15:56:28
192	2	61	1	1	1	1	0	2026-12-04 15:56:28	2026-12-04 15:56:28
193	3	61	1	1	1	1	0	2026-12-04 15:56:28	2026-12-04 15:56:28
194	4	61	1	1	1	1	0	2026-12-04 15:56:28	2026-12-04 15:56:28
195	8	61	1	1	1	1	0	2026-12-04 15:56:28	2026-12-04 15:56:28
199	1	63	1	1	1	1	0	2026-12-04 16:01:48	2026-12-04 16:01:48
200	2	63	1	1	1	1	0	2026-12-04 16:01:48	2026-12-04 16:01:48
201	3	63	1	1	1	1	0	2026-12-04 16:01:48	2026-12-04 16:01:48
202	4	63	1	1	1	1	0	2026-12-04 16:01:48	2026-12-04 16:01:48
203	8	63	1	1	1	1	0	2026-12-04 16:01:48	2026-12-04 16:01:48
207	1	65	1	0	0	0	0	2026-12-08 11:48:26	2026-12-08 11:48:26
208	2	65	1	0	0	0	0	2026-12-08 11:48:26	2026-12-08 11:48:26
209	8	65	1	1	1	0	0	2026-12-08 11:48:26	2026-12-08 11:48:26
122	8	19	0	0	0	0	0	2026-10-23 17:51:38	2026-12-10 15:48:21
127	8	18	0	0	0	0	0	2026-10-23 17:52:10	2026-12-10 15:48:36
210	8	60	0	0	0	0	0	2026-12-10 15:49:08	2026-12-10 15:49:24
211	5	66	1	1	0	0	0	2026-12-14 16:25:55	2026-12-14 16:25:55
212	11	67	1	0	1	0	0	2026-12-16 11:08:45	2026-12-16 11:08:45
213	1	68	1	1	1	0	0	2026-12-18 11:45:13	2026-12-18 11:45:13
214	2	68	1	1	1	0	0	2026-12-18 11:45:13	2026-12-18 11:45:13
215	3	68	1	1	1	0	0	2026-12-18 11:45:13	2026-12-18 11:45:13
221	1	69	1	0	1	0	0	2026-12-18 12:26:42	2026-12-18 12:26:42
222	2	69	1	0	1	0	0	2026-12-18 12:26:42	2026-12-18 12:26:42
223	8	69	1	0	1	0	0	2026-12-18 12:26:42	2026-12-18 12:26:42
224	1	70	1	0	0	0	0	2026-12-18 13:03:36	2026-12-18 13:03:36
225	2	70	1	0	0	0	0	2026-12-18 13:03:36	2026-12-18 13:03:36
234	12	2	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
167	7	49	1	0	1	0	0	2026-11-24 19:35:39	2026-12-23 15:10:05
206	7	64	0	0	0	0	0	2026-12-04 16:01:48	2026-12-18 14:25:58
198	7	62	0	0	0	0	0	2026-12-04 15:56:28	2026-12-18 14:26:27
219	8	68	0	0	0	0	0	2026-12-18 11:45:13	2026-12-23 15:11:08
166	6	49	1	0	1	0	0	2026-11-24 19:35:39	2026-12-23 15:09:28
220	11	68	0	1	1	0	0	2026-12-18 11:45:13	2026-12-24 16:12:26
217	6	68	0	1	1	0	0	2026-12-18 11:45:13	2026-12-24 16:11:44
196	5	62	0	0	0	0	0	2026-12-04 15:56:28	2026-12-18 14:33:33
197	6	62	0	0	0	0	0	2026-12-04 15:56:28	2026-12-18 14:33:33
204	5	64	0	0	0	0	0	2026-12-04 16:01:48	2026-12-18 14:33:33
205	6	64	0	0	0	0	0	2026-12-04 16:01:48	2026-12-18 14:33:33
218	7	68	0	1	1	0	0	2026-12-18 11:45:13	2026-12-24 16:11:56
165	5	49	1	0	1	0	0	2026-11-24 19:35:39	2026-12-23 15:00:52
168	11	49	1	0	1	0	0	2026-11-24 19:35:39	2026-12-23 15:12:17
226	5	63	0	0	0	0	0	2026-12-18 14:35:45	2026-12-18 14:36:05
227	12	1	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
228	12	29	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
229	12	30	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
230	12	31	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
231	12	27	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
232	12	33	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
233	12	26	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
235	12	34	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
236	12	4	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
237	12	15	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
238	12	17	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
239	12	35	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
240	12	36	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
241	12	38	1	0	1	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
242	12	42	1	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
243	12	56	1	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
244	12	57	1	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
245	12	59	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
246	12	61	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
247	12	63	1	1	1	1	0	2026-12-18 16:45:34	2026-12-18 16:45:34
248	12	65	1	1	1	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
249	12	19	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
250	12	18	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
251	12	60	0	0	0	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
253	12	69	1	0	1	0	0	2026-12-18 16:45:34	2026-12-18 16:45:34
254	1	71	1	0	1	0	0	2026-12-21 15:26:15	2026-12-21 15:26:15
255	7	48	1	1	1	1	0	2026-12-23 12:25:39	2026-12-23 12:25:39
271	5	72	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
272	6	72	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
273	7	72	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
274	5	73	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
275	6	73	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
276	7	73	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
277	5	74	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
278	6	74	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
279	7	74	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
280	11	75	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
281	11	76	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
282	1	77	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
283	2	77	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
284	8	77	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
285	12	77	1	0	0	0	0	2026-12-23 15:00:40	2026-12-23 15:00:40
286	8	49	1	0	1	0	0	2026-12-23 15:11:18	2026-12-23 15:11:51
252	12	68	0	0	0	0	0	2026-12-18 16:45:34	2026-12-23 15:12:36
287	12	49	1	0	1	0	0	2026-12-23 15:12:52	2026-12-23 15:12:55
216	5	68	0	1	1	0	0	2026-12-18 11:45:13	2026-12-24 16:11:30
288	8	40	1	1	1	1	0	2026-12-29 17:29:06	2026-12-29 17:29:06
289	8	76	1	0	0	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
290	12	40	1	1	1	1	0	2026-12-29 17:29:06	2026-12-29 17:29:06
291	12	76	1	0	0	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
292	8	67	1	0	1	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
293	8	75	1	0	0	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
294	12	67	1	0	1	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
295	12	75	1	0	0	0	0	2026-12-29 17:29:06	2026-12-29 17:29:06
\.


--
-- Data for Name: registration_number_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.registration_number_history (id, user_id, old_regno, new_regno, changed_at) FROM stdin;
1	17	IND-G-00001	OH-AG-00001	2026-11-25 11:31:21
2	18	IND-A-00002	OH-AI-00002	2026-11-25 11:31:21
3	19	IND-A-00003	OH-AI-00003	2026-11-25 11:31:21
4	20	IND-G-00004	OH-AG-00004	2026-11-25 11:31:21
5	21	IND-I-00005	OH-AO-00005	2026-11-25 11:31:21
6	22	IND-I-00006	OH-AO-00006	2026-11-25 11:31:21
7	23	IND-A-00007	OH-AI-00007	2026-11-25 11:31:21
8	24	IND-A-00008	OH-AI-00008	2026-11-25 11:31:21
9	25	IND-A-00009	OH-AI-00009	2026-11-25 11:31:21
10	26	IND-A-00010	OH-AI-00010	2026-11-25 11:31:21
11	27	IND-A-00011	OH-AI-00011	2026-11-25 11:31:21
12	30	IND-A-00012	OH-AI-00012	2026-11-25 11:31:21
13	31	IND-A-00013	OH-AI-00013	2026-11-25 11:31:21
14	32	IND-G-00014	OH-AG-00014	2026-11-25 11:31:21
15	33	IND-I-00015	OH-AO-00015	2026-11-25 11:31:21
16	34	IND-I-00016	OH-AO-00016	2026-11-25 11:31:21
17	35	IND-A-00017	OH-AI-00017	2026-11-25 11:31:21
18	36	IND-A-00018	OH-AI-00018	2026-11-25 11:31:21
19	57	IND-A-00019	OH-AI-00019	2026-11-25 11:31:21
20	58	IND-A-00020	OH-AI-00020	2026-11-25 11:31:21
21	61	IND-A-00021	OH-AI-00021	2026-11-25 11:31:21
22	62	IND-A-00022	OH-AI-00022	2026-11-25 11:31:21
23	63	IND-A-00023	OH-AI-00023	2026-11-25 11:31:21
24	64	IND-A-00024	OH-AI-00024	2026-11-25 11:31:21
25	65	IND-A-00025	OH-AI-00025	2026-11-25 11:31:21
26	66	IND-A-00026	OH-AI-00026	2026-11-25 11:31:21
27	67	IND-A-00027	OH-AI-00027	2026-11-25 11:31:21
28	68	IND-A-00028	OH-AI-00028	2026-11-25 11:31:21
29	69	IND-A-00029	OH-AI-00029	2026-11-25 11:31:21
30	70	IND-A-00030	OH-AI-00030	2026-11-25 11:31:21
31	71	IND-A-00031	OH-AI-00031	2026-11-25 11:31:21
32	72	IND-A-00032	OH-AI-00032	2026-11-25 11:31:21
33	73	IND-A-00033	OH-AI-00033	2026-11-25 11:31:21
34	74	IND-A-00034	OH-AI-00034	2026-11-25 11:31:21
35	75	IND-A-00035	OH-AI-00035	2026-11-25 11:31:21
36	76	IND-A-00036	OH-AI-00036	2026-11-25 11:31:21
37	77	IND-A-00037	OH-AI-00037	2026-11-25 11:31:21
38	78	IND-A-00038	OH-AI-00038	2026-11-25 11:31:21
39	79	IND-A-00039	OH-AI-00039	2026-11-25 11:31:21
40	80	IND-A-00040	OH-AI-00040	2026-11-25 11:31:21
41	81	IND-A-00041	OH-AI-00041	2026-11-25 11:31:21
42	82	IND-A-00042	OH-AI-00042	2026-11-25 11:31:21
43	83	IND-A-00043	OH-AI-00043	2026-11-25 11:31:21
44	84	IND-A-00044	OH-AI-00044	2026-11-25 11:31:21
45	85	IND-A-00045	OH-AI-00045	2026-11-25 11:31:21
46	86	IND-A-00046	OH-AI-00046	2026-11-25 11:31:21
47	87	IND-A-00047	OH-AI-00047	2026-11-25 11:31:21
48	88	IND-A-00048	OH-AI-00048	2026-11-25 11:31:21
49	89	IND-A-00049	OH-AI-00049	2026-11-25 11:31:21
50	90	IND-A-00050	OH-AI-00050	2026-11-25 11:31:21
51	91	IND-A-00051	OH-AI-00051	2026-11-25 11:31:21
52	92	IND-A-00052	OH-AI-00052	2026-11-25 11:31:21
53	93	IND-A-00053	OH-AI-00053	2026-11-25 11:31:21
54	94	IND-A-00054	OH-AI-00054	2026-11-25 11:31:21
55	95	IND-A-00055	OH-AI-00055	2026-11-25 11:31:21
56	102	REG1794306342-000102	OH-AI-00056	2026-11-25 11:31:21
57	103	REG1795425552-000103	OH-AO-00057	2026-11-25 11:31:21
58	114	REG1795583016-000114	OH-EP-00058	2026-11-25 11:31:21
59	115	REG1795583850-000115	OH-AI-00059	2026-11-25 11:31:21
77	123	REG1795833445-000123	OH-ZCC-00123	2026-11-28 10:42:02
78	124	REG1795833445-000124	OH-ZCC-00124	2026-11-28 10:42:02
79	125	REG1795833445-000125	OH-ZCC-00125	2026-11-28 10:42:02
80	126	REG1795833446-000126	OH-ZCC-00126	2026-11-28 10:42:02
81	127	REG1795833446-000127	OH-ZCC-00127	2026-11-28 10:42:02
82	128	REG1795833446-000128	OH-ZCC-00128	2026-11-28 10:42:02
83	129	REG1795833447-000129	OH-ZCC-00129	2026-11-28 10:42:02
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.roles (id, role_id, name, active, created_at, updated_at, deleted_at, two_factor_login) FROM stdin;
4	4	Department	1	2026-08-17 08:58:12	2026-08-17 08:58:12	2026-10-20 11:24:12	t
5	5	Artist	1	2026-10-20 11:24:12	2026-10-20 11:24:12	\N	t
6	6	Artist Group	1	2026-10-20 11:24:12	2026-10-20 11:24:12	\N	t
9	9	PMU	0	2026-10-20 11:24:12	2026-10-20 11:24:12	2026-10-20 11:24:12	t
10	10	NIC	0	2026-10-20 11:24:12	2026-10-20 11:24:12	2026-10-20 11:24:12	t
11	11	Engagement Partner	1	2026-11-24 19:35:39	2026-11-24 19:35:39	\N	t
1	1	Super Admin	1	2025-12-22 06:30:13	2026-12-07 17:12:32	\N	f
2	2	Admin	1	2025-12-30 05:53:06	2026-12-07 17:13:18	\N	f
3	3	Ministry	1	2026-01-22 09:15:14	2026-12-07 17:13:25	\N	f
8	8	Zonal Cultural Center	1	2026-10-20 11:24:12	2026-12-16 10:50:35	\N	f
12	12	Cultural Centre	1	2026-12-18 16:45:34	2026-12-18 16:45:34	\N	f
7	7	Artist Organisation	1	2026-10-20 11:24:12	2026-10-20 11:24:12	\N	t
\.


--
-- Data for Name: schemes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.schemes (id, scheme_id, name, active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: site_visits; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.site_visits (id, visited_on, hits, created_at, updated_at) FROM stdin;
1	2026-12-07	7	2026-12-07 11:58:18	2026-12-07 18:19:27
8	2026-12-08	6	2026-12-08 10:10:46	2026-12-08 14:10:04
14	2026-12-09	6	2026-12-09 10:08:20	2026-12-09 18:13:44
20	2026-12-10	11	2026-12-10 10:18:49	2026-12-10 18:11:32
31	2026-12-11	4	2026-12-11 10:23:11	2026-12-11 11:57:34
35	2026-12-12	5	2026-12-12 01:06:32	2026-12-12 14:02:44
40	2026-12-13	2	2026-12-13 17:22:55	2026-12-13 19:54:08
42	2026-12-14	4	2026-12-14 15:52:54	2026-12-14 18:28:56
46	2026-12-15	1	2026-12-15 16:59:26	2026-12-15 16:59:26
47	2026-12-16	20	2026-12-16 10:29:54	2026-12-16 16:01:29
67	2026-12-17	13	2026-12-17 10:28:32	2026-12-17 17:03:22
80	2026-12-18	6	2026-12-18 10:51:53	2026-12-18 14:13:37
86	2026-12-21	5	2026-12-21 10:22:26	2026-12-21 12:17:17
91	2026-12-22	4	2026-12-22 10:35:59	2026-12-22 11:17:17
95	2026-12-23	4	2026-12-23 10:24:58	2026-12-23 12:33:50
99	2026-12-24	3	2026-12-24 10:22:09	2026-12-24 10:23:31
102	2026-12-28	4	2026-12-28 10:19:58	2026-12-28 12:15:33
106	2026-12-29	4	2026-12-29 17:15:43	2026-12-29 17:21:49
\.


--
-- Data for Name: states; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.states (id, "StateCode", "MapCode", "StateName", "ShortName", "CreatedBy", "CreatedOn") FROM stdin;
1	1	IN-JK	Jammu And Kashmir	JK	Administrator	2020-09-16 07:18:49
2	2	IN-HP	Himachal Pradesh	HP	Administrator	2020-09-16 07:18:49
3	3	IN-PB	Punjab	PB	Administrator	2020-09-16 07:18:49
4	4	IN-CT	Chandigarh	CH	Administrator	2020-09-16 07:18:49
5	5	IN-UT	Uttarakhand	UT	Administrator	2020-09-16 07:18:49
6	6	IN-HR	Haryana	HR	Administrator	2020-09-16 07:18:49
7	7	IN-DL	Delhi	DL	Administrator	2020-09-16 07:18:49
8	8	IN-RJ	Rajasthan	RJ	Administrator	2020-09-16 07:18:49
9	9	IN-UP	Uttar Pradesh	UP	Administrator	2020-09-16 07:18:49
10	10	IN-BR	Bihar	BR	Administrator	2020-09-16 07:18:49
11	11	IN-SK	Sikkim	SK	Administrator	2020-09-16 07:18:49
12	12	IN-AR	Arunachal Pradesh	AR	Administrator	2024-01-17 05:00:09
13	37	IN-LK	Ladakh	LK	Administrator	2024-01-17 05:03:06
14	14	IN-MN	Manipur	MN	Administrator	2020-09-16 07:18:49
15	31	IN-LD	Lakshadweep	LD	Administrator	2024-01-17 05:03:50
16	16	IN-TR	Tripura	TR	Administrator	2020-09-16 07:18:49
18	18	IN-AS	Assam	AS	Administrator	2020-09-16 07:18:49
19	19	IN-WB	West Bengal	WB	Administrator	2020-09-16 07:18:49
20	20	IN-JH	Jharkhand	JH	Administrator	2020-09-16 07:18:49
21	21	IN-OR	Odisha	OD	Administrator	2020-09-16 07:18:49
22	22	IN-CT	Chhattisgarh	CG	Administrator	2020-09-16 07:18:49
23	23	IN-MP	Madhya Pradesh	MP	Administrator	2020-09-16 07:18:49
24	24	IN-GJ	Gujarat	GJ	Administrator	2020-09-16 07:18:49
25	27	IN-MH	Maharashtra	MH	Administrator	2020-09-16 07:18:49
26	28	IN-AP	Andhra Pradesh	AP	Administrator	2020-09-16 07:18:49
27	29	IN-KA	Karnataka	KR	Administrator	2020-09-16 07:18:49
28	30	IN-GA	Goa	GA	Administrator	2020-09-16 07:18:49
29	38	IN-DN	The Dadra And Nagar Haveli And Daman And Diu	DN	Administrator	2024-01-17 05:06:01
30	32	IN-KL	Kerala	KL	Administrator	2020-09-16 07:18:49
31	33	IN-TN	Tamil Nadu	TN	Administrator	2020-09-16 07:18:49
32	34	IN-PY	Puducherry	PD	Administrator	2020-09-16 07:18:49
34	36	IN-TG	Telangana	TL	Administrator	2020-09-16 07:18:49
35	35	IN-AN	Andaman And Nicobar Islands	AN	Administrator	2024-01-17 04:59:15
37	13	IN-NL	Nagaland	NL	Administrator	2022-12-23 02:47:19
38	17	IN-ML	Meghalaya	ML	Administrator	2023-09-21 17:00:57
39	15	IN-MZ	Mizoram	MZ	Administrator	2023-09-21 17:03:04
\.


--
-- Data for Name: testimonials; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.testimonials (id, assets_id, name, age, address, testimonial, sortorder, active, created_by, updated_by, created_at, updated_at) FROM stdin;
1	20	Test	25	Address Address Address	PM-AJAY is a flagship scheme of the Ministry of Social Justice & Empowerment dedicated to the socio-economic empowerment of Scheduled Castes. The scheme promotes livelihood opportunities, strengthens village infrastructure, and enhances access to education and residential facilities for sustainable and inclusive development.	1	0	1	1	2026-09-30 09:36:43	2026-11-13 17:22:25
\.


--
-- Data for Name: universities; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.universities (id, rank, institute_name, country_code, country_name, year, score, active) FROM stdin;
1	1	Massachusetts Institute of Technology (MIT) 	US	United States	2024	100.00	1
2	2	University of Cambridge	UK	United Kingdom	2024	99.20	1
3	3	University of Oxford	UK	United Kingdom	2024	98.90	1
4	4	Harvard University	US	United States	2024	98.30	1
5	5	Stanford University	US	United States	2024	98.10	1
6	6	Imperial College London	UK	United Kingdom	2024	97.80	1
7	7	ETH Zurich - Swiss Federal Institute of Technology	CH	Switzerland	2024	93.30	1
8	8	National University of Singapore (NUS)	SG	Singapore	2024	92.70	1
9	9	UCL	UK	United Kingdom	2024	92.40	1
10	10	University of California, Berkeley (UCB)	US	United States	2024	90.40	1
11	11	University of Chicago	US	United States	2024	90.30	1
12	12	University of Pennsylvania	US	United States	2024	89.40	1
13	13	Cornell University	US	United States	2024	89.30	1
14	14	The University of Melbourne	AU	Australia	2024	87.90	1
15	15	California Institute of Technology (Caltech)	US	United States	2024	87.80	1
16	16	Yale University	US	United States	2024	87.70	1
17	17	Peking University	CN	China (Mainland)	2024	87.00	1
18	17	Princeton University	US	United States	2024	87.00	1
19	19	The University of New South Wales (UNSW Sydney)	AU	Australia	2024	86.70	1
20	19	The University of Sydney	AU	Australia	2024	86.70	1
21	21	University of Toronto	CA	Canada	2024	86.30	1
22	22	The University of Edinburgh	UK	United Kingdom	2024	86.10	1
23	23	Columbia University	US	United States	2024	85.90	1
24	24	Universit? PSL	FR	France	2024	85.80	1
25	25	Tsinghua University	CN	China (Mainland)	2024	84.90	1
26	26	Nanyang Technological University, Singapore (NTU)	SG	Singapore	2024	84.50	1
27	26	The University of Hong Kong	HK	Hong Kong SAR	2024	84.50	1
28	28	Johns Hopkins University	US	United States	2024	84.50	1
29	28	The University of Tokyo	JP	Japan	2024	84.30	1
30	29	University of California, Los Angeles (UCLA)	US	United States	2024	83.80	1
31	30	McGill University	CA	Canada	2024	83.70	1
32	32	The University of Manchester	UK	United Kingdom	2024	82.20	1
33	33	University of Michigan-Ann Arbor	US	United States	2024	81.70	1
34	34	The Australian National University	AU	Australia	2024	81.50	1
35	34	University of British Columbia	CA	Canada	2024	81.50	1
36	36	EPFL	CH	Switzerland	2024	80.40	1
37	37	Technical University of Munich	DE	Germany	2024	80.00	1
38	38	Institut Polytechnique de Paris	FR	France	2024	79.50	1
39	38	New York University (NYU)	US	United States	2024	79.50	1
40	40	King's College London	UK	United Kingdom	2024	79.30	1
41	41	Seoul National University	KR	South Korea	2024	78.50	1
42	42	Monash University	AU	Australia	2024	78.20	1
43	43	The University of Queensland	AU	Australia	2024	78.10	1
44	44	Zhejiang University	CN	China (Mainland)	2024	77.80	1
45	45	The London School of Economics and Political Science (LSE)	UK	United Kingdom	2024	76.90	1
46	46	Kyoto University	JP	Japan	2024	76.30	1
47	47	Delft University of Technology	NL	Netherlands	2024	76.20	1
48	47	Northwestern University	US	United States	2024	76.20	1
49	47	The Chinese University of Hong Kong (CUHK)	HK	Hong Kong SAR	2024	76.20	1
50	50	Fudan University	CN	China (Mainland)	2024	74.40	1
51	51	Shanghai Jiao Tong University	CN	China (Mainland)	2024	74.30	1
52	52	Carnegie Mellon University	US	United States	2024	73.70	1
53	53	University of Amsterdam	NL	Netherlands	2024	73.40	1
54	54	Ludwig-Maximilians-Universit?t M?nchen	DE	Germany	2024	72.50	1
55	55	University of Bristol	UK	United Kingdom	2024	72.40	1
56	56	KAIST - Korea Advanced Institute of Science & Technology	KR	South Korea	2024	72.20	1
57	57	Duke University	US	United States	2024	72.00	1
58	58	University of Texas at Austin	US	United States	2024	71.80	1
59	59	Sorbonne University	FR	France	2024	71.70	1
60	60	The Hong Kong University of Science and Technology	HK	Hong Kong SAR	2024	71.10	1
61	61	KU Leuven	BE	Belgium	2024	70.10	1
62	62	University of California, San Diego (UCSD)	US	United States	2024	70.00	1
63	63	University of Washington	US	United States	2024	69.20	1
64	64	University of Illinois at Urbana-Champaign	US	United States	2024	69.10	1
65	65	The Hong Kong Polytechnic University	HK	Hong Kong SAR	2024	68.70	1
66	65	Universiti Malaya (UM)	MY	Malaysia	2024	68.70	1
67	67	The University of Warwick	UK	United Kingdom	2024	68.60	1
68	68	The University of Auckland	NZ	New Zealand	2024	68.00	1
69	69	National Taiwan University (NTU)	TW	Taiwan	2024	67.90	1
70	70	City University of Hong Kong	HK	Hong Kong SAR	2024	67.70	1
71	71	Universit? Paris-Saclay	FR	France	2024	67.60	1
72	72	The University of Western Australia	AU	Australia	2024	66.90	1
73	73	Brown University	US	United States	2024	66.40	1
74	73	KTH Royal Institute of Technology 	SE	Sweden	2024	66.40	1
75	75	University of Leeds	UK	United Kingdom	2024	65.50	1
76	76	University of Glasgow	UK	United Kingdom	2024	65.20	1
77	76	Yonsei University	KR	South Korea	2024	65.20	1
78	78	Durham University	UK	United Kingdom	2024	65.10	1
79	79	Korea University	KR	South Korea	2024	64.70	1
80	80	Osaka University	JP	Japan	2024	63.90	1
81	81	Trinity College Dublin, The University of Dublin	IE	Ireland	2024	63.50	1
82	81	University of Southampton	UK	United Kingdom	2024	63.50	1
83	83	Pennsylvania State University	US	United States	2024	63.10	1
84	84	University of Birmingham	UK	United Kingdom	2024	63.00	1
85	85	Lund University	SE	Sweden	2024	62.80	1
86	85	Universidade de S?o Paulo	BR	Brazil	2024	62.80	1
87	87	Lomonosov Moscow State University	RU	Russia	2024	62.20	1
88	87	Ruprecht-Karls-Universit?t Heidelberg	DE	Germany	2024	62.20	1
89	89	The University of Adelaide	AU	Australia	2024	62.00	1
90	90	University of Technology Sydney	AU	Australia	2024	61.80	1
91	91	Tokyo Institute of Technology (Tokyo Tech)	JP	Japan	2024	61.60	1
92	91	University of Zurich	CH	Switzerland	2024	61.60	1
93	93	Boston University	US	United States	2024	61.40	1
94	93	Universidad Nacional Aut?noma de M?xico (UNAM)	MX	Mexico	2024	61.40	1
95	95	Universidad de Buenos Aires (UBA)	AR	Argentina	2024	61.00	1
96	95	University of St Andrews	UK	United Kingdom	2024	61.00	1
97	97	Georgia Institute of Technology	US	United States	2024	60.90	1
98	98	Freie Universitaet Berlin	DE	Germany	2024	60.80	1
99	99	Purdue University	US	United States	2024	60.70	1
100	100	Pohang University of Science And Technology (POSTECH)	KR	South Korea	2024	60.40	1
101	100	University of Nottingham	UK	United Kingdom	2024	60.40	1
102	102	University of Wisconsin-Madison	US	United States	2024	60.00	1
103	103	Pontificia Universidad Cat?lica de Chile (UC)	CL	Chile	2024	59.90	1
104	104	The University of Sheffield	UK	United Kingdom	2024	59.70	1
105	105	Uppsala University	SE	Sweden	2024	59.40	1
106	106	RWTH Aachen University	DE	Germany	2024	59.30	1
107	107	University of Copenhagen	DK	Denmark	2024	58.80	1
108	107	Utrecht University	NL	Netherlands	2024	58.80	1
109	109	Aalto University	FI	Finland	2024	58.70	1
110	110	Newcastle University	UK	United Kingdom	2024	58.60	1
111	111	University of Alberta	CA	Canada	2024	58.30	1
112	112	University of Waterloo	CA	Canada	2024	58.10	1
113	113	Tohoku University	JP	Japan	2024	58.00	1
114	114	Western University	CA	Canada	2024	57.40	1
115	115	University of Helsinki	FI	Finland	2024	57.20	1
116	116	University of Southern California	US	United States	2024	57.10	1
117	117	University of Oslo	NO	Norway	2024	56.90	1
118	118	Stockholm University	SE	Sweden	2024	56.80	1
119	119	KIT, Karlsruhe Institute of Technology	DE	Germany	2024	56.40	1
120	120	Humboldt-Universit?t zu Berlin	DE	Germany	2024	56.30	1
121	121	Technical University of Denmark	DK	Denmark	2024	56.20	1
122	122	Lancaster University	UK	United Kingdom	2024	55.70	1
123	123	Politecnico di Milano	IT	Italy	2024	55.20	1
124	124	Eindhoven University of Technology	NL	Netherlands	2024	55.00	1
125	124	University of Basel	CH	Switzerland	2024	55.00	1
126	126	Leiden University	NL	Netherlands	2024	54.80	1
127	126	University of Bern	CH	Switzerland	2024	54.80	1
128	128	University of Geneva	CH	Switzerland	2024	54.20	1
129	129	Chalmers University of Technology	SE	Sweden	2024	54.00	1
130	130	Macquarie University	AU	Australia	2024	53.70	1
131	130	University of Vienna	AT	Austria	2024	53.70	1
132	118	University of California, Davis	US	United States	2024	56.70	1
133	132	University of North Carolina, Chapel Hill	US	United States	2024	53.20	1
134	134	Sapienza University of Rome	IT	Italy	2024	52.90	1
135	134	Texas A&M University	US	United States	2024	52.90	1
136	136	Michigan State University	US	United States	2024	52.70	1
137	137	Universiti Sains Malaysia (USM)	MY	Malaysia	2024	52.60	1
138	137	University of Science and Technology of China	CN	China (Mainland)	2024	52.60	1
139	139	University of Groningen	NL	Netherlands	2024	52.50	1
140	140	RMIT University	AU	Australia	2024	52.40	1
141	141	Nanjing University	CN	China (Mainland)	2024	52.10	1
142	141	Universit? de Montr?al 	CA	Canada	2024	52.10	1
143	143	Aarhus University	DK	Denmark	2024	52.00	1
144	143	King Abdulaziz University (KAU)	SA	Saudi Arabia	2024	52.00	1
145	145	Queen Mary University of London	UK	United Kingdom	2024	51.90	1
146	145	Rice University	US	United States	2024	51.90	1
147	145	Sungkyunkwan University(SKKU)	KR	South Korea	2024	51.90	1
148	148	University of Bath	UK	United Kingdom	2024	51.80	1
149	149	Indian Institute of Technology Bombay (IITB)	IN	India	2024	51.70	1
150	149	Universitat Aut?noma de Barcelona	ES	Spain	2024	51.70	1
151	151	The Ohio State University	US	United States	2024	51.30	1
152	151	Wageningen University & Research	NL	Netherlands	2024	51.30	1
153	153	The University of Exeter	UK	United Kingdom	2024	50.90	1
154	154	Alma Mater Studiorum - University of Bologna	IT	Italy	2024	50.50	1
155	154	Cardiff University	UK	United Kingdom	2024	50.50	1
156	154	Technische Universit?t Berlin (TU Berlin)	DE	Germany	2024	50.50	1
157	154	Washington University in St. Louis	US	United States	2024	50.50	1
158	158	Universiti Putra Malaysia (UPM)	MY	Malaysia	2024	50.40	1
159	159	Ghent University	BE	Belgium	2024	50.20	1
160	159	Universidad de Chile	CL	Chile	2024	50.20	1
161	159	Universiti Kebangsaan Malaysia (UKM)	MY	Malaysia	2024	50.20	1
162	162	University of Wollongong	AU	Australia	2024	50.10	1
163	163	University of California, Santa Barbara (UCSB)	US	United States	2024	50.00	1
164	164	Hanyang University	KR	South Korea	2024	49.70	1
165	164	Kyushu University	JP	Japan	2024	49.70	1
166	164	Universitat de Barcelona	ES	Spain	2024	49.70	1
167	167	University of York	UK	United Kingdom	2024	49.40	1
168	168	University of Florida	US	United States	2024	49.10	1
169	169	University of Maryland, College Park	US	United States	2024	48.90	1
170	169	University of Reading	UK	United Kingdom	2024	48.90	1
171	171	Complutense University of Madrid	ES	Spain	2024	48.80	1
172	171	University College Dublin	IE	Ireland	2024	48.80	1
173	173	Qatar University	QA	Qatar	2024	48.70	1
174	173	The University of Newcastle, Australia (UON)	AU	Australia	2024	48.70	1
175	173	University of Cape Town	ZA	South Africa	2024	48.70	1
176	176	Erasmus University Rotterdam 	NL	Netherlands	2024	48.50	1
177	176	Nagoya University	JP	Japan	2024	48.50	1
178	176	University of Liverpool	UK	United Kingdom	2024	48.50	1
179	179	Arizona State University	US	United States	2024	48.10	1
180	180	King Fahd University of Petroleum & Minerals	SA	Saudi Arabia	2024	48.00	1
181	180	Universit? catholique de Louvain (UCLouvain)	BE	Belgium	2024	48.00	1
182	182	University of Calgary	CA	Canada	2024	47.90	1
183	183	Curtin University	AU	Australia	2024	47.80	1
184	184	?cole Normale Sup?rieure de Lyon	FR	France	2024	47.60	1
185	184	Technische Universit?t Wien	AT	Austria	2024	47.60	1
186	184	Tecnol?gico de Monterrey	MX	Mexico	2024	47.60	1
187	187	University of Gothenburg	SE	Sweden	2024	47.30	1
188	188	Universiti Teknologi Malaysia 	MY	Malaysia	2024	46.90	1
189	189	McMaster University	CA	Canada	2024	46.80	1
190	189	Queensland University of Technology (QUT)	AU	Australia	2024	46.80	1
191	189	Universite libre de Bruxelles	BE	Belgium	2024	46.80	1
192	192	Albert-Ludwigs-Universitaet Freiburg	DE	Germany	2024	46.70	1
193	192	Ecole des Ponts ParisTech	FR	France	2024	46.70	1
194	194	Wuhan University	CN	China (Mainland)	2024	46.60	1
195	195	University of Minnesota Twin Cities	US	United States	2024	46.40	1
196	196	Hokkaido University	JP	Japan	2024	46.20	1
197	197	Indian Institute of Technology Delhi (IITD)	IN	India	2024	46.10	1
198	198	Universidad de los Andes	CO	Colombia	2024	46.00	1
199	166	Emory University	US	United States	2024	49.60	1
200	199	Universidad Aut?noma de Madrid	ES	Spain	2024	45.90	1
201	199	Waseda University	JP	Japan	2024	45.90	1
202	202	Queen's University Belfast	UK	United Kingdom	2024	45.80	1
203	203	King Saud University	SA	Saudi Arabia	2024	45.20	1
204	203	University of Ottawa	CA	Canada	2024	45.20	1
205	205	Universit?t Hamburg	DE	Germany	2024	45.10	1
206	206	University of Otago	NZ	New Zealand	2024	45.00	1
207	207	Vrije Universiteit Amsterdam	NL	Netherlands	2024	44.90	1
208	208	University of Aberdeen	UK	United Kingdom	2024	44.60	1
209	209	Queen's University at Kingston	CA	Canada	2024	44.50	1
210	210	University of Twente	NL	Netherlands	2024	44.40	1
211	211	Chulalongkorn University	TH	Thailand	2024	44.30	1
212	212	Loughborough University	UK	United Kingdom	2024	44.20	1
213	213	Eberhard Karls Universit?t T?bingen	DE	Germany	2024	44.10	1
214	214	Keio University	JP	Japan	2024	44.00	1
215	215	Tel Aviv University	IL	Israel	2024	43.90	1
216	216	Tongji University	CN	China (Mainland)	2024	43.50	1
217	217	National Yang Ming Chiao Tung University	TW	Taiwan	2024	43.30	1
218	218	University of Sussex	UK	United Kingdom	2024	43.10	1
219	219	Universit??di Padova	IT	Italy	2024	43.00	1
220	220	Universidade Estadual de Campinas (Unicamp)	BR	Brazil	2024	42.70	1
221	220	University of Lausanne	CH	Switzerland	2024	42.70	1
222	222	Radboud University 	NL	Netherlands	2024	42.50	1
223	222	University of Pittsburgh	US	United States	2024	42.50	1
224	224	University of Rochester	US	United States	2024	42.40	1
225	225	Indian Institute of Science	IN	India	2024	42.10	1
226	226	American University of Beirut (AUB)	LB	Lebanon	2024	41.90	1
227	226	Universidad Nacional de Colombia	CO	Colombia	2024	41.90	1
228	228	National Cheng Kung University (NCKU)	TW	Taiwan	2024	41.80	1
229	229	Friedrich-Alexander-Universit?t Erlangen-N?rnberg	DE	Germany	2024	41.70	1
230	230	Al-Farabi Kazakh National University	KZ	Kazakhstan	2024	41.60	1
231	230	Khalifa University of Science and Technology	AE	United Arab Emirates	2024	41.60	1
232	232	University of G?ttingen	DE	Germany	2024	41.40	1
233	233	Deakin University	AU	Australia	2024	41.30	1
234	233	National Tsing Hua University	TW	Taiwan	2024	41.30	1
235	235	Heriot-Watt University	UK	United Kingdom	2024	41.20	1
236	236	Universite de Paris-Cite	FR	France	2024	41.10	1
237	237	Dartmouth College	US	United States	2024	40.90	1
238	237	Universitas Indonesia	ID	Indonesia	2024	40.90	1
239	239	Massey University	NZ	New Zealand	2024	40.60	1
240	239	Rheinische Friedrich-Wilhelms-Universit?t Bonn	DE	Germany	2024	40.60	1
241	241	Victoria University of Wellington	NZ	New Zealand	2024	40.50	1
242	242	La Trobe University	AU	Australia	2024	40.30	1
243	243	Griffith University	AU	Australia	2024	40.10	1
244	244	University of Surrey	UK	United Kingdom	2024	39.90	1
245	245	University of Massachusetts Amherst	US	United States	2024	39.80	1
246	246	Technical University of Darmstadt	DE	Germany	2024	39.70	1
247	246	Technische Universitat Dresden	DE	Germany	2024	39.70	1
248	248	Charles University	CZ	Czech Republic	2024	39.60	1
249	248	University of Antwerp	BE	Belgium	2024	39.60	1
250	250	University of Waikato	NZ	New Zealand	2024	39.50	1
251	251	The Hebrew University of Jerusalem	IL	Israel	2024	39.30	1
252	252	Politecnico di Torino	IT	Italy	2024	39.20	1
253	253	University of Porto	PT	Portugal	2024	39.00	1
254	254	University of Macau	MO	Macau SAR	2024	38.90	1
255	255	Case Western Reserve University	US	United States	2024	38.80	1
256	256	Harbin Institute of Technology	CN	China (Mainland)	2024	38.70	1
257	256	Maastricht University 	NL	Netherlands	2024	38.70	1
258	256	University of Canterbury | Te Whare W?nanga o Waitaha	NZ	New Zealand	2024	38.70	1
259	259	Vrije Universiteit Brussel (VUB)	BE	Belgium	2024	38.60	1
260	260	University of Virginia	US	United States	2024	38.50	1
261	261	Vanderbilt University	US	United States	2024	38.40	1
262	262	University of Warsaw 	PL	Poland	2024	38.10	1
263	263	Gadjah Mada University	ID	Indonesia	2024	38.00	1
264	264	University of Colorado Boulder	US	United States	2024	37.90	1
265	264	University of Witwatersrand	ZA	South Africa	2024	37.90	1
266	266	Ulsan National Institute of Science and Technology (UNIST)	KR	South Korea	2024	37.70	1
267	266	University of Lisbon 	PT	Portugal	2024	37.70	1
268	268	Link?ping University	SE	Sweden	2024	37.50	1
269	268	University of California, Irvine	US	United States	2024	37.50	1
270	268	University of Cologne	DE	Germany	2024	37.50	1
271	271	Indian Institute of Technology Kharagpur (IIT-KGP)	IN	India	2024	37.40	1
272	272	Beijing Normal University 	CN	China (Mainland)	2024	37.30	1
273	272	University of Leicester	UK	United Kingdom	2024	37.30	1
274	274	North Carolina State University	US	United States	2024	37.20	1
275	275	Huazhong University of Science and Technology	CN	China (Mainland)	2024	37.10	1
276	276	University of Milan	IT	Italy	2024	37.00	1
277	276	University of Strathclyde	UK	United Kingdom	2024	37.00	1
278	278	Indian Institute of Technology Kanpur (IITK)	IN	India	2024	36.90	1
279	278	University of Miami	US	United States	2024	36.90	1
280	280	University of Navarra	ES	Spain	2024	36.80	1
281	281	Bandung Institute of Technology (ITB)	ID	Indonesia	2024	36.60	1
282	281	University of Bergen	NO	Norway	2024	36.60	1
283	283	Stellenbosch University	ZA	South Africa	2024	36.50	1
284	284	Taylor's University	MY	Malaysia	2024	36.20	1
285	285	Indian Institute of Technology Madras (IITM)	IN	India	2024	36.10	1
286	285	Swinburne University of Technology	AU	Australia	2024	36.10	1
287	285	The University of Arizona	US	United States	2024	36.10	1
288	285	Tianjin University	CN	China (Mainland)	2024	36.10	1
289	289	University of Galway	IE	Ireland	2024	36.00	1
290	290	United Arab Emirates University	AE	United Arab Emirates	2024	35.90	1
291	291	Xi?an Jiaotong University	CN	China (Mainland)	2024	35.80	1
292	292	Norwegian University of Science And Technology	NO	Norway	2024	35.70	1
293	292	University College Cork	IE	Ireland	2024	35.70	1
294	294	Universit? Grenoble Alpes	FR	France	2024	35.60	1
295	295	Hong Kong Baptist University	HK	Hong Kong SAR	2024	35.40	1
296	295	University of East Anglia (UEA)	UK	United Kingdom	2024	35.40	1
297	297	Georgetown University	US	United States	2024	35.30	1
298	298	Dalhousie University	CA	Canada	2024	34.90	1
299	299	Rutgers University?New Brunswick	US	United States	2024	34.80	1
300	300	UCSI University	MY	Malaysia	2024	34.70	1
301	301	Southern University of Science and Technology	CN	China (Mainland)	2024	34.60	1
302	302	Goethe-University Frankfurt am Main	DE	Germany	2024	34.50	1
303	302	Virginia Polytechnic Institute and State University	US	United States	2024	34.50	1
304	304	Jagiellonian University	PL	Poland	2024	34.30	1
305	304	University of Notre Dame	US	United States	2024	34.30	1
306	306	University of Johannesburg	ZA	South Africa	2024	34.00	1
307	307	Daegu Gyeongbuk Institute of Science and Technology (DGIST)	KR	South Korea	2024	34.00	1
308	307	Swansea University	UK	United Kingdom	2024	33.90	1
309	307	Universiti Teknologi PETRONAS (UTP)	MY	Malaysia	2024	33.90	1
310	307	University of Tasmania	AU	Australia	2024	33.90	1
311	310	Hamad Bin Khalifa University	QA	Qatar	2024	33.80	1
312	310	Universitat Pompeu Fabra (Barcelona)	ES	Spain	2024	33.80	1
313	312	Universit?t Stuttgart	DE	Germany	2024	33.70	1
314	313	Indiana University Bloomington	US	United States	2024	33.50	1
315	313	University of Oulu	FI	Finland	2024	33.50	1
316	315	Quaid-i-Azam University	PK	Pakistan	2024	33.40	1
317	315	Saint Petersburg State University	RU	Russia	2024	33.40	1
318	315	University of Turku	FI	Finland	2024	33.40	1
319	318	Simon Fraser University	CA	Canada	2024	33.30	1
320	319	Bauman Moscow State Technical University	RU	Russia	2024	33.20	1
321	319	Sciences Po 	FR	France	2024	33.20	1
322	319	Universidad Carlos III de Madrid (UC3M)	ES	Spain	2024	33.20	1
323	322	University of Victoria (UVic)	CA	Canada	2024	33.00	1
324	323	Sun Yat-sen University	CN	China (Mainland)	2024	32.80	1
325	323	University of Illinois at Chicago (UIC)	US	United States	2024	32.80	1
326	323	University of Pretoria	ZA	South Africa	2024	32.80	1
327	326	University of South Australia	AU	Australia	2024	32.70	1
328	326	University of Southern Denmark (SDU)	DK	Denmark	2024	32.70	1
329	328	City, University of London	UK	United Kingdom	2024	32.60	1
330	328	Gwangju Institute of Science and Technology (GIST)	KR	South Korea	2024	32.60	1
331	328	Universit? Paris 1 Panth?on-Sorbonne 	FR	France	2024	32.60	1
332	328	USI - Universit? della Svizzera italiana	CH	Switzerland	2024	32.60	1
333	332	Kyung Hee University	KR	South Korea	2024	32.50	1
334	332	University of California, Santa Cruz	US	United States	2024	32.50	1
335	334	Sharif University of Technology	IR	Iran, Islamic Republic of	2024	32.40	1
336	335	University of Naples - Federico II	IT	Italy	2024	32.30	1
337	336	Aalborg University	DK	Denmark	2024	32.20	1
338	336	Middle East Technical University	TR	Turkey	2024	32.20	1
339	336	Pontificia Universidad Cat?lica del Per?	PE	Peru	2024	32.20	1
340	336	University of Kent	UK	United Kingdom	2024	32.20	1
341	340	Beijing Institute of Technology	CN	China (Mainland)	2024	32.10	1
342	340	George Washington University	US	United States	2024	32.10	1
343	342	RUDN University	RU	Russia	2024	32.00	1
344	343	Brunel University London	UK	United Kingdom	2024	31.90	1
345	344	University of Aveiro	PT	Portugal	2024	31.60	1
346	345	Airlangga University	ID	Indonesia	2024	31.50	1
347	345	University of Saskatchewan	CA	Canada	2024	31.50	1
348	347	National Technical University of Athens	GR	Greece	2024	31.40	1
349	347	Pontificia Universidad Javeriana	CO	Colombia	2024	31.40	1
350	349	Universidad Polit?cnica de Madrid (UPM)	ES	Spain	2024	31.30	1
351	349	University of Pisa	IT	Italy	2024	31.30	1
352	351	Lappeenranta-Lahti University of Technology LUT	FI	Finland	2024	31.20	1
353	351	University of Coimbra	PT	Portugal	2024	31.20	1
354	353	York University	CA	Canada	2024	31.10	1
355	354	Universitat Polit?cnica de Catalunya ? BarcelonaTech (UPC)	ES	Spain	2024	31.00	1
356	355	L.N. Gumilyov Eurasian National University (ENU)	KZ	Kazakhstan	2024	30.90	1
357	355	Sichuan University	CN	China (Mainland)	2024	30.90	1
358	355	University of Tsukuba	JP	Japan	2024	30.90	1
359	358	University of Florence	IT	Italy	2024	30.80	1
360	358	University of Tartu	EE	Estonia	2024	30.80	1
361	360	Shandong University	CN	China (Mainland)	2024	30.70	1
362	360	University of Tehran	IR	Iran, Islamic Republic of	2024	30.70	1
363	362	Lincoln University 	NZ	New Zealand	2024	30.60	1
364	362	Universit?t Innsbruck	AT	Austria	2024	30.60	1
365	364	American University of Sharjah	AE	United Arab Emirates	2024	30.30	1
366	364	Indian Institute of Technology Guwahati (IITG)	IN	India	2024	30.30	1
367	364	University of Turin	IT	Italy	2024	30.30	1
368	367	National University of Sciences And Technology (NUST) Islamabad	PK	Pakistan	2024	30.20	1
369	368	University of Cyprus (UCY)	CY	Cyprus	2024	30.10	1
370	369	Indian Institute of Technology Roorkee (IITR)	IN	India	2024	30.00	1
371	369	Yeshiva University	US	United States	2024	30.00	1
372	371	Cairo University	EG	Egypt	2024	29.90	1
373	371	Tilburg University	NL	Netherlands	2024	29.90	1
374	371	Universidade Federal do Rio de Janeiro	BR	Brazil	2024	29.90	1
375	374	Birkbeck, University of London	UK	United Kingdom	2024	29.70	1
376	375	 Western Sydney University	AU	Australia	2024	29.50	1
377	375	Amirkabir University of Technology	IR	Iran, Islamic Republic of	2024	29.50	1
378	375	Northeastern University	US	United States	2024	29.50	1
379	375	Ruhr-Universit?t Bochum	DE	Germany	2024	29.50	1
380	379	Tufts University	US	United States	2024	29.40	1
381	380	Flinders University	AU	Australia	2024	29.20	1
382	381	University of Luxembourg	LU	Luxembourg	2024	29.10	1
383	382	Mahidol University	TH	Thailand	2024	29.00	1
384	382	Universit? de Montpellier	FR	France	2024	29.00	1
385	384	Nankai University	CN	China (Mainland)	2024	28.60	1
386	384	Westf?lische Wilhelms-Universit?t M?nster 	DE	Germany	2024	28.60	1
387	386	University of Hawai?i at M?noa	US	United States	2024	28.40	1
388	387	Aix-Marseille University	FR	France	2024	28.30	1
389	387	Belarusian State University	BY	Belarus	2024	28.30	1
390	387	Concordia University	CA	Canada	2024	28.30	1
391	387	National Taiwan University of Science and Technology (Taiwan Tech)	TW	Taiwan	2024	28.30	1
392	387	Universiti Brunei Darussalam (UBD)	BN	Brunei	2024	28.30	1
393	392	Institut National des Sciences Appliquees de Lyon (INSA)	FR	France	2024	28.20	1
394	392	South China University of Technology	CN	China (Mainland)	2024	28.20	1
395	392	Technion - Israel Institute of Technology	IL	Israel	2024	28.20	1
396	392	Xiamen University	CN	China (Mainland)	2024	28.20	1
397	396	Justus-Liebig-University Giessen	DE	Germany	2024	28.10	1
398	396	Kazan (Volga region) Federal University	RU	Russia	2024	28.10	1
399	396	Stony Brook University, State University of New York	US	United States	2024	28.10	1
400	399	HSE University	RU	Russia	2024	28.00	1
401	400	Iowa State University	US	United States	2024	27.90	1
402	400	Masaryk University	CZ	Czech Republic	2024	27.90	1
403	400	Universidade Nova de Lisboa	PT	Portugal	2024	27.90	1
404	403	University of Granada	ES	Spain	2024	27.80	1
405	404	Istanbul Technical University	TR	Turkey	2024	27.60	1
406	404	University of California, Riverside	US	United States	2024	27.60	1
407	404	University of the Philippines	PH	Philippines	2024	27.60	1
408	407	Auckland University of Technology (AUT)	NZ	New Zealand	2024	27.40	1
409	407	University of Delhi	IN	India	2024	27.40	1
410	409	Colorado State University	US	United States	2024	27.30	1
411	410	Universidad de Santiago de Chile (USACH)	CL	Chile	2024	27.20	1
412	410	University of Kansas	US	United States	2024	27.20	1
413	410	University of Southern Queensland 	AU	Australia	2024	27.20	1
414	413	Oxford Brookes University	UK	United Kingdom	2024	27.10	1
415	413	Royal Holloway University of London	UK	United Kingdom	2024	27.10	1
416	415	James Cook University	AU	Australia	2024	27.00	1
417	415	Moscow Institute of Physics and Technology (MIPT / Moscow Phystech)	RU	Russia	2024	27.00	1
418	415	The American University in Cairo	EG	Egypt	2024	27.00	1
419	418	Tomsk State University	RU	Russia	2024	26.90	1
420	419	UNESP	BR	Brazil	2024	26.80	1
421	419	Washington State University	US	United States	2024	26.80	1
422	421	Graz University of Technology	AT	Austria	2024	26.70	1
423	421	Novosibirsk State University	RU	Russia	2024	26.70	1
424	421	Universite de Liege	BE	Belgium	2024	26.70	1
425	421	Universite de Strasbourg	FR	France	2024	26.70	1
426	421	University of Canberra 	AU	Australia	2024	26.70	1
427	426	University of Limerick	IE	Ireland	2024	26.60	1
428	427	Anna University	IN	India	2024	26.50	1
429	428	IE University	ES	Spain	2024	26.40	1
430	429	Singapore University of Technology and Design	SG	Singapore	2024	26.30	1
431	429	University of Trento	IT	Italy	2024	26.30	1
432	431	Ko? University	TR	Turkey	2024	26.20	1
433	431	Murdoch University	AU	Australia	2024	26.20	1
434	431	National Taipei University of Technology	TW	Taiwan	2024	26.20	1
435	431	National Taiwan Normal University	TW	Taiwan	2024	26.20	1
436	431	University of Stirling	UK	United Kingdom	2024	26.20	1
437	436	Dublin City University	IE	Ireland	2024	26.00	1
438	436	Sejong University 	KR	South Korea	2024	26.00	1
439	436	Tampere University	FI	Finland	2024	26.00	1
440	436	University of Science and Technology Beijing	CN	China (Mainland)	2024	26.00	1
441	436	University of St.Gallen (HSG)	CH	Switzerland	2024	26.00	1
442	440	Julius-Maximilians-Universit?t W?rzburg	DE	Germany	2024	25.90	1
443	441	 University of Dundee	UK	United Kingdom	2024	25.90	1
444	441	Universite Laval	CA	Canada	2024	25.90	1
445	441	University of Utah	US	United States	2024	25.90	1
446	444	National and Kapodistrian University of Athens	GR	Greece	2024	25.80	1
447	444	University of Connecticut	US	United States	2024	25.80	1
448	446	Aston University	UK	United Kingdom	2024	25.70	1
449	446	Johannes Kepler University Linz	AT	Austria	2024	25.70	1
450	446	The University of Tennessee, Knoxville	US	United States	2024	25.70	1
451	446	Toyota Technological Institute in Japan	JP	Japan	2024	25.70	1
452	446	University of Jyvaskyla	FI	Finland	2024	25.70	1
453	451	Iran University of Science and Technology	IR	Iran, Islamic Republic of	2024	25.60	1
454	452	Central South University	CN	China (Mainland)	2024	25.50	1
455	452	Universite Claude Bernard Lyon 1	FR	France	2024	25.50	1
456	454	Czech Technical University in Prague	CZ	Czech Republic	2024	25.20	1
457	454	Indian Institute of Technology Indore (IIT Indore)	IN	India	2024	25.20	1
458	454	Southeast University	CN	China (Mainland)	2024	25.20	1
459	454	Sultan Qaboos University	OM	Oman	2024	25.20	1
460	454	Universitat Mannheim	DE	Germany	2024	25.20	1
461	459	Essex, University of	UK	United Kingdom	2024	25.10	1
462	460	Universitat Potsdam	DE	Germany	2024	25.00	1
463	461	Florida State University	US	United States	2024	24.90	1
464	461	National Research Nuclear University MEPhI (Moscow Engineering Physics Institute)	RU	Russia	2024	24.90	1
465	461	Universitat Jena	DE	Germany	2024	24.90	1
466	464	Johannes Gutenberg Universitat Mainz	DE	Germany	2024	24.80	1
467	465	Colorado School of Mines	US	United States	2024	24.70	1
468	465	Umea University	SE	Sweden	2024	24.70	1
469	465	University of Bordeaux	FR	France	2024	24.70	1
470	465	University of Sharjah	AE	United Arab Emirates	2024	24.70	1
471	469	Ben-Gurion University of The Negev	IL	Israel	2024	24.60	1
472	469	Illinois Institute of Technology	US	United States	2024	24.60	1
473	469	Universita degli Studi di Pavia	IT	Italy	2024	24.60	1
474	472	Hiroshima University	JP	Japan	2024	24.50	1
475	473	Beihang University (former BUAA)	CN	China (Mainland)	2024	24.40	1
476	473	Ural Federal University - UrFU	RU	Russia	2024	24.40	1
477	473	Vilnius University 	LT	Lithuania	2024	24.40	1
478	476	Kobe University	JP	Japan	2024	24.30	1
479	476	Universitat Politecnica de Val?ncia	ES	Spain	2024	24.30	1
480	478	Universitat Konstanz	DE	Germany	2024	24.20	1
481	479	Universitat Leipzig	DE	Germany	2024	24.10	1
482	480	Missouri University of Science and Technology	US	United States	2024	24.00	1
483	481	Bangor University	UK	United Kingdom	2024	23.90	1
484	481	Hitotsubashi University	JP	Japan	2024	23.90	1
485	481	Leibniz University Hannover	DE	Germany	2024	23.90	1
486	481	Satbayev University	KZ	Kazakhstan	2024	23.90	1
487	481	University of Milano-Bicocca 	IT	Italy	2024	24.00	1
488	485	Universitat de Valencia	ES	Spain	2024	23.80	1
489	486	University of Electronic Science and Technology of China	CN	China (Mainland)	2024	23.70	1
490	486	University of Guelph	CA	Canada	2024	23.70	1
491	489	IPB University (a.k.a. Bogor Agricultural University)	ID	Indonesia	2024	23.60	1
492	489	University of Rome "Tor Vergata"	IT	Italy	2024	23.60	1
493	491	Dalian University of Technology	CN	China (Mainland)	2024	23.50	1
494	491	University at Buffalo SUNY	US	United States	2024	23.50	1
495	491	University of Iowa	US	United States	2024	23.50	1
496	494	Chung-Ang University (CAU)	KR	South Korea	2024	23.40	1
497	494	Hunan University 	CN	China (Mainland)	2024	23.40	1
498	494	Rensselaer Polytechnic Institute	US	United States	2024	23.40	1
499	494	Universidad de Sevilla	ES	Spain	2024	23.40	1
500	498	Ewha Womans University	KR	South Korea	2024	23.20	1
501	498	Ulster University	UK	United Kingdom	2024	23.20	1
502	498	University of Delaware	US	United States	2024	23.20	1
503	498	University of Jordan	JO	Jordan	2024	23.20	1
504	1	Massachusetts Institute of Technology (MIT) 	US	United States	2025	100.00	1
505	2	Imperial College London	UK	United Kingdom	2025	98.50	1
506	3	University of Oxford	UK	United Kingdom	2025	96.90	1
507	4	Harvard University	US	United States	2025	96.80	1
508	5	University of Cambridge	UK	United Kingdom	2025	96.70	1
509	6	Stanford University	US	United States	2025	96.10	1
510	7	ETH Zurich - Swiss Federal Institute of Technology	CH	Switzerland	2025	93.90	1
511	8	National University of Singapore (NUS)	SG	Singapore	2025	93.70	1
512	9	UCL	UK	United Kingdom	2025	91.60	1
513	10	California Institute of Technology (Caltech)	US	United States	2025	90.90	1
514	11	University of Pennsylvania	US	United States	2025	90.30	1
515	12	University of California, Berkeley (UCB)	US	United States	2025	90.10	1
516	13	The University of Melbourne	AU	Australia	2025	88.90	1
517	14	Peking University	CN	China (Mainland)	2025	88.50	1
518	15	Nanyang Technological University, Singapore (NTU)	SG	Singapore	2025	88.40	1
519	16	Cornell University	US	United States	2025	87.90	1
520	17	The University of Hong Kong	HK	Hong Kong SAR	2025	87.60	1
521	18	The University of Sydney	AU	Australia	2025	87.30	1
522	19	The University of New South Wales (UNSW Sydney)	AU	Australia	2025	87.10	1
523	20	Tsinghua University	CN	China (Mainland)	2025	86.50	1
524	21	University of Chicago	US	United States	2025	86.20	1
525	22	Princeton University	US	United States	2025	85.50	1
526	23	Yale University	US	United States	2025	85.20	1
527	24	Universite PSL	FR	France	2025	84.70	1
528	25	University of Toronto	CA	Canada	2025	84.10	1
529	26	EPFL	CH	Switzerland	2025	83.50	1
530	27	The University of Edinburgh	UK	United Kingdom	2025	83.30	1
531	28	Technical University of Munich	DE	Germany	2025	83.20	1
532	29	McGill University	CA	Canada	2025	83.00	1
533	30	The Australian National University	AU	Australia	2025	82.40	1
534	31	Seoul National University	KR	South Korea	2025	82.30	1
535	32	Johns Hopkins University	US	United States	2025	82.10	1
536	32	The University of Tokyo	JP	Japan	2025	82.10	1
537	34	Columbia University	US	United States	2025	82.00	1
538	34	The University of Manchester	UK	United Kingdom	2025	82.00	1
539	36	The Chinese University of Hong Kong (CUHK)	HK	Hong Kong SAR	2025	81.30	1
540	37	Monash University	AU	Australia	2025	81.20	1
541	38	University of British Columbia	CA	Canada	2025	81.00	1
542	39	Fudan University	CN	China (Mainland)	2025	80.30	1
543	40	King's College London	UK	United Kingdom	2025	80.20	1
544	40	The University of Queensland	AU	Australia	2025	80.20	1
545	42	University of California, Los Angeles (UCLA)	US	United States	2025	79.80	1
546	43	New York University (NYU)	US	United States	2025	79.60	1
547	44	University of Michigan-Ann Arbor	US	United States	2025	79.00	1
548	45	Shanghai Jiao Tong University	CN	China (Mainland)	2025	77.80	1
549	46	Institut Polytechnique de Paris	FR	France	2025	77.50	1
550	47	The Hong Kong University of Science and Technology	HK	Hong Kong SAR	2025	77.10	1
551	47	Zhejiang University	CN	China (Mainland)	2025	77.10	1
552	49	Delft University of Technology	NL	Netherlands	2025	77.00	1
553	50	Kyoto University	JP	Japan	2025	76.00	1
554	50	Northwestern University	US	United States	2025	76.00	1
555	50	The London School of Economics and Political Science (LSE)	UK	United Kingdom	2025	76.00	1
556	53	KAIST - Korea Advanced Institute of Science & Technology	KR	South Korea	2025	75.70	1
557	54	University of Bristol	UK	United Kingdom	2025	75.40	1
558	55	University of Amsterdam	NL	Netherlands	2025	73.70	1
559	56	Yonsei University	KR	South Korea	2025	72.90	1
560	57	The Hong Kong Polytechnic University	HK	Hong Kong SAR	2025	72.10	1
561	58	Carnegie Mellon University	US	United States	2025	72.00	1
562	59	Ludwig-Maximilians-UniversitÃ¤t MÃ¼nch	DE	Germany	2025	71.60	1
563	60	Universiti Malaya (UM)	MY	Malaysia	2025	71.20	1
564	61	Duke University	US	United States	2025	70.80	1
565	62	City University of Hong Kong	HK	Hong Kong SAR	2025	70.70	1
566	63	KU Leuven	BE	Belgium	2025	70.30	1
567	63	Sorbonne University	FR	France	2025	70.30	1
568	65	The University of Auckland	NZ	New Zealand	2025	69.70	1
569	66	University of Texas at Austin	US	United States	2025	69.50	1
570	67	Korea University	KR	South Korea	2025	69.00	1
571	68	National Taiwan University (NTU)	TW	Taiwan	2025	68.70	1
572	69	The University of Warwick	UK	United Kingdom	2025	68.20	1
573	69	University of Illinois at Urbana-Champaign	US	United States	2025	68.20	1
574	71	Universidad de Buenos Aires (UBA)	AR	Argentina	2025	67.60	1
575	72	University of California, San Diego (UCSD)	US	United States	2025	67.10	1
576	73	UniversitÃ© Paris-Sacla	FR	France	2025	67.00	1
577	74	KTH Royal Institute of Technology 	SE	Sweden	2025	65.70	1
578	75	Lund University	SE	Sweden	2025	65.60	1
579	76	University of Washington	US	United States	2025	65.30	1
580	77	The University of Western Australia	AU	Australia	2025	65.20	1
581	78	University of Glasgow	UK	United Kingdom	2025	65.00	1
582	79	Brown University	US	United States	2025	64.70	1
583	80	University of Birmingham	UK	United Kingdom	2025	64.10	1
584	80	University of Southampton	UK	United Kingdom	2025	64.10	1
585	82	The University of Adelaide	AU	Australia	2025	63.80	1
586	82	University of Leeds	UK	United Kingdom	2025	63.80	1
587	84	Ruprecht-Karls-UniversitÃ¤t Heidelber	DE	Germany	2025	63.70	1
588	84	Tokyo Institute of Technology (Tokyo Tech)	JP	Japan	2025	63.70	1
589	86	Osaka University	JP	Japan	2025	63.50	1
590	87	Trinity College Dublin, The University of Dublin	IE	Ireland	2025	62.90	1
591	88	University of Technology Sydney	AU	Australia	2025	62.40	1
592	89	Durham University	UK	United Kingdom	2025	61.70	1
593	89	Pennsylvania State University	US	United States	2025	61.70	1
594	89	Purdue University	US	United States	2025	61.70	1
595	92	Universidade de SÃ£o Paul	BR	Brazil	2025	61.60	1
596	93	Pontificia Universidad CatÃ³lica de Chile (UC	CL	Chile	2025	61.50	1
597	94	Lomonosov Moscow State University	RU	Russia	2025	61.40	1
598	94	Universidad Nacional AutÃ³noma de MÃ©xico (UNA	MX	Mexico	2025	61.40	1
599	96	University of Alberta	CA	Canada	2025	61.20	1
600	97	Freie Universitaet Berlin	DE	Germany	2025	60.60	1
601	98	Pohang University of Science And Technology (POSTECH)	KR	South Korea	2025	60.30	1
602	99	RWTH Aachen University	DE	Germany	2025	59.90	1
603	100	University of Copenhagen	DK	Denmark	2025	59.60	1
604	101	King Fahd University of Petroleum & Minerals	SA	Saudi Arabia	2025	59.50	1
605	102	KIT, Karlsruhe Institute of Technology	DE	Germany	2025	59.40	1
606	103	Uppsala University	SE	Sweden	2025	59.30	1
607	104	University of St Andrews	UK	United Kingdom	2025	59.20	1
608	105	The University of Sheffield	UK	United Kingdom	2025	59.10	1
609	105	Utrecht University	NL	Netherlands	2025	59.10	1
610	107	Tohoku University	JP	Japan	2025	58.80	1
611	108	University of Nottingham	UK	United Kingdom	2025	58.50	1
612	109	Technical University of Denmark	DK	Denmark	2025	58.30	1
613	109	University of Zurich	CH	Switzerland	2025	58.30	1
614	111	Politecnico di Milano	IT	Italy	2025	58.20	1
615	108	Boston University	US	United States	2025	58.60	1
616	113	Aalto University	FI	Finland	2025	57.90	1
617	114	Georgia Institute of Technology	US	United States	2025	57.30	1
618	115	University of Waterloo	CA	Canada	2025	57.20	1
619	116	University of Wisconsin-Madison	US	United States	2025	57.10	1
620	117	University of Helsinki	FI	Finland	2025	56.80	1
621	118	Indian Institute of Technology Bombay (IITB)	IN	India	2025	56.30	1
622	119	University of Oslo	NO	Norway	2025	56.10	1
623	120	Queen Mary University of London	UK	United Kingdom	2025	55.80	1
624	120	Western University	CA	Canada	2025	55.80	1
625	122	Qatar University	QA	Qatar	2025	55.70	1
626	123	RMIT University	AU	Australia	2025	55.50	1
627	123	Sungkyunkwan University(SKKU)	KR	South Korea	2025	55.50	1
628	125	University of Southern California	US	United States	2025	55.20	1
629	126	Humboldt-UniversitÃ¤t zu Berli	DE	Germany	2025	55.00	1
630	126	University College Dublin	IE	Ireland	2025	55.00	1
631	128	Stockholm University	SE	Sweden	2025	54.80	1
632	129	Newcastle University	UK	United Kingdom	2025	54.50	1
633	130	University of California, Davis	US	United States	2025	54.40	1
634	131	University of Basel	CH	Switzerland	2025	54.30	1
635	132	Sapienza University of Rome	IT	Italy	2025	54.20	1
636	133	Alma Mater Studiorum - University of Bologna	IT	Italy	2025	54.10	1
637	133	Macquarie University	AU	Australia	2025	54.10	1
638	133	University of Science and Technology of China	CN	China (Mainland)	2025	54.10	1
639	136	Eindhoven University of Technology	NL	Netherlands	2025	54.00	1
640	137	University of Vienna	AT	Austria	2025	53.90	1
641	138	Universiti Kebangsaan Malaysia (UKM)	MY	Malaysia	2025	53.80	1
642	139	Chalmers University of Technology	SE	Sweden	2025	53.70	1
643	139	Universidad de Chile	CL	Chile	2025	53.70	1
644	141	Lancaster University	UK	United Kingdom	2025	53.60	1
645	141	Leiden University	NL	Netherlands	2025	53.60	1
646	141	Rice University	US	United States	2025	53.60	1
647	144	Aarhus University	DK	Denmark	2025	53.30	1
648	145	Nanjing University	CN	China (Mainland)	2025	53.00	1
649	146	Universiti Sains Malaysia (USM)	MY	Malaysia	2025	52.70	1
650	147	Technische UniversitÃ¤t Berlin (TU Berlin	DE	Germany	2025	52.50	1
651	148	Universiti Putra Malaysia (UPM)	MY	Malaysia	2025	52.30	1
652	149	King Abdulaziz University (KAU)	SA	Saudi Arabia	2025	52.20	1
653	150	Indian Institute of Technology Delhi (IITD)	IN	India	2025	52.10	1
654	150	University of Bath	UK	United Kingdom	2025	52.10	1
655	152	Michigan State University	US	United States	2025	51.90	1
656	152	Nagoya University	JP	Japan	2025	51.90	1
657	154	Texas A&M University	US	United States	2025	51.80	1
658	155	University of Geneva	CH	Switzerland	2025	51.60	1
659	155	University of North Carolina, Chapel Hill	US	United States	2025	51.60	1
660	155	Wageningen University & Research	NL	Netherlands	2025	51.60	1
661	158	Erasmus University Rotterdam 	NL	Netherlands	2025	51.50	1
662	159	UniversitÃ© de MontrÃ©a	CA	Canada	2025	51.30	1
663	159	University of Groningen	NL	Netherlands	2025	51.30	1
664	161	University of Bern	CH	Switzerland	2025	51.20	1
665	162	Hanyang University	KR	South Korea	2025	51.10	1
666	163	Al-Farabi Kazakh National University	KZ	Kazakhstan	2025	51.00	1
667	164	Complutense University of Madrid	ES	Spain	2025	50.90	1
668	165	Universitat de Barcelona	ES	Spain	2025	50.70	1
669	165	University of Liverpool	UK	United Kingdom	2025	50.70	1
670	167	Kyushu University	JP	Japan	2025	50.30	1
671	167	University of Wollongong	AU	Australia	2025	50.30	1
672	169	Ghent University	BE	Belgium	2025	50.10	1
673	169	The University of Exeter	UK	United Kingdom	2025	50.10	1
674	171	University of Cape Town	ZA	South Africa	2025	50.00	1
675	172	University of Reading	UK	United Kingdom	2025	49.90	1
676	173	Hokkaido University	JP	Japan	2025	49.80	1
677	174	Curtin University	AU	Australia	2025	49.30	1
678	175	Universitat AutÃ²noma de Barcelon	ES	Spain	2025	49.20	1
679	176	McMaster University	CA	Canada	2025	49.00	1
680	171	Washington University in St. Louis	US	United States	2025	49.90	1
681	178	University of California, Santa Barbara (UCSB)	US	United States	2025	48.90	1
682	179	The University of Newcastle, Australia (UON)	AU	Australia	2025	48.70	1
683	179	Universidad de los Andes	CO	Colombia	2025	48.70	1
684	181	Universiti Teknologi Malaysia 	MY	Malaysia	2025	48.50	1
685	181	Waseda University	JP	Japan	2025	48.50	1
686	183	Hamad Bin Khalifa University	QA	Qatar	2025	48.30	1
687	184	University of York	UK	United Kingdom	2025	48.20	1
688	185	TecnolÃ³gico de Monterre	MX	Mexico	2025	48.10	1
689	186	Cardiff University	UK	United Kingdom	2025	47.60	1
690	187	?cole Normale Sup?rieure de Lyon	FR	France	2025	47.50	1
691	188	Keio University	JP	Japan	2025	47.40	1
692	189	University of Ottawa	CA	Canada	2025	47.30	1
693	190	Technische UniversitÃ¤t Wie	AT	Austria	2025	47.20	1
694	191	UniversitÃ¤t Hambur	DE	Germany	2025	47.10	1
695	192	Tongji University	CN	China (Mainland)	2025	46.90	1
696	193	Queen's University at Kingston	CA	Canada	2025	46.80	1
697	194	University of Gothenburg	SE	Sweden	2025	46.70	1
698	194	Wuhan University	CN	China (Mainland)	2025	46.70	1
699	196	Emory University	US	United States	2025	46.60	1
700	197	Deakin University	AU	Australia	2025	46.40	1
701	198	Universidad AutÃ³noma de Madri	ES	Spain	2025	46.30	1
702	198	University of Calgary	CA	Canada	2025	46.30	1
703	200	Arizona State University	US	United States	2025	46.20	1
704	200	King Saud University	SA	Saudi Arabia	2025	46.20	1
705	332	American University of Sharjah	AE	United Arab Emirates	2025	33.60	1
706	203	UniversitÃ© catholique de Louvain (UCLouvain	BE	Belgium	2025	46.00	1
707	203	University of Minnesota Twin Cities	US	United States	2025	46.00	1
708	205	Ecole des Ponts ParisTech	FR	France	2025	45.80	1
709	206	Queen's University Belfast	UK	United Kingdom	2025	45.70	1
710	206	Universitas Indonesia	ID	Indonesia	2025	45.70	1
711	208	The Ohio State University	US	United States	2025	45.60	1
712	209	Tel Aviv University	IL	Israel	2025	45.20	1
713	210	National Tsing Hua University	TW	Taiwan	2025	45.10	1
714	211	Indian Institute of Science	IN	India	2025	45.00	1
715	212	Albert-Ludwigs-Universitaet Freiburg	DE	Germany	2025	44.80	1
716	213	Queensland University of Technology (QUT)	AU	Australia	2025	44.70	1
717	214	University of Otago	NZ	New Zealand	2025	44.40	1
718	215	National Cheng Kung University (NCKU)	TW	Taiwan	2025	44.20	1
719	215	University of Florida	US	United States	2025	44.20	1
720	217	La Trobe University	AU	Australia	2025	44.10	1
721	218	University of Maryland, College Park	US	United States	2025	44.00	1
722	219	National Yang Ming Chiao Tung University	TW	Taiwan	2025	43.90	1
723	219	Universidad Nacional de Colombia	CO	Colombia	2025	43.90	1
724	221	Vrije Universiteit Amsterdam	NL	Netherlands	2025	43.80	1
725	222	Eberhard Karls UniversitÃ¤t TÃ¼bing	DE	Germany	2025	43.70	1
726	222	Indian Institute of Technology Kharagpur (IIT-KGP)	IN	India	2025	43.70	1
727	224	Friedrich-Alexander-UniversitÃ¤t Erlangen-NÃ¼rnbe	DE	Germany	2025	43.60	1
728	224	Loughborough University	UK	United Kingdom	2025	43.60	1
729	224	University of Lausanne	CH	Switzerland	2025	43.60	1
730	227	Indian Institute of Technology Madras (IITM)	IN	India	2025	43.50	1
731	227	Rheinische Friedrich-Wilhelms-UniversitÃ¤t Bon	DE	Germany	2025	43.50	1
732	229	Chulalongkorn University	TH	Thailand	2025	43.40	1
733	230	Maastricht University 	NL	Netherlands	2025	43.00	1
734	230	Universite libre de Bruxelles	BE	Belgium	2025	43.00	1
735	232	Universidade Estadual de Campinas (Unicamp)	BR	Brazil	2025	42.90	1
736	233	University of Twente	NL	Netherlands	2025	42.70	1
737	234	Technische UniversitÃ¤t Dresde	DE	Germany	2025	42.60	1
738	235	University of Waikato	NZ	New Zealand	2025	42.50	1
739	236	UniversitÃ  di Pado	IT	Italy	2025	42.30	1
740	236	University of Aberdeen	UK	United Kingdom	2025	42.30	1
741	236	University of Rochester	US	United States	2025	42.30	1
742	239	Gadjah Mada University	ID	Indonesia	2025	41.80	1
743	239	Massey University	NZ	New Zealand	2025	41.80	1
744	241	Politecnico di Torino	IT	Italy	2025	41.70	1
745	241	Technical University of Darmstadt	DE	Germany	2025	41.70	1
746	243	Dartmouth College	US	United States	2025	41.30	1
747	244	Victoria University of Wellington	NZ	New Zealand	2025	41.20	1
748	245	University of Macau	MO	Macau SAR	2025	41.10	1
749	246	Charles University	CZ	Czech Republic	2025	41.00	1
750	246	University of Sussex	UK	United Kingdom	2025	41.00	1
751	248	Vanderbilt University	US	United States	2025	40.80	1
752	249	University of Navarra	ES	Spain	2025	40.70	1
753	250	American University of Beirut (AUB)	LB	Lebanon	2025	40.60	1
754	251	Taylor's University	MY	Malaysia	2025	40.50	1
755	252	Harbin Institute of Technology	CN	China (Mainland)	2025	40.30	1
756	252	Hong Kong Baptist University	HK	Hong Kong SAR	2025	40.30	1
757	252	University of GÃ¶ttinge	DE	Germany	2025	40.30	1
758	255	Griffith University	AU	Australia	2025	40.10	1
759	256	Bandung Institute of Technology (ITB)	ID	Indonesia	2025	39.90	1
760	256	Heriot-Watt University	UK	United Kingdom	2025	39.90	1
761	258	University of Warsaw 	PL	Poland	2025	39.80	1
762	259	Case Western Reserve University	US	United States	2025	39.70	1
763	260	University of Lisbon 	PT	Portugal	2025	39.60	1
764	523	Canadian University Dubai	AE	United Arab Emirates	2025	23.50	1
765	261	University of Canterbury | Te Whare Wananga o Waitaha	NZ	New Zealand	2025	39.40	1
766	263	Indian Institute of Technology Kanpur (IITK)	IN	India	2025	39.30	1
767	264	Norwegian University of Science And Technology	NO	Norway	2025	39.10	1
768	265	UCSI University	MY	Malaysia	2025	38.80	1
769	265	Universitat Pompeu Fabra (Barcelona)	ES	Spain	2025	38.80	1
770	267	University of Antwerp	BE	Belgium	2025	38.70	1
771	267	University of Witwatersrand	ZA	South Africa	2025	38.70	1
772	269	Tianjin University	CN	China (Mainland)	2025	38.60	1
773	269	Universiti Teknologi PETRONAS (UTP)	MY	Malaysia	2025	38.60	1
774	271	Beijing Normal University 	CN	China (Mainland)	2025	38.50	1
775	272	Radboud University 	NL	Netherlands	2025	38.40	1
776	273	University College Cork	IE	Ireland	2025	38.30	1
777	273	University of Galway	IE	Ireland	2025	38.30	1
778	275	Dalhousie University	CA	Canada	2025	38.20	1
779	275	University of Massachusetts Amherst	US	United States	2025	38.20	1
780	275	University of Pittsburgh	US	United States	2025	38.20	1
781	278	University of Porto	PT	Portugal	2025	38.10	1
782	278	Vrije Universiteit Brussel (VUB)	BE	Belgium	2025	38.10	1
783	280	Ulsan National Institute of Science and Technology (UNIST)	KR	South Korea	2025	38.00	1
784	281	The Hebrew University of Jerusalem	IL	Israel	2025	37.90	1
785	281	University of Strathclyde	UK	United Kingdom	2025	37.90	1
786	283	UniversitÃ© Paris 1 PanthÃ©on-Sorbonn	FR	France	2025	37.50	1
787	284	Southern University of Science and Technology	CN	China (Mainland)	2025	37.30	1
788	285	Middle East Technical University	TR	Turkey	2025	37.20	1
789	285	Universidad Carlos III de Madrid (UC3M)	ES	Spain	2025	37.20	1
790	285	University of Cologne	DE	Germany	2025	37.20	1
791	285	University of Leicester	UK	United Kingdom	2025	37.20	1
792	285	University of Milan	IT	Italy	2025	37.20	1
793	285	University of Surrey	UK	United Kingdom	2025	37.20	1
794	291	Swinburne University of Technology	AU	Australia	2025	37.10	1
795	291	University of Bergen	NO	Norway	2025	37.10	1
796	293	The University of Arizona	US	United States	2025	37.00	1
797	293	University of Tasmania	AU	Australia	2025	37.00	1
798	295	Xiâ€™an Jiaotong Universi	CN	China (Mainland)	2025	36.90	1
799	296	Stellenbosch University	ZA	South Africa	2025	36.70	1
800	297	University of Virginia	US	United States	2025	36.60	1
801	298	Bauman Moscow State Technical University	RU	Russia	2025	36.50	1
802	298	Swansea University	UK	United Kingdom	2025	36.50	1
803	300	Huazhong University of Science and Technology	CN	China (Mainland)	2025	36.40	1
804	301	Georgetown University	US	United States	2025	36.30	1
805	302	Beijing Institute of Technology	CN	China (Mainland)	2025	35.90	1
806	302	UniversitÃ© Paris Cit	FR	France	2025	35.90	1
807	304	LinkÃ¶ping Universit	SE	Sweden	2025	35.80	1
808	304	Universidade Federal do Rio de Janeiro	BR	Brazil	2025	35.80	1
809	306	Aalborg University	DK	Denmark	2025	35.70	1
810	307	University of California, Irvine	US	United States	2025	35.50	1
811	308	Airlangga University	ID	Indonesia	2025	35.30	1
812	309	Goethe-University Frankfurt am Main	DE	Germany	2025	35.20	1
813	309	UniversitÃ¤t Innsbruc	AT	Austria	2025	35.20	1
814	311	North Carolina State University	US	United States	2025	35.10	1
815	312	Jagiellonian University	PL	Poland	2025	35.00	1
816	312	University of Johannesburg	ZA	South Africa	2025	35.00	1
817	314	UniversitÃ¤t Stuttgar	DE	Germany	2025	34.90	1
818	315	Quaid-i-Azam University	PK	Pakistan	2025	34.80	1
819	316	RUDN University	RU	Russia	2025	34.70	1
820	316	Shandong University	CN	China (Mainland)	2025	34.70	1
821	316	University of Notre Dame	US	United States	2025	34.70	1
822	319	Simon Fraser University	CA	Canada	2025	34.60	1
823	320	University of Colorado Boulder	US	United States	2025	34.40	1
824	321	L.N. Gumilyov Eurasian National University (ENU)	KZ	Kazakhstan	2025	34.20	1
825	321	National Technical University of Athens	GR	Greece	2025	34.20	1
826	321	Universidad PolitÃ©cnica de Madrid (UPM	ES	Spain	2025	34.20	1
827	324	University of Miami	US	United States	2025	34.10	1
828	324	University of Southern Denmark (SDU)	DK	Denmark	2025	34.10	1
829	326	Daegu Gyeongbuk Institute of Science and Technology (DGIST)	KR	South Korea	2025	34.00	1
830	326	Istanbul Technical University	TR	Turkey	2025	34.00	1
831	328	Kyung Hee University	KR	South Korea	2025	33.80	1
832	328	Rutgers Universityâ€“New Brunswi	US	United States	2025	33.80	1
833	328	University of Delhi	IN	India	2025	33.80	1
834	331	Sun Yat-sen University	CN	China (Mainland)	2025	33.70	1
835	501	Abu Dhabi University	AE	United Arab Emirates	2025	24.10	1
836	332	University of East Anglia (UEA)	UK	United Kingdom	2025	33.60	1
837	334	UniversitÃ© Grenoble Alpe	FR	France	2025	33.50	1
838	335	Indian Institute of Technology Roorkee (IITR)	IN	India	2025	33.40	1
839	336	Flinders University	AU	Australia	2025	33.30	1
840	336	Lappeenranta-Lahti University of Technology LUT	FI	Finland	2025	33.30	1
841	336	Sichuan University	CN	China (Mainland)	2025	33.30	1
842	336	University of the Philippines	PH	Philippines	2025	33.30	1
843	340	University of Saskatchewan	CA	Canada	2025	33.20	1
844	340	University of South Australia	AU	Australia	2025	33.20	1
845	342	Brunel University London	UK	United Kingdom	2025	33.00	1
846	342	Sharif University of Technology	IR	Iran, Islamic Republic of	2025	33.00	1
847	344	Indian Institute of Technology Guwahati (IITG)	IN	India	2025	32.90	1
848	344	Tufts University	US	United States	2025	32.90	1
849	344	University of Oulu	FI	Finland	2025	32.90	1
850	347	Tilburg University	NL	Netherlands	2025	32.80	1
851	347	University of Naples - Federico II	IT	Italy	2025	32.80	1
852	349	University of Victoria (UVic)	CA	Canada	2025	32.60	1
853	350	Cairo University	EG	Egypt	2025	32.50	1
854	350	Sciences Po 	FR	France	2025	32.50	1
855	352	City, University of London	UK	United Kingdom	2025	32.40	1
856	353	National University of Sciences And Technology (NUST) Islamabad	PK	Pakistan	2025	32.30	1
857	354	University of Pretoria	ZA	South Africa	2025	32.20	1
858	355	Indiana University Bloomington	US	United States	2025	32.10	1
859	355	University of Coimbra	PT	Portugal	2025	32.10	1
860	355	University of Luxembourg	LU	Luxembourg	2025	32.10	1
861	358	University of Tartu	EE	Estonia	2025	32.00	1
862	359	Gwangju Institute of Science and Technology (GIST)	KR	South Korea	2025	31.90	1
863	359	Pontificia Universidad CatÃ³lica del Per	PE	Peru	2025	31.90	1
864	359	University of Aveiro	PT	Portugal	2025	31.90	1
865	362	Sultan Qaboos University	OM	Oman	2025	31.70	1
866	362	Xiamen University	CN	China (Mainland)	2025	31.70	1
867	362	York University	CA	Canada	2025	31.70	1
868	365	Saint Petersburg State University	RU	Russia	2025	31.60	1
869	365	University of Illinois at Chicago (UIC)	US	United States	2025	31.60	1
870	367	WestfÃ¤lische Wilhelms-UniversitÃ¤t MÃ¼nst	DE	Germany	2025	31.50	1
871	368	Mahidol University	TH	Thailand	2025	31.40	1
872	368	University of Jordan	JO	Jordan	2025	31.40	1
873	368	University of Tehran	IR	Iran, Islamic Republic of	2025	31.40	1
874	371	George Washington University	US	United States	2025	31.30	1
875	371	Lincoln University 	NZ	New Zealand	2025	31.30	1
876	371	Universitat PolitÃ¨cnica de Catalunya Â· BarcelonaTech (UP	ES	Spain	2025	31.30	1
877	371	University of Turin	IT	Italy	2025	31.30	1
878	375	University of Florence	IT	Italy	2025	31.20	1
879	375	University of Turku	FI	Finland	2025	31.20	1
880	377	Nankai University	CN	China (Mainland)	2025	31.10	1
881	377	Pontificia Universidad Javeriana	CO	Colombia	2025	31.10	1
882	377	University of Tsukuba	JP	Japan	2025	31.10	1
883	380	Technische UniversitÃ¤t Bergakademie Freiber	DE	Germany	2025	30.80	1
884	380	University of Kent	UK	United Kingdom	2025	30.80	1
885	382	University of Pisa	IT	Italy	2025	30.70	1
886	383	Anna University	IN	India	2025	30.60	1
887	384	 Western Sydney University	AU	Australia	2025	30.50	1
888	385	South China University of Technology	CN	China (Mainland)	2025	30.40	1
889	385	Universiti Brunei Darussalam (UBD)	BN	Brunei	2025	30.40	1
890	387	Belarusian State University	BY	Belarus	2025	30.30	1
891	388	Universidade Nova de Lisboa	PT	Portugal	2025	30.20	1
892	389	UniversitÃ  Vita-Salute San Raffael	IT	Italy	2025	30.10	1
893	389	University of Cyprus (UCY)	CY	Cyprus	2025	30.10	1
894	389	Virginia Polytechnic Institute and State University	US	United States	2025	30.10	1
895	392	National Taiwan University of Science and Technology (Taiwan Tech)	TW	Taiwan	2025	30.00	1
896	393	National and Kapodistrian University of Athens	GR	Greece	2025	29.90	1
897	393	University of California, Santa Cruz	US	United States	2025	29.90	1
898	393	University of Rome "Tor Vergata"	IT	Italy	2025	29.90	1
899	396	Northeastern University	US	United States	2025	29.70	1
900	396	Ruhr-UniversitÃ¤t Bochu	DE	Germany	2025	29.70	1
901	396	Sejong University 	KR	South Korea	2025	29.70	1
902	396	UniversitÃ© de LiÃ¨	BE	Belgium	2025	29.70	1
903	396	University of Southern Queensland 	AU	Australia	2025	29.70	1
904	401	Kazan (Volga region) Federal University	RU	Russia	2025	29.60	1
905	401	KoÃ§ Universit	TR	Turkey	2025	29.60	1
906	403	Amirkabir University of Technology	IR	Iran, Islamic Republic of	2025	29.50	1
907	403	University of Canberra 	AU	Australia	2025	29.50	1
908	405	Institut National des Sciences AppliquÃ©es de Lyon (INSA	FR	France	2025	29.30	1
909	405	Satbayev University	KZ	Kazakhstan	2025	29.30	1
910	405	USI - UniversitÃ  della Svizzera italian	CH	Switzerland	2025	29.30	1
911	408	Birkbeck, University of London	UK	United Kingdom	2025	29.10	1
912	408	Masaryk University	CZ	Czech Republic	2025	29.10	1
913	410	HSE University	RU	Russia	2025	29.00	1
914	410	The American University in Cairo	EG	Egypt	2025	29.00	1
915	412	Auckland University of Technology (AUT)	NZ	New Zealand	2025	28.90	1
916	413	Graz University of Technology	AT	Austria	2025	28.80	1
917	413	Yeshiva University	US	United States	2025	28.80	1
918	415	Concordia University	CA	Canada	2025	28.70	1
919	416	Oxford Brookes University	UK	United Kingdom	2025	28.60	1
920	416	Technion - Israel Institute of Technology	IL	Israel	2025	28.60	1
921	418	 University of Dundee	UK	United Kingdom	2025	28.50	1
922	418	BogaziÃ§i Universit	TR	Turkey	2025	28.50	1
923	420	Czech Technical University in Prague	CZ	Czech Republic	2025	28.40	1
924	421	Dublin City University	IE	Ireland	2025	28.30	1
925	421	University of Limerick	IE	Ireland	2025	28.30	1
926	423	Aston University	UK	United Kingdom	2025	28.10	1
927	423	UniversitÃ© Lava	CA	Canada	2025	28.10	1
928	425	National Taipei University of Technology	TW	Taiwan	2025	28.00	1
929	426	IPB University (a.k.a. Bogor Agricultural University)	ID	Indonesia	2025	27.90	1
930	426	Leibniz University Hannover	DE	Germany	2025	27.90	1
931	428	Julius-Maximilians-UniversitÃ¤t WÃ¼rzbu	DE	Germany	2025	27.80	1
932	428	Southeast University	CN	China (Mainland)	2025	27.80	1
933	430	University of Science and Technology Beijing	CN	China (Mainland)	2025	27.70	1
934	431	Central South University	CN	China (Mainland)	2025	27.60	1
935	431	Tomsk State University	RU	Russia	2025	27.60	1
936	431	University of Granada	ES	Spain	2025	27.60	1
937	477	Ajman University	AE	United Arab Emirates	2025	25.10	1
938	435	IE University	ES	Spain	2025	27.40	1
939	436	Iran University of Science and Technology	IR	Iran, Islamic Republic of	2025	27.20	1
940	436	Murdoch University	AU	Australia	2025	27.20	1
941	436	Universitat PolitÃ¨cnica de ValÃ¨nc	ES	Spain	2025	27.20	1
942	439	Vilnius University 	LT	Lithuania	2025	27.10	1
943	440	Singapore University of Technology and Design	SG	Singapore	2025	27.00	1
944	440	UniversitÃ  degli Studi di Pavi	IT	Italy	2025	27.00	1
945	442	Colorado State University	US	United States	2025	26.80	1
946	442	Novosibirsk State University	RU	Russia	2025	26.80	1
947	442	UniversitÃ  Cattolica del Sacro Cuo	IT	Italy	2025	26.80	1
948	445	James Cook University	AU	Australia	2025	26.70	1
949	445	Justus-Liebig-University Giessen	DE	Germany	2025	26.70	1
950	445	Universitat de Valencia	ES	Spain	2025	26.70	1
951	448	Dalian University of Technology	CN	China (Mainland)	2025	26.60	1
952	448	Hunan University 	CN	China (Mainland)	2025	26.60	1
953	448	UniversitÃ© de Montpellie	FR	France	2025	26.60	1
954	451	University of Electronic Science and Technology of China	CN	China (Mainland)	2025	26.50	1
955	452	Beihang University (former BUAA)	CN	China (Mainland)	2025	26.40	1
956	452	National Taiwan Normal University	TW	Taiwan	2025	26.40	1
957	452	University of Kansas	US	United States	2025	26.40	1
958	452	University of Stirling	UK	United Kingdom	2025	26.40	1
959	456	Moscow Institute of Physics and Technology (MIPT / Moscow Phystech)	RU	Russia	2025	26.30	1
960	456	Umea University	SE	Sweden	2025	26.30	1
961	456	UniversitÃ© de Strasbour	FR	France	2025	26.30	1
962	456	University of Guelph	CA	Canada	2025	26.30	1
963	460	Stony Brook University, State University of New York	US	United States	2025	26.20	1
964	461	Universidad de Santiago de Chile (USACH)	CL	Chile	2025	26.10	1
965	462	Tampere University	FI	Finland	2025	26.00	1
966	462	Universidad de Sevilla	ES	Spain	2025	26.00	1
967	464	Macau University of Science and Technology	MO	Macau SAR	2025	25.90	1
968	465	Kobe University	JP	Japan	2025	25.80	1
969	466	UniversitÃ¤t Konstan	DE	Germany	2025	25.70	1
970	466	Universitat Ramon Llull	ES	Spain	2025	25.70	1
971	466	University at Buffalo SUNY	US	United States	2025	25.70	1
972	466	Washington State University	US	United States	2025	25.70	1
973	470	Iowa State University	US	United States	2025	25.60	1
974	471	Ben-Gurion University of The Negev	IL	Israel	2025	25.50	1
975	472	Essex, University of	UK	United Kingdom	2025	25.30	1
976	472	Johannes Kepler University Linz	AT	Austria	2025	25.30	1
977	474	Bangor University	UK	United Kingdom	2025	25.20	1
978	474	Hiroshima University	JP	Japan	2025	25.20	1
979	474	UniversitÃ¤t Potsda	DE	Germany	2025	25.20	1
980	434	University of Sharjah	AE	United Arab Emirates	2025	27.50	1
981	477	Bilkent University	TR	Turkey	2025	25.10	1
982	477	Indian Institute of Technology Indore (IIT Indore)	IN	India	2025	25.10	1
983	477	Royal Holloway University of London	UK	United Kingdom	2025	25.10	1
984	481	Aix-Marseille University	FR	France	2025	25.00	1
985	481	Pontificia Universidad CatÃ³lica Argentin	AR	Argentina	2025	25.00	1
986	481	The University of Tennessee, Knoxville	US	United States	2025	25.00	1
987	484	China Agricultural University 	CN	China (Mainland)	2025	24.90	1
988	485	American University of Ras Al Khaimah ( AURAK )	AE	United Arab Emirates	2025	24.80	1
989	485	National Sun Yat-sen University	TW	Taiwan	2025	24.80	1
990	487	UniversitÃ¤t Mannhei	DE	Germany	2025	24.70	1
991	488	University of Hawai?i at Manoa	US	United States	2025	24.60	1
992	489	Chongqing University	CN	China (Mainland)	2025	24.50	1
993	489	Chung-Ang University (CAU)	KR	South Korea	2025	24.50	1
994	489	Isfahan University of Technology	IR	Iran, Islamic Republic of	2025	24.50	1
995	489	Shanghai University	CN	China (Mainland)	2025	24.50	1
996	489	UNESP	BR	Brazil	2025	24.50	1
997	489	University of JyvÃ¤skyl	FI	Finland	2025	24.50	1
998	495	Central Queensland University (CQUniversity Australia)	AU	Australia	2025	24.40	1
999	495	Duy Tan University	VN	Vietnam	2025	24.40	1
1000	497	Jilin University	CN	China (Mainland)	2025	24.20	1
1001	497	National Research Nuclear University MEPhI (Moscow Engineering Physics Institute)	RU	Russia	2025	24.20	1
1002	497	Universidad de Costa Rica	CR	Costa Rica	2025	24.20	1
1003	497	University of California, Riverside	US	United States	2025	24.20	1
\.


--
-- Data for Name: user_consents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_consents (id, user_id, role, purpose_code, notice_version, is_granted, source, ip_address, user_agent, created_at, updated_at) FROM stdin;
8	150	6	accuracy	1.0	t	profile_update	::1	node	2026-12-18 13:20:37	2026-12-18 13:20:37
9	150	6	privacy_notice	1.0	t	profile_update	::1	node	2026-12-18 13:20:37	2026-12-18 13:20:37
10	150	6	public_directory	1.0	t	profile_update	::1	node	2026-12-18 13:20:37	2026-12-18 13:20:37
11	160	5	terms	1.0	t	registration	::1	node	2026-12-21 12:35:18	2026-12-21 12:35:18
12	160	5	privacy_notice	1.0	t	registration	::1	node	2026-12-21 12:35:18	2026-12-21 12:35:18
13	160	5	accuracy	1.0	t	registration	::1	node	2026-12-21 12:35:18	2026-12-21 12:35:18
14	160	5	public_directory	1.0	f	registration	::1	node	2026-12-21 12:35:18	2026-12-21 12:35:18
15	103	7	accuracy	1.0	t	profile_update	10.18.97.186	node	2026-12-23 12:26:45	2026-12-23 12:26:45
16	103	7	privacy_notice	1.0	t	profile_update	10.18.97.186	node	2026-12-23 12:26:45	2026-12-23 12:26:45
17	103	7	authorisation	1.0	t	profile_update	10.18.97.186	node	2026-12-23 12:26:45	2026-12-23 12:26:45
18	103	7	public_directory	1.0	f	profile_update	10.18.97.186	node	2026-12-23 12:26:45	2026-12-23 12:26:45
19	145	5	public_directory	1.0	f	privacy_settings	::1	node	2026-12-23 12:49:28	2026-12-23 12:49:28
20	145	5	public_directory	1.0	t	privacy_settings	::1	node	2026-12-23 12:49:37	2026-12-23 12:49:37
22	145	5	public_directory	1.0	f	privacy_settings	::1	node	2026-12-23 18:20:50	2026-12-23 18:20:50
23	145	5	public_directory	1.0	t	privacy_settings	::1	node	2026-12-23 18:20:53	2026-12-23 18:20:53
24	145	5	accuracy	1.0	t	profile_update	::1	node	2026-12-24 16:02:35	2026-12-24 16:02:35
25	145	5	privacy_notice	1.0	t	profile_update	::1	node	2026-12-24 16:02:35	2026-12-24 16:02:35
\.


--
-- Data for Name: user_notifications; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_notifications (id, user_id, title, body, url, read_at, created_at, updated_at) FROM stdin;
45	102	New opportunity: Folk Evening for Hotal Gests	APR Grand Hotel is looking for artists like you. Event on 26 Nov 2026 â€“ 30 Nov 2026.	/opportunities/view?id=16	\N	2026-11-25 11:49:47	2026-11-25 11:49:47
46	114	Abc Xyz â€“ Interested: Folk Evening for Hotal Gests	\N	/requirements/view?id=16	2026-11-25 12:14:27	2026-11-25 11:52:34	2026-11-25 11:52:34
47	102	Engagement request: Folk Evening for Hotal Gests	APR Grand Hotel has invited you to perform on 26 Nov 2026 â€“ 30 Nov 2026. Please accept or decline.	/opportunities/view?id=16	\N	2026-11-25 12:14:56	2026-11-25 12:14:56
48	103	Engagement request: Folk Evening for Hotal Gests	APR Grand Hotel has invited you to perform on 26 Nov 2026 â€“ 30 Nov 2026. Please accept or decline.	/opportunities/view?id=16	\N	2026-11-25 12:14:56	2026-11-25 12:14:56
50	122	New opportunity: Testing Opportunity	APR Grand Hotel is looking for artists like you. Event on 28 Nov 2026 â€“ 29 Nov 2026.	/opportunities/view?id=17	\N	2026-11-27 11:07:01	2026-11-27 11:07:01
51	102	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:08:31	2026-11-27 11:08:31
52	103	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:08:31	2026-11-27 11:08:31
53	115	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:08:31	2026-11-27 11:08:31
54	122	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:08:31	2026-11-27 11:08:31
55	102	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:09:45	2026-11-27 11:09:45
56	103	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:09:45	2026-11-27 11:09:45
57	115	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:09:45	2026-11-27 11:09:45
58	122	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 â€“ 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-27 11:09:45	2026-11-27 11:09:45
67	115	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 – 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-28 21:07:19	2026-11-28 21:07:19
68	122	Engagement request: Testing Opportunity	APR Grand Hotel has invited you to perform on 28 Nov 2026 – 29 Nov 2026. Please accept or decline.	/opportunities/view?id=17	\N	2026-11-28 21:07:19	2026-11-28 21:07:19
69	140	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-11-29 17:51:30	2026-11-29 17:51:30
70	141	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-11-29 18:57:45	2026-11-29 18:57:45
71	122	New opportunity: Event Demo Title	APR Grand Hotel is looking for artists like you. Event on 01 Dec 2026 – 04 Dec 2026.	/opportunities/view?id=22	\N	2026-11-29 19:37:10	2026-11-29 19:37:10
90	92	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-11-30 17:25:40	2026-11-30 17:25:40
91	142	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-11-30 17:49:20	2026-11-30 17:49:20
49	114	Abc Xyz â€“ Accepted: Folk Evening for Hotal Gests	\N	/requirements/view?id=16	2026-12-01 14:34:13	2026-11-26 15:44:16	2026-11-26 15:44:16
93	102	New opportunity: Testing Opportunity Title	APR Grand Hotel is looking for artists like you. Event on 10 Dec 2026 – 12 Dec 2026.	/opportunities/view?id=23	\N	2026-12-02 16:09:46	2026-12-02 16:09:46
94	142	New opportunity: Testing Opportunity Title	APR Grand Hotel is looking for artists like you. Event on 10 Dec 2026 – 12 Dec 2026.	/opportunities/view?id=23	\N	2026-12-02 16:09:46	2026-12-02 16:09:46
98	145	You are invited for a performance	Online performance on 4 December 2026, 04:15 PM IST. Link: https://developers.facebook.com/docs/graph-api	/application	\N	2026-12-04 16:11:56	2026-12-04 16:11:56
99	145	Your performance has been rescheduled	Online performance on 4 December 2026, 04:14 PM IST. Link: https://developers.facebook.com/docs/graph-api	/application	\N	2026-12-04 16:13:42	2026-12-04 16:13:42
100	145	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-12-04 16:14:58	2026-12-04 16:14:58
116	146	You are invited for a performance	Online performance on 8 December 2026, 12:16 PM IST. Link: https://support.microsoft.com/en-us/teams/personal/meetings-calls/create-a-meeting-in-microsoft-teams-personal	/application	2026-12-08 15:14:36	2026-12-08 12:15:36	2026-12-08 12:15:36
117	146	Your performance has been cancelled	The online performance on 8 December 2026, 12:16 PM IST was cancelled. Reason: canceled	/application	\N	2026-12-10 11:38:35	2026-12-10 11:38:35
122	141	Engagement request: Dwarka Event Nights 2	APR Grand Hotel has invited you to perform on 18 Dec 2026. Please accept or decline.	/opportunities/view?id=25	\N	2026-12-10 14:56:29	2026-12-10 14:56:29
123	140	Engagement request: Dwarka Event Nights 2	APR Grand Hotel has invited you to perform on 18 Dec 2026. Please accept or decline.	/opportunities/view?id=25	\N	2026-12-10 14:56:29	2026-12-10 14:56:29
124	122	Engagement request: Dwarka Event Nights 2	APR Grand Hotel has invited you to perform on 18 Dec 2026. Please accept or decline.	/opportunities/view?id=25	\N	2026-12-10 14:56:29	2026-12-10 14:56:29
125	102	Performance completed: Dance party for Annual Day	No feedback was given within 3 days of the event, so the performance was marked completed.	/engagement-history	\N	2026-12-10 14:57:08	2026-12-10 14:57:08
135	141	Booking confirmed: Dwarka Event Nights 2	Your performance on 18 Dec 2026 at Dwarka Event Nights 2 is confirmed.	/performances	\N	2026-12-10 15:01:43	2026-12-10 15:01:43
136	148	You are invited for a performance	Physical performance on 14 December 2026, 04:56 PM IST. Venue: Demo Centre 1\nNOIDA, Gautam Buddha Nagar, Uttar Pradesh	/application	\N	2026-12-14 16:55:47	2026-12-14 16:55:47
137	148	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-12-14 16:56:35	2026-12-14 16:56:35
138	147	You are invited for a performance	Physical performance on 14 December 2026, 04:58 PM IST. Venue: Demo Centre 2\nAzamgarh, Uttar Pradesh	/application	\N	2026-12-14 16:57:14	2026-12-14 16:57:14
92	114	Your organisation is now a Verified Engagement Partner	Artists see the verified badge on your opportunities.	\N	2026-12-16 17:30:51	2026-12-01 14:57:41	2026-12-01 14:57:41
139	147	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-12-14 16:59:22	2026-12-14 16:59:22
140	150	You are invited for a performance	Physical performance on 14 December 2026, 05:07 PM IST. Venue: Demo Centre 1\nNOIDA, Gautam Buddha Nagar, Uttar Pradesh	/application	\N	2026-12-14 17:06:10	2026-12-14 17:06:10
141	150	Your registration has been approved	Your artist profile is now approved and listed on Opportunity Hub.	/application	\N	2026-12-14 17:08:19	2026-12-14 17:08:19
142	145	Engagement request: Dwarka Event Nights 2	APR Grand Hotel has invited you to perform on 16 Dec 2026. Please accept or decline.	/opportunities/view?id=25	\N	2026-12-16 14:07:52	2026-12-16 14:07:52
144	145	Booking confirmed: Dwarka Event Nights 2	Your performance on 16 Dec 2026 at Dwarka Event Nights 2 is confirmed.	/performances	\N	2026-12-16 14:08:41	2026-12-16 14:08:41
208	141	Feedback on your performance: Dwarka Event Nights 2	The organiser confirmed your performance and rated it 5/5.	/engagement-history	\N	2026-12-16 17:23:08	2026-12-16 17:23:08
209	141	Feedback on your performance: Dwarka Event Nights 2	The organiser confirmed your performance and rated it 5/5.	/engagement-history	\N	2026-12-16 17:24:57	2026-12-16 17:24:57
143	114	Ajay Singh (Ajay) – Accepted: Dwarka Event Nights 2	\N	/requirements/view?id=25	2026-12-16 17:30:22	2026-12-16 14:08:18	2026-12-16 14:08:18
134	114	Harish Kumar Sharma (Harish Sharma) – Accepted: Dwarka Event Nights 2	I will be available there	/requirements/view?id=25	2026-12-16 17:30:38	2026-12-10 15:00:04	2026-12-10 15:00:04
240	145	Your account has been suspended	Your account has been suspended. Reason: sdfsdf	/dashboard	\N	2026-12-18 14:58:11	2026-12-18 14:58:11
241	145	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-18 15:00:01	2026-12-18 15:00:01
242	141	Your account has been revoked	Your account has been revoked. Reason: Revoke testing	/dashboard	\N	2026-12-18 15:02:02	2026-12-18 15:02:02
243	141	Your account has been restored	Your account has been restored. You can use your account again.	/dashboard	\N	2026-12-18 15:02:44	2026-12-18 15:02:44
254	114	Your account has been suspended	Your account has been suspended. Reason: Testing	/dashboard	\N	2026-12-18 16:56:53	2026-12-18 16:56:53
255	114	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-18 16:57:14	2026-12-18 16:57:14
260	145	Performance completed: Dwarka Event Nights 2	No feedback was given within 3 days of the event, so the performance was marked completed.	/engagement-history	\N	2026-12-23 12:24:05	2026-12-23 12:24:05
261	114	Artist feedback: Dwarka Event Nights 2	Ajay Singh (Ajay) confirmed the performance and rated the event 4/5.	/requirements/view?id=25	\N	2026-12-23 12:53:00	2026-12-23 12:53:00
262	1	DPDP account deletion / erasure request #10	Ajay Singh (OH-AI-00074) has requested account deletion / erasure. Please process it within the statutory time limit.	/data-requests?id=10	\N	2026-12-23 12:55:32	2026-12-23 12:55:32
263	2	DPDP account deletion / erasure request #10	Ajay Singh (OH-AI-00074) has requested account deletion / erasure. Please process it within the statutory time limit.	/data-requests?id=10	\N	2026-12-23 12:55:32	2026-12-23 12:55:32
264	128	DPDP account deletion / erasure request #10	Ajay Singh (OH-AI-00074) has requested account deletion / erasure. Please process it within the statutory time limit.	/data-requests?id=10	\N	2026-12-23 12:55:32	2026-12-23 12:55:32
265	145	Your account deletion / erasure request was received	Request #10 has been sent to the officer responsible for your account. You will be informed of the outcome.	/privacy-settings	\N	2026-12-23 12:55:32	2026-12-23 12:55:32
266	150	Your account has been suspended	Your account has been suspended. Reason: Testing	/dashboard	\N	2026-12-23 18:04:02	2026-12-23 18:04:02
267	150	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-23 18:08:51	2026-12-23 18:08:51
268	150	Your account has been suspended	Your account has been suspended. Reason: adsds	/dashboard	\N	2026-12-23 18:09:07	2026-12-23 18:09:07
269	150	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-23 18:11:18	2026-12-23 18:11:18
270	150	Your account has been suspended	Your account has been suspended. Reason: sdfsd	/dashboard	\N	2026-12-23 18:11:45	2026-12-23 18:11:45
271	150	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-23 18:11:52	2026-12-23 18:11:52
272	150	Your account has been suspended	Your account has been suspended. Reason: gh	/dashboard	\N	2026-12-23 18:16:50	2026-12-23 18:16:50
273	150	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-23 18:17:27	2026-12-23 18:17:27
274	145	Your account has been suspended	Your account has been suspended. Reason: Suspend Testing	/dashboard	\N	2026-12-23 18:18:32	2026-12-23 18:18:32
275	145	Your account has been reinstated	Your suspension has been lifted. You can use your account again.	/dashboard	\N	2026-12-24 16:02:15	2026-12-24 16:02:15
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (id, regno, role_id, country_id, region_id, city, full_name, email, mobile, gender, dob, designation, address, pincode, password, email_verified_at, mobile_verified_at, active, verified_status, last_login_at, created_by, updated_by, created_at, updated_at, father_name, firstname, lastname, state, district, account_name, organisation_type, terms_accepted_at, privacy_accepted_at, policy_version, profile_completed, zcc_id, registration_rejections, resubmit_after, registration_blocked_at, preferred_zcc_id, assigned_zcc_id, owner_user_id, email_hash, phone_hash, account_status, account_status_reason, account_status_until, account_status_at, account_status_by) FROM stdin;
114	OH-EP-00058	11	\N	7	Dwarka	Rajesh Kumar	eyJpdiI6InFHMmdhM2IwMHVNTnlTeUJXaXRsQ0E9PSIsInZhbHVlIjoiOG9KdkRqV3VrMmk3Vkk3cXFRSnR5VkI0TlB1VTFHL0xIRmZtMUdTNkkyND0iLCJtYWMiOiIxMzBlNmFjZjlkZDllMDcxYzVkOTQ0ODIzOGNmY2ZmM2QwOWIyZDc1NzkyMzUyMWQ1YzU5NmQyMGY2YzkwZmZkIiwidGFnIjoiIn0=	eyJpdiI6ImZkZjJ5V0dyRlRhVEJkWVJYMnBhbGc9PSIsInZhbHVlIjoiYXZ2WkV5dVlCT1ZTMVMwblZkSnVYUT09IiwibWFjIjoiYzdmZWM1NDc1Zjc2MGVhYjAyYTE0Mjg0YzliMmM2NThmNTA2MWYxYjU3Mjg0YjFhYzEyY2NhZWY1NDkwNWU0MiIsInRhZyI6IiJ9	\N	\N	Event Manager	eyJpdiI6IkJQUEowaU1oZmd4MUtlZm9NTFdKTWc9PSIsInZhbHVlIjoiVFBDMzVScXJHZkZWbi9NZ3lrcW9KYjRCWkZqTmJ1ZTN3dEk5bHZ6cmZrND0iLCJtYWMiOiJmMmM5ZTAyMjliNmZkYzE1YjlhNGMyYjQ5ZmYyNWZjMjQxN2UwZDcxNWVmYTg4NzNiNTYwODIyOTU3MTcyNDJiIiwidGFnIjoiIn0=	110045	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-25 10:33:36	2026-11-25 10:33:36	1	1	2026-12-29 17:23:36	\N	155	2026-11-25 10:33:36	2026-12-29 17:23:36	\N	Rajesh	Kumar	7	98	APR Grand Hotel	Event Organiser	2026-11-25 10:33:36	2026-11-25 10:33:36	1.0	t	\N	0	\N	\N	\N	\N	\N	714d6554689d9a2254543683360beb532d42c99708eab7d39cbb756db8d76f47	d4a6c9f84613c1915f69f7d4700b22a9ad1a13d2182e93ef6a13443b421d1d34	\N	\N	\N	\N	\N
150	OH-AG-00079	6	104	9	Gunjarpar	Ajay Singh	\N	eyJpdiI6InhCWWhnWWtCMVVLUGxTbXlPR1EvaUE9PSIsInZhbHVlIjoiRXZiWXA1VlkrQ2ZwMlZKWXlHa0hzUT09IiwibWFjIjoiMzU4MTE0NmQzYjA0NzMyZWI5NTdlOTU0OGQxNWNjNWZhMmUzMTM2OTEyMWVkZWMwYzgwZTg4M2ZjNDI3N2U5ZCIsInRhZyI6IiJ9	\N	\N	Manager	eyJpdiI6IjkvYWNXVjNxbzRtdUJ1QmVBTjFIZHc9PSIsInZhbHVlIjoiTHpxYWJ5clhTdjFqT0pMaVVlTmVPT1FrQ21FQ3dQY1plYmNRNjE0a2Npaz0iLCJtYWMiOiJlNDFkNzcxNjM4NzY2YjEwYzlhMDE3M2VkYTYzYjNlYTcyZGUzMmZlOTMzNmVkZDE4OTJiYzk4MjFjMDZmNWU0IiwidGFnIjoiIn0=	276404	$2y$12$zT8pCe4aElVKLUUfEen/9O5etv/VawFkXW.fXpiHxayv.q3z0rwq.	\N	2026-12-04 15:08:48	1	1	2026-12-28 13:02:05	145	128	2026-12-14 17:00:39	2026-12-28 13:02:05	\N	Ajay	Singh	9	140	Ajay Artist Group 1	\N	2026-12-14 17:00:39	2026-12-14 17:00:39	1.0	t	\N	0	\N	\N	\N	\N	145	\N	4014c3066f31db2bb616bccddce525cdec9f8fa856a84c038a1dd5d82e99ad0c	\N	\N	\N	\N	\N
154	OH-CC-00154	12	104	\N	New Delhi	NSD Approver	eyJpdiI6IktKK0kxNTVYOThYSUdLS2JscDkwUFE9PSIsInZhbHVlIjoiR3pzVHlIa0dBSURHRGROSDdWNFZmUTJqeHdyemFTWFhleE1qcHBFMGsxMD0iLCJtYWMiOiIyOTBlNmE1ZjIyNmQwYWI4OWEyYjMyNjgyODhlNmM1MDViNDk1NGRlNWY4M2QzOWU1ODJlMjVkNjQwM2RmMmExIiwidGFnIjoiIn0=	\N	\N	\N	Approving Officer	\N	\N	$2y$12$/hN78riJNh5JRN6n4F3TEeCsuBYwGZz/0B9Ax/Ctu6kIFeIEAx7wa	2026-12-14 18:49:53	\N	1	1	\N	\N	\N	2026-12-14 18:49:53	2026-12-18 16:45:34	\N	NSD	Approver	\N	\N	National School of Drama (NSD)	\N	\N	\N	\N	f	10	0	\N	\N	\N	\N	\N	81df82db40e58729e165274bf0bd6c6b491d9aff2717138a6e1e9775e1b01a17	\N	\N	\N	\N	\N	\N
155	OH-CC-00155	12	104	\N	New Delhi	SNA Approver	eyJpdiI6IjNYMk9SQmo2cHVmT3lkTllUeEk3R3c9PSIsInZhbHVlIjoiSkNlQ0JVWkZaZ2Ivem5ZYW83bjVFcXlaZlhMbWcxcjcvcnJncFg1ZVhpWT0iLCJtYWMiOiJmYTM3ZjNhMjI0ZTJjNWQ1MWNlYzgyYTNhOWU3ZjIwMTA5MzEyOWE4NmNlMzUzMjcyNWNmNDA5MWFkZGNkNTRmIiwidGFnIjoiIn0=	\N	\N	\N	Approving Officer	\N	\N	$2y$12$LE2n4PBpyRUQU2.M2AybEemxF4aXukgaH8NToNEWz383Wfud.8M2y	2026-12-14 18:49:53	\N	1	1	2026-12-18 16:09:15	\N	\N	2026-12-14 18:49:53	2026-12-18 16:45:34	\N	SNA	Approver	\N	\N	Sangeet Natak Akademi (SNA)	\N	\N	\N	\N	f	11	0	\N	\N	\N	\N	\N	aa07c80205c3bef148edad2f1f297d3b881b482ccd2afc3b663d5244d606a309	\N	\N	\N	\N	\N	\N
160	OH-AI-00081	5	104	25	dfgdfg	sdfdg dfgfdgd	eyJpdiI6IkNIalJxMDlxVjh4V3pNRVMrUUNER0E9PSIsInZhbHVlIjoibjlVM1J4UEd2eXVZT2xEMGI1T1F4ZmwwWEp5QTBDaUM3VisxNXY0WHpMbz0iLCJtYWMiOiI5ZTc1YWFkZGI4OGQzOGUzMDM5YjYxZmM0NGMxMjk5MDEzZTcwNWNiZGE3MGVkZDA0MDZjMDEzZmJhNjg1ZjdkIiwidGFnIjoiIn0=	eyJpdiI6IjlxVXBZbHFJWlZXUWQxR3RJS01JNkE9PSIsInZhbHVlIjoieWNmUHltL08wYkJSRzZJTDBxQU5LQT09IiwibWFjIjoiYWRjMDVjMzM0OWU0MjZkMTg1MjY0NjlkOTgzOTU1Y2FjMWJhYTI5MTQ2YWRkZjJjNGI4M2EyZjAxYTZkMGQzNCIsInRhZyI6IiJ9	\N	\N	\N	\N	456456	$2y$12$qlP3.LlL6LpP8HEndtqOVu.7LRhZCUJZ3oQDyKPc.alyQqaGvey2S	2026-12-21 12:35:18	2026-12-21 12:35:18	1	0	\N	\N	\N	2026-12-21 12:35:18	2026-12-21 12:35:18	\N	sdfdg	dfgfdgd	26	741	\N	\N	2026-12-21 12:35:18	2026-12-21 12:35:18	1.0	f	\N	0	\N	\N	\N	\N	\N	1bb8133d6c76b3a9be4b01f24a589cae87804d8f4bc6e39c02661675088aeb1e	d08242d17321cf1540cd90d398095ae27fd6b8b3e13c18fc8931464de9dafe03	\N	\N	\N	\N	\N
2	IND-A-00001	2	104	\N	\N	Admin	eyJpdiI6IjV0SWdudlhZRlN2QnNpV1kyUVJHRnc9PSIsInZhbHVlIjoiNngwYy9pYzVlczk4K2NYOVpwQTcyZz09IiwibWFjIjoiZmQ0Yjk2MzQwMjNmNTIwNzg5NjBhNGVjZDc2NmE5ZDJiYjM1YWVmODkyOTI0MjIyMDcyYjk0OTNiZTg0N2FhMCIsInRhZyI6IiJ9	eyJpdiI6IlhpS3pBTml5bnBtbDJKd2dZeDlrOFE9PSIsInZhbHVlIjoiRGtmZXVOTHBhZjAxVXFxemNPdDhuZz09IiwibWFjIjoiMGQ0NmJiZWJkNjczMDljYmRiZjMyYjdlYjcyNWFlNDY4MzM1NjkyOTljYTNmYWU3Njc2YWQ2Zjg1YWYyMzI1YiIsInRhZyI6IiJ9	eyJpdiI6InVRbmpmRjQrOWg4QTRISjlaUmlGd2c9PSIsInZhbHVlIjoiL3VUbzA2UEc4cCsvU1BON0g1Zjl6UT09IiwibWFjIjoiY2M3MWVjZTU0MWE4ZDA0OGU4OTA3MTNkZDg3ZDhmYmY1NmRhOWY3YWM2MGVmNWFlMWFjMTNiNWEzMWQ1NzkwOCIsInRhZyI6IiJ9	eyJpdiI6ImVLNzQ5bGZiRnA0dWlBaDRETG9yRHc9PSIsInZhbHVlIjoiRkx2YksxYlpyNWthSDZaNEYrT293dz09IiwibWFjIjoiZThmY2E1MTRjMzQ4ZTk4NDk1YTNiNTllZjdkY2ViZWNjM2Y4YjdjMjZkYTA2ZWI0MzI2NTc0MjIzODcwOGNjMyIsInRhZyI6IiJ9	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	1	1	\N	\N	1	2025-12-23 12:17:03	2026-12-14 15:08:06	\N	Rahul	Kumar	7	77	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	0308f13cec71af20614ff64ddf782fedba376be5c0c25b5ada24ac1b42a5026a	01b71ca13e6b204ccb1d43a10356ad42128031af7b1363fe379f2be704e7b3d9	\N	\N	\N	\N	\N
3	IND-M-00001	3	104	\N	New Delhi	Manoj Kumar	eyJpdiI6Im9DQWorcTdRRjh3azZoVW4vaWNWQWc9PSIsInZhbHVlIjoiWlRGZGF0MTFLUVd2U0dhQkxjaXE2djhhUytzb1BiS2JHM0dKUVdpK2JrUT0iLCJtYWMiOiJhYjAwY2JmYjg4NWFkM2EwOGVjZmU2MWU0MDFlYWEzMWQyMjk4NDUwMjMyZGFkMDIxMTVjODU3NzYxYmM4OWNjIiwidGFnIjoiIn0=	eyJpdiI6IkVNU01TSzNQSlQzTStTOHdrUHJNYUE9PSIsInZhbHVlIjoidUlPNVZVSnB4RDVTS2Y1dGVualR2Zz09IiwibWFjIjoiMjc4Y2FmMDBjYWM2MjhjMmU5N2M4ZTBkMjJjNjE1NDA4MDIzZmQzNzU0NzVjYjU5NzRlM2IwNGUyODI4ODYzNyIsInRhZyI6IiJ9	eyJpdiI6Im5YZGQweFVvaHoxMEI5SmVpVFdOYmc9PSIsInZhbHVlIjoiUkdLQm4zekxzcVBaT05lY0VRNDRPUT09IiwibWFjIjoiNmFlOWI3M2ZkYTQ3NDUzZmJiMGMwNjk2ZTViNzRjYzI5NDBhMWY1M2U3NWQxNDE1Njg4ODBmMmZkNTBhN2U2YSIsInRhZyI6IiJ9	eyJpdiI6IndMQ2pMQjUxVU9LVkJXUVhDOUl5dHc9PSIsInZhbHVlIjoiYVl2S1dITy9VZ0xFUHB6MFNrL0dlQT09IiwibWFjIjoiYjczZTdjMzY1MjJhMmIxODY0Y2YwMjdiZjRlYTJhZmJmNmUxNDYxY2ZmNjdkZThmOTdkNDkxOGQ0NDY5Yzg2MCIsInRhZyI6IiJ9	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	1	1	2026-12-17 11:07:56	\N	3	2025-12-30 06:16:34	2026-12-17 13:23:44	test father name	Manoj	Kumar	7	80	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	276761040840c302fb56c9f0c7c69205bd5c027b0f40a1eaad27cbd692638312	22ffe96345c70f335c5418f21bd7c98760d3a3e5dd7477df52292c665e8cd593	\N	\N	\N	\N	\N
4	IND-D-00001	4	104	\N	\N	Dadmin	eyJpdiI6IjFFb1J6S2NRbEM0VFhVckJldzhQNFE9PSIsInZhbHVlIjoiOG5vU3hJU2JkdDlkblcyR3RzRlk4UFliYVRoMFRLREZsTG00ZUxmNWlwVT0iLCJtYWMiOiIzMmZjM2QwMDg3ZTQyZTRkMzFjODUyODUwMDZjNzUzMzM2ZDBjYjk3NmFmNjY2YjNlOWE4ZTY1MTQyM2I1ZDkyIiwidGFnIjoiIn0=	eyJpdiI6IjZmQlEyNFNwUm5Oc2x5RjlVQ000VWc9PSIsInZhbHVlIjoibmNNcjU1VTFOeGY0MHNrWGNzeXNmZz09IiwibWFjIjoiYTcwZmUxOTFkNTA2NWE5OTg5ZjBjMzZlNDA3NGVlNTRkYjgwYmQ2MDJiZWZjYmYzZTYwNmMyNDVmNTQ4MDc5OSIsInRhZyI6IiJ9	eyJpdiI6ImVxaXRVVEowcVp3bFFnZnZLMmVmbmc9PSIsInZhbHVlIjoiYks0OWl5Umt1U2lxdUlsdnZ2cUZLQT09IiwibWFjIjoiNzlhMDc2MTBlNzk2OGMwYzQ5YTI2NDczZDU1MGY2MGU5MzM2MDJmZmRiODQ5YjY5MTZkYzY3YjBhMWMyZDBkYiIsInRhZyI6IiJ9	\N	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	1	1	\N	\N	1	2026-01-22 09:48:34	2026-12-14 15:08:06	\N	Raju	Kumar	7	83	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	8a83ab3d162d2f4638e9c90be5f49c75033161c1d8618541dd3fa094c5edd240	ec383bba21067bfba69865b0a811a48ad207ba4c1164f572420fda9ada6e45a2	\N	\N	\N	\N	\N
17	OH-AG-00001	6	104	35	rajiv chowk	gn demo	eyJpdiI6IjA2LzU5STg2U1BnbWs4MWNWZnl3bnc9PSIsInZhbHVlIjoiNnZxOVR6dzAzK0ZLQzBrOXIvcElCTmJPZVhsVUdZd2xXeFdpWTFhSjFhbz0iLCJtYWMiOiI5Y2FkNGEyZTk1ODI4OTk5MGI4NmEwODJlYzgzOWQxM2Q2MjIxMzdhNjZlZjFlZTYxOGM0MWE3Zjg4MTcwY2E4IiwidGFnIjoiIn0=	eyJpdiI6IlBZUE9vYmo0QSsvTHRXVFhlVmFqYnc9PSIsInZhbHVlIjoibDhBRjlPZUNkNGE3SmpyQnRTRFUvdz09IiwibWFjIjoiMDZjZDJlYWFkZDU5MDU2ZmRhMGVlZWI5NjE5ODY4OTc2M2VlMzRmY2ZlZjM2ZTBkNzdiOWQ5MWM3ODYwYzcyNiIsInRhZyI6IiJ9	\N	\N	gn  Designation	eyJpdiI6IlN1dGQrTGQrQStHOCtzR2NtcFI1b0E9PSIsInZhbHVlIjoiZGJNYjdTMTR3TktLcUUvVFNNbEk1QT09IiwibWFjIjoiNDdhMGIxNzgyNTAwNDgyMGE5NjEyMzgwZTdkNTE3YTA1ZjQxMGFjZjYxMDg0ZTE3Y2YzZjg2MjMyYWIwMDAyYiIsInRhZyI6IiJ9	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 08:30:31	2026-12-14 15:08:06	\N	gn	demo	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	f81822d09030dcd9a6723f37729b1c4aedcb2456b5de2821e8d7bc4fc2e2a1c8	8a812c0b2b5f856e61f5564d6a3434a7f119cad0b7f8d0d7de486f39734371a7	\N	\N	\N	\N	\N
18	OH-AI-00002	5	104	7	New Delh	Rahul ind	eyJpdiI6InloMm1RYk91QUZjWitZcWYxT0toNVE9PSIsInZhbHVlIjoiOGllRmRSSytnVk5sSzhNZDlqK1R4b1RNNmpZSjdQRGFSTkx2MXFYcTlrOD0iLCJtYWMiOiIwMDI0NjNlMjUyMzM4MDIxZGFkNDI1NTdjNzZkYWRhZjg0MWNhMzRkODNhMTAzYWY1MWJjZmJiNDQ3NGQzMDM4IiwidGFnIjoiIn0=	eyJpdiI6InRXT0tSU25qVWFZZktOZUl2VE1welE9PSIsInZhbHVlIjoibFRKaVR4cDJlYnNtZnVmK3JoSlFTdz09IiwibWFjIjoiOWM5ZDZkZWJiMzc1ZTk2OTMzOTY5ZDM4MjgzMjM3MjNmZDlhNWEyMWFmOTlkZmNiNWYxNDhhZGMzODQ3OWJhMCIsInRhZyI6IiJ9	eyJpdiI6IjhLK1hPS0xuR1RTd2t6ODN6alM0QUE9PSIsInZhbHVlIjoiZnhrMHYzZEZaZ3pUMHJDWWFjdkdMUT09IiwibWFjIjoiYTM1NDE4YzA1ZDI5NWMyMDE3MWY2OTkwNzY0ZWRjMDNkZTYwNGYzNWJkNDE0NjM2YThhNjQ3ODNlZTQ4Y2MzZSIsInRhZyI6IiJ9	eyJpdiI6Im9PVkpXNFQxQ3N2MUJJelpmNkhmOHc9PSIsInZhbHVlIjoiNFNyUU04MTlZL1k2S0taL0dtWTVlQT09IiwibWFjIjoiM2U4M2VjMjFmODJlZGQ3ODViMDU1YjY5ZmNjMzRiNmIxMmZmOWZkYWM4NTJiNDViMGJjNTY2ZGViMzg3YTVmZCIsInRhZyI6IiJ9	\N	eyJpdiI6Im9KZllnMC9pdnZ0MUhLbEd3OWp5Qnc9PSIsInZhbHVlIjoiMHZnR243MElvZ1dCSk0zSkNOYXhqVUdmM1pReG9CeEt5MDhOZkJoemVNYz0iLCJtYWMiOiJiOWMxM2FmMjE4ZmEyODM3Nzk0YmIzZDRlNzdhMTQyNDU2Mzg0MDMzM2JiYTkxNjg4M2ZmODBmMGNlMjYwOTIwIiwidGFnIjoiIn0=	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 08:46:07	2026-12-14 15:08:06	\N	Rahul	Individual	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	1203b8e7cd2b2a73eef26ef691108ebbd757cd1d6e6364282568899a52eee0a6	8a812c0b2b5f856e61f5564d6a3434a7f119cad0b7f8d0d7de486f39734371a7	\N	\N	\N	\N	\N
19	OH-AI-00003	5	104	1	Owensboro	Lydia Becker	eyJpdiI6Ijd3czRhK1FxY3FDS1VYQmRHY3FLcmc9PSIsInZhbHVlIjoib2g5bHdBQ2pnTjIvRVFhdDNOQVdUd3k3Vy9hRFpkcjc1aitGWEpHTkhzR2Q2OUxhTXpLdWROdEwrK1gxN1czNCIsIm1hYyI6ImRlMTE2MDJjNjA3MjBiMTBhMTllYThiMTFkNmVkMzM2NmM2Mjg1YzRmYzE5ZTYwMzI3NzAyOWYzMzk1ZjI4YzMiLCJ0YWciOiIifQ==	eyJpdiI6Ilk5OWhvcG9RRVNnaHNEbUZDVUNkYkE9PSIsInZhbHVlIjoiOGM3OEtEMUxHNC9LWGtLTk4yTXg2dz09IiwibWFjIjoiNjJkNzZiNGRjODBmMGFjYzllNGUzZDIxMzczN2FjNWNmNjAzZGU1YThhZmQ2OTI1ZWIzMjIzMWU0NDkxM2M1YiIsInRhZyI6IiJ9	eyJpdiI6IjFzNkpwdEJUMnQ3YitHK1VrOWtZTkE9PSIsInZhbHVlIjoiTTVGdlFKVEw5S0pyZlQyZ3JjUE5WUT09IiwibWFjIjoiMzE1ZmMzZDNjZTdhYzZhOGU3MGFkOTcyYzQ1MGIzYmIyOTY5Y2ZkM2M0NGZmNWZiMmNjOGI2MjdiMmIyMWE3MCIsInRhZyI6IiJ9	eyJpdiI6IlRWL0RNaVZJVXllWXovaTY1QXhwamc9PSIsInZhbHVlIjoidXRHTmtoNG9yaGhDOUJsTWw0Nmh4UT09IiwibWFjIjoiMjIyNTdlM2RiODIxMjVkOWM0MWNmMmVmNTM1Y2IyMmVjNWEzYmMxMWI3OWMxYzYxYWRkMjI5ZmEzZjY5Y2M2ZiIsInRhZyI6IiJ9	\N	eyJpdiI6Imt4aFNSNUoyQUpUdnZHUS9NYmdseGc9PSIsInZhbHVlIjoiZkN2czc0dzVIenB4dk9RdWtPdDFTdlgvZXFHUmJPTndOMGh5REVWN0tvaz0iLCJtYWMiOiIxMWZiODRmY2I1M2VhNTQyMzM5YTVhYTFiOGFkNjNmNzkwZDk3MWFkZWEwNGFiNDVlZGI0OTUwZWYyZWE2N2Y5IiwidGFnIjoiIn0=	123151	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 12:01:36	2026-12-14 15:08:06	\N	Lydia	Becker	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	051bb2c1ebaefed0344fbc056251eb4364b56bb470eb56e8eb96390c6a0db0b2	8a812c0b2b5f856e61f5564d6a3434a7f119cad0b7f8d0d7de486f39734371a7	\N	\N	\N	\N	\N
20	OH-AG-00004	6	104	21	Corpus Christi	Johnny Tillman	eyJpdiI6IkR6bGJuRnNlMmljN2xBMjAzQThIS0E9PSIsInZhbHVlIjoiV091Sm9sTXJ4T285akNJcVd4NU9sY3R2RnJHRUN1aFZCQVNVZWFFK3BrMkNoNUlLbHRGQ1hDUVJWaG1heXhEZyIsIm1hYyI6IjZlODc3ZjZkMTM3NzdiYjQwNzIxMjI3NGQ1MDVhNDY3OGE4ZDczZmRhNWUyZTNiM2I0NThlNDA1MzE3NGVkZjAiLCJ0YWciOiIifQ==	eyJpdiI6IlQrUGpUdXVUT0k2ZWx6WEtCMkZYQlE9PSIsInZhbHVlIjoiR01yejdqVjNYeHM2TFQxekU4Q2cvdz09IiwibWFjIjoiZmNkMWNkYzUxZWU2YWNiNDliZjMyZjZlYTBjYzIwYTdlM2FiMzg2MmVlODUxNjY1ZThjNzEzM2VjNGExZWRjYyIsInRhZyI6IiJ9	\N	\N	Designation  Designation	eyJpdiI6IitUQVF4K0JYTVRML1htcHVlUjN1bVE9PSIsInZhbHVlIjoiV1RCS28rTWtiZVdabzJmbUNrNEN1djlZdEM3ZW5Qa0huU1JSMkYwOVY4cz0iLCJtYWMiOiJhODEyYjIyZjFhM2IzM2QwMjgzMDcxYWVlZmRjMDdkNWNjNWFlNjBhN2RmMWVlYjg4YjRjNTg2M2QzNjM5MjJiIiwidGFnIjoiIn0=	998877	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 12:24:46	2026-12-14 15:08:06	\N	Johnny	Tillman	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	cb89c43a5f6a1cd2964cdd98608eb9a7bc6a07787ffc9da3da3e0ebaf29b242e	8a812c0b2b5f856e61f5564d6a3434a7f119cad0b7f8d0d7de486f39734371a7	\N	\N	\N	\N	\N
21	OH-AO-00005	7	104	12	Oak Lawn	Jovanny Brakus	eyJpdiI6IkViVTQxdHdFUFlaSTI1YVVTNmpDUkE9PSIsInZhbHVlIjoiMm0vZVM3MXJKT3JOSENVYnlocGRNTEp2am5MNWRaY3l3S3VJS214V2pSMUNrL3JDR1ZiMWZqMFdYcTcxc25JQiIsIm1hYyI6Ijg1YTFkYWIzZTk1NTFiNWU1NjY1M2YyZTE3MjFkNjBmNmU5OGJmMDY4NDdkYzM4NWRmMDdkY2ZlNGNlMTQ1ZGMiLCJ0YWciOiIifQ==	eyJpdiI6IlVKdzFtMXkweU1rZC9Na0lLNGthVGc9PSIsInZhbHVlIjoidDNPeVdPclMzTiszakhDcXowWlEvUT09IiwibWFjIjoiNTc1NTMxMDA3YzlkYTBkNWM4MTU5NDc1ZTFhN2UwYzYxYjZmMjg4NDI0OTM5N2VjYjA0ZmM3ODU4NzBlOWM2MiIsInRhZyI6IiJ9	\N	\N	Designation	eyJpdiI6Ik9KalFpUlI0M0llYlJXK3VCdTVhL2c9PSIsInZhbHVlIjoiYnN4bGpNdThqUTNGN2JsYnJ4UitTTzNtMlVmY1ZsODRFZHVabVNRNENZdz0iLCJtYWMiOiIwYTI2MzIwMmE5NjE4YmUwNTNhYTE5NmFlZjMzNTZmMWU5OGM5ZThhNmZmOTBhZjU4NjJiZjY4YTg3YzkyNTNkIiwidGFnIjoiIn0=	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 12:27:58	2026-12-14 15:08:06	\N	Jovanny	Brakus	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	13b398af44797e022bb2f9d8082ed6378693ca954e77a00ecc07c3b551e964ac	9dc9019d7ac86cb986629e1e86f990073527de2b0580285dc2614c26197fecfd	\N	\N	\N	\N	\N
22	OH-AO-00006	7	104	1	High Point	Brandt Carroll	eyJpdiI6IjBnVEhwY0VSVVZNdlhYUVBBbllCVEE9PSIsInZhbHVlIjoiMm9USzZLdDlDSGtZK08zYkV1L05XUklkWmpHSnZVcXlVOUVzbEhmYnpXZz0iLCJtYWMiOiJjNGUxZDZlNTVhZmVlYWNkZGM3MDBiN2RjOGQzM2EyYTRiNmU2ZjQ1M2MzMmM0ZmQxODQyMjMwN2MyNGI2ZmQ5IiwidGFnIjoiIn0=	eyJpdiI6IjJNcjlrL0VpSHBVaGhreVlUcC9aWVE9PSIsInZhbHVlIjoiSElLT0xlK29QbFptdndJVkpsa2ozZz09IiwibWFjIjoiNjA4OGNhMmQ1ODBmNDgyYTI3NTNiNWRkMDJhNjUzZTQ5NWQyMWRlYmRhZGExZjcxNTYzMjExYzUwMDJkZGJjNiIsInRhZyI6IiJ9	\N	\N	Designation	eyJpdiI6ImdRM2djU3JRZlBCZlZ1VVMrS2hZdVE9PSIsInZhbHVlIjoiR0txTlpvS0RlSHljRE1BaEllSDFzYXd1OU1uOEZQMnVHSWx1VWJFL01hYz0iLCJtYWMiOiIwOWI4MWM1NDBiMWU2YTI2ZDZmZjFjZjEwYTQ2MzM3MjY3Yzc5YThmYTgyZGQwYTc3YjkyOGYyMTA4OWY0ZTkxIiwidGFnIjoiIn0=	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 12:35:17	2026-12-14 15:08:06	\N	Brandt	Carroll	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	6b780bfec12388a2456f46c44e51d9f71d32e772bfdc3dc3b036cc2a74e0bb15	a7c7737449a9e7950fd8174cf099ddbc9ca1953ac6d5fb2bcb7ba17517256b77	\N	\N	\N	\N	\N
75	OH-AI-00035	5	104	30	Chennai	Roja Kannan	eyJpdiI6ImFxL3JMT0ExdFVPcXlXNHpPS2IxS2c9PSIsInZhbHVlIjoiWHJ2eW5oNFlTSjBDVTFjaS9HYy8rYUs2Z1FUYks0K2RDK25aZE1ieHZvVT0iLCJtYWMiOiIwMmY2OTFlNTQ4MDFlNDZmZWE4YzJjYTBmNmJhMTQ3NmJhNGM2NmQ1ZGEyMTQxNjU4YmYyNTZlOTE0OGYwZWQ1IiwidGFnIjoiIn0=	\N	\N	eyJpdiI6Ijh5ckxnNmJ6L2FrSmR6MVg0Tm5naGc9PSIsInZhbHVlIjoiajBrU3pWT3p3Qnc4WmNYSVhZQ1NRQT09IiwibWFjIjoiYjI2YjBhMGVlN2I0MzBjN2I1MThjMDUzMmM5MTdkNGNjZjZiMGU4YmQ3NThiNzM2ZmUzNzM1ZGU1ZWVjZmVhOSIsInRhZyI6IiJ9	\N	eyJpdiI6ImhYU3dsVkMxeVRvOTMvdlBoUVFMZHc9PSIsInZhbHVlIjoiZEVuM1hjTVh0UnliUXFTTTRxc0VEZWNBL0JkTENaUExXYmVjazN4bGYra2tKYjlwTjBsaTZLS1BQaGhRM3pvVEtiTXA0ejZPYmlBSG5IWXF5Q0VhUkE9PSIsIm1hYyI6ImQ1MDVmOTI3YjMyOGNmNmQyNmQxM2U0ZjlkY2YyMDEwMzg3YjQ3YTdlMGUzMTQ0ODM2YzY5OTJiN2VhNzg3ZDciLCJ0YWciOiIifQ==	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:49	2026-12-14 15:08:06	\N	Roja	Kannan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	147c38a45543dbdfadfd615378fded330ba441563992525be4e8d2f38bbfaae7	\N	\N	\N	\N	\N	\N
23	OH-AI-00007	5	184	26	McLean	Gregorio Price	eyJpdiI6Ik01c0tITFBGMmlMbmcvNnN1eU5XbEE9PSIsInZhbHVlIjoicDdnYVY5NDhaV2lJRU1nUVI4NXBDdUdiejc5UVluTWtiNFR4N3RIdkRvbz0iLCJtYWMiOiIxNzYxMTdjMzBkMzIzNzYwNTJlZjBiMGExNWY4YmEyYzQ2OGI1ZDMyYTQ1MDU4ZjlmZmE1Y2QzMTE5ZWJlYjcwIiwidGFnIjoiIn0=	eyJpdiI6IkZzN3I5UlZvNXFRMHp1dkVacjltbVE9PSIsInZhbHVlIjoiQWdrYS9yT3BTMUoxbkNmcXZsYjNpZz09IiwibWFjIjoiNTc0MDgwMzU0MzAyNTUxZTAwMDU2YThkYmVkNjQyNjZiMWIwNTNiZWNlZWIxZTdhZDRhZTZjNWVmNDZmOGE2ZCIsInRhZyI6IiJ9	eyJpdiI6InpsR29PK2JHUWd0SURFOUR5Wit3RUE9PSIsInZhbHVlIjoibDg0alBjRHNyQTlaWG12TzNBMXlPQT09IiwibWFjIjoiYTQzMGRkNDY3ZDg0OWExZTVjOWE5ZTAxNGEyZDFlNjUxMDRkYzAzMzY1YmNlOGM1NmM1MDc2ZWRmMTA4YTgwMiIsInRhZyI6IiJ9	eyJpdiI6IndyRkcxZUxpN1EydW1kWkRidEdmdGc9PSIsInZhbHVlIjoidWpQbGFnMEF2bG1nMk1Ob2VpS1dCZz09IiwibWFjIjoiM2ExYWUyNjQ3ZDI5NmZmNGNjYTM5OGE1YTExMmQyZGRmMmZhMTliZWJmYTM4NjlmZTMxZGVlNDFiN2M5NjQzOCIsInRhZyI6IiJ9	\N	eyJpdiI6IitqcWgwbkVkcEhoaWZOZVRnMUtPd0E9PSIsInZhbHVlIjoieDJFb2tmS0FVUTZHcmY3d1pqeG9ZNVNWV3NkRml2T3BBem1jQkJKanlURT0iLCJtYWMiOiJjMzQzNjkyMzMzOTdjMmM5OTAxNWEwOWEzNTdjODE1MzkyYWNiNWNlYzQxMTZmMTFlZWZiZjg1N2VjYjgwMDdmIiwidGFnIjoiIn0=	44102-67-676	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-21 12:44:49	2026-12-14 15:08:06	\N	Gregorio	Price	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	c8f0ed5664cd3b92c0df7c90a8128f78ea2935469410ad96bd92615e7ec32881	c31a1df83229ba056b36a34df61f2e7741c01abc9229260c9f0eda1437a4bee2	\N	\N	\N	\N	\N
24	OH-AI-00008	5	104	7	Caldwell	Betty Cummings	eyJpdiI6InhPSUNBbjVLMDgwVCtzdmRic1ozOVE9PSIsInZhbHVlIjoid1FhemNkMWRhNDBDWENyaUp4S2ROZVNMTERSc2RiZFI0dEhCSE5HOW9LTT0iLCJtYWMiOiI4OGNjNjkwNTFhYTZkMjEyN2QzYzUwZTQyNjY3NzQwMDVhMGEyMjliMGE2YTBjOWNkNDRhNWYxMmUzOTdhZDBiIiwidGFnIjoiIn0=	eyJpdiI6IjJyUTVoeXdEdnA5djFWSTY4Uy9qQ1E9PSIsInZhbHVlIjoiZDVIQ2dselRRakxRL05TVys0YXZydz09IiwibWFjIjoiMWJjOWIzODExNWM5MzY0Njc3Nzk0MjQwNzEwMzEzNjAyYmZhODFiMjc0ZDkyZWI3NmUzZTYzYWYzZjRhZDU5NCIsInRhZyI6IiJ9	eyJpdiI6IlV6Ykc4T3pRdWwzWm1raHFoVTI2L0E9PSIsInZhbHVlIjoidDdSUFdyWUdPSis1VlVYdmRETDBUdz09IiwibWFjIjoiZjcyMzU2YWY4MmYwNjhiODA4NmI1NjliM2ViYzc2NjZhNzU5MTc5ZjJjZmU5MTIwYTJkMjJmYjFiMzZjZjkyMCIsInRhZyI6IiJ9	eyJpdiI6Im45aWc3SStZUDk3LzJSTGtCK2Y1Qmc9PSIsInZhbHVlIjoiQ005Tkptd3llMEtiYkJUeDNUYWFOZz09IiwibWFjIjoiZDIzODNhNmQ4ODk5NTNhZmI0ZWUyNjQ1NTQ1YWU5ZTkzNjZkNWIxNWU1NmFjZTY2NDEzZmRhNzM0ZWU4ODRhZCIsInRhZyI6IiJ9	\N	eyJpdiI6Im9IRWlhVU1Hbitob0RnbnBNZXRWOGc9PSIsInZhbHVlIjoiS0FYVFk2K3dMUjhEV3U0OExXMzI3dz09IiwibWFjIjoiNzQ1Y2MwMzg0ZWZiZDdiNzBjNGVkNDdlZTMzMWNiMzM2NDg3Yjk4ZmM4ZGIyMTY4NWRiMWU3NWNmODIxZDA1NiIsInRhZyI6IiJ9	64585	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-25 15:22:19	2026-12-14 15:08:06	\N	Betty	Cummings	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	2a4b07e963663a075eb88f9b23eb49d91d3c697aaa31c6864c5fbb5bfbddd685	3762acb9603f2d63537aad31b7273d9e3d28823666bbff701480b3f5b1eabc32	\N	\N	\N	\N	\N
25	OH-AI-00009	5	104	1	Belleville	Kristin Rippin	eyJpdiI6ImZvd1Uwc3RaRlNGS0lRcmpBOVNaYlE9PSIsInZhbHVlIjoia2pWRENjNmhDTmFVSEx2SzQvNnNyMXpHOC9QSWwvZDdMbkIzUzZ2UG1tK01xNHNHWmtzTllEUFlFekd6TWplciIsIm1hYyI6IjYwOWEzM2U0Yjc0NDA1NWRmMjE0NTIwZTAyNDZmMzk4ODBlNzZhNDIwODRkYzVhYjAxYmNhNDY4MWE2OWRkY2QiLCJ0YWciOiIifQ==	eyJpdiI6InIyRzZQNnV4dDk1SWpzVEFVdE1uVXc9PSIsInZhbHVlIjoiTlpXd1AyVXBWL1kzSWdsZ2xZb3Y5Zz09IiwibWFjIjoiZGFiMGRkZDZmOTE2OWJhYWZjODQ3NjJkODk4ODk1ZjJjNzZjYjlhYmRmOWZhZmU4NmEzNjU3MzY2ZWY1ZmQ2ZSIsInRhZyI6IiJ9	eyJpdiI6IlJsbFpyL1VoQXpvbStwQ0diN3NWR2c9PSIsInZhbHVlIjoiTVgxcWlMYXV6TU1NY01WaGYrYTkxUT09IiwibWFjIjoiZmQ3MTk4MjBiMmE5MTM3YmViNDhiMjg5MjJiMDgwNzE1ZWYyZmI4YTZlNzkwMDJmN2IwNGM2MTBhZGUyZDQ2YSIsInRhZyI6IiJ9	eyJpdiI6IldPV3VzSXZlQ1hwa29PUEFOYnRVQVE9PSIsInZhbHVlIjoiYVgxdjRRb0Y2NHFRdU1XWWhucXBpZz09IiwibWFjIjoiOTY0NmRiNWU3ZmQwNjY3MmE3NDhhNTMwZDU0MjEyNmMwNzU5ODNjODA5ZTdiMjI3Nzk0Y2MzYWQxYzNjY2YyZSIsInRhZyI6IiJ9	\N	eyJpdiI6IksyQ3FiN0lHaWxvTk1Fd2lKR1FJQlE9PSIsInZhbHVlIjoiWUFQOGN0OWNOamNWcFNQSkdhVUhWMnNyY2hScXAydGFhdFF2MCtpMTVXVT0iLCJtYWMiOiI1MDM0MmQ4YzE0ODI0YjVjOTQxNGZjMTE3NTYxNmYzZTY0Zjc2YjkxMWZjYzE0OTI5YjQ2Zjk1MDY1MTA0YTA0IiwidGFnIjoiIn0=	27486	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-25 15:26:10	2026-12-14 15:08:06	\N	Kristin	Rippin	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	b685fbc98d13627b561ded4d90d0e64cf6b32f88c93568e96e63be5aa512948b	c49f4594be999d8332082c0335ed46a9ca3fc30afe75f695f428abea3198e5c5	\N	\N	\N	\N	\N
26	OH-AI-00010	5	104	2	Artist Statement	Full Name	eyJpdiI6IjNrVVN1QlRNN1pPK2xNWnk0MVZoYkE9PSIsInZhbHVlIjoiWU9ESjJWYVRMOG40WXNkemdGZjJGUDFkVmQxTHdrUkZ0d1Brd1pueXZvMD0iLCJtYWMiOiIzMGMzZDMwYzVkODY1ZGMwZTg1ZGE5YjYxMDhkMzllZDg3ZmFiODZmOTRmMWFjOWY2MWM0OWExZTkyNzViMzQwIiwidGFnIjoiIn0=	\N	\N	eyJpdiI6IjZXUEdIbFJqRlNhMHQ5RDlFMjdVS2c9PSIsInZhbHVlIjoiREpPV2JEa3BicFRZTW1DdFE5SkVJZz09IiwibWFjIjoiYTFiMzVjNDcwNDA2ZjA5ZTljYTY2Mjc4N2NhNjI1NTgzY2RkOTExMjFlYTcwYWRjMGVkMGJlNjk4YWU3Y2FjOSIsInRhZyI6IiJ9	\N	\N	112222	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-25 18:02:24	2026-12-14 15:08:06	\N	Full	Name	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	4b6bd8f4fe6990767b5496cac7ea0b761102b62e914d577f4d12c81bbf3bbf31	\N	\N	\N	\N	\N	\N
27	OH-AI-00011	5	104	25	Full Name	Full Name	eyJpdiI6ImpjK3FISFREeGNjelFHNG9yUDFZbXc9PSIsInZhbHVlIjoiQlMzaWRIK2d1NUYyYStNV1BETVFncGNxRW5wbjluSmg3blBuZENpd2Vlbz0iLCJtYWMiOiJlNzJkZjQzODVjODJiN2NiZTY3NWZhZmFjNjkyYjk4YThmNWRmMGUxZDA3ZjRjYWZlYWVhYjlhMmIxYmU4Zjc1IiwidGFnIjoiIn0=	\N	eyJpdiI6IlNWTUoyOERqYjlFUlFBRXVDeUttSnc9PSIsInZhbHVlIjoiTWlEcm16L1NUQlpoa2FPYXh5cVo2dz09IiwibWFjIjoiNDAxMjZhNTVkYTczYzViNDNiMjRmMjA4ZTRhZmZiNTUyYzAzNTA1NTcxMDlkNjM3ZWJhNjZmNjUyN2Y4NGU5NSIsInRhZyI6IiJ9	eyJpdiI6Ik5TVDc5dGdHRkFRTysyTFVCUFhjTHc9PSIsInZhbHVlIjoiaEtFbkRBbjFzNjNBQmRkSnN3K0xMQT09IiwibWFjIjoiMzIwZjI2Nzk1NjgxMWY5Njc2YzNjZGFjZjhjNzJjZTRmMzJlNTE5NDlhMTUzZDY3NzA0OTg3ZWQ4NjkzNDU2NCIsInRhZyI6IiJ9	\N	\N	1122333	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-25 18:04:26	2026-12-14 15:08:06	\N	Full	Name	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	61dea1042dc8c3b623389847ec94808e8e06a6df03b7cfaa4410b79e875b53af	\N	\N	\N	\N	\N	\N
30	OH-AI-00012	5	104	25	Everett	Elna McClure	eyJpdiI6ImsyRHlOaFBWMnRxL1VzaW5WaU1hZmc9PSIsInZhbHVlIjoiSS9yc0VaTExPWi9rUUZtcDArSTRCWXY1TEg3VjdkclBKaU81Mk1PemJudz0iLCJtYWMiOiJmMGYzNDljODI5YjViZDNhMGQ3MDVmNzg2MzFiNTliMDIyNjA4OTI4MWI5OGM2MTEyZmI4MmVhZWZmNTNjMjU3IiwidGFnIjoiIn0=	eyJpdiI6ImhiVEphcEJyOGN2eTN2UjZsMjA4aXc9PSIsInZhbHVlIjoiQ2FCRFc5ejJvdWJiV1NwSU1OV0Z1Zz09IiwibWFjIjoiNGYyZjVkOGE4YzRjZDdiZWMzZTBlNmEzYzMxMzc4YmViZjYwZjI1MjA2NTY5MDIyZjJhOGUxYWRiMjU5ZDlhNiIsInRhZyI6IiJ9	eyJpdiI6Ii94bUxweDZ2OS9KZFZhZ0ZNVGJ3RUE9PSIsInZhbHVlIjoiSVJMMlhjeHlWSnRPZk84YWRMOFJlUT09IiwibWFjIjoiNGRmYzRiZjBiOTU4Yzk5ZjdkMDBiN2NjYjEyOTdmM2U0YmNhMzY1YmFlYWE5Mjk1ZWQ3YzQ4MDJiZDhiMTZlYyIsInRhZyI6IiJ9	eyJpdiI6IndHd1NiM2ZsNXAwN2xjclZFbTJLaXc9PSIsInZhbHVlIjoiVlhYL2lwaFFqTFpjUDJ2Wmg1NTE5dz09IiwibWFjIjoiYzE3YjRiOTZjYzQwNDI5NWZkNWRmZGQ4OTk4NzMxMDQ0ODQ3ZDVlNzIyZjliZjRiODlmYTM0ZDFiNDc0ZGVkNyIsInRhZyI6IiJ9	\N	eyJpdiI6IklaNnBqNGJUMWZUNmtZSTJONGJpbkE9PSIsInZhbHVlIjoia0cxQk5waTBqTUlMcW1rYW11MmxmcktlbGZETWFGNWNGL0V3bW1PTG9tUT0iLCJtYWMiOiJlODE0M2Y0ZDc5YzFkMWYwNmU1ZjU4YmQzM2Y5NzFjMThjYjlkMTk4Mzk2ZWMzY2E3M2Q2YjM5NGE1ZWIxNWNlIiwidGFnIjoiIn0=	51068-0786	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	\N	2026-10-25 18:47:19	2026-12-14 15:08:06	\N	Elna	McClure	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	ba2ae984d4d72f2d68d5a33e617fe02a7cc961f37c6b11204c06ed731308f995	66c07ad7b8ca8712f988f012243b0028c98439923b6d3b74ba642397282b35fa	\N	\N	\N	\N	\N
121	OH-AI-00060	5	\N	\N	\N	Aman Gupta	eyJpdiI6IjlNaWlmbjRaM1ZKQzVZb2FoMWg3bWc9PSIsInZhbHVlIjoiWFJvV3JFYUxzZWtVOWNsUHI0VXRDT0FweU8wc1ZjV2xsbnMzTCtmNXFTVT0iLCJtYWMiOiJlNDExOTU5OTgzNTJiNTRiY2Y2ODEzN2ViYThhNDNkNzAzOGVlNmIzYjRiNDA3NWZiZTI3OWYyMzBkNDJjYjliIiwidGFnIjoiIn0=	eyJpdiI6Im1kRXl0NjV5QWJGcjIxYVNJSlRxOVE9PSIsInZhbHVlIjoiZGQ5T3RXUzJjRnhYWjVLV1J6bXhHZz09IiwibWFjIjoiZTVjYTdmOWE2M2JiZTE4ZTA5MjMwZjY4NWM4ZDExNTM2NmRiOTgzYzc3ZGY1OGZmYWFkYjc5NjM3MGI0NzkyNCIsInRhZyI6IiJ9	\N	\N	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-26 14:31:54	2026-11-26 14:31:54	1	0	2026-12-03 15:20:54	\N	\N	2026-11-26 14:31:54	2026-12-14 15:08:06	\N	Aman	Gupta	\N	\N	\N	\N	2026-11-26 14:31:54	2026-11-26 14:31:54	1.0	f	\N	0	\N	\N	\N	\N	\N	da2d2a42022fc430bc79994fc6d79e98df324aa54c000ac012db7d0fa4398691	9037dcb93d1bdc081f3b39c9be4b4650d07be2c74ed48fc1a9ce76cc6400b188	\N	\N	\N	\N	\N
31	OH-AI-00013	5	104	17	Lorem est ullamco vo	Len Carson	eyJpdiI6IldOd0hzNW53bGVXRzY3dlNkNUI3eFE9PSIsInZhbHVlIjoiZXNheitPNElNcDNDcUs0SGcrZTZJZz09IiwibWFjIjoiZmIxNThiZDg4NzVkODcyYTU2ZDE4YjYyNjJjZmRmNzUzZGM2NTMwNGM3M2JiOTA0MjU5YTE2MGNlNDUzYWZlNCIsInRhZyI6IiJ9	eyJpdiI6IldRbXk4R081WFdnTmJBYW9xUTVqWHc9PSIsInZhbHVlIjoiN3BvT3g0WlB0anJ6eTdXWm5ZTXBwK1FKclA2OWdvQzhndk94M3JQYWVXMD0iLCJtYWMiOiJkZjM5Y2UyOWFjY2JkZjQ1ZTJkMzgyN2Q0NjZiMjQ1NDk1MmRmMzdhNjMxNGUxZThmNzc0ZWQwNDdmYTA2MTdiIiwidGFnIjoiIn0=	eyJpdiI6ImpNMFZGdFU1K2M3NW9LRUxHbzhwb1E9PSIsInZhbHVlIjoicXg0MVRINnljNHUzdFJHZE9OWlV6UT09IiwibWFjIjoiMGVmY2VhMDZmM2QzMWNiOGVlMTU1ZWJkYTFjMjFhMmFiODhmZDk2NDZiM2Y3YjI0MDdlYzIxYTFhNGMwNDQzMCIsInRhZyI6IiJ9	eyJpdiI6IlY0Q09xMERwUXljR3dzWXZqOCtoWnc9PSIsInZhbHVlIjoibXl5MFpCMjlrM1YzQitDNW9pd1BSUT09IiwibWFjIjoiNDA0NWZlZDA3YzcyMWQwNDRjYmU4NWU5ZTBmZTVhM2JkNDUzYjE3ZTBmNjhhYmIxODliNzcwZGU2ZGMxZmQ1YyIsInRhZyI6IiJ9	\N	eyJpdiI6InV6ZHBkWW1ndmJrWmlTaFBuNzdWUHc9PSIsInZhbHVlIjoiVUEvMU1zbmU1aC9ObnVoSTEyRERYTE9aYmQ2LzdVN0llZlBsdCtpOFhPdz0iLCJtYWMiOiJlNjA3YWJmMjBhMjlmZWVlZGUxMTYwMTI2YWM2NmNmODIwMWZkYjUzODE0ZDdmNDk4YzEyYTYzMGY4ZmNiYzBlIiwidGFnIjoiIn0=	Fugiat voluptates es	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	7	2026-10-26 06:12:29	2026-12-14 15:08:06	\N	Len	Carson	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	a5901ae12498ba0acb0c962de5b102da190babd2bebb9607a22e1e23bc836991	702ea09d7212432814e390d92a545f4c4394a554649fffa2d53c68be6d29705b	\N	\N	\N	\N	\N
32	OH-AG-00014	6	104	1	Cupiditate duis even	Acton Jordan	eyJpdiI6IndUY2NPU0pKWXdWcld6NW1MYytBNmc9PSIsInZhbHVlIjoiRjNVK0R4NVdzUVp3SjIwa3NVNGFwQT09IiwibWFjIjoiMTQyYzk3M2MyZTZmNDIwNDQ2Yjk1ZDIyODk1YjBiOTQxYjU5YjQ2ZjE1YjE2YjQ5YmYxOGU2Y2JlMGJhNjk3OSIsInRhZyI6IiJ9	eyJpdiI6InhPd3hrcVVmTGd6U2VCczB4TmQrWnc9PSIsInZhbHVlIjoiREMyZjhyMzdMK1J6SXRvaHFqVjlSNEtveVg5azcwemt4MWJEUUQ5ak1jYz0iLCJtYWMiOiJkYzQ0NTY5NzM4OWMwMTU1ZTM0YzE2OWZkM2MzMjdiYTcxYzhkYzYzZmNiYjgwZWE2ZjkwNjU0NTkyNTlkODcyIiwidGFnIjoiIn0=	\N	\N	Aut doloribus dolore	eyJpdiI6Ikhrc1hQTWlkeW0vcFJrVThPVXhQUkE9PSIsInZhbHVlIjoiMmVRUks2ZzFIejRWampoS2Z2YmFZSk40U25zeUllOGNqVG1Qd3R2VGsxbz0iLCJtYWMiOiIxYmNiYTQ4ZGJiNjc1NGI0OWVjY2FlYTE1NTc4OWYyNDNiNzY2ODdjMTlhZmU1MDY3NDRkMzhiYmQxMjIyNDc4IiwidGFnIjoiIn0=	Doloremque nulla dol	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	7	2026-10-26 06:15:18	2026-12-14 15:08:06	\N	Acton	Jordan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	09cd5aacab5dfa52963afc4f887a8ab71a8b95896f9f84ef63cdb8b12c520ba8	7772f3456f91631e08f89f0b66970735328f97811191817221bbb9922416264a	\N	\N	\N	\N	\N
33	OH-AO-00015	7	104	1	Non et fuga Perspic	Amy Stafford	eyJpdiI6IkhjSGUyV3BIck5HV0JwN0MyNkhLZ3c9PSIsInZhbHVlIjoiK0JlSzkxMTNpbTROaGFmcmtVT2s2QT09IiwibWFjIjoiOTczOGEwNDRlYjUyMWVmYTEwMzhjNDliYmY4MWE3ZjZjNGY4NzQxYzJlNTQzYTM4MzNlNTVlNDA3Zjk2NTliMiIsInRhZyI6IiJ9	eyJpdiI6ImNnSGFubFFTcVlyN3paaldpcnMwZ2c9PSIsInZhbHVlIjoiTGUzUzBoRnBYOWxSL0F0eGdhbDZnNHladTU5czdMQTRMWTR3OGtFcUtJMD0iLCJtYWMiOiIyMTZhZDg4ZTI0MjIxODA0MTQ5YzAxN2NmYjllYWMxZTE0N2JlMTM3ZWIyNDVlMDEzMmUzY2I0ZDlmYmY2NDQ1IiwidGFnIjoiIn0=	\N	\N	Consequatur ut exerc	eyJpdiI6InBYMmZ5MkE4QTRqOHJ5YVY5UkIwYmc9PSIsInZhbHVlIjoiOUJYU0cwSTZ0MU80MUJvMk9LeGhXVjlIQU95bS94RGVYSUwwSE9nNFZIYz0iLCJtYWMiOiI5NGIyYmIyYzBlYzcwZmRkODhiNTg4ODlkZTQwNDQ3MTA5YTA0YzFiYzhjZmI1Yzg1Y2YyZTZmMGI0ZGY2NGZiIiwidGFnIjoiIn0=	100010	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	7	2026-10-26 06:19:57	2026-12-14 15:08:06	\N	Amy	Stafford	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	358591249bb6188bb8e93844e00372a01e751e677e39a74d99bd6537bf57cff6	7203baf5d2bd424ba043d447bee9db3a4c778bc98a9c46ab7f18a0263fecf893	\N	\N	\N	\N	\N
34	OH-AO-00016	7	104	4	Cerritos	Representative	eyJpdiI6ImhMMGQ2ZjMrOWhUZWk5Y0VXdmtuK1E9PSIsInZhbHVlIjoiK3daN1JUY3MzQ3F2ZzRNeUtYV0I4ZSthKzZJWThoRWQ0VTI1RVcwcG5NYz0iLCJtYWMiOiIwMjViM2QwODhmYWNmYjU2Mjg5N2NmZmM4ZTkwNWQ4OGIzZWZiYTQyNzRiNGRmNzRkZDMyMDM4MWE4ZDE0ODY0IiwidGFnIjoiIn0=	eyJpdiI6IlEwdmlmQVY1anBWSXB0N1FtZGxxUGc9PSIsInZhbHVlIjoiSkYzTGQ0UjVSbzRUUytUaXhDWldYZz09IiwibWFjIjoiYmI4MTUwMWFhNmU3Y2ViZGIwOTNkNmMwYmExMGUzNmE4ZmE1NDA4NTVmODcwNmQ4MThkYTlhZjRkZDU4NTMyNiIsInRhZyI6IiJ9	\N	\N	Representative Designation	eyJpdiI6ImFxazhtZ0t1cldlVytoUWVhVWVjVnc9PSIsInZhbHVlIjoiQ1J3UzgzK1FieWIzK3JuUThzSlZrM085eFY5V21kWmlYMEg1WlZZRTZqaz0iLCJtYWMiOiJhMWM1MjNjYjYwOGI1ZDI5ZjY2MTk4NGYyODFmYTg3ZDdlN2E3N2U0M2QxNTQ4NjM1N2FjMDAzMjQ3Nzg1ZmQwIiwidGFnIjoiIn0=	65569	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	7	7	2026-10-27 08:39:51	2026-12-14 15:08:06	\N	Representative	Representative	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	61d18819cfdbf3ebb5bdff5b8b82d2c2c36e05a0618850a984c22e98f4d72fce	3d6069da8199d45d8dac2a7409e851f3e3693297b556fa029a0cd1972b51304d	\N	\N	\N	\N	\N
35	OH-AI-00017	5	104	35	Downers Grove	Ricky Cruickshank-Schoen	eyJpdiI6IkgzK21aMm1laU9ZVVNKOFVSOVlSTUE9PSIsInZhbHVlIjoiNm0rdmhHU0FsZXVYZmZ3aWRlMi9EQU9qbjhIMFNGWDEyZm0wUVJCV3BIST0iLCJtYWMiOiI3N2UwNTBhNDE4ZTY4NGVmZjNiNTZhOGNiYzY2M2E0MGYxMDkzMDMzOTk3NWUwN2VhOTEwMTU0MWQ5MmFkNmJkIiwidGFnIjoiIn0=	eyJpdiI6Imp1b0diV1RaYU1lTlh4bnREZUxuYWc9PSIsInZhbHVlIjoidW9IQUd0bmRQN3hzRVJMQkZkbmxuUT09IiwibWFjIjoiMGQ2ZDFiZjAyYzk0ODVkNDcxYmRmMDU2ZTczZmIwMGNkMDQ1YzRjM2IwYmI4M2RhMDU1NTg3ZTQ5MjI4NjIwZSIsInRhZyI6IiJ9	\N	eyJpdiI6InpDWjRQTDNDenNQQVFTSk9HQlNqT2c9PSIsInZhbHVlIjoiN05VVEMrSkRYVHJLam9JUEdpTE91UT09IiwibWFjIjoiNWJjNTRiMjA0YTlhMzJlN2I5OGMyNTBkNzg5M2UzODE5NjRjYmQ0ZTc4YmJiODY0ZTRlYTUzMzVlNjc4NmEwYiIsInRhZyI6IiJ9	\N	eyJpdiI6IktSTVduUUU3dmo2R0gyckJXMzROSmc9PSIsInZhbHVlIjoiL3VMS212Z3VObWIvM0hPdkc2VWlzK3R0dERNejN3M05BWllydHhpRzlTST0iLCJtYWMiOiJkZTcxMzU0YzRkOTE4OTE0ZDZhZWI3YjUyZWNiYTI3Y2UxNTZkYWY2YmU4OWI2N2Y0NDY5Mjg1ZDE3YWFjOTBlIiwidGFnIjoiIn0=	55102-6249	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	7	7	2026-10-27 08:43:12	2026-12-14 15:08:06	\N	Ricky	Cruickshank-Schoen	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	d7bf494e50ea2d1a864bdccce142567c466e3900e74d4f5e50fa381b7a6bf6cf	76bafcd1cd8bedf33cf7a212c335d25a01710a86b41077d5bd4d941476665484	\N	\N	\N	\N	\N
36	OH-AI-00018	5	104	15	Towson	Tony Jenkins	eyJpdiI6IkFWejJmRWgzUlZUSzJBeFRjaTE5bmc9PSIsInZhbHVlIjoiNG5sRFZhVmtBWFFtQUx1VC9xaGNtN0JjaUl0eHdaVmRPVEQ3RnFQNW1HQzlGK1pNLzcvQmRpQ0swZGpid1RJVyIsIm1hYyI6ImI4NWYxYmM2MDA4ZDdkNzgzYTAwNTA3ZjU1OTc1MjEyYjc2ZGJjNTg4Y2MzOWIzZmQxMmFjZTQxOGExZjc5YzciLCJ0YWciOiIifQ==	eyJpdiI6IlhwLzRPanpCZHROL05VVUdLcGFXZVE9PSIsInZhbHVlIjoiZnkzbXkxaUw2QVQzblBlQVYycTBhZz09IiwibWFjIjoiYjFkODllZWM0MDU4M2VhZDY4YWNmNjBhZDk3ZDU1NjUwNTlkOTMzMzQ0NWZkZjMyYWVlNWU0MTM5N2FmNzRlOCIsInRhZyI6IiJ9	eyJpdiI6IjdtRHp5R2grTjQzTk8yeWpBTUVlV3c9PSIsInZhbHVlIjoick80M1FCaG9JcForeVpVRFFsd211Zz09IiwibWFjIjoiNGRlYmRlNWU0MDg2MjZmOGYzYWMyMjI3OWM2YzhlZjAwNGZkY2FlNzlhZDlkYzQzNzlkM2YzMGUwNWM4MDQ5MCIsInRhZyI6IiJ9	eyJpdiI6InBjT01GZVhTRFltTDFCUHh4MW02WWc9PSIsInZhbHVlIjoieWxrSk85blZHbU4rYlJOdVRDb3lrUT09IiwibWFjIjoiM2FjOTE5NjVkODYwNTljN2NjZTdkZmQzMDMwMjliMTgwZTc2OTJmOTQ2MTE5NzEwZjIyYjhkZGRiNzg2ZmI5YiIsInRhZyI6IiJ9	\N	eyJpdiI6IjJkUGdaMEFGU3BOME9ka1U0ZU42eWc9PSIsInZhbHVlIjoiczRFNDBlcW1MS3pxQWg4WkdsaWUvZz09IiwibWFjIjoiY2Y4MjY3NDNiOGQ1OGIzYTUxNjJlYWRhMmU0OGZhYzFmYjk4Nzk0ZWIwMTVjYzFmY2I0MGM0MjQ5MmU3MmQ0MSIsInRhZyI6IiJ9	42710	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	7	7	2026-10-27 10:10:29	2026-12-14 15:08:06	\N	Tony	Jenkins	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	8fb4819f13e636258e14726a4e13382f27847726a35bff2a5b3f68b64790ba39	30c7fddda6bbd86a3a63f15ef6dececc24857534760435663e6460939ff5d69e	\N	\N	\N	\N	\N
122	OH-AI-00061	5	104	\N	\N	Ramesh Kemar	eyJpdiI6IitkTXJJVkZqYUpjMERCOEl1cTBkTnc9PSIsInZhbHVlIjoiMXovbXJJbWJxV3Y5ekRIaWhzTCs1VFpxNnR4a0NBd2VFZUdlc2RtRVhMbz0iLCJtYWMiOiJkMDE3OTc5ODdkYTgxOTYyZjQ5ZDA5NTRlODY0YWJlMmRlYmZiZTMxYjhlNzhhZWYzNGEwMTlkODBlMmRjZDRiIiwidGFnIjoiIn0=	eyJpdiI6Ilhoc3NnN1MzTHpHeUQzUEg3dCtDN1E9PSIsInZhbHVlIjoiZlBNWHN5YnlvTXp1eE5ZSUYxQVpSUT09IiwibWFjIjoiZjYxYWFiZjE0YmNjMDVkMjRkZjA1ZTczN2ZlMDJiMDRiZDY2ZjUzZDFlNTRkZDkwZDcwZjU1MTA0YmJmM2Y2YSIsInRhZyI6IiJ9	\N	\N	\N	\N	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-27 10:52:14	2026-11-27 10:52:14	1	1	2026-11-30 12:28:14	\N	7	2026-11-27 10:52:14	2026-12-14 15:08:06	\N	Ramesh	Kemar	7	93	\N	\N	2026-11-27 10:52:14	2026-11-27 10:52:14	1.0	t	\N	0	\N	\N	\N	\N	\N	6e53c0ad9a3a4314ba3132fb01e51cc4baa2ce418f7531dc51899cc90465f4a1	3895f2508012afe6928cdf91803588e2746a598a591a679a43eda402150964d7	\N	\N	\N	\N	\N
57	OH-AI-00019	5	104	7	Delhi	Ashish	eyJpdiI6IlRTNVNwbFd4Zk1BT0J5RGNLQUZmUnc9PSIsInZhbHVlIjoiMlNFODdnVUJONExEeGhBTlJ6Wk04QT09IiwibWFjIjoiZWJmMjFhNGZkMGUxODMwZWY1N2RhOGY4NTlmNDU1YTUxODQwMGNjMGI1MTVjYmQ3Mjk2NDAyMjRlMGU1MDY0NyIsInRhZyI6IiJ9	eyJpdiI6ImRnR0c0cFNWMnFkWW1CT0dRbzBnOGc9PSIsInZhbHVlIjoiSnN3L2lIcTdsanIvQllUYnV5Z1MwUT09IiwibWFjIjoiOGI3OTJmM2VlMjA1OTBlMGFlMTNjODA0OTMxMzQyMjQ5NTVjYjFlZTYxM2Y5ODBjYWFiZTkzZjM4Y2VhN2IyMSIsInRhZyI6IiJ9	eyJpdiI6Imw0aHdpTFFlTlFUUUNZT29mNm53RHc9PSIsInZhbHVlIjoiT1A2ZFZjSkMzK1FNT3FPazloMTJjdz09IiwibWFjIjoiMzdlYzk0NWNiMzE2ZTA5NzczYzc0ZTY0NGM4MGNjZDhjYzhmNWM2YTY0MjVkNTU4ZTU4NzA2ODFlN2ViZDUyYiIsInRhZyI6IiJ9	eyJpdiI6InZiOFhJTTBYaEptNS9oQlVCaGxJTHc9PSIsInZhbHVlIjoiVWZLQ2NjNzI2b1puWVlscSsyOTdXUT09IiwibWFjIjoiMjFmOGQ3ZTcyMmUxZTMzYjk3MDM5ZTA0NWJkMzE0MjFhNmRiNWYxOTM5MjhjMzEyZDc1OTViNzUyMzQ0OTE3ZSIsInRhZyI6IiJ9	\N	eyJpdiI6Ik5Zck0rUzNXVlpOaXFuTWdubElHTHc9PSIsInZhbHVlIjoiYU00Zy9iYVVIRzU2SzJKdTZIeExudz09IiwibWFjIjoiMmQ3ZDhmNzhkOGI5OWM0YzUwNGJhNTQwZWE5Y2Y1N2U2YTIxNmQxNjAxNWJkOWVhOWJmZTFlMzJkMTNlMGIzNCIsInRhZyI6IiJ9	879879	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	7	7	2026-10-27 18:05:06	2026-12-14 15:08:06	\N	Ashish	Ashish	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	a2806c09b90d36c71852119edc3991e62dc723156868497b358a89e3fb725aec	9dc9019d7ac86cb986629e1e86f990073527de2b0580285dc2614c26197fecfd	\N	\N	\N	\N	\N
58	OH-AI-00020	5	104	7	delhi	Rahul kumar	eyJpdiI6ImJGWjQ0TEV3em5IN2dEMEp3MnB0OEE9PSIsInZhbHVlIjoiNkV6N3VMUmQ3K3VHTXFieE9aaFc5bVcvNzArWEJQOUpqcVk4QWU3UFNrMD0iLCJtYWMiOiJkNmYyMzFmYTM5MDExY2M0ZWJhODdiZWU5MDM2MTFkMzY3MzMxMWFhYjJhNGJmZTAwODY4MDg0MWVkZGFmYmY2IiwidGFnIjoiIn0=	\N	eyJpdiI6IlpoeHZyUUFmY2xMR0k1VFNqdVpheFE9PSIsInZhbHVlIjoiSCtneVJxREQxVXErQmUybkxCdHhwZz09IiwibWFjIjoiNWQ5NjIyMjEwNTYzNTM4Y2UxYTlhNjQ0MjFkZWFkNWVjNjM2N2QwMDA2YTgzMzAxZTcyOTA5YWE1ZWE3MzgxNSIsInRhZyI6IiJ9	eyJpdiI6IkdaVUNuWkNwS0FENVMvdjJoM3p0NXc9PSIsInZhbHVlIjoiSjVxOTA5a0FmL2JiOTVxQXMwVnE0dz09IiwibWFjIjoiMGExZGJhZGZiYTM0OGNmYmZhYjMzNGJlNDA4YTFmZDgzNWQyODgwYmUxODhjNmFkMjAzNmQ0NjU0NGM1NTAxOCIsInRhZyI6IiJ9	\N	eyJpdiI6InhBeFlDOUE0MUN2UFpKdU1YWGo0VkE9PSIsInZhbHVlIjoiaVI0aW1XalIrK2llMTFIanFFaEkwUT09IiwibWFjIjoiOTZmNWQ2NTVjMjRkNmE1NTU5NDM0YzgzMDNiYjRmYWQzZGQ3MGEyYjZmMTkwY2YzOTYwNDk5MzcyNDYzYWY4MyIsInRhZyI6IiJ9	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	2	\N	\N	7	2026-10-28 06:37:49	2026-12-14 15:08:06	\N	Rahul	kumar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	1605871d7c3b052084c1fcc8dc8d48f1e3eef6a61c3fbc1fa277638b17c8edb2	\N	\N	\N	\N	\N	\N
61	OH-AI-00021	5	104	7	New Delhi	Arupa Lahiry	eyJpdiI6IkhTZDNRNHU3U2NDa09HNkgwdDhPUkE9PSIsInZhbHVlIjoiVGpxb2lJa2FlNzNkd3Azdk9jVWFuU3NzaHFDNnBXREVIK3YwRGhBU1lhcz0iLCJtYWMiOiI0NmQ4MzQxZjQ2MWM0NjViODM1ODUzNzJiOWIyNjUxMmY0Mjg4MDE3ZDM2OWJiZDQ0M2FhN2VlZjNjMGE5ZDU3IiwidGFnIjoiIn0=	eyJpdiI6IjhMQy95NzBYbVUzRDR4Yks3ZEgrNlE9PSIsInZhbHVlIjoidkl2TTF1eEsxRi9xVWtOMEowa3hWZz09IiwibWFjIjoiNDE4N2YwZWYzYjkxMDUwN2RjNTI0MjQ5YWMzYmY2MjdkYWE4OGE5MzBiYmFjYjgwZDMxYmFiZWRlYjQ2MWRmNiIsInRhZyI6IiJ9	eyJpdiI6Ik55WjMydjJwTkltNlpPVW1MOTBvOXc9PSIsInZhbHVlIjoiVUtLMjV6TytZaG5XUWQ1TW83SG9sUT09IiwibWFjIjoiZTQwMGYxYjk1ZDBmZGZhZjBmYTQ3MzMyZWY4Zjc2NTU2MmY1MDM3MzA4YmIxZGNmZTlhODNhMWU3MWZhNDg2OSIsInRhZyI6IiJ9	eyJpdiI6IlpFdXcraDlWejlDQ3ExdVgwa0dremc9PSIsInZhbHVlIjoiSFg2RGcwQ21hZmswUXVWU1YzUGRRZz09IiwibWFjIjoiZjk2ZGYyMjM3Nzc1NzFiMDgxNmZkZjM1YzA2YTU5NTI4MzMxNzExZjJkNjJjNWU0ZmY3NmIxNzI0OGZiYjg2ZiIsInRhZyI6IiJ9	\N	eyJpdiI6IjJNMlR6L2Q3WkhQcXFuQ2ltZXVsVVE9PSIsInZhbHVlIjoiSDhjMHA0UXQ5bzZZS1habnB4UE0vWTJVODJMRFp0eDZZT3ZTWFpxbUlYOFhKZ3ZYV2NVa0R6ZTdOQ041SFhyRTA3L05lSUs1K1VaVTAwQzkwNHprRzhjQTRNSnh0K2g3a1l6bzFyOEpIVkd1NGlSMG9iR1FpZFZSb011ZkZyVFQrUU84QWswUXV4SVNBY3ErZ0VSQXZBMzhRZUFnWXdIaGpTZXdnZXFkSnZiUG52OEFkaGNGYi9XSGN3TjdHQ1FaIiwibWFjIjoiZGIyY2EzMzE2NWRmN2RkZTQyOWFiZWI4OGMwN2IyMjBhZmI3ZGM5YmUzMzczMGU5ZGViODJmMmExNDIwYWE3MCIsInRhZyI6IiJ9	110019	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:22	2026-12-14 15:08:06	\N	Arupa	Lahiry	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	900f30b653f277eb79a456178a9ed9ce32d6ab8d4ac9190aced0538b5e980da6	895782981e20ce12fe91d24688b40c0442e14f8486f58a305d7a5ca46fd2c8c7	\N	\N	\N	\N	\N
62	OH-AI-00022	5	104	26	Puttur	Dr. Bhavani Shankar	eyJpdiI6IkQyS3JxdUdyNmk3YmpzTGhqT1h6L0E9PSIsInZhbHVlIjoiTVM0NXVUek10NHNQa0FVSytTT2R3bUVmSHdYRFZtV2ZraFNLK2EvYWRpOD0iLCJtYWMiOiI3ZjAwZTFmNTE2MTU1YzA4MDY5YTRhYTc3YzRiNWY5NTkxMTg3NzAyYjA5ZTA1MmE5MGNhN2M0OWQ4Mjk5MjhjIiwidGFnIjoiIn0=	eyJpdiI6IlBCNFk3aGdDMUN4K0NLWFhhVzFFS1E9PSIsInZhbHVlIjoiMldVd0RyTWIyd0UxRHByZmp4akJyN2RtNWNLVXp6QlhaQ1JvOHNtVkJMZz0iLCJtYWMiOiJhMmY2Zjg3OGRiZWRmMjc1OTI0OTBmNzcyYjFmNGZhZGZiN2QyMjhmZDQ0ZGY4NDJmYTM5NzhjOWE3ZWJiOGNjIiwidGFnIjoiIn0=	eyJpdiI6ImhkSDhKUFVqNkRSNkVGTndja1pmN0E9PSIsInZhbHVlIjoiWnNuM2lGa25MdjJRRms2MTlGYWh4UT09IiwibWFjIjoiYTNiOTlmMGY0YzMzMGEzMWI4NTBiZGU0OGE0ZTcxMjBjNDE3ZDRhZDA5YmNmMmUyYzJlZTgzYTdlNWNjZjBiNyIsInRhZyI6IiJ9	eyJpdiI6Im53RjdFME92VEt5MitsdU1PNi9nY1E9PSIsInZhbHVlIjoiR2NpS3kybXRTa0QrOG5OYmROa3VzUT09IiwibWFjIjoiMDc4N2FlYTRiODM5NjQxZWFiMGMyMGUxZTNlYjMwZWFiMmEzNzY1ODA1NzIxOGE5ZTI1Y2E2NjZhNDcxZjBkOCIsInRhZyI6IiJ9	\N	eyJpdiI6IkVBN0Z0V05JeHRSazVodmdzMXZVVmc9PSIsInZhbHVlIjoiOWFnS2dBU1htS0c3VFIrYTM5WlBCQ2Z3M3FuaDRRZVVKcjFvYkNzWU5LT0VJMnBxbjFzMTFIVEl5L0QydDh0NjdDMHRUekJjWjMvbVpwNThjbFhnQURHaUxvNmdIc2UzOFlkZnRMcU9PSkhXWlVxMWgyTHMyb2haYkNobkZ4SGtiQ1k2VnhDSHVVSW9rTVdDV21rWDdRPT0iLCJtYWMiOiI5NjIyM2RiNzVjYjQzOTRjZDdlMWVkY2Q5MWNkYzlkODMzM2M3YmM1OTkzMmI1NWNkYjE4YTc1YzU5OGNkZjU4IiwidGFnIjoiIn0=	574202	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:24	2026-12-14 15:08:06	\N	Dr.	Bhavani Shankar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	98372b6b738a7b7f87d8590b2161184979cc69840633fd104059d72109e05039	a99e982c299666cab424f0ced60ac889b26bc915d568cdb9f5e9800cf090ebde	\N	\N	\N	\N	\N
63	OH-AI-00023	5	104	26	Tumkur	Nilalaya Nritya Kendra	eyJpdiI6IlJxQkU4VmFYRUZ5RTV6VXNMbVloYmc9PSIsInZhbHVlIjoiRG8vZ2JkTFlwcjF6RTJ2YU5oN2FnYjhsSVVKMkU0YjI1c2J2R3paSUM5ND0iLCJtYWMiOiI5ZTQyMGFjNzNkNjZmMTIxYjg2YTExYWRhZDVlYTI3MTcyZTlmYTkxY2IzZTJlMzRkMTE3MzRlYzM1ZDVkMjA2IiwidGFnIjoiIn0=	\N	eyJpdiI6Iks0RVVOcHZmeVNjc2h6bnpDOElkMGc9PSIsInZhbHVlIjoiN3lvQ3Z6RnVLT2VnRFdhbzhJNkZqZz09IiwibWFjIjoiMWJiZDBiZWI3ZmUzYWNiZGE2NWEwZmY1OWU2MDhhMWQwMzAxYTYyZWE4ZTU1ZjJjYWJmODMyMzIwOTZmODdhMCIsInRhZyI6IiJ9	eyJpdiI6Im9OTkMyL0RNSHhZSFJsOW1teVRwZHc9PSIsInZhbHVlIjoiS3MwSG9Id3pkRC9hVVFLMWZ3blNZdz09IiwibWFjIjoiNDIwNjhjNmE4ZThmNGQ2OGEzMDg4ZDJkZGZmNGNhZTI3YmIzMWJhYzQxMDJmYzk2OGUzNDgzZDEwYTE3YjhlMyIsInRhZyI6IiJ9	\N	eyJpdiI6IkFucGt5WkFkOHl6bnBWQlZKU2FRSUE9PSIsInZhbHVlIjoibXZGNk1JcTZ5ZnVBbWlyL0lBKzVGQzVuNUR1ZmpLYVhJeHIxbDFIc0luc1NHYkRyRDRES2M2NFJkNVhFN2RRTVp5ZFFWd1hmMjkwOTQvYlRyTHdpaWtZUk5NcVZlK09jcnJTWlZMSlVyaVE9IiwibWFjIjoiNmM2YzdhYTEzZTdmNWIyMmFmOWZjNGVhOTA1MmFlMGUwNjZiMTdlMjRjYTE0Yjk3Yjg5OTM1OGNhZTI1NjI3YSIsInRhZyI6IiJ9	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:26	2026-12-14 15:08:06	\N	Nilalaya	Nritya Kendra	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	54f1ab5106b7bb144a25d36252538a3dea312b58f13f6104a9b56d50a88edc92	\N	\N	\N	\N	\N	\N
123	OH-ZCC-00123	8	104	\N	Patiala	Mrs. Gulshan Kaur	eyJpdiI6InRkYmpWczFhbFh6ZkI3UFdnVzV2cFE9PSIsInZhbHVlIjoiV1k4anRCM21Wbmg0TThMUk4zeXZlODhmUjZSbk9JTEFZb1JDTUZ1ZUZXaz0iLCJtYWMiOiJmMDI1YzVhMjRhMGEzNDQ3NjUzN2IzZTgyNDA0MGI3ODA0ODM4YmJmYzdmNDE1ZDY3NGY3NDQyNTFjYWVmYzEzIiwidGFnIjoiIn0=	eyJpdiI6Im5ZSDlFZ0xlS09SQzAzL1NiS2VYZGc9PSIsInZhbHVlIjoiR3hkTkFrY0tHUDVIdDBwSkY2VS9DZz09IiwibWFjIjoiZmNiMWJmYmUwZWY4MDM5ODU0N2U5N2E0ZmE1YTg2MTMyMWY3YzI5OTJjNjIxMTFhZjU5N2JiZTQ5ZmZlNjc0OSIsInRhZyI6IiJ9	\N	\N	Asst. Director Admn	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	2026-12-14 15:12:43	\N	\N	2026-11-28 08:07:25	2026-12-14 15:12:43	\N	Gulshan	Kaur	\N	\N	North Zone Cultural Centre (NZCC)	\N	\N	\N	\N	f	1	0	\N	\N	\N	\N	\N	335feb8cbc9bfa2fcd6630a131be658c68699644d901e29a3e4c16168db4988f	7ccb10d2f700d224c57b7873013592abade9da58334d30d4325aef6e7d39b0ef	\N	\N	\N	\N	\N
64	OH-AI-00024	5	104	24	Mumbai	Dr. Sanddhya V Pureccha	eyJpdiI6Ik45OXN6OXZFL0w4aUphMDc5bHVvR3c9PSIsInZhbHVlIjoiK2FVTlpyL2pUSVVQUi84VXc3VlFST0NHYWxzMkhIZTF3aDFlMlJjRThsWT0iLCJtYWMiOiJlMDBhNGY3ZWFiYWU4ODFjYzVlNDc5NDM5MWIyNmQ1NGU0NjkxOGEyOTVmOTMxMjcwMDlkZTA4NzdjM2UxYWY0IiwidGFnIjoiIn0=	eyJpdiI6IlFNKzNjb0l1MStlODRGcW5hZklPS0E9PSIsInZhbHVlIjoiTlNTUVVkMiszNVRHTXp0bWM2SEFCR0VXT2ZSR2h4dWJWYytNcEVJNnM4Zz0iLCJtYWMiOiI0ZDIzZjVlOTU2ZjcwMzY3MTk0NzQ3ODIxMjQ0ZjQ2YzllOTE5M2NiOTk2OWFiYWExNTE0MGM2NTUyYTlmYWNhIiwidGFnIjoiIn0=	eyJpdiI6InZUNzV1UFdJMkdiWXdKa3ZyR1FDMVE9PSIsInZhbHVlIjoidmRvcmJxMG9BV0ZZZmFhY096MGM2dz09IiwibWFjIjoiZjNmZmEwZmZkMDg0NDZiNDFjOGExNWFmN2NhNzIxZDkwODBkZjBjMjM1ZjBkMjA5M2I5NzkxNzJlYjU2YTRjMSIsInRhZyI6IiJ9	eyJpdiI6InpQdG9tNEt2elJGUTVRWGRIMmk1M0E9PSIsInZhbHVlIjoiR0VVZytNWE1FQ3BQc24yWHUxaVg4Zz09IiwibWFjIjoiMTU1ODJiMzZkNTJjZGIyYjhjMjE0NjI2Y2UyNjM5YTI2ZDk0NTYzOWZlMzcwZGQxZWVhNmY4MDlmMjM0OGEyOCIsInRhZyI6IiJ9	\N	eyJpdiI6ImpzUklLMElxZUxaNG95MC84OHVWd1E9PSIsInZhbHVlIjoiNXlyMDVNTXVJK3RsV3JYVkFWQTJZdW8xbE05MGg5TDJJdEVXNGN4NVgvbnBuYjUycE4vcFVPK0dvRkVuK1N1NHExMlk0bnpGVnI5US9WcjFhdldUTHc9PSIsIm1hYyI6ImZkM2Q0OTZkNWE1NDFiY2RhMGM1MjQ5N2E0MjkxNzk4MDJiNDEwMTAxNDc4Njg4YjQyMzY3YWZhYjcyYWU4ZmEiLCJ0YWciOiIifQ==	400028	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:28	2026-12-14 15:08:06	\N	Dr.	Sanddhya V Pureccha	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	8650f81608602802e3b11551fb6f1bf7025fb128ed5520096587aae66b5c0787	f6846cb4171467399d92c9f43e3f83db49aab17336957406fd13987dae3269af	\N	\N	\N	\N	\N
65	OH-AI-00025	5	104	30	Chennai	Dr. Swarnamalya Ganesh	eyJpdiI6IjZody90R01BaWlvWi94VE5BaExwdkE9PSIsInZhbHVlIjoiKysvY09DWG05c1doeHBpSCtRaHpjK1NaenhqWTAzaUVIbW1Hdy9kZ2NUQT0iLCJtYWMiOiI1ZTdlMjIyYTFlZDk5NTQxMzUxMWQxN2JiZmJlMTJlZDc2ZDVjODFiNmU2MGY1MDYyMjgwODk3MzZmYmMzMTY5IiwidGFnIjoiIn0=	\N	eyJpdiI6InpoSEFoK0RPSmJJaHFjMmZpQk9rb3c9PSIsInZhbHVlIjoiK0dkaWFZeWphdHkxSVQxUnlienp3dz09IiwibWFjIjoiYzVjMmQxNDFmZTJlYmI5MTc1Zjk2ZjdjODFmMWVhN2Q1MmE2YTNlY2I4NDllYjE5NGQ5MDk3ZjExMGY1YWQzYSIsInRhZyI6IiJ9	eyJpdiI6InErTmJTRU5BNVhuVy8xbDRTVlE0NGc9PSIsInZhbHVlIjoiaXBSZ3dOZi9BSVMxejVnSmg5ZFNlQT09IiwibWFjIjoiN2YyYjg5MDBkOTI5MzEzMTc3NzQ2ZTU1MTU2MzM5Yjg1ODBhNDZjMGM0ODNmNzg3ZGMwMzdhNmJhYjliOWI4MiIsInRhZyI6IiJ9	\N	eyJpdiI6IlVGYnZIWHZsRUxTSmZheStBMC8wMXc9PSIsInZhbHVlIjoiemZHdFBLNGhkMzN0bHJIdm9UcmhLdk0yc1pNYkprOW5YM1ZwM284SGc3cStFOFphak9BWlQ2T2ZCazBzeXlIZ1pLcU1NM3lxU0E1VmVFcit4VTAxdGc9PSIsIm1hYyI6IjUwMzZiOGVmNWZiMTJiODNmNzE4OTgwODUwNWYxYjVlMzA1MmEzYmU1NDY4YWVlODMxNDFhNTAzOGIzOGM3M2EiLCJ0YWciOiIifQ==	600035	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:30	2026-12-14 15:08:06	\N	Dr.	Swarnamalya Ganesh	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	2ee23bf7e87dcb0cf8b5dc0079080256bbd8aecb1431ff628c7402c9bdf5118d	\N	\N	\N	\N	\N	\N
66	OH-AI-00026	5	104	7	New Delhi	Kalashree Janhavi R Birpalia	eyJpdiI6IlRUeERkTEIxanlsbkxtYkloVk9PMVE9PSIsInZhbHVlIjoiMURnU0k5NUV4VXJQYmhQM1d3ZTZtRWNyQlBLMGhnRW9PdzRuRFpWMHZVcz0iLCJtYWMiOiJhYTMyYmRlZTBhYjY4YzgyMjA3MjY0YmVjODBkOWJlZWRiMTM0Yzg1MDdhYjk1ZGUzMDdiMmZhYTVmMjY0YjlhIiwidGFnIjoiIn0=	eyJpdiI6IndmaVhQbzFrZEsrQkZPaEhXU05YRVE9PSIsInZhbHVlIjoiQjdNakZUeHpDQWJucTRxNlp0bE5OUT09IiwibWFjIjoiZDQ0NmQxMjY2MWYzYjQ2ODNhNWE3ZGM3MWM4ODEzNDMxZjc2MWFhMTM0ZWMxZjUzNDY4MGNkNjFjNzUxNTFmZSIsInRhZyI6IiJ9	eyJpdiI6Ii9DMS8xcEw1QklLVWYyTm0zVTZpRHc9PSIsInZhbHVlIjoiUGNzRGd6SjNKaThhL1owajBCTU5kUT09IiwibWFjIjoiMTlmMmI1MDliZGYwNDM3OWE4YjUyMzFlOTkzMjVhZTQzNmQzYmFkYmI5ODVlMzU3ZTc5ZmYyNDRmNjRmODM4NyIsInRhZyI6IiJ9	eyJpdiI6IkVTcldBMzI0TnEzWk9FKzFTTm84Vnc9PSIsInZhbHVlIjoiNVZDb2Z5eGgxcjYrZ01jU1o0aXNxQT09IiwibWFjIjoiNjRkZjBkM2RkMzE2NDQ4Yzk5MzQzMWZmMDI2YWRmZGZiZWEwNjQwNmY5ODlkNGM4Y2FjYmEzY2ZiOGRkMGZlZSIsInRhZyI6IiJ9	\N	eyJpdiI6InpoRXRvRHFibldRS2U1bjRmK3VydEE9PSIsInZhbHVlIjoib2VuWTl2S2YxR3RGMG8ySk85UTl4YUhsaGI5cUtiajhCMnd2RXNwa2tXSVFManVML2FESmdUeXNRN09nZ2hzQ1paWFFjN1QrUndhYVRkREh2eVkrVXc9PSIsIm1hYyI6IjQ2NTE4M2NjNTgzMmNlMGI0NGQ4ZjMzNTcxM2JiNWM3M2QyNGZjMmNkZjNlZDQzZjljOTE4NjIxZTYzM2Q4MTUiLCJ0YWciOiIifQ==	110016	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:32	2026-12-14 15:08:06	\N	Kalashree	Janhavi R Birpalia	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	51341103d2d176c7515606927ea7d2e0141aeec85af95386273bfc7f407a82fe	d3429997c15cff29e7c60fc629776235c495b389e7ac0e4aa5fcd2c16cb15ac2	\N	\N	\N	\N	\N
67	OH-AI-00027	5	104	30	Chennai	Sathvik aa Shankarar	eyJpdiI6ImN0TVlJQ0NlbnlYamIrNlVjenBONnc9PSIsInZhbHVlIjoiUktmRklwYmNkRUgrbFhnbVVUdldBL2x6Zy82aHZFcHNCYk13c3ZCNjBFOD0iLCJtYWMiOiJhMWQ0NGQzN2QwZDM3MzRkMGUyODcwZmNiMDUwNmI1MWYxMTMzYzEyN2YyZWRiMTJlMzE1ZmQ0OWFmOTY4ZWYyIiwidGFnIjoiIn0=	eyJpdiI6ImxSeFUrMUZDZWxud1JWTzVZSFJGWkE9PSIsInZhbHVlIjoid3dhbW9Xb1N5QkpFMGlBR0h4YjZLUT09IiwibWFjIjoiY2RmNTFkNzNhMmU0YTBkNTg3ZmQ4NGUxMTRmYTBlNjExMmZlMzNkMjJlMGE4YzgyNTU2MmM4ZWQ2ZmQyM2JmNiIsInRhZyI6IiJ9	eyJpdiI6InQzSm9NTHJpbEtyV1RPdERFczRVYkE9PSIsInZhbHVlIjoiRzZnRVJIYmFBQUg3MjJieUVTL3VxZz09IiwibWFjIjoiMjRkZThmZDdjYjcwN2VjZjk0M2VhODE1YmQwZmVjZTY1YWJmYjRiYWFjZjk2ODE0NGFiYzQ5YjY5OGNkOGE1NyIsInRhZyI6IiJ9	eyJpdiI6IkZvR2REc1ZrcHdLRTF1Y3BPbGZsenc9PSIsInZhbHVlIjoiVzUxTkhRRlJBaDBqTnhsdVpYVHlVUT09IiwibWFjIjoiOTM5MjM4NDAyNTk5YjQ2MDMzMjlkN2ViYThmYTkyNzA3NzFiNzMzNWFjNjRjZmIxZjNjYzAyNDFkOTUxODRhYyIsInRhZyI6IiJ9	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:34	2026-12-14 15:08:06	\N	Sathvik	aa Shankarar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	e910dced166feaaa77c541fc69c8ddcb9ce798c28350aa7350cfddfeb0512753	8cb97190cd5e028d11c6607c30d6f60ab662d0bf6ca43a0a4431f34ddf42ba72	\N	\N	\N	\N	\N
68	OH-AI-00028	5	104	7	Delhi	Saroja Vaidyanathan	eyJpdiI6IlV0c2gwRkNyUXBSU2U0cnF3WkNGQkE9PSIsInZhbHVlIjoiOE45S3hlVjNUOHNuWmZPQU1uaUNURHovd0lld2tlQ1pQd0ZTaVFZenpXOD0iLCJtYWMiOiJiZWNiNzAwMmI1NmY1MjNhNGYzNDk2YmE3M2Q3NTc4MWI0MDhlMDQ0MDdlYTg2ZWNiYTUyNjM5ZjQwZDg5MTE1IiwidGFnIjoiIn0=	eyJpdiI6ImJINjJtdzNNNEw4YU56ZWtNZklOb1E9PSIsInZhbHVlIjoiRWNDNkcyYlZ1SStjcHovUnphMVB1bUdDcHJmMzJnQWlmR3g1ZWRNMVBYcz0iLCJtYWMiOiIxNWIxOGUzMWY5OTI0OTVlODczMWM3ZTUwZWRiYmMzYmU1NjYzMGM1NTg0MzdjMTAzZGViMTQ3YjE3MDc1MTVhIiwidGFnIjoiIn0=	eyJpdiI6InVzTU1mYm80Z3RhOFNWcGl4TS81Qmc9PSIsInZhbHVlIjoiMW5VbEZsTXZJT0V5c3Q2WkFQeE5jdz09IiwibWFjIjoiMzIzNmQzOWQ0MWM2OWNjNTQzYzNjNjljOTcxYjllYmYyNmEzMmQyYjNhNTE2MTRjODk3Y2JlN2Y2MDVkYTQwZiIsInRhZyI6IiJ9	eyJpdiI6IjZCYmdOYklqc2xOcUdQRkk5L2tqY1E9PSIsInZhbHVlIjoieDJibVJQMkVheHFaeGx2RXl2UlVnQT09IiwibWFjIjoiNTFmZWUyNWExYjdhNTY0N2NiOTdhM2EyZDk4NTlmZTU4NDljNjQ5NDU5ZTIwNGYwMzRmODQwYTVlN2MyYWU1MCIsInRhZyI6IiJ9	\N	eyJpdiI6IjZwSDYzN1B3Qm1XS0ZKVWYrNXJPbmc9PSIsInZhbHVlIjoiWEJPN29IUU1jcStjZ0VxZ3lYQ3Uzd2dEbVNGbTByTFpVMzdhQ1dGZ29Xb0VFS1hXTjUrWDFLcisvMWZTb3Q1c1NOdVMvU0dlTUJzVWVsOEM1U0VESnc9PSIsIm1hYyI6ImI3OWNmMWRjYTU5NDczZGI5ZjcxMzUxYjJlOGNiOTFjYzVmYjI2NzI4ZWNkMWQzMDBlZTlhZDQzODk1MDA4MjEiLCJ0YWciOiIifQ==	110016	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:36	2026-12-14 15:08:06	\N	Saroja	Vaidyanathan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	8e1c5eccdbcb6246f2b05905280299928ea13a0000a08b027d9a7b7a20c310bd	b0b2cd28e17f8141353f54f2bfb312bb46839b572f2c3d7c23cc6f33d29b3043	\N	\N	\N	\N	\N
124	OH-ZCC-00124	8	104	\N	Kolkata	Shri Bidyut Sarkar	eyJpdiI6InhsTWY2YnRSMXNUZmtLeFhpb3RIeEE9PSIsInZhbHVlIjoiNTFaMWh6OTJ2TEQ1eXhaS2t2MjNPc3JmMmJuRlhqd3l6WG1ONHJxdWlYYz0iLCJtYWMiOiJiMDg5Mjc1N2UyOTE4N2EyYTM3OWU3NzMxOGYzNGMxZjRmMGYxZDcxYTBlNmFiMzMwYWVlYTQ2NDE4NzU2MGNhIiwidGFnIjoiIn0=	eyJpdiI6IlJ5Q3RqS0RPV2FUS2hLQVdieGkzYWc9PSIsInZhbHVlIjoialJrdmdDdDhRT1FwVk9mZFZyZlY3QT09IiwibWFjIjoiMTBkMjM0ZDhmYTFkNWRhN2EwZDdhMjA5ZDlkYTUzZThkMzkyMDQxMTM3OGE2ZTk3OTEwYzg5NjdjODFjNTcxNCIsInRhZyI6IiJ9	\N	\N	Section Officer	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	2026-12-09 18:05:34	\N	\N	2026-11-28 08:07:25	2026-12-14 15:08:05	\N	Bidyut	Sarkar	\N	\N	Eastern Zonal Cultural Centre (EZCC)	\N	\N	\N	\N	f	2	0	\N	\N	\N	\N	\N	842da7aee1bbe0d0763c783a208b91dbe9c4cc196c90842c295921c311ca6365	f74e25d505d80e218fae28673152f5ba16c938e845ab62dd1638cd7fe65e0777	\N	\N	\N	\N	\N
69	OH-AI-00029	5	104	18	Kolkata	Jhinook Mukherjee Sinha	eyJpdiI6Ik81M0ZneGsxZXFPaGhhNUppVjVUSVE9PSIsInZhbHVlIjoiT1Y3V0ZaY2ZBVUc5S2h2eDFlbDZuMHJGM2dLWDZyWWRrT1V0QklGdWZnQT0iLCJtYWMiOiIwMWJiZWZhZDA2ZjJiY2RkMzY1NzlhMzdhOWYyZDI3MGRiZDE2NTY1Nzg3MGIzN2U3YjQyYzMzNzI1ZmVlYzFjIiwidGFnIjoiIn0=	eyJpdiI6IlA2OVlxR3VWWHBpK21hR1Y5TS9yL0E9PSIsInZhbHVlIjoiSXJlUzN5akQ4Y1dQckNSRWw4eXNKQT09IiwibWFjIjoiNzlhOTQ3NDljOTNlOGQ1NWE2MTgyNDk1YzUxYjEyOTQ5NjliZGIyMWJjMjEwNjVmMGQ5MzEwOTBkMDIzMmU2ZSIsInRhZyI6IiJ9	eyJpdiI6IlpXem14dDdKQVZjQTJMTVFueWVhSFE9PSIsInZhbHVlIjoiTWw1VkRWcExKaU5STmpwd3NBVktFZz09IiwibWFjIjoiOWQ3ZmJlY2YxMjQ3NmEzOTJkNTlmYWIyNDczMjMzNGUzZDlkMDdjOTc4OGY2YzM0MzQ3YjI5MjhkNmY3MDUxMyIsInRhZyI6IiJ9	eyJpdiI6InpxT3NIZ3pUTlhEZncvOVlPMG0yV3c9PSIsInZhbHVlIjoiVEQ1dmdNSys2WGNFblEwMzhSYW5vZz09IiwibWFjIjoiNDE4ODQ4ZDBmODIwYjNlZTY0MjQwM2I0OWZjMjQzMDg1MmViNjE5ZjFlMmQ0MDBiMmE0MjIyMDQzMzM4MjVjZiIsInRhZyI6IiJ9	\N	eyJpdiI6Ik02ZDNnZEF5bElnQXl3MWhzU29ONGc9PSIsInZhbHVlIjoieEF2SFhVN3RPTzNRQjBoMzhJTExtZFVicGxIYkdGa0xiT0tJNVhtTGRrMXNRM3RCMnhtbHdUaU5QbjJsY0NOeWVRQmJOTDlManp5SE9mYTQ3WllkZ3c9PSIsIm1hYyI6IjJkZjlmYWU1MzVkNTQxOGNhMjk0MTYzNDlkZjk0MWQ3MzRiOWRkMjliZjA2YzdmM2Q2MjYyMzlmYWQ1M2M4N2UiLCJ0YWciOiIifQ==	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:38	2026-12-14 15:08:06	\N	Jhinook	Mukherjee Sinha	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	6ba148cefd92584f2c517bfde7c4f2f24432d5f5fc560accba4a3947880de451	868f2142aa49505acd394af50c5a138559c97c12d48c917a4cbd605bda75d6da	\N	\N	\N	\N	\N
70	OH-AI-00030	5	104	7	New Delhi	Anwesha Das	eyJpdiI6IitGSFE1ajFtYjU3MjB4enlJSFhzUlE9PSIsInZhbHVlIjoickRhenZOMTc3aERWWENPMGE5TnU5VXdhWHozdHFJMUNMNmtnaU5iTURvdz0iLCJtYWMiOiI5ZTE3YjdmMTUwNWUyY2NjZDE2NDZlNjYxMGQ2NDdkZDVlZjQyNTgxZGQ1YWFkMGQzMWM1NjFhNjdhZTNmYzQ4IiwidGFnIjoiIn0=	eyJpdiI6Ill2ZitrUnpxQXNIdDJHVGoyR2pvZHc9PSIsInZhbHVlIjoibjE4SlRZKzBQVDh5T24yQmtGUmU1U0tNdVVZS1pONnNNWHpESmc5WWh6cz0iLCJtYWMiOiJhZWMwNzljYWNhODE2YmI3ZDE0NWU3ZTc2YTc5ZWExYzQ0M2MyZDYwZjc3NjYyNDViODQyNThkMTk5YTc2YWFlIiwidGFnIjoiIn0=	\N	eyJpdiI6IjFmQnc3YURGRThIQlBSaXlkcWxBQXc9PSIsInZhbHVlIjoiSjl3b3VoeEYxWnZXbmtJMS9wTjRBQT09IiwibWFjIjoiODI5OWY1ZjUwMGE5OTA1ZjczMmQyOTE5NzRlNTcxZDBiMTYwOTU0MTAzYjkyMDlhMzk1MjhmNWZhMWVlNzcxMSIsInRhZyI6IiJ9	\N	eyJpdiI6InJ6SzNHVEZCY0JtZVEwbVRJNStURlE9PSIsInZhbHVlIjoiRGV1MmVXcElOODc2S0tTcUhVUm1jOVRDbzZSZFBIZGZBZS9MK0JWcEUzTjJwYzRGcEhCdWlBSmNnbVVCcFFCczh2aEF3ZVZLYUVQd2hxMDkvejNnT1N5MUYwRllHcDFiN3dWc3RsRE5PK1dVbWNCV1VJSEVGaUxLVmRYMlQwSTgiLCJtYWMiOiIyMTAyNTJhODEyNGJlY2E1ODMzNjhjMzEyMzJjZjlkZTAzZjA4NThlY2JiNWMzZDBhNjJkYzc2MDllMTFmZTdlIiwidGFnIjoiIn0=	110023	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:39	2026-12-14 15:08:06	\N	Anwesha	Das	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	2aa125510c47903a694c0392594af793471e06378ed3d7abb41511e11139e116	c1af2d7ceb8634013b1b76ae291793a16d7201528663889d4a430aa1c4a64d63	\N	\N	\N	\N	\N
71	OH-AI-00031	5	104	32	Hyderabad	Kiranmayee Madhupu	eyJpdiI6IjhtZW9Yb1RrdDNwNmRMSE83VWJlZkE9PSIsInZhbHVlIjoiVE5NQmZyWEU1bWZOemgzeDlmZy85TnRKdDVrOUVrbU1sT0paQm12akFiMD0iLCJtYWMiOiJlNDViOWM0ZGYxNjY0YTFlNzQ4MmU0NjA1NDkzMGEzZDUxYmFlYTE2NjNiNGJmNzU0OTcyMmRmNWZhZTI5MTE3IiwidGFnIjoiIn0=	eyJpdiI6IjBYUXR1UWljdXNQQW5hNi9XNmZaaFE9PSIsInZhbHVlIjoiVlJxb0RWeXRGZjdmUm01SHMvSUZNUT09IiwibWFjIjoiZTMyZDcyZWY0MmYyNDgzM2RmMTY5YTk5YTQwYzM4OGM1YzYzYTg0MGRmMGEwODU2Yzg4YjYwZjc5NzkyMGY5OCIsInRhZyI6IiJ9	\N	eyJpdiI6InRYR2RvY2p0L3IwMlVDL3I0L201a2c9PSIsInZhbHVlIjoiSTlwR083eCsvZEpkVFU3YXRwK1RpQT09IiwibWFjIjoiMTViOTRlZmEwNzQxN2Q5ODljOWM4MjgxNDg1MjY2MzRiY2VhMzUzYTJlYzM4ZDEyMjgxYmMwYmFkMDhkNTg0ZSIsInRhZyI6IiJ9	\N	eyJpdiI6Inp2VW9RbXorUUdiemg3NjFnaWVaZGc9PSIsInZhbHVlIjoiSncwd2E1TmNyZVZWRm9taUZGNU9SMTlrTk44R3U4OHhERmtTZWs2N2tZVG1QV25kbUh0bVZEWjU3OVE3eENpdURxRlUzc1hBNVdsMXBVNldUNEZ1b05NSXNxUjBpcXRkS3dsaWtTdHRSKzA9IiwibWFjIjoiMmU2ODM5YmE1NjkxZTAwNTBlYmFkZDY5Y2Q1OTlhMWJhNjA2MDhmOTcxZWYxODJiMjVmYWM2NzM0ZTRkOWQyYiIsInRhZyI6IiJ9	500034	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:41	2026-12-14 15:08:06	\N	Kiranmayee	Madhupu	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	f859285ed5f764938134245477f1daaa9741e4c2a0c630544a67fa97e816d043	156a689efd75e4307408571fff4c4a28cbae56a32172426f3a3012644bc05c11	\N	\N	\N	\N	\N
72	OH-AI-00032	5	104	21	Bhilai	G. Ratheesh Babu	eyJpdiI6ImJBbG5pV0ZaNEpaZ01ScUdhdUhxb3c9PSIsInZhbHVlIjoiY25DR0hRSWF3L3RmOFp2cFFkbzY2ekwxazJITlpCeWtGRzZDQWRWVXNmZz0iLCJtYWMiOiJlYzMyOGEwNjRhM2I3OWVmN2QxZWUyM2ZkZTkwMWMyMWU1Nzk3MWI1Zjc0MmVjMjg4ODhhYjlhM2FjYTU3NjgxIiwidGFnIjoiIn0=	eyJpdiI6Ilp6N09jeFZBT2JmQ2RnZHMwWU5HQnc9PSIsInZhbHVlIjoiK3VhWUVKNzIzemFyeUsreFJLMXU4QT09IiwibWFjIjoiZTQ4M2QyYzNlODA5YTllMjk4ZmRhMzRhNTFhOTM1NzYzODZiZjIzYjFhYTFiYThkMTRkODY4NTY2ZWQ3Njg1YiIsInRhZyI6IiJ9	\N	eyJpdiI6ImsweWpWZFphTm1zU0RLL3pxRGJaVEE9PSIsInZhbHVlIjoiaUZEcmtXOXJTSFNYYzdXTEFKdXhVZz09IiwibWFjIjoiN2YxNTRkNTEzOTdmOGFiMmNlZjJiOTZlYjQ2ZWQzZjk4NGNkNzU2OGI0ZTY4YWE2NmI5OTczNDRiNzFlMzdlMiIsInRhZyI6IiJ9	\N	eyJpdiI6IkNtYmdnSDhxTDZ1K2IyTDVQS3ZKaGc9PSIsInZhbHVlIjoiY0t3dTR6NjVMNmJPYzJodTdGU1lPTnpEalcvWmxwaUFmUVViMFA5VmJSMUhqdmlsWEVta3N3UjdlS2dKMzNiTk9JL1lEQUhzRGNndmJ1VHpha1ZpdFdXeDZUcTVxY3VWcjNJRmUvYVNGclI2bWVadlh2RVowVDZDRStvNTFDNTFLYnZqS21zd0ppdW9vM1hOOGhKVHZRPT0iLCJtYWMiOiI3NWFjMjU2ODYxZTI3OTliMTZjNzkxYmIwOGQzODZkMjQ0NTIwNTA1NjE0MjcxNzMwMTQyZmU4ODA1NjE0MDE3IiwidGFnIjoiIn0=	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:43	2026-12-14 15:08:06	\N	G.	Ratheesh Babu	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	fba1530dc35029e5da80f11e5bbd3a96f3b160e7dceef4562dcc67372360f03b	0a2040ca674d39b2e1a73eb617993093ab43d993c916f32fd9022c98e02d05d6	\N	\N	\N	\N	\N
73	OH-AI-00033	5	104	7	New Delhi	Jyotsna Shourie	eyJpdiI6IjFIc3hadUJtV3ZYb0wwbzhIRjUybmc9PSIsInZhbHVlIjoiZktUZUR5S1NrUVNxVVYzQ0RWUzRoR295eUIwcG9NbGcyandFYzJ0QlVqUT0iLCJtYWMiOiJmZDBmMWZjMGQxNjQ3MTNkMDZiNmNkNGY0Y2RmMDFiOTk2ODRhYTkzYjIyMjIzZmM4Njc4NjQ5MzkxNzRiZGFkIiwidGFnIjoiIn0=	\N	\N	eyJpdiI6IlhURmR1cU80Rjg0SkdySXVRNjBQSHc9PSIsInZhbHVlIjoiY09RTUxWRjZ5cWsxcVhad3lFVTlkUT09IiwibWFjIjoiM2U4MjQ3ZDNhMWJmYjc1OWZmNzNkNmYzMmZmZDRiZWZiYzVmMmNmZTM5MGI0ZjE4NjY0MWRhZjBiNTM3YzBjNSIsInRhZyI6IiJ9	\N	eyJpdiI6IkI2VVZBOEtWSFNMUkpZMklGQVZoYmc9PSIsInZhbHVlIjoiQmpzcTNoR3E2UUNPSk1mb1pva0lGdUJwaUhhdEdYQy9xRE1YeitKTDhPV1MvWmZKMlZCeEdVMW5WSlpPZ2phSSIsIm1hYyI6ImNhNGJlYTY0ZWJiZDM5NDI5YTFjMzY0Yjk1NzE2YjBkMDk0NzZmZWIyMGFiMTQyYmM5MDlkZTFiZGRlY2NmYjQiLCJ0YWciOiIifQ==	110021	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:45	2026-12-14 15:08:06	\N	Jyotsna	Shourie	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	ea3215eec4be7abbd314d4c6e27093c0df636c50b5dfe176fa88144bfa39bbff	\N	\N	\N	\N	\N	\N
74	OH-AI-00034	5	104	26	Shimoga	Dr.K.S.Pavitra	eyJpdiI6ImoyOXduTzZNdm5NTkVhTHJSODRVcXc9PSIsInZhbHVlIjoiRjJoL2x0bEhIdkV4Um5yRXdMb1BnWmdiejVZcnpOdGQ5cUtQQll6bmlCbz0iLCJtYWMiOiIxMDc2MjM1MGEzNTRlNTYxYzBmMTY3OWIzNGY4NmJmMTQ3ODhiMDc4MDU3YzVjYjE5NzA0NTM2ODk5YzJhZTYxIiwidGFnIjoiIn0=	eyJpdiI6Im9RWml0WGgvb09YN3lwUlR1QlhSQmc9PSIsInZhbHVlIjoiejkrN2ZSdGZ0OUx2UFovZy8xL3l6VXRHdjh2U2EzMThnOHpWUHBDY1B5ST0iLCJtYWMiOiIyNWRlNmJhYzE2NDgxNDI4NTk3M2I5NTZmZDQzZTRhYTMxNjAxMWU3Y2VkYjIzOTdiN2I3YmMxZTUyNDIwYzQ5IiwidGFnIjoiIn0=	\N	eyJpdiI6InN5TVhwaExuUittOFBqZTdBeWxhV0E9PSIsInZhbHVlIjoiMlFjVnJFOXJDNWgybkwwM20zZW9Bdz09IiwibWFjIjoiMTZlY2U3N2RiMGYwZjAxZWU4ZjVlNGVjNjFiYThiMWZkNDY4MzRjM2UzY2UxYzQ3YmY5OTYxN2ViZDU0MzEzNSIsInRhZyI6IiJ9	\N	eyJpdiI6IjJBOFlvcjFMVTRtUFFPdWtXRHFlV2c9PSIsInZhbHVlIjoiQlljV0ZxWlNWcFJZK1RkZGoxQ1R0WVJmNGdUYWpVeVNRSEJOTE16WGNVWnB2cC94aWJsUVQ0Q1hjMW9vbkNGbjJMWW44ZmFiM1VSY2UvN3IwbUk2eVZYZTg2Y1Ftc2trRTB1M0J6U1JMQmc9IiwibWFjIjoiZTg1NzcxZDdhZGYzNzIzYmU5M2Q3NTUwYmVkYmQ2N2Q1OTc0MDI1NTUxODExZDFjMTU0NzlmMjc4Y2I2NGYxOSIsInRhZyI6IiJ9	577204	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:47	2026-12-14 15:08:06	\N	Dr.K.S.Pavitra	Dr.K.S.Pavitra	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	a41ac6cf8dce0e0794511df4588692fa3b7b1c1864db805b52d54a03d9373ec3	82af671e945dc978b3246bdb9661efd2900f8767cdeaaf8d1d9b3d03cdadeecb	\N	\N	\N	\N	\N
76	OH-AI-00036	5	104	30	Chennai	Bala Devi Chandrashekar	eyJpdiI6IjZoZ3o0SCt0N0NVL2hWZDlHdGpsWnc9PSIsInZhbHVlIjoianFHK1hGN3h5bUlkTWJVTFIxc3d2NS8rU240djlNYXNTRWFVbEE1YnFXND0iLCJtYWMiOiJhNmRlYWFkZGEzMGViNWM1NmYxZWYwNjUzZGY5YzgxMzhkMzIzYTkzMDM0NmE2YjE3MzI1ZDU4ZDM4MjA1YjM1IiwidGFnIjoiIn0=	eyJpdiI6ImRZSlgvbDRKY1Y4UGpEZXYyWUcvN2c9PSIsInZhbHVlIjoiWWRmWGZmQkxHbkpWSUUwSjdLVlZ6cGZlaWF2SU5yNlh4Z2N3YVZ2SWVpZUZIdnBad3lFcnUwK0w2MjgzMCtlRyIsIm1hYyI6IjhiMmU5NTBkY2M0ODllMmFkYWQ4NGQzMzQ2NDhhZDFkODcxYmZhODJkOGM5YjRhMDI1MWFlYjVhYjBjODRkNjQiLCJ0YWciOiIifQ==	\N	eyJpdiI6IitNNWRFWDlSVVR5Z1ltU01kSnBLNHc9PSIsInZhbHVlIjoiQjlzdGhmMU40MURFNVVTMW0wSnNRZz09IiwibWFjIjoiNGRmMjc2NWM5NWQ1ZGVjNjk5OGNiMGE1NmQzZGFjMzIwOThlYjNhNDBkZjEwNDk0NTA1MmJlOGVjN2ZmODFmZiIsInRhZyI6IiJ9	\N	eyJpdiI6InVuVVdpN0JiMCtwWXgvQktBTVlXS0E9PSIsInZhbHVlIjoiUVBiVHlGdHVFaU5ZRGpiMlNNU3ZyOHZRKzBEYzJZWC92SGZvVndNa1NXdy9yZTVGZGRFMGlJR0VVb1FsZUE0THZ3ZEtmUHdlSzFUYjRWVXhGbkNqalE1dGl1bFpUck9RVGZyWUk5bjFtWUE9IiwibWFjIjoiNmRmOTFmN2JmZDI4ZmE4MTYwMjcxZDY1ZDY0M2M3NzRlYmZlMzg1YWI1N2EzODM5NDQzN2MxMDUzNWNjYjg4YSIsInRhZyI6IiJ9	600041	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:51	2026-12-14 15:08:06	\N	Bala	Devi Chandrashekar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	854f30dae2ba996f48e1fd01c027eb9205c8d7e19c4f6ee236edbf633ac346c2	faa07e7ef758cfc8a5b241430feca071ddc76bb0a5b6419158f476087c78d8d8	\N	\N	\N	\N	\N
77	OH-AI-00037	5	104	26	Bangalore	Sudha Nagaraj	eyJpdiI6IkZEK2srbUp1MWlHRzhRd3BLTU5WcVE9PSIsInZhbHVlIjoidStKZDhPamNEY1g2UFIvV2F3RE51bDU2WDArNE9GSVFmRGQrb0RPYWxVdz0iLCJtYWMiOiJhN2QwYTdhMDY3NTg5MDgwNGMxZWJhMTI2NTQ0NWYxOGVhNWE3ZjNkNjZlODVjNGI0MDZkMDYyZTgwYjY1MDIwIiwidGFnIjoiIn0=	\N	\N	eyJpdiI6IjRSakcrZXYvci8vODR0TERMdVZudmc9PSIsInZhbHVlIjoiTXhaZnZNNHRiQzIvd1JIa0xWS0Rmdz09IiwibWFjIjoiMTEzNWQ2ODVmNTA5NjM1NzlmNWU1YmVlZWFjMWM5ZTljOGZiOWEyMTQxMDk1NTkzMzRlMDA1MzcxNmMyMGU2OSIsInRhZyI6IiJ9	\N	eyJpdiI6IisrOGRzV1Y3cTM1OEswVU9KaWcxN3c9PSIsInZhbHVlIjoiZWZuaGN5eDJBa2RZUzUxSUlmeVo2MmJoRUY5c2JxRlFzQThNTEwvd21OaHB5S3FTSGIwMVJmNEgrVjhzaS93Rkh5aWZ2NVVFNTE3bmFSWXYzUDMxQW43SVdpUXc4RndZVGNNdVlzS1JvUlk9IiwibWFjIjoiM2YyYjBiM2E4NzgyYTc2NGVkZGNjZDFmZjlhN2VlM2E1MTcxYjdmMzRhMzE2YjFiMWI0MTVlMzlmNWM2ZTc1MSIsInRhZyI6IiJ9	560086	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:53	2026-12-14 15:08:06	\N	Sudha	Nagaraj	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	274287ccdb879bc054417ddc13eac37e7b68b5e1311ea0ad0e43122c7a23d091	\N	\N	\N	\N	\N	\N
78	OH-AI-00038	5	104	24	Mumbai	Revathi Srinivasraghavan	eyJpdiI6IjFzY2Q0RVR2Kzl3N2hPTEZPeFFlUFE9PSIsInZhbHVlIjoiN2NONHRnOWdwaUt4SzNxUWVzQWJmZ2ZwMDJKeVIyaklZd0lqcUlPTExITT0iLCJtYWMiOiI0YmFmOGQ4OTcwYjlhODFiYjY2NjE5YmU5ODk1NmIyN2ZjMWE1ZGEwNTcyNGU0YThiMGI0MTU5ZjJlZDIwYTliIiwidGFnIjoiIn0=	eyJpdiI6ImJhRjRNRmpZN2IxTTRyY2xoOFN4OWc9PSIsInZhbHVlIjoia0NLTVgybVM0VmszZEQ2RzJ4U0Yzdz09IiwibWFjIjoiMGJkMzIzOTI5ZTcyOTZlOTE0NDQ2MmM5NGQ4MWZmODIxZWVkZTg1YmZkZmYyMzNkNGE2N2QzODg1NzhiNmU1YiIsInRhZyI6IiJ9	\N	eyJpdiI6InAwbXNHaWV3TnpMaTFPckd4L2pXK2c9PSIsInZhbHVlIjoiS1hJeUxmQ3FVNDg2N1lNVlBrNjYzZz09IiwibWFjIjoiNTI1NmNiMmY0YmNmZGQxMjcwNzA5NmE3MmZkMzhhNTQ2OGZiYzA0NDBkZWNlZjc1NzI1M2Y5YWI3OTIzZDM1YyIsInRhZyI6IiJ9	\N	eyJpdiI6ImRJcUFPYXNQVWZxNFBIZmFMNkYySEE9PSIsInZhbHVlIjoickJOUmhlamV3R2dZR0xCdnBOeHY2alVVbnZHYlB5aVVneGY0OGhqTGw3YURTUEw0UjNJZW5lejRKU0dJZ2VtZmVNazNvcVl4dUkxWjhtR2pNTjZjV0lkZHczZTQrV0RPcHNsTFI5TWQ1UHpOUDNUK3dnZElzTlAvTFA3U3dENDVNR1YrOUdyMm5oZEpjbXFpM0F1S0pBPT0iLCJtYWMiOiJkODg4MzMyNTMzYTQ0Yjg3Y2UyNGM3OTlmODViYTU0OGIyNDljYjBmM2ZlYjQ1YTJmYThlOTAzYTI1M2ExMzRiIiwidGFnIjoiIn0=	400101	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:55	2026-12-14 15:08:06	\N	Revathi	Srinivasraghavan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	3d2adf098603f59e7ec9a46d8ae3da9314d9b4ca0fbc7bb3be5c06682c68223b	d2797e6cdcb8404e370bafddba58d34469b498ecca165ae12c079d99937beec6	\N	\N	\N	\N	\N
79	OH-AI-00039	5	104	32	Hyderabad	Neha Khaitan	eyJpdiI6Ik0vR3JrQnhqaFl1Rjh2R21IemQzTFE9PSIsInZhbHVlIjoiZTFWVk9BTnYyYWpwd2wyWGU0UjFkY1VudHA5d24wWWlPWE12UnVITHAzND0iLCJtYWMiOiI1ZmViYTgzZmJjOTBhYjNkNWNmYmJjZWI5MWViYWMxMTYxMDhhNDY0OGYwZTcxNmZlNTA2YTExMDk2ZWQxZDc3IiwidGFnIjoiIn0=	eyJpdiI6IjBTd0FESldyYUI2SGVoRVlFZ1dHRkE9PSIsInZhbHVlIjoiSElpTlM2K3FhejNJVjJwenFhZitSQT09IiwibWFjIjoiYWVjNTdhM2FkYzA1N2YyN2RiZGUxYTM0OTBkZDJmNjZlZTAxMGNiZWY1NmZiMTIwZDQxZjNkMmM0NTU2OGEwYiIsInRhZyI6IiJ9	\N	eyJpdiI6IjNjWWpYOVdMMjMwL2I4RGZ5OEVjTEE9PSIsInZhbHVlIjoiYXladE03SGZMOXoxQXQ3U3RCS1Z1UT09IiwibWFjIjoiOTE0ZDdkMmJlMTk1MDIzYTI5ODIzNDJmMTlmMTRhY2YyNjg4ZDg4Yjg5MmMyYmNhMzhkOTgxZGE0ZWVlMTVmMyIsInRhZyI6IiJ9	\N	eyJpdiI6ImN5aS9LRkRJYWpQM3k4dnJxR2o3VlE9PSIsInZhbHVlIjoiZWxVbWpybUFKK21DUk5JUkd2V2JGbkRkZldXQUlJYjg1R0pJMWN0R1NENENXcEh0Q1pON01YeklybEtCdnVvTTRlYUw3NUhDcWxXVGl0aTJFcWhNV1o2YzN4UjZZTm0zelc4bnJKWXJPRjRJSmZJdUlWZ255V3lTa2o0NU56bzRwT05tWGUzcXRyeDdzQTl5U1hmdkJ3PT0iLCJtYWMiOiI0Yzk0OTU5ZGVlMjlhZWMyYTMxZGQyNGE2NmJlZTE0ZTlhMjljZDViMzIzNjhhZGQxNGFkZWU3MTNiNTRlYzMxIiwidGFnIjoiIn0=	500016	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:57	2026-12-14 15:08:06	\N	Neha	Khaitan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	f29a3bf3a9bd717e6fe8684494b201d2a8340e080734267dd017f14b0fa4e710	4face6da6b73c2a741b7566abd22233bb97a0287c93805c082d362112deb8add	\N	\N	\N	\N	\N
80	OH-AI-00040	5	104	7	New Delhi	Sudhana Sankar	eyJpdiI6Ikx3T2JrZXplbU5qYUN4YUFYV05xTlE9PSIsInZhbHVlIjoiV3RsTWJMME9oVjB4OGFaZ1lyM0EwTW9BeEx2cmsrQW92OTllcnc5d1Ricz0iLCJtYWMiOiIwNDQ4MzQ4MzgyYmUwZmIyNjljYmY0ZjM0MzYyYzQzZjQ3ZDQ1Y2NmMWE5NmYzY2ZjNWQ2MGJkMGI0YmY0Zjk4IiwidGFnIjoiIn0=	eyJpdiI6InpTekM2dHF6bGZJKzdGdmJxZGZLU1E9PSIsInZhbHVlIjoiNVd4T0dqOCtqd0VIeFNtd3JMc3hNQT09IiwibWFjIjoiNzkxZjhhODRjYjIxMzVlYTMyZGIwMjNiMmNhNDlkYWQ5ZDAzMWMwNGMyYmYzMGMwNmUwZGMyZTY4NDI3YjU0MyIsInRhZyI6IiJ9	\N	eyJpdiI6IjYzNFdoK1V4RUQwaktkTW5rVHlVWXc9PSIsInZhbHVlIjoiditTNGgveGhxSzZ6a3VoS3RSdXQzZz09IiwibWFjIjoiYzk0Mzg2YTBjOTM2MTcwODQwMGIxN2YwOThkMmUwYjE4NzExZWI5NzMyMjIwODE5ODcwNTQ1YWMzNDk1OTA0YyIsInRhZyI6IiJ9	\N	eyJpdiI6IkNzZW5PY3BnbDJZZEVGcDhyUXVIU3c9PSIsInZhbHVlIjoiSTRBUnNMU0FHSmVxVlhZRUJDZVFiOUhoUFRHTkIwSjFFMkpHT0NXWXpiUzZFQU5leDJtd2RjK29BVXdJWjNkdDYwMytmdk12SWthbk1ETTF5cXE4M293ZkdjclArekNCTThPUEg4aFdNdmM9IiwibWFjIjoiZTg5ZDUyYWYyY2QzY2U0NGU2Y2M3MzJkNTE2MTIxNjMxNGUxMTZjN2NjZGI4YjUzYjk4YjI4ZGU1MmMxMDA2OCIsInRhZyI6IiJ9	110022	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:35:59	2026-12-14 15:08:06	\N	Sudhana	Sankar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	06e553362b394dc7032b652fddd130ff8f045f18d625dfe4a0360a63aa543b4c	3704372901ab9d06dd0e1be1048a47a714f4070e90ee23a52c4b57d52a967f81	\N	\N	\N	\N	\N
81	OH-AI-00041	5	104	7	New Delhi	Kalaivani RajMohan	eyJpdiI6IldjZXNFaDY2czhNS25YRG9DTkgzaEE9PSIsInZhbHVlIjoiOXUxT1lSK0d5ZWd3Y3NWbzJ5TzNTQ2Q4djFwdnh5UzFCU1VSQnlwL05OST0iLCJtYWMiOiJhYTc5N2RiZGJlNWMwNDY5ZmFmZmNhZjNiMzkwOTdiODNiOTRjYWNjODI5YjI1ZWM4NWEyNTU0NGUyNTg2YzU1IiwidGFnIjoiIn0=	eyJpdiI6IlZPTjAxQ3NIbFFuNlA4ZWU2TVB6U2c9PSIsInZhbHVlIjoic2ZsWjF4all5c3NNQ2tSM3ZOTE5rQT09IiwibWFjIjoiMTRmMmYzODgyYThhNjZiNjdlMjJhNTE1NTNiOWVjNGY3Yjg0ZTU3NTg0YjQ0ZDhkYzc4ZDczMDI4YzQ5OTYxOCIsInRhZyI6IiJ9	\N	eyJpdiI6InN6RUo4NlZjeWd1cDVkVUsySUkxcmc9PSIsInZhbHVlIjoiMWROcmVONVhGK0xJNVpvSm9ta0tSUT09IiwibWFjIjoiZjkyZDFmYTMyZmM2MzQ4NDY3MGIyMDM1NjFiNTc0MDNjZDYxM2QwOGJhYTNmMjNiMDdhY2FkNDVkMjAwMmRjMSIsInRhZyI6IiJ9	\N	eyJpdiI6ImtCS1NaNHJSY3MwNGZyQ3IxakREbVE9PSIsInZhbHVlIjoiWmNUekJ1aWtGdVdLWGRhYUF6a2hCUDJDMHIvMHZEM0R6SHU1YjAxNi9WeXl3SERSYzQyVmVnakFhVXZkVnprKzFjVnZMRTFpTXFvV1FTT3NDY2VGR0ttckQ0WTJKZ3NWL1hWeGcrQTJtYTg9IiwibWFjIjoiNGRiMzNkZGQyODVmMmE5NWRjYWYzYmI3Y2M0NzMxNDM1NWUwYmIxODAwNGU0MGRmMTE0NDg4MjNkZGQ5ZTZmYSIsInRhZyI6IiJ9	110096	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:01	2026-12-14 15:08:06	\N	Kalaivani	RajMohan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	bf960481ecebdbddf311f25de6671267a6e45e87e4154fc3f7dba6e53635f465	b397f681880dedb1f8725bbc28b82404b8b4059b59def29fef8d4997956feb2b	\N	\N	\N	\N	\N
82	OH-AI-00042	5	104	7	Delhi	Kanaka Srinivasan	eyJpdiI6IjVXR2dESUk3T25xeTR4V1hFb3BlZlE9PSIsInZhbHVlIjoiVUdQUU9uakpHelNOWkhnNFRmOTJMVEdvYTRydmVidW8vNXFUWDQ2RXIyUT0iLCJtYWMiOiJjNTUwMWE3NzcxYjZkNGVkZTVhMDk0Zjg5YzAyNTUwNzQ5MDdhYWQ0MWVlMmYzODY1ODhhN2E5NzY4ZjhiMzBkIiwidGFnIjoiIn0=	eyJpdiI6InZjbjFtM3hZUnZiZTI1bjhqeVl1eWc9PSIsInZhbHVlIjoiVHl6ZVU2NE1Cb3ZPWUQzTzc4OW82Zz09IiwibWFjIjoiMzNlZTdlNmI3ZjkyMDAxY2I2ODY2YzdjNWIwZDAxYmM3YmNjNmU3YWJkNWRlMmFjODUwZmQwNDZiMTQ2Nzk2YiIsInRhZyI6IiJ9	\N	eyJpdiI6ImQ1eG5XWTk3azdVRFVKWnhZZjJ5SlE9PSIsInZhbHVlIjoiYmprU0Q3OHJpRkt3Umo1UU5NVUFvdz09IiwibWFjIjoiZGEzNDJlN2Y2MDNkMGNmMGU2OWQ4NDY1NTQ0MjAwMDlmN2JhNmUxNjFhYzI1M2E1NTliMTYyN2U4MTcxZTJhMCIsInRhZyI6IiJ9	\N	eyJpdiI6Imd0UTd3TVEwcXpZbmh3Zll4YWJUamc9PSIsInZhbHVlIjoiL2lDYlVJVmJ1eDdwcjBBbUhaeWRiWmlxSUk1dEtnRG8raExvWDlBbjM5ZW9kT1daS3E1UUhCK1RsUHZrbG9oMG82NUpnT2lpZDNsVk8zRWJ4V1E2cHc9PSIsIm1hYyI6IjhkZjBiZjUxNDM4MGQwM2EzY2EyNTlmNzIxNzFlZjdjMGNmODBkYjQwOTQwNTFkMmE5YjQ4NTBjZTg4NDBiZWYiLCJ0YWciOiIifQ==	110049	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:03	2026-12-14 15:08:06	\N	Kanaka	Srinivasan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	38fcdb928a192dae0cdd9e7cb5ec9a7e986c8a1c52d85ce34b21cd694b589691	cb866d9b0eb2f04d12ff8b903bd68c9854d43373ebf6246475b41dfcfe9e9588	\N	\N	\N	\N	\N
83	OH-AI-00043	5	104	30	Coimbatore	Lavanya Sankar	eyJpdiI6ImNSK2tvM3RFa2JQYnVMVlVQZDhQQ2c9PSIsInZhbHVlIjoiVHUwVmpja2szdzRya0xiK0JlSHpHSDJoMmhZbnlBbzQrUzZ1YU9yOGloaz0iLCJtYWMiOiI2M2M3MTQ4MDBiYjU1NWFkZTcxMjdkOWQ5NGU2OTE4OWQ3ZTUzYWM1NzY3ZDQyMGY2NTk2OTM2MmMxZTFlYjY4IiwidGFnIjoiIn0=	\N	\N	eyJpdiI6IjRaNG5SS2dQZkZxOCt1cGtpR1JWVnc9PSIsInZhbHVlIjoieFd6ZUxTQVk1ZHlRc29YS21tQXF2UT09IiwibWFjIjoiN2M3ZWM3ODA4OTZhMWY3NjYwMzQ5YzVlZDJmMDIyY2RlMTYxMDQ1MjcyY2YyN2UyNTljYzFmZDc0OGIyZjMwYyIsInRhZyI6IiJ9	\N	eyJpdiI6IkRSOHZaemN2aXVRdkxQMkk0NHAzL0E9PSIsInZhbHVlIjoiclVPazd5NS8zeXRES0NsamsvUkU0Tkd3b3MvUkZ6UEtuZmRpL2dDb0VHb1lJcXNaWUl4VUVLaDJxQU5lSTJxdUJFZEhwS2czVHVJM0R2ZGkyaS9FRE55Qm83UTNWTWUxNEZsVG9TUWM5WStFZGtOaDNCNEJjK1padnN3cXNXc08iLCJtYWMiOiI3YWQ4MjIyODgxZDg4NTIyYjQ2NDQyNTJkNGFkZTlhNDc4Yzg3YWNlYmJjZWExMjViNmI4ZTgwZTc4MzI4Njc0IiwidGFnIjoiIn0=	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:05	2026-12-14 15:08:06	\N	Lavanya	Sankar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	3a80d38cdcc096e7a3f1ddac9adfd7c0813ba5076a21dd73197acea887e2e96f	\N	\N	\N	\N	\N	\N
84	OH-AI-00044	5	104	29	Pathanamthitta	Vidhun Kumar	eyJpdiI6Ill0RVV6MmRQWFJFSHVTTThZNjJVREE9PSIsInZhbHVlIjoiSmU4U2tuaWVnK0pjT2UrYktFZllPdlpva2Fjc3c2SDJoaDBLYUZwWnprVT0iLCJtYWMiOiI5ZGQzODY2N2Y0NTFmM2JkNzk2MTVhZjc5NDdhZjdhMjVhNWZkNmZmNDRkYjQzMjU2NTc4OWIxMjExNzAwODljIiwidGFnIjoiIn0=	eyJpdiI6IjVhUE4reit3TDlGQmtoM3JxVnpyY2c9PSIsInZhbHVlIjoiZGxQMHpHeTJuZlYyUXFmMU15QmhXM2JjNFRLRFd0djVVRU4rZkpyZElsWT0iLCJtYWMiOiI4NzlmYjE1MmQ5MzJhZDY1YThhMzZiNDI0NjU1NmJmNWZkY2FiYmI5MjY4NzUzMDEzYjNmMzc5NmM1ZTg4YjQ5IiwidGFnIjoiIn0=	\N	eyJpdiI6IlNnVjREZmtCc2VUM0xjV0QwRXU3aWc9PSIsInZhbHVlIjoiMmhoOTdwVzEwc3ppMzdDYlBpMmxjQT09IiwibWFjIjoiMDVmNGI3ZGM2ODYzNjAxN2M4ZmNjY2RhMDNhZDcyZjQwM2Y2ZGJjNTVkOTZiZjZkNzcwMzBhOThhOWVhZWRjNyIsInRhZyI6IiJ9	\N	eyJpdiI6ImI2MnVtODdrNlYvcjZ2WllvNm5TWnc9PSIsInZhbHVlIjoiZHVUYjdOQ3lLa00yc01xUmFnZ0QyaktEZk1iSFBzMlNXVlZCWFozd2xCdzhSZjdMTlQ1a1pWWXp3djFUY1RudzQ4VFVhUnFiMDE3L0tld1FNc3RjbjFweFVyZWtTYU5MYkVHQWdkbnhCY1BwMlVLQzF1WkVUbW1GUmFpZE5QNW1pQ3ZEdUtoWFhLd0dlYW5oTS9oaC9BPT0iLCJtYWMiOiIyNGVlZTI2ZmM4Y2IwZjFlMmE5NDQxZmMzZjk2YjM0ODE2OGJjNmUwNjM1NTkxZjJmZTFlZDExZWM3OTA5NmRkIiwidGFnIjoiIn0=	689648	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:07	2026-12-14 15:08:06	\N	Vidhun	Kumar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	92120c777a3fb2a494ced62f73eec1d52184456229bf5931c6c4b7a7adf9b7fc	fac77a68cfcd95709e4247c482e9461532c125332e3f0856cd8e6c39def53bbd	\N	\N	\N	\N	\N
85	OH-AI-00045	5	104	26	Puttur	Vidwan  B Deepak Kumar &Vidushi	eyJpdiI6IjBrQlVwaTd0UFNwTk83ckIvdFFuT3c9PSIsInZhbHVlIjoiOGRyVEp0RmFMZ241MG1FeTdGNzhPcDMwTmF3MHZUeEo5NVZJS2NJaGNKMD0iLCJtYWMiOiIwMzJhOWNhNGEzYTAxNTZmZjcwNGY2YmY5Yjc1ZWVlYjk0NTM1NzA1NGFmYTUxNjdiN2E5Zjg5Zjc1MzY4Yjk5IiwidGFnIjoiIn0=	eyJpdiI6Inp1MEh5Z2xqU3czVi9GSWxzdUlSV0E9PSIsInZhbHVlIjoialpqMzZaMHVwN1dlT2JFcWk0MUtrV1hvS1FMZnRHbmYzQm4zSmlyZG5xdz0iLCJtYWMiOiI2NTUzY2QwNmVlZjNlMDRmYThlMzAwZTAyMjI1YjMxZWIyY2FmM2IyYTlkMjU2ZTk1YzdkZDI3Mjc1NTI2NjRlIiwidGFnIjoiIn0=	\N	eyJpdiI6IlJLME9Xc3dtaVdBem5ldEJEcGlzWUE9PSIsInZhbHVlIjoiUjZ2ZG5Eb2Z4dWtwcGxqS2Z3Z29uZz09IiwibWFjIjoiNjhmM2M2YTJmYzA5NjIzZWVkZjU1MDQxYjU3NTVlZTE0ZGVhNjZhMmIxNDBmYzM5MzA5ZTcxYjJhYzFlMjA0ZSIsInRhZyI6IiJ9	\N	\N	574202	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:09	2026-12-14 15:08:06	\N	Vidwan	 B Deepak Kumar &Vidushi	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	53a7895a0ccccf0910f83bc712d91a82dc836c38103f4a28262289808725a00f	7bad3ead6626334330a29f8f2e9ec5850b17d7449e5b9a4f4fb0763420dbbe59	\N	\N	\N	\N	\N
86	OH-AI-00046	5	104	26	Bangalore	Chitra Chandrasekhar Dasarathy	eyJpdiI6IjEwQ21kQWtRcWNJSFJoTnl1UkxweHc9PSIsInZhbHVlIjoiNmZrQjNybjJWMytaUjRtUWg1ajlXYjFzakticmNMV0pMMjdKdnR5Yi9jND0iLCJtYWMiOiI0NjExMDRhYzBjMDQzZmE0MzBlZjNmMzk0NDE5ZjNmYjYzMTMyYjI0ODNjNGE2OTMxMWJiMTBmYjExNDRkM2IwIiwidGFnIjoiIn0=	eyJpdiI6InRsVThiWjZYbklIQmR1QXhkZ2UzUmc9PSIsInZhbHVlIjoiTVRFbkd4a3VaTVpZZzhKYWJnZkZWUT09IiwibWFjIjoiMjMzYTg3MDI3YTExNDU4ZGM4ZTE1NzRkNDVlMjg3YTg3NDYxYTdhOTM1ZDFkMTNmOTRjYzAwZWM4ZmU2NTZmMCIsInRhZyI6IiJ9	\N	eyJpdiI6ImQybkozVVovYVNYRmE3Q1o0d25LNXc9PSIsInZhbHVlIjoiS1BJMGNrRXZBeC9aaHNjSXp5bDh6dz09IiwibWFjIjoiOTI0Yzk3OGMxNGJjYzBkMjhiZmY5ZjgxNDJkNWZhZTJjYzhhYjRkOWVjMmE2ODZmNzdkZTM4N2FlM2Q0NDE2ZiIsInRhZyI6IiJ9	\N	eyJpdiI6IlFrSWFrVmNGc3Azb3p0aUUvNll4MFE9PSIsInZhbHVlIjoicXkvc1QyODFyeWpURndPYlplWThzNGc2SXowelowWEJtTlI5VDJrZXJhajN1MmJidDB3Mk1aZ0hPYkZRYXBOR0l6eEhLY0FVaDdUOTBxazJORWVFRzYrSU5hcnZES29PM3hPRk81UlJXOUE9IiwibWFjIjoiMjZjMjZiMDIwYWVmMTk1YTUyMzIxYzNjYmJiYjVhYzdhYjRmYjkxNjdhYmY0MjhmYTRhM2UyMWEzZmJiZWIyNiIsInRhZyI6IiJ9	560034	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:11	2026-12-14 15:08:06	\N	Chitra	Chandrasekhar Dasarathy	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	5bd2975f311f06fa35096eeac747991b5a2c5b8f8bb9666de6cba1f9ec6c0507	31702dce3b8c34c28038f487819c42ee5c4c1063f342cc3e96da3d874de285fc	\N	\N	\N	\N	\N
87	OH-AI-00047	5	104	26	Bangalore	Rasika Dance Ensemble	eyJpdiI6Ik5HNXN5VGxtRjJQdm5sb0dxVDNBRmc9PSIsInZhbHVlIjoiZVlhUGFrYTB3N1hBUzV5S0tndXFwZ01CK3hHUnNETGdLZURINHNUam1Sdz0iLCJtYWMiOiIzM2MxNzMwYzY2MDM3ZDZhNDAxNDRhZjUzNDViN2UwZWVkZGQ3M2EzNWRmMThiYWZkMzRmOGUyNWQwM2QxODgxIiwidGFnIjoiIn0=	eyJpdiI6IlNoZW5KRjkvaVJ2K3hZSjlWaEtmMXc9PSIsInZhbHVlIjoiQ2Fibk1pTldsZll1UW9JazBnQ0pwWnpYb1dIZUZhczB5ME9HYXNneWVmWT0iLCJtYWMiOiJiZjVjODE5NTI1N2VmOTBlMDVlMjFmM2QwZGM3MDFmNTUxZDdmYThmZmIwMTAwNjkwZjc4NDJkYzcxNzA4YmNmIiwidGFnIjoiIn0=	\N	eyJpdiI6InVadzJ2OFpOUFZOSGxiMll5a1dSRnc9PSIsInZhbHVlIjoiNUh3YzFwMkRZeVBSemZWQzJvUExRUT09IiwibWFjIjoiNTY1YTM3ZDk5MzYxZTQyN2QxMWYxMmY0MDMwNzM2YWY0YjY4MGY3NTMxZDMyYzg0M2EyMjc4Mjg1YzliMjcyNCIsInRhZyI6IiJ9	\N	eyJpdiI6ImZCTkFrRSszeEc3NUZNbWNza05XOXc9PSIsInZhbHVlIjoicld3b3dIY1RWMEgrUGFMMWtpNWl1RC9ITm1xZy9ydERtQTVnS21YcmVyVmNRRGJjdkdCUXlBVC9CRk1OVE9XZVF2WFAxR25ZUHFEZjBMTWwvRG1jdExzYUVsVnliYmg1VlU4WTAzYlRDeE9EQ3RMSTFkMHFudGkrUWE4MVUrRWxySmllMlRxVHMwMDZENzAyZ3Q3eGlQVHNqU3IzYkMxendQMVlWaWpJM29RPSIsIm1hYyI6ImU1MWIzNTc4NWFmZGQyMDc4OTkwOGM1MjFkZTY4YTdjN2RlMTFhMzQ0OGExN2FlYTExYThiNDc3ZmUxYzY0OTkiLCJ0YWciOiIifQ==	560055	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:13	2026-12-14 15:08:06	\N	Rasika	Dance Ensemble	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	4819e26545a586d27458ba659589150a1841bd6e84e5ad172652debf613dc0d7	0438c01c9713979b9fcf259282fad129eec995016e4b6bc6c6db4c3fa891b343	\N	\N	\N	\N	\N
88	OH-AI-00048	5	104	29	Thrissur	Sruthy Jayan	eyJpdiI6IlJCQnMySmFRMk9peTlZTmJTNXEwV0E9PSIsInZhbHVlIjoiZ040cisvNzlsVmFYSUNaUVk0WVdtc0huVk1MR1N4M3hRYTJSdTZESjk4T2RZNENmR1NiaXNHak1keVQ0OEQyVSIsIm1hYyI6IjdlYjRlY2ZhYjQ3YTJkYWJjZTUzMzkxZDhiNzU2NmNjNDQ1MjVkNjM1Nzk1ZjRiMWQxZDZmZTAwY2EwOWYzNmIiLCJ0YWciOiIifQ==	eyJpdiI6InVVVHcwQzhTZmdpcFJpUGhDZzkwdmc9PSIsInZhbHVlIjoiN3g2KzRPRmVvVi9hRGJzUDM0djZwQ3ZyZzlnWkZtZDE0a1ZnU3NXWXBnTT0iLCJtYWMiOiIzMzlhMjI3ZmNjYTNkZDE3MmU0YmQ3NTZkNzY4MjQ2Nzk0NWZlNThjMzdlN2JkYjMxZDE2OTg2OTQyZTA1MWZjIiwidGFnIjoiIn0=	\N	eyJpdiI6IjhtSkR5ek0rcGxJUXh0YndLYTFCeXc9PSIsInZhbHVlIjoiM01BcU9naXVzbXh5bVhNRGxJVXFHUT09IiwibWFjIjoiYzM5YzMwMjg1NjZlMmQ3OWY5ZTcyMTI4MmIwMTFkZjU5OTYwYmU4YjQ3ZjYyZDMzMTcxZDg1YzhlNmM1NDRlZSIsInRhZyI6IiJ9	\N	eyJpdiI6IjNwV0orU1FwOTNDQTltQnFGSFFHTGc9PSIsInZhbHVlIjoibGtKenBHRUVBbkF2clVEZU9LRlhHV3E4N3RIeDZPTUo2eXhubHMyUnZjM1NnTlVBdHZFY0Z2aW1kcmlsalNxYi9wWmMzK2JTeENKMVplYWhydVNXeHEvQkI0TUkvUDNLQTMvdTRPY0Y4TThrQ3grWnBCWEdtdmZRTlhScmswWlNML3ZQMWg5RDFidWlRSWxZZlZUNDJBPT0iLCJtYWMiOiJmNDkwODcxYmY5ZjVjY2M1YjEyMzdhNzA5OTBjZDk1YjVkOTdhZjRmZjA5Mjc5ZTYxNzFiMmRmNDJmYTFiNTE1IiwidGFnIjoiIn0=	680006	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:14	2026-12-14 15:08:06	\N	Sruthy	Jayan	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	67a3362943d39313bb50f4e5e2e887b7c64a22e404e0c3d8ab7fa2d0d814ca2b	5e55f1e7671a10882c9205dc32c68f1b096d25d2710273a1ee5c11d43fae5162	\N	\N	\N	\N	\N
89	OH-AI-00049	5	104	6	Faridabad	Ragini Chandershekar	eyJpdiI6IjlUMW1MRlhXUk1DUkhQa1hsM1FNVUE9PSIsInZhbHVlIjoielhIVnp2NlBOajZHMXdlUkFHN3FRdjlGVzk4VU9ENEx3TE92b210VEhNND0iLCJtYWMiOiI5ZjM0NTJkZjBmN2E5M2Q0YTAyNjljNTFiZjM1ZDgxZjA4NGViODRlMDJkMjFjYTFlNjVjMGY4NDBmMmVhNmI4IiwidGFnIjoiIn0=	eyJpdiI6Ijh6disvaDJMTXZPK0VMWkd5cFg1amc9PSIsInZhbHVlIjoicFBvYjN0UmU5dHpxbGRJeC9VU1NtQT09IiwibWFjIjoiNDc3OGUyYjMyZTliMzQzN2RjMmJjZDgwYTVkMDAzMGQ2MzJkMTY5OTQwZWIyM2Q1MDNmZTM1NTQyMjUwMDY5YyIsInRhZyI6IiJ9	\N	eyJpdiI6IkVMNHRKK1V6QTJqd2VMY0RGRkUzMXc9PSIsInZhbHVlIjoibmxBempId1BodmRYRDRwSmRQYjVadz09IiwibWFjIjoiYmYyNGUzYjMwOGY3MTQ1NzU5ZjJmOTI4YWI4NDVhNDU2ZDc1MmZkN2E3YTk5NThmMjYyMDA0NzkwZjNjNzA3NSIsInRhZyI6IiJ9	\N	eyJpdiI6IkxRNkZQT052SjhJcHlDT0dLSjBFVmc9PSIsInZhbHVlIjoiaFozWjUybVlGZnh3aDRlbllRVm0vZy96V05HY0g3SWRacjZZYTZLdHI3UVdYaGlUTjRqb0hiWHFOVUZScEZGeDQvLytPMEhQd1ZUYlorS2prMjQ0ejVVaVRCclFkV2pDN1ZyMXZqeURFRjl5NVdVOGVDL0NMcWxxZ3BvL0luamgiLCJtYWMiOiI2NjA0MGRmZDU5ZjhlMTExYTUyODRiZTRiNmY1MzhiYWI2ZTExNTE3OGQ3MTE4Mzc3ZmE1NzQ2ZWY4YzQwMWJjIiwidGFnIjoiIn0=	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:16	2026-12-14 15:08:06	\N	Ragini	Chandershekar	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	d7dcf7cd6c37062107e14161adc591128bd005d0af245560acb9a56cdc448846	0997d66bce46ba878bc6a4208ada992eefdbf23251420d72a39eef3cb350b93d	\N	\N	\N	\N	\N
90	OH-AI-00050	5	104	26	Bengaluru	DIVYA RAVI	eyJpdiI6IlFvdUdvR0syZ05xZmtocXgrZXJ6Y3c9PSIsInZhbHVlIjoiZ3diOXlWL0k4S1NBajkvYXZ3dExBZnNPMkN2NGcxU2ZRTmgwZUJoY0hWaz0iLCJtYWMiOiI1ZTQ4Y2M2OGY0ZWQ0YTBhYzViNWU3Nzg0OTU4ZDFhYmYxOTcyOTAwMThmNWRlNDkzNWZmNjhmNjQyMjg4OTlhIiwidGFnIjoiIn0=	eyJpdiI6Ii9mYXRYTlM3cTlsYjdDS1lxOFBBbEE9PSIsInZhbHVlIjoiMmp2NDhnL3NjanNXa1RDZE9hN1FJMXR6bVNVQ1ZLYWZNdjY2V3M1ZHRIRT0iLCJtYWMiOiI4YTg2YjdmYmE0MDU4MzQzMzNjNTZiNjA3ZDk5OTMyZmY0Y2Y3NmQ0ODQ5YjBhZTQ1ZDVmNTc0Nzk0NTZlODc2IiwidGFnIjoiIn0=	\N	eyJpdiI6IkxwdkRiejhWVThPSndLdEs2ZVdDclE9PSIsInZhbHVlIjoiZ01DSnp5YWgwNy9GUko1djBGdGdoQT09IiwibWFjIjoiNTBhZmI4OTE0MjI4NmEzNDIwY2I4YzkwZTBiMzAyZjk3YzJjMGYwMzBiNTRlODVlMzdiODNkN2EyNDgwODM1ZiIsInRhZyI6IiJ9	\N	eyJpdiI6IjBSMGdoODFJZ1U4TktXZDJ3RE1JZ1E9PSIsInZhbHVlIjoicnhEYnNMNHBWOXNpVHZObWFjcVc3ZzhXRGdOTTdzYjdjU2JqOGdwdlhjRmFPeFRsUC9Bbnd1Uit0K1Z1R0EzMEJMRmpLV2hvV1FaVThmWVp1YTBjUjh1YmpmVVAxRXdvcDZ2czVpb2E1Q0Q5R2wxS0tZUzdFa1JaT1pBSmNEeHkiLCJtYWMiOiIwMTJkZGQwMmU2NjU5NTZjNTI1ZDA0ZTdjNmFkYzZiYTdiNWU5ODg4YzU4YmRkNWUyYTk3MGFlYjJmN2ViMGMwIiwidGFnIjoiIn0=	560094	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:18	2026-12-14 15:08:06	\N	DIVYA	RAVI	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	b6f01ed3fe63ecb5070422fac5f163a4183b76658d73986f53b281c281ad15cd	123d9624f5cae6ba4d35fa7fa8a5ad9b467f2fa6971cdc29844384560d39ad12	\N	\N	\N	\N	\N
91	OH-AI-00051	5	104	26	Bangalore	Aparna Vinod Menon	eyJpdiI6IjZPWUU3cEw2T1JLcUM0c3hGQlVOZ3c9PSIsInZhbHVlIjoieWd4N0tjUnc1OEhhdVdrbDZoR2lHbThMYm5EbXBGRk4wdFE3Zi83T2Z5UT0iLCJtYWMiOiJmMmIyZDljZjRmNDE0NTVlNzA0MWFmYTZkZjAxZDQ2NDExYTU3ODMwY2YyODIzNjU0ZWEyNTk1N2U1YzFkYWI5IiwidGFnIjoiIn0=	eyJpdiI6InJ6MjVRazU4SFhLUHhLRGVNQUF5Y2c9PSIsInZhbHVlIjoiKy8xQURhL01Md3BDYWhwMTBOTTdjZz09IiwibWFjIjoiZjZhMjE3NzM5MWY4ODgwZGVhMjI0ZTk1OWZhNmNjMGJiYmY2MjQzZTZiZTAxY2NhMDE0NmMxYWMzMWUzNzllOSIsInRhZyI6IiJ9	\N	eyJpdiI6ImVVZnh1MHVBcVpjc1JBM3RmdEFsT0E9PSIsInZhbHVlIjoiQkxYQXpFTU1wVE9teVd3ckkzZlB5UT09IiwibWFjIjoiNGQyMDJlOTk2NzQwZDI1YTVkY2ExYzliMGIyM2UwNjhhNjVhNjYzNGY4MjYzMzk0NDRkNzM3YWM5NmFjOTllYSIsInRhZyI6IiJ9	\N	eyJpdiI6IllBcThqSWp3aS9NNTZTaEVreEFoRVE9PSIsInZhbHVlIjoiWFE5bDFBK0tmZnNqS0VZdlRrVFNwbXVvbXVZSlZvTUUvc2xMbjNGZitCQ0J1bWtjdWNIdi9RWG0weWtlc3BuWDd6Q3NqWDBZRTFSSzE5UDZZcDFlV3A2ZHFtS2ViSit2Y3JZeUdGMkx4ZEZiQ09iSU1CWngzQWYzTmJjOHN4c2ciLCJtYWMiOiI1ZjIwYmJkNDAzZTA1YjNkOWNjZGU2MTY2ZTNmNTE2OTRhMGRiNDY0YmUxODY4ODc1MjU0OWQyOTYwOGQ4MTQxIiwidGFnIjoiIn0=	560037	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	7	7	2026-10-29 13:36:20	2026-12-14 15:08:06	\N	Aparna	Vinod Menon	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	b278c187b66b2f3ce9436a7364e180a146ececd357a05fd36226b83e12d1f1dd	1b677a9dad0385b85f02fa028ef63fcf0af1d0fe48b49a967442864481f5ffe7	\N	\N	\N	\N	\N
92	OH-AI-00052	5	104	7	Kissimmee	Jennyfer Heller	eyJpdiI6IkZ1MEo3S3dxSkdDcGg0ZTBwNk90Snc9PSIsInZhbHVlIjoiREhYT2RWZGQzdWdrcTc3dTVCekpoSjlYaFY4VUpQTE45M0F0NEJhWUdQYz0iLCJtYWMiOiJhOTYxYzFhYjMzMDRlOTNkNmM0MTFkNWRlMmI5MzdkM2ZiMDRiYjY1NWY0NjAzYTE2ZGU1NzBhYWUzOWVlMDY4IiwidGFnIjoiIn0=	eyJpdiI6IkhIK0d1VlN6YnRVOWNYWE5mbitHMWc9PSIsInZhbHVlIjoiMHhVNVVjL29jNXkvdkdFNm8wQUlzQT09IiwibWFjIjoiNWIyYzRjZmYwY2FiZDFjMDVkODYxNWYyMjQ5NzJlMWI4YTI1NmMyOGY0MzkwOTBjNjdmOGMxY2YxMTNkZmY2NyIsInRhZyI6IiJ9	eyJpdiI6IlNJMTVYNDlCOHZjSWI4MUQ1bnNIY1E9PSIsInZhbHVlIjoiaGJPMzZaOTd3TTM4TnRzR2VUbi9Sdz09IiwibWFjIjoiYmY0ZWE0MzQyZjQ2NmU3NjcwMGZjNGU3MWM4NTA2NWNiNGE3N2UzN2I0MDAxMGQ2ZjgxNjA1YmQ5ZmYzYWUwMCIsInRhZyI6IiJ9	eyJpdiI6InFJOWNGZlpmRllCVm55YlR6NW1qMVE9PSIsInZhbHVlIjoiS0ZjSlZmNnRHa0h6ZjRDUHZkZmtVUT09IiwibWFjIjoiZjJjMjA5M2IxNjY1YTg2ZTc5NzI5MzAzOWE3MDE5MjEwMjgzNmQwMmFkYTM1Y2MyYWEzZDg1YzM0NjkwMjc3MyIsInRhZyI6IiJ9	\N	eyJpdiI6ImtVWFpzQTNpNHQyUkZ6ejJLbFMxR3c9PSIsInZhbHVlIjoiWHpxY0pIajE5a1RNVWFZN2lob1BaN3lJS2tFblA3akVZUUwrRDVNUlR5ST0iLCJtYWMiOiI4YTJmZjBjMmNhMDZjNWI4Mjg1YTdhNzBiN2NkNDczYWQyNmMxMmVlZDA0YjJlYjBhMjIzMTVhMjZhMTkxNTUyIiwidGFnIjoiIn0=	69753-2652	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	1	\N	\N	128	2026-11-05 12:48:18	2026-12-14 15:08:06	\N	Jennyfer	Heller	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	d938469150d5ec99c810e792f01124746e42295d59f8eb722091e859c6003d6c	1c5fc8ca387f1c36688d0db4d3c1bc049f7a5d70ef04b9d71833eb6724f67e44	\N	\N	\N	\N	\N
125	OH-ZCC-00125	8	104	\N	Thanjavur	Shri. Mariappan	eyJpdiI6ImFHM2pCYnNYMHJScStzQzFGVFYrc1E9PSIsInZhbHVlIjoiWFNqZzB6TTk5QXJrSHpjQ3lKOW5mOHBWNDV0b3F2WFpNbmpDaGV5WEtQTT0iLCJtYWMiOiI4MTdkODMwZjg3MzFkM2M4N2Y3MWYxNTAyNDFiODRhYWQwODdlODVhODdmNzFiMTE4ZGViODZjYTJlN2FiODE5IiwidGFnIjoiIn0=	eyJpdiI6IjZsMG1TMmhrYXhTVjZxdlRERmsvb0E9PSIsInZhbHVlIjoiS3ZxRWxVOWhYN2M3bUZzdXBIcHNWZz09IiwibWFjIjoiNTk3OGU2YjUxOGM3ZDdiYWI2NTQ1ZmQ2N2IxMzUyMDE4ZDk4ZTllOGZhODMyZjc1MzMxNjhhMjIyNWM2NDQ1MyIsInRhZyI6IiJ9	\N	\N	AAO Estt.	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	\N	\N	\N	2026-11-28 08:07:25	2026-12-14 15:08:05	\N	Mariappan	\N	\N	\N	South Zone Cultural Centre (SZCC)	\N	\N	\N	\N	f	3	0	\N	\N	\N	\N	\N	00a2b454d4962a0e61452d87fb2098f6d52c28891fa5ba3e0a661baac13b6c33	cb742d2b9b0b3a401e9b9d6adee087d40801051a94706175c4ef76a4d2622c43	\N	\N	\N	\N	\N
93	OH-AI-00053	5	104	17	Covina	Oran Paucek	eyJpdiI6Ilp6cHVZdFplRmFjdlA1SGwxU29xSkE9PSIsInZhbHVlIjoiVVZoSXNxeno4d08rcjBKMXl3L0UrZGtPZ280c1JRTk5zcFVZWXlabGlOcz0iLCJtYWMiOiI4ZjhiM2UzMzU2MTY5YzZiMGVlOWMyN2QwZTIzMjEwNzQ1NzQ3OTI0ZmM3MTNjOTQxNDBkZmE2NGZiZmIyMDVhIiwidGFnIjoiIn0=	eyJpdiI6Ik5YalJuanNvbWlYMUw5NWt0eEpYNFE9PSIsInZhbHVlIjoiSjVtcTVXVFh6ejlaTDllOGloY0JDQT09IiwibWFjIjoiMzFhMmUxMTAzYTllY2FjMmZmOTBmOTIzOTNiZDg4YjZiMTI2MTUwNjc1M2EzZjQyM2E0NTI3MzUxMmIwZTk0NCIsInRhZyI6IiJ9	eyJpdiI6IkxjNGlCc2c3dWtLZnhQZ25MNW1YNnc9PSIsInZhbHVlIjoiczZzclJsZUNQTWVnSDlOYUZzWjBjUT09IiwibWFjIjoiNDgxY2IzZjIyYmZlNDUwMTA2YzlhYWFmOWE5Y2ZkYTExNjVmZDZlOGFiN2Y1OTVlMTM1YTk1Yjg1NTdkM2Y2MiIsInRhZyI6IiJ9	eyJpdiI6ImtmK2srUFd0dTJLMit3Z0xFeC9hYUE9PSIsInZhbHVlIjoiS0U4UHdNZTBaVDV4UjMrVUpMdTZJQT09IiwibWFjIjoiYjU3NzA2NmE0NjkzNzY5MTU0MGE1ZTg3NmQwYjc2MjEwODI0ZDBjODdkYWZhNDBhOGIzN2ZlNjZlMzUxNzNiMSIsInRhZyI6IiJ9	\N	eyJpdiI6IjlybklxQkJrRUp1Y2dGWG9yMURqb0E9PSIsInZhbHVlIjoiRzFiSTZoMEdSS3hYeHE3MFNyZ0VwczZBb29MT1Nvck9vZlo1Z045SmpQOD0iLCJtYWMiOiIyNmZmNmNhY2ZhMjc4OTkzNDE0M2NkNTYyMzAyMTY2ZDNlMzQ1NTJiNTc3NjFmN2U2YTZkMTRhY2RkZjQxOGUwIiwidGFnIjoiIn0=	22202-0094	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	\N	2026-11-06 06:46:13	2026-12-14 15:08:06	\N	Oran	Paucek	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	ac1a701de1624e64453159ca23ed8888ff7dadc263dd0dafbd898d36e5d32bd6	65f30f17e3c192df10d056ad94409e77f6dbf4bb0d520add2fd735a9a3ba46e6	\N	\N	\N	\N	\N
94	OH-AI-00054	5	104	2	Reston	Coby Thiel	eyJpdiI6ImxMVXBrZEdHOStBd2IvRU5lTWYzK3c9PSIsInZhbHVlIjoiSXcyRW9ua0xLeXRxb1I4eDhJNmg5RFJFem9ncFp1c01kaWc0cnBTK3Frbz0iLCJtYWMiOiIzMTUyNDJkNmNmYmNhYzUyN2JhZDQ4NDZlOTlhZGQyNjQ0OTgyYTgyOTE5ZmJiMTk2YTVkMjg1N2VhYjI0NDMwIiwidGFnIjoiIn0=	eyJpdiI6IlROS0FSNGdoSkVvZEk0RFUwVlZyK0E9PSIsInZhbHVlIjoiazlmSEkvbklIOVJuSzZVUnl6ckJ5UT09IiwibWFjIjoiNDQ0ZjJjNzQwYTg5M2MxYzAyMTQxMmM4ZTVkNTMwZDEyYzg4OGQxZmI5OTA1ZWVlYjMyZTY3YjZlMmRhMzkwZiIsInRhZyI6IiJ9	eyJpdiI6InNIT01LY3pjWXkzNWNpT1JjeVpWSEE9PSIsInZhbHVlIjoiQzN6N1AzdXNnTDVSN1Q0RDNyRG15Zz09IiwibWFjIjoiMDFjMDEzZGRkZDk0YzBmN2EyYzU5YWRmMmQzYTg2M2JlM2NlMjI4ZGIwYmFjZjRhYzJhYzRhODM0ZDgwYzQ2MiIsInRhZyI6IiJ9	eyJpdiI6ImtOVk45Q0FndTFsanVMdW1VU1BocEE9PSIsInZhbHVlIjoiYzJiWlV2a293ZDd3SlBZUjhsaEV5UT09IiwibWFjIjoiMGMyYzc3ODU2OGIxMmIzOWU1ZjI1NjZiOTJjZDI3NzI4MmIwNzgxYzliMGNmNjhiNmI5YTA5NDRiOWZlZWVkNSIsInRhZyI6IiJ9	\N	eyJpdiI6IlprOFYvcG1vR3FkOHU3QWhoUDRZM1E9PSIsInZhbHVlIjoiZjBYVVk1U2RZN1M1a3BqaFE4OHNYcEpzYmdUb3VGZlFxZkNHcUN3R0lKQT0iLCJtYWMiOiI0MDhmZjkyYjk4YmVkY2NmMzM4NTA5ODkxOTRhM2I0NGQyOGVjOWIzNTNkODkzYzRkNmRhODU2NzAwZGIzNGVkIiwidGFnIjoiIn0=	89943-9682	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	\N	2026-11-06 08:19:48	2026-12-14 15:08:06	\N	Coby	Thiel	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	1c27546cf3b62b4c801d47e39e4225ea9f6b8746015986bc4037e353c6b4ea76	2056793065b56b44381bbbe03436972575e7af9ffed4f74658684b4cd0e1e552	\N	\N	\N	\N	\N
95	OH-AI-00055	5	104	19	town	Full Name	eyJpdiI6Im9FRlRHSUxBeXJMUHloNU13bElYSHc9PSIsInZhbHVlIjoiNXZ2ak8vV3M5UWpNYTZmT1FBaGhiZz09IiwibWFjIjoiNTUxNTI2OTc0OTE2NGM4ZmUwYzczNWFhODc5MDVhYmJlMGVjMDZkNjgyNjllZDczMDI5NTg0OGVjYzA3OWNlZiIsInRhZyI6IiJ9	\N	eyJpdiI6ImZCS2luVXo0S3pBb0s5by9nOGNqL3c9PSIsInZhbHVlIjoicENXNWZ0emFIRk5nM2NYYXNmUE5zZz09IiwibWFjIjoiMWU1NWNhYWM2ZDQ0YTNhN2U1YjFlODViNDc4ODk5OGFmZmJjNTkwOTk5NmZjN2YyMWUyZTIzNjdhYTY3ZDVmNiIsInRhZyI6IiJ9	eyJpdiI6InFPU0dBV0poak5ua1Nad081c282MVE9PSIsInZhbHVlIjoib1Y5eDQrcDF5VnFSQjBxYmx6dURlQT09IiwibWFjIjoiNzdhMDQ2Yzk3ODUwMTc1MDU4YTUxYWVlNWU0NGU3NTI0M2NjNWExN2Y4OTcxMmEwMjJhOTVmYzEwNmUxMWQzMyIsInRhZyI6IiJ9	\N	\N	\N	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	0	0	\N	\N	\N	2026-11-09 17:55:40	2026-12-14 15:08:06	\N	Full	Name	\N	\N	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	3f4425ad466c0b93405871810eed8029f798c8d61edfc40fbf531f4bfbf85771	\N	\N	\N	\N	\N	\N
102	OH-AI-00056	5	104	\N	delhi	Abc Xyz	eyJpdiI6ImlWekkzTjdyamEvbklPcWhtNm9ZQVE9PSIsInZhbHVlIjoiSnM0SnErb3BrRURSLzdwL2hoK2xDL01ad2JINEVaN1VWanc0TjRKS0cwTT0iLCJtYWMiOiIzMzk0YjAyMTRmYmQzZTBmN2E0NjNiMWFiYTdjZmE2ZDhiMzBhMDRkNWJjMTAzMGMwMWUxNGY2OGY2M2ZkNDQ1IiwidGFnIjoiIn0=	eyJpdiI6IjNSZVVnR1NLYzUyQU1mcXdCSlNEOVE9PSIsInZhbHVlIjoiNDFiKzNyTm5ud1JZL1o2Rng2ejVOZz09IiwibWFjIjoiZGJhMjQ1ZGRiNGE3Mzk2YWNkZDNiYTgzOWQ3MWU5MmY4NzVhMjBmMWQwZmRjNWNmZTRkN2NhMTdlYTU0NGM5YyIsInRhZyI6IiJ9	eyJpdiI6IjBWQnhONzJJR01RYVg4QzdiSisvVXc9PSIsInZhbHVlIjoiVkFjZlcxQm1weEl1RVZQcUdQdzJPUT09IiwibWFjIjoiNTMzYzhhNmI2MTY0OGZjOTMxMDQ4ZTc2M2NhYzQ4ZTUxNWMyNGFiZDE4MWZmZWRiM2Y4YzZlMTkzMmFmOWRjNiIsInRhZyI6IiJ9	\N	\N	\N	110045	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	1	1	2026-12-13 00:58:16	\N	7	2026-11-10 15:55:42	2026-12-14 15:08:06	\N	Abc	Xyz	7	95	\N	\N	\N	\N	\N	t	\N	0	\N	\N	\N	\N	\N	79b0edbcfe2223db4d2bea14e7a8f5851add40003c68fa5645ebaacb762a0a9d	64877372cf97527bc3946f8b6bb351f5962d8efe3a45cf2bc952c53419797487	\N	\N	\N	\N	\N
103	OH-AO-00057	7	104	\N	New Delhi	Amit Kumar Singh	eyJpdiI6InBSK0ZEcEpNdUR6NTNnSDF0UjZHdEE9PSIsInZhbHVlIjoiQXlGRy8rUWpXbDZpRHVBS3A1ODVVOG16QWowb2ZHU3ZWaHdpU0ZsMmNFZz0iLCJtYWMiOiIzMjM3NjYxMGUzMzliOWNmOGI0ZDFmZmQ1Y2RmMjE3MTZhNWQ1YmNjYTQxYjIzOWUyOWM1YjM2N2JkMTRlMWVlIiwidGFnIjoiIn0=	eyJpdiI6IklqTGpYVXpuTFMyRXpGcnU0eDJLclE9PSIsInZhbHVlIjoiSUdndUd2cXFvSFVtNUxxOWdHUWxLdz09IiwibWFjIjoiNTg2MjgyNmI4NjI0Yzg0ZjE4MDAwNDUwYzJlZThjMjg3NGI2NDQ2OTQ5NzJlMWQzMmFhZTllNTU1MGRmYTA1ZiIsInRhZyI6IiJ9	\N	\N	Cultural Dance Coordinator	eyJpdiI6IjlhMVhzTHRPU2l1N1hWQlJ1TFMyd3c9PSIsInZhbHVlIjoicVU3a1RYSUpBR1BRbUR4Z1VQeVlmZz09IiwibWFjIjoiYmM3MGI0Y2YwYjA1NDhhYWIwN2NiMzc1YWI3ZDYyNTQzYWJmMGNkNTg5Y2Y5OWUyMzhiYjE2MWYwNjEzNmRhZSIsInRhZyI6IiJ9	110045	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-23 14:49:12	2026-11-23 14:49:12	1	1	2026-12-28 13:05:11	\N	7	2026-11-23 14:49:12	2026-12-28 13:05:11	\N	Amit	Kumar Singh	7	91	Cultural Dance Academy	Cultural Institution	2026-11-23 14:49:12	2026-11-23 14:49:12	1.0	t	\N	0	\N	\N	\N	\N	\N	f70146bc5eb8d55bb441e6c1dc80611d162ddc2945401dd40968a6c830e15e6e	28e6008ad17ad8d273670d62dbe121ae8c5f7655c24881bf478db7be6838a808	\N	\N	\N	\N	\N
115	OH-AI-00059	5	104	\N	New Delhi	Hari Kumar	eyJpdiI6Ilo4Mk1oazNKZUFxcEdLbU9iS1lSMUE9PSIsInZhbHVlIjoiLzg5cVZkckNHNXhPYm4xQ3ozbThiQTlpbWlwai9ZM0taMWtZUFc1bVg0ND0iLCJtYWMiOiJmOTc4Y2E0YzdjM2M5MmY5MzQ5OTFmZjU0OGU3ZGY2MWEwYjkyMzU0M2U5ODYwMTlhYTEzZjBiNjQ2OWQ4N2MwIiwidGFnIjoiIn0=	eyJpdiI6InhPc3VaTzBLTGYyeW9zbnVvUWFZcEE9PSIsInZhbHVlIjoiOC84bi9naVJUNFl4Mk90Qk0yZnZGdz09IiwibWFjIjoiYzdkNzcwZGExZGJmOGNiY2JiZjcwZGJhNjM4YjIzNWY2ZWJhN2UxNzBmNmU5OWZlZWUxMjQzOGZmYmUyM2U0MiIsInRhZyI6IiJ9	\N	\N	\N	\N	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-25 10:47:30	2026-11-25 10:47:30	1	1	2026-11-29 20:01:46	\N	7	2026-11-25 10:47:30	2026-12-14 15:08:06	\N	Hari	Kumar	7	93	\N	\N	2026-11-25 10:47:30	2026-11-25 10:47:30	1.0	t	\N	0	\N	\N	\N	\N	\N	5e75c838028009eddd93071c545654fdd6c7f7d313a246e74c555e9bb8a1ff28	aa0c6638163e558e76cf07c2c2e829bd4ce1e307ce445c3fd11f3a31068197ec	\N	\N	\N	\N	\N
126	OH-ZCC-00126	8	104	\N	Udaipur	Shri Hemant	eyJpdiI6IlNjb3BPQVRtbUVUalNCQTRRMFc1clE9PSIsInZhbHVlIjoiWlRYdG1YalBGQU1Ia3FrZ3lqaUpHMGN1amRWSzBZN0ZnOVpoZEFvZ3hQST0iLCJtYWMiOiJiMTAxN2NlMmQ3NGQ0Y2RkYzQ5ZTc1ZWM2MjM1ZDJiYzZmODQxY2Y3YmZkZGZlNDM4ODg1MDdkZDM3ZDQxN2E4IiwidGFnIjoiIn0=	eyJpdiI6InhjTlJZTFRuT0wyTHNGOXl1dWE4a1E9PSIsInZhbHVlIjoiNXcrcUpCNDRCbFd2VEtGWUtzUzlUZz09IiwibWFjIjoiMDJhODY5OWUxNmIwNjI3ZWEwNTc0MzhiYzQ5YzBhMTgxY2QzMTIzYzNhZDQ3YTI4MDM4MzM2Nzg3MTZjMWNiNyIsInRhZyI6IiJ9	\N	\N	Program Executive	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	\N	\N	\N	2026-11-28 08:07:26	2026-12-14 15:08:05	\N	Hemant	\N	\N	\N	West Zone Cultural Centre (WZCC)	\N	\N	\N	\N	f	4	0	\N	\N	\N	\N	\N	86d0e0ebc2a7b04e1fe92393d5485b779a73943e022a3951d0a8a2d873ab992d	8532bddd7eb30c1b88b97381e65602ed114de59dbe72db490e0f300de70f484d	\N	\N	\N	\N	\N
127	OH-ZCC-00127	8	104	\N	Nagpur	Smt. Nisha Pande Bhalerao	eyJpdiI6InQyanZBUkx2UllIVzhocHRYaTBUa3c9PSIsInZhbHVlIjoiL1VRNFRtOC9hN1NBeXBQWjVwanVvVS9ERG5zTVg3bnFMb255VDVHV3FtOD0iLCJtYWMiOiJmNTE4YjdkZTNiZjJjZDM4YTkzMzgyNjBlODg0Mjk4OTczNGQwM2NiODNiNzE3ZDZlN2M0ZTMxM2QxMjE2OGJiIiwidGFnIjoiIn0=	eyJpdiI6ImRUZldUMFh2RUNaaU9WR3FEYkcvRkE9PSIsInZhbHVlIjoiVE9zTTBuSE9nOVBSLzdIbkxuL1BvZz09IiwibWFjIjoiNmI2MGRiZDYyN2YzNGQyMzc3NWQ1YjY0YmI1YTIzYjk1M2U1NDZjODljYjkxNTJmYWQ1MWU2OGJiNDczM2MwMyIsInRhZyI6IiJ9	\N	\N	Jr. Assistant	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	\N	\N	\N	2026-11-28 08:07:26	2026-12-14 15:08:05	\N	Nisha	Pande Bhalerao	\N	\N	South Central Zone Cultural Centre (SCZCC)	\N	\N	\N	\N	f	5	0	\N	\N	\N	\N	\N	d7d77fb787cd25ea872e29e101c0f3dc1821103d434ee03ee6ea842949bb094f	e6bd4f51fbab9e6f4977b1b753d5f276d4324439ecb0c4a273211a94b744e627	\N	\N	\N	\N	\N
129	OH-ZCC-00129	8	104	\N	Dimapur	Shri. S Arennungla Lomkumer	eyJpdiI6Ijd6QXNRSzJ0c1ZsUFdaWWgwM1pLQkE9PSIsInZhbHVlIjoiclowZnpmZ2xORFBkV295eEZaY3FGcllhd3BUZEYzRWRzM1VUZVhiTkxOcz0iLCJtYWMiOiIzOTUzMGFkMTdjODZkYWZiODk3YTY5NTAxMTAzMjI3OTgzN2E1OTgzODc2NzI3NGI3MjgxYjk3ODMyODE1MDE5IiwidGFnIjoiIn0=	eyJpdiI6InFNNE9RSDQzSGljd0x6eW5XcmZhRXc9PSIsInZhbHVlIjoiV3Z6UHpoWFhLZE1pNDdTM3ovUXhNZz09IiwibWFjIjoiNDE3YmVjNGRkNjNmMzhiMjgxNjRmYTU5NDM2NTlmM2Y0NTVlZDk5Y2U2NjU5MTNmZjM5MDZlOTE3ODZjZTkzZSIsInRhZyI6IiJ9	\N	\N	AAO	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	\N	\N	\N	2026-11-28 08:07:27	2026-12-14 15:08:05	\N	S	Arennungla Lomkumer	\N	\N	North East Zone Cultural Centre (NEZCC)	\N	\N	\N	\N	f	7	0	\N	\N	\N	\N	\N	aed601c9f4f4320958a93965b631cddbccafd814082fc2e67176b8965ac3ff17	1899328001432aeb649e89394ea36e4eabb81b08ebde4ce16ca5ca9a70488b9d	\N	\N	\N	\N	\N
140	OH-AI-00070	5	104	10	Testing	Amit Kumar Singh	eyJpdiI6Ik1seW9uNkpublNqSzdrRGtHdFZpWlE9PSIsInZhbHVlIjoicVF2MlY5Sm4yTmF1dVBKejJmbkl0eEgrZkdKQ0wrRG9LcDJaaStVMllhWT0iLCJtYWMiOiJlNmRlNGFlMjM3ZjQ2YTViNzVkY2Q1ODg2OTFjOTY0YWFlMDFiOGVlZTYwZDZkN2RhODE5ODhkMWZiNmQ0NTc4IiwidGFnIjoiIn0=	eyJpdiI6IkpBQW51Z2ZXaXdvRjJibjhGN0c4UVE9PSIsInZhbHVlIjoiNUljSWFJaWxJLzhrWVlIbTJkaTdEZz09IiwibWFjIjoiYWI4MjVhOTE3MmEyZGQ3YWEwZmM3YjVkYjhkNGQ3YTdhMjI3YzM2ZjMwNjhhOWE0NTZhZDE4NDczOTcxNGM3YiIsInRhZyI6IiJ9	\N	\N	\N	\N	767666	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-28 21:16:28	2026-11-28 21:16:28	1	1	2026-11-30 12:30:13	\N	128	2026-11-28 21:16:28	2026-12-14 15:08:06	\N	Amit	Kumar Singh	10	210	\N	\N	2026-11-28 21:16:28	2026-11-28 21:16:28	1.0	t	\N	0	\N	\N	\N	\N	\N	09a85669a135a6d406d340001911be93b06c826b302e8688c8903aff50067b1e	e4644c8e7e6831c0be4998833ed1224b2df6b80ed12d6b9a89d3f55670da145a	\N	\N	\N	\N	\N
142	OH-AI-00072	5	104	9	Aligarh	Dishank Sharma	eyJpdiI6IlJQZlFaQTRieGVLb2ptYkRKNWxRMVE9PSIsInZhbHVlIjoiTy9XYmdmTGkwL2dyUlV5VzBNL1liZzZRL1NoWUx4UWJGai9NMUNObDhWRT0iLCJtYWMiOiIwZTcyOTQ2ODAzODIzOTg0M2ZkYTI5YmY2YzI2NmM3YTg2ZWY3Nzg1NTE2ZmZjMWFjMjE4YjVkNzA2YzM2ZDVjIiwidGFnIjoiIn0=	eyJpdiI6ImdyeHdTTVBYWklmZDhYOFpvMjBkeHc9PSIsInZhbHVlIjoiZzE0d0dSWXBVWUNXd1JOcTNIWnVqZz09IiwibWFjIjoiYzRhZWIyYTZlMzE1ZGFkNWQzZDgzNmNiODQ1NzlkMjM1NjU0YTMxMTI0N2ExOGYyNWYxYWNmZmNkZGY1ZjA5OSIsInRhZyI6IiJ9	\N	\N	\N	\N	646546	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-30 17:45:25	2026-11-30 17:45:25	1	1	2026-11-30 17:45:57	\N	128	2026-11-30 17:45:25	2026-12-14 15:08:06	\N	Dishank	Sharma	9	136	\N	\N	2026-11-30 17:45:25	2026-11-30 17:45:25	1.0	t	\N	0	\N	\N	\N	\N	\N	47bc715882e66413713965d8477d8fc87b4a7241bc1b9e1f29b52b7be3be8aed	fcbd1ab4932ebdb072cecd1679b3009e7e8ab1cfb2424ffa62c4a0367f85d55d	\N	\N	\N	\N	\N
143	OH-AI-00073	5	104	9	Gunjarpar	OP Singh	eyJpdiI6ImhGSDEybU45dWo1RStKdnhlT3NpOUE9PSIsInZhbHVlIjoiSDVMWHkwbWVobFVZeFVncVZzQXZYUFhuQUNjQndBUHl5cC9pVHNaM25Pbz0iLCJtYWMiOiJkMDQyNTEwYjliOTc5OTI0YTk2YjRiNDZmYzNlM2YzYTU5ZTAxY2NmNTVjYjQ1MmY0OWVlYjhmOGMxNjRkZTZhIiwidGFnIjoiIn0=	eyJpdiI6IjBZY09rV09hNGdqSUVjdjFFUEMwaGc9PSIsInZhbHVlIjoiZ3lZckVVWG0yTktqMnhtTWYvNkllZz09IiwibWFjIjoiMTIxZmE5ZDk3OGNhMDc1NjJhMTc3MjNhYWJkMGFjMDIzNjBhZWZiMmQ4ZDM2MzY5YWYyN2M5YTQxNTJlZDQyNCIsInRhZyI6IiJ9	\N	\N	\N	\N	276404	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-12-01 11:10:07	2026-12-01 11:10:07	1	0	2026-12-01 11:10:29	\N	\N	2026-12-01 11:10:07	2026-12-14 15:08:06	\N	OP	Singh	9	140	\N	\N	2026-12-01 11:10:07	2026-12-01 11:10:07	1.0	f	\N	0	\N	\N	\N	\N	\N	d5c708877c63308a2956f9dae342783e929a6b043b501e1a11cf1ce79da65c25	c1f5e720c15c19d21037cbee14b9a374c9917c1631a95ec05b257b77eeab405e	\N	\N	\N	\N	\N
145	OH-AI-00074	5	104	9	Gunjarpar	Ajay Singh	eyJpdiI6IjR0QUp3bTZYMDZUS0p0MFJxUzBhR3c9PSIsInZhbHVlIjoiY2pEVEt3bWtEUU5FQlFmTjc3ajVnUHpZandNMkRiV2QrdXNLeEdjVFFhcz0iLCJtYWMiOiI1YTk2YTFkNTkyYWMwMzgyZWZlMjI0NDBlYzFjNTZiYzY3MjdjOTQ0MmY1ZTA5YzY5YTVlZTNhNzJjYWVlZjI3IiwidGFnIjoiIn0=	eyJpdiI6IlYxN0Z0QUo0ZXltblhGVWpmSHFYM3c9PSIsInZhbHVlIjoibWhRK2doYXcyOXFEdmpubGxjRXhCdz09IiwibWFjIjoiOTNlNWU3NDZlMzk5M2ZiZGJhYTAyYzliMGRjY2I3OTM0NzE2MjVlNjNjYWVhNTMwNzdkZWM3MDY1Mzc2M2RiYSIsInRhZyI6IiJ9	\N	\N	\N	\N	276404	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-12-04 15:08:48	2026-12-04 15:08:48	1	1	2026-12-29 17:22:09	\N	1	2026-12-04 15:08:48	2026-12-29 17:22:09	\N	Ajay	Singh	9	140	\N	\N	2026-12-04 15:08:48	2026-12-04 15:08:48	1.0	t	\N	0	\N	\N	\N	\N	\N	7e00c160acde7e9dd7e577a7c96bf1b1f7de568639c211f378ba59da6adc9772	4014c3066f31db2bb616bccddce525cdec9f8fa856a84c038a1dd5d82e99ad0c	\N	\N	\N	\N	\N
141	OH-AI-00071	5	104	10	Demo	Harish Kumar Sharma	eyJpdiI6ImZjMlJNVysyN2QrNG9ScjhaUVN2Y1E9PSIsInZhbHVlIjoiTXJ0ZmJUdGlaZ2RYdmZSRUlVeWYwcVh1Q09Bb2VOeDZVS1dQY29DdVI1bz0iLCJtYWMiOiI3M2I3N2ZmMGYxMmQyOGE4ZDczYTkyOTI2N2ZjOTI1MWFlMWM1NTY4NzAyMjM0Yjc5NjAxNzRmOTU3ZTdlNGRjIiwidGFnIjoiIn0=	eyJpdiI6Ik85b0N1SVJGb21TaUUrSnVXVlFXVEE9PSIsInZhbHVlIjoiRkNLbS90SnYra0dMSkRvRSs0VVpRQT09IiwibWFjIjoiODAwMTE1OGI3M2QzMmEyNjFiOGYyNWIxZGFjNGU3MWRhMTBmMTg4MGNmYjNhYmM1Zjg5Y2JiMzgzZmFiNDJjOSIsInRhZyI6IiJ9	\N	\N	\N	\N	575757	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-11-29 18:36:53	2026-11-29 18:36:53	1	1	2026-12-14 16:29:45	\N	1	2026-11-29 18:36:53	2026-12-18 15:02:44	\N	Harish	Kumar Sharma	10	210	\N	\N	2026-11-29 18:36:53	2026-11-29 18:36:53	1.0	t	\N	0	\N	\N	\N	\N	\N	1be16490f0c3d69042bb6ad59a9bca250d436ac964f3c9153a191cd665dcdb11	befdc0a7bfa9f71a236a1cc0a3fdfcc846bc9917a038910687bf5752398a272f	\N	\N	\N	\N	\N
146	OH-AI-00075	5	104	9	Aligarh	Sunil Sharma	eyJpdiI6IkxlNVg2VnFhUkpxSG43NTBkTFNNanc9PSIsInZhbHVlIjoieHd5QWxaN0x0dzFrS0wyUkxBeDhNUT09IiwibWFjIjoiODdkNGU3OGZmZTY2MGM3OTU3YjRhYWMzNzNlMjgxYTE2MTJkZDViYWM3Yjc3ZWExMzIyOGIwMTM0YTE0MGY1NiIsInRhZyI6IiJ9	eyJpdiI6IkZPUjNZUnlJK1JXbGk3TVR0TW5xRkE9PSIsInZhbHVlIjoieDdOVStScldiTTlqUGtQK0V2czBrdz09IiwibWFjIjoiZjdhMWFjMDVkMTAxNTUyNmY5OGIxMTU1YjdkZmU5NjZkZjlmMWUwZmQ4ZGRkNjNiM2U2NjUzM2M3YzYyZGZiNSIsInRhZyI6IiJ9	eyJpdiI6IjI4U2lXM1ZpM3doNEExeERvSkR5ZHc9PSIsInZhbHVlIjoib1phdEpBYmdCTDl6WGZGcldHaWQ0QT09IiwibWFjIjoiZTVmZTJkYmY5ZTNkMDRhM2NhOTE0NWU4ODdjODlhOGIxMDdlNzgwZmE3M2EzNTAxNTNiYmUyYTcyMDczN2M2YiIsInRhZyI6IiJ9	\N	\N	\N	276404	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	2026-12-08 11:25:26	2026-12-08 11:25:26	1	0	2026-12-08 12:08:24	\N	146	2026-12-08 11:25:26	2026-12-14 15:08:06	\N	Sunil	Sharma	9	136	\N	\N	2026-12-08 11:25:26	2026-12-08 11:25:26	1.0	t	\N	0	\N	\N	\N	\N	\N	e7086ed8f3cfce64065bd4c32d8ee20a142def3285f9032d8a3ffd05d5cd9a09	d7a2afa294a6fc05c3fa97c58ea2ab1c434c04b48bf184fa23be75839287820d	\N	\N	\N	\N	\N
147	OH-AI-00076	5	104	9	Mubarkpur	Krishn Kant	eyJpdiI6Ii9VU1JWbDlSOEZaYUpjV3p3bnI3NHc9PSIsInZhbHVlIjoiNXB1VjVOYlh0a045bWRQbXFZbkx3bWkrWlRicG5Da2FZeU41NzEzbDkxMD0iLCJtYWMiOiIxY2ZjYWQ0NzFlNDgyNzI5NzdlYTYxNGQyNDAxNTBkOWY0ZGJlMDkwZWNmODBkMWZkNjI1NjU4MWFhMzM5N2VmIiwidGFnIjoiIn0=	eyJpdiI6IldKUVhUT1dMMDNobFNnZkZIczJxZlE9PSIsInZhbHVlIjoiUlBJamNneTRXbG9oWTBkY25paHZWZz09IiwibWFjIjoiMjc2OGJhOTNiZDM4OTE2MmFiNTRhZGMzZWZjOTRmNzVmNjU5ZTBjOTcyNzZjNzI1MzhjNjY2ZGFiYmYyNDZiNCIsInRhZyI6IiJ9	eyJpdiI6Ik9LWTJVanNTUmkyN3crN0tWaE1kMmc9PSIsInZhbHVlIjoiMnlqSVRTRXY2K3JtSjYwWmx1Yml5QT09IiwibWFjIjoiMzUzYWEzYWRiY2U1YzEwMmFlNjE1OGE3NWYzYjQzYzhmYzM0YTgzNTMzZGRmNDk3ZDEwZWVlMzRmMzY0ZjlmNCIsInRhZyI6IiJ9	\N	\N	\N	276404	$2y$12$P6bGT7YWzcmPV/wRbpnGL.p1mQOvhXyWbINF4whDEuyd6v7JXrIGK	2026-12-14 15:31:25	2026-12-14 15:31:25	1	1	2026-12-14 15:32:23	\N	128	2026-12-14 15:31:25	2026-12-14 16:59:22	\N	Krishn	Kant	9	140	\N	\N	2026-12-14 15:31:25	2026-12-14 15:31:25	1.0	t	\N	0	\N	\N	\N	\N	\N	26f020d5cc057095ed49826550fbe59e2a6d2ae59ac1782f48878964a72c60b8	ad62ac0c3616732ef5f67a478b12684206f30b85dd85ebc5d3a41762f581d082	\N	\N	\N	\N	\N
148	OH-AG-00077	6	104	9	Mubarakpur	Krishna Pandey	eyJpdiI6IlY1NkJ6cDc2Y2RabWFWY0J1amFRakE9PSIsInZhbHVlIjoiQVlwUXoyMXhpT3NZQ2hDZXduYU9hMXc1cjlodys1WUcvajZIY2NibkFIWT0iLCJtYWMiOiJiZjFhYThlZmZiNGI5YjE3M2U0MWY3MTRmOThmN2I4ZTNmZjVhYWZmYmQ1MDgxNzgxZGE5NTVjMWUxMWJkYWQ0IiwidGFnIjoiIn0=	eyJpdiI6ImpRLzBnblRlN1lsYXFuR2tzMGhzMkE9PSIsInZhbHVlIjoiQ1BGZEQ4Vk1PZTBYd2ZLanlTV0dyUT09IiwibWFjIjoiZmZiM2I1ZGZlMzQzYTg5ZTIzNzJjMGY3ZGVhMTY3YTk4NmZjYWI4ZDQyN2UzOTQzMjkzYWU2OTM4OTRmNDBkNiIsInRhZyI6IiJ9	\N	\N	Group Leader	eyJpdiI6IlRoUDlyWVp1MUJNWGZCRG1PM3F4T2c9PSIsInZhbHVlIjoieitIOElPTXRPVjdmQm9EVlJEd21yTG5UcDBKYVUwQWFBYTduTm94eTd2cz0iLCJtYWMiOiJjN2IwMDEyYjExMDdhNmQyY2QwNzY0M2EyZGNmZThhMTdiODU0NzFmNzhjNDhhYzYwZDdiMjM4ZmQ4NDAxNDMwIiwidGFnIjoiIn0=	276404	$2y$12$x7fmQ7UZD/0/QaBUuMd7ZuSEBaVN4lP1ZK6BZNQLOjwcJlZp706ki	2026-12-14 15:38:54	2026-12-14 15:38:54	1	1	2026-12-14 15:39:52	\N	128	2026-12-14 15:38:54	2026-12-14 16:56:35	\N	Krishna	Pandey	9	140	Song Dance Group 1	\N	2026-12-14 15:38:54	2026-12-14 15:38:54	1.0	t	\N	0	\N	\N	\N	\N	\N	16e8a45d3802449b88b283054b82b5ecc32526b892c8700211c444b68ff4fe1d	b497cb3dbd3f302593901017ca4c1484ce823b03fba4e60b52b730d84b17c623	\N	\N	\N	\N	\N
128	OH-ZCC-00128	8	104	\N	Prayagraj	Shri Abhinav Rai	eyJpdiI6IkFGSU5IWlg1ejhnVDJyZTNwdU1FVnc9PSIsInZhbHVlIjoiK2sxeFY1NnFWdlpFZWNRVXZvem5oUVh4WVROdkNic2lCUjdjbUwrYWY1bz0iLCJtYWMiOiI5ZWJmNTJhNTljZTE5OThjMzQ1ZTkyZDExMGQ5MjliMmY1MjUxM2NlZTNiZGRiM2UxOGMyMjA3ODU4OWQ1NTljIiwidGFnIjoiIn0=	eyJpdiI6IjBRUFdXeGMzYVB3Tk1rMVhmaWIrV1E9PSIsInZhbHVlIjoiQkZ0SHRSeDhGZER5VzJ0L0dqaEJ3QT09IiwibWFjIjoiMjA2NTBiMTg1NjJiOWFkYWFkMWJhODQ3NzdlMzBmMTViMDk5Y2Q1YzFhMGE1OGM0ZmFiNmY4MzhlMDRjOWJiMSIsInRhZyI6IiJ9	\N	\N	Assistant (Admin.)	\N	\N	$2y$12$MiXnGzASu8sEMJgdc5wLJOqI2F.3Kkg3/tZ3JSQLyBzCASOpxJpY.	\N	\N	1	1	2026-12-29 17:19:36	\N	\N	2026-11-28 08:07:26	2026-12-29 17:19:36	\N	Abhinav	Rai	\N	\N	North Central Zone Cultural Centre (NCZCC)	\N	\N	\N	\N	f	6	0	\N	\N	\N	\N	\N	b689a1a6240833a2f2209c6e2ddc8193e96c05b83067e575906ad4ff291cfec0	2f98e94163c187adb318b86724e3c9e3c2942ee4acea4b8073ae3b93c3b8361b	\N	\N	\N	\N	\N
152	OH-CC-00152	12	104	\N	New Delhi	CCRT Approver	eyJpdiI6Ikg3UHhrWUREdnZENGdKSnI2aUhiNXc9PSIsInZhbHVlIjoiZW9KakEvOTlPSXFPeThIUFBLM0JhMEY1R3c2WmF1WlRmcVdNdWxXUDk3ST0iLCJtYWMiOiIwMDkxOGVkZTFiMWMzYjRiOGIwMTY0MDEyMGI3YjdhNDRjNDE1NmJiZjY4MjE2ZGMxNjRlODlmMzJjOTMwYTZmIiwidGFnIjoiIn0=	\N	\N	\N	Approving Officer	\N	\N	$2y$12$KKNMK9ACZqCFTKgvXi9VTes.nXutiAl6Q34yWN44hGa1ElKir9h6i	2026-12-14 18:49:52	\N	1	1	\N	\N	\N	2026-12-14 18:49:52	2026-12-18 16:45:34	\N	CCRT	Approver	\N	\N	Centre for Cultural Resources and Training (CCRT)	\N	\N	\N	\N	f	8	0	\N	\N	\N	\N	\N	cc25ea326146e35eb6b5a82d97ec8f96ae9c8985763ca5037c7e7d3fc0e0ce94	\N	\N	\N	\N	\N	\N
153	OH-CC-00153	12	104	\N	Chennai	KF Approver	eyJpdiI6IlcrME84dlZFcml6Unlaais0ZkVoNWc9PSIsInZhbHVlIjoidzhXZEZ1dXAzNWZrY3l2RWtJdlZtcE1wNkRQZGJ0eWd5RkN4Mnl1ZmN6RT0iLCJtYWMiOiIwOGEyZDIyNGQyZTI5NWQ1ZDdiNjAxYjdhMTc5MTlhZmYzYWNjOTgwODZmZGEwZWIwY2I3ZDg2YmJmM2Q1ZjhjIiwidGFnIjoiIn0=	\N	\N	\N	Approving Officer	\N	\N	$2y$12$1zpDQzaQJesO5FrLhAum1OF/lalhk8LlVkEEPHpMp02ju8xfEywCm	2026-12-14 18:49:52	\N	1	1	\N	\N	\N	2026-12-14 18:49:53	2026-12-18 16:45:34	\N	KF	Approver	\N	\N	Kalakshetra Foundation (KF)	\N	\N	\N	\N	f	9	0	\N	\N	\N	\N	\N	5746ab9ef241acc4eb728a8d74ff981eee7941bf4f5ca545c5b31315fe490ed3	\N	\N	\N	\N	\N	\N
151	OH-AG-00080	6	104	9	Gunjarpar	Ajay Singh	\N	eyJpdiI6IjR6aFJ6aDl4SE8ySjRsK2xKb3A0dlE9PSIsInZhbHVlIjoiNkpGYmE0dEJ6M3B2Zm50YXdWUk1XZz09IiwibWFjIjoiZjk2ZWM5YzUyYzg5OGI2MmExZGZmNzJkZGFjZDlmYjVmZjU4ZGM5YjhiNjRkNzQ3MTAyZDhlYmY5Y2M3ZTE0YyIsInRhZyI6IiJ9	\N	\N	\N	\N	276404	$2y$12$YGWItJ8fkZ.aIgcw/Xeon.vEGwI9K76FuWeRsqnimvaFDOXVAP4G.	\N	2026-12-04 15:08:48	1	0	2026-12-23 18:17:04	145	\N	2026-12-14 18:31:15	2026-12-23 18:17:04	\N	Ajay	Singh	9	140	Ajay Artist Group 2	\N	2026-12-14 18:31:15	2026-12-14 18:31:15	1.0	f	\N	0	\N	\N	\N	\N	145	\N	4014c3066f31db2bb616bccddce525cdec9f8fa856a84c038a1dd5d82e99ad0c	\N	\N	\N	\N	\N
1	IND-S-00001	1	104	7	Delhi	Opportunity Hub Admin	eyJpdiI6IjdIbXhVY1pJSWNOdnlIeTdROUZaWnc9PSIsInZhbHVlIjoiL3gycEF4cDcxZkpvK3cvQ2swaEtsTFFzVzFTb2hpbFh0TGtoS21CMHVEcz0iLCJtYWMiOiI0MDBmMjdkZWY3NmQ2Nzk0ODk2Y2MxNDEwNjNkZjM3Y2FkZjE4MjIzYTdhZTkwYTY5ZTQzYjQ5N2MzYjk4Y2E1IiwidGFnIjoiIn0=	eyJpdiI6ImNQdkpUbmlvVHBFdmNnOUZuMVRSV2c9PSIsInZhbHVlIjoiMCtlZU1MRDIvTWYvbjkrTWh4dXhXdz09IiwibWFjIjoiN2I5OGVjOWZmMmQ2NjQzNDRhNzg1YmRhODg4NjMzYjRlZGU2MWRkYjgzZDRmY2ExYjBlYjdlYTY3ZjZkOGNhMyIsInRhZyI6IiJ9	eyJpdiI6IjVOTTArbUZBdzdSVlpoOG9FYzRJdGc9PSIsInZhbHVlIjoidWFCMVhuRy90TGxoRlhhWG1iaDl6dz09IiwibWFjIjoiMTA5Yzc5ODNhZGE5Y2ZmYmNhMTU5M2YyNDE1YTFlZDExY2VhYjBhN2JmNWFiYTE0ZjRlMjA1MDcxNjg3M2Y0MiIsInRhZyI6IiJ9	eyJpdiI6InB1TGgwc21HYUF6RmRjWGlnQ01mcEE9PSIsInZhbHVlIjoiS05KR2tUN0dzV2FlZzk4VkxmVFh5UT09IiwibWFjIjoiYjU0MzMyM2E0ZWFhNzE2MTU0ZDE5MzA3NDk1MjcwZjk2OGM5MDE5MmY2NjFhMGUyNTQzYjM3ZWY4MDIzMmJjZCIsInRhZyI6IiJ9	Designation	eyJpdiI6IlBTYW0vWWlnZTh1V1pkMUd2bW9oSkE9PSIsInZhbHVlIjoiWUZORnRHUzRxRWNjQjVuekZhWVRGam5zcGFPREF3SUg5R0NtUEpLRUcveExPeWgyaTRpY0IwN2VXRnRBVHNGVyIsIm1hYyI6ImVmMzVlYzcyMWZkMjYzYTQwNzdmZmI2OTdlZGIwZmI1MTVjMmMzZDk3NTZlMzIyNjkzMzM4N2U0MGRjYzc5MWUiLCJ0YWciOiIifQ==	110001	$2y$12$DmZ52uU5231pfgwW2qf/FuT8J5MKLNZ5NUoIuQvWg7g/peVqsUO9G	\N	\N	1	1	2026-12-24 12:58:02	\N	1	2025-12-23 05:29:08	2026-12-24 12:58:02	fatehr	Opportunity Hub	Admin	7	83	\N	\N	\N	\N	\N	f	\N	0	\N	\N	\N	\N	\N	4b5a396894c778da61f19ee6faaa53a98a4f1bc3c4d4f140ae13cd7ec7e44c68	feff8f16a021e20b35dea981f8367e3a24106ad670671cb8f5fa1ec57f22b9e3	\N	\N	\N	\N	\N
\.


--
-- Data for Name: videos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.videos (id, title, video_type, video_url, assets_id, date, sortorder, active, created_by, updated_by, created_at, updated_at, is_deleted, deleted_by, deleted_at) FROM stdin;
1	Title	2	\N	23	2026-10-30	2	1	1	\N	2026-09-30 11:26:10	2026-09-30 11:26:10	0	\N	\N
2	test youtube	1	FtBzf8VgSUU	\N	2027-04-30	11	1	1	1	2026-09-30 11:45:24	2026-11-03 11:06:25	0	\N	\N
\.


--
-- Data for Name: workshops; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.workshops (id, title, description, art_form_ids, state_id, district_id, venue, map_url, starts_at, ends_at, seats, contact_person, contact_mobile, contact_email, attachment, zcc_id, status, created_by, updated_by, created_at, updated_at) FROM stdin;
3	Titlw	Test Daata	59,62	7	93	Delhi	\N	2026-12-22 10:00:00	2026-12-27 10:00:00	10	\N	\N	\N	\N	\N	1	1	1	2026-12-13 01:07:30	2026-12-13 01:07:30
4	Kathak Intensive: Lucknow Gharana Techniques	A five-day intensive on tatkaar, chakkars and abhinaya of the Lucknow gharana, with a closing baithak performance by participants.	59,60	9	137	North Central Zone Cultural Centre Auditorium, Civil Lines, Prayagraj	\N	2026-12-20 10:00:00	2026-12-24 17:00:00	30	Programme Officer	9876543210	workshops@example.com	\N	6	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
5	Hindustani Vocal Workshop: Raga and Bandish	Raga development, alaap and bandish singing for young vocalists. Participants should have at least two years of formal training.	71,72	7	93	Kamani Auditorium, Copernicus Marg, New Delhi	\N	2026-12-24 10:00:00	2026-12-26 17:00:00	40	Programme Officer	9876543210	workshops@example.com	\N	\N	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
6	Bharatanatyam Margam Workshop	Learn the structure of a Bharatanatyam margam from alarippu to tillana, with sessions on nattuvangam and stage presentation.	59,62	31	653	South Zone Cultural Centre, Egmore, Chennai	\N	2026-12-28 10:00:00	2027-01-02 17:00:00	25	Programme Officer	9876543210	workshops@example.com	\N	3	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
7	Folk Theatre and Nautanki Production Lab	Script, music and stagecraft of traditional Nautanki, ending with a short public performance by the participants.	86,89	9	135	Sur Sadan, Agra	\N	2027-01-01 10:00:00	2027-01-04 17:00:00	35	Programme Officer	9876543210	workshops@example.com	\N	6	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
8	Puppetry for Storytellers	String and shadow puppetry: making simple puppets, manipulation techniques and building a short story for performance.	86,90	8	102	Jawahar Kala Kendra Annexe, Ajmer	\N	2027-01-04 10:00:00	2027-01-08 17:00:00	20	Programme Officer	9876543210	workshops@example.com	\N	1	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
9	Kalaripayattu and Physical Theatre	Kalaripayattu movement vocabulary for performers: flexibility, breath and stage combat for dance and theatre artists.	620,625	30	640	Kerala Kalamandalam Extension Centre, Ernakulam	\N	2027-01-08 10:00:00	2027-01-11 17:00:00	24	Programme Officer	9876543210	workshops@example.com	\N	3	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
10	Gatka Training Camp for Young Artists	Traditional Gatka forms, safety and choreography for stage performance. Open to artists aged 16 to 30.	620,623	3	33	Khalsa College Grounds, Amritsar	\N	2027-01-11 10:00:00	2027-01-13 17:00:00	50	Programme Officer	9876543210	workshops@example.com	\N	1	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
11	Rabindra Sangeet: Voice and Expression	Pronunciation, swaralipi reading and expression in Rabindra Sangeet, with sessions by senior exponents.	76,80	19	367	Eastern Zonal Cultural Centre, Salt Lake, Kolkata	\N	2027-01-16 10:00:00	2027-01-19 17:00:00	30	Programme Officer	9876543210	workshops@example.com	\N	2	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
12	Mural Painting: Bhitti Chitra Traditions	Hands-on workshop on traditional wall painting: surface preparation, natural colours and composition.	632,634	24	524	West Zone Cultural Centre Art Gallery, Ahmedabad	\N	2027-01-23 10:00:00	2027-01-29 17:00:00	18	Programme Officer	9876543210	workshops@example.com	\N	4	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
13	Odissi Abhinaya Masterclass	Expressional dance (abhinaya) in Odissi through Gita Govinda ashtapadis.	59,61	21	414	Odisha Sangeet Natak Akademi Hall, Anugul	\N	2026-11-14 10:00:00	2026-11-16 17:00:00	25	Programme Officer	9876543210	workshops@example.com	\N	2	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
14	Carnatic Instrumental Ensemble	Ensemble playing for veena, violin, flute and mridangam artists, ending with a concert.	71,75	27	607	Chowdiah Memorial Hall, Bengaluru	\N	2026-10-30 10:00:00	2026-11-03 17:00:00	30	Programme Officer	9876543210	workshops@example.com	\N	5	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
15	Clay Modelling and Mask Making	Traditional clay modelling and mask making for theatre and festival use.	632,638	18	334	Srimanta Sankaradeva Kalakshetra Outreach Centre, Barpeta	\N	2026-10-15 10:00:00	2026-10-18 17:00:00	20	Programme Officer	9876543210	workshops@example.com	\N	7	1	1	1	2026-12-14 17:20:34	2026-12-14 17:20:34
\.


--
-- Data for Name: zcc_states; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.zcc_states (id, zcc_id, state_id, region_id, created_at, updated_at) FROM stdin;
52	1	2	2	2026-11-28 09:16:55	2026-11-28 09:16:55
53	1	6	6	2026-11-28 09:16:55	2026-11-28 09:16:55
54	1	3	3	2026-11-28 09:16:55	2026-11-28 09:16:55
55	1	8	8	2026-11-28 09:16:55	2026-11-28 09:16:55
56	1	5	5	2026-11-28 09:16:55	2026-11-28 09:16:55
57	1	1	1	2026-11-28 09:16:55	2026-11-28 09:16:55
58	1	13	13	2026-11-28 09:16:55	2026-11-28 09:16:55
59	1	4	4	2026-11-28 09:16:55	2026-11-28 09:16:55
60	2	18	17	2026-11-28 09:16:55	2026-11-28 09:16:55
61	2	10	10	2026-11-28 09:16:55	2026-11-28 09:16:55
62	2	20	19	2026-11-28 09:16:55	2026-11-28 09:16:55
63	2	14	14	2026-11-28 09:16:55	2026-11-28 09:16:55
64	2	21	20	2026-11-28 09:16:55	2026-11-28 09:16:55
65	2	11	11	2026-11-28 09:16:55	2026-11-28 09:16:55
66	2	16	16	2026-11-28 09:16:55	2026-11-28 09:16:55
67	2	19	18	2026-11-28 09:16:55	2026-11-28 09:16:55
68	2	35	33	2026-11-28 09:16:55	2026-11-28 09:16:55
69	3	26	25	2026-11-28 09:16:55	2026-11-28 09:16:55
70	3	27	26	2026-11-28 09:16:55	2026-11-28 09:16:55
71	3	30	29	2026-11-28 09:16:55	2026-11-28 09:16:55
72	3	34	32	2026-11-28 09:16:55	2026-11-28 09:16:55
73	3	31	30	2026-11-28 09:16:55	2026-11-28 09:16:55
74	3	35	33	2026-11-28 09:16:55	2026-11-28 09:16:55
75	3	15	15	2026-11-28 09:16:55	2026-11-28 09:16:55
76	3	32	31	2026-11-28 09:16:55	2026-11-28 09:16:55
77	4	8	8	2026-11-28 09:16:55	2026-11-28 09:16:55
78	4	25	24	2026-11-28 09:16:55	2026-11-28 09:16:55
79	4	28	27	2026-11-28 09:16:55	2026-11-28 09:16:55
80	4	24	23	2026-11-28 09:16:55	2026-11-28 09:16:55
81	4	29	28	2026-11-28 09:16:55	2026-11-28 09:16:55
82	5	26	25	2026-11-28 09:16:55	2026-11-28 09:16:55
83	5	27	26	2026-11-28 09:16:55	2026-11-28 09:16:55
84	5	23	22	2026-11-28 09:16:55	2026-11-28 09:16:55
85	5	25	24	2026-11-28 09:16:55	2026-11-28 09:16:55
86	5	22	21	2026-11-28 09:16:55	2026-11-28 09:16:55
87	5	34	32	2026-11-28 09:16:55	2026-11-28 09:16:55
88	6	9	9	2026-11-28 09:16:55	2026-11-28 09:16:55
89	6	23	22	2026-11-28 09:16:55	2026-11-28 09:16:55
90	6	10	10	2026-11-28 09:16:55	2026-11-28 09:16:55
91	6	6	6	2026-11-28 09:16:55	2026-11-28 09:16:55
92	6	7	7	2026-11-28 09:16:55	2026-11-28 09:16:55
93	6	8	8	2026-11-28 09:16:55	2026-11-28 09:16:55
94	6	5	5	2026-11-28 09:16:55	2026-11-28 09:16:55
95	7	12	12	2026-11-28 09:16:55	2026-11-28 09:16:55
96	7	18	17	2026-11-28 09:16:55	2026-11-28 09:16:55
97	7	14	14	2026-11-28 09:16:55	2026-11-28 09:16:55
98	7	38	35	2026-11-28 09:16:55	2026-11-28 09:16:55
99	7	39	36	2026-11-28 09:16:55	2026-11-28 09:16:55
100	7	37	34	2026-11-28 09:16:55	2026-11-28 09:16:55
101	7	11	11	2026-11-28 09:16:55	2026-11-28 09:16:55
102	7	16	16	2026-11-28 09:16:55	2026-11-28 09:16:55
\.


--
-- Data for Name: zcc_status_corrections; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.zcc_status_corrections (id, user_id, old_status, new_status, corrected_at) FROM stdin;
1	31	1	0	2026-11-28 08:07:23
2	32	1	0	2026-11-28 08:07:23
3	33	1	0	2026-11-28 08:07:23
4	121	1	0	2026-11-28 08:07:23
\.


--
-- Data for Name: zcc_transfers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.zcc_transfers (id, user_id, from_zcc_id, to_zcc_id, status, reason, requested_by, decided_by, decided_at, decision_remarks, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: zonal_cultural_centres; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.zonal_cultural_centres (id, code, name, headquarters, contact_person, contact_designation, contact_mobile, contact_mobile_alt, contact_email, "position", status, created_at, updated_at, building_photo, kind) FROM stdin;
1	NZCC	North Zone Cultural Centre	Patiala	Mrs. Gulshan Kaur	Asst. Director Admn	7341121749	\N	ohp-nzcc@gmail.com	1	1	2026-11-28 08:07:24	2026-11-28 09:16:19	\N	zcc
2	EZCC	Eastern Zonal Cultural Centre	Kolkata	Shri Bidyut Sarkar	Section Officer	9062959777	\N	ohp-ezcc@gmail.com	2	1	2026-11-28 08:07:25	2026-11-28 09:16:19	\N	zcc
3	SZCC	South Zone Cultural Centre	Thanjavur	Shri. Mariappan	AAO Estt.	7339031693	\N	ohp-szcc@gmail.com	3	1	2026-11-28 08:07:25	2026-11-28 09:16:20	\N	zcc
4	WZCC	West Zone Cultural Centre	Udaipur	Shri Hemant	Program Executive	9414162733	7976417394	ohp-wzcc@gmail.com	4	1	2026-11-28 08:07:25	2026-11-28 09:16:20	\N	zcc
5	SCZCC	South Central Zone Cultural Centre	Nagpur	Smt. Nisha Pande Bhalerao	Jr. Assistant	7385845890	\N	ohp-sczcc@gmail.com	5	1	2026-11-28 08:07:26	2026-11-28 09:16:20	\N	zcc
6	NCZCC	North Central Zone Cultural Centre	Prayagraj	Shri Abhinav Rai	Assistant (Admin.)	7783987420	\N	ohp-nczcc@gmail.com	6	1	2026-11-28 08:07:26	2026-11-28 09:16:21	\N	zcc
7	NEZCC	North East Zone Cultural Centre	Dimapur	Shri. S Arennungla Lomkumer	AAO	7085917196	\N	ohp-nezcc@gmail.com	7	1	2026-11-28 08:07:26	2026-11-28 09:16:21	\N	zcc
8	CCRT	Centre for Cultural Resources and Training	New Delhi	CCRT Approver	Approving Officer	\N	\N	ccrt-approver@gmail.com	101	1	2026-12-14 18:48:21	2026-12-14 18:49:52	\N	institution
9	KF	Kalakshetra Foundation	Chennai	KF Approver	Approving Officer	\N	\N	kalakshetra-approver@gmail.com	102	1	2026-12-14 18:48:21	2026-12-14 18:49:53	\N	institution
10	NSD	National School of Drama	New Delhi	NSD Approver	Approving Officer	\N	\N	nsd-approver@gmail.com	103	1	2026-12-14 18:48:21	2026-12-14 18:49:53	\N	institution
11	SNA	Sangeet Natak Akademi	New Delhi	SNA Approver	Approving Officer	\N	\N	sna-approver@gmail.com	104	1	2026-12-14 18:48:21	2026-12-14 18:49:53	\N	institution
\.


--
-- Name: account_status_histories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.account_status_histories_id_seq', 40, true);


--
-- Name: activity_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.activity_logs_id_seq', 222, true);


--
-- Name: announcements_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.announcements_id_seq', 4, true);


--
-- Name: art_award_masters_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_award_masters_id_seq', 32, true);


--
-- Name: art_centres_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_centres_id_seq', 4, true);


--
-- Name: art_forms_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_forms_id_seq', 1317, true);


--
-- Name: art_group_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_group_types_id_seq', 16, true);


--
-- Name: art_institution_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_institution_types_id_seq', 12, true);


--
-- Name: art_languages_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_languages_id_seq', 87, true);


--
-- Name: art_regions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.art_regions_id_seq', 38, true);


--
-- Name: artist_availabilities_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_availabilities_id_seq', 47, true);


--
-- Name: artist_awards_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_awards_id_seq', 45, true);


--
-- Name: artist_group_details_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_group_details_id_seq', 11, true);


--
-- Name: artist_group_members_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_group_members_id_seq', 19, true);


--
-- Name: artist_institution_details_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_institution_details_id_seq', 15, true);


--
-- Name: artist_institution_portfolio_links_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_institution_portfolio_links_id_seq', 6, false);


--
-- Name: artist_performance_calls_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_performance_calls_id_seq', 15, true);


--
-- Name: artist_portfolio_links_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_portfolio_links_id_seq', 188, true);


--
-- Name: artist_profile_revision_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_profile_revision_events_id_seq', 55, true);


--
-- Name: artist_profile_revisions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_profile_revisions_id_seq', 28, true);


--
-- Name: artist_registrations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_registrations_id_seq', 66, true);


--
-- Name: artist_social_links_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_social_links_id_seq', 9, true);


--
-- Name: artist_status_histories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.artist_status_histories_id_seq', 32, true);


--
-- Name: assets_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.assets_id_seq', 59, true);


--
-- Name: banners_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.banners_id_seq', 16, true);


--
-- Name: booking_matches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.booking_matches_id_seq', 54, true);


--
-- Name: booking_media_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.booking_media_id_seq', 10, true);


--
-- Name: booking_requirement_slots_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.booking_requirement_slots_id_seq', 22, true);


--
-- Name: booking_requirements_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.booking_requirements_id_seq', 35, true);


--
-- Name: contents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.contents_id_seq', 47, true);


--
-- Name: countries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.countries_id_seq', 251, false);


--
-- Name: data_requests_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.data_requests_id_seq', 10, true);


--
-- Name: districts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.districts_id_seq', 853, false);


--
-- Name: documents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.documents_id_seq', 13, false);


--
-- Name: email_otps_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.email_otps_id_seq', 101, true);


--
-- Name: engagement_partner_profiles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.engagement_partner_profiles_id_seq', 11, true);


--
-- Name: event_media_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.event_media_id_seq', 17, false);


--
-- Name: events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.events_id_seq', 12, true);


--
-- Name: form_field_options_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.form_field_options_id_seq', 1, false);


--
-- Name: forms_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.forms_id_seq', 1, false);


--
-- Name: galleries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.galleries_id_seq', 13, true);


--
-- Name: institution_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.institution_types_id_seq', 7, false);


--
-- Name: login_histories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.login_histories_id_seq', 534, true);


--
-- Name: menu_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.menu_items_id_seq', 59, true);


--
-- Name: message_templates_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.message_templates_id_seq', 94, true);


--
-- Name: migrations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.migrations_id_seq', 100, true);


--
-- Name: ministers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ministers_id_seq', 4, false);


--
-- Name: mobile_otps_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.mobile_otps_id_seq', 33, true);


--
-- Name: modules_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.modules_id_seq', 120, true);


--
-- Name: newsletter_notifications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.newsletter_notifications_id_seq', 1, true);


--
-- Name: newsletter_subscribers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.newsletter_subscribers_id_seq', 3, true);


--
-- Name: partner_shortlists_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.partner_shortlists_id_seq', 19, true);


--
-- Name: permissions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.permissions_id_seq', 295, true);


--
-- Name: registration_number_history_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.registration_number_history_id_seq', 83, true);


--
-- Name: registration_number_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.registration_number_seq', 81, true);


--
-- Name: roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.roles_id_seq', 12, true);


--
-- Name: schemes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.schemes_id_seq', 1, false);


--
-- Name: site_visits_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.site_visits_id_seq', 109, true);


--
-- Name: states_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.states_id_seq', 40, false);


--
-- Name: testimonials_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.testimonials_id_seq', 2, false);


--
-- Name: user_consents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_consents_id_seq', 25, true);


--
-- Name: user_notifications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_notifications_id_seq', 275, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.users_id_seq', 160, true);


--
-- Name: videos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.videos_id_seq', 3, false);


--
-- Name: workshops_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.workshops_id_seq', 15, true);


--
-- Name: zcc_states_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.zcc_states_id_seq', 102, true);


--
-- Name: zcc_status_corrections_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.zcc_status_corrections_id_seq', 4, true);


--
-- Name: zcc_transfers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.zcc_transfers_id_seq', 27, true);


--
-- Name: zonal_cultural_centres_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.zonal_cultural_centres_id_seq', 11, true);


--
-- Name: account_status_histories account_status_histories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_status_histories
    ADD CONSTRAINT account_status_histories_pkey PRIMARY KEY (id);


--
-- Name: activity_logs activity_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.activity_logs
    ADD CONSTRAINT activity_logs_pkey PRIMARY KEY (id);


--
-- Name: announcements announcements_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.announcements
    ADD CONSTRAINT announcements_pkey PRIMARY KEY (id);


--
-- Name: art_award_masters art_award_masters_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_award_masters
    ADD CONSTRAINT art_award_masters_pkey PRIMARY KEY (id);


--
-- Name: art_centres art_centres_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_centres
    ADD CONSTRAINT art_centres_pkey PRIMARY KEY (id);


--
-- Name: art_forms art_forms_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_forms
    ADD CONSTRAINT art_forms_pkey PRIMARY KEY (id);


--
-- Name: art_group_types art_group_types_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_group_types
    ADD CONSTRAINT art_group_types_pkey PRIMARY KEY (id);


--
-- Name: art_institution_types art_institution_types_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_institution_types
    ADD CONSTRAINT art_institution_types_pkey PRIMARY KEY (id);


--
-- Name: art_languages art_languages_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_languages
    ADD CONSTRAINT art_languages_pkey PRIMARY KEY (id);


--
-- Name: art_regions art_regions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_regions
    ADD CONSTRAINT art_regions_pkey PRIMARY KEY (id);


--
-- Name: artist_account_activations artist_account_activations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_account_activations
    ADD CONSTRAINT artist_account_activations_pkey PRIMARY KEY (user_id);


--
-- Name: artist_availabilities artist_availabilities_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_availabilities
    ADD CONSTRAINT artist_availabilities_pkey PRIMARY KEY (id);


--
-- Name: artist_availabilities artist_availabilities_user_id_day_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_availabilities
    ADD CONSTRAINT artist_availabilities_user_id_day_unique UNIQUE (user_id, day);


--
-- Name: artist_awards artist_awards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_awards
    ADD CONSTRAINT artist_awards_pkey PRIMARY KEY (id);


--
-- Name: artist_group_details artist_group_details_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_details
    ADD CONSTRAINT artist_group_details_pkey PRIMARY KEY (id);


--
-- Name: artist_group_members artist_group_members_group_id_artist_id_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_members
    ADD CONSTRAINT artist_group_members_group_id_artist_id_unique UNIQUE (group_id, artist_id);


--
-- Name: artist_group_members artist_group_members_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_members
    ADD CONSTRAINT artist_group_members_pkey PRIMARY KEY (id);


--
-- Name: artist_institution_details artist_institution_details_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_institution_details
    ADD CONSTRAINT artist_institution_details_pkey PRIMARY KEY (id);


--
-- Name: artist_institution_portfolio_links artist_institution_portfolio_links_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_institution_portfolio_links
    ADD CONSTRAINT artist_institution_portfolio_links_pkey PRIMARY KEY (id);


--
-- Name: artist_performance_calls artist_performance_calls_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_performance_calls
    ADD CONSTRAINT artist_performance_calls_pkey PRIMARY KEY (id);


--
-- Name: artist_portfolio_links artist_portfolio_links_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_portfolio_links
    ADD CONSTRAINT artist_portfolio_links_pkey PRIMARY KEY (id);


--
-- Name: artist_profile_revision_events artist_profile_revision_events_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revision_events
    ADD CONSTRAINT artist_profile_revision_events_pkey PRIMARY KEY (id);


--
-- Name: artist_profile_revisions artist_profile_revisions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revisions
    ADD CONSTRAINT artist_profile_revisions_pkey PRIMARY KEY (id);


--
-- Name: artist_profile_revisions artist_profile_revisions_user_id_revision_number_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revisions
    ADD CONSTRAINT artist_profile_revisions_user_id_revision_number_unique UNIQUE (user_id, revision_number);


--
-- Name: artist_registrations artist_registrations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_registrations
    ADD CONSTRAINT artist_registrations_pkey PRIMARY KEY (id);


--
-- Name: artist_social_links artist_social_links_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_social_links
    ADD CONSTRAINT artist_social_links_pkey PRIMARY KEY (id);


--
-- Name: artist_status_histories artist_status_histories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_status_histories
    ADD CONSTRAINT artist_status_histories_pkey PRIMARY KEY (id);


--
-- Name: assets assets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assets
    ADD CONSTRAINT assets_pkey PRIMARY KEY (id);


--
-- Name: banners banners_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.banners
    ADD CONSTRAINT banners_pkey PRIMARY KEY (id);


--
-- Name: booking_matches booking_matches_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_matches
    ADD CONSTRAINT booking_matches_pkey PRIMARY KEY (id);


--
-- Name: booking_matches booking_matches_requirement_id_artist_id_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_matches
    ADD CONSTRAINT booking_matches_requirement_id_artist_id_unique UNIQUE (requirement_id, artist_id);


--
-- Name: booking_media booking_media_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_media
    ADD CONSTRAINT booking_media_pkey PRIMARY KEY (id);


--
-- Name: booking_requirement_slots booking_requirement_slots_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirement_slots
    ADD CONSTRAINT booking_requirement_slots_pkey PRIMARY KEY (id);


--
-- Name: booking_requirements booking_requirements_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirements
    ADD CONSTRAINT booking_requirements_pkey PRIMARY KEY (id);


--
-- Name: booking_requirements booking_requirements_reference_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirements
    ADD CONSTRAINT booking_requirements_reference_unique UNIQUE (reference);


--
-- Name: contents contents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.contents
    ADD CONSTRAINT contents_pkey PRIMARY KEY (id);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (id);


--
-- Name: data_requests data_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.data_requests
    ADD CONSTRAINT data_requests_pkey PRIMARY KEY (id);


--
-- Name: districts districts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.districts
    ADD CONSTRAINT districts_pkey PRIMARY KEY (id);


--
-- Name: documents documents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documents
    ADD CONSTRAINT documents_pkey PRIMARY KEY (id);


--
-- Name: email_otps email_otps_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.email_otps
    ADD CONSTRAINT email_otps_pkey PRIMARY KEY (id);


--
-- Name: engagement_partner_profiles engagement_partner_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.engagement_partner_profiles
    ADD CONSTRAINT engagement_partner_profiles_pkey PRIMARY KEY (id);


--
-- Name: engagement_partner_profiles engagement_partner_profiles_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.engagement_partner_profiles
    ADD CONSTRAINT engagement_partner_profiles_user_id_unique UNIQUE (user_id);


--
-- Name: event_country_states event_country_states_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.event_country_states
    ADD CONSTRAINT event_country_states_pkey PRIMARY KEY (country_id, state_code);


--
-- Name: event_media event_media_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.event_media
    ADD CONSTRAINT event_media_pkey PRIMARY KEY (id);


--
-- Name: events events_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_pkey PRIMARY KEY (id);


--
-- Name: form_field_options form_field_options_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.form_field_options
    ADD CONSTRAINT form_field_options_pkey PRIMARY KEY (id);


--
-- Name: forms forms_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forms
    ADD CONSTRAINT forms_pkey PRIMARY KEY (id);


--
-- Name: forms forms_slug_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forms
    ADD CONSTRAINT forms_slug_unique UNIQUE (slug);


--
-- Name: galleries galleries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.galleries
    ADD CONSTRAINT galleries_pkey PRIMARY KEY (id);


--
-- Name: institution_types institution_types_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.institution_types
    ADD CONSTRAINT institution_types_pkey PRIMARY KEY (id);


--
-- Name: login_histories login_histories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.login_histories
    ADD CONSTRAINT login_histories_pkey PRIMARY KEY (id);


--
-- Name: menu_items menu_items_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.menu_items
    ADD CONSTRAINT menu_items_pkey PRIMARY KEY (id);


--
-- Name: message_templates message_templates_channel_code_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_templates
    ADD CONSTRAINT message_templates_channel_code_unique UNIQUE (channel, code);


--
-- Name: message_templates message_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.message_templates
    ADD CONSTRAINT message_templates_pkey PRIMARY KEY (id);


--
-- Name: migrations migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.migrations
    ADD CONSTRAINT migrations_pkey PRIMARY KEY (id);


--
-- Name: ministers ministers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ministers
    ADD CONSTRAINT ministers_pkey PRIMARY KEY (id);


--
-- Name: mobile_otps mobile_otps_mobile_purpose_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mobile_otps
    ADD CONSTRAINT mobile_otps_mobile_purpose_unique UNIQUE (mobile, purpose);


--
-- Name: mobile_otps mobile_otps_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mobile_otps
    ADD CONSTRAINT mobile_otps_pkey PRIMARY KEY (id);


--
-- Name: modules modules_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (id);


--
-- Name: newsletter_notifications newsletter_notifications_item_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_notifications
    ADD CONSTRAINT newsletter_notifications_item_unique UNIQUE (category, reference_id, newsletter_subscriber_id);


--
-- Name: newsletter_notifications newsletter_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_notifications
    ADD CONSTRAINT newsletter_notifications_pkey PRIMARY KEY (id);


--
-- Name: newsletter_subscribers newsletter_subscribers_email_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_email_unique UNIQUE (email);


--
-- Name: newsletter_subscribers newsletter_subscribers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_pkey PRIMARY KEY (id);


--
-- Name: partner_shortlists partner_shortlists_partner_id_artist_id_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.partner_shortlists
    ADD CONSTRAINT partner_shortlists_partner_id_artist_id_unique UNIQUE (partner_id, artist_id);


--
-- Name: partner_shortlists partner_shortlists_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.partner_shortlists
    ADD CONSTRAINT partner_shortlists_pkey PRIMARY KEY (id);


--
-- Name: password_reset_tokens password_reset_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.password_reset_tokens
    ADD CONSTRAINT password_reset_tokens_pkey PRIMARY KEY (email);


--
-- Name: permissions permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);


--
-- Name: registration_number_history registration_number_history_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.registration_number_history
    ADD CONSTRAINT registration_number_history_pkey PRIMARY KEY (id);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: schemes schemes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.schemes
    ADD CONSTRAINT schemes_pkey PRIMARY KEY (id);


--
-- Name: site_visits site_visits_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.site_visits
    ADD CONSTRAINT site_visits_pkey PRIMARY KEY (id);


--
-- Name: site_visits site_visits_visited_on_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.site_visits
    ADD CONSTRAINT site_visits_visited_on_unique UNIQUE (visited_on);


--
-- Name: states states_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.states
    ADD CONSTRAINT states_pkey PRIMARY KEY (id);


--
-- Name: testimonials testimonials_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.testimonials
    ADD CONSTRAINT testimonials_pkey PRIMARY KEY (id);


--
-- Name: universities universities_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.universities
    ADD CONSTRAINT universities_pkey PRIMARY KEY (id);


--
-- Name: user_consents user_consents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_pkey PRIMARY KEY (id);


--
-- Name: user_notifications user_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_notifications
    ADD CONSTRAINT user_notifications_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: videos videos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.videos
    ADD CONSTRAINT videos_pkey PRIMARY KEY (id);


--
-- Name: workshops workshops_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.workshops
    ADD CONSTRAINT workshops_pkey PRIMARY KEY (id);


--
-- Name: zcc_states zcc_states_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_states
    ADD CONSTRAINT zcc_states_pkey PRIMARY KEY (id);


--
-- Name: zcc_states zcc_states_zcc_id_state_id_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_states
    ADD CONSTRAINT zcc_states_zcc_id_state_id_unique UNIQUE (zcc_id, state_id);


--
-- Name: zcc_status_corrections zcc_status_corrections_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_status_corrections
    ADD CONSTRAINT zcc_status_corrections_pkey PRIMARY KEY (id);


--
-- Name: zcc_transfers zcc_transfers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_transfers
    ADD CONSTRAINT zcc_transfers_pkey PRIMARY KEY (id);


--
-- Name: zonal_cultural_centres zonal_cultural_centres_code_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zonal_cultural_centres
    ADD CONSTRAINT zonal_cultural_centres_code_unique UNIQUE (code);


--
-- Name: zonal_cultural_centres zonal_cultural_centres_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zonal_cultural_centres
    ADD CONSTRAINT zonal_cultural_centres_pkey PRIMARY KEY (id);


--
-- Name: DistrictCode; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX "DistrictCode" ON public.districts USING btree ("DistrictCode");


--
-- Name: IDX_districts_StateCode; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX "IDX_districts_StateCode" ON public.districts USING btree ("StateCode");


--
-- Name: StateCode; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX "StateCode" ON public.states USING btree ("StateCode");


--
-- Name: account_status_histories_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX account_status_histories_user_id_index ON public.account_status_histories USING btree (user_id);


--
-- Name: activity_logs_area_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX activity_logs_area_index ON public.activity_logs USING btree (area);


--
-- Name: activity_logs_area_subject_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX activity_logs_area_subject_id_index ON public.activity_logs USING btree (area, subject_id);


--
-- Name: activity_logs_created_at_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX activity_logs_created_at_index ON public.activity_logs USING btree (created_at);


--
-- Name: activity_logs_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX activity_logs_user_id_index ON public.activity_logs USING btree (user_id);


--
-- Name: announcements_status_publish_from_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX announcements_status_publish_from_index ON public.announcements USING btree (status, publish_from);


--
-- Name: art_centres_state_id_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX art_centres_state_id_status_index ON public.art_centres USING btree (state_id, status);


--
-- Name: artist_account_activations_token_hash_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX artist_account_activations_token_hash_unique ON public.artist_account_activations USING btree (token_hash);


--
-- Name: artist_group_types_name_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX artist_group_types_name_unique ON public.art_group_types USING btree (name);


--
-- Name: artist_institution_name_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX artist_institution_name_unique ON public.art_institution_types USING btree (name);


--
-- Name: artist_performance_calls_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_performance_calls_user_id_index ON public.artist_performance_calls USING btree (user_id);


--
-- Name: artist_profile_revision_events_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_profile_revision_events_user_id_index ON public.artist_profile_revision_events USING btree (user_id);


--
-- Name: artist_profile_revisions_status_submitted_at_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_profile_revisions_status_submitted_at_index ON public.artist_profile_revisions USING btree (status, submitted_at);


--
-- Name: artist_registrations_art_form_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_registrations_art_form_id_index ON public.artist_registrations USING btree (art_form_id);


--
-- Name: artist_registrations_subgenre_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_registrations_subgenre_id_index ON public.artist_registrations USING btree (subgenre_id);


--
-- Name: artist_registrations_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_registrations_user_id_index ON public.artist_registrations USING btree (user_id);


--
-- Name: artist_social_links_registration_type_registration_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX artist_social_links_registration_type_registration_id_index ON public.artist_social_links USING btree (registration_type, registration_id);


--
-- Name: booking_matches_artist_id_booking_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX booking_matches_artist_id_booking_status_index ON public.booking_matches USING btree (artist_id, booking_status);


--
-- Name: booking_requirement_slots_requirement_id_position_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX booking_requirement_slots_requirement_id_position_index ON public.booking_requirement_slots USING btree (requirement_id, "position");


--
-- Name: booking_requirements_status_event_date_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX booking_requirements_status_event_date_index ON public.booking_requirements USING btree (status, event_date);


--
-- Name: data_requests_status_type_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX data_requests_status_type_index ON public.data_requests USING btree (status, type);


--
-- Name: data_requests_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX data_requests_user_id_index ON public.data_requests USING btree (user_id);


--
-- Name: email_otps_email_purpose_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX email_otps_email_purpose_unique ON public.email_otps USING btree (email, purpose);


--
-- Name: email_otps_expires_at_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX email_otps_expires_at_index ON public.email_otps USING btree (expires_at);


--
-- Name: engagement_partner_profiles_partner_type_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX engagement_partner_profiles_partner_type_index ON public.engagement_partner_profiles USING btree (partner_type);


--
-- Name: event_country_states_state_code_foreign; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX event_country_states_state_code_foreign ON public.event_country_states USING btree (state_code);


--
-- Name: events_country_id_foreign; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX events_country_id_foreign ON public.events USING btree (country_id);


--
-- Name: idx_art_forms_parent_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_art_forms_parent_id ON public.art_forms USING btree (parent_id);


--
-- Name: idx_artist_status_created_by; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_artist_status_created_by ON public.artist_status_histories USING btree (created_by);


--
-- Name: idx_artist_status_new_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_artist_status_new_status ON public.artist_status_histories USING btree (new_status);


--
-- Name: idx_artist_status_type_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_artist_status_type_user ON public.artist_status_histories USING btree (registration_type, user_id);


--
-- Name: idx_artist_status_updated_by; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_artist_status_updated_by ON public.artist_status_histories USING btree (updated_by);


--
-- Name: idx_artist_status_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_artist_status_user ON public.artist_status_histories USING btree (user_id);


--
-- Name: idx_award_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_award_country ON public.art_award_masters USING btree (country_id);


--
-- Name: idx_event_media_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_event_media_active ON public.event_media USING btree (is_active);


--
-- Name: idx_event_media_asset; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_event_media_asset ON public.event_media USING btree (assets_id);


--
-- Name: idx_event_media_event; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_event_media_event ON public.event_media USING btree (event_id);


--
-- Name: idx_events_active_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_events_active_deleted ON public.events USING btree (is_active, is_deleted);


--
-- Name: idx_events_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_events_date ON public.events USING btree (event_date);


--
-- Name: idx_events_state_district; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_events_state_district ON public.events USING btree (state_id, district_id);


--
-- Name: idx_galleries_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_galleries_active ON public.galleries USING btree (active);


--
-- Name: idx_galleries_assets_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_galleries_assets_id ON public.galleries USING btree (assets_id);


--
-- Name: idx_galleries_sortorder; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_galleries_sortorder ON public.galleries USING btree (sortorder);


--
-- Name: idx_galleries_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_galleries_type ON public.galleries USING btree (type);


--
-- Name: idx_institution_detail_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_institution_detail_id ON public.artist_institution_portfolio_links USING btree (institution_detail_id);


--
-- Name: idx_regions_country_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_regions_country_status ON public.art_regions USING btree (country_id, status);


--
-- Name: idx_registration; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_registration ON public.artist_awards USING btree (registration_type, registration_id);


--
-- Name: idx_registration_type_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_registration_type_id ON public.artist_portfolio_links USING btree (registration_type, registration_id);


--
-- Name: idx_testimonials_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_testimonials_active ON public.testimonials USING btree (active);


--
-- Name: idx_testimonials_assets_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_testimonials_assets_id ON public.testimonials USING btree (assets_id);


--
-- Name: idx_testimonials_sortorder; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_testimonials_sortorder ON public.testimonials USING btree (sortorder);


--
-- Name: idx_videos_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_videos_active ON public.videos USING btree (active);


--
-- Name: idx_videos_assets_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_videos_assets_id ON public.videos USING btree (assets_id);


--
-- Name: idx_videos_sortorder; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_videos_sortorder ON public.videos USING btree (sortorder);


--
-- Name: idx_videos_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_videos_type ON public.videos USING btree (video_type);


--
-- Name: institution_types_name_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX institution_types_name_unique ON public.institution_types USING btree (name);


--
-- Name: languages_iso_code_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX languages_iso_code_unique ON public.art_languages USING btree (iso_code);


--
-- Name: languages_name_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX languages_name_unique ON public.art_languages USING btree (name);


--
-- Name: login_histories_user_id_regno_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX login_histories_user_id_regno_index ON public.login_histories USING btree (user_id, regno);


--
-- Name: message_templates_channel_module_name_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX message_templates_channel_module_name_index ON public.message_templates USING btree (channel, module_name);


--
-- Name: module_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX module_id ON public.modules USING btree (module_id);


--
-- Name: newsletter_subscribers_verification_token_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX newsletter_subscribers_verification_token_index ON public.newsletter_subscribers USING btree (verification_token);


--
-- Name: parent_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX parent_id ON public.menu_items USING btree (parent_id);


--
-- Name: registration_number_history_old_regno_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX registration_number_history_old_regno_index ON public.registration_number_history USING btree (old_regno);


--
-- Name: roles_name_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX roles_name_unique ON public.roles USING btree (name);


--
-- Name: unique_alpha_2; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX unique_alpha_2 ON public.countries USING btree (alpha_2);


--
-- Name: unique_country_region; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX unique_country_region ON public.art_regions USING btree (country_id, name);


--
-- Name: unique_user_module; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX unique_user_module ON public.permissions USING btree (role_id, module_id);


--
-- Name: user_consents_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX user_consents_user_id_index ON public.user_consents USING btree (user_id);


--
-- Name: user_consents_user_id_purpose_code_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX user_consents_user_id_purpose_code_id_index ON public.user_consents USING btree (user_id, purpose_code, id);


--
-- Name: user_notifications_user_id_read_at_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX user_notifications_user_id_read_at_index ON public.user_notifications USING btree (user_id, read_at);


--
-- Name: users_account_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX users_account_status_index ON public.users USING btree (account_status);


--
-- Name: users_email_hash_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX users_email_hash_unique ON public.users USING btree (email_hash);


--
-- Name: users_owner_user_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX users_owner_user_id_index ON public.users USING btree (owner_user_id);


--
-- Name: users_phone_hash_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX users_phone_hash_index ON public.users USING btree (phone_hash);


--
-- Name: users_regno_unique; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX users_regno_unique ON public.users USING btree (regno);


--
-- Name: users_role_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX users_role_id_index ON public.users USING btree (role_id);


--
-- Name: workshops_state_id_status_ends_at_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX workshops_state_id_status_ends_at_index ON public.workshops USING btree (state_id, status, ends_at);


--
-- Name: zcc_states_region_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zcc_states_region_id_index ON public.zcc_states USING btree (region_id);


--
-- Name: zcc_states_state_id_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zcc_states_state_id_index ON public.zcc_states USING btree (state_id);


--
-- Name: zcc_transfers_from_zcc_id_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zcc_transfers_from_zcc_id_status_index ON public.zcc_transfers USING btree (from_zcc_id, status);


--
-- Name: zcc_transfers_to_zcc_id_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zcc_transfers_to_zcc_id_status_index ON public.zcc_transfers USING btree (to_zcc_id, status);


--
-- Name: zcc_transfers_user_id_status_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zcc_transfers_user_id_status_index ON public.zcc_transfers USING btree (user_id, status);


--
-- Name: zonal_cultural_centres_kind_index; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX zonal_cultural_centres_kind_index ON public.zonal_cultural_centres USING btree (kind);


--
-- Name: activity_logs activity_logs_immutable; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER activity_logs_immutable BEFORE DELETE OR UPDATE ON public.activity_logs FOR EACH ROW EXECUTE FUNCTION public.activity_logs_immutable();


--
-- Name: assets trg_assets_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_assets_updated_at BEFORE UPDATE ON public.assets FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: banners trg_banners_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_banners_updated_at BEFORE UPDATE ON public.banners FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: countries trg_countries_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_countries_updated_at BEFORE UPDATE ON public.countries FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: documents trg_documents_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_documents_updated_at BEFORE UPDATE ON public.documents FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: ministers trg_ministers_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_ministers_updated_at BEFORE UPDATE ON public.ministers FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: user_consents user_consents_immutable; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER user_consents_immutable BEFORE DELETE OR UPDATE ON public.user_consents FOR EACH ROW EXECUTE FUNCTION public.user_consents_immutable();


--
-- Name: announcements announcements_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.announcements
    ADD CONSTRAINT announcements_zcc_id_foreign FOREIGN KEY (zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: art_centres art_centres_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_centres
    ADD CONSTRAINT art_centres_zcc_id_foreign FOREIGN KEY (zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: artist_account_activations artist_account_activations_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_account_activations
    ADD CONSTRAINT artist_account_activations_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: artist_availabilities artist_availabilities_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_availabilities
    ADD CONSTRAINT artist_availabilities_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: artist_group_members artist_group_members_artist_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_members
    ADD CONSTRAINT artist_group_members_artist_id_foreign FOREIGN KEY (artist_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: artist_group_members artist_group_members_group_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_group_members
    ADD CONSTRAINT artist_group_members_group_id_foreign FOREIGN KEY (group_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: artist_performance_calls artist_performance_calls_art_centre_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_performance_calls
    ADD CONSTRAINT artist_performance_calls_art_centre_id_foreign FOREIGN KEY (art_centre_id) REFERENCES public.art_centres(id) ON DELETE SET NULL;


--
-- Name: artist_profile_revision_events artist_profile_revision_events_revision_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revision_events
    ADD CONSTRAINT artist_profile_revision_events_revision_id_foreign FOREIGN KEY (revision_id) REFERENCES public.artist_profile_revisions(id) ON DELETE CASCADE;


--
-- Name: artist_profile_revisions artist_profile_revisions_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_profile_revisions
    ADD CONSTRAINT artist_profile_revisions_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: booking_matches booking_matches_artist_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_matches
    ADD CONSTRAINT booking_matches_artist_id_foreign FOREIGN KEY (artist_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: booking_matches booking_matches_requirement_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_matches
    ADD CONSTRAINT booking_matches_requirement_id_foreign FOREIGN KEY (requirement_id) REFERENCES public.booking_requirements(id) ON DELETE CASCADE;


--
-- Name: booking_media booking_media_requirement_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_media
    ADD CONSTRAINT booking_media_requirement_id_foreign FOREIGN KEY (requirement_id) REFERENCES public.booking_requirements(id) ON DELETE CASCADE;


--
-- Name: booking_media booking_media_uploaded_by_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_media
    ADD CONSTRAINT booking_media_uploaded_by_foreign FOREIGN KEY (uploaded_by) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: booking_requirement_slots booking_requirement_slots_requirement_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirement_slots
    ADD CONSTRAINT booking_requirement_slots_requirement_id_foreign FOREIGN KEY (requirement_id) REFERENCES public.booking_requirements(id) ON DELETE CASCADE;


--
-- Name: booking_requirements booking_requirements_organisation_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking_requirements
    ADD CONSTRAINT booking_requirements_organisation_id_foreign FOREIGN KEY (organisation_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: engagement_partner_profiles engagement_partner_profiles_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.engagement_partner_profiles
    ADD CONSTRAINT engagement_partner_profiles_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: event_country_states event_country_states_country_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.event_country_states
    ADD CONSTRAINT event_country_states_country_id_foreign FOREIGN KEY (country_id) REFERENCES public.countries(id) ON DELETE CASCADE;


--
-- Name: event_country_states event_country_states_state_code_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.event_country_states
    ADD CONSTRAINT event_country_states_state_code_foreign FOREIGN KEY (state_code) REFERENCES public.states("StateCode") ON DELETE CASCADE;


--
-- Name: events events_country_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_country_id_foreign FOREIGN KEY (country_id) REFERENCES public.countries(id) ON DELETE SET NULL;


--
-- Name: artist_registrations fk_artist_registrations_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_registrations
    ADD CONSTRAINT fk_artist_registrations_user FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: art_award_masters fk_award_masters_country; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_award_masters
    ADD CONSTRAINT fk_award_masters_country FOREIGN KEY (country_id) REFERENCES public.countries(id);


--
-- Name: artist_institution_portfolio_links fk_institution_portfolio_detail; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.artist_institution_portfolio_links
    ADD CONSTRAINT fk_institution_portfolio_detail FOREIGN KEY (institution_detail_id) REFERENCES public.artist_institution_details(id) ON DELETE CASCADE;


--
-- Name: art_regions fk_regions_country; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.art_regions
    ADD CONSTRAINT fk_regions_country FOREIGN KEY (country_id) REFERENCES public.countries(id) ON UPDATE CASCADE;


--
-- Name: forms forms_scheme_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forms
    ADD CONSTRAINT forms_scheme_id_foreign FOREIGN KEY (scheme_id) REFERENCES public.schemes(id) ON DELETE CASCADE;


--
-- Name: menu_items menu_items_ibfk_1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.menu_items
    ADD CONSTRAINT menu_items_ibfk_1 FOREIGN KEY (parent_id) REFERENCES public.menu_items(id) ON DELETE CASCADE;


--
-- Name: newsletter_notifications newsletter_notifications_newsletter_subscriber_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.newsletter_notifications
    ADD CONSTRAINT newsletter_notifications_newsletter_subscriber_id_foreign FOREIGN KEY (newsletter_subscriber_id) REFERENCES public.newsletter_subscribers(id) ON DELETE CASCADE;


--
-- Name: partner_shortlists partner_shortlists_artist_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.partner_shortlists
    ADD CONSTRAINT partner_shortlists_artist_id_foreign FOREIGN KEY (artist_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: partner_shortlists partner_shortlists_partner_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.partner_shortlists
    ADD CONSTRAINT partner_shortlists_partner_id_foreign FOREIGN KEY (partner_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: registration_number_history registration_number_history_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.registration_number_history
    ADD CONSTRAINT registration_number_history_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_notifications user_notifications_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_notifications
    ADD CONSTRAINT user_notifications_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: users users_assigned_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_assigned_zcc_id_foreign FOREIGN KEY (assigned_zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: users users_owner_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_owner_user_id_foreign FOREIGN KEY (owner_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: users users_preferred_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_preferred_zcc_id_foreign FOREIGN KEY (preferred_zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: users users_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_zcc_id_foreign FOREIGN KEY (zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: workshops workshops_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.workshops
    ADD CONSTRAINT workshops_zcc_id_foreign FOREIGN KEY (zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: zcc_states zcc_states_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_states
    ADD CONSTRAINT zcc_states_zcc_id_foreign FOREIGN KEY (zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE CASCADE;


--
-- Name: zcc_transfers zcc_transfers_from_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_transfers
    ADD CONSTRAINT zcc_transfers_from_zcc_id_foreign FOREIGN KEY (from_zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE SET NULL;


--
-- Name: zcc_transfers zcc_transfers_to_zcc_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_transfers
    ADD CONSTRAINT zcc_transfers_to_zcc_id_foreign FOREIGN KEY (to_zcc_id) REFERENCES public.zonal_cultural_centres(id) ON DELETE CASCADE;


--
-- Name: zcc_transfers zcc_transfers_user_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.zcc_transfers
    ADD CONSTRAINT zcc_transfers_user_id_foreign FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict UVkyUbI0dP4tgt8VjoZSYJKuYWULHj10JddhvakEw62Syv1Y2y3zg6WphxrsD2v

