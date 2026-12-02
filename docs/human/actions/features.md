# 画面に公開する機能を決める（features）

`GET /api/features`

引数なし。Mainと生成ダイアログが起動時に利用する。

1. CLUSTERING_QUERY_ENABLEDを小文字化し真値の集合と照合する。
2. Config.voicevox_enabled()を読む。

**受け取るもの**　clustering_query と voicevox の真偽値。

**境界条件**　検索フラグの既定はfalse。query_dbハンドラ自身に同じアクセス制御はない。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [frontend/src/components/dialog/MusicGenerateDialog.vue](../../../frontend/src/components/dialog/MusicGenerateDialog.vue)
- [frontend/src/components/main/Main.vue](../../../frontend/src/components/main/Main.vue)

[frontend](../domains/frontend.md) · [AI向け](../../ai/actions/features.md) · [目次](../README.md)
