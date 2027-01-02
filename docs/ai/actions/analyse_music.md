# MusicXMLを同期解析する（analyse_music）

## 実測値を取得する

画面では Recency の初期値は0。API では `analyse_music.profile_recency` に0〜1の数値を渡す。省略または null なら profile は付かない。ClusteringGenerate の Memory と同じ向きで比較する場合は 1 − Memory を指定する。

[音楽生成](generate_polyphonic.md) と共通の [Z](../domains/metrics.md) で、入力済みの楽譜を順に採点する。予測を外す位置の指定や候補の変奏は行わない。音高、音域、音量、和音幅、密度、タイの6項目が対象。たとえば `dimensions.vol.profile.global.combined` は音量の全体 Complexity。`global.surprise` は的中0、外れ1、予測不能は null。声部別の結果は同じ profile の `streams` で声部IDを指定して読む。

`MusicAnalysis.analyse_music_payload` は数値の範囲外・真偽値・文字列を invalid_profile_recency として拒否する。`music_profiles` は note と tie の全体値に集約列を使い、他は声部の位置を保持する。profile_series は追加前に予測し、追加後に combined を採点する。compact_cluster_view でも profile は残る。

## 入出力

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
    "profile_recency": 0.75,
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
