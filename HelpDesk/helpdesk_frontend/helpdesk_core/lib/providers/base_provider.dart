import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../exceptions/api_exception.dart';
import '../models/paged_result.dart';
import 'auth_provider.dart';
import '../services/api_config.dart';

abstract class BaseProvider<T> extends ChangeNotifier {
  final String _endpoint;

  BaseProvider(String endpoint) : _endpoint = endpoint;

  String get baseUrl => ApiConfig.baseUrl;

  T fromJson(dynamic json) {
    throw UnimplementedError('fromJson nije implementiran za $T');
  }

  Future<PagedResult<T>> get({Map<String, dynamic>? filter}) async {
    var url = "$baseUrl/$_endpoint";
    if (filter != null && filter.isNotEmpty) {
      url = "$url?${getQueryString(filter)}";
    }
    final response = await _sendWithRetry(
      () => http.get(Uri.parse(url), headers: createHeaders()),
    );
    validateResponse(response);

    final data = jsonDecode(response.body);
    return PagedResult<T>(
      totalCount: data['totalCount'],
      items: List<T>.from((data['items'] as List).map((e) => fromJson(e))),
    );
  }

  Future<T> getById(int id) async {
    final url = "$baseUrl/$_endpoint/$id";
    final response = await _sendWithRetry(
      () => http.get(Uri.parse(url), headers: createHeaders()),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<T> insert(dynamic request) async {
    final url = "$baseUrl/$_endpoint";
    final response = await _sendWithRetry(
      () => http.post(Uri.parse(url), headers: createHeaders(), body: jsonEncode(request)),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<T> update(int id, [dynamic request]) async {
    final url = "$baseUrl/$_endpoint/$id";
    final response = await _sendWithRetry(
      () => http.put(Uri.parse(url), headers: createHeaders(), body: jsonEncode(request)),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<void> delete(int id) async {
    final url = "$baseUrl/$_endpoint/$id";
    final response = await _sendWithRetry(
      () => http.delete(Uri.parse(url), headers: createHeaders()),
    );
    validateResponse(response);
  }

  Map<String, String> createHeaders() {
    final token = AuthProvider.accessToken ?? "";
    return {
      "Content-Type": "application/json",
      "Authorization": "Bearer $token",
    };
  }

  /// Ako dobijemo 401, prvo probamo da obnovimo sesiju (preko app-specifičnog
  /// callback-a), pa ponovimo originalni request. Ovo je ekvivalent tvog
  /// _sendRequestWithRetry iz mobile verzije, samo bez direktne zavisnosti od UI-a.
  Future<http.Response> _sendWithRetry(Future<http.Response> Function() requestBuilder) async {
    var response = await requestBuilder();

    if (response.statusCode == 401 && ApiConfig.onSessionExpired != null) {
      final renewed = await ApiConfig.onSessionExpired!.call();
      if (renewed) {
        response = await requestBuilder();
      }
    }
    return response;
  }

  void validateResponse(http.Response response) {
    if (response.statusCode < 299) return;

    final parsed = ApiErrorParser.messageFromBody(response.body);

    if (response.statusCode == 401) {
      throw ApiClientException(parsed ?? 'Niste autorizirani. Prijavite se ponovo.');
    }
    if (response.statusCode == 403) {
      throw ApiClientException(parsed ?? 'Nemate dozvolu za ovu akciju.');
    }
    if (response.statusCode >= 500) {
      throw ApiClientException(parsed ?? 'Nešto se desilo, molimo pokušajte kasnije.');
    }
    throw ApiClientException(parsed ?? 'Nešto se desilo, molimo pokušajte kasnije.');
  }

  String getQueryString(Map params, {String prefix = '', bool inRecursion = false}) {
    String query = '';
    params.forEach((key, value) {
      if (value == null) return;
      final sep = query.isEmpty && !inRecursion ? '' : '&';
      if (value is String || value is int || value is double || value is bool) {
        final encoded = value is String ? Uri.encodeComponent(value) : value;
        query += '$sep$key=$encoded';
      } else if (value is DateTime) {
        query += '$sep$key=${value.toUtc().toIso8601String()}';
      }
    });
    return query;
  }
}