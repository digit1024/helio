import 'package:dio/dio.dart';

import 'models.dart';

class HelioRepository {
  final Dio _dio;
  HelioRepository(this._dio);

  Future<String> login(String username, String password) async {
    final r = await _dio.post(
      '/api/v1/login',
      data: {'username': username, 'password': password},
    );
    return r.data['access_token'] as String;
  }

  Future<void> me() => _dio.get('/api/v1/me');

  Future<HelioStatus> status() async =>
      HelioStatus.fromJson((await _dio.get('/api/v1/status')).data);

  Future<TodayOverview> today() async =>
      TodayOverview.fromJson((await _dio.get('/api/v1/overview/today')).data);

  Future<DayData> day(String date) async => DayData.fromJson(
    (await _dio.get('/api/v1/day', queryParameters: {'date': date})).data,
  );

  Future<MonthData> month(String month) async => MonthData.fromJson(
    (await _dio.get('/api/v1/month', queryParameters: {'month': month})).data,
  );

  Future<YearData> year(int y) async => YearData.fromJson(
    (await _dio.get('/api/v1/year', queryParameters: {'year': y})).data,
  );

  Future<Summary> summary() async =>
      Summary.fromJson((await _dio.get('/api/v1/summary')).data);

  Future<List<Scraper>> scrapers() async {
    final r = await _dio.get('/api/v1/scrapers');
    return ((r.data['items'] as List?) ?? [])
        .map((e) => Scraper.fromJson(e))
        .toList();
  }

  Future<List<SeriesPoint>> series(
    String start,
    String end,
    String bucket,
  ) async {
    final r = await _dio.get(
      '/api/v1/series',
      queryParameters: {'start': start, 'end': end, 'bucket': bucket},
    );
    return ((r.data as List?) ?? [])
        .map((e) => SeriesPoint.fromJson(e))
        .toList();
  }
}
