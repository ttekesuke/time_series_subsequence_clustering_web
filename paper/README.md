# 可変長反復の逐次延長とクラスタ構造化

## 音高時系列における近似反復部分列の逐次階層クラスタリング（IPSC）

[English PDF](hierarchy.pdf) · [日本語 PDF](hierarchy-ja.pdf) · [再現手順](benchmark/hierarchy/README.md) · [集計](results/hierarchy/summary.csv)

日英共通の [LaTeX 本文](hierarchy-body.tex) を [英語版](hierarchy.tex) と [日本語版](hierarchy-ja.tex) から読み込む。XeLaTeX、TikZ、fontspec、Liberation Serif/Sans/Mono、日本語版には Noto Serif/Sans CJK JP が必要。paper ディレクトリで以下を実行する。

    latexmk -xelatex hierarchy.tex hierarchy-ja.tex

図1は [LilyPond の譜面ソース](hierarchy-score.ly) から生成した[ベクター譜例](hierarchy-score.pdf)を使用する。譜例を変更する場合のみ、上記のビルド前に paper ディレクトリで `lilypond hierarchy-score.ly` を実行する（2.25.12 で確認）。

### 実験の再現

- 第6～7節の階層検索は [再現手順](benchmark/hierarchy/README.md) と [集計結果](results/hierarchy/) を参照。手動の GitHub Actions は **Motif hierarchy queries**。
- 第8～9節の閾値選定、変奏位置の比較、処理時間の計測には [追加実験のコードと測定結果](results/hierarchy/supplement.zip) を使用。展開後、`study/` と `experiment/` の README に従い、実験時の[実装版 c767d5a](https://github.com/ttekesuke/time_series_subsequence_clustering_web/tree/c767d5a19519ff2b836512d57000477bf74e363f) を指定する。
