BEGIN;

CREATE SCHEMA raw;
CREATE SCHEMA ods;
CREATE SCHEMA dds;
CREATE SCHEMA dm;

CREATE DOMAIN dds.olist_id AS text
    CHECK (VALUE COLLATE "C" ~ '^[0-9a-f]{32}$');

CREATE DOMAIN dds.zip_prefix AS text
    CHECK (VALUE COLLATE "C" ~ '^[0-9]{5}$');

CREATE DOMAIN dds.state_code AS text
    CHECK (VALUE COLLATE "C" ~ '^[A-Z]{2}$');

CREATE DOMAIN dds.sha256_key AS bytea
    CHECK (octet_length(VALUE) = 32);

CREATE FUNCTION dds.hash_fields(VARIADIC fields text[])
RETURNS bytea
LANGUAGE sql
IMMUTABLE
STRICT
PARALLEL SAFE
SET search_path = pg_catalog
AS $$
    SELECT sha256(convert_to(coalesce(string_agg(
        CASE
            WHEN field IS NULL THEN '-:'
            ELSE octet_length(convert_to(field, 'UTF8'))::text || ':' || field
        END, '' ORDER BY ordinal
    ), ''), 'UTF8'))
    FROM unnest(fields) WITH ORDINALITY AS framed(field, ordinal);
$$;

COMMIT;
