# 歌声トークンの実測値を表示する（voice_inventory）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/voice_inventory` |
| 実装 | `routes.jl のハンドラ` |
| 入力 | 直下の id。省略時は ja_voicevox_all。 |
| 出力 | id、modelId、featureVersion、source、dimensions と tokens[]。各要素に id、text、phones、embedding。 |
| 分岐・失敗 | 読込・ID不一致は通常例外。声の生成が有効かを調べる分岐はこのルートにない。 |

## 実行順

1. IDを英数字・ハイフン・アンダースコアに制限する。
2. config/voice_inventories から同名JSONを読み、内部IDと照合する。

## 要求の形

```json
{
  "id": "ja_voicevox_all"
}
```

## 関連する回帰仕様

[voice_token_generation.jl](../../../test/voice_token_generation.jl) のテストセット例。

- voice token inventory and clustered generation
- full tie forces the previous token vowel

## ソース上の入口と呼び出し先

[入口の定義](../../../routes.jl#L75)。本体中で参照する関数（初出順の抜粋）

[load_inventory](../../../src/voice/voice_token_generation.jl#L32) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [frontend/src/components/dialog/VoiceEmbeddingDialog.vue](../../../frontend/src/components/dialog/VoiceEmbeddingDialog.vue)

[voice](../domains/voice.md) · [人間向け](../../human/actions/voice_inventory.md) · [目次](../README.md)
