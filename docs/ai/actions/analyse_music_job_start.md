# 解析を受け付ける（analyse_music_job_start）

[同期解析](analyse_music.md) と同様、実測値が必要なら開始時に `analyse_music.profile_recency` を指定する。受付時はジョブ情報だけが返る。完了後に [結果取得](analyse_music_job_result.md) で実測値を読む。

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/analyse_music_job_start` |
| 実装 | `TimeSeriesController.analyse_music_job_start` |
| 入力 | analyse_music 配下の同期解析と同じ入力。 |
| 出力 | jobId、status、phase、進捗・時間などの公開メタデータ。 |
| 分岐・失敗 | 同時実行上限は既定1。超過は422 too_many_jobs。受付後のXMLエラーはジョブのfailedに記録。 |

## 実行順

1. ロック下でqueued/running数を確認してUUIDを採番し、queuedのmetadata.jsonを保存する。
2. 要求のコピーで非同期タスクを起動、解析と結果の書き出しを進める。

## 要求の形

例中のXML本文は省略している。

```json
{
  "analyse_music": {
    "source_type": "upload",
    "filename": "excerpt.musicxml",
    "profile_recency": 0.75,
    "musicxml_text": "<score-partwise>…</score-partwise>",
    "compact_cluster_view": true
  }
}
```

## 関連する回帰仕様

[analyse_music_jobs.jl](../../../test/analyse_music_jobs.jl) のテストセット例。

- MusicAnalyse job result matches synchronous result
- MusicAnalyse queued job can be cancelled cooperatively
- MusicAnalyse running job can be cancelled cooperatively

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/analyse_music_jobs.jl#L288)。本体中で参照する関数（初出順の抜粋）

[_create_analyse_music_job!](../../../src/controllers/time_series/analyse_music_jobs.jl#L242)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[jobs](../domains/jobs.md) · [人間向け](../../human/actions/analyse_music_job_start.md) · [目次](../README.md)
