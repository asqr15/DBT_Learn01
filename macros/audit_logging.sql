{% macro log_audit_start() %}
    {% if execute %}
        {% set target_relation = adapter.get_relation(
            database=this.database,
            schema=this.schema,
            identifier=this.identifier
        ) %}
        {% set load_type = 'INCREMENTAL' if (is_incremental() and target_relation is not none) else 'FULL_REFRESH' %}

        INSERT INTO SLEEKMART_OMS.L1_LANDING.AUDIT_LOG (
            RUN_ID,
            RUN_STARTED_AT,
            ENVIRONMENT,
            TABLE_NAME,
            LOAD_TYPE,
            ROWS_INSERTED,
            ROWS_UPDATED,
            ROWS_DELETED,
            STATUS
        )
        SELECT
            '{{ invocation_id }}',
            '{{ run_started_at }}'::TIMESTAMP_NTZ,
            '{{ target.name }}',
            '{{ this.identifier | upper }}',
            '{{ load_type }}',
            0,
            0,
            {% if target_relation is not none %}
                (SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }})
            {% else %}
                0
            {% endif %},
            'RUNNING';
    {% endif %}
{% endmacro %}


{% macro log_audit_end() %}
    {% if execute %}
        {% set target_relation = adapter.get_relation(
            database=this.database,
            schema=this.schema,
            identifier=this.identifier
        ) %}
        {% set load_type = 'INCREMENTAL' if (is_incremental() and target_relation is not none) else 'FULL_REFRESH' %}

        {% if load_type == 'INCREMENTAL' %}
            {# Capture exact rows inserted & total rows updated from the MERGE query that just finished #}
            {% set merge_stats_query %}
                SELECT
                    COALESCE("number of rows inserted", 0) AS ins,
                    COALESCE("number of rows updated", 0)  AS upd
                FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
            {% endset %}
            {% set stats = run_query(merge_stats_query) %}
            {% set rows_ins = stats.columns[0].values()[0] if stats and stats.rows | length > 0 else 0 %}
            {% set total_upd = stats.columns[1].values()[0] if stats and stats.rows | length > 0 else 0 %}

            UPDATE SLEEKMART_OMS.L1_LANDING.AUDIT_LOG
            SET
                ROWS_INSERTED = {{ rows_ins }},
                -- Soft deletes = new total deleted rows minus pre-run deleted rows (stored temporarily in ROWS_DELETED)
                ROWS_DELETED  = GREATEST(0, (SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }}) - ROWS_DELETED),
                -- Pure updates = total MERGE updates minus soft deletes
                ROWS_UPDATED  = GREATEST(0, {{ total_upd }} - ((SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }}) - ROWS_DELETED)),
                STATUS        = 'SUCCESS',
                LOGGED_AT     = CURRENT_TIMESTAMP()
            WHERE RUN_ID = '{{ invocation_id }}'
              AND TABLE_NAME = '{{ this.identifier | upper }}';

        {% else %}
            {# Full refresh / initial table creation #}
            UPDATE SLEEKMART_OMS.L1_LANDING.AUDIT_LOG
            SET
                ROWS_INSERTED = (SELECT COUNT_IF(IS_DELETED = FALSE) FROM {{ this }}),
                ROWS_UPDATED  = 0,
                ROWS_DELETED  = (SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }}),
                STATUS        = 'SUCCESS',
                LOGGED_AT     = CURRENT_TIMESTAMP()
            WHERE RUN_ID = '{{ invocation_id }}'
              AND TABLE_NAME = '{{ this.identifier | upper }}';
        {% endif %}
    {% endif %}
{% endmacro %}
