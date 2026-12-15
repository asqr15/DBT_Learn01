{{
    config(
        materialized='incremental',
        unique_key=['ORDER_ID', 'ORDER_ITEM_ID'],
        incremental_strategy='merge',
        on_schema_change='append_new_columns',
        pre_hook="{{ log_audit_start() }}",
        post_hook="{{ log_audit_end() }}"
    )
}}

{% set schema_spec = {
    'ORDERID':     {'alias': 'ORDER_ID',      'type': 'NUMBER(38,0)'},
    'ORDERITEMID': {'alias': 'ORDER_ITEM_ID', 'type': 'NUMBER(38,0)'},
    'PRODUCTID':   {'alias': 'PRODUCT_ID',    'type': 'NUMBER(38,0)'},
    'QUANTITY':    {'alias': 'QUANTITY',      'type': 'NUMBER(38,0)'},
    'UNITPRICE':   {'alias': 'UNIT_PRICE',    'type': 'NUMBER(10,2)'},
    'UPDATED_AT':  {'alias': 'UPDATED_AT',    'type': 'TIMESTAMP_NTZ'}
} %}

-- 1. Active Inserts & Updates directly from L1_LANDING.ORDERITEMS
WITH active_upserts AS (
    SELECT
        {{ select_with_drift_handling(source('landing', 'orderitems'), schema_spec) }},
        FALSE AS IS_DELETED
    FROM {{ source('landing', 'orderitems') }}
    {% if is_incremental() %}
    WHERE UPDATED_AT > (
        SELECT COALESCE(MAX(UPDATED_AT), '1900-01-01'::TIMESTAMP_NTZ)
        FROM {{ this }}
        WHERE IS_DELETED = FALSE
    )
    {% endif %}
)

{% if is_incremental() %}
-- 2. Soft Deletes captured from L1_LANDING.CHANGE_LOG
, deleted_records AS (
    SELECT
        ROW_DATA:ORDERID::NUMBER(38,0)      AS ORDER_ID,
        ROW_DATA:ORDERITEMID::NUMBER(38,0)  AS ORDER_ITEM_ID,
        ROW_DATA:PRODUCTID::NUMBER(38,0)    AS PRODUCT_ID,
        ROW_DATA:QUANTITY::NUMBER(38,0)     AS QUANTITY,
        ROW_DATA:UNITPRICE::NUMBER(10,2)    AS UNIT_PRICE,
        LOGGED_AT                           AS UPDATED_AT,
        TRUE                                AS IS_DELETED
    FROM {{ source('landing', 'change_log') }}
    WHERE TABLE_NAME = 'ORDERITEMS'
      AND ACTION = 'DELETE'
      AND IS_UPDATE = FALSE
      AND LOGGED_AT > (
          SELECT COALESCE(MAX(UPDATED_AT), '1900-01-01'::TIMESTAMP_NTZ)
          FROM {{ this }}
          WHERE IS_DELETED = TRUE
      )
)
{% endif %}

-- 3. Combine both streams safely
SELECT * FROM active_upserts

{% if is_incremental() %}
UNION ALL BY NAME
SELECT * FROM deleted_records

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY ORDER_ID, ORDER_ITEM_ID
    ORDER BY UPDATED_AT DESC, IS_DELETED DESC
) = 1
{% endif %}
