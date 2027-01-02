-- 原典にも一覧にない移行先があるため警告にとどめる。
{{ config(severity='warn') }}

select s.school_code, successor
from {{ ref('schools') }} as s, unnest(s.successor_school_codes) as t(successor)
where successor not in (select school_code from {{ ref('schools') }})
