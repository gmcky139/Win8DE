# Win8DE 改造ガイド

2026年12月15日確認 ｜ Arch Linux・Wayland・labwc ｜ 作業ブランチ `custom`

**見た目を変えるときは、まず描画しているプログラムを特定する。** アプリを囲む枠は主にlabwc、スタート画面などの部品は各プログラムのQML、画面の配置はkanshiが担当する。アプリが自分で描く枠にはlabwcの装飾設定が効かないことがある。

この資料はこのPCでの設定とフォークの実装を区別して記録したもの。相対パスは `~/Win8DE/` が基準。リンクはリポジトリ内の編集先に移動する。今後の変更案は「改良の優先順位」にまとめた。

## 最初に見る場所

| やりたいこと | 開く場所 | 反映の目安 |
|---|---|---|
| 閉じるボタンの位置、ショートカット、マウス操作を変える | [rc.xml](../assets/labwc3/rc.xml) | `labwc -r`。装飾は対象アプリを開き直す |
| 枠の色、影、メニューの配色を変える | [themerc-override](../assets/labwc3/themerc-override) | `labwc -r` |
| デスクトップの右クリック項目を変える | [menu.xml](../assets/labwc3/menu.xml) に `root-menu` を定義 | `labwc -r` |
| ログイン時に起動するものを変える | [autostart](../assets/labwc3/autostart) | 次のログイン |
| 日本語入力、キーボード配列、Qtの環境変数を変える | [environment](../assets/labwc3/environment) | 次のログイン |
| 左右のディスプレイを入れ替える | `~/.config/kanshi/config` | 起動中のkanshiに `kanshictl reload`、または再ログイン |
| スタート画面を別のモニターに出す | `~/.config/Win8Start/monitor.ini` の `Output` | Win8Startの再起動 |
| 壁紙の画像を変える | Win8SettingsのWallpaper、保存先は `~/.config/Win8Settings/settings.ini` | ファイル監視で更新。変わらなければ再ログイン |
| トラックボールの加速を調整する | `~/.local/bin/ergo-curve` | 「適用して保存」でrc.xml更新と再読み込み |
| ヘッドホンやマイクを切り替える | `pavucontrol` | 出力装置、入力装置、再生中のアプリごとに確認 |

## ログインからデスクトップが出るまで

~~~text
SDDM → labwc-win8 セッション → labwc
  ├─ environment   日本語配列、入力メソッド、Qtの設定
  ├─ rc.xml        ウィンドウ管理、入力、キー・マウス操作
  ├─ menu.xml、themerc-override
  └─ autostart     同時に複数のプログラムを起動
       ├─ kanshi、fcitx5
       ├─ Win8Wall、Win8Corner、Win8Start
       ├─ list-windows、Win8OSD-server、battery-daemon
       └─ swayidle → swaylock など
~~~

**現在のPC** では `/usr/share/wayland-sessions/labwc-win8.desktop` が旧パス `/usr/share/labwc3/` を指定する。SDDMがBashを通して起動するとき、`~/.bash_profile` の互換処理が個人設定に切り替える。現段階でこの処理を消すと旧設定に戻る可能性がある。

**フォークから再インストールした場合** は [セッション定義](../assets/wayland-sessions/labwc-win8.desktop) が [win8de-session](../assets/wayland-sessions/win8de-session) を起動する。個人側のrc.xml、environment、autostartが読めれば個人設定を、欠けていればシステム設定を使う。[link-config.sh](../link-config.sh) は既存の設定を上書きしない。

~~~text
~/.config/labwc3 → ~/Win8DE/assets/labwc3
~~~

このリンクは**実際に使っている設定そのもの**。ブランチ切り替えやマージでも中身が変わる。本家の確認に別の作業ツリーを使うと、稼働中の設定を保てる。

## 見た目と動作の担当表

QMLは主に描画・配置・アニメーション、C++は主にデータ取得・保存・画面への割り当てを担当する。両方に処理があるので、見た目だけを直すときはQMLから読む。

