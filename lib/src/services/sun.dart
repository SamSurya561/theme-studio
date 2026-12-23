import 'dart:math' as math;

/// Sunrise and sunset for a day, worked out on the phone (NOAA's sunrise
/// equation, about ±2 minutes). No location permission: it uses Chennai,
/// which is close enough anywhere in Tamil Nadu.
class SunTimes {
  const SunTimes(this.sunrise, this.sunset);
  final DateTime sunrise;
  final DateTime sunset;

  /// Between sunrise and sunset.
  bool isDay(DateTime t) => !t.isBefore(sunrise) && t.isBefore(sunset);

  static const _lat = 13.0827;
  static const _lng = 80.2707;

  static SunTimes forDay(DateTime day, {double lat = _lat, double lng = _lng}) {
    final d = DateTime(day.year, day.month, day.day);
    return SunTimes(d.add(_at(d, lat, lng, rising: true)), d.add(_at(d, lat, lng, rising: false)));
  }

  static double _rad(double deg) => deg * math.pi / 180;
  static double _deg(double rad) => rad * 180 / math.pi;
  static double _norm(double v, double max) => ((v % max) + max) % max;

  /// Time after local midnight.
  static Duration _at(DateTime date, double lat, double lng, {required bool rising}) {
    final n = date.difference(DateTime(date.year)).inDays + 1;
    final lngHour = lng / 15;
    final t = n + ((rising ? 6 : 18) - lngHour) / 24;
    final m = 0.9856 * t - 3.289;
    final l = _norm(m + 1.916 * math.sin(_rad(m)) + 0.020 * math.sin(_rad(2 * m)) + 282.634, 360);
    var ra = _norm(_deg(math.atan(0.91764 * math.tan(_rad(l)))), 360);
    ra = (ra + ((l / 90).floor() * 90 - (ra / 90).floor() * 90)) / 15;
    final sinDec = 0.39782 * math.sin(_rad(l));
    final cosDec = math.cos(math.asin(sinDec));
    final cosH = (math.cos(_rad(90.833)) - sinDec * math.sin(_rad(lat))) / (cosDec * math.cos(_rad(lat)));
    final h = (rising ? 360 - _deg(math.acos(cosH.clamp(-1.0, 1.0))) : _deg(math.acos(cosH.clamp(-1.0, 1.0)))) / 15;
    final ut = _norm(h + ra - 0.06571 * t - 6.622 - lngHour, 24);
    final local = _norm(ut + date.timeZoneOffset.inMinutes / 60, 24);
    return Duration(minutes: (local * 60).round());
  }
}
