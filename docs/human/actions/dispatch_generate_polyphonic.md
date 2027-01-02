# 生成をGitHub Actionsに渡す（dispatch_generate_polyphonic）

[多声生成の入力と実測値](generate_polyphonic.md) を参照。単系列の prediction_method は使わない。受付応答に profileComparison は含まれない。生成結果は実行完了後の成果物で確認する。

`POST /api/web/time_series/dispatch_generate_polyphonic`

[入力例](../../../config/warmup_generate_polyphonic.json) はローカル生成と共通。任意の job_id を生成入力に保持する。dispatchごとに新しい request_id を発行する。

1. 歌声無効時の関連設定を外して検証し、job_idを補う。
2. JSONをgzip後Base64化し、request_id・params_b64をworkflow_dispatchに送る。
3. run URLが直接得られない場合はref・イベント・作成時刻を絞り、runのdisplay_titleを `polyphonic-<request_id>` と照合する。最大8回照会する。

**受け取るもの**　ok、request_id、run_html_url、workflow_page_url、入力サイズなど。楽曲はrunのartifactに出る。

**境界条件**　圧縮後も上限超過なら送信前にok=false。一致するrunを確認できなければworkflowページを返す。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/github_dispatch.jl](../../../src/controllers/time_series/github_dispatch.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)

[actions](../domains/actions.md) · [AI向け](../../ai/actions/dispatch_generate_polyphonic.md) · [目次](../README.md)
