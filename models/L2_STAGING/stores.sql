{% set schema_spec = {
    'STOREID':    {'alias': 'STORE_ID',   'type': 'VARCHAR(10)'},
    'STORENAME':  {'alias': 'STORE_NAME', 'type': 'VARCHAR(50)'},
    'ADDRESS':    {'alias': 'ADDRESS',    'type': 'VARCHAR(100)'},
    'CITY':       {'alias': 'CITY',       'type': 'VARCHAR(50)'},
    'STATE':      {'alias': 'STATE',      'type': 'VARCHAR(10)'},
    'ZIPCODE':    {'alias': 'ZIP_CODE',   'type': 'VARCHAR(20)'},
    'EMAIL':      {'alias': 'EMAIL',      'type': 'VARCHAR(100)'},
    'PHONE':      {'alias': 'PHONE',      'type': 'VARCHAR(30)'},
    'UPDATED_AT': {'alias': 'UPDATED_AT', 'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'stores'), schema_spec) }}
FROM {{ source('landing', 'stores') }}
