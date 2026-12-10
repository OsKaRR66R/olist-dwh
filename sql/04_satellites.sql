BEGIN;

CREATE TABLE dds.sat_order (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.hub_order (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_order:v1',
        order_status::text,
        extract(epoch FROM order_purchase_timestamp)::numeric(24,6)::text,
        extract(epoch FROM order_approved_at)::numeric(24,6)::text,
        extract(epoch FROM order_delivered_carrier_date)::numeric(24,6)::text,
        extract(epoch FROM order_delivered_customer_date)::numeric(24,6)::text,
        extract(epoch FROM order_estimated_delivery_date)::numeric(24,6)::text
    )) STORED NOT NULL,
    order_status text NOT NULL CHECK (btrim(order_status) <> ''),
    order_purchase_timestamp timestamp NOT NULL,
    order_approved_at timestamp,
    order_delivered_carrier_date timestamp,
    order_delivered_customer_date timestamp,
    order_estimated_delivery_date timestamp NOT NULL,
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_order_customer (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.link_order_customer (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_order_customer:v1',
        customer_zip_code_prefix::text,
        customer_city::text,
        customer_state::text
    )) STORED NOT NULL,
    customer_zip_code_prefix dds.zip_prefix NOT NULL,
    customer_city text NOT NULL CHECK (btrim(customer_city) <> ''),
    customer_state dds.state_code NOT NULL,
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_product (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.hub_product (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_product:v1',
        product_category_name::text,
        product_name_length::text,
        product_description_length::text,
        product_photos_qty::text,
        product_weight_g::text,
        product_length_cm::text,
        product_height_cm::text,
        product_width_cm::text
    )) STORED NOT NULL,
    product_category_name text REFERENCES dds.ref_product_category (product_category_name),
    product_name_length integer CHECK (product_name_length >= 0),
    product_description_length integer CHECK (product_description_length >= 0),
    product_photos_qty integer CHECK (product_photos_qty >= 0),
    product_weight_g integer CHECK (product_weight_g >= 0),
    product_length_cm integer CHECK (product_length_cm >= 0),
    product_height_cm integer CHECK (product_height_cm >= 0),
    product_width_cm integer CHECK (product_width_cm >= 0),
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_seller (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.hub_seller (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_seller:v1',
        seller_zip_code_prefix::text,
        seller_city::text,
        seller_state::text
    )) STORED NOT NULL,
    seller_zip_code_prefix dds.zip_prefix NOT NULL,
    seller_city text NOT NULL CHECK (btrim(seller_city) <> ''),
    seller_state dds.state_code NOT NULL,
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_order_item (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.link_order_item (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_order_item:v1',
        extract(epoch FROM shipping_limit_date)::numeric(24,6)::text,
        price::text,
        freight_value::text
    )) STORED NOT NULL,
    shipping_limit_date timestamp NOT NULL,
    price numeric(12,2) NOT NULL CHECK (price >= 0 AND price <> 'NaN'::numeric),
    freight_value numeric(12,2) NOT NULL CHECK (freight_value >= 0 AND freight_value <> 'NaN'::numeric),
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_order_payment (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.link_order_payment (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_order_payment:v1',
        payment_type::text,
        payment_installments::text,
        payment_value::text
    )) STORED NOT NULL,
    payment_type text NOT NULL CHECK (btrim(payment_type) <> ''),
    payment_installments integer NOT NULL CHECK (payment_installments >= 0),
    payment_value numeric(12,2) NOT NULL CHECK (payment_value >= 0 AND payment_value <> 'NaN'::numeric),
    PRIMARY KEY (parent_hk, load_date)
);

CREATE TABLE dds.sat_order_review (
    parent_hk dds.sha256_key NOT NULL REFERENCES dds.link_order_review (hash_key),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    hash_diff dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:sat_order_review:v1',
        review_score::text,
        review_comment_title::text,
        review_comment_message::text,
        extract(epoch FROM review_creation_date)::numeric(24,6)::text,
        extract(epoch FROM review_answer_timestamp)::numeric(24,6)::text
    )) STORED NOT NULL,
    review_score smallint NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title text,
    review_comment_message text,
    review_creation_date timestamp NOT NULL,
    review_answer_timestamp timestamp NOT NULL,
    PRIMARY KEY (parent_hk, load_date)
);

CREATE INDEX sat_product_category_idx ON dds.sat_product (product_category_name);

COMMIT;
