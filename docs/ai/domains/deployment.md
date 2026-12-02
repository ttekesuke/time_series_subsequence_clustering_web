# 本番イメージ、warmup、公開開始

デプロイには、イメージ作成時のコンパイルと、コンテナ起動後のHTTP warmupがある。障害を追うときは、公開ポートのNginxと内部ポートのGenieのどちらが応答したかを区別する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| イメージを作る | `Dockerfile.prod` | Node段でVueをビルドし、Julia段でinstantiate・precompileとroutesの読込を行う。runtimeへdepotとdistをコピーし、ASAPのmetadataが欠ける場合はデータセットを取得する。 |
| 公開前の準備 | `entrypoint.sh` | 環境を読み、検索有効時だけオプションのDBRP準備・seedを実行。PORT（既定10000）とGENIE_PORT（9111）の重複を拒み、前回のmarkerを削除する。起動用Nginxは静的画面を配信するが /api/ と /api/health は503、Retry-Afterは5秒。 |
| 内部サービス起動 | `scripts/start_server.jl` | Juliaは既存のcompiled modules・pkgimagesを使って起動する。Genieのlistenerを非同期で開き、内部healthを待って設定JSONのactionを順にPOSTする。各HTTP試行の後にGCする。 |
| どの処理を温めるか | `config/warmup_actions.json` | STARTUP_WARMUP_ENABLEDの既定はtrue。analyse、generate、generate_polyphonicはそれぞれ個別のSTARTUP_WARMUP_*_ENABLEDが必要で既定false。query_dbはCLUSTERING_QUERY_ENABLEDに従う。設定ファイルはSTARTUP_WARMUP_CONFIGで変更可能。 |
| 公開に切り替える条件 | `_signal_startup_warmup_complete` | warmup終了時にfinallyでmarkerを書く。スキップ・個別HTTP失敗でもここへ到達するため、markerは全APIの試験合格を意味しない。entrypointは内部起動とmarkerを確認し、nginx -tとreloadで通常proxyへ切り替える。marker待ちの既定上限は300秒。 |
| 開発と別経路 | `compose.yml` | 開発ではweb、api、influxdb、influx_init、voicevox、voicevox-workerをComposeで扱う。deploy/sysimageの事前実行用ファイルやbin/serverラッパーと、本番entrypointが直接起動するstart_server.jlを区別する。 |



## 実装・検証の参照先

- [Dockerfile.prod](../../../Dockerfile.prod)
- [Dockerfile.dev](../../../Dockerfile.dev)
- [frontend/Dockerfile.dev](../../../frontend/Dockerfile.dev)
- [compose.yml](../../../compose.yml)
- [deploy/entrypoint.sh](../../../deploy/entrypoint.sh)
- [deploy/nginx.conf.template](../../../deploy/nginx.conf.template)
- [deploy/nginx.starting.conf.template](../../../deploy/nginx.starting.conf.template)
- [deploy/sysimage/precompile.app.jl](../../../deploy/sysimage/precompile.app.jl)
- [scripts/start_server.jl](../../../scripts/start_server.jl)
- [config/warmup_actions.json](../../../config/warmup_actions.json)
- [bootstrap.jl](../../../bootstrap.jl)
- [config/env/dev.jl](../../../config/env/dev.jl)
- [config/env/global.jl](../../../config/env/global.jl)
- [config/env/prod.jl](../../../config/env/prod.jl)
- [config/env/test.jl](../../../config/env/test.jl)
- [config/initializers/autoload.jl](../../../config/initializers/autoload.jl)
- [config/initializers/converters.jl](../../../config/initializers/converters.jl)
- [config/initializers/inflector.jl](../../../config/initializers/inflector.jl)
- [config/initializers/logging.jl](../../../config/initializers/logging.jl)

[health](../actions/health.md) · [actions](actions.md) · [search](search.md) · [人間向け](../../human/domains/deployment.md) · [目次](../README.md)
