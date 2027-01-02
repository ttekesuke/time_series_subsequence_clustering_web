# 解析を受け付ける（analyse_music_job_start）

[同期解析](analyse_music.md) と同様、実測値が必要なら開始時に `analyse_music.profile_recency` を指定する。受付時はジョブ情報だけが返る。完了後に [結果取得](analyse_music_job_result.md) で実測値を読む。

`POST /api/web/time_series/analyse_music_job_start`

analyse_music 配下の同期解析と同じ入力。

1. ロック下でqueued/running数を確認してUUIDを採番し、queuedのmetadata.jsonを保存する。
2. 要求のコピーで非同期タスクを起動、解析と結果の書き出しを進める。

**受け取るもの**　jobId、status、phase、進捗・時間などの公開メタデータ。

**境界条件**　同時実行上限は既定1。超過は422 too_many_jobs。受付後のXMLエラーはジョブのfailedに記録。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [AI向け](../../ai/actions/analyse_music_job_start.md) · [目次](../README.md)
