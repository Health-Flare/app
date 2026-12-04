import 'dart:convert';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'package:health_flare/models/weather_snapshot.dart';

class WeatherService {
  WeatherService._();

  /// Checks current location permission, requesting it if not yet
  /// determined. Returns true when permission is granted (at least while
  /// in use), false when denied.
  ///
  /// Split out from [fetch] so callers that only need a yes/no answer —
  /// e.g. the weather opt-in step, which must send the user straight to
  /// the real OS permission prompt rather than deciding in custom UI
  /// (App Store guideline 5.1.1(iv)) — don't have to fetch a position too.
  static Future<bool> ensureLocationPermission({
    Future<LocationPermission> Function() checkPermission =
        Geolocator.checkPermission,
    Future<LocationPermission> Function() requestPermission =
        Geolocator.requestPermission,
  }) async {
    var permission = await checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
    }
    return permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever;
  }

  /// [ensureLocationPermission] with the real platform channel on both
  /// sides: the thing to override with a fake in tests, since there's no
  /// geolocator test double registered and the real one throws.
  static Future<bool> hasLocationPermission() => ensureLocationPermission();

  /// [requestPermission] shows the OS location prompt; the app lock wraps
  /// it so answering the prompt doesn't lock the app (#100).
  static Future<WeatherSnapshot?> fetch({
    Future<LocationPermission> Function() requestPermission =
        Geolocator.requestPermission,
  }) async {
    try {
      final granted = await ensureLocationPermission(
        requestPermission: requestPermission,
      );
      if (!granted) return null;

      // Get coarse position (faster; sufficient for city-level weather).
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      // Fetch weather from Open-Meteo (no API key required).
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${roundCoordinate(position.latitude)}'
        '&longitude=${roundCoordinate(position.longitude)}'
        '&current=temperature_2m,relative_humidity_2m,weather_code,surface_pressure,wind_speed_10m'
        '&forecast_days=1',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>;

      return WeatherSnapshot(
        temperatureCelsius: (current['temperature_2m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
        pressureHPa: (current['surface_pressure'] as num).toDouble(),
        humidityPercent: (current['relative_humidity_2m'] as num).toInt(),
        windSpeedKmh: (current['wind_speed_10m'] as num).toDouble(),
        capturedAt: DateTime.now(),
      );
    } on SocketException {
      return null;
    } catch (_) {
      return null;
    }
  }
}

/// Rounds a coordinate to 2 decimal places (about 1 km) before it is sent to
/// Open-Meteo. City-level weather needs no more, and the privacy copy promises
/// an approximate location. `LocationAccuracy.low` alone doesn't guarantee
/// that: Android can still return a precise fix.
String roundCoordinate(double value) => value.toStringAsFixed(2);
