{{
    config(
        materialized='incremental',
        unique_key='ORDER_ID',
        incremental_strategy='merge',
        on_schema_change='append_new_columns',
        pre_hook="{{ log_audit_start() }}",
        post_hook="{{ log_audit_end() }}"
    )
}}

{% set schema_spec = {
    'ORDERID':    {'alias': 'ORDER_ID',    'type': 'NUMBER(38,0)'},
    'ORDERDATE':  {'alias': 'ORDER_DATE',  'type': 'DATE'},
    'CUSTOMERID': {'alias': 'CUSTOMER_ID', 'type': 'VARCHAR(10)'},
    'EMPLOYEEID': {'alias': 'EMPLOYEE_ID', 'type': 'NUMBER(38,0)'},
    'STOREID':    {'alias': 'STORE_ID',    'type': 'VARCHAR(10)'},
    'STATUS':     {'alias': 'STATUS',      'type': 'VARCHAR(2)'},
    'UPDATED_AT': {'alias': 'UPDATED_AT',  'type': 'TIMESTAMP_NTZ'}
} %}

-- 1. Active Inserts & Updates directly from L1_LANDING.ORDERS (with full schema drift handling)
WITH active_upserts AS (
    SELECT
        {{ select_with_drift_handling(source('landing', 'orders'), schema_spec) }},
        FALSE AS IS_DELETED
    FROM {{ source('landing', 'orders') }}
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
        ROW_DATA:ORDERDATE::DATE            AS ORDER_DATE,
        ROW_DATA:CUSTOMERID::VARCHAR(10)    AS CUSTOMER_ID,
        ROW_DATA:EMPLOYEEID::NUMBER(38,0)   AS EMPLOYEE_ID,
        ROW_DATA:STOREID::VARCHAR(10)       AS STORE_ID,
        ROW_DATA:STATUS::VARCHAR(2)         AS STATUS,
        LOGGED_AT                           AS UPDATED_AT,
        TRUE                                AS IS_DELETED
    FROM {{ source('landing', 'change_log') }}
    WHERE TABLE_NAME = 'ORDERS'
      AND ACTION = 'DELETE'
      AND IS_UPDATE = FALSE
      AND LOGGED_AT > (
          SELECT COALESCE(MAX(UPDATED_AT), '1900-01-01'::TIMESTAMP_NTZ)
          FROM {{ this }}
          WHERE IS_DELETED = TRUE
      )
)
{% endif %}

-- 3. Combine both streams safely (BY NAME protects against new columns added via drift)
SELECT * FROM active_upserts

{% if is_incremental() %}
UNION ALL BY NAME
SELECT * FROM deleted_records

-- Keep only the latest state per ORDER_ID if an order was both updated and deleted in the same batch
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY ORDER_ID
    ORDER BY UPDATED_AT DESC, IS_DELETED DESC
) = 1
{% endif %}
