# 3.4.0 以降 検討中（未確定）

`docs/PLANNED-3.3.0.md` と同じ方針: 実装するか・どう組み込むかは着手時に詰める。実ソースの `file:line` 引用で裏付け、推測で書かない。公開ドキュメント（`public_docs/`）には予定している内容は書かない。

| # | 機能 | 対応状況 | 実現可能性 | 難易度 | 工数目安 |
|---|---|---|---|---|---|
| 1 | 全画面アプリ使用中はガジェットを非表示にし、マウス接近で再表示する | 完了 | 高（実装済み） | 中（判定の除外条件と実機確認が中心） | 2〜3日 |
| 2 | ガジェットウィンドウの不透明度の指定（100%〜10%、10% 刻み） | 未着手 | 高 | 低 | 0.5日 |
| 3 | 見張り番（CPU・メモリの急増、ネットワークの接続・切断、ディスクの空き容量不足を Windows の通知で知らせる） | 未着手 | 高（通知・急増検知・接続状態の取得は実機確認済み。切断の検知と常時監視の負荷は未確認） | 中（常時監視の負荷と通知条件の調整が中心） | 3〜5日 |
| 4 | PDH の型・API 宣言を共通ユニットにまとめる（収集ユニット 6 本の重複解消） | 未着手 | 高 | 低（宣言の移動のみ。動作は変えない） | 0.5日 |
| 5 | CPU 使用率のフレームごとの取得を軽くする（PDH を毎フレーム集めない） | 未着手 | 高 | 低〜中（値の見え方をタスクマネージャーと照合し直す） | 0.5〜1日 |
| 6 | 縦型スキン「積層ミキサー」の追加 | 未着手 | 高（既存の定義形式で作れる見込み。試作は未実施） | 低（画像と定義の作成。本体改修なし） | 1日 |
| 7 | 縦型スキン「シグナルタワー」の追加 | 未着手 | 中（レンズの発光と透過の見え方は未確認） | 中（画像の作り込みが中心） | 2〜3日 |

**優先順位の理由:**
- **1**: 利用者に直接効く新機能で、本版の最優先。
- **2**: 利用者に直接効く小さな表示オプション。
- **3**: 利用者に直接効く新機能。範囲が広いため 1・2 の後。
- **4**: 動作を変えない整理で、以降の収集ユニットの修正の土台になる。
- **5**: 値の算出を変えるため、4 の後に単独で照合する。
- **6・7**: 画面の左右に置くためのスキンの追加。本体の機能と独立して作れるため後に回す。6 の方が簡単なため先。

## 1. 全画面アプリ使用中の非表示とマウス接近での再表示

### 仕様