| 画面・機能 | 見た目 | 動作と保存先 |
|---|---|---|
| デスクトップ背景 | [Win8Wall/main.qml](../Win8Wall/main.qml) の画像、ぼかし、アニメーション | [main.cpp](../Win8Wall/main.cpp) が各画面に背景を作る。設定は `[Wallpaper]` の `Desktop` |
| スタート画面 | [Win8Start/main.qml](../Win8Start/main.qml) のタイル、上部、検索、アプリ一覧、電源ダイアログ | [main.cpp](../Win8Start/main.cpp) がアプリを列挙・起動。背景は `[Wallpaper]` の `Start`。タイル配置は `~/.config/Win8Start/launcher_tiles.json` |
| ライブタイル | [tiles/](../tiles/) 内の各 `tile.qml` | 個人側の `~/.config/Win8Start/tiles/` と区別。タイルによっては更新用のスクリプトもある |
| 四隅と時計 | [左上](../Win8Corner/main1.qml)・[右上](../Win8Corner/main2.qml)・[左下](../Win8Corner/main3.qml)・[右下](../Win8Corner/main4.qml) | [main.cpp](../Win8Corner/main.cpp) と `~/.config/Win8Corner/hotcorners.ini`。時計・日付の書式、Wi-Fi・Bluetoothアイコンは左下 |
| 起動中のウィンドウ一覧 | [Win8Running/main.qml](../Win8Running/main.qml) | [main.cpp](../Win8Running/main.cpp)、[list-windows](../list-windows/main.cpp)、`~/.config/list-windows/windows.ini`。Alt＋Tabは別系統 |
| PC設定 | [Win8Settings/main.qml](../Win8Settings/main.qml) | [main.cpp](../Win8Settings/main.cpp) が壁紙、色、四隅を保存。配色の変更が全アプリに反映されるわけではない |
| 音量・明るさ表示 | [Win8OSD/main.qml](../Win8OSD/main.qml) | [client](../Win8OSD/Win8OSD-client.cpp) が操作、[server](../Win8OSD/Win8OSD-server.cpp) が表示を担当。音量は現状 `amixer` のMaster |
| 通信・電池 | [Wi-Fi](../network/internet/main.qml)・[Bluetooth](../network/bluetooth/main.qml)・[電池](../battery/main.qml) | 各ディレクトリのC++と起動コマンドを確認。Wi-Fiは `winnm`、Bluetoothは `winbt` |
| ログイン画面 | [Win8Login/main.qml](../assets/SDDM/Win8Login/main.qml) | SDDM用。テーマのインストールと選択は別。現在選択中かは未確認 |
| ロック画面 | 現在は `swaylock -f` | Win＋Lはrc.xml、5分無操作とスリープ前はautostart。[Win8Lock](../Win8Lock/New/main.qml) を編集しても現在のロック画面には反映されない |

### ウィンドウ装飾を変えるとき

- **タイトルバーの構成** はrc.xmlの `theme/titlebar/layout`。現在は `icon:iconify,max,close`。コロンを境に左側と右側を指定する。フォント、角丸、影の有無も同じtheme内にある。
- **色や影** はthemerc-override。例として `window.active.title.bg.color` は操作中のタイトルバー、`window.inactive.title.bg.color` はそれ以外。ボタン画像を変える場合はテーマの配置先も確認する。詳しくは `man 5 labwc-theme`。
- **テーマ本体** はrc.xmlでVent、アイコンはcosmicを指定。以前の調査ではVentの実体を確認できていない。設定フォルダー直下の [themerc](../assets/labwc3/themerc) がそのまま使われるとは限らない。まず上書き設定で検証する。
- **アプリ内のボタンやツールバー** はQt、GTK、またはアプリ自身の設定。Firefoxなどが描くタイトルバーも同様。DolphinはQt/KDE、pavucontrolはGTK。Qt側では `QT_QPA_PLATFORMTHEME=qt6ct` を指定している。
- **右クリック** の動作はrc.xmlの `Root`、中身はmenu.xml。現状のmenu.xmlは主にウィンドウ用の `client-menu` を定義している。デスクトップに出るTerminal等を置き換えるなら `root-menu` を追加する。

