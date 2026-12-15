{% macro log_failed_models_to_dlq(results) %}
    {% if execute %}
        {# Map dbt model names to their upstream L1_LANDING source tables #}
        {% set model_to_source = {
            'stg_orders':     'SLEEKMART_OMS.L1_LANDING.ORDERS',
            'stg_orderitems': 'SLEEKMART_OMS.L1_LANDING.ORDERITEMS',
            'stg_customers':  'SLEEKMART_OMS.L1_LANDING.CUSTOMERS',
            'stg_products':   'SLEEKMART_OMS.L1_LANDING.PRODUCTS',
            'stg_stores':     'SLEEKMART_OMS.L1_LANDING.STORES',
            'stg_employees':  'SLEEKMART_OMS.L1_LANDING.EMPLOYEES',
            'stg_suppliers':  'SLEEKMART_OMS.L1_LANDING.SUPPLIERS',
            'stg_dates':      'SLEEKMART_OMS.L1_LANDING.DATES'
        } %}

        {% for res in results %}
            {% if res.node.resource_type == 'model' and res.status == 'error' %}
                {% set model_name = res.node.name | lower %}
                {% set src_table = model_to_source.get(model_name) %}
                {% set safe_error = (res.message or 'Unknown error') | replace("'", "''") %}

                {% if src_table is not none %}
                    {% set target_relation = adapter.get_relation(
                        database=res.node.database,
                        schema=res.node.schema,
                        identifier=res.node.alias
                    ) %}

                    INSERT INTO SLEEKMART_OMS.L1_LANDING.DLQ_RECORDS (
                        RUN_ID,
                        RUN_STARTED_AT,
                        ENVIRONMENT,
                        MODEL_NAME,
                        SOURCE_TABLE,
                        ERROR_MESSAGE,
                        ROW_DATA
                    )
                    SELECT
                        '{{ invocation_id }}',
                        '{{ run_started_at }}'::TIMESTAMP_NTZ,
                        '{{ target.name }}',
                        '{{ model_name | upper }}',
                        '{{ src_table }}',
                        '{{ safe_error }}',
                        OBJECT_CONSTRUCT(*)
                    FROM {{ src_table }}
                    {% if target_relation is not none %}
                    WHERE UPDATED_AT > (
                        SELECT COALESCE(MAX(UPDATED_AT), '1900-01-01'::TIMESTAMP_NTZ)
                        FROM {{ target_relation }}
                    )
                    {% endif %};
                {% endif %}
            {% endif %}
        {% endfor %}
    {% endif %}
{% endmacro %}
