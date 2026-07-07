# 実機導入マニュアル (sct-light-rec)

本アプリを **iPhone / Android 実機** に導入して使うための手順書です。
ストア公開なし（個人利用）を前提に、開発者ビルドを直接インストールする方法を解説します。

> ⚠️ 本アプリはカメラ・トーチ（フラッシュ）・画面輝度制御を使うため、
> **シミュレータ／エミュレータでは正しく動作しません。必ず実機で導入**してください。

---

## 0. 事前準備（共通）

### 0-1. Flutter SDK のインストール
| OS | 方法 |
| --- | --- |
| macOS | 公式手順に従い Flutter SDK を展開し、`PATH` を通す。または `brew install --cask flutter` |
| Windows | Flutter SDK zip を展開し `flutter/bin` を `PATH` に追加 |

インストール後、状態を確認します。

```bash
flutter doctor
```

`[✓]` が付いていない項目（Android toolchain / Xcode など）は、後続の手順で解消します。

### 0-2. リポジトリの取得と定型ファイルの生成
このリポジトリはコアソースのみを含み、Flutter が自動生成する定型ファイル
（Gradle Wrapper, `Runner.xcodeproj`, アイコン等）は含みません。
**既存ソースを保持したまま**不足分を生成します。

```bash
git clone <このリポジトリのURL>
cd sct-light-rec

# 既存の lib/ や AndroidManifest.xml 等を壊さずにプラットフォーム定型を補完
flutter create --org com.example --project-name sct_light_rec .

# 依存パッケージを取得
flutter pub get
```

> `flutter create` は既存ファイルを上書きしません（不足分のみ追加）。
> 実行後に `git status` で意図しない差分が無いか確認してください。

---

## 1. Android 実機への導入

対象例: Google Pixel 7 Pro（Android 12 以降）

### 1-1. 端末側の設定
1. **設定 → デバイス情報 → ビルド番号** を7回タップし「開発者向けオプション」を有効化。
2. **設定 → システム → 開発者向けオプション** を開く。
3. **USBデバッグ** を ON にする。
4. USBケーブルでPCと接続し、端末に表示される「USBデバッグを許可しますか？」で **許可** をタップ。

### 1-2. 接続確認
```bash
flutter devices
```
一覧に実機（例: `Pixel 7 Pro (mobile)`）が表示されればOK。

### 1-3. インストール（いずれか）

**方法A: そのまま実行（開発用）**
```bash
flutter run --release
```

**方法B: APK を作って手動インストール**
```bash
flutter build apk --release
# 出力先: build/app/outputs/flutter-apk/app-release.apk
flutter install            # 接続中の実機へインストール
# もしくは
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### 1-4. 権限の許可
初回起動時に「カメラ」「マイク」の許可ダイアログが出るので **許可** を選択します。
（拒否した場合はアプリ内のエラー画面から「設定を開く」で後から許可可能）

### 1-5. ホーム画面へのウィジェット配置
1. ホーム画面の空きスペースを長押し → **ウィジェット** を選択。
2. `sct-light-rec` の **● REC** ウィジェットを探し、ホーム画面へドラッグ。
3. ウィジェットをタップするとアプリが起動します。

---

## 2. iOS 実機への導入

対象例: iPhone 13 mini（iOS 16 以降） / macOS + Xcode 必須

> 無料の Apple ID でも実機導入は可能ですが、**署名の有効期限は7日間**です
> （7日ごとに Xcode から再インストールが必要）。有料の Apple Developer Program
> に加入すると1年間有効になります。

### 2-1. 事前準備
- macOS に **Xcode** をインストール（App Store）。
- Xcode を一度起動し、`Settings → Accounts` に自分の **Apple ID** を追加。
- iPhone を USB で Mac に接続し、端末側で「このコンピュータを信頼」をタップ。

### 2-2. CocoaPods 依存の取得
```bash
cd ios
pod install       # 未導入なら: sudo gem install cocoapods
cd ..
```

### 2-3. Xcode でワークスペースを開く
```bash
open ios/Runner.xcworkspace
```

### 2-4. 署名設定（Runner）
1. 左ペインで **Runner** プロジェクト → **TARGETS: Runner** を選択。
2. **Signing & Capabilities** タブを開く。
3. **Automatically manage signing** に✅。
4. **Team** で自分の Apple ID（Personal Team）を選択。
5. **Bundle Identifier** が他と衝突する場合は一意な値に変更
   （例: `com.<あなたの名前>.sctLightRec`）。

### 2-5. WidgetKit ウィジェット拡張の追加
本リポジトリには `ios/RecWidget/RecWidget.swift`（SwiftUI ソース）が用意済みですが、
**Widget Extension ターゲット自体は Xcode で追加**する必要があります。

1. Xcode メニュー **File → New → Target…**。
2. **Widget Extension** を選択 → 名称を `RecWidget` に。
   （"Include Live Activity" のチェックは不要）
3. 生成された `RecWidget.swift` の中身を、本リポジトリの
   `ios/RecWidget/RecWidget.swift` の内容で**置き換え**る。
4. 追加された `RecWidget` ターゲットにも **2-4 と同様の署名（Team）** を設定。
5. URL スキーム `sctlightrec://` は `Runner/Info.plist` に設定済みのため追加設定不要。

