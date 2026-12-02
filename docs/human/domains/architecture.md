# 実行入口と処理の全体像

このアプリの中心は、入力を短い部分列に分け、繰り返しとその変化を観測するJuliaのmanagerである。解析では観測結果を読み、生成では次の候補を試して履歴を伸ばす。音声合成、検索DB、ジョブ保存にはそれぞれ別の責務がある。

### ロード

bootstrap.jlは.envを補いモジュールを読み込む。親モジュールがConfig、統計、polyphonic、music、voice、2個のcontrollerをinclude。TimeSeriesControllerの分割ファイルは同じJuliaモジュール内の関数であり、独立したサービスではない。

### HTTPとエラー

20本のGenieルートを登録。通常はJSONに変換する。多声・単声生成と楽譜解析の専用例外は対応するルートで422 JSONに変換する。render_audioと解析ジョブの結果はHTTP.Responseを直接返す。dispatchハンドラも通常のJSONパイプとは別の戻し方をする。

### 数列から構造へ

analyseは観測、generateは候補の仮追加、query_dbは外部系列との一致探索。クラスタの基本型を共有しつつ、距離のスケール・キャッシュ・応答形は用途ごとに異なる。

### 曲から構造へ

楽譜解析は楽譜の拍と元の声部を復元し、その演奏の値を抽出する。画面はジョブIDで経過を追い、完了後に保存済みJSONから表示する。

### 構造から音へ

生成は次元別manager、声部の履歴、STMで未来の音を選ぶ。結果JSONから画面と音声レンダーへ分岐する。Actionsでは同じAPIをrunner内で呼ぶ。


| 状態 | 所有者と寿命 |
|---|---|
| クラスタ・STM・stable ID軸 | 解析／生成1回のJuliaオブジェクト。結果をJSONに射影して返す。 |
| 検索対象 | InfluxDBの系列。seedした譜面情報を検索・楽譜切り出しに使う。 |
| 楽譜解析ジョブ | プロセス内の辞書とジョブディレクトリ。結果・状態の保存はディレクトリの寿命に従う。 |
| 音声レンダー | プロセス内のジョブ登録と一時WAV。画面が取得後に解放する。 |
| 外部生成 | GitHub runとartifact。利用者は成果物を画面に読み込める。 |


## データが分かれる場所

```mermaid
flowchart TD
  UI["Vue の入力画面"] --> S["数列解析・生成"]
  UI --> P["多声生成"]
  UI --> M["MusicXML 解析ジョブ"]
  UI --> Q["系列検索"]
  Q --> I["InfluxDB"]
  S --> C["部分列クラスタ"]
  P --> C
  M --> C
  C --> R["ClustersRoll"]
  P --> E["演奏 JSON"]
  E --> W["SuperCollider と歌声 stem"]
  W --> B["WAV 再生"]
  I --> X["一致区間の譜例"]
```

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

[deployment](deployment.md) · [frontend](frontend.md) · [clusters](clusters.md) · [composition](composition.md) · [jobs](jobs.md) · [search](search.md) · [AI向け](../../ai/domains/architecture.md) · [目次](../README.md)
