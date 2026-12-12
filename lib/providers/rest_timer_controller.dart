import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Lifecycle states of the workout rest countdown timer.
enum RestTimerState { idle, running, paused, completed }

/// Controller managing countdown rest periods between strength sets.
class RestTimerController extends ChangeNotifier {
  RestTimerController({int initialDurationSeconds = 60})
    : _targetDurationSeconds = initialDurationSeconds.clamp(10, 600),
      _remainingSeconds = initialDurationSeconds.clamp(10, 600);

  static const List<int> presetDurationsSeconds = [30, 60, 90, 120, 180];

  int _targetDurationSeconds;
  int _remainingSeconds;
  RestTimerState _state = RestTimerState.idle;
  Timer? _timer;

  int get targetDurationSeconds => _targetDurationSeconds;
  int get remainingSeconds => _remainingSeconds;
  RestTimerState get state => _state;

  double get progress {
    if (_targetDurationSeconds <= 0) return 0;
    return (_remainingSeconds / _targetDurationSeconds).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final mins = _remainingSeconds ~/ 60;
    final secs = _remainingSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void setDurationSeconds(int seconds) {
    final safe = seconds.clamp(10, 600);
    _timer?.cancel();
    _targetDurationSeconds = safe;
    _remainingSeconds = safe;
    _state = RestTimerState.idle;
    notifyListeners();
  }

  void start() {
    _timer?.cancel();
    if (_state == RestTimerState.completed || _remainingSeconds <= 0) {
      _remainingSeconds = _targetDurationSeconds;
    }
    _state = RestTimerState.running;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_state != RestTimerState.running) return;
      if (_remainingSeconds <= 1) {
        _remainingSeconds = 0;
        _state = RestTimerState.completed;
        _timer?.cancel();
        notifyListeners();
      } else {
        _remainingSeconds--;
        notifyListeners();
      }
    });
  }

  void pause() {
    if (_state != RestTimerState.running) return;
    _timer?.cancel();
    _state = RestTimerState.paused;
    notifyListeners();
  }

  void resume() {
    if (_state != RestTimerState.paused) return;
    start();
  }

  void reset() {
    _timer?.cancel();
    _remainingSeconds = _targetDurationSeconds;
    _state = RestTimerState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