### 2-6. 実機へインストール
1. Xcode 上部のデバイス選択で、接続した iPhone を選ぶ。
2. ▶︎（Run）ボタンを押してビルド＆インストール。

### 2-7. デベロッパを信頼する（初回のみ）
無料 Apple ID の場合、インストール直後は「信頼されていないデベロッパ」で起動できません。

- iPhone の **設定 → 一般 → VPNとデバイス管理** →
  自分の Apple ID を選び **「〜を信頼」** をタップ。

### 2-8. 権限の許可
初回起動時に「カメラ」「マイク」へのアクセス許可を **許可** します。

### 2-9. ホーム画面へのウィジェット配置
1. ホーム画面の空きスペースを長押し（アイコンが揺れる状態）。
2. 左上の **＋** をタップ。
3. `sct-light-rec` を検索し、**REC** ウィジェットを選んで **ウィジェットを追加**。
4. ウィジェットをタップするとアプリが起動します。

---

## 3. 動作確認

導入後、以下のフローを確認します。

1. ウィジェットをタップ → アプリが起動し、**画面が真っ暗**になる。
2. **画面輝度が最小**になり、**トーチ（背面ライト）が点灯**する。
3. **約1分後に自動で録画が開始**される（画面は真っ暗なまま）。
4. **画面を1回タップ** → 録画が停止・保存され、再び1分間の待機に戻る。
5. 待機 → 録画 → タップ停止 のループが続く。

---

## 4. トラブルシューティング

| 症状 | 対処 |
| --- | --- |
| `flutter devices` に実機が出ない | ケーブル/ポートを変更。Android は USBデバッグ許可、iOS は「信頼」を確認 |
| ビルドで署名エラー（iOS） | Team 未選択、または Bundle ID 重複。2-4 を再確認し一意なIDに変更 |
| 起動後すぐエラー画面になる | カメラ/マイク権限が未許可。エラー画面の「設定を開く」から許可 |
| トーチが点灯しない | 端末がフラッシュ非搭載/占有中の可能性。録画自体は継続します |
| 画面が暗くならない | 一部端末は `screen_brightness` 非対応。録画動作には影響しません |
| iOSで7日後に起動不可 | 無料署名の期限切れ。Xcode から再度 Run して再インストール |
| ウィジェットが一覧に出ない | 一度アプリを通常起動してから再度ウィジェット一覧を確認。iOSは拡張ターゲット追加(2-5)を確認 |

---

## 5. 録画ファイルの取り出し

録画は各プラットフォームのアプリ専用領域に保存されます。

- **Android**: `adb` で取得
  ```bash
  adb shell ls /sdcard/Android/data/com.example.sct_light_rec/files/
  adb pull <上記のパス> ./saved/
  ```
- **iOS**: Xcode の **Window → Devices and Simulators** →
  対象アプリを選び **Download Container** でアプリのデータを書き出す。

> 保存パスはアプリ起動中に `debugPrint`（`録画を保存しました: ...`）でも確認できます。
> 恒久的にギャラリー保存したい場合は `gal` や `saver_gallery` 等の追加が必要です。
