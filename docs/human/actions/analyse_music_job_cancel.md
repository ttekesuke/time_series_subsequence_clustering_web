# 解析の中止を要求する（analyse_music_job_cancel）

`POST /api/web/time_series/analyse_music_job_cancel`

analyse_music_job.job_id または直下の job_id。入れ子が優先。

1. 現在の状態を読む。
2. 稼働中ならcancelRequested=true、phase=cancellingを保存する。解析側がyieldを伴うチェックで検知し終了する。

**受け取るもの**　更新したメタデータ。終了済みなら現在の状態をそのまま返す。

**境界条件**　受付時点で計算停止が完了するとは限らない。タスクが中止を処理すると結果を取り除きcancelledになる。

結果ファイルの書き込み中に中止を受け付けた場合も、完了扱いにせず結果を削除する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [AI向け](../../ai/actions/analyse_music_job_cancel.md) · [目次](../README.md)
