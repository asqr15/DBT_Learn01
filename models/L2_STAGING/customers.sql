{% set schema_spec = {
    'CUSTOMERID': {'alias': 'CUSTOMER_ID', 'type': 'VARCHAR(10)'},
    'FIRSTNAME':  {'alias': 'FIRST_NAME',  'type': 'VARCHAR(50)'},
    'LASTNAME':   {'alias': 'LAST_NAME',   'type': 'VARCHAR(50)'},
    'EMAIL':      {'alias': 'EMAIL',       'type': 'VARCHAR(100)'},
    'PHONE':      {'alias': 'PHONE',       'type': 'VARCHAR(50)'},
    'ADDRESS':    {'alias': 'ADDRESS',     'type': 'VARCHAR(100)'},
    'CITY':       {'alias': 'CITY',        'type': 'VARCHAR(50)'},
    'STATE':      {'alias': 'STATE',       'type': 'VARCHAR(2)'},
    'ZIPCODE':    {'alias': 'ZIP_CODE',    'type': 'VARCHAR(10)'},
    'UPDATED_AT': {'alias': 'UPDATED_AT',  'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'customers'), schema_spec) }}
FROM {{ source('landing', 'customers') }}
