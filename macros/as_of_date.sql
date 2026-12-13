{% macro as_of_date() %}
    {% if var('as_of_date', none) is not none %}
        cast('{{ var("as_of_date") }}' as date)
    {% else %}
        current_date
    {% endif %}
{% endmacro %}
