{% snapshot snap_products %}

{{
    config(
        target_schema = 'L2_STAGING',
        unique_key = 'EMPLOYEEID',
        strategy = 'timestamp',
        updated_at = 'UPDATED_AT'
    )
}}

SELECT * FROM {{source ('landing', 'employees')}}

{% endsnapshot %}