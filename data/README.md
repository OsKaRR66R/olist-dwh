# Исходный набор Olist

Девять CSV скачиваются единым архивом из [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Для этого проекта использованы оригинальные CSV из `Загрузки/archive`. Поместите CSV в этот каталог для последующего анализа и загрузки в рамках блока 2.

Сверка файлов с использованной копией выполняется из каталога `data` командой `shasum -a 256 -c SHA256SUMS` в macOS или `sha256sum -c SHA256SUMS` в Linux. CSV исключены из истории Git и из передаваемого архива кода. Развёртывание DDS и его SQL-тесты используют только SQL.
