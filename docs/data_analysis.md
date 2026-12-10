# Анализ исходных данных

Источник: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), девять CSV из каталога `Загрузки/archive`. Анализ выполнен до загрузки в PostgreSQL.

CSV прочитаны как UTF-8, включая удаление BOM из заголовка файла переводов. При разборе учтены кавычки, запятые и переносы строк внутри полей. Строка означает запись CSV без заголовка. Пропуск означает пустое значение. Полный дубль равен повторной записи с совпадением всех полей, а число дублей равно числу записей за вычетом числа различных записей. Составные ключи проверены по кортежам. Для связей посчитаны непустые значения без совпадений и родительские ключи без дочерних записей. Контрольные суммы исходных файлов доступны в [SHA256SUMS](../data/SHA256SUMS).

## Объём и полные дубликаты

| Файл | Записи | Полные дубли |
| --- | --- | --- |
| `olist_customers_dataset.csv` | 99 441 | 0 |
| `olist_sellers_dataset.csv` | 3 095 | 0 |
| `olist_products_dataset.csv` | 32 951 | 0 |
| `product_category_name_translation.csv` | 71 | 0 |
| `olist_orders_dataset.csv` | 99 441 | 0 |
| `olist_order_items_dataset.csv` | 112 650 | 0 |
| `olist_order_payments_dataset.csv` | 103 886 | 0 |
| `olist_order_reviews_dataset.csv` | 99 224 | 0 |
| `olist_geolocation_dataset.csv` | 1 000 163 | 261 831 |

Всего обработано **1 550 922** записей. В отзывах 3 852 записи содержат перенос строки внутри поля.

## Ключи и кандидаты

| CSV | Проверяемый ключ | Различных | Пропусков | Повторных записей сверх первой | Групп повторов | Макс. строк на ключ |
| --- | --- | --- | --- | --- | --- | --- |
| `customers` | `customer_id` | 99 441 | 0 | 0 | 0 | 1 |
| `customers` | `customer_unique_id` | 96 096 | 0 | 3 345 | 2 997 | 17 |
| `sellers` | `seller_id` | 3 095 | 0 | 0 | 0 | 1 |
| `products` | `product_id` | 32 951 | 0 | 0 | 0 | 1 |
| `product_category_name_translation` | `product_category_name` | 71 | 0 | 0 | 0 | 1 |
| `orders` | `order_id` | 99 441 | 0 | 0 | 0 | 1 |
| `orders` | `customer_id` | 99 441 | 0 | 0 | 0 | 1 |
| `order_items` | `order_id, order_item_id` | 112 650 | 0 | 0 | 0 | 1 |
| `order_payments` | `order_id, payment_sequential` | 103 886 | 0 | 0 | 0 | 1 |
| `order_reviews` | `review_id` | 98 410 | 0 | 814 | 789 | 3 |
| `order_reviews` | `order_id, review_id` | 99 224 | 0 | 0 | 0 | 1 |
| `order_reviews` | `order_id` | 98 673 | 0 | 551 | 547 | 3 |
| `geolocation` | `geolocation_zip_code_prefix` | 19 015 | 0 | 981 148 | 17 972 | 1 146 |
| `geolocation` | `все поля` | 738 332 | 0 | 261 831 | 128 174 | 314 |

Один `customer_unique_id` встречается в 1–17 строках customers. У 2 997 покупателей больше одной записи. У 789 идентификаторов `review_id` больше одного отзыва, но на пару `(order_id, review_id)` приходится ровно одна строка.

## Проверка связей

| Из поля | В поле | Строк без пары | Различных ключей без пары | Родителей без детей |
| --- | --- | --- | --- | --- |
| `orders.customer_id` | `customers.customer_id` | 0 | 0 | 0 |
| `order_items.order_id` | `orders.order_id` | 0 | 0 | 775 |
| `order_items.product_id` | `products.product_id` | 0 | 0 | 0 |
| `order_items.seller_id` | `sellers.seller_id` | 0 | 0 | 0 |
| `order_payments.order_id` | `orders.order_id` | 0 | 0 | 1 |
| `order_reviews.order_id` | `orders.order_id` | 0 | 0 | 768 |
| `products.product_category_name` | `product_category_name_translation.product_category_name` | 13 | 2 | 0 |
| `customers.customer_zip_code_prefix` | `geolocation.geolocation_zip_code_prefix` | 278 | 157 | 4 178 |
| `sellers.seller_zip_code_prefix` | `geolocation.geolocation_zip_code_prefix` | 7 | 7 | 16 776 |

Пустая категория у 610 товаров исключена из проверки непустых ссылок. У 13 товаров непустой код относится к двум категориям без перевода: `pc_gamer` и `portateis_cozinha_e_preparadores_de_alimentos`. Код сохраняется в DDS, английское название остаётся пустым.

