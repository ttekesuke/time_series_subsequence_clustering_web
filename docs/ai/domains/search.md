# InfluxDBの準備と部分列検索

DBは楽曲の検索対象を保持する。通常の解析・作曲で生成したmanagerをリクエスト間で共有する仕組みとは独立している。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| データ作成 | `scripts/seed_influx.jl` | ASAPの楽譜とメタデータを読み、パート・譜表・声部のイベントをフレーズに切り、同時音を最高音に集約する経路を通る。系列IDと楽譜上の位置情報を添え、line protocolをまとめて送信する。 |
| 取得層 | `_fetch_series_stats / _fetch_grouped_db_series` | INFLUX_QUERY_MODEの既定はinfluxql。sql・fluxには別の取得処理があり、repositoryで系列単位に揃える。Cloudでv1互換のdatabaseとretention policyをbucketに対応付ける処理がDBRP。自動作成は設定で選ぶ。 |
| 読出し量 | `_chunk_series_by_memory_budget` | 系列の件数を先に調べてチャンク化。明示MBがなければシステムとcgroupの空きを考慮し25%を32〜512MiBに収める。単位は系列で、大きい1系列の中を分割する上限ではない。 |
| 一致 | `_matches_from_cross_entries` | クエリ部分とDB部分を結合して得た同じクラスタ内で、両区間に完全に収まる開始位置の組を作る。DB部分はクエリ長を引いて系列内0始まりに戻す。重複・包含を除き系列を順位付けする。 |
| 音高と音量 | `_octave_invariant_note_vol_window_distance01` | query_pointsは[音高,音量]の時系列。オクターブ不変検索では先頭の音差から最も近いオクターブ移調とその前後を試し、軸幅で正規化した窓のRMS距離で照合する。各開始点の組で条件を満たす最長窓を残す。 |



## 検索結果の順位とデータの範囲

`_match_score` → Vector{Int}（windowSize降順に並べた件数）。`source_index` は元の系列、`clustersPerSeries` のキーはソート後の0始まり。Cloudのv1互換経路ではHTTP成功時もJSON本文を検査。database not foundでは設定があればDBRP作成を試し、再試行は1回。

単声と通常のnote/vol検索では、系列ごとにクエリ側のmanagerへ点を一時追加し、結果を取り出してからjournalで状態を復元する。

## 検索の計算量と取得範囲

両検索経路で min_match_window は下限1。_find_octave_invariant_note_vol_matches は移調ごとに sqrt(squared / limit) > threshold でのみ途中打ち切りし、最長窓を _QueryMatchSpan として保持する。_filter_match_spans は包含された区間の索引更新を省く。包含の推移性により判定は変わらない。

SQLモードでは単声・音高音量ともに現在の分割単位の系列IDだけを IN 句で取得する。ローカルInfluxQLの単声点数集計は INFLUX_FIELD に従う。検索単体の比較は `julia --project=. scripts/benchmark_octave_search.jl` で再実行できる。

## 実装・検証の参照先

- [src/controllers/time_series/influx_config.jl](../../../src/controllers/time_series/influx_config.jl)
- [src/controllers/time_series/influx_dbrp.jl](../../../src/controllers/time_series/influx_dbrp.jl)
- [src/controllers/time_series/influx_flux.jl](../../../src/controllers/time_series/influx_flux.jl)
- [src/controllers/time_series/influx_repository.jl](../../../src/controllers/time_series/influx_repository.jl)
- [src/controllers/time_series/influx_sql.jl](../../../src/controllers/time_series/influx_sql.jl)
- [src/controllers/time_series/influx_transport.jl](../../../src/controllers/time_series/influx_transport.jl)
- [src/controllers/time_series/query_match_filter.jl](../../../src/controllers/time_series/query_match_filter.jl)
- [src/controllers/time_series/query_memory_budget.jl](../../../src/controllers/time_series/query_memory_budget.jl)
- [src/controllers/time_series/similarity_search.jl](../../../src/controllers/time_series/similarity_search.jl)
- [scripts/seed_influx.jl](../../../scripts/seed_influx.jl)
- [scripts/ensure_influx_dbrp.jl](../../../scripts/ensure_influx_dbrp.jl)
- [test/query_match_filter.jl](../../../test/query_match_filter.jl)
- [test/influx_mode_contract.jl](../../../test/influx_mode_contract.jl)

[query_db](../actions/query_db.md) · [score-display](score-display.md) · [clusters](clusters.md) · [人間向け](../../human/domains/search.md) · [目次](../README.md)
