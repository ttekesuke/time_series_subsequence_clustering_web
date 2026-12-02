# 内部APIの起動を確認する（health）

`GET /api/health`

引数なし。

1. Genieに届いた時点の now() を文字列にする。

**受け取るもの**　status="ok" と ts。

**境界条件**　本番で公開ポートから見ると、起動中は先にNginxが503を返す。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)

[deployment](../domains/deployment.md) · [AI向け](../../ai/actions/health.md) · [目次](../README.md)
