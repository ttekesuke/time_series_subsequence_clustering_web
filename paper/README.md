# 可変長反復の逐次延長とクラスタ構造化

## 音高時系列における近似反復部分列の逐次階層クラスタリング（IPSC）

[English PDF](hierarchy.pdf) · [日本語 PDF](hierarchy-ja.pdf) · [再現手順](benchmark/hierarchy/README.md) · [集計](results/hierarchy/summary.csv)

日英共通の [LaTeX 本文](hierarchy-body.tex) を [英語版](hierarchy.tex) と [日本語版](hierarchy-ja.tex) から読み込む。XeLaTeX、TikZ、fontspec、Liberation Serif/Sans/Mono、日本語版には Noto Serif/Sans CJK JP が必要。paper ディレクトリで以下を実行する。

    latexmk -xelatex hierarchy.tex hierarchy-ja.tex

階層検索552本の固定閾値比較に加え、第8節でVMOの閾値を再検討し、別の変奏実験で各方式の閾値を個別に選定した（検証2,178本、評価5,808本）。第9節の速度は実装 c767d5a の測定値。[追加実験の再現コードと測定結果](results/hierarchy/supplement.zip) を展開し、study と experiment の README を参照。旧HTMLは初版の記録として残している。

## 過去の境界復元実験と関連資料


[English paper (PDF): Recovering Phrase Boundaries at Unknown Lengths in Symbolic Pitch Streams](vmo-comparison.pdf) · [VMO comparison source](vmo-comparison.tex)

[English paper (PDF): Discovering Short and Long Repeated Phrases in Symbolic Pitch Sequences](motif-discovery.pdf) · [LaTeX source](motif-discovery.tex) · [日本語版（PDF）](motif-discovery-ja.pdf)

[先行研究と研究課題](related-work.md) ／ [実験結果の保存方法](results/README.md)

## 実験1　同じ位置の反復を回収するか

Julia 1.11.6 でリポジトリ直下から実行する。

    julia --startup-file=no --threads=1 paper/benchmark/run.jl /tmp/motif-results

標準ライブラリと本番のクラスタ管理器だけを使う。センサーデータへの応用を論じる前に、正解を生成できる整数列で基本動作を比較する。系列長64・128・256、独立な背景3種に、8音の反復2回と冒頭4音だけの反復1回を挿入する。後続出現の第3音を0または2だけずらす。同じテーマ、同じ配置規則なので汎化の評価にはテーマや間隔を変えた追加データが必要になる。

出力を「窓長と重ならない二つの開始位置」に揃える。正解は注入した区間内で同じオフセットにある4音・8音の窓対。偶然似た背景は正解に含まない。提案法は全長を探索して評価時に4・8を選ぶ。半径探索と最近傍法には両方の長さを与える。窓長既知の対照実験である。各条件のTP・FP・FNから F1 = 2TP/(2TP+FP+FN) を算出する。クラスタIDや親子構造の復元はこの指標の対象外である。

すべての手法を各入力で一度ウォームアップし、共通の入力型・スレッド数で順序を乱数固定で入れ替えて3回計測する。GCを測定前に実行。秒数は共通出力への変換込み、採点・HTTP・JIT初回呼出しを除く。bytes は累積割当量。窓長別の2行に同じ計測値を記録するので合計しない。時間は反復の中央値、検出精度は同じ入力の3回を1件として集計する。共有ランナーのCPU情報を併記する。参照実装間の時間であり、最適化された原著実装との速度差は推定できない。

## 実験2　長さ未知の反復と部分一致

    julia --startup-file=no --threads=1 paper/benchmark/unknown_lengths.jl /tmp/motif-results

80点の整数列（値域0–12）に4・7・11点のいずれかの主題を4回配置する。最初の2回は同一、第3の出現では第2音を7から9、第4の出現では7から12に変える。開始位置・背景・追加音を8個のseedで生成する。固定窓対照法は非重複ペアが存在できる全長2–40を走査し、クラスタ法も同じ範囲の出力を採点対象にする。

