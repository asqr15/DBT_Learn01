{% set schema_spec = {
    'PRODUCTID':     {'alias': 'PRODUCT_ID',     'type': 'NUMBER(38,0)'},
    'NAME':          {'alias': '"NAME"',         'type': 'VARCHAR(100)'},
    'CATEGORY':      {'alias': 'CATEGORY',       'type': 'VARCHAR(50)'},
    'RETAILPRICE':   {'alias': 'RETAIL_PRICE',   'type': 'NUMBER(38,0)'},
    'SUPPLIERPRICE': {'alias': 'SUPPLIER_PRICE', 'type': 'NUMBER(38,0)'},
    'SUPPLIERID':    {'alias': 'SUPPLIER_ID',    'type': 'NUMBER(38,0)'},
    'UPDATED_AT':    {'alias': 'UPDATED_AT',     'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'products'), schema_spec) }}
FROM {{ source('landing', 'products') }}
