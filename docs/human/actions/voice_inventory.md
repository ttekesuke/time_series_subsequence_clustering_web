# 歌声トークンの実測値を表示する（voice_inventory）

`POST /api/web/time_series/voice_inventory`

直下の id。省略時は ja_voicevox_all。

1. IDを英数字・ハイフン・アンダースコアに制限する。
2. config/voice_inventories から同名JSONを読み、内部IDと照合する。

**受け取るもの**　id、modelId、featureVersion、source、dimensions と tokens[]。各要素に id、text、phones、embedding。

**境界条件**　読込・ID不一致は通常例外。声の生成が有効かを調べる分岐はこのルートにない。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [frontend/src/components/dialog/VoiceEmbeddingDialog.vue](../../../frontend/src/components/dialog/VoiceEmbeddingDialog.vue)

[voice](../domains/voice.md) · [AI向け](../../ai/actions/voice_inventory.md) · [目次](../README.md)