unknown_lengths.csv の hit は指定した二つの開始位置が同じ長さの反復として出力されたかを表す。exact_theme、shared_suffix_2、shared_suffix_full は高いほど期待通り。different_four は大きい変形を含む4音の誤統合なので低いほどよい。shift_two_theme は許容度の感度として別掲する。主題長4では二つのsuffix検査が同じ区間を指すため、項目を合算しない。背景の自然な反復には正負のラベルを付けず、これらの条件付き検出率を系列全体の適合率として解釈しない。共通の出力は開始位置のペアであり、木の親子リンクそのものは評価していない。時間と累積割当量は各probe行に同じ値が入る。実験1と同じく各入力で全方式をウォームアップし、3回測定する。

実験1にも ratio=0.1 を追加した。元の値域32–96と実験2の0–12を区別して、同じ絶対差2への応答を確認できる。両実験では背景や主題も異なるので、実験間の差を値域だけの効果には帰属できない。

## 実験3　到着順のストリームで未知長の反復を検出する

    julia --startup-file=no --threads=1 paper/benchmark/streaming.jl /tmp/motif-results

値域0〜12の乱数背景と周期7の背景を使う。系列の序盤と終盤に同じ長い主題を置き、中間には短い冒頭だけを置く。主題長はシードごとに異なる。検出器は正解の長さと位置を受け取らず、各点を到着順に処理する。周期背景では頻繁に一致する候補が更新に与える負荷も見える。乱数背景は256・1024・4096点、周期背景は256・384・512点とする。ローカルでコマンド末尾に `--stress` を付けると、周期背景の1024点も測る。シードは2種類、計時は各3回。

クラスタ法は本番の逐次追加APIを使い、閾値0と0.1を試す。比較法は固定窓のRMS距離を到着ごとに更新する。新しい点の差の二乗を足し、窓から外れた点の差の二乗を引く。過去の全窓ペアを毎回計算し直す必要はない。窓長は2〜64の全整数、または同範囲の9長を測定前に固定する。両方の比較法の距離半径は0とする。全手法で過去の入力を保持する。クラスタ法の探索長に上限は設けない。

- `stream_detection.csv` の `delay_points` は、後の出現を読み終えてから、二つの出現を同じ長さで検出するまでの到着点数。0は完了時点での検出、-1は完了後16点までに未検出を示す。クラスタ法では該当する開始位置が同じクラスタに入った時点を調べる。固定半径法では新しい窓が完成した時点でそのペアを照合する。差分で維持する距離は完成後に変わらない。指定した2ペアを追跡するため、背景の誤検出率や木の親子関係の復元率は集計の対象外。
- `stream_updates.csv` は更新時間の中央値・p95・最大値と、最後の状態の保持バイト数を記録する。Juliaは1スレッド。両背景で逐次更新と検出確認を事前実行し、手法の順序を固定乱数で入れ替える。計時は点の受け渡しから内部更新までで、正解照合と全出現の列挙は計測区間の外に置く。比較法は最新窓の全一致を数え、クラスタ法はクラスタ所属を保持する。保持量はJuliaの `Base.summarysize` による概算で、ピークRSSとは測っている量が異なる。

### 計算量と測定の限界

実験2の総当たり半径探索では、長さ `w` ごとに最大二次個の窓ペアがあり、ペアごとに `w` 点の距離を求める。系列長 `N` に対して長さ2から `floor(N/2)` まで探索すると、この実装の計算量は Θ(N⁴) になる。長さが `N` に比例し、かつ `N/2` から離れた範囲だけでも、線形個の窓長にそれぞれ二次個の非重複ペアがある。

実験3の逐次半径探索では、窓長集合を `W`、取り込んだ点数を `t` とすると、1点の更新は O(t·|W| + Σw)（和は `w∈W`）。既存ラグは定数時間で更新でき、新しく使えるラグは各窓長あたり高々1本で、その初期化に `w` 点を使う。バッファ拡張を含む保持量は O(t·|W|)。全長を扱うため `|W|` を系列長に比例させると、1点の更新の上限は二次になる。

