# Dissonanceと短期記憶（STM）

同じ和音でも、直前まで何が鳴っていたかで候補の評価が変わる。生成側は比較中に記憶を書き換えず、選び終えた和音だけを履歴に加える。

### 現在の和音

MIDI音をC4基準の12音級へ折り畳む。音量を構成音に分け、各音の整数倍音にamp_profileのべきで振幅を付ける。構成音2個未満の現在粗さは0。

### 周波数対の粗さ

低い方の周波数に応じた係数を周波数差に掛け、二つの指数減衰の差×振幅積を周波数対ごとに合計する。音級正規化は評価用で、レンダーするMIDIの高さは保存する。

### 過去の干渉

過去イベントごとに、混合した和音の粗さから現在と過去単独の粗さを引く。差にmemory_weight×exp(−経過秒/memory_span)を掛けて加算。未来のイベントと重みがprune_threshold未満のものを除く。

### 試聴と採用

evaluateは現在粗さ＋干渉を返す。commit!は同じ値を計算後に古い記憶を取り除き、onset、音級、振幅、現在粗さをコピーして保存する。単音でも過去音との干渉はあり得る。

### 高速経路

Sethares、1〜32倍音、正規化音域なら単位振幅での周波数対の表を倍音数別に共有する。範囲外の直接呼出し等は元の計算へ。採点側ではroughness/(roughness+scale)で目標と照合する。



## 既定値で一拍分の重みを読む

既定は8倍音、振幅係数0.88、memory_spanは1.5秒。過去の和音から1.5秒後なら、その和音との干渉に掛かる時間重みは約0.368になる。テンポが変わると同じステップ数でも干渉の残り方が変わる。

## 実装・検証の参照先

- [src/polyphonic/dissonance.jl](../../../src/polyphonic/dissonance.jl)
- [src/polyphonic/dissonance_models.jl](../../../src/polyphonic/dissonance_models.jl)
- [src/polyphonic/dissonance_stm_manager.jl](../../../src/polyphonic/dissonance_stm_manager.jl)
- [src/polyphonic/dissonance_tuning.jl](../../../src/polyphonic/dissonance_tuning.jl)
- [src/controllers/time_series/generation_scoring.jl](../../../src/controllers/time_series/generation_scoring.jl)
- [test/dissonance_stm_kernel.jl](../../../test/dissonance_stm_kernel.jl)
- [scripts/benchmark_dissonance_stm.jl](../../../scripts/benchmark_dissonance_stm.jl)

[composition](composition.md) · [musicxml](musicxml.md) · [AI向け](../../ai/domains/stm.md) · [目次](../README.md)
