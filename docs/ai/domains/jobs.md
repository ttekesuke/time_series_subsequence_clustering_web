# 楽譜解析ジョブの状態と保存先

画面をポーリング可能にするため、解析の受付・実行・結果転送を分けている。再起動後に状態を読む経路はあるが、計算の途中から再開するキューは持たない。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 受付・排他 | `_create_analyse_music_job!` | ReentrantLockとプロセス内辞書でqueued/runningを数える。ANALYSE_MUSIC_MAX_CONCURRENT_JOBSの既定は1。UUIDごとにANALYSE_MUSIC_JOB_DIR以下へ保存し、@asyncで実行する。 |
| 処理中 | `_run_analyse_music_job!` | queued→running。入力解決、parsing、extracting、dimension、clustering、finalizingの進捗をメタデータへ反映。cancel_checkがyieldし、単一スレッドでも状態照会を処理できる。 |
| 結果確定 | `_atomic_write_text` | 結果をJSON化し一時ファイルからresult.jsonへ移動、その後completedにする。解析時間とシリアライズ時間、バイト数、観測したRSSを別に記録。失敗・中止では結果を取り除く。 |
| 再起動後 | `_load_persisted_analyse_music_job` | メモリに無く保存済み状態がqueued/runningならinterrupted・process_restartedに変更する。完了結果はディレクトリが残っていれば読み出せる。既定の保存先はtempdir()下である。 |



完了・失敗・取消時はメタデータを保存して実行中辞書から外す。結果は `ANALYSE_MUSIC_JOB_RETENTION_SECONDS`（既定86400秒）まで取得できる。受付・照会時に保存先を最大1分に1回走査し、期限切れを削除する。結果読み込みと期限切れ削除には同じロックを使う。

## 停止要求と保存失敗

MusicAnalyse.vue は受付待ちの cancellationRequested を保持する。_update_analyse_music_job! はロック内で completed への遷移前に cancelRequested を確認する。_run_analyse_music_job! の finally が永続化失敗時も辞書からIDを削除する。

## 実装・検証の参照先

- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)
- [test/analyse_music_jobs.jl](../../../test/analyse_music_jobs.jl)

[analyse_music_job_start](../actions/analyse_music_job_start.md) · [analyse_music_job_status](../actions/analyse_music_job_status.md) · [analyse_music_job_cancel](../actions/analyse_music_job_cancel.md) · [analyse_music_job_result](../actions/analyse_music_job_result.md) · [musicxml](musicxml.md) · [人間向け](../../human/domains/jobs.md) · [目次](../README.md)
