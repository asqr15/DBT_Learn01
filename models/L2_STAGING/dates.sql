{% set schema_spec = {
    'DATE':       {'alias': '"DATE"',       'type': 'DATE'},
    'DAY':        {'alias': '"DAY"',        'type': 'NUMBER(38,0)'},
    'MONTH':      {'alias': '"MONTH"',      'type': 'NUMBER(38,0)'},
    'YEAR':       {'alias': '"YEAR"',       'type': 'NUMBER(38,0)'},
    'QUARTER':    {'alias': '"QUARTER"',    'type': 'NUMBER(38,0)'},
    'DAYOFWEEK':  {'alias': '"DAYOFWEEK"',  'type': 'VARCHAR(20)'},
    'WEEKOFYEAR': {'alias': '"WEEKOFYEAR"', 'type': 'NUMBER(38,0)'},
    'UPDATED_AT': {'alias': 'UPDATED_AT',   'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'dates'), schema_spec) }}
FROM {{ source('landing', 'dates') }}
