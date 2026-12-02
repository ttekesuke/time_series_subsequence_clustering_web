# 楽譜を解析用の時間格子に変換する

楽譜は実時間の波形ではなく、拍を基準とするイベントの集まりとして読む。MusicAnalyseでは音高を詳しくクラスタ化し、他の音楽的な次元には各時点の観測値を返す。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 入力とパース | `MusicXmlEvents / ParsedScore` | uploadはXML本文、ASAPはmetadataの参照から本文を解決する。divisions・backup・forward・chordを解釈し、音の開始／終了、強弱、wedge、テンポを四分音符単位の有理数で保持する。 |
| 時間軸 | `rhythm_denominator` | イベント境界と終端の分母の最小公倍数を採る。分母60、XML 10,000,000バイト、200,000ステップが上限。格子に収まらない楽譜はエラーになる。テンポ区間を積分してSTM用の開始秒を得る。 |
| 声部の整理 | `_analysis_stream_lanes` | part・staffごとに元のvoiceを音数の多い順に見る。発音区間が重ならないvoiceは同じlaneを共有できる。応答のsourceVoicesから元の声部をたどれる。 |
| 演奏の値 | `analyse_music_payload` | 発音区間を終端排他で展開し、休符では音量0。新規発音と持続を区別しtieを0/0.5/1にする。音の中央値からNOTEとAREA、実音からchord_rangeとdensityを得る。強弱の既定は0.65、テンポは120。 |
| 次元別の結果 | `_analyse_manager` | noteは声部別および全体の中央値列をabsoluteまたはintervalで解析する。valuesには表示用音高を残し、analysisにaxes/raw、compressedClustersに位置を返す。area・vol・chord_range・density・tie・dissonance・stream_countはvaluesを返す分岐。全次元にclustersがあると仮定しない。 |



## 実装・検証の参照先

- [src/music/music_analysis.jl](../../../src/music/music_analysis.jl)
- [src/music/musicxml_events.jl](../../../src/music/musicxml_events.jl)
- [src/controllers/time_series/analyse_music_action.jl](../../../src/controllers/time_series/analyse_music_action.jl)
- [src/controllers/time_series/analyse_music_jobs.jl](../../../src/controllers/time_series/analyse_music_jobs.jl)
- [src/controllers/time_series/analyse_music_source.jl](../../../src/controllers/time_series/analyse_music_source.jl)
- [test/analyse_music.jl](../../../test/analyse_music.jl)
- [test/musicxml_seed_contract.jl](../../../test/musicxml_seed_contract.jl)

[asap_musicxml_sources](../actions/asap_musicxml_sources.md) · [analyse_music](../actions/analyse_music.md) · [jobs](jobs.md) · [stm](stm.md) · [clustersroll](clustersroll.md) · [人間向け](../../human/domains/musicxml.md) · [目次](../README.md)
