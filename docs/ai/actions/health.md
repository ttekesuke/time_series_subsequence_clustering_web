# 内部APIの起動を確認する（health）

| 項目 | 契約 |
|---|---|
| HTTP | `GET /api/health` |
| 実装 | `routes.jl のハンドラ` |
| 入力 | 引数なし。 |
| 出力 | status="ok" と ts。 |
| 分岐・失敗 | 本番で公開ポートから見ると、起動中は先にNginxが503を返す。 |

## 実行順

1. Genieに届いた時点の now() を文字列にする。

## ソース上の入口と呼び出し先

[入口の定義](../../../routes.jl#L61)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)

[deployment](../domains/deployment.md) · [人間向け](../../human/actions/health.md) · [目次](../README.md)
