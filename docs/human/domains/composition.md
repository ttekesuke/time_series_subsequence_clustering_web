# 初期コンテキストから多声曲を作る

## Complexity と Surprise

パラメータ保存時にクラスタ生成する項目の Surprise も保存する。過去の画面用ファイルを読み込むと未設定の Surprise は0で初期化される。実行前に確認する。直接入力と固定値は従来どおり。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

## 従来の処理と共通仕様

入力は初期の演奏と、今後の各ステップで達成したい制御値。出力はそのまま再生できる音符・音色の列で、初期区間も含む。

### 契約の入口

stream_countsの長さと値、初期行の形、音数、有限数、設定上限を検査する。画面とサーバーはpolyphonic_dimensions.jsonを共有する。UIの固定値選択とサーバー単体の既定値には別のフィールドがある。

### 初期履歴

音高・音量・音色等の履歴から次元別に全体用と各声部用のmanagerを作る。初期歌詞はvoice managerへ、初期の和音と実時間の開始秒はSTMへ入る。

### 声部と値の選択

volume側で増減を計画し、同じactive_ids順を各次元に適用。通常の次元では値域と固定値設定を反映し、可変なら声部別とglobalの複雑度・一致度などを用いて貪欲に選ぶ。

### 音域から実音へ

AREAの4半音帯の下端候補を絞り、声部の優先順に決定する。chord_rangeで音域、densityで音数を決め、候補音を1音ずつ加える。先に選んだ声部も含むSTMの粗さとNOTEの目標を評価する。

### 異なる履歴を更新する

AREAには選んだ帯の下端、NOTEには実際の音から得たアンカー、STMには発音する音と振幅を入れる。AREAの次の基準を和音の結果で上書きすると、音域移動の制御が変わる。

### ステップの確定

共有できる履歴行・inventoryを再利用し、変更するmanagerをステップ単位で分離する。途中失敗時はmanager、STM、ID軸、歌声状態、出力の各配列を直前まで戻す。

### 描画・レンダーへの分岐

結果は次元→globalまたはstreams[id]→span表。compactのときtimelineを省く。voice_tokenの従来timelineは歌声有効かつ非compactで追加される。レンダーへはtimeSeriesと同順のstreamIdsとvoicePlanを渡す。


1声分の11項目は順に **絶対MIDI音の配列、音量、brightness、noise、harmonicity、attack、decay_sustain、release、chord_range、density、tie**。たとえば `[[60],0.5,0.5,0.5,0.5,0.5,0.5,0.5,0,1,0]` は1声分で、さらに声部の配列とステップの配列で包む。BPMは行の外に持ち、1ステップの秒数を `60/BPM` で求める。


## 選択の境界条件

候補評価の上限は次元評価と音符評価で別々に数える。歌声担当の音域はMIDI 57〜76。AREAと歌声音域が交差しない場合は歌声側の全域を候補に戻す。タイは同じIDの前後で音集合、音量、保持する音色がそろう境界だけを対象にし、releaseは末尾で更新できる。

## 実装・検証の参照先

- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [src/controllers/time_series/generate_polyphonic_validation.jl](../../../src/controllers/time_series/generate_polyphonic_validation.jl)
- [config/polyphonic_dimensions.json](../../../config/polyphonic_dimensions.json)
- [frontend/src/composables/initialContext.ts](../../../frontend/src/composables/initialContext.ts)
- [test/polyphonic_generation_paths.jl](../../../test/polyphonic_generation_paths.jl)
- [test/generate_polyphonic_validation.jl](../../../test/generate_polyphonic_validation.jl)

[generate_polyphonic](../actions/generate_polyphonic.md) · [streams](streams.md) · [stm](stm.md) · [voice](voice.md) · [audio](audio.md) · [AI向け](../../ai/domains/composition.md) · [目次](../README.md)
