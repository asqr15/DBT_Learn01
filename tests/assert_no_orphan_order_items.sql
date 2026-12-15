SELECT
    oi.ORDER_ID,
    oi.ORDER_ITEM_ID
FROM {{ ref('orderitems') }} oi
LEFT JOIN {{ ref('orders') }} o
    ON oi.ORDER_ID = o.ORDER_ID
   AND o.IS_DELETED = FALSE
WHERE oi.IS_DELETED = FALSE
  AND o.ORDER_ID IS NULL
