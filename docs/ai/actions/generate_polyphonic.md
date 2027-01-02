# 複数の声部を一歩ずつ作曲する（generate_polyphonic）

## Night Drive

MusicGenerateDialog.vue の loadNightDrive は nightDrivePreset.ts の生成した設定を applyParamsPayload で読み込み、初期入力タブに戻す。生成の送信は行わない。128 BPM で初期32＋未来352ステップ、4声、歌声0。AREA・VOL・brightness・tie に両指標を設定する。chord_range=0、density=0.2 で各声を単音にし、noise・harmonicity・attack・decay_sustain・release は初期末尾の声部別設定を使う。

## Complexity と Surprise

全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。 target_engine.jl の c4 で採点し、反復区間の集計は候補間で共有しない。

profile_context の key を trial_complexity と予測区間の c4 に渡し、確定後も profile_series の dimension に同じキーを渡す。候補集合・固定値・直接指定項目は変更しない。

generate_polyphonic の有効な各次元に既存の Complexity 3配列と profiles[key] の global、center、span が必要。各配列は stream_counts と同じ長さで数値0〜1。mode は both または省略。AREA は area_global / area_center / area_spread、他は *_global_complexity_target / *_stream_complexity_center / *_stream_complexity_span。generation_policy と validate_profiles を直接生成と Actions 送信の両方で使う。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

## 確定後の比較

[単系列の Mix](generate.md) の変奏処理は使わない。歌声トークンを除くクラスタ生成対象について、確定した演奏データから全体の実測値を再計算する。初期音は履歴として使い、比較表には生成区間だけを載せる。

`profileComparison.vol.combined` は音量の Complexity、`profileComparison.vol.surprise` は予測の正誤。各項目には目標 `target`、実測 `measured`、実測できた件数 `count`、平均絶対誤差 `mae` が入る。Surprise の mae は各音の誤差の平均なので、曲全体で予測を外した割合と目標割合の差とは異なる。

`profile_comparison` は null を除外し、件数0なら mae を null にする。タイは全声部の平均、AREA は確定した音高からバンドを再構築する。voice_token は timeSeries に埋め込みがないため比較対象外。

## 入出力

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/generate_polyphonic` |
| 実装 | `TimeSeriesController.generate_polyphonic` |
| 入力 | generate_polyphonic 配下に initial_context[step][slot][11項目]、stream_counts、次元別目標、BPM系列を渡す。 |
| 出力 | timeSeries、streamIds、voicePlan、streamStrengths、timbreSeries、bpmSeries、stepDurations、compressedClusterSpansなど。 |
| 分岐・失敗 | 検証・評価予算エラーは422。途中例外では当該ステップのmanager・配列を復元して再送出する。 |

## 実行順

1. 検証後、初期音・拍・声部履歴から次元ごとのglobal/stream managerとSTMを構成する。
2. 各ステップで声部の増減、音量・音色、AREA、音集合、タイ、歌詞を決め、採用した履歴を確定する。
3. 確定した行と同順のID、歌声計画、各次元の表示データを組み立てる。

## 要求の形

[送信できる3ステップ分の JSON](../../../config/warmup_generate_polyphonic.json) を参照。次の抜粋は音量の Surprise だけを示す。送信時には対応する Complexity と他の有効な次元の設定も必要になる。

```json
{
  "profiles": {
    "vol": {
      "mode": "both",
      "global": [
        0,
        0,
        0
      ],
      "center": [
        0,
        0,
        0
      ],
      "span": [
        0,
        0,
        0
      ]
    }
  }
}
```

## 関連する回帰仕様

[polyphonic_generation_paths.jl](../../../test/polyphonic_generation_paths.jl) のテストセット例。

- polyphonic generation resource paths

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/polyphonic_generation.jl#L744)。本体中で参照する関数（初出順の抜粋）

[_validate_generate_polyphonic_request!](../../../src/controllers/time_series/generate_polyphonic_validation.jl#L126) → [voicevox_enabled](../../../src/config.jl#L183) → [_normalize_unit_series](../../../src/controllers/time_series/polyphonic_generation.jl#L845) → [_normalize_signed_unit_series](../../../src/controllers/time_series/polyphonic_generation.jl#L864) → [_step_onsets_from_durations](../../../src/controllers/time_series/polyphonic_generation.jl#L79) → [area_band_low_min](../../../src/config.jl#L221) → [area_band_low_max](../../../src/config.jl#L226) → [_canonical_dim_key](../../../src/controllers/time_series/polyphonic_generation.jl#L943) → [_normalize_fixed_value_for_dim](../../../src/controllers/time_series/polyphonic_generation.jl#L948) → [_normalize_fixed_value_source](../../../src/controllers/time_series/polyphonic_generation.jl#L964) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)

[composition](../domains/composition.md) · [人間向け](../../human/actions/generate_polyphonic.md) · [目次](../README.md)
