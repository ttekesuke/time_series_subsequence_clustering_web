# InfluxDBの準備と部分列検索

DBは楽曲の検索対象を保持する。通常の解析・作曲で生成したmanagerをリクエスト間で共有する仕組みとは独立している。

### データ作成

ASAPの楽譜とメタデータを読み、パート・譜表・声部のイベントをフレーズに切り、同時音を最高音に集約する経路を通る。系列IDと楽譜上の位置情報を添え、line protocolをまとめて送信する。

### 取得層

INFLUX_QUERY_MODEの既定はinfluxql。sql・fluxには別の取得処理があり、repositoryで系列単位に揃える。Cloudでv1互換のdatabaseとretention policyをbucketに対応付ける処理がDBRP。自動作成は設定で選ぶ。

### 読出し量

系列の件数を先に調べてチャンク化。明示MBがなければシステムとcgroupの空きを考慮し25%を32〜512MiBに収める。単位は系列で、大きい1系列の中を分割する上限ではない。

### 一致

クエリ部分とDB部分を結合して得た同じクラスタ内で、両区間に完全に収まる開始位置の組を作る。DB部分はクエリ長を引いて系列内0始まりに戻す。重複・包含を除き系列を順位付けする。

### 音高と音量

query_pointsは[音高,音量]の時系列。オクターブ不変検索では先頭の音差から最も近いオクターブ移調とその前後を試し、軸幅で正規化した窓のRMS距離で照合する。各開始点の組で条件を満たす最長窓を残す。



## 検索結果の順位とデータの範囲

検索スコアは最長一致の長さそのものではない。実装は窓長ごとの一致件数を数え、窓長の降順に件数だけを並べ、その列を辞書順で比較する。従来InfluxQLの系列列挙には作曲者Rachmaninoffを条件に含む箇所があるため、DB全体の件数と対象件数は一致しない場合がある。

単声と通常のnote/vol検索では、系列ごとにクエリ側のmanagerへ点を一時追加し、結果を取り出してからjournalで状態を復元する。

## 検索の計算量と取得範囲

オクターブ不変検索では、開始位置の組と移調量を固定し、1音ずつ二乗距離を足す。途中で平均距離が大きくなっても、その後の一致で下がる可能性がある。残りがすべて完全一致でも許容値を超える場合だけ、その移調量の探索を打ち切る。最大窓長をLとすると、1組あたりの距離計算は最悪でLの二乗に比例していたが、変更後はLに比例する。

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

[query_db](../actions/query_db.md) · [score-display](score-display.md) · [clusters](clusters.md) · [AI向け](../../ai/domains/search.md) · [目次](../README.md)
