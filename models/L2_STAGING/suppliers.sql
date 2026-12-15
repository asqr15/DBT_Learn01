{% set schema_spec = {
    'SUPPLIERID':    {'alias': 'SUPPLIER_ID',    'type': 'NUMBER(38,0)'},
    'SUPPLIERNAME':  {'alias': 'SUPPLIER_NAME',  'type': 'VARCHAR(100)'},
    'CONTACTPERSON': {'alias': 'CONTACT_PERSON', 'type': 'VARCHAR(100)'},
    'EMAIL':         {'alias': 'EMAIL',          'type': 'VARCHAR(100)'},
    'PHONE':         {'alias': 'PHONE',          'type': 'VARCHAR(30)'},
    'ADDRESS':       {'alias': 'ADDRESS',        'type': 'VARCHAR(100)'},
    'CITY':          {'alias': 'CITY',           'type': 'VARCHAR(50)'},
    'STATE':         {'alias': 'STATE',          'type': 'VARCHAR(10)'},
    'ZIPCODE':       {'alias': 'ZIP_CODE',       'type': 'VARCHAR(20)'},
    'UPDATED_AT':    {'alias': 'UPDATED_AT',     'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'suppliers'), schema_spec) }}
FROM {{ source('landing', 'suppliers') }}
