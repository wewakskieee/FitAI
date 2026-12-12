import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../services/energy_calculator.dart';
import '../services/running_tracking_service.dart';

/// Lifecycle states of a live GPS running session.
enum RunningTrackerState { idle, preparing, running, paused, finished, error }

/// Human-readable GPS signal states displayed in the tracker interface.
enum GpsSignalStatus {
  idle(label: 'GPS Siap Dimulai'),
  checking(label: 'Memeriksa Izin & GPS...'),
  disabled(label: 'GPS Tidak Aktif'),
  permissionDenied(label: 'Izin Lokasi Ditolak'),
  permissionDeniedForever(label: 'Izin Ditolak Permanen'),
  searching(label: 'Mencari Sinyal Akurat...'),
  ready(label: 'GPS Aktif & Akurat'),
  weakSignal(label: 'Sinyal Lemah (>25m, diabaikan)');

  const GpsSignalStatus({required this.label});

  final String label;
}

/// Stateful controller managing live GPS running tracking, pace, distance, and errors.
class RunningTrackerController extends ChangeNotifier {
  RunningTrackerController({
    LocationDataSource? locationDataSource,
    double Function()? userWeightProvider,
  }) : _locationDataSource =
           locationDataSource ?? const GeolocatorLocationDataSource(),
       _userWeightProvider = userWeightProvider ?? (() => 65.0);

  final LocationDataSource _locationDataSource;
  final double Function() _userWeightProvider;

  RunningTrackerState _state = RunningTrackerState.idle;
  GpsSignalStatus _gpsStatus = GpsSignalStatus.idle;
  String? _errorMessage;
  bool _canOpenLocationSettings = false;
  bool _canOpenAppSettings = false;

  Timer? _clockTimer;
  StreamSubscription<RoutePoint>? _gpsSub;

  DateTime? _sessionStartTime;
  DateTime? _sessionEndTime;
  int _elapsedSeconds = 0;
  double _distanceMeters = 0.0;
  double? _currentPaceMinPerKm;
  double? _lastAccuracyMeters;
  int _ignoredInvalidSamples = 0;
  final List<RoutePoint> _routePoints = [];
  RoutePoint? _lastAcceptedWhileRunning;

  RunningTrackerState get state => _state;
  GpsSignalStatus get gpsStatus => _gpsStatus;
  String? get errorMessage => _errorMessage;
  bool get canOpenLocationSettings => _canOpenLocationSettings;
  bool get canOpenAppSettings => _canOpenAppSettings;

  int get elapsedSeconds => _elapsedSeconds;
  double get distanceMeters => _distanceMeters;
  double get distanceKm => _distanceMeters / 1000.0;
  double? get currentPaceMinPerKm => _currentPaceMinPerKm;
  double? get lastAccuracyMeters => _lastAccuracyMeters;
  int get ignoredInvalidSamples => _ignoredInvalidSamples;
  List<RoutePoint> get routePoints => List.unmodifiable(_routePoints);
  DateTime? get sessionStartTime => _sessionStartTime;
  DateTime? get sessionEndTime => _sessionEndTime;

  /// Average pace in min/km once at least 20 meters have been recorded.
  double? get averagePaceMinPerKm {
    if (_distanceMeters < 20 || _elapsedSeconds <= 0) return null;
    return (_elapsedSeconds / 60.0) / (_distanceMeters / 1000.0);
  }

  /// Transparent estimated calories burned based on user weight, distance, and duration.
  int get estimatedCaloriesKcal {
    final weight = _userWeightProvider();
    final mins = _elapsedSeconds == 0 ? 0 : (_elapsedSeconds / 60.0).ceil();
    return EnergyCalculator.estimateRunningBurnKcal(
      weightKg: weight,
      distanceKm: distanceKm,
      durationMinutes: mins,
    );
  }

