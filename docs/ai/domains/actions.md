# GitHub Actionsでの生成と継続検証

生成runは本番Webサーバーとは別のrunnerでJulia・音声サービスを起動する。利用者の生成用workflowが1本、検証と計測用が8本ある。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 受付 | `dispatch_generate_polyphonic` | サーバーがGITHUB_OWNER・GITHUB_REPO・GITHUB_WORKFLOW・GITHUB_REFとトークンでdispatchする。返されるリンクはrunまたはworkflowページ。ブラウザの生成待ちと結果ダウンロードは別操作。 |
| runner内で生成 | `polyphonic_generate.yml` | params_b64を復号しparams.jsonを作成。runner内のAPIを短いwarmup_generate_polyphonic.jsonで温め、本入力をgenerate_polyphonicへPOSTしてresult.jsonを得る。 |
| WAVと回収 | `polyphonic_generate.yml` | 生成結果のtimeSeries、streamIds、voicePlan、BPMをrender_polyphonicへ渡す。Base64応答を復号しRIFF/WAVEとサイズを検査。alwaysでサービス終了・ログ収集・artifactアップロードを試みる。 |
| 回帰検証 | `test/runtests.jl` | Juliaテストを自動列挙するrunnerがコア契約を確認。統合workflowは意図的失敗が検出されること、Vueのtypecheck/build、Python workerのHTTP、MusicAnalyseの実HTTPも別ジョブで確認する。 |


| workflow（.yml） | 起動契機 | 主に確認できるもの |
|---|---|---|
| polyphonic_generate | workflow_dispatch | polyphonic-〈request_idまたはrun_id〉。params.json、result.json、result.wav、render_response.json、各サービスログ。 |
| verify_compressed_cluster_integration | PR、mainへのpush | Julia全回帰、各種等価性・性能比較、Vue、worker、MusicAnalyse HTTP。 |
| verify_compressed_cluster_consumers | mainへのpush | 指定テストをファイル単位のmatrixで実行し、圧縮形式の利用側を確認。 |
| verify_compression_oracle | main宛PR・mainへのpush | 凍結した旧managerとの等価性、楽譜解析の観測指標。 |
| verify_physical_cluster_migration | workflow_dispatch | 物理格納移行後のクラスタ統合テスト。 |
| benchmark_lossless_clustering | workflow_dispatch | 周期列・埋込み反復列で旧版との時間比、論理ノード数とspan数、観測指標。 |
| benchmark_analyse_music_manual | workflow_dispatch | 反復fixture・ASAPの解析ジョブをHTTP経由で計測し、サマリーとログを保存。 |
| benchmark_render_audio_manual | workflow_dispatch | SuperColliderと歌声サービスを起動してWAVの生成・転送を計測し、ログを保存。 |
| benchmark_visualizer_browser_manual | workflow_dispatch | Vite previewとPlaywrightで実ブラウザの描画操作を計測し、ログを保存。 |


## 計測の入口

| スクリプト | 対象 |
|---|---|
| [benchmark_analyse_music_job_http.py](../../../scripts/benchmark_analyse_music_job_http.py) | 解析ジョブの時間・応答サイズ |
| [generate_analyse_music_repeat_fixture.py](../../../scripts/generate_analyse_music_repeat_fixture.py) | 反復楽譜fixture |
| [benchmark_render_audio_http.py](../../../scripts/benchmark_render_audio_http.py) | 楽器・歌声のWAV転送 |
| [smoke_analyse_music_http.py](../../../scripts/smoke_analyse_music_http.py) | 同期解析APIの実HTTP確認 |
| [benchmark_generation_staging.jl](../../../scripts/benchmark_generation_staging.jl) | 生成ステップの状態コピー |
| [benchmark_music_event_index.jl](../../../scripts/benchmark_music_event_index.jl) | 楽譜イベントの索引 |
| [benchmark_musicxml_seed.jl](../../../scripts/benchmark_musicxml_seed.jl) | seed用パースと小節参照 |
| [benchmark_observed_quantity_totals.jl](../../../scripts/benchmark_observed_quantity_totals.jl) | 観測値の量の集計 |
| [benchmark_observed_distance_prefix.jl](../../../scripts/benchmark_observed_distance_prefix.jl) | 距離集計の差分更新 |
| [benchmark_query_match_filter.jl](../../../scripts/benchmark_query_match_filter.jl) | 包含一致のフィルタ |

## 実装・検証の参照先

- [.github/workflows/benchmark_analyse_music_manual.yml](../../../.github/workflows/benchmark_analyse_music_manual.yml)
- [.github/workflows/benchmark_lossless_clustering.yml](../../../.github/workflows/benchmark_lossless_clustering.yml)
- [.github/workflows/benchmark_render_audio_manual.yml](../../../.github/workflows/benchmark_render_audio_manual.yml)
- [.github/workflows/benchmark_visualizer_browser_manual.yml](../../../.github/workflows/benchmark_visualizer_browser_manual.yml)
- [.github/workflows/polyphonic_generate.yml](../../../.github/workflows/polyphonic_generate.yml)
- [.github/workflows/verify_compressed_cluster_consumers.yml](../../../.github/workflows/verify_compressed_cluster_consumers.yml)
- [.github/workflows/verify_compressed_cluster_integration.yml](../../../.github/workflows/verify_compressed_cluster_integration.yml)
- [.github/workflows/verify_compression_oracle.yml](../../../.github/workflows/verify_compression_oracle.yml)
- [.github/workflows/verify_physical_cluster_migration.yml](../../../.github/workflows/verify_physical_cluster_migration.yml)
- [config/warmup_generate_polyphonic.json](../../../config/warmup_generate_polyphonic.json)
- [src/controllers/time_series/github_dispatch.jl](../../../src/controllers/time_series/github_dispatch.jl)
- [test/runtests.jl](../../../test/runtests.jl)
- [frontend/scripts/check_dimension_contract.mjs](../../../frontend/scripts/check_dimension_contract.mjs)
- [frontend/scripts/run_visualizer_browser_benchmark.mjs](../../../frontend/scripts/run_visualizer_browser_benchmark.mjs)

[dispatch_generate_polyphonic](../actions/dispatch_generate_polyphonic.md) · [deployment](deployment.md) · [audio](audio.md) · [人間向け](../../human/domains/actions.md) · [目次](../README.md)
