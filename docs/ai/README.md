# 自動作曲・時系列クラスタリング（AI向け）

変更対象のHTTPメソッド・パスからアクション契約を引く。共有managerや応答形式を変更する場合は、下の経路で書き手と読み手を両方確認する。

| 調べたい経路 | 順に読む文書 |
|---|---|
| 数列に1点足して表示する | [数列の中から繰り返しを見つける](actions/analyse.md) → [部分列クラスタが成長する仕組み](domains/clusters.md) → [圧縮spanの結合・分割と代表列](domains/storage.md) → [ClustersRollの一行と一つの長方形の読み方](domains/clustersroll.md) |
| 次の数を選ぶ | [Complexity と Surprise に沿って数列を伸ばす](actions/generate.md) → [候補の仮追加と複雑度の採点](domains/metrics.md) |
| 作曲して再生する | [生成グリッドと保存用JSONの往復](domains/payload.md) → [初期コンテキストから多声曲を作る](domains/composition.md) → [声部の増減、ID、タイ](domains/streams.md) → [Dissonanceと短期記憶](domains/stm.md) → [演奏イベントから最終WAV、ブラウザ再生まで](domains/audio.md) → [楽器音と歌声の信号処理](domains/synthesis.md) |
| 歌声を付ける | [歌声トークンの実測値を表示する](actions/voice_inventory.md) → [歌詞トークン、音響埋め込み、VOICEVOX](domains/voice.md) → [演奏データからWAVを作る](actions/render_polyphonic.md) |
| 既存曲を解析する | [楽譜を解析用の時間格子に変換する](domains/musicxml.md) → [楽譜解析ジョブの状態と保存先](domains/jobs.md) → [保存済みの解析結果を取得する](actions/analyse_music_job_result.md) → [画面、パラメータ編集、結果の受け渡し](domains/frontend.md) |
| フレーズを探して譜面を見る | [ASAPから検索対象のフレーズを作る](domains/seed.md) → [InfluxDBの準備と部分列検索](domains/search.md) → [検索の一致を楽譜の色で示す](actions/get_xml.md) → [一致点から楽譜表示に戻る](domains/score-display.md) |
| 公開・別マシンで生成する | [本番イメージ、warmup、公開開始](domains/deployment.md) → [生成をGitHub Actionsに渡す](actions/dispatch_generate_polyphonic.md) → [GitHub Actionsでの生成と継続検証](domains/actions.md) |

## 生成と分析の使い分け

| 目的 | アクション | 実測値の場所 |
|---|---|---|
| 1本の数列を少しずつ変奏する | [generate](actions/generate.md) の Mix 各方式 | `profile` |
| 数列の反復位置を探す | [analyse](actions/analyse.md) | クラスタのみ |
| 多声曲を作る | [generate_polyphonic](actions/generate_polyphonic.md) または [Actions へ送信](actions/dispatch_generate_polyphonic.md) | 生成結果の `profileComparison` |
| 楽譜を採点する | [同期解析](actions/analyse_music.md) または [ジョブ開始](actions/analyse_music_job_start.md) → [結果取得](actions/analyse_music_job_result.md) | `profile_recency` 指定時の `dimensions` 内の `profile` |

[Z の採点](domains/metrics.md)は単系列の Mix と音楽の生成・分析で共通。予測を外す際に元の音型を保つ変奏処理は単系列の Mix だけで使う。

## 公開アクション

| HTTP | 処理 |
|---|---|
| `GET /api/health` | [内部APIの起動を確認する](actions/health.md) |
| `GET /api/features` | [画面に公開する機能を決める](actions/features.md) |
| `POST /api/web/time_series/voice_inventory` | [歌声トークンの実測値を表示する](actions/voice_inventory.md) |
| `POST /api/web/time_series/analyse` | [数列の中から繰り返しを見つける](actions/analyse.md) |
| `POST /api/web/time_series/analyse_music` | [MusicXMLを同期解析する](actions/analyse_music.md) |
| `POST /api/web/time_series/analyse_music_job_start` | [解析を受け付ける](actions/analyse_music_job_start.md) |
| `POST /api/web/time_series/analyse_music_job_status` | [解析の進捗を読む](actions/analyse_music_job_status.md) |
| `POST /api/web/time_series/analyse_music_job_cancel` | [解析の中止を要求する](actions/analyse_music_job_cancel.md) |
| `POST /api/web/time_series/analyse_music_job_result` | [保存済みの解析結果を取得する](actions/analyse_music_job_result.md) |
| `POST /api/web/time_series/asap_musicxml_sources` | [解析可能なASAP楽譜を列挙する](actions/asap_musicxml_sources.md) |
| `POST /api/web/time_series/generate` | [Complexity と Surprise に沿って数列を伸ばす](actions/generate.md) |
| `POST /api/web/time_series/generate_polyphonic` | [複数の声部を一歩ずつ作曲する](actions/generate_polyphonic.md) |
| `POST /api/web/time_series/query_db` | [入力に似た区間をDBから探す](actions/query_db.md) |
| `POST /api/web/time_series/dispatch_generate_polyphonic` | [生成をGitHub Actionsに渡す](actions/dispatch_generate_polyphonic.md) |
| `POST /api/web/time_series/get_xml` | [検索の一致を楽譜の色で示す](actions/get_xml.md) |
| `POST /api/web/time_series/get_note_positions` | [音符の譜面内位置を読む](actions/get_note_positions.md) |
| `POST /api/web/time_series/map_note_positions_to_db_points` | [フレーズ内の番号から音符を引く](actions/map_note_positions_to_db_points.md) |
| `POST /api/web/supercolliders/render_polyphonic` | [演奏データからWAVを作る](actions/render_polyphonic.md) |
| `POST /api/web/supercolliders/render_audio` | [完成したWAVを取得する](actions/render_audio.md) |
| `DELETE /api/web/supercolliders/cleanup` | [レンダー用の一時領域を片付ける](actions/cleanup.md) |

## ドメイン別の解説

- [部分列クラスタが成長する仕組み](domains/clusters.md)
- [候補の仮追加と複雑度の採点](domains/metrics.md)
- [初期コンテキストから多声曲を作る](domains/composition.md)
- [声部の増減、ID、タイ](domains/streams.md)
- [Dissonanceと短期記憶（STM）](domains/stm.md)
- [楽譜を解析用の時間格子に変換する](domains/musicxml.md)
- [楽譜解析ジョブの状態と保存先](domains/jobs.md)
- [InfluxDBの準備と部分列検索](domains/search.md)
- [一致点から楽譜表示に戻る](domains/score-display.md)
- [歌詞トークン、音響埋め込み、VOICEVOX](domains/voice.md)
- [演奏イベントから最終WAV、ブラウザ再生まで](domains/audio.md)
- [ClustersRollの一行と一つの長方形の読み方](domains/clustersroll.md)
- [画面、パラメータ編集、結果の受け渡し](domains/frontend.md)
- [本番イメージ、warmup、公開開始](domains/deployment.md)
- [GitHub Actionsでの生成と継続検証](domains/actions.md)
- [生成グリッドと保存用JSONの往復](domains/payload.md)
- [楽器音と歌声の信号処理](domains/synthesis.md)
- [圧縮spanの結合・分割と代表列](domains/storage.md)
- [ASAPから検索対象のフレーズを作る](domains/seed.md)
- [実行入口と処理の全体像](domains/architecture.md)

[対になる目次](../human/README.md)
