# 画面に公開する機能を決める（features）

| 項目 | 契約 |
|---|---|
| HTTP | `GET /api/features` |
| 実装 | `routes.jl のハンドラ` |
| 入力 | 引数なし。Mainと生成ダイアログが起動時に利用する。 |
| 出力 | clustering_query と voicevox の真偽値。 |
| 分岐・失敗 | 検索フラグの既定はfalse。query_dbハンドラ自身に同じアクセス制御はない。 |

## 実行順

1. CLUSTERING_QUERY_ENABLEDを小文字化し真値の集合と照合する。
2. Config.voicevox_enabled()を読む。

## ソース上の入口と呼び出し先

[入口の定義](../../../routes.jl#L66)。本体中で参照する関数（初出順の抜粋）

[voicevox_enabled](../../../src/config.jl#L183)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [frontend/src/components/dialog/MusicGenerateDialog.vue](../../../frontend/src/components/dialog/MusicGenerateDialog.vue)
- [frontend/src/components/main/Main.vue](../../../frontend/src/components/main/Main.vue)

[frontend](../domains/frontend.md) · [人間向け](../../human/actions/features.md) · [目次](../README.md)
