# 演奏イベントから最終WAV、ブラウザ再生まで

音を決めるAPIの応答は演奏データである。ブラウザで再生できるWAVは別のレンダー要求で作る。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 時刻と声部 | `build_score_events_scd` | BPM系列をステップ数に合わせ60/BPMを累積する。空の和音や聞こえない音量を省く際はIDも同時に取り除く。声部IDで前イベントと照合し、和音の音数に応じて振幅を配る。 |
| タイと音色 | `polySynth` | 互換な境界でfull tieなら継続、partial tieなら持続とアクセントを組み合わせる。それ以外は再発音。brightness・noise・harmonicityと包絡のパラメータがシンセ音を制御する。 |
| 書き出し | `Score.recordNRT` | テンプレートにScoreイベントを組み込み、voiceStemはPlayBufで読み、masterOutへ混合する。sclangを期限付きで起動し、終了状態と44バイトを超えるWAVを確認する。 |
| 転送と所有権 | `_RENDER_JOBS` | 一時ディレクトリと完了時刻はプロセス内登録。既定のBase64返却はActionsで使用。画面はfalseを指定してID取得→render_audioでBlob取得→finallyでcleanup。完了ジョブの期限は3600秒で、prune呼出し時に整理する。 |
| 再生カーソルと周波数 | `Fft.vue` | BlobのObject URLをaudio要素に設定。MusicGenerateはaudio.currentTimeを可変拍長のステップに対応させる。FFTはMediaElementSource→AnalyserNode→出力を接続しCanvasを更新する。 |



BPM列の処理と秒への変換は `Config` に共通化されている。長すぎるBPM列は多声生成では先頭、レンダーの末尾合わせを指定した経路では末尾から切り出す。解釈できない文字列はレンダーでは指定された既定テンポで補う。

## 作曲画面での試聴

MusicGenerateDialog は soundCheckRequest で古い応答を除外する。Fft.vue の attach は初期表示と要素変更に共通で、旧イベントと描画予約を解除する。音源ノードは同じコンテキスト内で要素ごとに再利用する。

## 実装・検証の参照先

- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [src/supercollider/render_polyphonic.scd.tpl](../../../src/supercollider/render_polyphonic.scd.tpl)
- [frontend/src/components/audio/Fft.vue](../../../frontend/src/components/audio/Fft.vue)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)
- [test/supercollider_render_cleanup.jl](../../../test/supercollider_render_cleanup.jl)
- [test/tie_rendering.jl](../../../test/tie_rendering.jl)

[render_polyphonic](../actions/render_polyphonic.md) · [render_audio](../actions/render_audio.md) · [cleanup](../actions/cleanup.md) · [voice](voice.md) · [frontend](frontend.md) · [人間向け](../../human/domains/audio.md) · [目次](../README.md)
