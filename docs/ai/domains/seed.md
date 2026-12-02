# ASAPから検索対象のフレーズを作る

楽譜解析用の等間隔グリッドと、検索DBの点列は異なる時間表現を使う。持続する和音を一つ入れたとき、前者には複数の発音中ステップができ、後者では同じ開始tickを一つの音に集約する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 共有パーサ | `MusicXmlEvents` | MusicXMLのpart・staff・voice、開始／終了拍、measure番号と開始拍を得る。seedではtickへ変換し、系列化の前に同時開始音を最高音にまとめる。 |
| フレーズ分割 | `split_phrase_events` | 平均小節長と設定した小節数から休止の閾値を求める。前音の終了からのgapが閾値以上、または最大小節数に達したら新フレーズ。get_note_positions系の簡易分割とは実装が違う。 |
| DBの1点 | `materialize_phrase_points` | 音イベントごとに1点を作り、point_indexはフレーズ内の0始まり。measure、measure_tick、score_tickを残す。line_for_pointは音高と位置・unit_ticksをfield、series_id、楽曲情報、part/staff/voice、phrase_indexをtagにする。音量fieldはこの書込みには含まれない。 |
| 書込と譜例復元 | `flush_lines!` | 点をline protocolにまとめ、設定に従って書込量を制御して送る。検索で返したseries_idをget_xmlが受け、InfluxQLで小節・tick・点番号を時系列順に読み戻す。 |



## 実装・検証の参照先

- [scripts/seed_influx.jl](../../../scripts/seed_influx.jl)
- [src/music/musicxml_events.jl](../../../src/music/musicxml_events.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)
- [test/musicxml_seed_contract.jl](../../../test/musicxml_seed_contract.jl)

[search](search.md) · [score-display](score-display.md) · [musicxml](musicxml.md) · [人間向け](../../human/domains/seed.md) · [目次](../README.md)
