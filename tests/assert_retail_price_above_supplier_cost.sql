{{ config(severity='warn') }}

SELECT
    PRODUCT_ID,
    "NAME" AS PRODUCT_NAME,
    RETAIL_PRICE,
    SUPPLIER_PRICE
FROM {{ ref('products') }}
WHERE RETAIL_PRICE < SUPPLIER_PRICE
