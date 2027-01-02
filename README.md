# 文部科学省

文部科学省が公開するデータを SQL で検索できるテーブルにしたデータセットです。今は学校コードを収録しています。

## 収録内容

文部科学省が公開しているデータです。学校コードと、行政事業レビューのシートが関係する計画・通知等として挙げる文部科学省のサイトの PDF（ページごとの本文）を収録しています。

学校コード（school_codes）は、文部科学省が全国の学校に設定した 13 桁の学校コードと、学校種・都道府県・設置区分・学校名・所在地・郵便番号・設定年月日・廃止年月日の一覧です。幼稚園・幼保連携型認定こども園から小学校・中学校・高等学校・特別支援学校・大学・短期大学・高等専門学校・専修学校・各種学校までを含みます。廃止した学校と、統合・分割の後の学校コードも収録しています。毎月、文部科学省が公開している最新の一覧を取得します。

## 学校コード（school_codes）

文部科学省が全国の学校に設定した[学校コード](https://www.mext.go.jp/b_menu/toukei/mext_01087.html)の一覧です。幼稚園・幼保連携型認定こども園から大学・専修学校・各種学校まで、学校コード・学校種・設置区分・学校名・所在地・郵便番号と、設定・廃止の年月日を収録します。毎月、最新の一覧を取得します。

## 白書（white_papers）

2021 年（令和3年版）からの科学技術白書・文部科学白書の PDF を収録しています。

| テーブル | 内容 |
| --- | --- |
| `white_papers.documents` | 1 行が 1 つの PDF の URL。白書の名前・年版・題名・原本 |
| `white_papers.pages` | 1 行が 1 ページの文字起こし |

- PDF の原本をアセットとして保存しています（`asset_sha256`）。図表には文部科学省以外の著作物が含まれることがあります
- 文字の入っていないページは、国立国会図書館の [NDLOCR-Lite](https://github.com/ndl-lab/ndlocr-lite)（CC BY 4.0）で読んでいます（`transcription` が `ocr`）
- 府省のサイトに PDF が載っている年版だけを収録しています。国立国会図書館のアーカイブに移った年版は含みません
- 取り込みは dataset-shared の `white_papers.py` で行います。1 秒に 1 回の頻度で、新しい年版から取得します

## 出典と利用条件

[文部科学省 学校コード](https://www.mext.go.jp/b_menu/toukei/mext_01087.html)（文部科学省）の「最新の学校コード一覧」の CSV を取得して加工しています。学校コードの構成は[学校コードの取り扱いについて](https://www.mext.go.jp/content/20210128-mxt_chousa01-000011635_01.pdf)に従います。

- 文部科学省ウェブサイトのコンテンツは[公共データ利用規約（第1.0版）](https://www.digital.go.jp/resources/open_data/public_data_license_v1.0)に準拠した利用条件で提供されています（[利用規約](https://www.mext.go.jp/b_menu/1351168.htm)）
- 使うときは「文部科学省 学校コード（文部科学省）（https://www.mext.go.jp/b_menu/toukei/mext_01087.html）を加工して作成」のように、出典と加工したことを明記してください

## テーブル

| テーブル | 内容 |
| --- | --- |
| `school_codes.schools` | 1 行が 1 学校コード。廃止した学校も含みます |

- 学校コードは 13 桁で、学校種（2 桁）・都道府県番号（2 桁）・設置区分（1 桁）・学校番号（7 桁）・検査数字（1 桁）からなります
- 学校種・都道府県・設置区分が変わると新しい学校コードになり、元の行の `successor_school_codes` に移行後のコードが入ります

## 使い方

都道府県別・学校種別の現存する学校数:

```sql
SELECT prefecture_code, school_type_name, count(*) AS schools
FROM mext.school_codes.schools
WHERE is_active
GROUP BY ALL
ORDER BY ALL;
```

学校コードから廃止日と移行先の一覧を取得します。Python の queria パッケージを使う例です。

```python
import queria

with queria.connect() as conn:
    rows = conn.sql("""
        SELECT school_code, name, valid_to, successor_school_codes
        FROM mext.school_codes.schools
        WHERE school_code = 'B101222900050'
    """).fetchall()
```

該当なしは 0 行です。2026 年 5 月 1 日の確定版では、このコードで 1 行が返り、移行先は 2 校です。移行先ごとに名前と廃止日も確認するには、次の SQL を使います。左外部結合により、移行先の指定がない場合や指定先が一覧にない場合も元の学校を残します。

```sql
SELECT s.school_code, s.name, s.valid_to, u.code AS successor_code,
       t.name AS successor_name, t.is_active AS successor_active, t.valid_to AS successor_valid_to
FROM mext.school_codes.schools AS s
LEFT JOIN LATERAL unnest(s.successor_school_codes) AS u(code) ON true
LEFT JOIN mext.school_codes.schools AS t ON t.school_code = u.code
WHERE s.school_code = 'B101222900050'
ORDER BY u.code;
```

移行先が複数ある場合はすべての候補を確認してください。移行先が自校と同じ場合や、廃止日がない学校にも移行先が指定されている場合があります。移行先の有無だけで廃止を判断したり、先頭のコードに自動で置き換えたりしないでください。

## 収録範囲の注意

- 一覧の基準日は毎年 5 月 1 日です（`as_of_date`）。5 月の時点では暫定版で（`is_final` が false）、12 月ごろに確定版に置き換わります
- 学校名・所在地・郵便番号は、文部科学省が都道府県などに確認して記載した値で、変更や誤りが含まれることがあります
- 郵便番号が 7 桁の数字でない行は、全角の数字を半角にしたうえで、なお 7 桁にならないものを NULL にしています
- 移行後の学校コードのうち、一覧に無いコードを指すものが少数あります

## 計画・通知等（plans）

[行政事業レビュー見える化サイト](https://rssystem.go.jp)のレビューシート（政策・施策、法令等、2024 年度から）が「関係する計画・通知等」に挙げる URL のうち、文部科学省のサイト（www.mext.go.jp）の PDF を取得し、ページごとの本文にしています。

| テーブル | 内容 |
| --- | --- |
| `plans.documents` | 1 行が 1 つの計画・通知等の PDF の URL。名前・sha256・ページ数・取得日時 |
| `plans.pages` | 1 行が 1 ページ。PDF から取り出して NFKC で正規化した本文 |

- 文字コードの対応表が無いフォントの文字は、Adobe-Japan1 の CID とみなして文字に戻しています（`cid_repaired_chars`）
- ほかのサイトの文書と HTML のページは入っていません。シートの URL のうち、取得できなかったもの（リンク切れなど）と開けない PDF も入っていません
- 全文検索の索引は持っていません。`plans.pages` の `text` を検索してください
- 取得と Parquet 化は dataset-shared の `review_plans.py` で行います。PDF は 1 秒に 1 回の頻度で取得します

## ライセンス

このリポジトリのコードのライセンスは [MIT](LICENSE.md) です。データには適用されません。データの利用条件は、出典の説明を確認してください。
