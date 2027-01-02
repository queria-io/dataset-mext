-- 原典にある自己参照と現存校の移行先指定を報告する。元の値は保持する。
{{ config(severity='warn') }}

select school_code, is_active, successor_school_codes
from {{ ref('schools') }}
where len(successor_school_codes) > 0
    and (is_active or list_contains(successor_school_codes, school_code))