クラスタ法は前回の延長候補と所属情報を再利用する。1点あたりの仕事は、その時点の候補数、所属する開始位置の数、照合する子クラスタの数、代表列を再構築するコストに依存する。根クラスタの照合と、定期的な圧縮処理も発生する。周期的な入力では長い候補と多数の所属位置が同時に残りうる。乱数や周期データの実測から一般の最悪計算量を決めることはできない。論文では保証できる上界と、今回測った入力での増え方を区別する。全長の非重複一致ペアを明示列挙する方式では、定数系列だけでも結果が Θ(N³) 件になる。クラスタ表現の更新時間と、その全ペア展開の時間は別の量である。

## 実験4　長さ上限を指定しないオンライン変奏検出

    julia --startup-file=no --threads=1 paper/benchmark/long_variants.jl /tmp/motif-results

乱数背景の序盤と終盤に、129音または257音の主題を置く。各長さで2シードを使い、同じシードでは背景・主題・挿入位置をそろえる。後の出現には同一の対照、冒頭・中央・末尾の一音を3または12ずらす条件、全音を12ずらす負例を用意する。両手法には主題長・開始位置・最大探索長を渡さず、1音ずつ与える。ローカルで別の出力ディレクトリを指定し、末尾に `--stress` を付けると513音の条件を測る。

全長照合は新しい音で終わる部分列を、過去にある同じ長さの非重複部分列とすべて比較する。開始位置の差を固定して末尾から差の二乗を足し、各長さのRMS距離を判定する。クラスタ法は各点が単音の設定で短い一致を伸ばし、クラスタへの所属で検出を判定する。値域を32〜96に固定すると、この実験の一音同士の正規化距離は音高差の絶対値を64で割った値になる。クラスタ法の閾値を0、2/64、4/64とし、二つの実データ窓を直接比較した場合のRMS許容値0、2、4を全長照合に使う。クラスタ法の代表列との照合や途中の候補選別は、この対応づけのあとも結果に影響する。

- `long_variant_detection.csv` は主題全体、一音だけを変えた場合の変更前・変更後それぞれの最大完全一致区間（2音以上）の検出遅延を記録する。0は完了時に検出、-1は完了後16点までに未検出。全音をずらす負例は絶対音高での比較を想定する。採点対象は指定位置のペアで、背景全体の誤検出率は計測しない。時間伸縮や挿入・削除も対象外。
- `long_variant_updates.csv` は実験3と同じ更新時間と最終状態の保持量を記録する。全長照合は最新端でのヒット数を求め、採点時には指定ペアの距離を読み直す。クラスタ法は所属を保持する。出力の全ペア列挙と正解照合を時間に含めない。

全長照合は到着済みの点数を `t` とすると、各ラグで長さ2から非重複の上限まで走査するので1更新あたり Θ(t²)、全 `N` 点で Θ(N³)、保持量 O(t)。全長を逐次照合する参照実装との比較であり、この課題に対する計算量の下界や他のアルゴリズムに対する性能は示さない。クラスタ法の更新時間は今回の乱数背景での値で、周期背景での負荷は実験3を参照する。

## 実験5　反復伴奏・主題・途中の動機を同じ曲で拾う

    julia --startup-file=no --threads=1 paper/benchmark/musical_structure.jl /tmp/motif-results

下声と上声を同じ時刻に1点ずつ渡す。両手法で声部は既知とし、それぞれ独立に照合する。合成データは256点・3シード。下声では `C–G–E–G` の型が中断を挟む2区間に現れる。上声では23・51・83点のいずれかの主題が戻り、後の出現の中央1点だけを3半音ずらす。主題の途中4点を過ぎたところから始まる6点の動機は、二つの主題中と、独立した箇所に出現する。下声に周期を注入しない対照でも上声は同じ。検出器に出現長や位置を渡さない。

クラスタ法と、各長さの距離条件を満たしたペアから連結成分を逐次作る全長照合を比較する。両者は専用の声部ごとの許容値を持ち、下声は完全一致、上声はRMS 2半音相当とする。全長照合の追加条件では、同じ到着時刻・同じ開始位置差で複数の長さが閾値を満たす場合、最長のペアだけを新規登録する。先に登録した短いペアは保持する。この条件でも距離判定は全長に行う。削減するのはグループ登録であり、クラスタ法の探索自体を枝刈りした場合の性能とは区別する。

