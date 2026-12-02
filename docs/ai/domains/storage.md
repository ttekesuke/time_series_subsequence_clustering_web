# 圧縮spanの結合・分割と代表列

長い反復には互いによく似た親子ノードが連続する。この実装は論理クラスタを保ったまま、その反復で重複する開始位置と代表列の物理コピーを減らす。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 代表列の作り方 | `average_sequences` | 各時点の集合の要素数が同じなら各集合をソートして順位ごとに平均する。要素数が異なる時点は直近列の集合を採る。streamwiseでは符号化を解き、存在する声部slotごとに独立に平均する。 |
| 結合できる条件 | `_can_merge_spans` | 一人の子に続く連続窓で、代表列が正確に延長され、子の各窓の開始集合を親si_minとその窓固有fit_limitから再現できるとき結合する。IDとversionは各窓分を保持する。 |
| 仮想ノードの変更 | `SpanClusterRef` | 書込経路はspanとoffsetを指す参照を受け取る。圧縮した途中のノードを独立に変える際はspanを分ける。仮評価中は物理変更もjournalに残すので、失敗・棄却後に構造まで戻せる。 |
| 表示用の復元例 | `compressed_clusters_payload` | 仮にwindow_min=2、window_max=3、indices=[0,2,4]、fit_limits=[6,6]なら長さ2は[0,2,4]、長さ3は[0,2]。現在の曲がさらに伸びても同じ表は同じ出現集合を表す。長さ3の矩形は[0,3)と[2,5)になる。 |



## 実装・検証の参照先

- [src/polyphonic/polyphonic_cluster_manager.jl](../../../src/polyphonic/polyphonic_cluster_manager.jl)
- [test/polyphonic_compression_equivalence.jl](../../../test/polyphonic_compression_equivalence.jl)
- [test/cluster_storage_encapsulation.jl](../../../test/cluster_storage_encapsulation.jl)
- [test/transaction_safety.jl](../../../test/transaction_safety.jl)

[clusters](clusters.md) · [clustersroll](clustersroll.md) · [人間向け](../../human/domains/storage.md) · [目次](../README.md)
