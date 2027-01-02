# 生成をGitHub Actionsに渡す（dispatch_generate_polyphonic）

[多声生成の入力と実測値](generate_polyphonic.md) を参照。単系列の prediction_method は使わない。受付応答に profileComparison は含まれない。生成結果は実行完了後の成果物で確認する。

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/dispatch_generate_polyphonic` |
| 実装 | `TimeSeriesController.dispatch_generate_polyphonic` |
| 入力 | ローカル生成と同じ generate_polyphonic。任意の job_id を生成入力に保持する。dispatchごとに新しい request_id を発行する。 |
| 出力 | ok、request_id、run_html_url、workflow_page_url、入力サイズなど。楽曲はrunのartifactに出る。 |
| 分岐・失敗 | 圧縮後も上限超過なら送信前にok=false。一致するrunを確認できなければworkflowページを返す。 |

## 実行順

1. 歌声無効時の関連設定を外して検証し、job_idを補う。
2. JSONをgzip後Base64化し、request_id・params_b64をworkflow_dispatchに送る。
3. run URLが直接得られない場合はref・イベント・作成時刻を絞り、runのdisplay_titleを `polyphonic-<request_id>` と照合する。最大8回照会する。

## 要求の形

[3ステップ分の入力例](../../../config/warmup_generate_polyphonic.json) の最上位キー `generate_polyphonic` を保って送る。クラスタ生成する次元には Complexity と Surprise の両方を指定する。[入力規則と比較結果](generate_polyphonic.md) は直接生成と共通。

## 関連する回帰仕様

[github_dispatch_payload.jl](../../../test/github_dispatch_payload.jl) のテストセット例。

- GitHub workflow dispatch payload compression

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/github_dispatch.jl#L66)。本体中で参照する関数（初出順の抜粋）

[voicevox_enabled](../../../src/config.jl#L183) → [_validate_generate_polyphonic_request!](../../../src/controllers/time_series/generate_polyphonic_validation.jl#L126) → [_env_required](../../../src/controllers/time_series/github_dispatch.jl#L4) → [_gzip_base64encode](../../../src/controllers/time_series/github_dispatch.jl#L43) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770) → [_github_dispatch_workflow!](../../../src/controllers/time_series/github_dispatch.jl#L25) → [_github_list_workflow_runs](../../../src/controllers/time_series/github_dispatch.jl#L34) → [_find_new_run_after](../../../src/controllers/time_series/github_dispatch.jl#L48)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/github_dispatch.jl](../../../src/controllers/time_series/github_dispatch.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)

[actions](../domains/actions.md) · [人間向け](../../human/actions/dispatch_generate_polyphonic.md) · [目次](../README.md)
