{% macro log_audit_start() %}
    {% if execute %}
        {% set target_relation = adapter.get_relation(
            database=this.database,
            schema=this.schema,
            identifier=this.identifier
        ) %}
        {% set load_type = 'INCREMENTAL' if (is_incremental() and target_relation is not none) else 'FULL_REFRESH' %}

        INSERT INTO L1_LANDING.AUDIT_LOG (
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
            {# Find the exact QUERY_ID of the MERGE statement that just ran in this session #}
            {% set find_merge_id_query %}
                SELECT QUERY_ID
                FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_SESSION())
                WHERE QUERY_TYPE = 'MERGE'
                  AND EXECUTION_STATUS = 'SUCCESS'
                ORDER BY START_TIME DESC
                LIMIT 1
            {% endset %}
            {% set merge_id_res = run_query(find_merge_id_query) %}
            {% set merge_query_id = merge_id_res.columns[0].values()[0] if merge_id_res and merge_id_res.rows | length > 0 else none %}

            {% if merge_query_id is not none %}
                {% set merge_stats_query %}
                    SELECT
                        COALESCE($1, 0) AS ins,
                        COALESCE($2, 0) AS upd
                    FROM TABLE(RESULT_SCAN('{{ merge_query_id }}'))
                {% endset %}
                {% set stats = run_query(merge_stats_query) %}
                {% set rows_ins = stats.columns[0].values()[0] if stats and stats.rows | length > 0 else 0 %}
                {% set total_upd = stats.columns[1].values()[0] if stats and stats.rows | length > 0 else 0 %}
            {% else %}
                {% set rows_ins = 0 %}
                {% set total_upd = 0 %}
            {% endif %}

            UPDATE L1_LANDING.AUDIT_LOG
            SET
                ROWS_INSERTED = {{ rows_ins }},
                ROWS_DELETED  = GREATEST(0, (SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }}) - ROWS_DELETED),
                ROWS_UPDATED  = GREATEST(0, {{ total_upd }} - ((SELECT COUNT_IF(IS_DELETED = TRUE) FROM {{ this }}) - ROWS_DELETED)),
                STATUS        = 'SUCCESS',
                LOGGED_AT     = CURRENT_TIMESTAMP()
            WHERE RUN_ID = '{{ invocation_id }}'
              AND TABLE_NAME = '{{ this.identifier | upper }}';

        {% else %}
            UPDATE L1_LANDING.AUDIT_LOG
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

