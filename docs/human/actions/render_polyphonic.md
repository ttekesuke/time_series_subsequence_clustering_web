# 演奏データからWAVを作る（render_polyphonic）

`POST /api/web/supercolliders/render_polyphonic`

直下の time_series、任意の stream_ids、voice_plan、bpm系列、return_audio_base64。

1. 音とIDを対応させて検査し、拍長とイベント時刻を計算する。
2. 歌声があればworkerからWAVを得て、楽器イベントと合わせたScoreをsclangで非実時間レンダーする。
3. 生成ファイルの長さを確認しジョブを完了状態にする。

**受け取るもの**　render_job_id、BPM・拍長・歌声計測値。既定はaudio_dataのdata URI、falseならaudio_bytes。

**境界条件**　失敗やタイムアウトでジョブを消しerror辞書を返す経路がある。呼び手はJSON内のerrorも調べる。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [AI向け](../../ai/actions/render_polyphonic.md) · [目次](../README.md)
