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
    REGEXP_REPLACE(job_via,'^via ','') as job_via,
    job_posted_at,
    job_salary,
    job_schedule_type,
    job_work_from_home,
    search_time as searched_at,
    search_term,
    search_location,
    {% for keyword in extensions -%}
    ARRAY_CONTAINS(
        job_extensions,"{{keyword}}"
    ) as has_{{keyword | lower | replace(" ","_")}}
    {{- "," if not loop.last }}
    {% endfor -%}
    
FROM parsed
)
select * from cleaned