import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_error.dart';
import 'phone_date.dart';

class ApiService {
  ApiService._internal();
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  String _baseUrl = apiBaseUrl;

  // Set base URL if backend is remote
  void setBaseUrl(String url) {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  // Patient code persistence
  static const _patientCodeKey = 'patient_code';

  Future<void> savePatientCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_patientCodeKey, code.trim().toUpperCase());
  }

  Future<String?> getPatientCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_patientCodeKey);
  }

  Future<void> clearPatientCode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_patientCodeKey);
  }

  Map<String, String> _headers(String patientCode) => <String, String>{
        'Content-Type': 'application/json',
        'X-Patient-Code': patientCode,
        // The patient's own "today": the server runs in UTC.
        'X-Local-Date': phoneDate(),
      };

  // Submits too: the server keeps one entry per day, so sending again after a
  // lost answer is safe.
  static const _timeLimit = Duration(seconds: 20);

  /// Waits for [request], but not forever.
  Future<http.Response> _answer(Future<http.Response> request) async {
    try {
      return await request.timeout(_timeLimit);
    } on FormatException {
      // A code typed in Cyrillic cannot even be sent, so it is not a real one.
      throw const ApiException(ApiErrorKind.notFound);
    } catch (_) {
      throw const ApiException(ApiErrorKind.noConnection);
    }
  }

  /// Like [_answer], and an answer that is not a success is an error.
  Future<http.Response> _success(Future<http.Response> request) async {
    final response = await _answer(request);
    final status = response.statusCode;
    if (status >= 200 && status < 300) return response;
    throw ApiException(
      switch (status) {
        404 => ApiErrorKind.notFound,
        429 => ApiErrorKind.tooManyRequests,
        _ => ApiErrorKind.server,
      },
      statusCode: status,
    );
  }

  /// Like [_success], for the calls that answer with JSON.
  Future<Map<String, dynamic>> _json(Future<http.Response> request) async {
    final response = await _success(request);
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(ApiErrorKind.server, statusCode: response.statusCode);
    }
  }

  Future<http.Response> sendWeekly({
    required String patientCode,
    required int flatusControl,
    required int liquidStoolLeakage,
    required int bowelFrequency,
    required int repeatBowelOpening,
    required int urgencyToToilet,
    String? entryDate,
    Map<String, dynamic>? rawData,
  }) async {
    final uri = Uri.parse('$_baseUrl/sendWeekly');
    final body = jsonEncode({
      'flatus_control': flatusControl,
      'liquid_stool_leakage': liquidStoolLeakage,
      'bowel_frequency': bowelFrequency,
      'repeat_bowel_opening': repeatBowelOpening,
      'urgency_to_toilet': urgencyToToilet,
      'entry_date': entryDate,
      'raw_data': rawData,
    });
    return _success(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<http.Response> sendDaily({
    required String patientCode,
    int? bristolScale,
    String? entryDate,
    Map<String, dynamic>? foodConsumption,
    Map<String, dynamic>? drinkConsumption,
    Map<String, dynamic>? rawData,
  }) async {
    final uri = Uri.parse('$_baseUrl/sendDaily');
    final body = jsonEncode({
      'entry_date': entryDate,
      'bristol_scale': bristolScale,
      'food_consumption': foodConsumption,
      'drink_consumption': drinkConsumption,
      'raw_data': rawData,
    });
    return _success(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<http.Response> sendMonthly({
    required String patientCode,
    int? qolScore,
    String? entryDate,
    Map<String, dynamic>? rawData,
  }) async {
    final uri = Uri.parse('$_baseUrl/sendMonthly');
    final body = jsonEncode({
      'entry_date': entryDate,
      'qol_score': qolScore,
      'raw_data': rawData,
    });
    return _success(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<http.Response> sendEq5d5l({
    required String patientCode,
    required int mobility,
    required int selfCare,
    required int usualActivities,
    required int painDiscomfort,
    required int anxietyDepression,
    int? healthVas,
    String? entryDate,
    Map<String, dynamic>? rawData,
  }) async {
    final uri = Uri.parse('$_baseUrl/sendEq5d5l');
    final body = jsonEncode({
      'mobility': mobility,
      'self_care': selfCare,
      'usual_activities': usualActivities,
      'pain_discomfort': painDiscomfort,
      'anxiety_depression': anxietyDepression,
      'health_vas': healthVas,
      'entry_date': entryDate,
      'raw_data': rawData,
    });
    return _success(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<Map<String, dynamic>> getLarsData({
    required String patientCode,
    required String period, // "weekly", "monthly", or "yearly"
  }) async {
    final uri = Uri.parse('$_baseUrl/getLarsData?period=$period');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }

  Future<Map<String, dynamic>> validatePatientCode({
    required String patientCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/validatePatientCode');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }

  Future<Map<String, dynamic>> updatePatientProfile({
    required String patientCode,
    String? email,
    required bool agreedToTerms,
    required bool agreedToPromos,
  }) async {
    final uri = Uri.parse('$_baseUrl/updatePatientProfile');
    final body = jsonEncode({
      'email': email,
      'agreed_to_terms': agreedToTerms,
      'agreed_to_promos': agreedToPromos,
    });
    
    return _json(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<Map<String, dynamic>> getPatientProfile({
    required String patientCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/getPatientProfile');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }
  
  Future<Map<String, dynamic>> unsubscribePatient({
    required String patientCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/unsubscribePatient');
    return _json(http.post(uri, headers: _headers(patientCode)));
  }

  Future<Map<String, dynamic>> subscribePatient({
    required String patientCode,
    required String email,
  }) async {
    final uri = Uri.parse('$_baseUrl/subscribePatient');
    final body = jsonEncode({'email': email});
    return _json(http.post(uri, headers: _headers(patientCode), body: body));
  }

  Future<http.Response> sendSteps({
    required String patientCode,
    required List<Map<String, dynamic>> steps,
  }) async {
    final uri = Uri.parse('$_baseUrl/sendSteps');
    final body = jsonEncode({'steps': steps});
    // The step sync reads the status itself.
    return _answer(http.post(uri, headers: _headers(patientCode), body: body));
  }

  /// Returns the date from which the client should start syncing steps.
  Future<Map<String, dynamic>> getStepsSyncInfo({
    required String patientCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/getStepsSyncInfo');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }

  Future<Map<String, dynamic>> getStepsChartData({
    required String patientCode,
    required String period, // "weekly", "monthly", or "yearly"
  }) async {
    final uri = Uri.parse('$_baseUrl/getStepsChartData?period=$period');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }

  Future<Map<String, dynamic>> getNextQuestionnaire({
    required String patientCode,
  }) async {
    final uri = Uri.parse('$_baseUrl/getNextQuestionnaire');
    return _json(http.get(uri, headers: _headers(patientCode)));
  }

  /// Fetch today's already-saved entry for [type] (daily/weekly/monthly/eq5d5l).
  /// Used to pre-fill a questionnaire form when the user wants to edit an
  /// answer they already submitted earlier today.
  /// Returns the inner `data` map, or null if there is no entry for today.
  Future<Map<String, dynamic>?> getTodayEntry({
    required String patientCode,
    required String type,
  }) async {
    final uri = Uri.parse('$_baseUrl/getTodayEntry?type=$type');
    final decoded = await _json(http.get(uri, headers: _headers(patientCode)));
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    return null;
  }
}