Геофайл содержит 19 015 разных префиксов, до 1 146 строк на один префикс. Прямое соединение адресов с координатами создаёт множественные совпадения. 278 записей покупателей и 7 записей продавцов не имеют координат по префиксу. Регион определяется по городу и штату из исходной записи покупателя или продавца.

## Особенности качества

- В заказах 1 359 непустых пар дат содержат передачу перевозчику раньше подтверждения заказа. В 23 заказах доставка покупателю датирована раньше передачи перевозчику. У 8 заказов со статусом `delivered` отсутствует дата доставки. В 4 позициях срок отгрузки выходит за 2018 год. Даты хранятся как в источнике. Для аналитики такие случаи требуют отдельных правил качества.
- В платежах 9 нулевых сумм, 2 записи с нулевым числом взносов и 3 записи типа `not_defined`. В товарах 4 записи с нулевым весом. Значения сохраняются. Допустимые значения денег ограничены снизу нулём.
- В текстах отзывов 2 заголовка и 27 сообщений состоят только из пробельных символов. Они сохранены как данные. В таблицах профиля `integer` означает целое значение, в том числе при целочисленной записи с десятичной точкой в CSV. `timestamp` означает метку времени с точностью до секунды без указания пояса.

## Атрибуты и пропуски

Число различных значений рассчитано среди непустых полей. Ключи и почтовые префиксы имеют текстовый тип для сохранения исходного формата.

### olist_customers_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `customer_id` | text (32 hex) | 0 | 99 441 |
| `customer_unique_id` | text (32 hex) | 0 | 96 096 |
| `customer_zip_code_prefix` | text (5 цифр) | 0 | 14 994 |
| `customer_city` | text | 0 | 4 119 |
| `customer_state` | text | 0 | 27 |

### olist_sellers_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `seller_id` | text (32 hex) | 0 | 3 095 |
| `seller_zip_code_prefix` | text (5 цифр) | 0 | 2 246 |
| `seller_city` | text | 0 | 611 |
| `seller_state` | text | 0 | 23 |

### olist_products_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `product_id` | text (32 hex) | 0 | 32 951 |
| `product_category_name` | text | 610 | 73 |
| `product_name_lenght` | integer | 610 | 66 |
| `product_description_lenght` | integer | 610 | 2 960 |
| `product_photos_qty` | integer | 610 | 19 |
| `product_weight_g` | integer | 2 | 2 204 |
| `product_length_cm` | integer | 2 | 99 |
| `product_height_cm` | integer | 2 | 102 |
| `product_width_cm` | integer | 2 | 95 |

### product_category_name_translation.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `product_category_name` | text | 0 | 71 |
| `product_category_name_english` | text | 0 | 71 |

### olist_orders_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `order_id` | text (32 hex) | 0 | 99 441 |
| `customer_id` | text (32 hex) | 0 | 99 441 |
| `order_status` | text | 0 | 8 |
| `order_purchase_timestamp` | timestamp | 0 | 98 875 |
| `order_approved_at` | timestamp | 160 | 90 733 |
| `order_delivered_carrier_date` | timestamp | 1 783 | 81 018 |
| `order_delivered_customer_date` | timestamp | 2 965 | 95 664 |
| `order_estimated_delivery_date` | timestamp | 0 | 459 |

### olist_order_items_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `order_id` | text (32 hex) | 0 | 98 666 |
| `order_item_id` | integer | 0 | 21 |
| `product_id` | text (32 hex) | 0 | 32 951 |
| `seller_id` | text (32 hex) | 0 | 3 095 |
| `shipping_limit_date` | timestamp | 0 | 93 318 |
| `price` | decimal | 0 | 5 968 |
| `freight_value` | decimal | 0 | 6 999 |

### olist_order_payments_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `order_id` | text (32 hex) | 0 | 99 440 |
| `payment_sequential` | integer | 0 | 29 |
| `payment_type` | text | 0 | 5 |
| `payment_installments` | integer | 0 | 24 |
| `payment_value` | decimal | 0 | 29 077 |

### olist_order_reviews_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `review_id` | text (32 hex) | 0 | 98 410 |
| `order_id` | text (32 hex) | 0 | 98 673 |
| `review_score` | integer | 0 | 5 |
| `review_comment_title` | text | 87 656 | 4 527 |
| `review_comment_message` | text | 58 247 | 36 159 |
| `review_creation_date` | timestamp | 0 | 636 |
| `review_answer_timestamp` | timestamp | 0 | 98 248 |

### olist_geolocation_dataset.csv

| Атрибут | Тип значения | Пустых | Различных |
| --- | --- | --- | --- |
| `geolocation_zip_code_prefix` | text (5 цифр) | 0 | 19 015 |
| `geolocation_lat` | decimal | 0 | 717 372 |
| `geolocation_lng` | decimal | 0 | 717 615 |
| `geolocation_city` | text | 0 | 8 011 |
| `geolocation_state` | text | 0 | 27 |
