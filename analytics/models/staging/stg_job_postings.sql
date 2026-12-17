{% set extensions=[
"No degree mentioned", 
"Health insurance", 
"Dental insurance", 
"Paid time off"
] %}

WITH source as(
SELECT *
FROM {{ source('jobs','raw_job_postings')}}
WHERE error IS NOT TRUE
AND 
job_id is NOT NULL
),
parsed as(
    select *, FROM_JSON(job_extensions_raw, 'array<string>') as job_extensions 
    from source
),
cleaned as(
SELECT
    job_id,
    job_title,
    TRIM(company_name) AS company_name,
    job_location,
    REGEXP_REPLACE(job_via,'^via ','') as source_platform,
    job_posted_at,
    job_schedule_type,
    job_work_from_home,
    search_time as searched_at,
    search_date,
    search_term,
    search_location,
    job_salary,
    {{ parse_salary('min') }} AS salary_min,
    {{ parse_salary('max') }} AS salary_max,
    ({{ parse_salary('min') }}+{{ parse_salary('max') }})/2 as salary_avg,
        -- pay period, read off the end of the text: 'a year', 'an hour'
        NULLIF(REGEXP_EXTRACT(job_salary, 'an? (year|hour|month|day|week)$', 1), '') AS salary_period,
        -- currency marker; a salaried row with no marker is stamped USD on purpose
        CASE
            WHEN job_salary IS NOT NULL
            THEN COALESCE(NULLIF(TRIM(REGEXP_EXTRACT(job_salary, '^([^0-9]+)', 1)), ''), 'USD')
        END AS salary_currency,
    {% for keyword in extensions -%}
    ARRAY_CONTAINS(
        job_extensions,"{{keyword}}"
    ) as has_{{ slugify(keyword) }}
    {{- "," if not loop.last }}
    {% endfor -%}
    
FROM parsed
)
select * from cleaned