WITH latest_deletes AS (
    SELECT
        ROW_DATA:ORDERID::NUMBER(38,0) AS ORDER_ID,
        LOGGED_AT
    FROM {{ source('landing', 'change_log') }}
    WHERE TABLE_NAME = 'ORDERS'
      AND ACTION = 'DELETE'
      AND IS_UPDATE = FALSE
    QUALIFY ROW_NUMBER() OVER (PARTITION BY ORDER_ID ORDER BY LOGGED_AT DESC) = 1
)

SELECT
    d.ORDER_ID,
    d.LOGGED_AT AS DELETED_AT,
    s.UPDATED_AT AS STAGING_UPDATED_AT
FROM latest_deletes d
INNER JOIN {{ ref('orders') }} s
    ON d.ORDER_ID = s.ORDER_ID
WHERE s.IS_DELETED = FALSE
  AND s.UPDATED_AT < d.LOGGED_AT
