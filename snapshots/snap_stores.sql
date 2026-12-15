{% snapshot snap_stores %}

{{
    config(
        target_schema = 'L2_STAGING',
        unique_key = 'STOREID',
        strategy = 'timestamp',
        updated_at = 'UPDATED_AT'
    )
}}

select * from {{source ('landing', 'stores') }}

{% endsnapshot%}