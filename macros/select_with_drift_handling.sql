{% macro select_with_drift_handling(source_relation, column_specs) %}
    {% set live_cols = {} %}
    {% if execute %}
        {% for col in adapter.get_columns_in_relation(source_relation) %}
            {% do live_cols.update({col.name | upper: col}) %}
        {% endfor %}
    {% endif %}

    {# Normalize expected keys to uppercase #}
    {% set upper_expected_keys = [] %}
    {% for k in column_specs.keys() %}
        {% do upper_expected_keys.append(k | upper) %}
    {% endfor %}

    {# 1. Expected Columns (Handles Breaking & Type Drift) #}
    {% for src_name, spec in column_specs.items() %}
        {% set src_upper = src_name | upper %}
        {% set target_name = spec['alias'] %}
        {% set expected_type = spec['type'] %}

        {% if src_upper in live_cols %}
            {% set live_col = live_cols[src_upper] %}
            {% if live_col.dtype | upper != expected_type | upper %}
                TRY_CAST({{ live_col.quoted }} AS {{ expected_type }}) AS {{ target_name }}
            {% else %}
                {{ live_col.quoted }} AS {{ target_name }}
            {% endif %}
        {% else %}
            CAST(NULL AS {{ expected_type }}) AS {{ target_name }}
        {% endif %}
        {% if not loop.last %},{% endif %}
    {% endfor %}

    {# 2. Additive Drift (Appends New Columns Automatically) #}
    {% for col_upper, live_col in live_cols.items() %}
        {% if col_upper not in upper_expected_keys %}
            , {% if live_col.is_number() and live_col.numeric_scale == 0 %}
                {{ live_col.quoted }}::NUMBER(38,0) AS {{ live_col.quoted }}
            {% elif live_col.is_numeric() %}
                {{ live_col.quoted }}::NUMBER(38,4) AS {{ live_col.quoted }}
            {% elif live_col.is_string() %}
                TRIM({{ live_col.quoted }})::VARCHAR AS {{ live_col.quoted }}
            {% else %}
                {{ live_col.quoted }}
            {% endif %}
        {% endif %}
    {% endfor %}
{% endmacro %}
