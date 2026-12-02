# 楽器音と歌声の信号処理

レンダラーのイベント列は「いつ、どの音を、どんな音色で出すか」を指定する。実際の波形・音色・マスター出力はSuperColliderテンプレート内の三つのSynthDefで決まる。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 楽器の音源 | `polySynth` | 基本波と4本の正弦波成分を混ぜる。harmonicityで倍音比、brightnessで上音振幅とフィルタを変え、低域補強とnoise量に応じた白色雑音を加える。包絡と振幅を掛け、ステレオのバス16へ送る。 |
| 音の形とタイ | `build_score_events_scd` | 包絡はattack、decay、sustainReleaseから時間配分を計算する。レンダー時のタイの閾値はpartialが0.25、fullが0.75。持続可能な前音があるときに適用する。 |
| 歌声の音色 | `voiceStem` | モノラルstemをPlayBufで再生。ピッチシフト・フィルタ・非調和成分・原音レベルに追従するノイズを適用し、音量変化を平滑化して同じバスへ送る。 |
| 最終出力 | `masterOut` | バス16の2チャンネルにLeakDC、CompanderD、Limiterを通しゲインを掛ける。Score.recordNRTが末尾余白込みの時間をint16 WAVに書く。 |



## 実装・検証の参照先

- [src/supercollider/render_polyphonic.scd.tpl](../../../src/supercollider/render_polyphonic.scd.tpl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [src/config.jl](../../../src/config.jl)
- [test/tie_rendering.jl](../../../test/tie_rendering.jl)

[audio](audio.md) · [voice](voice.md) · [人間向け](../../human/domains/synthesis.md) · [目次](../README.md)
