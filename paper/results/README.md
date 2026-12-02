# 保存する結果

Actions の Paper motif benchmark で Run workflow を選び、成功した run の artifact を取得する。
ZIP の中身を paper/results/<run-id>-<attempt>/ に展開し、CSV と TOML を一緒にコミットする。
同じコミットの再実行も別ディレクトリにする。通常 push では論文ベンチは走らない。

実験2追加後のartifactには unknown_lengths.csv も含まれる。実験1のCSVと同じrunの環境情報を参照する。

実験3を含むartifactには stream_updates.csv と stream_detection.csv も含まれる。
更新時間と保持量は前者、各反復ペアの検出遅延は後者を参照する。

実験4を含むartifactでは long_variant_updates.csv と long_variant_detection.csv から、長い変奏の逐次検出結果を参照できる。
