# MusicXMLを同期解析する（analyse_music）

## Complexity と Surprise の個別指定

analyse_music.profile_recency は省略可能な数値 0..1。指定時のみ dimensions[key].profile.global と .streams[id] に曲線を追加する。対象は note / area / vol / chord_range / density / tie。既存の analysis.axes は維持。profile は各時点の観測前の履歴で評価する。絶対音高と楽譜上の観測値を使うため、生成時の中間 AREA、休符、タイ、分割された声部と一致しない場合がある。

[共通の計算方法](../domains/metrics.md)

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
