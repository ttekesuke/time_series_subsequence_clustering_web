# 保存する結果

Actions の Paper motif benchmark で Run workflow を選び、成功した run の artifact を取得する。
ZIP の中身を paper/results/<run-id>-<attempt>/ に展開し、CSV と TOML を一緒にコミットする。
同じコミットの再実行も別ディレクトリにする。通常 push では論文ベンチは走らない。
