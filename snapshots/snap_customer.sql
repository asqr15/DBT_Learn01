{% snapshot snap_customer %}

{{
    config(
        target_schema = 'L2_STAGING',
        unique_key = 'CUSTOMERID',
        strategy = 'timestamp',
        updated_at = 'UPDATED_AT'
    )
}}

SELECT * FROM {{source('landing','customers')}}

{% endsnapshot %}