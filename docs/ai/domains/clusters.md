# 部分列クラスタが成長する仕組み

1時点の値は数の集合 PolySet、連続する時点の列は PolySeq。スカラー列 [1,2,1] は内部では [[1],[2],[1]] になる。窓長ごとに「どこで同じ形が出たか」を記憶する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 最初の窓 | `_initialize_root_cluster_if_ready!` | 最小窓長は2。2点そろった時点でID 0、開始位置 [0]、代表列は先頭2点のコピーという根を作る。各位置は0始まり。 |
| 1点追加したとき | `clustering_subsequences_incremental!` | 前回の延長タスクを取り出してキューを空にし、親の開始位置のうち長さを1増やしても現在までに収まる過去の出現と末尾列を比べる。延長処理の後、末尾の長さ2の窓を根に照合する。 |
| 同じ長さの候補を比べる | `process_root_clusters! / process_existing_clusters!` | 代表列への距離が最小の候補を選ぶ。同距離なら小さいIDを優先。長さ別の最大距離で割った比が閾値以下なら開始位置を追加し、代表列が変わるときに再計算する。外れた末尾列は新しいIDになる。 |
| 初めて枝が伸びるとき | `process_new_clusters!` | 子のない親では過去の各出現の延長を直接比較する。閾値内の過去位置を今回の位置と同じ子にまとめ、外れた位置には個別の子を作る。繰り返しが成立した枝に次回の延長タスクを積む。 |
| 物理メモリ | `CompressedClusterSpan` | 一本につながる復元可能な窓をまとめる。window_min/maxは両端を含み、cluster_ids・versions・fit_limitsは論理窓ごと。短い窓の全開始位置si_minと長い窓の代表as_maxを共有し、分岐先はchildrenに置く。 |
| 開始位置が異なる枝の共有 | `_aligned_representative!` | 1回の増分処理で直近に計算した代表を保持。長い窓との長さの差だけ全開始位置が同順でずれ、件数と計算方法（完全一致時のコピーか平均か）も一致したら、末尾のPolySetを共有する。各行は読み取り専用。分割では外側の配列を切り出し、代表更新では配列を差し替える。外部向けの `cluster_representative` は各行もコピーする。 |
| 可逆な読み出し | `SpanClusterRef` | 窓wの代表はas_maxの先頭w時点。開始位置はsi_minのうち s+w ≤ fit_limits[w-window_min] を満たすもの（添字はJSON側の0基準）。現在の系列長を使うと、過去に成立していなかった長い窓まで出現してしまう。 |
| 再圧縮と外部形式 | `compressed_clusters_payload` | 一括処理後に正規化し、永久追加では16点ごとに再圧縮する。外部の圧縮表は深さ優先の親先行順、parent_indexは表内の0始まりの行番号、根はnull。表に代表列やversionは含めない。 |


### 手で追う例

閾値0、入力を順に `1,2,1,2,1` とする。表は論理状態の抜粋である。

| 入力済みの点 | 起きること |
|---|---|
| 1,2 | 根 [1,2] の開始位置は [0]。 |
| 1,2,1 | 根 [2,1] が開始位置1で生まれる。 |
| 1,2,1,2 | [1,2] が位置2でも一致し、開始位置は [0,2]。次の点で長さ3を比較できる。 |
| 1,2,1,2,1 | 延長した [1,2,1] が位置0と2で一致し、長さ2の根に長さ3の子が付く。[2,1] の根にも位置3が加わる。 |

| 読み手 | 形式 |
|---|---|
| 互換APIの木 | `clusters_to_dict` → 文字列IDをキーに `{si, as, cc}`。ccは子IDの辞書。 |
| 検索・展開表示 | `clusters_to_timeline` → `[{window_size, cluster_id, indices}]`。窓長、数値IDの順。 |
| 指標の初期化 | `transform_clusters` → 窓長→ID→代表列・両端を含む区間。ここでのsiは区間ペア。 |
| ClustersRoll | `compressed_clusters_payload` → spanの配列。表示に必要な位置と親子関係だけを渡す。 |

## 走査中のコピー

polyphonic_cluster_manager.jl の走査用スタックは reverse で独立させ、子の列挙には Iterators.reverse を使用する。非破壊の sort と vcat に渡す配列の事前コピーを省く。

## 実装・検証の参照先

- [src/polyphonic/polyphonic_cluster_manager.jl](../../../src/polyphonic/polyphonic_cluster_manager.jl)
- [test/polyphonic_compression_equivalence.jl](../../../test/polyphonic_compression_equivalence.jl)
- [test/reference/polyphonic_cluster_manager_legacy.jl](../../../test/reference/polyphonic_cluster_manager_legacy.jl)
- [test/cluster_storage_encapsulation.jl](../../../test/cluster_storage_encapsulation.jl)

[analyse](../actions/analyse.md) · [metrics](metrics.md) · [clustersroll](clustersroll.md) · [人間向け](../../human/domains/clusters.md) · [目次](../README.md)

通常更新の `_can_extend_representative_distance` は、子IDごとに親の版・子の版・先頭一致の真偽を `Manager.prefix_matches` に保持する。タスクの代表版が古ければ差分更新を禁止する。シミュレーション中はロールバックによるIDと版の再利用に備えて、このキャッシュの読み書きを迂回する。
