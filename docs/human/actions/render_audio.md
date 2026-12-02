# 完成したWAVを取得する（render_audio）

`POST /api/web/supercolliders/render_audio`

直下の render_job_id。

1. 登録済みの完了ジョブからWAVを解決する。
2. ファイルを読み、長さとサーバーのピークRSSをヘッダに付ける。

**受け取るもの**　200 audio/wav、no-store。ブラウザはBlobとして再生・保存できる。

**境界条件**　未完了・削除済み・不明IDは404 JSON。同じプロセスが所有するジョブが必要。

## 要求の形

IDは実際の受付応答の値に置き換える。

```json
{
  "render_job_id": "<render_job_id>"
}
```

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [AI向け](../../ai/actions/render_audio.md) · [目次](../README.md)
