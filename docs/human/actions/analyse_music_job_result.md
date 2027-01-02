# 保存済みの解析結果を取得する（analyse_music_job_result）

[開始時](analyse_music_job_start.md) に profile_recency を渡した場合、[同期解析](analyse_music.md) と同じ形式で各次元の profile を読める。保存済みの結果を返すため、採点条件を変更するには新しいジョブを開始する。

`POST /api/web/time_series/analyse_music_job_result`

analyse_music_job.job_id または直下の job_id。入れ子が優先。

1. 状態がcompletedか、result.jsonが存在するかを順に確認する。
2. 保存済みJSONをバイト列で読みHTTP.Responseに載せる。

**受け取るもの**　200 application/json、no-store。X-Analysis-Result-Bytes と X-Analysis-Result-Read-Ms を付ける。

**境界条件**　未完了はjob_not_ready、完了記録だけ残っていればjob_result_missing。いずれも422。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [AI向け](../../ai/actions/analyse_music_job_result.md) · [目次](../README.md)
