# レンダー用の一時領域を片付ける（cleanup）

`DELETE /api/web/supercolliders/cleanup`

cleanup.render_job_id または直下の render_job_id。

1. 期限切れの完了ジョブを整理する。
2. 指定IDが管理下かつ削除可能なら作業ディレクトリを除去する。

**受け取るもの**　ok が削除の成否を表す。

**境界条件**　実行中のジョブは通常削除しない。未登録・再削除はfalse。

## 要求の形

IDは実際の受付応答の値に置き換える。

```json
{
  "cleanup": {
    "render_job_id": "<render_job_id>"
  }
}
```

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [AI向け](../../ai/actions/cleanup.md) · [目次](../README.md)
