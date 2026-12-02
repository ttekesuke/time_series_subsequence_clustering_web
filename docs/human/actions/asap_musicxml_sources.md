# 解析可能なASAP楽譜を列挙する（asap_musicxml_sources）

`POST /api/web/time_series/asap_musicxml_sources`

空のJSONで取得できる。

1. ASAP_DATASET_DIR と既定ディレクトリからmetadata.csvを探す。
2. ローカルに無ければ固定のGitHub raw URLからCSVを取得してパースする。

**受け取るもの**　sources[] に composer、title、folder、xml_score。選択値を解析リクエストに渡す。

**境界条件**　外部取得失敗などのMusicAnalysis.RequestErrorは422に変換する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_source.jl](../../../src/controllers/time_series/analyse_music_source.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[musicxml](../domains/musicxml.md) · [AI向け](../../ai/actions/asap_musicxml_sources.md) · [目次](../README.md)
