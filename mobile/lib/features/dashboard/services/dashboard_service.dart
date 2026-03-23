import 'package:dio/dio.dart';
import '../models/dashboard_data.dart';

class DashboardService {
  final Dio _dio;

  DashboardService({required Dio dio}) : _dio = dio;

  Future<DashboardData> fetchDashboard() async {
    final response = await _dio.get('/api/v1/dashboard');
    return DashboardData.fromJson(response.data as Map<String, dynamic>);
  }
}
