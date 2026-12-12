import 'dart:async';

import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/activity_record.dart';
import 'package:fitai/providers/fitai_provider.dart';
import 'package:fitai/providers/running_tracker_controller.dart';
import 'package:fitai/screens/running_screen.dart';
import 'package:fitai/services/running_tracking_service.dart';
import 'package:fitai/theme/fitai_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeLocationDataSource implements LocationDataSource {
  _FakeLocationDataSource({this.availability = LocationAvailability.ready});

  LocationAvailability availability;
  final StreamController<RoutePoint> controller =
      StreamController<RoutePoint>.broadcast();
  bool openedLocationSettings = false;
  bool openedAppSettings = false;

  @override
  Future<LocationAvailability> ensureReady() async => availability;

  @override
  Stream<RoutePoint> positionStream() => controller.stream;

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  Future<void> dispose() => controller.close();
}

void main() {
  group('GeoDistanceCalculator', () {
    test('calculates Haversine distance accurately', () {
      // ~111.19 meters per 0.001 degree latitude at equator.
      final dist = GeoDistanceCalculator.haversineMeters(
        -6.2000,
        106.8000,
        -6.2010,
        106.8000,
      );
      expect(dist, closeTo(111.2, 1.5));
    });

    test('filters invalid, inaccurate, null-island, micro-drift, and teleport points', () {
      final baseTime = DateTime(2026, 12, 12, 7, 0, 0);
      final p1 = RoutePoint(
        latitude: -6.2000,
        longitude: 106.8000,
        timestamp: baseTime,
        accuracyMeters: 6.0,
      );

      // Invalid coordinates
      expect(
        GeoDistanceCalculator.isValidCoordinate(
          RoutePoint(latitude: 0, longitude: 0, timestamp: baseTime),
        ),
        isFalse,
      );
      expect(
        GeoDistanceCalculator.isValidCoordinate(
          RoutePoint(latitude: 95, longitude: 106.8, timestamp: baseTime),
        ),
        isFalse,
      );
      expect(
        GeoDistanceCalculator.isValidCoordinate(
          RoutePoint(
            latitude: -6.2,
            longitude: 106.8,
            timestamp: baseTime,
            accuracyMeters: 45.0,
          ),
        ),
        isFalse,
      );

      // Micro-drift (< 2m) rejected
      final drift = RoutePoint(
        latitude: -6.200005,
        longitude: 106.8000,
        timestamp: baseTime.add(const Duration(seconds: 2)),
        accuracyMeters: 5.0,
      );
      expect(
        GeoDistanceCalculator.evaluateSegmentDistance(
          previous: p1,
          next: drift,
        ),
        isNull,
      );

      // Teleport spike (> 12 m/s) rejected
      final teleport = RoutePoint(
        latitude: -6.2100, // ~1.1 km in 2s!
        longitude: 106.8000,
        timestamp: baseTime.add(const Duration(seconds: 2)),
        accuracyMeters: 5.0,
      );
      expect(
        GeoDistanceCalculator.evaluateSegmentDistance(
          previous: p1,
          next: teleport,
        ),
        isNull,
      );

      // Realistic running step (~30m in 10s = 3 m/s) accepted
      final validStep = RoutePoint(
        latitude: -6.20027,
        longitude: 106.8000,
        timestamp: baseTime.add(const Duration(seconds: 10)),
        accuracyMeters: 6.0,
      );
      final accepted = GeoDistanceCalculator.evaluateSegmentDistance(
        previous: p1,
        next: validStep,
      );
      expect(accepted, isNotNull);
      expect(accepted!, closeTo(30.0, 2.0));
    });
  });

  group('RunningTrackerController', () {
    test('handles disabled GPS and permission denied errors cleanly', () async {
      final source = _FakeLocationDataSource(
        availability: LocationAvailability.serviceDisabled,
      );
      final controller = RunningTrackerController(locationDataSource: source);

      await controller.startSession();
      expect(controller.state, RunningTrackerState.error);
      expect(controller.gpsStatus, GpsSignalStatus.disabled);
      expect(controller.canOpenLocationSettings, isTrue);

      source.availability = LocationAvailability.permissionDenied;
      await controller.startSession();
      expect(controller.state, RunningTrackerState.error);
      expect(controller.gpsStatus, GpsSignalStatus.permissionDenied);

      source.availability = LocationAvailability.permissionDeniedForever;
      await controller.startSession();
      expect(controller.state, RunningTrackerState.error);
      expect(controller.gpsStatus, GpsSignalStatus.permissionDeniedForever);
      expect(controller.canOpenAppSettings, isTrue);

      controller.dispose();
      await source.dispose();
    });

    test(
      'tracks Start -> Pause -> Resume -> Finish while filtering weak samples',
      () async {
        final source = _FakeLocationDataSource();
        final controller = RunningTrackerController(
          locationDataSource: source,
          userWeightProvider: () => 70.0,
        );

        await controller.startSession();
        expect(controller.state, RunningTrackerState.running);

        final t0 = DateTime(2026, 12, 12, 7, 0, 0);
        source.controller.add(
          RoutePoint(
            latitude: -6.2000,
            longitude: 106.8000,
            timestamp: t0,
            accuracyMeters: 5.0,
          ),
        );
        // Weak accuracy sample should be ignored.
        source.controller.add(
          RoutePoint(
            latitude: -6.2005,
            longitude: 106.8000,
            timestamp: t0.add(const Duration(seconds: 10)),
            accuracyMeters: 60.0,
          ),
        );
        // Valid ~111m point in 35s (~3.17 m/s).
        source.controller.add(
          RoutePoint(
            latitude: -6.2010,
            longitude: 106.8000,
            timestamp: t0.add(const Duration(seconds: 35)),
            accuracyMeters: 6.0,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(controller.routePoints, hasLength(2));
        expect(controller.distanceMeters, closeTo(111.2, 2.0));
        expect(controller.ignoredInvalidSamples, 1);

        // Pause and verify points emitted during pause are ignored.
        controller.pauseSession();
        expect(controller.state, RunningTrackerState.paused);
        source.controller.add(
          RoutePoint(
            latitude: -6.2050,
            longitude: 106.8000,
            timestamp: t0.add(const Duration(seconds: 90)),
            accuracyMeters: 5.0,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.routePoints, hasLength(2));

        // Resume & add another valid segment.
        controller.resumeSession();
        expect(controller.state, RunningTrackerState.running);
        source.controller.add(
          RoutePoint(
            latitude: -6.2060,
            longitude: 106.8000,
            timestamp: t0.add(const Duration(seconds: 100)),
            accuracyMeters: 5.0,
          ),
        );
        source.controller.add(
          RoutePoint(
            latitude: -6.2069,
            longitude: 106.8000,
            timestamp: t0.add(const Duration(seconds: 130)),
            accuracyMeters: 5.0,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.routePoints, hasLength(4));
        expect(controller.distanceMeters, closeTo(211.2, 3.0));

        controller.finishSession();
        expect(controller.state, RunningTrackerState.finished);

        controller.dispose();
        await source.dispose();
      },
    );
  });

  testWidgets(
    'RunningScreen GPS flow shows summary, route, and saves to provider',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(repository: repo);
      await provider.load();

      final source = _FakeLocationDataSource();

      await tester.pumpWidget(
        FitAiScope(
          provider: provider,
          child: MaterialApp(
            theme: FitAiTheme.darkTheme,
            home: RunningScreen(locationDataSource: source),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pelacak GPS'), findsOneWidget);
      expect(find.byKey(const Key('gps_start_button')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('gps_start_button')));
      await tester.tap(find.byKey(const Key('gps_start_button')));
      await tester.pump();
      await tester.pump();

      final t0 = DateTime(2026, 12, 12, 7, 0, 0);
      source.controller.add(
        RoutePoint(
          latitude: -6.2000,
          longitude: 106.8000,
          timestamp: t0,
          accuracyMeters: 5.0,
        ),
      );
      source.controller.add(
        RoutePoint(
          latitude: -6.2015,
          longitude: 106.8000,
          timestamp: t0.add(const Duration(seconds: 45)),
          accuracyMeters: 5.0,
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      await tester.ensureVisible(find.byKey(const Key('gps_pause_button')));
      await tester.tap(find.byKey(const Key('gps_pause_button')));
      await tester.pump();
      expect(find.byKey(const Key('gps_resume_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('gps_resume_button')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('gps_finish_button')));
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan Sesi Lari'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('gps_save_summary_button')),
      );
      await tester.tap(find.byKey(const Key('gps_save_summary_button')));
      await tester.pumpAndSettle();

      expect(provider.runningSessions, hasLength(1));
      expect(provider.runningSessions.first.routeData, hasLength(2));
      expect(
        provider.runningSessions.first.distanceMeters,
        closeTo(166.8, 3.0),
      );

      await source.dispose();
    },
  );
}
