import 'package:flutter_test/flutter_test.dart';
import 'package:sct_light_rec/recorder_controller.dart';
import 'package:sct_light_rec/recording_state.dart';

void main() {
  test('初期状態は initializing である', () {
    final controller = RecorderController(
      waitDuration: const Duration(milliseconds: 10),
    );
    expect(controller.state, RecordingState.initializing);
    expect(controller.lastSavedPath, isNull);
  });

  test('録画中でないときの onTap は状態を変えない', () async {
    final controller = RecorderController(
      waitDuration: const Duration(milliseconds: 10),
    );
    await controller.onTap();
    expect(controller.state, RecordingState.initializing);
  });
}
