# MusicXMLを同期解析する（analyse_music）

## Complexity と Surprise

全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。 target_engine.jl の c4 で採点し、反復区間の集計は候補間で共有しない。

music_profiles は声部別と全体の profile_series に dimension を渡す。combined は Z。音高とタイの全体値は従来の集約値、他は安定した声部スロットで符号化した行を使う。

analyse_music.profile_recency を0〜1で指定すると music_profiles が各時点の確定済み入力だけを使って profile.global と profile.streams を作る。merge_threshold_ratio も渡す。生成目標や仮評価を読み込まない。

## 従来の処理と共通仕様

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/analyse_music` |
| 実装 | `TimeSeriesController.analyse_music` |
| 入力 | analyse_music.source_type は upload または asap。前者は musicxml_text、後者は composer・folder・xml_score を使う。 |
| 出力 | metadata、timing、streams、pianoRoll、dimensionOrder、dimensions、streamCountSeries、soundingNoteCountSeries、processingTime。 |
| 分岐・失敗 | 圧縮.mxlは対象外。入力・格子のRequestErrorは422。画面の通常操作は非同期ジョブを経由する。 |

## 実行順

1. 入力元を解決しXML本文を揃える。
2. analyse_music_payload で正確な時間格子を作り、音・強弱・速度と声部別指標を抽出する。
3. 経過秒を付け同じHTTP要求で返す。

## 要求の形

例中のXML本文は省略している。

```json
{
  "analyse_music": {
    "source_type": "upload",
    "filename": "excerpt.musicxml",
    "musicxml_text": "<score-partwise>…</score-partwise>",
    "compact_cluster_view": true
  }
}
```

## 関連する回帰仕様

[analyse_music.jl](../../../test/analyse_music.jl) のテストセット例。

- observed append matches exact committed clusters
- observed calibrator reuses the exact preceding committed metrics
- MusicAnalyse disables occurrence interval work

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/analyse_music_action.jl#L20)。本体中で参照する関数（初出順の抜粋）

[_prepare_analyse_music_params](../../../src/controllers/time_series/analyse_music_source.jl#L81) → [_analyse_music_with_params](../../../src/controllers/time_series/analyse_music_action.jl#L1)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_action.jl](../../../src/controllers/time_series/analyse_music_action.jl)

[musicxml](../domains/musicxml.md) · [人間向け](../../human/actions/analyse_music.md) · [目次](../README.md)