  String get formattedDuration {
    final hrs = _elapsedSeconds ~/ 3600;
    final mins = (_elapsedSeconds % 3600) ~/ 60;
    final secs = _elapsedSeconds % 60;
    if (hrs > 0) {
      return '${hrs.toString().padLeft(2, '0')}:'
          '${mins.toString().padLeft(2, '0')}:'
          '${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  static String formatPace(double? paceMinPerKm) {
    if (paceMinPerKm == null || !paceMinPerKm.isFinite || paceMinPerKm <= 0) {
      return '--:--';
    }
    if (paceMinPerKm > 59.9) return '>59:59';
    final totalSeconds = (paceMinPerKm * 60).round();
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Checks location service & permission, then starts GPS stream and timer.
  Future<void> startSession() async {
    _cancelSubscriptions();
    _state = RunningTrackerState.preparing;
    _gpsStatus = GpsSignalStatus.checking;
    _errorMessage = null;
    _canOpenLocationSettings = false;
    _canOpenAppSettings = false;
    notifyListeners();

    try {
      final availability = await _locationDataSource.ensureReady();
      switch (availability) {
        case LocationAvailability.serviceDisabled:
          _state = RunningTrackerState.error;
          _gpsStatus = GpsSignalStatus.disabled;
          _canOpenLocationSettings = true;
          _errorMessage = 'Layanan GPS tidak aktif. Aktifkan lokasi perangkat Anda untuk mulai melacak lari.';
          notifyListeners();
          return;
        case LocationAvailability.permissionDenied:
          _state = RunningTrackerState.error;
          _gpsStatus = GpsSignalStatus.permissionDenied;
          _errorMessage = 'Izin akses lokasi ditolak. Berikan izin lokasi agar FitAI dapat menghitung jarak dan rute lari.';
          notifyListeners();
          return;
        case LocationAvailability.permissionDeniedForever:
          _state = RunningTrackerState.error;
          _gpsStatus = GpsSignalStatus.permissionDeniedForever;
          _canOpenAppSettings = true;
          _errorMessage = 'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin lokasi.';
          notifyListeners();
          return;
        case LocationAvailability.ready:
          break;
      }

      _sessionStartTime = DateTime.now();
      _sessionEndTime = null;
      _elapsedSeconds = 0;
      _distanceMeters = 0.0;
      _currentPaceMinPerKm = null;
      _lastAccuracyMeters = null;
      _ignoredInvalidSamples = 0;
      _routePoints.clear();
      _lastAcceptedWhileRunning = null;

      _state = RunningTrackerState.running;
      _gpsStatus = GpsSignalStatus.searching;
      notifyListeners();

      _startClock();
      _startGpsListener();
    } catch (error) {
      _state = RunningTrackerState.error;
      _gpsStatus = GpsSignalStatus.disabled;
      _errorMessage = 'Gagal memulai pelacakan GPS: $error';
      notifyListeners();
    }
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_state == RunningTrackerState.running) {
        _elapsedSeconds++;
        notifyListeners();
      }
    });
  }

  void _startGpsListener() {
    _gpsSub?.cancel();
    _gpsSub = _locationDataSource.positionStream().listen(
      _onPositionReceived,
      onError: (Object error) {
        _state = RunningTrackerState.error;
        _gpsStatus = GpsSignalStatus.disabled;
        _errorMessage = 'Koneksi GPS terputus: $error';
        _cancelSubscriptions();
        notifyListeners();
      },
    );
  }

  void _onPositionReceived(RoutePoint point) {
    if (_state != RunningTrackerState.running) return;

    _lastAccuracyMeters = point.accuracyMeters;

    if (!GeoDistanceCalculator.isValidCoordinate(point)) {
      _ignoredInvalidSamples++;
      _gpsStatus = GpsSignalStatus.weakSignal;
      notifyListeners();
      return;
    }

    _gpsStatus = GpsSignalStatus.ready;

    final segment = GeoDistanceCalculator.evaluateSegmentDistance(
      previous: _lastAcceptedWhileRunning,
      next: point,
    );

    if (segment == null) {
      // Ignored as stationary drift or unrealistic GPS jump.
      _ignoredInvalidSamples++;
      notifyListeners();
      return;
    }

    if (_lastAcceptedWhileRunning != null && segment > 0) {
      _distanceMeters += segment;
      final dtSeconds =
          point.timestamp
              .difference(_lastAcceptedWhileRunning!.timestamp)
              .inMilliseconds /
          1000.0;
      if (dtSeconds > 0) {
        final pace = (dtSeconds / 60.0) / (segment / 1000.0);
        if (pace.isFinite && pace > 0 && pace <= 60) {
          _currentPaceMinPerKm = pace;
        }
      }
    }

    _lastAcceptedWhileRunning = point;
    _routePoints.add(point);
    notifyListeners();
  }

  void pauseSession() {
    if (_state != RunningTrackerState.running) return;
    _state = RunningTrackerState.paused;
    _currentPaceMinPerKm = null;
    // Clear anchor so distance walked while paused isn't added on resume.
    _lastAcceptedWhileRunning = null;
    notifyListeners();
  }

  void resumeSession() {
    if (_state != RunningTrackerState.paused) return;
    _state = RunningTrackerState.running;
    notifyListeners();
  }

  void finishSession() {
    if (_state != RunningTrackerState.running &&
        _state != RunningTrackerState.paused) {
      return;
    }
    _cancelSubscriptions();
    _sessionEndTime = DateTime.now();
    _state = RunningTrackerState.finished;
    notifyListeners();
  }

  void resetSession() {
    _cancelSubscriptions();
    _state = RunningTrackerState.idle;
    _gpsStatus = GpsSignalStatus.idle;
    _errorMessage = null;
    _canOpenLocationSettings = false;
    _canOpenAppSettings = false;
    _sessionStartTime = null;
    _sessionEndTime = null;
    _elapsedSeconds = 0;
    _distanceMeters = 0.0;
    _currentPaceMinPerKm = null;
    _lastAccuracyMeters = null;
    _ignoredInvalidSamples = 0;
    _routePoints.clear();
    _lastAcceptedWhileRunning = null;
    notifyListeners();
  }

  Future<void> openLocationSettings() =>
      _locationDataSource.openLocationSettings();

  Future<void> openAppSettings() => _locationDataSource.openAppSettings();

  void _cancelSubscriptions() {
    _clockTimer?.cancel();
    _clockTimer = null;
    _gpsSub?.cancel();
    _gpsSub = null;
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}
