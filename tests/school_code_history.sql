-- 廃止校も含めて原典と照合する。後継は既知の区切り文字で分割し、
-- 複数コードの欠落や未知の表記を正規表現での抽出とは独立に検出する。
with source_rows as (
    select school_code, cast(nullif(valid_to, '') as date) as closed_on,
        regexp_split_to_array(nullif(trim(successor_school_code), ''), '[、､,[:space:]]+') as successors
    from {{ ref('raw_schools') }}
)
select school_code
from source_rows r
full join {{ ref('schools') }} s using (school_code)
where r.school_code is null or s.school_code is null
    or s.valid_to is distinct from r.closed_on
    or s.is_active is distinct from (r.closed_on is null)
    or s.successor_school_codes is distinct from r.successors