## 現在の操作と機器

| 操作 | 現在の割り当て |
|---|---|
| 左Winキーを離す / Win＋W / Alt＋Tab | スタート / Win8Running / labwcの切り替え |
| Win＋Enter / F12 | QTerminal / ドロップダウン端末 |
| Win＋左ドラッグ / 右ドラッグ | ウィンドウ移動 / サイズ変更。どちらもWinを押したまま操作 |
| Win＋A / Win＋F / Alt＋F4 | 最大化切り替え / 全画面切り替え / 閉じる |
| Win＋L | ロック |
| 左上 / 右上 / 左下 / 右下 | Win8Running / Firefox / pcmanfm-qt（未導入） / Win8Start |
| Win＋P / Win＋E | pcmanfm-qt（未導入） / ファイル管理用の割り当てなし |

**2画面** は左がDP-5（24G42E、座標0,0）、右がDP-4（G2711P、座標1920,0）。各1920×1080。右をスタートと四隅の対象にしている。kanshiで座標を変えても、これらの表示先は個別に指定する。接続端子を変えたら3か所とも確認する。

**日本語入力** はFcitx5がHazkeyを読み込む。起動はautostart、Qt連携とjp／jp106はenvironment、変換エンジンの選択は `~/.config/fcitx5/profile`。日本語入力が消えたら `fcitx5-remote -n` とログを確認する。

**音声** はPipeWire＋WirePlumber＋pipewire-pulse。Sony INZONE H3と別のUSB音声機器を取り違えたことがある。無音なら `wpctl status` とpavucontrolの「再生」「出力装置」を確認する。`~/.local/bin/use-inzone-h3` は出力先を切り替え、音量を25%にしてテスト音を鳴らす。

**MX ERGO S** はSolaarの保存値が400 DPI。加速はrc.xml内の `Logitech USB Receiver Mouse` に設定。受信機名に一致する機器が対象で、Bluetooth接続は名前が変わり得る。`custom` 時は `pointerSpeed` が効かない。GUIは倍率を表示し、XMLの `motionCurve` には入力速度×倍率の値を保存する。低速側を下げれば精密操作、高速側を上げれば長距離移動を調整できる。最後の2点より先も直線で伸びるため、急な傾きに注意する。

## 変更を試す手順

### 設定だけを編集する場合

~~~bash
cd ~/Win8DE
git status -sb
git diff -- assets/labwc3/rc.xml
cp -p assets/labwc3/rc.xml "$(mktemp "$HOME/rc.xml.backup.XXXXXX")"
~~~

編集後は次を実行する。XMLの構文チェックだけではlabwcの設定値の妥当性までは検証できない。

~~~bash
python3 -c 'import xml.etree.ElementTree as ET; ET.parse("assets/labwc3/rc.xml")' &&
labwc -r
~~~

autostartは `sh -n assets/labwc3/autostart` で構文を確認し、再ログインして試す。ファイル全体を端末から再実行すると常駐プロセスが重複することがある。

### QML・C++を編集する場合

このPCでは次の2本がビルド先へのリンクになっている。既存のCMake設定を使って必要な方だけビルドし、再ログインするとautostartがローカル版を選ぶ。

~~~bash
cd ~/Win8DE
cmake --build build/Win8Start -j2
cmake --build build/Win8Wall -j2
ls -l ~/.local/bin/Win8Start ~/.local/bin/Win8Wall
~~~

初回は [build.sh](../build.sh) でビルド環境を作る。全体の集約先は `build/bin/`、[install.sh](../install.sh) の配置先は `/usr/local/bin/`。個別ビルドだけではインストール済みバイナリは更新されない。他の部品を試す前に実行パスを確認する。Win8Startは多重起動時に既存プロセスを呼び出すので、単に起動し直しても古い版が残り得る。

### 不具合を切り分ける