- 既定は OFF。オプション画面の「全般」タブ「ウィンドウ」カードで有効にする（[uOptionsForm.dfm:122](../src/uOptionsForm.dfm#L122)）。設定キーは `[General] HideOnFullScreen`（[uSettings.pas:442](../src/uSettings.pas#L442)）。
- 対象はガジェットがあるモニターの全画面だけ。約 1 秒ごとに判定する（[uMainForm.pas:1025](../src/uMainForm.pas#L1025)）。
- 判定は Z 順で最初の対象ウィンドウがモニター全体を覆うかで行う。覆わないウィンドウは、最前面でなくタイトルバーか大きさ変更の枠を持つものだけを判定に使う（[uFullScreen.pas:59](../src/uFullScreen.pas#L59)）。排他的フルスクリーンとプレゼンテーションモードは `SHQueryUserNotificationState` で補う（[uFullScreen.pas:100](../src/uFullScreen.pas#L100)）。
- 全画面になると短いフェードの後に非表示にする。カーソルがガジェットの周囲 32 DIP に入るとフォーカスを奪わずに最前面で表示し、離れて 1 秒で再び隠す。カーソルが非表示の間は表示しない（[uMainForm.pas:1072](../src/uMainForm.pas#L1072)）。
- ドラッグ中、メニュー表示中、オプション画面を開いている間は隠さない。トレイアイコンのダブルクリックや二重起動で呼んだ場合は 5 秒間表示する（[uMainForm.pas:654](../src/uMainForm.pas#L654)）。

### 実機で未確認

- ゲーム（枠なし・排他的フルスクリーン）、複数モニター、タスクバーを自動的に隠す設定、管理者権限で動くアプリの全画面。

## 2. ガジェットウィンドウの不透明度の指定

### 決定事項

- 既定は 100%（現行と同じ見た目）。100%〜10% を 10% 刻みで、プルダウンから選ぶ。
- 対象はガジェットウィンドウだけ。トレイアイコンは変えない。ダッシュボード・オプション画面・結果窓・ホバーチップも対象外。

### 現状（実ソース確認済み）

- ウィンドウは透過色（`TransparentColor`、[uMainForm.pas:1186-1187](../src/uMainForm.pas#L1186)）を使っている。`AlphaBlend` は全画面中の非表示のフェードだけで使う（[uMainForm.pas:1090](../src/uMainForm.pas#L1090)）。
- オプション「表示」タブの表示倍率カード `CardDisplayScale`（[uOptionsForm.dfm:310](../src/uOptionsForm.dfm#L310)）の下に置く。
- 表示系の設定キーは `[General]`（[uSettings.pas:448](../src/uSettings.pas#L448) の `Scale`）。

### 方針

- 設定キー `[General] Opacity`（既定 100）。読み込み時に 10〜100 に丸める。
- ラベルは「不透明度」（100% が通常表示）。文字列は `uAppStrings.pas` に JA/EN で足す。
- `ApplySettingsToUi`（[uMainForm.pas:667](../src/uMainForm.pas#L667)）で `AlphaBlend`／`AlphaBlendValue` を設定する。100% のときは `AlphaBlend` を使わない。
- 全画面中の非表示のフェードは、この不透明度を起点にする。フェード後と再表示の `AlphaBlend := False` も、この値に戻す処理に置き換える。

### 実機で見ること

- 全ガジェットスキンで、透過色で抜いた部分が保たれたまま全体が薄くなること。
- 10% でもドラッグ・右クリックができること。
- 「常に手前に表示」の切替・表示モード切替の後も値が保たれること。
- オプション画面の「表示」タブが 125／150／200% DPI で収まること。

## 3. 見張り番（状況の通知）

### 決定事項

- 既定は OFF。オプション画面で有効にする。
- 通知は次の 3 種類。
  - CPU: 1 つのアプリ（同名プロセスの合算）が、しきい値以上を 30 秒続けた。しきい値は低・中・高から選ぶ。
  - メモリ: 1 つのアプリが 1 分で 1 GB 以上増えた。
  - ネットワーク: 接続・切断の状態が 5 秒以上続いた。
- 同じ内容の通知は 10 分間出さない。
- ディスクの空き容量不足の通知は、独自のスイッチ（既定 OFF）を持つ。
  - 文面は「C ドライブの空き容量が 10% 未満です」の形。
  - しきい値はドライブ容量に対する空きの % で、全ドライブ共通。5／10／15／20% から選び、既定は 10%。
  - 通知するのは、DiskLED 起動時にしきい値を下回っている場合と、動作中にしきい値を割った時だけ。下回ったままでは繰り返さない。
  - 対象は固定ドライブすべて。ドライブごとの ON/OFF は持たない。
- 通知をクリックすると、CPU・メモリはダッシュボードの「プロセス」ページを開く。直近 20 件の通知の記録を同ページに表示する（メモリ上のみ。保存しない）。

### 現状（実ソース確認済み）

- 通知は更新のお知らせで使っている `TTrayIcon.ShowBalloonHint`（[uMainForm.pas:1991](../src/uMainForm.pas#L1991)）を流用できる。表示中のトレイアイコンを選ぶ必要がある。クリック処理 `TrayBalloonClick` は更新ページ固定（[uMainForm.pas:2031](../src/uMainForm.pas#L2031)）なので、通知の種類で分ける。
- `TProcessCollector` はプロセスページ表示中だけ動き（[uProcessCollector.pas:669](../src/metrics/uProcessCollector.pas#L669) `SetActive`）、ダッシュボードが所有する。常時監視には、MainForm 側が持つ監視用の収集が要る。
- ネットワーク接続状態の監視は無い。

### 検証結果（実機: Windows 10 Home 19045・4 論理コア・非昇格）

- `NotifyIcon` の通知は表示イベント（`BalloonTipShown`）が返る。
- テスト用プロセスの CPU（約 24%＝1 コア分）とメモリ（約 66 MB→664 MB）の増加を 2 秒間隔で捉えた。
- Network List Manager（`INetworkListManager`）で接続中・インターネット到達可を取得できる。
- PDH `\Process V2(*)` はこの OS に無い（`PDH_CSTATUS_NO_OBJECT`）。`\Process(*)` の `% Processor Time`・`Working Set - Private`・`ID Process` は追加・収集できる。

### 方針

- 空き容量は約 1 分ごとに `GetDiskFreeSpaceEx` で読む。対象は `GetDriveType` が `DRIVE_FIXED` のドライブで、`subst` で作ったドライブは除く。しきい値の前後で通知が繰り返さないよう、しきい値＋1% まで回復してから再び通知の対象にする。
- 監視は 5〜10 秒間隔のワーカースレッドで、有効な時だけ動かす。収集処理は `uProcessCollector` のものを共用する。
- 接続状態は `IsConnectedToInternet` を監視スレッドで読む。
- 判定（しきい値・継続時間・再通知の抑止）は収集と分けたユニットに置く。
- プロセス名の取得失敗やプロセスの終了・再起動を、急増と誤判定しない。

### 実機で見ること

- Wi-Fi／LAN の切断・再接続、スリープ復帰で、通知が 1 回ずつ出ること。
- 空き容量の通知が、起動時と下回った時に 1 回ずつ出ること。複数ドライブが同時に下回る場合に通知が失われないこと。
- 常時監視を ON にした時の DiskLED 自身の CPU 使用率とメモリ。
- 通常の利用（ブラウザ、インストーラー、ビルド、ウイルススキャン）で、通知が出すぎないこと。
- 全画面中の通知の扱い（Windows が抑止する場合がある）と、トレイ LED のみ表示・ドライブ別 LED 表示でも通知が出ること。
- Store 版でも通知が出ること。

## 4. PDH の型・API 宣言を共通ユニットにまとめる

### 現状（実ソース確認済み）

- `TPdhFmtCounterValue` 型と `PdhOpenQueryW`／`PdhAddEnglishCounterW`／`PdhCollectQueryData`／`PdhGetFormattedCounterValue` などの外部関数宣言が、収集ユニットごとに同じ内容で書かれている: [uCpuCollector.pas:110](../src/metrics/uCpuCollector.pas#L110)、[uDiskCollector.pas:107](../src/metrics/uDiskCollector.pas#L107)、[uGpuCollector.pas:94](../src/metrics/uGpuCollector.pas#L94)、[uDriveCollector.pas:62](../src/metrics/uDriveCollector.pas#L62)、[uMemCollector.pas:97](../src/metrics/uMemCollector.pas#L97)、[uProcessCollector.pas:220](../src/metrics/uProcessCollector.pas#L220)。
- 定数 `PDH_FMT_NOCAP100` も 2 か所で定義している（[uCpuCollector.pas:82](../src/metrics/uCpuCollector.pas#L82)、[uProcessCollector.pas:167](../src/metrics/uProcessCollector.pas#L167)）。

### 方針

- 新規 `src/metrics/uPdhApi.pas` に、型・定数・外部関数宣言をまとめ、各収集ユニットは `uses` で参照する。`DiskLED.dpr`／`DiskLED.dproj` に追加する。
- 各ユニット固有の型（`uMemCollector` の `TPdhRawCounter` など）も、PDH の API 型であれば共通ユニットへ移す。

### 実機で見ること

- ダッシュボードの全カード・プロセスページ・ドライブ別トレイ LED の値が変更前と同じであること（動作は変えない）。

## 5. CPU 使用率のフレームごとの取得を軽くする

### 現状（実ソース確認済み）

- メーター用の CPU 使用率は、毎フレーム PDH `\Processor Information(_Total)\% Processor Utility` を集めて読んでいる（[uCpuCollector.pas:329](../src/metrics/uCpuCollector.pas#L329)）。インスタンスは `_Total` だけだが、PDH はオブジェクト全体（コアごとの全インスタンス）を計算するため、コア数が多いほど 1 回の処理が重くなる。UI スレッドのタイマーで動く。
- 1 秒ごとの数値用には別のクエリで同じカウンタを集めており（[uCpuCollector.pas:389](../src/metrics/uCpuCollector.pas#L389)）、稼働時間（`GetSystemTimes`）も 1 秒ごとに取っている（[uCpuCollector.pas:371](../src/metrics/uCpuCollector.pas#L371)）。
- プロセスページの収集も同じオブジェクトを別に集めている（[uProcessCollector.pas:185](../src/metrics/uProcessCollector.pas#L185)）。

### 方針

- フレームごとの値は `GetSystemTimes` の稼働率に戻し、1 秒ごとのクエリで求めた「`% Processor Utility` ÷ 稼働率」の比を掛けてタスクマネージャーの基準に合わせる。PDH を集めるのは 1 秒に 1 回だけにする。

### 実機で見ること

- CPU メーターと数値が、同じ時刻のタスクマネージャーとおおむね一致すること（3.3.0 の照合と同じ手順）。
- 高い fps 設定でもガジェットの描画が引っかからないこと。

## 6. 縦型スキン「積層ミキサー」

### 決定事項

- Info Bar を縦にした構成の細いスキン。幅は Info Bar の高さと同じ約 16 px。グラフ・数値表示は持たない。
- デザインを揃えるため、Info Bar のパーツ画像を 90 度回転して流用する。
- バーは下から上へ伸びる 20 段。2 本組は左が Read／In／L、右が Write／Out／R。
- コンパクト: CPU バー、DISK と NET の LED、Ping、VOL。長さは Info Bar の幅（285 px）が目安。
- フル: CPU・MEM・SWAP バー、DISK と NET の速度バー、Ping、VOL。長さは 531 px が目安。
- ラベルは CPU／MEM／SWP／DSK／NET／PNG／VOL。

### 現状（実ソース確認済み）

- スキンは `assets/<id>/layout.cfg` を持つフォルダを走査して見つける（[uDisplayModes.pas:91-99](../src/view/uDisplayModes.pas#L91)）。追加にコードの変更は要らない。
- メーターはコマを縦に並べた画像の切り替え（`assets/LAYOUT.md`）。縦に伸びるバーはコマの絵で表せる。
- Info Bar の定義（`assets/infobar/layout.cfg`）が同じパーツ構成で、座標以外の参考になる。

### 方針

- バーは `InfoBar_LEDBarLR_Wide.png`（60×231、21 コマ）と `InfoBar_LEDBarLR.png`（60×105、21 コマ）を、コマごとに反時計回りに回転して縦に積み直す（回転後は 1 コマ 11×60 と 5×60）。LED と Ping の画像も同様に回転する。
- 背景は Info Bar の背景を素材にして組み直す。ラベルは回転させず、横書きで約 16 px の幅に収める。
- LED の 2 灯は横に並ばないため、上下に並べる。
- 回転と組み立てのスクリプトを `tools/` に置く。足りない素材の作り方は、実装を始める時に相談して決める。
- `tools/render_skin_gallery.py` の `SKINS` に追加し、`public_docs/` のスキン画像と説明を更新する。

### 実機で見ること

- 画面の左端・右端に置いた表示と、表示倍率 100〜200% でフル表示が画面の高さに収まること。
- コンパクトとフルの切り替えで、ウィンドウが画面外にはみ出さないこと。
- インストーラー・zip・MSIX に新しいフォルダが含まれること。

## 7. 縦型スキン「シグナルタワー」

### 決定事項

- 実物の積層信号灯を模した外観（黒いキャップ、横リブのある円筒レンズ、支柱、台座）。
- レンズは上から CPU（赤）、MEM（橙）、DISK（緑）、NET（青）、Ping（白）。色は項目を表し、明るさが負荷を表す。
- コンパクト（約 48×196）: タワーのみ。
- フル（約 48×330）: タワーの下に表示盤（CPU・MEM・SWAP の数値、CPU の推移グラフ、Read／Write／In／Out の LED）。

### 現状（実ソース確認済み）

- レンズの明るさは、`Cpu`・`Mem`・`DiskIoMeter`・`NetIoMeter` のコマ画像で表せる。`Ping` は 4 コマ（応答の段階）。数値表示は `Cpu`・`Mem`・`Swap` のみ、グラフは `[GraphFull]`（`assets/LAYOUT.md`）。
- ウィンドウの透過はカラーキー方式（[uMainForm.pas:1186-1187](../src/uMainForm.pas#L1186)）。半透明の縁取りや、窓の外へにじむ発光はそのまま描けない。

### 方針

- 透過部分との境目はぼかさない絵にし、発光はレンズの内側で表現する。
- 画像素材は画像生成 AI（Gemini など）で作る。Claude が詳細なプロンプトを作り、それを画像生成 AI に入力する。生成するのは大きな素材（筐体、レンズ、質感）までとし、縮小、切り抜き、点灯段階ごとのコマ作り、座標合わせは `tools/` のスクリプトで行う。掲載画像の扱いは項目 6 と同じ。消灯と点灯のレンズは同じ形の素材から作る。

### 実機で見ること

- 明暗の異なる壁紙で、輪郭のギザギザと色の残りが目立たないこと。
- 負荷の変化が明るさで見分けられること。Ping の 4 段階が白レンズで見分けられること。
