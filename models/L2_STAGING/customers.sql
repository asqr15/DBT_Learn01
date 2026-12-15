SELECT 
    CUSTOMERID AS CUSTOMER_ID
    ,FIRSTNAME AS FIRST_NAME
    ,LASTNAME AS LAST_NAME
    ,EMAIL
    ,PHONE
    ,ADDRESS
    ,CITY
    ,STATE
    ,ZIPCODE
    ,UPDATED_AT
FROM {{source ('landing', 'customers')}}