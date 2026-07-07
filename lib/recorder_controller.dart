import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'recording_state.dart';

/// 録画ループの中核ロジック。
///
/// UI からは [state] を購読し、[start] / [onTap] / [dispose] を呼び出すだけで
/// README の State Machine（Initializing -> Waiting -> Recording -> ...）を回せる。
class RecorderController extends ChangeNotifier {
  RecorderController({this.waitDuration = const Duration(minutes: 1)});

  /// 待機時間。要件では1分。テスト時に短縮できるよう外部から差し替え可能。
  final Duration waitDuration;

  CameraController? _cameraController;
  Timer? _waitTimer;

  RecordingState _state = RecordingState.initializing;
  RecordingState get state => _state;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// 直近に保存した録画ファイルのパス。
  String? _lastSavedPath;
  String? get lastSavedPath => _lastSavedPath;

  CameraController? get cameraController => _cameraController;

  bool _disposed = false;

  void _setState(RecordingState next) {
    if (_disposed || _state == next) return;
    _state = next;
    notifyListeners();
  }

  /// 初期化フローを実行する。権限確認 → カメラ初期化 → Wakelock → 輝度0.0。
  Future<void> start() async {
    _setState(RecordingState.initializing);
    try {
      // 1. カメラ・マイク権限のリクエスト。
      final statuses = await [Permission.camera, Permission.microphone].request();
      final denied = statuses.entries
          .where((e) => !e.value.isGranted)
          .map((e) => e.key)
          .toList();
      if (denied.isNotEmpty) {
        _fail('カメラ／マイクの権限が許可されていません: '
            '${denied.map((p) => p.toString()).join(", ")}');
        return;
      }

      // 2. 利用可能なカメラの取得（背面カメラを優先）。
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _fail('利用可能なカメラが見つかりません。');
        return;
      }
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      // 3. CameraController の初期化（音声付き録画）。
      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: true,
      );
      await controller.initialize();
      if (_disposed) {
        await controller.dispose();
        return;
      }
      _cameraController = controller;

      // 4. 自動スリープを防止。
      await WakelockPlus.enable();

      // 5. 画面輝度を最小(0.0)に固定。端末によっては未対応のため失敗は無視。
      try {
        await ScreenBrightness.instance.setApplicationScreenBrightness(0.0);
      } catch (e) {
        debugPrint('輝度設定に失敗しました（無視して継続）: $e');
      }

      // 初期化完了 → 待機フェーズへ。
      _enterWaiting();
    } catch (e, st) {
      debugPrint('初期化エラー: $e\n$st');
      _fail('初期化に失敗しました: $e');
    }
  }

  /// 待機フェーズ。トーチ点灯 → 1分後に録画開始。
  void _enterWaiting() {
    _setState(RecordingState.waiting);
    _enableTorch();

    _waitTimer?.cancel();
    _waitTimer = Timer(waitDuration, () {
      _startRecording();
    });
  }

  Future<void> _enableTorch() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(FlashMode.torch);
    } catch (e) {
      debugPrint('トーチ点灯に失敗しました（無視して継続）: $e');
    }
  }

  Future<void> _disableTorch() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(FlashMode.off);
    } catch (e) {
      debugPrint('トーチ消灯に失敗しました（無視して継続）: $e');
    }
  }

  /// 録画開始。
  Future<void> _startRecording() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isRecordingVideo) return;
    try {
      await controller.startVideoRecording();
      _setState(RecordingState.recording);
    } catch (e) {
      debugPrint('録画開始エラー: $e');
      // 開始に失敗した場合は待機に戻す。
      _enterWaiting();
    }
  }

  /// 画面タップ時のハンドラ。録画中なら停止して待機へ戻す。
  Future<void> onTap() async {
    if (_state != RecordingState.recording) return;
    await _stopRecordingAndLoop();
  }

  Future<void> _stopRecordingAndLoop() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isRecordingVideo) return;
    try {
      final file = await controller.stopVideoRecording();
      _lastSavedPath = file.path;
      debugPrint('録画を保存しました: ${file.path}');
    } catch (e) {
      debugPrint('録画停止エラー: $e');
    } finally {
      // 停止後は再び待機（1分間）へ戻すループ構造。
      if (!_disposed) {
        _enterWaiting();
      }
    }
  }

  void _fail(String message) {
    _errorMessage = message;
    _setState(RecordingState.error);
  }

  /// 権限が拒否された場合などに、設定アプリを開く。
  Future<void> openSettings() => openAppSettings();

  @override
  Future<void> dispose() async {
    _disposed = true;
    _waitTimer?.cancel();
    final controller = _cameraController;
    _cameraController = null;

    if (controller != null) {
      try {
        if (controller.value.isRecordingVideo) {
          await controller.stopVideoRecording();
        }
        await _disableTorch();
      } catch (_) {
        // 破棄時のエラーは無視。
      } finally {
        await controller.dispose();
      }
    }

    // 端末設定を元に戻す。
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (_) {}

    super.dispose();
  }
}
