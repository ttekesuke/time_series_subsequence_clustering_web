# 解析可能なASAP楽譜を列挙する（asap_musicxml_sources）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/asap_musicxml_sources` |
| 実装 | `TimeSeriesController.asap_musicxml_sources` |
| 入力 | 空のJSONで取得できる。 |
| 出力 | sources[] に composer、title、folder、xml_score。選択値を解析リクエストに渡す。 |
| 分岐・失敗 | 外部取得失敗などのMusicAnalysis.RequestErrorは422に変換する。 |

## 実行順

1. ASAP_DATASET_DIR と既定ディレクトリからmetadata.csvを探す。
2. ローカルに無ければ固定のGitHub raw URLからCSVを取得してパースする。

## 要求の形

```json
{}
```

## 関連する回帰仕様

[analyse_music_source.jl](../../../test/analyse_music_source.jl) のテストセット例。

- MusicAnalyse source preparation

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/analyse_music_source.jl#L59)。本体中で参照する関数（初出順の抜粋）

[_analyse_music_dataset_dir](../../../src/controllers/time_series/analyse_music_source.jl#L45) → [list_asap_sources](../../../src/music/music_analysis.jl#L596) → [_fetch_asap_raw](../../../src/controllers/time_series/analyse_music_source.jl#L20) → [list_asap_sources_from_csv_text](../../../src/music/music_analysis.jl#L568) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_source.jl](../../../src/controllers/time_series/analyse_music_source.jl)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)

[musicxml](../domains/musicxml.md) · [人間向け](../../human/actions/asap_musicxml_sources.md) · [目次](../README.md)