- `musical_structure_detection.csv` は、主題全体、主題内の動機のペア、独立した動機との2ペア、伴奏の開始（最初の2周期の照合）と区間全体を記録する。区間全体は、同じグループから周期幅ずつ連続する出現をつなぎ、周期幅と両端が正解に一致したかを採点する。開始位置差が幅以上のペアを採点する。delay_points は後の出現完了から最初の検出までの点数で、-1は完了後16点以内に未検出。区間全体は最終状態で採点する。
- `musical_structure_updates.csv` は両声部を合わせた1時刻の更新時間、最終状態の保持量、非重複の2出現以上を持つグループ数、下声から得た区間候補の数を記録する。候補数には周期の倍数や位相違いも含む。すべての自然な反復には正解を付けていないため、候補数を誤検出数とは扱わない。区間の読み出しと採点は更新時間の計測外。3回計時し、手法順は固定乱数で入れ替える。

実曲の確認にはモーツァルト K.545 第1楽章の第1〜4小節と第42〜45小節を使う。16分音符の格子に保持音を展開し、休符と抜粋間の区切りには予約値32を用いる。途中の小節は省略し、2区間の間に16点の区切りを挿む。トリルは譜面の主音を使う。戻りはハ長調からヘ長調への移調なので、原音高の入力と、戻り側を手動で5半音下げた入力を別々に測る。後者は調を既知とした確認であり、未知の調や音源からの声部分離は評価しない。実曲の採点は主題の戻りと各抜粋冒頭の伴奏区間に限る。

実曲の音高・音価は Alejandro Sierra の [Mutopia 版（2013-09-01-998）](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=998) に基づく。実験コード内の当該譜例の転記は同じ [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) で提供する。

実験6は registration.jl で3主題長×12シードの登録幅、直接RMS、所属、伴奏候補数と代表列の診断を出力する。ローカル結果は results/registration-local/ に収録した。

## 実験7　同じ開始位置を延長したときの分岐

    julia --startup-file=no --threads=1 paper/benchmark/prefix_branches.jl /tmp/motif-results

188音の履歴に32音の出現を4つ置く。4音までABCD、5〜12音はABとCD、13音以降はAB・C・Dを正解とする。完全一致、BとDの一部を1半音動かす条件、先頭だけをA〜Dで0・2・4・6半音動かす条件を用意した。最後の条件は、四者を同じ主題から生成したというラベルと、直接距離での全ペア一致を区別するためのもの。3つの背景・旋律シードで、4出現の全24順列を実行する。開始位置は検出器には渡さず、問い合わせ時に4か所を指定する。真の分岐長は問い合わせにも渡さない。最後の出現を読み進めながら各長さで6ペアの所属を照合し、終了時にも幅2〜32の全履歴を読む。

比較法は全ての位置差について差の二乗の累積和を逐次更新する。ある開始位置ペアの任意幅の距離は2回の配列参照と減算で求まる。問い合わせ時に、指定された4出現の間だけで、前の幅で同じ組にいたものから閾値内のペアを連結する。分かれた組は再結合しない。近さの連鎖で直接距離が閾値外の2出現も同じ組になりうる。クラスタ法は全系列で作った代表列ベースの木から4出現を読み出す。両者のグループ定義と事前の仕事量は異なる。全ラグ累積和は到着済みの長さtに対し更新O(t)、保持O(t²)。時間は各実行の更新p95と最終履歴の読み出し1回を別々に記録する。直前にも逐次照会した状態での計時である。

[入力系列と局所実測](results/prefix-local/)の streams.csv は音列とA〜Dの開始位置（0始まり）を含む。prefix_branches.csv は1行1方式・1入力。full_history は最終時点の全幅・全ペアの一致、live_history はそれぞれの幅が出そろった時点での一致を表す。全体から未知の出現を列挙する速度や、すべてのデータに対する木の正しさはこの実験の対象外。

### Blind approximate motif discovery

