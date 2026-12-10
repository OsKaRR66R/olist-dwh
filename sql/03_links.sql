BEGIN;

CREATE TABLE dds.link_order_customer (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:link_order_customer:v1',
        encode(order_hk, 'hex'),
        encode(customer_hk, 'hex'),
        customer_id::text
    )) STORED PRIMARY KEY,
    order_hk dds.sha256_key NOT NULL REFERENCES dds.hub_order (hash_key),
    customer_hk dds.sha256_key NOT NULL REFERENCES dds.hub_customer (hash_key),
    customer_id dds.olist_id NOT NULL,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    UNIQUE (order_hk),
    UNIQUE (customer_id)
);

CREATE INDEX link_order_customer_customer_hk_idx ON dds.link_order_customer (customer_hk);

CREATE TABLE dds.link_order_item (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:link_order_item:v1',
        encode(order_hk, 'hex'),
        encode(product_hk, 'hex'),
        encode(seller_hk, 'hex'),
        order_item_id::text
    )) STORED PRIMARY KEY,
    order_hk dds.sha256_key NOT NULL REFERENCES dds.hub_order (hash_key),
    product_hk dds.sha256_key NOT NULL REFERENCES dds.hub_product (hash_key),
    seller_hk dds.sha256_key NOT NULL REFERENCES dds.hub_seller (hash_key),
    order_item_id integer NOT NULL CHECK (order_item_id > 0),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    UNIQUE (order_hk, order_item_id)
);

CREATE INDEX link_order_item_product_hk_idx ON dds.link_order_item (product_hk);

CREATE INDEX link_order_item_seller_hk_idx ON dds.link_order_item (seller_hk);

CREATE TABLE dds.link_order_payment (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:link_order_payment:v1',
        encode(order_hk, 'hex'),
        payment_sequential::text
    )) STORED PRIMARY KEY,
    order_hk dds.sha256_key NOT NULL REFERENCES dds.hub_order (hash_key),
    payment_sequential integer NOT NULL CHECK (payment_sequential > 0),
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    UNIQUE (order_hk, payment_sequential)
);

CREATE TABLE dds.link_order_review (
    hash_key dds.sha256_key GENERATED ALWAYS AS (dds.hash_fields(
        'olist:link_order_review:v1',
        encode(order_hk, 'hex'),
        review_id::text
    )) STORED PRIMARY KEY,
    order_hk dds.sha256_key NOT NULL REFERENCES dds.hub_order (hash_key),
    review_id dds.olist_id NOT NULL,
    load_date timestamptz NOT NULL,
    record_source text NOT NULL CHECK (btrim(record_source) <> ''),
    UNIQUE (order_hk, review_id)
);

COMMIT;
