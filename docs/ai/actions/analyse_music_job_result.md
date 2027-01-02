# 保存済みの解析結果を取得する（analyse_music_job_result）

[開始時](analyse_music_job_start.md) に profile_recency を渡した場合、[同期解析](analyse_music.md) と同じ形式で各次元の profile を読める。保存済みの結果を返すため、採点条件を変更するには新しいジョブを開始する。

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/analyse_music_job_result` |
| 実装 | `TimeSeriesController.analyse_music_job_result_response` |
| 入力 | analyse_music_job.job_id または直下の job_id。入れ子が優先。 |
| 出力 | 200 application/json、no-store。X-Analysis-Result-Bytes と X-Analysis-Result-Read-Ms を付ける。 |
| 分岐・失敗 | 未完了はjob_not_ready、完了記録だけ残っていればjob_result_missing。いずれも422。 |

## 実行順

1. 状態がcompletedか、result.jsonが存在するかを順に確認する。
2. 保存済みJSONをバイト列で読みHTTP.Responseに載せる。

## 要求の形

IDは実際の受付応答の値に置き換える。

```json
{
  "job_id": "00000000-0000-4000-8000-000000000001"
}
```

## 関連する回帰仕様

[analyse_music_jobs.jl](../../../test/analyse_music_jobs.jl) のテストセット例。

- MusicAnalyse job result matches synchronous result
- MusicAnalyse queued job can be cancelled cooperatively
- MusicAnalyse running job can be cancelled cooperatively

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/analyse_music_jobs.jl#L306)。本体中で参照する関数（初出順の抜粋）

[_analyse_music_job_request_id](../../../src/controllers/time_series/analyse_music_jobs.jl#L281) → [_analyse_music_job_status](../../../src/controllers/time_series/analyse_music_jobs.jl#L153) → [_analyse_music_job_result_path](../../../src/controllers/time_series/analyse_music_jobs.jl#L41)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [人間向け](../../human/actions/analyse_music_job_result.md) · [目次](../README.md)