Run **LoCoMotif discovery benchmark** manually on GitHub Actions. Each of 12
seeded monophonic pieces contains two independent phrases (6–10 and 23–41
notes), each inserted three times in random order among random pitches.
Each occurrence changes pitches by one semitone at distinct positions. Both
detectors receive only pitches. Seeds, starts, family count and planted lengths
are unavailable to the discovery calls. There is no branch score.

The Julia manager ingests notes sequentially with its fixed two-semitone RMS
radius and exports occurrence groups with widths 4–48, including nested
groups. LoCoMotif 0.2.0 analyzes the entire piece, globally z-normalized, with
representative lengths 4–48, rho 0.7, time warping enabled, zero overlap and
no limit on the number of sets. Warped occurrences can have different widths.
These fixed settings compare two complete discovery procedures on pitch
perturbations; the fixture does not test tempo changes or transpositions.

For each predicted and planted group, one-to-one interval matching counts
occurrences with intersection-over-union at least 0.5 (zero-based, end
exclusive). At least two matched occurrences are required to identify a
repeat. A second one-to-one assignment between groups maximizes credited
occurrences. In scores.csv, short and long are recovered occurrence counts
(out of three each). Recall divides total credit by six; precision divides it
by all reported occurrence memberships, including unmatched or redundant
groups. F1 is their harmonic mean. Unplanted patterns can occur by chance:
precision measures how selective the output is for the two annotated targets.
The full cluster tree naturally emits many overlapping windows; the score
describes the exported groups without a learned ranking or pruning stage.

The one-thread wall time includes preprocessing, discovery, and materializing
all output groups, after one warm-up per detector. It excludes imports, file
I/O and scoring. Each piece is processed three times; scores.csv reports the
median in milliseconds. The workflow summary averages per-piece scores and
times. The artifact includes pitches, ground truth, predicted groups, package
versions and timings for independent inspection.

### Ranked motif retrieval (manual workflow)

**Ranked motif retrieval** runs the same two-semitone incremental and exhaustive
all-length group detectors on the 12 independent-phrase fixtures of Table 4
(export widths 4–48) and the melody of the paired Table 3 fixtures (12 seeds
at each theme length 23, 51 and 83, export widths 4–128). In the latter,
both themes contain the six-note target and a third occurrence is isolated.
The three lengths reuse each seed's context. Only pitches enter discovery.

For ranking, both exports use identical rules. A group is hidden when all
its occurrences are covered by a longer group at the same relative offset
with exactly the same occurrence set after translation. Additional isolated
occurrences therefore prevent suppression by that longer group. Sort by
width × (number of distinct starts − 1), then by more starts, greater width,
and lexicographically earlier starts. This fixed heuristic favors the number
of repeated notes; it uses no annotations.

The summary counts pieces with both complete families in distinct groups.
rank-scores.csv also records short and long separately, raw and retained group
counts, and budgets 1, 5, 10 or all (unfiltered export). Full recovery requires
distinct predicted intervals for every planted occurrence, including the
isolated short occurrence; extra members are allowed. Both exact endpoints
and interval IoU ≥ 0.5 are reported. Joint recovery at budget 1 is zero by
definition; its individual family scores are informative.

### Cluster boundary selection

Run **Cluster boundary selection** manually to compare the published longest
representative with pitch-based boundary selection on the same fixed-width
cluster export. Seeds 1–12 reproduce the original pieces; 13–36 are a separate
set from the same generator. Within each maximal aligned group, keep all
contained raw boundaries with the same occurrence alignment. Select the raw
candidate maximizing the sum, over its notes, of four minus the mean squared
pitch difference across distinct occurrence pairs (semitones squared).
The cutoff uses the existing two-semitone tolerance. Maximizing this additive
score lets consistent interior notes offset an isolated variation. Ties favor
longer, then earlier intervals. Each maximal group remains one displayed item;
incomparable maximal groups may share alternatives. The expand score counts
accessible unique raw boundaries. Truth is used only to score and diagnose.
The artifact contains item-to-alternative mappings, per-piece scores, and
left/right overhangs with per-note pairwise RMS for maximal groups covering
the exact annotated long trio. This experiment uses scalar aligned groups.
