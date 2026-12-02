# 完成したWAVを取得する（render_audio）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/supercolliders/render_audio` |
| 実装 | `SupercollidersController.render_audio` |
| 入力 | 直下の render_job_id。 |
| 出力 | 200 audio/wav、no-store。ブラウザはBlobとして再生・保存できる。 |
| 分岐・失敗 | 未完了・削除済み・不明IDは404 JSON。同じプロセスが所有するジョブが必要。 |

## 実行順

1. 登録済みの完了ジョブからWAVを解決する。
2. ファイルを読み、長さとサーバーのピークRSSをヘッダに付ける。

## 要求の形

IDは実際の受付応答の値に置き換える。

```json
{
  "render_job_id": "<render_job_id>"
}
```

## 関連する回帰仕様

[supercollider_render_cleanup.jl](../../../test/supercollider_render_cleanup.jl) のテストセット例。

- VOICEVOX render metrics aggregate without audio duplication
- SuperCollider cleanup is limited to its render job

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/supercolliders_controller.jl#L874)。本体中で参照する関数（初出順の抜粋）

[_render_audio_response](../../../src/controllers/supercolliders_controller.jl#L532)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [人間向け](../../human/actions/render_audio.md) · [目次](../README.md)
