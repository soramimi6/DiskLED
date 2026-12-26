# 3.4.0 以降 検討中（未確定）

`docs/PLANNED-3.3.0.md` と同じ方針: 実装するか・どう組み込むかは着手時に詰める。実ソースの `file:line` 引用で裏付け、推測で書かない。公開ドキュメント（`public_docs/`）には予定している内容は書かない。

| # | 機能 | 対応状況 | 実現可能性 | 難易度 | 工数目安 |
|---|---|---|---|---|---|
| 1 | 全画面アプリ使用中はガジェットを非表示にし、マウス接近で再表示する | 未着手 | 高（判定 API は実機確認済み。ゲーム・動画・複数モニターは未確認） | 中（判定の除外条件と実機確認が中心） | 2〜3日 |
| 2 | ガジェットウィンドウの不透明度の指定（100%〜10%、10% 刻み） | 未着手 | 高 | 低 | 0.5日 |
| 3 | 見張り番（CPU・メモリの急増、ネットワークの接続・切断、ディスクの空き容量不足を Windows の通知で知らせる） | 未着手 | 高（通知・急増検知・接続状態の取得は実機確認済み。切断の検知と常時監視の負荷は未確認） | 中（常時監視の負荷と通知条件の調整が中心） | 3〜5日 |
| 4 | PDH の型・API 宣言を共通ユニットにまとめる（収集ユニット 6 本の重複解消） | 未着手 | 高 | 低（宣言の移動のみ。動作は変えない） | 0.5日 |
| 5 | CPU 使用率のフレームごとの取得を軽くする（PDH を毎フレーム集めない） | 未着手 | 高 | 低〜中（値の見え方をタスクマネージャーと照合し直す） | 0.5〜1日 |

**優先順位の理由:**
- **1**: 利用者に直接効く新機能で、本版の最優先。
- **2**: 利用者に直接効く小さな表示オプション。
- **3**: 利用者に直接効く新機能。範囲が広いため 1・2 の後。
- **4**: 動作を変えない整理で、以降の収集ユニットの修正の土台になる。
- **5**: 値の算出を変えるため、4 の後に単独で照合する。

## 1. 全画面アプリ使用中の非表示とマウス接近での再表示

### 決定事項

- 既定は OFF。オプション画面の「全般」タブ「ウィンドウ」カードで有効にする。
- 隠し方は非表示のみ（半透明で残す設定は持たない）。
- 対象はガジェットがあるモニターの全画面だけ。別のモニターの全画面では隠さない。

### 現状（実ソース確認済み）

