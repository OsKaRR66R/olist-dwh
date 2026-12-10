BEGIN;

CREATE TABLE dds.hub_customer (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:hub_customer:v1',
        customer_unique_id::text
    )) STORED PRIMARY KEY,
    customer_unique_id dds.olist_id NOT NULL UNIQUE,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> '')
);

CREATE TABLE dds.hub_order (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:hub_order:v1',
        order_id::text
    )) STORED PRIMARY KEY,
    order_id dds.olist_id NOT NULL UNIQUE,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> '')
);

CREATE TABLE dds.hub_product (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:hub_product:v1',
        product_id::text
    )) STORED PRIMARY KEY,
    product_id dds.olist_id NOT NULL UNIQUE,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> '')
);

CREATE TABLE dds.hub_seller (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:hub_seller:v1',
        seller_id::text
    )) STORED PRIMARY KEY,
    seller_id dds.olist_id NOT NULL UNIQUE,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> '')
);

CREATE TABLE dds.ref_product_category (
    product_category_name text PRIMARY KEY CHECK (btrim(product_category_name) <> ''),
    product_category_name_english text CHECK (btrim(product_category_name_english) <> ''),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> '')
);

COMMIT;
