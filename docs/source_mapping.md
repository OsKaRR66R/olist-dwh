# Соответствие полей Olist и DDS

Названия файлов ниже сокращены: `customers`, например, означает `olist_customers_dataset.csv`. Совпадающие имена указаны списками. Для каждой строки исходного набора используются бизнес-ключи в пределах указанной гранулярности.

| CSV | Поля источника | Цель и правило |
|---|---|---|
| customers | `customer_unique_id` | `hub_customer.customer_unique_id`, одна строка на уникальное значение; определяет `link_order_customer.customer_hk`. |
| customers | `customer_id` | `link_order_customer.customer_id`. Равен одноимённому полю заказа при соединении; значение сохраняется один раз. |
| customers | `customer_zip_code_prefix`, `customer_city`, `customer_state` | Одноимённые поля `sat_order_customer`. Родитель определяется через Link заказа и покупателя. |
| orders | `order_id`, `customer_id` | `order_id` → `hub_order.order_id` и `link_order_customer.order_hk` через этот Hub; `customer_id` связывает заказ с CSV customers. |
| orders | `order_status`, `order_purchase_timestamp`, `order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`, `order_estimated_delivery_date` | Одноимённые поля `sat_order`. |
| products | `product_id` | `hub_product.product_id`. |
| products | `product_category_name` | `sat_product.product_category_name`, FK на справочник; непустые значения входят в объединение кодов справочника. |
| products | `product_name_lenght`, `product_description_lenght` | `sat_product.product_name_length`, `sat_product.product_description_length`. Исправлено написание имён столбцов. |
| products | `product_photos_qty`, `product_weight_g`, `product_length_cm`, `product_height_cm`, `product_width_cm` | Одноимённые поля `sat_product`. |
| sellers | `seller_id` | `hub_seller.seller_id`. |
| sellers | `seller_zip_code_prefix`, `seller_city`, `seller_state` | Одноимённые поля `sat_seller`. |
| order_items | `order_id`, `product_id`, `seller_id` | `link_order_item.order_hk`, `product_hk`, `seller_hk` через соответствующие Hub. |
| order_items | `order_item_id` | `link_order_item.order_item_id`. |
| order_items | `shipping_limit_date`, `price`, `freight_value` | Одноимённые поля `sat_order_item`. |
| order_payments | `order_id`, `payment_sequential` | `link_order_payment.order_hk` через Hub заказа и `link_order_payment.payment_sequential`. |
| order_payments | `payment_type`, `payment_installments`, `payment_value` | Одноимённые поля `sat_order_payment`. |
| order_reviews | `order_id`, `review_id` | `link_order_review.order_hk` через Hub заказа и `link_order_review.review_id`. |
| order_reviews | `review_score`, `review_comment_title`, `review_comment_message`, `review_creation_date`, `review_answer_timestamp` | Одноимённые поля `sat_order_review`. |
| product_category_name_translation.csv | `product_category_name`, `product_category_name_english` | Одноимённые поля `ref_product_category`. Ключ справочника формируется объединением кодов переводов и непустых кодов товаров. Для кода без перевода значение английского названия равно `NULL`. |
| geolocation | `geolocation_zip_code_prefix`, `geolocation_lat`, `geolocation_lng`, `geolocation_city`, `geolocation_state` | Поля RAW/ODS. DDS хранит почтовые префиксы, города и штаты из файлов customers и sellers. |

## Контракт для блока 2

1. Сохранить исходные строки и метаданные пакетов в RAW. При чтении пропускать BOM UTF-8 в начале файла переводов. При подготовке ODS преобразовать пустое значение необязательного поля в SQL `NULL`. Сохранить ведущие нули индексов, исходные тексты отзывов (включая пробелы и переносы строк), имена городов, коды статусов и способов оплаты. Проверить целочисленные форматы и точность денежных полей до преобразования. Сохранить даты событий без смещения часового пояса.
2. Заполнять Hub и справочник перед Link и Satellite. Брать родительские ключи из Hub/Link через `RETURNING`, повторный поиск по реальному ключу или вычислять по физическому контракту. PostgreSQL сам генерирует `hash_key` и `hash_diff`; эти столбцы исключаются из списка целей `INSERT`. `parent_hk` Satellite равен `hash_key` его родителя.
3. Использовать для `load_date` фиксированное UTC-время регистрации логического пакета, сохранённое в журнале блока 2. Сохранять `record_source` в формате `olist.kaggle/<точное_имя_файла.csv>`. Для Link покупателя первичен CSV orders, для его Satellite — customers. Для справочника источник совпавшего кода — файл перевода, источник кода без перевода — products.
4. При повторном запуске сверять существующие записи Hub/Link по ключу и всем полям идентификации. Существующую неизменную запись пропускать. Конфликт соответствия номера позиции товару или продавцу, несопоставленные ключи и конфликтующие строки одного ключа передавать на разбор данных с исходной строкой. Хеш-коллизия обрабатывается как ошибка, если совпал хеш с отличающимся ключом.
5. Для Satellite обработать новые версии в порядке регистрации. При одном `parent_hk` и `load_date` точный повтор пропускается, конфликт атрибутов передаётся на разбор. При новом времени сравнить `hash_diff` с последней версией. Для корректности при параллельной загрузке сравнение и вставка должны выполняться в одной транзакции с сериализацией по родителю. В согласованной схеме повторы архивных пакетов не создают новую бизнес-историю.

Типы, точный порядок хеширования и ограничения описаны в [словаре данных](data_dictionary.md).