- 全画面の検知は無い。
- 最前面は `FormStyle = fsStayOnTop`（[uMainForm.pas:638](../src/uMainForm.pas#L638)）に加え、`PollStayOnTop` が 2 秒ごとに `HWND_TOPMOST` を再設定する（[uMainForm.pas:944-984](../src/uMainForm.pas#L944)）。
- 周期処理は `TimerTick`（[uMainForm.pas:1141](../src/uMainForm.pas#L1141)）で、間隔は fps 設定（[uMainForm.pas:647](../src/uMainForm.pas#L647)）。
- 「常に手前に表示」の設定と UI は [uSettings.pas:436](../src/uSettings.pas#L436)・[uOptionsForm.dfm:114](../src/uOptionsForm.dfm#L114)。同じカードに並べる。

### 検証結果（実機・モニター 1 台・テスト用ウィンドウ）

- 枠なし全画面ウィンドウは、ウィンドウ矩形がモニター矩形（`rcMonitor`）を覆うかで判定できる。`SHQueryUserNotificationState` も `QUNS_BUSY`(2) を返す（通常時は 5）。
- 最大化ウィンドウは矩形がモニターを覆わず、誤判定しない（タスクバーを表示している状態）。
- レイヤードウィンドウは不透明度 0 でマウスが下へ抜ける。

### 方針

**判定**（新規ユニット、約 1 秒ごと）
- ガジェットのモニター上のウィンドウを Z 順に辿り、最初の対象ウィンドウがモニター全体を覆えば全画面とする。前面ウィンドウだけを見ると、別モニターを操作した時に判定が外れる。
- 除外: 自プロセス、非表示・最小化・cloaked、`WS_EX_TRANSPARENT`／`WS_EX_TOOLWINDOW`、デスクトップ（`Progman`／`WorkerW`）、モニターを覆わない最前面ウィンドウ、タイトルバー付きの最大化ウィンドウ。
- `QUNS_RUNNING_D3D_FULL_SCREEN`／`QUNS_PRESENTATION_MODE` は補助に使う。モニターを区別しないので、前面ウィンドウがガジェットのモニターにある場合に限る。

**非表示と再表示**
- 短いフェードの後、ウィンドウを非表示にする。`WindowHidden`（トレイのみ表示の設定）は変えず、保存もしない。
- 非表示中は `TimerTick` で `GetCursorPos` を読み、ガジェット矩形の周囲（32 DIP 程度、実機で調整）に入ったらフォーカスを奪わずに表示して最前面にする。離れて約 1 秒で再び隠す。
- カーソルが非表示の間（`GetCursorInfo`）は再表示しない。
- 非表示中はホバーチップも消し、`PollStayOnTop` を止める。
- ドラッグ中、右クリックメニュー表示中、オプション画面を開いている間は隠さない。

### 実機で見ること

- ゲーム（枠なし・排他的フルスクリーン）、ブラウザの動画全画面（F11・プレーヤーの全画面）、VOD アプリ、PowerPoint のスライドショー。
- 全画面中にフォーカスが奪われない、ゲームが最小化されないこと。
- 複数モニターで、ガジェットのモニターの全画面だけに反応すること。
- タスクバーを自動的に隠す設定で、最大化ウィンドウを全画面と判定しないこと。
- 管理者権限で動くアプリの全画面でも、判定と接近検知が働くこと。
- 排他的フルスクリーンでは、接近してもガジェットが重ならない可能性がある（OS の制約）。その際にゲーム画面が乱れないこと。

## 2. ガジェットウィンドウの不透明度の指定

### 決定事項

- 既定は 100%（現行と同じ見た目）。100%〜10% を 10% 刻みで、プルダウンから選ぶ。
- 対象はガジェットウィンドウだけ。トレイアイコンは変えない。ダッシュボード・オプション画面・結果窓・ホバーチップも対象外。

### 現状（実ソース確認済み）

- ウィンドウは透過色（`TransparentColor`、[uMainForm.pas:1024-1026](../src/uMainForm.pas#L1024)）を使っており、`AlphaBlend` は未使用。
- オプション「表示」タブの表示倍率カード `CardDisplayScale`（[uOptionsForm.dfm:302](../src/uOptionsForm.dfm#L302)）の下に置く。
- 表示系の設定キーは `[General]`（[uSettings.pas:441](../src/uSettings.pas#L441) の `Scale`）。

### 方針

- 設定キー `[General] Opacity`（既定 100）。読み込み時に 10〜100 に丸める。
- ラベルは「不透明度」（100% が通常表示）。文字列は `uAppStrings.pas` に JA/EN で足す。
- `ApplySettingsToUi`（[uMainForm.pas:636](../src/uMainForm.pas#L636)）で `AlphaBlend`／`AlphaBlendValue` を設定する。100% のときは `AlphaBlend` を使わない。
- 項目1 のフェードは、この不透明度を起点にする。接近で再表示するときもこの値に戻す。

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

- 通知は更新のお知らせで使っている `TTrayIcon.ShowBalloonHint`（[uMainForm.pas:1830-1844](../src/uMainForm.pas#L1830)）を流用できる。表示中のトレイアイコンを選ぶ必要がある。クリック処理 `TrayBalloonClick` は更新ページ固定（[uMainForm.pas:1865](../src/uMainForm.pas#L1865)）なので、通知の種類で分ける。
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
