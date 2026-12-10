\set ON_ERROR_STOP on
BEGIN;
SET LOCAL TIME ZONE 'UTC';

CREATE FUNCTION pg_temp.expect_state(command text, expected_state text)
RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE command;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = expected_state THEN
            RETURN;
        END IF;
        RAISE;
    END;
    RAISE EXCEPTION 'Expected SQLSTATE % for %', expected_state, command;
END;
$$;

DO $$
DECLARE
    t constant timestamptz := '2026-01-01 10:00:00+00';
    src constant text := 'test:fixtures';
    cat constant text := 'test:category';
    customer_id_1 constant text := repeat('a',32);
    customer_id_2 constant text := repeat('b',32);
    review_id_1 constant text := repeat('c',32);
    review_id_2 constant text := repeat('d',32);
    customer bytea;
    o1 bytea;
    o2 bytea;
    product bytea;
    seller bytea;
    address1 bytea;
    address2 bytea;
    item1 bytea;
    item2 bytea;
    payment1 bytea;
    payment2 bytea;
    payment3 bytea;
    review1 bytea;
    review2 bytea;
    review3 bytea;
BEGIN
    IF (SELECT count(*) FROM pg_tables WHERE schemaname = 'dds') <> 16
       OR (SELECT count(*) FROM pg_namespace
           WHERE nspname IN ('raw','ods','dds','dm')) <> 4 THEN
        RAISE EXCEPTION 'Unexpected number of DDS tables or schemas';
    END IF;
    RAISE NOTICE 'OK 1: four schemas and 16 DDS tables';

    IF dds.hash_fields('ab','c') = dds.hash_fields('a','bc')
       OR dds.hash_fields(NULL::text) = dds.hash_fields('')
       OR dds.hash_fields('pão', E'a\nb', NULL, '') <>
          decode('8646c5467feb82372832dc2c1408a09b8af2e23b644c44417fe649aa49dcc8cd', 'hex') THEN
        RAISE EXCEPTION 'Hash framing regression';
    END IF;
    RAISE NOTICE 'OK 2: hash framing, UTF-8 and SQL NULL verified';

    INSERT INTO dds.hub_customer(customer_unique_id,load_date,record_source)
    VALUES (repeat('1',32),t,src) RETURNING hash_key INTO customer;
    INSERT INTO dds.hub_order(order_id,load_date,record_source)
    VALUES (repeat('2',32),t,src) RETURNING hash_key INTO o1;
    INSERT INTO dds.hub_order(order_id,load_date,record_source)
    VALUES (repeat('3',32),t,src) RETURNING hash_key INTO o2;
    INSERT INTO dds.hub_product(product_id,load_date,record_source)
    VALUES (repeat('4',32),t,src) RETURNING hash_key INTO product;
    INSERT INTO dds.hub_seller(seller_id,load_date,record_source)
    VALUES (repeat('5',32),t,src) RETURNING hash_key INTO seller;
    IF o1 <> dds.hash_fields('olist:hub_order:v1', repeat('2',32)) THEN
        RAISE EXCEPTION 'Unexpected generated order key';
    END IF;
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.hub_order(order_id,load_date,record_source) VALUES (%L,%L,%L)',
           repeat('2',32),t,src), '23505');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.hub_order(order_id,load_date,record_source) VALUES (%L,%L,%L)',
           'invalid',t,src), '23514');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.hub_order(order_id,load_date,record_source) VALUES (%L,%L,%L)',
           repeat('6',32),t,'   '), '23514');
    RAISE NOTICE 'OK 3: hubs, duplicate BK, ID format and record source';

    INSERT INTO dds.link_order_customer(order_hk,customer_hk,customer_id,load_date,record_source)
    VALUES (o1,customer,customer_id_1,t,src) RETURNING hash_key INTO address1;
    INSERT INTO dds.link_order_customer(order_hk,customer_hk,customer_id,load_date,record_source)
    VALUES (o2,customer,customer_id_2,t,src) RETURNING hash_key INTO address2;
    INSERT INTO dds.sat_order_customer(parent_hk,load_date,record_source,
          customer_zip_code_prefix,customer_city,customer_state)
    VALUES (address1,t,src,'01234','Cidade A','SP'), (address2,t,src,'02345','Cidade B','RJ');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.link_order_customer(order_hk,customer_hk,customer_id,load_date,record_source) VALUES (%L,%L,%L,%L,%L)',
           o1,customer,repeat('e',32),t,src), '23505');
    IF (SELECT count(*) FROM dds.link_order_customer
        WHERE customer_hk = customer AND hash_key IN (address1,address2)) <> 2 THEN
        RAISE EXCEPTION 'Two orders must share one customer identity';
    END IF;
    RAISE NOTICE 'OK 4: repeat purchases, distinct customer IDs and unique order/customer link';

    INSERT INTO dds.ref_product_category(product_category_name,load_date,record_source) VALUES (cat,t,src);
    INSERT INTO dds.sat_product(parent_hk,load_date,record_source,product_category_name,product_weight_g)
    VALUES (product,t,src,cat,0);
    INSERT INTO dds.sat_seller(parent_hk,load_date,record_source,
           seller_zip_code_prefix,seller_city,seller_state)
    VALUES (seller,t,src,'01231','Cidade C','SP');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.sat_product(parent_hk,load_date,record_source,product_category_name) VALUES (%L,%L,%L,%L)',
           product,t+interval '1 second',src,'test:missing'), '23503');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.link_order_item(order_hk,product_hk,seller_hk,order_item_id,load_date,record_source) VALUES (%L,%L,%L,1,%L,%L)',
           o1,dds.hash_fields('test:missing-product'),seller,t,src), '23503');
    RAISE NOTICE 'OK 5: foreign keys, optional translation, zero product weight and postal codes';

    INSERT INTO dds.link_order_item(order_hk,product_hk,seller_hk,order_item_id,load_date,record_source)
    VALUES (o1,product,seller,1,t,src) RETURNING hash_key INTO item1;
    INSERT INTO dds.link_order_item(order_hk,product_hk,seller_hk,order_item_id,load_date,record_source)
    VALUES (o1,product,seller,2,t,src) RETURNING hash_key INTO item2;
    INSERT INTO dds.sat_order_item(parent_hk,load_date,record_source,shipping_limit_date,price,freight_value)
    VALUES (item1,t,src,'2018-01-05',18.90,0),(item2,t,src,'2018-01-05',18.90,1);
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.link_order_item(order_hk,product_hk,seller_hk,order_item_id,load_date,record_source) VALUES (%L,%L,%L,0,%L,%L)',
           o1,product,seller,t,src), '23514');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.sat_order_item(parent_hk,load_date,record_source,shipping_limit_date,price,freight_value) VALUES (%L,%L,%L,%L,-1,0)',
           item1,t+interval '1 second',src,'2018-01-05'), '23514');
    RAISE NOTICE 'OK 6: repeated product as distinct lines and item checks';

    INSERT INTO dds.link_order_payment(order_hk,payment_sequential,load_date,record_source)
    VALUES (o1,1,t,src) RETURNING hash_key INTO payment1;
    INSERT INTO dds.link_order_payment(order_hk,payment_sequential,load_date,record_source)
    VALUES (o1,2,t,src) RETURNING hash_key INTO payment2;
    INSERT INTO dds.link_order_payment(order_hk,payment_sequential,load_date,record_source)
    VALUES (o2,1,t,src) RETURNING hash_key INTO payment3;
    INSERT INTO dds.sat_order_payment(parent_hk,load_date,record_source,payment_type,payment_installments,payment_value)
    VALUES (payment1,t,src,'credit_card',2,18.90), (payment2,t,src,'voucher',0,0), (payment3,t,src,'not_defined',1,0);
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.link_order_payment(order_hk,payment_sequential,load_date,record_source) VALUES (%L,1,%L,%L)',
           o1,t,src), '23505');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.sat_order_payment(parent_hk,load_date,record_source,payment_type,payment_installments,payment_value) VALUES (%L,%L,%L,%L,0,%L)',
           payment1,t+interval '1 second',src,'voucher','NaN'), '23514');
    RAISE NOTICE 'OK 7: multiple payments, payment key and valid zero amounts';

    INSERT INTO dds.link_order_review(order_hk,review_id,load_date,record_source)
    VALUES (o1,review_id_1,t,src) RETURNING hash_key INTO review1;
    INSERT INTO dds.link_order_review(order_hk,review_id,load_date,record_source)
    VALUES (o2,review_id_1,t,src) RETURNING hash_key INTO review2;
    INSERT INTO dds.link_order_review(order_hk,review_id,load_date,record_source)
    VALUES (o1,review_id_2,t,src) RETURNING hash_key INTO review3;
    INSERT INTO dds.sat_order_review(parent_hk,load_date,record_source,review_score,
        review_comment_message,review_creation_date,review_answer_timestamp)
    VALUES (review1,t,src,5,E'Texto\nÓtimo','2018-01-08','2018-01-09'),
           (review2,t,src,2,NULL,'2018-01-08','2018-01-09'),
           (review3,t,src,1,'  ','2018-01-08','2018-01-09');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.link_order_review(order_hk,review_id,load_date,record_source) VALUES (%L,%L,%L,%L)',
            o1,review_id_1,t,src), '23505');
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.sat_order_review(parent_hk,load_date,record_source,review_score,review_creation_date,review_answer_timestamp) VALUES (%L,%L,%L,6,%L,%L)',
            review1,t+interval '1 second',src,'2018-01-08','2018-01-09'), '23514');
    RAISE NOTICE 'OK 8: repeated review IDs across orders, composite key and score';

    INSERT INTO dds.sat_order(parent_hk,load_date,record_source,order_status,
        order_purchase_timestamp,order_estimated_delivery_date)
    VALUES (o1,t,src,'created','2018-01-01','2018-01-10'),
           (o1,t+interval '1 second',src,'approved','2018-01-01','2018-01-10'),
           (o1,t+interval '2 seconds',src,'created','2018-01-01','2018-01-10');
    IF (SELECT count(*) FROM dds.sat_order WHERE parent_hk = o1) <> 3
        OR (SELECT count(DISTINCT hash_diff) FROM dds.sat_order WHERE parent_hk = o1) <> 2
        OR (SELECT order_status FROM dds.sat_order
            WHERE parent_hk = o1 ORDER BY load_date DESC LIMIT 1) <> 'created' THEN
        RAISE EXCEPTION 'Version test failed';
    END IF;
    PERFORM pg_temp.expect_state(
        format('INSERT INTO dds.sat_order(parent_hk,load_date,record_source,order_status,order_purchase_timestamp,order_estimated_delivery_date) VALUES (%L,%L,%L,%L,%L,%L)',
            o1,t,src,'approved','2018-01-01','2018-01-10'),'23505');
    RAISE NOTICE 'OK 9: three versions, hash recurrence A-B-A and duplicate version rejection';
END;
$$;

ROLLBACK;
\echo 'OK: 9 test groups passed. Fixture changes rolled back.'
