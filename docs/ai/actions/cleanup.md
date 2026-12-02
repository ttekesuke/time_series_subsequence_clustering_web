# レンダー用の一時領域を片付ける（cleanup）

| 項目 | 契約 |
|---|---|
| HTTP | `DELETE /api/web/supercolliders/cleanup` |
| 実装 | `SupercollidersController.cleanup` |
| 入力 | cleanup.render_job_id または直下の render_job_id。 |
| 出力 | ok が削除の成否を表す。 |
| 分岐・失敗 | 実行中のジョブは通常削除しない。未登録・再削除はfalse。 |

## 実行順

1. 期限切れの完了ジョブを整理する。
2. 指定IDが管理下かつ削除可能なら作業ディレクトリを除去する。

## 要求の形

IDは実際の受付応答の値に置き換える。

```json
{
  "cleanup": {
    "render_job_id": "<render_job_id>"
  }
}
```

## 関連する回帰仕様

[supercollider_render_cleanup.jl](../../../test/supercollider_render_cleanup.jl) のテストセット例。

- VOICEVOX render metrics aggregate without audio duplication
- SuperCollider cleanup is limited to its render job

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/supercolliders_controller.jl#L872)。本体中で参照する関数（初出順の抜粋）

[_cleanup_render_payload](../../../src/controllers/supercolliders_controller.jl#L864)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [人間向け](../../human/actions/cleanup.md) · [目次](../README.md)
