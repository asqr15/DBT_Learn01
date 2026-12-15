{% set schema_spec = {
    'EMPLOYEEID': {'alias': 'EMPLOYEE_ID', 'type': 'NUMBER(38,0)'},
    'FIRSTNAME':  {'alias': 'FIRST_NAME',  'type': 'VARCHAR(50)'},
    'LASTNAME':   {'alias': 'LAST_NAME',   'type': 'VARCHAR(50)'},
    'EMAIL':      {'alias': 'EMAIL',       'type': 'VARCHAR(100)'},
    'JOBTITLE':   {'alias': 'JOB_TITLE',   'type': 'VARCHAR(50)'},
    'HIREDATE':   {'alias': 'HIRE_DATE',   'type': 'DATE'},
    'MANAGERID':  {'alias': 'MANAGER_ID',  'type': 'NUMBER(38,0)'},
    'ADDRESS':    {'alias': 'ADDRESS',     'type': 'VARCHAR(100)'},
    'CITY':       {'alias': 'CITY',        'type': 'VARCHAR(50)'},
    'STATE':      {'alias': 'STATE',       'type': 'VARCHAR(2)'},
    'ZIPCODE':    {'alias': 'ZIP_CODE',    'type': 'VARCHAR(10)'},
    'UPDATED_AT': {'alias': 'UPDATED_AT',  'type': 'TIMESTAMP_NTZ'}
} %}

SELECT
    {{ select_with_drift_handling(source('landing', 'employees'), schema_spec) }}
FROM {{ source('landing', 'employees') }}
