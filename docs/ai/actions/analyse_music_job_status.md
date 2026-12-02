# 解析の進捗を読む（analyse_music_job_status）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/analyse_music_job_status` |
| 実装 | `TimeSeriesController.analyse_music_job_status` |
| 入力 | analyse_music_job.job_id または直下の job_id。入れ子が優先。 |
| 出力 | status、phase、label、processed、total、percent、errorCode・計測値など。 |
| 分岐・失敗 | 未知のIDはjob_not_found。不正なUUIDはinvalid_job_id。percentは処理フェーズ単位で変わる。 |

## 実行順

1. UUIDを検証してプロセス内の辞書をロック下で参照する。
2. 辞書に無い場合は保存済みmetadata.jsonを読み、置き去りのqueued/runningをinterruptedとして保存する。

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

[入口の定義](../../../src/controllers/time_series/analyse_music_jobs.jl#L294)。本体中で参照する関数（初出順の抜粋）

[_analyse_music_job_status](../../../src/controllers/time_series/analyse_music_jobs.jl#L153) → [_analyse_music_job_request_id](../../../src/controllers/time_series/analyse_music_jobs.jl#L281)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [人間向け](../../human/actions/analyse_music_job_status.md) · [目次](../README.md)
