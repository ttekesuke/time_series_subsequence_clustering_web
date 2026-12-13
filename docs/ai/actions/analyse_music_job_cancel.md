# 解析の中止を要求する（analyse_music_job_cancel）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/analyse_music_job_cancel` |
| 実装 | `TimeSeriesController.analyse_music_job_cancel` |
| 入力 | analyse_music_job.job_id または直下の job_id。入れ子が優先。 |
| 出力 | 更新したメタデータ。終了済みなら現在の状態をそのまま返す。 |
| 分岐・失敗 | 受付時点で計算停止が完了するとは限らない。タスクが中止を処理すると結果を取り除きcancelledになる。 |

## 実行順

1. 現在の状態を読む。
2. 稼働中ならcancelRequested=true、phase=cancellingを保存する。解析側がyieldを伴うチェックで検知し終了する。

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

[入口の定義](../../../src/controllers/time_series/analyse_music_jobs.jl#L298)。本体中で参照する関数（初出順の抜粋）

[_analyse_music_job_request_id](../../../src/controllers/time_series/analyse_music_jobs.jl#L281) → [_analyse_music_job_status](../../../src/controllers/time_series/analyse_music_jobs.jl#L153) → [_update_analyse_music_job!](../../../src/controllers/time_series/analyse_music_jobs.jl#L94)

_update_analyse_music_job! は completed の反映直前にロック下で cancelRequested を再確認し、受理済みなら AnalysisCancelled を送出する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [人間向け](../../human/actions/analyse_music_job_cancel.md) · [目次](../README.md)
