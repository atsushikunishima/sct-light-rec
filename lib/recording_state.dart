/// アプリの状態遷移（State Machine）を表す。
///
/// `Initializing` -> `Waiting` -> `Recording` -> `Waiting` -> ... とループする。
enum RecordingState {
  /// 初期化中: 権限確認・カメラ初期化・Wakelock 有効化・輝度0.0設定。
  initializing,

  /// 待機中: 画面を黒で覆い、トーチ点灯のうえ1分間待機する。
  waiting,

  /// 録画中: ビデオ録画を実行し、画面タップで停止する。
  recording,

  /// 復旧不能なエラー（権限拒否・カメラ未検出など）。
  error,
}
