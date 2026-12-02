# 声部の増減、ID、タイ

声部数が2→1→2と変わるとき、最後の2声目には休止した声部が戻る場合と、新しいIDが生まれる場合がある。前の配列の同じ列にある音を参照すると取り違える。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 声部を保持する | `StreamContainer` | stream_poolに各IDのクラスタ履歴を持ち、active_idsで今の出力順を表す。音量から存在感・強さを更新し、非活動時には減衰させる。 |
| 増減を一度だけ計画 | `LifecyclePlan` | 減らすときは強さ目標に基づき非活動化するIDを選ぶ。増やすときは目標に近い非活動声部を復帰させるか、活動声部の履歴をforkし新IDを発行する。同じ計画を各次元に適用する。 |
| 全体を比べる座標 | `StableStreamAxis` | ID初出時に固定slotを割り当て、値+(slot−1)×offset をslot順に並べる。空いたslotを別IDに転用しない。収容数にはステップ間の声部数増加の累計を織り込む。 |
| 境界のタイ | `_tie_render_compatible` | 同じIDの前音との音集合と保持する音色などが互換な境界を評価する。三段階タイを使う経路のクラスタ履歴には適格な境界だけが入る。描画には元のステップへの写像が要る。 |



## 実装・検証の参照先

- [src/polyphonic/multi_stream_manager.jl](../../../src/polyphonic/multi_stream_manager.jl)
- [src/controllers/time_series_controller.jl](../../../src/controllers/time_series_controller.jl)
- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [test/issues_18_lifecycle_regression.jl](../../../test/issues_18_lifecycle_regression.jl)
- [test/tie_rendering.jl](../../../test/tie_rendering.jl)

[composition](composition.md) · [clustersroll](clustersroll.md) · [人間向け](../../human/domains/streams.md) · [目次](../README.md)
