{{
    config(
        materialized='table'
    )
}}

WITH active_orders AS (
    SELECT *
    FROM {{ ref('stg_orders') }}
    WHERE IS_DELETED = FALSE
),

active_order_items AS (
    SELECT *
    FROM {{ ref('stg_orderitems') }}
    WHERE IS_DELETED = FALSE
),

customers AS (
    SELECT * FROM {{ ref('stg_customers') }}
),

products AS (
    SELECT * FROM {{ ref('stg_products') }}
),

stores AS (
    SELECT * FROM {{ ref('stg_stores') }}
),

employees AS (
    SELECT * FROM {{ ref('stg_employees') }}
),

dates AS (
    SELECT * FROM {{ ref('stg_dates') }}
)

SELECT
    -- Keys
    oi.ORDER_ID,
    oi.ORDER_ITEM_ID,
    o.ORDER_DATE,
    o.CUSTOMER_ID,
    oi.PRODUCT_ID,
    o.STORE_ID,
    o.EMPLOYEE_ID,

    -- Order & Date Attributes
    o.STATUS                                            AS ORDER_STATUS,
    d."YEAR"                                            AS ORDER_YEAR,
    d."QUARTER"                                         AS ORDER_QUARTER,
    d."MONTH"                                           AS ORDER_MONTH,
    d."DAYOFWEEK"                                       AS ORDER_DAY_OF_WEEK,

    -- Customer Attributes
    CONCAT(c.FIRST_NAME, ' ', c.LAST_NAME)              AS CUSTOMER_FULL_NAME,
    c.CITY                                              AS CUSTOMER_CITY,
    c.STATE                                             AS CUSTOMER_STATE,

    -- Product Attributes
    p."NAME"                                            AS PRODUCT_NAME,
    p.CATEGORY                                          AS PRODUCT_CATEGORY,

    -- Store & Employee Attributes
    s.STORE_NAME,
    s.CITY                                              AS STORE_CITY,
    s.STATE                                             AS STORE_STATE,
    CONCAT(e.FIRST_NAME, ' ', e.LAST_NAME)              AS EMPLOYEE_FULL_NAME,
    e.JOB_TITLE                                         AS EMPLOYEE_JOB_TITLE,

    -- Line-Item Measures & Profit Calculations
    oi.QUANTITY,
    oi.UNIT_PRICE,
    p.SUPPLIER_PRICE                                    AS UNIT_COST,
    (oi.QUANTITY * oi.UNIT_PRICE)::NUMBER(12,2)         AS GROSS_REVENUE,
    (oi.QUANTITY * p.SUPPLIER_PRICE)::NUMBER(12,2)      AS TOTAL_COST,
    ((oi.UNIT_PRICE - COALESCE(p.SUPPLIER_PRICE, 0)) * oi.QUANTITY)::NUMBER(12,2) AS GROSS_PROFIT,

    -- Metadata
    GREATEST(o.UPDATED_AT, oi.UPDATED_AT)               AS LAST_UPDATED_AT

FROM active_order_items oi
INNER JOIN active_orders o
    ON oi.ORDER_ID = o.ORDER_ID
LEFT JOIN customers c
    ON o.CUSTOMER_ID = c.CUSTOMER_ID
LEFT JOIN products p
    ON oi.PRODUCT_ID = p.PRODUCT_ID
LEFT JOIN stores s
    ON o.STORE_ID = s.STORE_ID
LEFT JOIN employees e
    ON o.EMPLOYEE_ID = e.EMPLOYEE_ID
LEFT JOIN dates d
    ON o.ORDER_DATE = d."DATE"
