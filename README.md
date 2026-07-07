# sct-light-rec

# プロジェクト概要
ホーム画面のウィジェットから起動し、画面を暗転させた状態で待機後、自動的に録画を開始するFlutterアプリケーション。
iOSおよびAndroidのクロスプラットフォーム対応を前提とし、個人利用目的（ストア公開なし）とする。

## ターゲットプラットフォーム
- iOS (対象端末例: iPhone 13 mini)
- Android (対象端末例: Google Pixel 7 Pro)

## 主な機能要件
1. **ウィジェット起動**:
   - ホーム画面のウィジェットをタップすることでアプリがフォアグラウンドで起動する。
2. **初期化と暗転**:
   - 起動直後、画面全体を黒（真っ暗）にする。
   - OSのスリープ（オートロック）を無効化する。
   - バックライト（カメラのフラッシュ/トーチ）を点灯させる。
3. **遅延録画**:
   - 起動から1分経過後にバックグラウンドで（画面は真っ暗なまま）ビデオ録画を開始する。
4. **タップによる中断とループ**:
   - 画面の任意の場所をタップすると録画を停止（ファイル保存）する。
   - 録画停止後、再び「1分間の待機」状態に戻り、1分経過後に録画を再開するループ構造とする。

---

## 技術スタックと必要なパッケージ
以下のFlutterパッケージを使用して実装すること。

* **Flutter SDK**: 最新の安定版
* **camera**: カメラのプレビュー、録画、フラッシュ（トーチ）制御
* **screen_brightness**: アプリ実行中の画面輝度を最小（0.0）に固定
* **wakelock_plus**: アプリ実行中の自動スリープを防止
* **home_widget** (または `app_links`): ウィジェットからのアプリ起動検知とデータの受け渡し
* **permission_handler**: カメラおよびマイクの権限リクエスト

---

## アプリケーションの状態遷移（State Machine）

アプリは主に以下の3つの状態をループする。

1. **`Initializing` (初期化中)**
   - カメラ権限の確認。
   - `CameraController` の初期化。
   - `WakelockPlus.enable()` の実行。
   - `screen_brightness` で輝度を0.0に設定。
2. **`Waiting` (待機中)**
   - 画面は全画面の `Container(color: Colors.black)` 等で覆う。
   - `controller.setFlashMode(FlashMode.torch)` でライト点灯（要件に応じて数秒後に消灯、または点灯したまま1分待機）。
   - `Timer` を使用し、1分間待機する。
3. **`Recording` (録画中)**
   - 1分経過のコールバックで `controller.startVideoRecording()` を実行。
   - 画面全体を `GestureDetector` でラップし、`onTap` を監視。
   - タップ検知時：`controller.stopVideoRecording()` を実行し、状態を `Waiting` に戻す。

---

## AIエージェントへの実装指示（ネイティブ側の設定）

Flutterのコードに加えて、以下のOSネイティブ側の設定と実装も併せて生成すること。

### iOS側 (Xcode / Swift)
1. `ios/Runner/Info.plist` にカメラとマイクのパーミッション記述 (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription`) を追加すること。
2. WidgetKitを使用して、シンプルな起動用ウィジェットのUI（SwiftUI）を作成すること。
3. ウィジェットタップ時にFlutterアプリを呼び出せるよう、URLスキームまたはAppGroupの設定を構築すること。

### Android側 (Kotlin / XML)
1. `android/app/src/main/AndroidManifest.xml` にカメラ、マイク、フラッシュライトのパーミッション (`CAMERA`, `RECORD_AUDIO`, `FLASHLIGHT`) を追加すること。
2. AppWidgetProviderを使用して、Android用のホーム画面ウィジェットを作成すること。
3. ウィジェットタップ時にMainActivityを起動するPendingIntentを実装すること。

---

## 開発ステップの提案
エージェントは以下の順序で実装を進めてください。

1. プロジェクトの作成と `pubspec.yaml` への依存関係の追加。
2. OSネイティブの権限設定（Info.plist / AndroidManifest.xml）。
3. Flutter側でのコアロジック実装（カメラ制御、輝度制御、タイマーループ、黒画面UI）。
4. iOS / Android それぞれのホームウィジェット実装（ネイティブコード）。
5. ウィジェットからFlutterへの連携（起動検知処理）の統合。

---

## 実装済みの構成

本リポジトリには上記仕様に沿った実装が含まれています。主なファイルは以下の通りです。

### Flutter (`lib/`)
| ファイル | 役割 |
| --- | --- |
| `lib/main.dart` | アプリのエントリポイント（`MaterialApp`）。 |
| `lib/recording_state.dart` | 状態遷移を表す `RecordingState`（initializing / waiting / recording / error）。 |
| `lib/recorder_controller.dart` | 録画ループの中核ロジック（権限・カメラ初期化・Wakelock・輝度0.0・トーチ・タイマー・録画開始/停止）。 |
| `lib/recorder_screen.dart` | 全画面の黒画面UI、`GestureDetector` によるタップ検知、`home_widget` 起動連携、ライフサイクル処理。 |

### Android (`android/`)
- `AndroidManifest.xml`: `CAMERA` / `RECORD_AUDIO` / `FLASHLIGHT` 権限、ディープリンク、ウィジェット receiver。
- `RecLauncherWidgetProvider.kt`: `AppWidgetProvider` 実装。タップで `MainActivity` を起動する `PendingIntent`。
- `res/layout/rec_launcher_widget.xml` ほか: ウィジェットのレイアウト・設定 (`xml/rec_launcher_widget_info.xml`)。

### iOS (`ios/`)
- `Runner/Info.plist`: `NSCameraUsageDescription` / `NSMicrophoneUsageDescription`、URLスキーム `sctlightrec`。
- `RecWidget/RecWidget.swift`: WidgetKit + SwiftUI の起動用ウィジェット。`widgetURL` で `sctlightrec://record` を開く。

---

## セットアップと実行

このリポジトリはコアソースを含みますが、Flutter が生成する定型ファイル（Gradle Wrapper、`Runner.xcodeproj` など）は含みません。以下の手順で完成させてください。

```bash
# 1. 既存ソースを保持したまま不足するプラットフォーム定型を生成する
flutter create --org com.example --project-name sct_light_rec .

# 2. 依存関係を取得
flutter pub get

# 3. 実機で実行（暗転・トーチ・録画は実機必須）
flutter run
```

### iOS ウィジェットの追加手順
`ios/RecWidget/` の Swift ソースは用意済みですが、Widget Extension ターゲットは Xcode 上で追加する必要があります。

1. Xcode で `ios/Runner.xcworkspace` を開く。
2. `File > New > Target… > Widget Extension` を追加（名称は `RecWidget`）。
3. 生成された雛形を `ios/RecWidget/RecWidget.swift` の内容で置き換える。
4. `sctlightrec://` の URL スキームは `Runner/Info.plist` に設定済み。

### テスト
```bash
flutter test
```

> 注意: 本アプリはカメラ・トーチ・輝度制御を伴うため、シミュレータ／エミュレータではなく実機での動作確認を推奨します。

### 実機導入マニュアル
iPhone / Android 実機へインストールする詳細手順（環境構築・署名・ウィジェット配置・トラブルシューティング・録画ファイルの取り出し）は **[docs/INSTALL.md](docs/INSTALL.md)** を参照してください。
