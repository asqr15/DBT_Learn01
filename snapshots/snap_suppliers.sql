{% snapshot snap_products %}

{{
    config(
        target_schema = 'L2_STAGING',
        unique_key = 'SUPPLIERID',
        strategy = 'timestamp',
        updated_at = 'UPDATED_AT'
    )
}}

select * from {{source ('landing', 'suppliers') }}

{% endsnapshot%}