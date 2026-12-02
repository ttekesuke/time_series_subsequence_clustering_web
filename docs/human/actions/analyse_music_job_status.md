# 解析の進捗を読む（analyse_music_job_status）

`POST /api/web/time_series/analyse_music_job_status`

analyse_music_job.job_id または直下の job_id。入れ子が優先。

1. UUIDを検証してプロセス内の辞書をロック下で参照する。
2. 辞書に無い場合は保存済みmetadata.jsonを読み、置き去りのqueued/runningをinterruptedとして保存する。

**受け取るもの**　status、phase、label、processed、total、percent、errorCode・計測値など。

**境界条件**　未知のIDはjob_not_found。不正なUUIDはinvalid_job_id。percentは処理フェーズ単位で変わる。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [AI向け](../../ai/actions/analyse_music_job_status.md) · [目次](../README.md)
