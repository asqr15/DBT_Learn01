SELECT
    o.ORDER_ID,
    o.ORDER_DATE,
    e.EMPLOYEE_ID,
    e.HIRE_DATE
FROM {{ ref('orders') }} o
INNER JOIN {{ ref('employees') }} e
    ON o.EMPLOYEE_ID = e.EMPLOYEE_ID
WHERE o.IS_DELETED = FALSE
  AND o.ORDER_DATE < e.HIRE_DATE