| 症状 | 最初に見る場所 |
|---|---|
| 背景が黒いが窓は動く | 下記のWin8Wallログ。壁紙の実在、DP-4とDP-5の両方に描画先があるかを見る |
| スタートだけ左に出る | monitor.ini、Win8Startログの `Start layer output`、ローカル版のリンク |
| 枠が消えた | rc.xmlの `decoration` と `windowRules`。過去には全アプリの `serverDecoration="no"` が原因だった |
| 画面の左右が逆 | kanshiのプロファイル適用ログと端子名。座標とスタートの表示先を分けて調べる |
| 変更が効かない | 設定リンク、実行中のバイナリ、再読み込みと再ログインの違いを順に確認 |

再ログインで症状が消える場合は、先に端末で記録を確認する。

~~~bash
readlink -f ~/.config/labwc3
journalctl --user -b _COMM=Win8Wall --no-pager | tail -20
journalctl --user -b _COMM=Win8Start --no-pager | grep -Ei 'output|bound|error' | tail -20
grep -aiE 'profile|error|command not found' ~/.local/share/sddm/wayland-session.log | tail -30
~~~

## 改良の優先順位

日常操作の不具合と復元の難しさを先に減らす順。各行は独立して進められる。

| 優先度 | 作業 | 完了の目安 |
|---|---|---|
| 1 | ファイル管理の起動先をDolphinに統一。Win＋Eを追加し、左下とWin＋Pの割り当てを整理 | Win＋Eと左下からファイルを開ける |
| 1 | 起動時の不備を整理。未導入のkdeconnect-indicator、lxqt-policykit-agent、wlsunset、消灯用のswaymsgを点検 | 認証ダイアログ・ロック・消灯・復帰を実機で確認し、不要な起動エラーが消える |
| 1 | Win8Wallの画面追加・切断対応。現在は起動時に画面一覧を取得。背景消失の原因は未確定 | 再ログイン、設定再読み込み、片画面の抜き差し後も各画面に壁紙が残る |
| 1 | 個人設定を復元できるようにする。設定例、依存パッケージ、ローカル版のリンク作成を整理 | 別の作業環境でも同じ基本構成を再現できる |
| 2 | 音量キーをPipeWireの既定出力に合わせ、Win8OSDの表示を修正 | 出力を変えても音量キー・ミュート・表示が一致する |
| 2 | Win8RunningのQML参照エラーを調査。Win8ColorsとWindowControllerを登録する順序を確認 | Win＋Wで一覧と各ボタンが正常に動く |
| 2 | 部品単位でビルド、起動、元の版への切り替えができる手順を統一 | 全体の再インストールなしでUIを試せる |
| 3 | Vent・cosmicの実体を確認し、枠、ボタン、Qt・GTK、アイコン、カーソル、フォントを統一 | QTerminal、Dolphin、Firefox、pavucontrolで見比べられる |
| 3 | Win8Settingsに音声、画面配置、マウス、言語設定への入口を追加 | よく使う設定を端末なしで変更できる |
| 4 | タスクバー、トレイ、通知、デスクトップアイコン、日本語化を必要な順に拡張 | まず1機能ずつ、2画面で操作・配置・再起動を検証する |

## Gitで残るものと別途保存するもの

- **フォーク内** にあるのはソース、同梱素材、labwc設定、ビルド・インストール用スクリプト。この資料も追加してコミットすれば残せる。
- **個人設定** の `~/.config/{kanshi,Win8Start,Win8Corner,Win8Settings,fcitx5,solaar}`、`~/.bash_profile`、`~/.local/bin/ergo-curve`、`~/.local/bin/use-inzone-h3`、`~/.local/share/applications/ergo-curve.desktop` は別管理。公開フォークには機器識別子、個人のパス、キャッシュ等を含めず、必要な設定例を選んで残す。
- **復元時** は依存パッケージ、ビルド、リンク、個人設定、ログイン時の動作を順に確認する。`~/.config/labwc3` はリンク先がGit管理されているため、同じ内容を二重に編集する必要はない。
- **変更を保存するとき** は `git diff` と `git status -sb` で確認し、対象ファイルだけを追加する。感度アプリもrc.xmlを書き換えるため、別の作業と混在したら `git add -p` で分ける。`origin` は自分のフォーク、`upstream` は本家。
