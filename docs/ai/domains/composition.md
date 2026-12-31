# 初期コンテキストから多声曲を作る

## Complexity と Surprise

MusicGenerateDialog.vue の profileDims は固定値を除外。従来の直接指定 tie_center / tie_spread を保持した場合は tie を除外。クラスタ生成の tie と音声生成が必要な voice_token は有効時のみ含める。旧ファイルの不足欄は画面上で0初期化。API は補完せず拒否する。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

## 従来の処理と共通仕様

入力は初期の演奏と、今後の各ステップで達成したい制御値。出力はそのまま再生できる音符・音色の列で、初期区間も含む。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 契約の入口 | `_validate_generate_polyphonic_request!` | stream_countsの長さと値、初期行の形、音数、有限数、設定上限を検査する。画面とサーバーはpolyphonic_dimensions.jsonを共有する。UIの固定値選択とサーバー単体の既定値には別のフィールドがある。 |
| 初期履歴 | `_setup_dimension_manager!` | 音高・音量・音色等の履歴から次元別に全体用と各声部用のmanagerを作る。初期歌詞はvoice managerへ、初期の和音と実時間の開始秒はSTMへ入る。 |
| 声部と値の選択 | `build_stream_lifecycle_plan` | volume側で増減を計画し、同じactive_ids順を各次元に適用。通常の次元では値域と固定値設定を反映し、可変なら声部別とglobalの複雑度・一致度などを用いて貪欲に選ぶ。 |
| 音域から実音へ | `select_notes_by_single_addition_greedy` | AREAの4半音帯の下端候補を絞り、声部の優先順に決定する。chord_rangeで音域、densityで音数を決め、候補音を1音ずつ加える。先に選んだ声部も含むSTMの粗さとNOTEの目標を評価する。 |
| 異なる履歴を更新する | `commit!` | AREAには選んだ帯の下端、NOTEには実際の音から得たアンカー、STMには発音する音と振幅を入れる。AREAの次の基準を和音の結果で上書きすると、音域移動の制御が変わる。 |
| ステップの確定 | `_stage_generate_polyphonic_step_state` | 共有できる履歴行・inventoryを再利用し、変更するmanagerをステップ単位で分離する。途中失敗時はmanager、STM、ID軸、歌声状態、出力の各配列を直前まで戻す。 |
| 描画・レンダーへの分岐 | `compressedClusterSpans` | 結果は次元→globalまたはstreams[id]→span表。compactのときtimelineを省く。voice_tokenの従来timelineは歌声有効かつ非compactで追加される。レンダーへはtimeSeriesと同順のstreamIdsとvoicePlanを渡す。 |


1声分の11項目は順に **絶対MIDI音の配列、音量、brightness、noise、harmonicity、attack、decay_sustain、release、chord_range、density、tie**。たとえば `[[60],0.5,0.5,0.5,0.5,0.5,0.5,0.5,0,1,0]` は1声分で、さらに声部の配列とステップの配列で包む。BPMは行の外に持ち、1ステップの秒数を `60/BPM` で求める。


## 選択の境界条件

既定の上限は1ステップ16声部、初期256ステップ、初期総音数32,768、dimension_evaluations 100,000、note_evaluations 8,000。正の整数の環境設定で上書き可能。互換タイ判定でvol・brightness・noise・harmonicity・attack・decay_sustainをatol=1e−9で比較し、非適格なら0にする。

## 実装・検証の参照先

- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [src/controllers/time_series/generate_polyphonic_validation.jl](../../../src/controllers/time_series/generate_polyphonic_validation.jl)
- [config/polyphonic_dimensions.json](../../../config/polyphonic_dimensions.json)
- [frontend/src/composables/initialContext.ts](../../../frontend/src/composables/initialContext.ts)
- [test/polyphonic_generation_paths.jl](../../../test/polyphonic_generation_paths.jl)
- [test/generate_polyphonic_validation.jl](../../../test/generate_polyphonic_validation.jl)

[generate_polyphonic](../actions/generate_polyphonic.md) · [streams](streams.md) · [stm](stm.md) · [voice](voice.md) · [audio](audio.md) · [人間向け](../../human/domains/composition.md) · [目次](../README.md)
