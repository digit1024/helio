import 'package:flutter_test/flutter_test.dart';
import 'package:helio/api/models.dart';

void main() {
  group('HelioStatus', () {
    test('derives state from server field', () {
      final s = HelioStatus.fromJson({
        'state': 'Night',
        'scraper_online': true,
        'inverter_online': false,
        'seconds_since_heartbeat': 5,
        'capacity_w': 8000,
        'date': '2026-01-01',
      });
      expect(s.state, 'Night');
      expect(s.scraperOnline, isTrue);
      expect(s.inverterOnline, isFalse);
    });

    test('falls back to inverter_online when state missing', () {
      final s = HelioStatus.fromJson({'inverter_online': true});
      expect(s.state, 'Live');
    });
  });

  group('Scraper', () {
    test('parses telemetry + uptime', () {
      final sc = Scraper.fromJson({
        'scraper_id': 'ESPscrapper',
        'online': true,
        'rssi': -60,
        'free_heap': 22000,
        'uptime_s': 3725,
        'restarts': 2,
        'reason': 'asleep',
      });
      expect(sc.id, 'ESPscrapper');
      expect(sc.rssi, -60);
      expect(sc.uptime, '1h 2m');
      expect(sc.restarts, 2);
    });
  });

  test('TodayOverview hourly padded to 24', () {
    final t = TodayOverview.fromJson({
      'date': '2026-01-01',
      'power_w': 100,
      'hourly': [
        {'h': 12, 'power_w': 500},
      ],
    });
    expect(t.hourly.length, 24);
    expect(t.hourly[12], 500);
    expect(t.hourly[0], 0);
  });
}
