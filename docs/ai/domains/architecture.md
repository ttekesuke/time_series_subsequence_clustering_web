# 実行入口と処理の全体像

このアプリの中心は、入力を短い部分列に分け、繰り返しとその変化を観測するJuliaのmanagerである。解析では観測結果を読み、生成では次の候補を試して履歴を伸ばす。音声合成、検索DB、ジョブ保存にはそれぞれ別の責務がある。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| ロード | `TimeseriesClusteringAPI` | bootstrap.jlは.envを補いモジュールを読み込む。親モジュールがConfig、統計、polyphonic、music、voice、2個のcontrollerをinclude。TimeSeriesControllerの分割ファイルは同じJuliaモジュール内の関数であり、独立したサービスではない。 |
| HTTPとエラー | `routes.jl` | 20本のGenieルートを登録。通常はJSONに変換する。多声・単声生成と楽譜解析の専用例外は対応するルートで422 JSONに変換する。render_audioと解析ジョブの結果はHTTP.Responseを直接返す。dispatchハンドラも通常のJSONパイプとは別の戻し方をする。 |
| 数列から構造へ | `analyse / generate / query_db` | analyseは観測、generateは候補の仮追加、query_dbは外部系列との一致探索。クラスタの基本型を共有しつつ、距離のスケール・キャッシュ・応答形は用途ごとに異なる。 |
| 曲から構造へ | `MusicAnalysis` | 楽譜解析は楽譜の拍と元の声部を復元し、その演奏の値を抽出する。画面はジョブIDで経過を追い、完了後に保存済みJSONから表示する。 |
| 構造から音へ | `generate_polyphonic / render_polyphonic` | 生成は次元別manager、声部の履歴、STMで未来の音を選ぶ。結果JSONから画面と音声レンダーへ分岐する。Actionsでは同じAPIをrunner内で呼ぶ。 |


| 状態 | 所有者と寿命 |
|---|---|
| クラスタ・STM・stable ID軸 | 解析／生成1回のJuliaオブジェクト。結果をJSONに射影して返す。 |
| 検索対象 | InfluxDBの系列。seedした譜面情報を検索・楽譜切り出しに使う。 |
| 楽譜解析ジョブ | プロセス内の辞書とジョブディレクトリ。結果・状態の保存はディレクトリの寿命に従う。 |
| 音声レンダー | プロセス内のジョブ登録と一時WAV。画面が取得後に解放する。 |
| 外部生成 | GitHub runとartifact。利用者は成果物を画面に読み込める。 |


## データが分かれる場所

| 境界 | 入力 → 出力 | 保持する識別子 |
|---|---|---|
| 解析・生成 → 可視化 | Manager → span表 | cluster_idsは論理窓のID、parent_indexは表の行 |
| 生成 → 音声 | timeSeries → time_series、streamIds → stream_ids、voicePlan → voice_plan | slotを跨いで追うのはstreamId |
| 解析ジョブ → ブラウザ | jobId → job_id → result.json | UUID。完了前はresultを取得できない |
| 検索 → 譜面 | clustersPerSeries → get_xml → xmls | series_idとフレーズ内point_index |
| dispatch → 外部runner | generate_polyphonic.job_id → request_id → artifact | render_job_idとは別管理 |

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/TimeseriesClusteringAPI.jl](../../../src/TimeseriesClusteringAPI.jl)
- [src/config.jl](../../../src/config.jl)
- [src/timeseries/statistics_calculator.jl](../../../src/timeseries/statistics_calculator.jl)
- [src/controllers/time_series_controller.jl](../../../src/controllers/time_series_controller.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [bootstrap.jl](../../../bootstrap.jl)
- [frontend/src/entrypoints/main/main.ts](../../../frontend/src/entrypoints/main/main.ts)
- [test/runtests.jl](../../../test/runtests.jl)

[deployment](deployment.md) · [frontend](frontend.md) · [clusters](clusters.md) · [composition](composition.md) · [jobs](jobs.md) · [search](search.md) · [人間向け](../../human/domains/architecture.md) · [目次](../README.md)
