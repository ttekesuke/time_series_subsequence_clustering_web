# 歌詞トークン、音響埋め込み、VOICEVOX

## Complexity と Surprise の個別指定

音声機能を使う場合は voice_token にも Surprise を設定できる。歌詞を継続しなければならない場合は継続を優先する。

[共通の計算方法](../domains/metrics.md)

## 従来の処理と共通仕様

歌詞を決める段階と、決めた歌詞を音にする段階は別々に動く。生成済みJSONのvoicePlanが両者の受け渡しになる。

### 語彙を計測

トークン一覧、VOICEVOXの実測WAV、生成スクリプトからinventoryを構成する。同梱のja_voicevox_allはspeaker-2、12次元。画面にはテキスト・phones・同じembeddingを公開する。

### 音節を決める

初期歌詞を履歴に入れ、声部の増減を反映。各候補embeddingを仮追加し声部複雑度の目標距離を第一に選ぶ。同点では全体目標、他声部との一致度、前トークンからの距離を使う。採用した声部値と全体の平均を確定する。

### 持続音と担当

前トークンのかなから継続用の母音候補を探す。voicePlanにstreamId、mode、token、text、phones、carrierNote、notes等を記録し、レンダー時の担当声部を特定する。

### 声を音にする

JuliaがIDと拍長を照合し、テキスト・音高・時刻を歌声用の区間にする。Python workerのsingはsing_frame_audio_query→frame_synthesis。talkはaudio_queryと発話合成。WAVを元の時間軸に合わせて切詰め／補填しJuliaへ返す。

### ミックス

声部のWAVを一時stemに保存し、SuperColliderで楽器音と混合。無効時は古いvoicePlanが入力されても通常の楽器でレンダーする。



## 実測WAVから画面の点まで

build_voice_inventory.pyは音量を整えたWAVからMFCCなどの音響特徴を求め、同じトークンのサンプルを中央値でまとめる。全語彙の中央値と四分位範囲で標準化し、SVDで次元を縮め、各軸を0〜1にそろえる。声の分布図は先頭3軸を回転・投影して描く。生成側はinventoryに保存した全次元を使う。

## 声部候補の平均

選択済み声部の特徴量を声部順で一度合計し、各候補を足して平均を求める。強制指定した声部にも直近の履歴を重視する設定を反映する。

## 実装・検証の参照先

- [src/voice/voice_token_generation.jl](../../../src/voice/voice_token_generation.jl)
- [src/voice/voicevox_client.jl](../../../src/voice/voicevox_client.jl)
- [voicevox_worker/worker.py](../../../voicevox_worker/worker.py)
- [scripts/build_voice_inventory.py](../../../scripts/build_voice_inventory.py)
- [scripts/generate_voicevox_inventory.py](../../../scripts/generate_voicevox_inventory.py)
- [config/voice_inventories/ja_voicevox_all.json](../../../config/voice_inventories/ja_voicevox_all.json)
- [test/voice_token_generation.jl](../../../test/voice_token_generation.jl)
- [test/voicevox_client.jl](../../../test/voicevox_client.jl)
- [voicevox_worker/test_worker.py](../../../voicevox_worker/test_worker.py)

[voice_inventory](../actions/voice_inventory.md) · [composition](composition.md) · [audio](audio.md) · [AI向け](../../ai/domains/voice.md) · [目次](../README.md)
