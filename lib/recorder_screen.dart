import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import 'recorder_controller.dart';
import 'recording_state.dart';

/// アプリのメイン画面。全画面を黒で覆い、タップで録画を停止する。
class RecorderScreen extends StatefulWidget {
  const RecorderScreen({super.key});

  @override
  State<RecorderScreen> createState() => _RecorderScreenState();
}

class _RecorderScreenState extends State<RecorderScreen>
    with WidgetsBindingObserver {
  RecorderController _controller = RecorderController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initWidgetLaunch();
    _controller.start();
  }

  /// ウィジェットからの起動を検知する（home_widget）。
  ///
  /// 起動経路の取得のみを行い、どの経路でも録画ループを開始する。
  Future<void> _initWidgetLaunch() async {
    try {
      // ウィジェットタップでアプリが起動された場合の初期 URI。
      final uri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      debugPrint('ウィジェット起動 URI: $uri');
      // アプリ実行中にウィジェットがタップされた場合のストリーム購読。
      HomeWidget.widgetClicked.listen((uri) {
        debugPrint('ウィジェットタップを検知: $uri');
      });
    } catch (e) {
      debugPrint('home_widget 初期化に失敗（無視して継続）: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // アプリがバックグラウンドに回ったらカメラ資源を解放し、
    // 復帰時に新しいコントローラで再初期化する。
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      setState(() {
        _controller = RecorderController();
      });
      _controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _controller.onTap,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            switch (_controller.state) {
              case RecordingState.error:
                return _ErrorView(
                  message: _controller.errorMessage ?? '不明なエラー',
                  onOpenSettings: _controller.openSettings,
                  onRetry: _controller.start,
                );
              case RecordingState.initializing:
              case RecordingState.waiting:
              case RecordingState.recording:
                // 待機中・録画中はいずれも真っ暗な画面を維持する。
                return const SizedBox.expand(
                  child: ColoredBox(color: Colors.black),
                );
            }
          },
        ),
      ),
    );
  }
}

/// エラー時のみ表示するビュー（真っ暗ではなく操作を促す）。
class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onOpenSettings,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('再試行'),
                ),
                OutlinedButton(
                  onPressed: onOpenSettings,
                  child: const Text('設定を開く'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
