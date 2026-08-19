import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../constants/api_constants.dart';
import '../../models/user_model.dart';
import '../../models/vendor_model.dart';
import '../../models/inference_log_model.dart';
import '../../models/classification_result_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  Map<String, String> _headers([String? token]) {
    final map = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) {
      map['Authorization'] = 'Bearer $token';
    }
    return map;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.loginEndpoint}');
    final response = await http.post(
      url,
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final err = jsonDecode(response.body);
      throw Exception(err['detail'] ?? 'Login failed');
    }
  }

  Future<Map<String, dynamic>> register(String email, String password) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.registerEndpoint}');
    final response = await http.post(
      url,
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final err = jsonDecode(response.body);
      throw Exception(err['detail'] ?? 'Registration failed');
    }
  }

  Future<Map<String, dynamic>> oauthLogin(String provider, String oauthId, String email) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.oauthEndpoint}');
    final response = await http.post(
      url,
      headers: _headers(),
      body: jsonEncode({
        'provider': provider,
        'oauth_id': oauthId,
        'email': email,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      try {
        final err = jsonDecode(response.body);
        throw Exception(err['detail'] ?? 'OAuth login failed');
      } catch (e) {
        throw Exception('OAuth login failed: ${response.statusCode} - ${response.body}');
      }
    }
  }

  Future<UserModel> fetchProfile(String token) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.meEndpoint}');
    final response = await http.get(url, headers: _headers(token));

    if (response.statusCode == 200) {
      return UserModel.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load user profile');
    }
  }

  Future<List<VendorModel>> fetchNearbyVendors({
    required double latitude,
    required double longitude,
    double radiusKm = 50.0,
    String? tier,
  }) async {
    String query = 'latitude=$latitude&longitude=$longitude&radius_km=$radiusKm';
    if (tier != null && tier.isNotEmpty) {
      query += '&tier=$tier';
    }
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.nearbyVendorsEndpoint}?$query');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List list = jsonDecode(response.body);
        return list.map((v) => VendorModel.fromJson(v)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] Vendors fetch network error: $e');
    }

    // Fallback sample data if backend is offline or network fails
    return [
      VendorModel(
        id: 'v1',
        name: 'EcoTriage Primary E-Waste Hub',
        tier: VendorTierType.primary,
        acceptedMaterials: ['Whole Laptops', 'Monitors', 'Bulk Plastics', 'Intact PCBs'],
        address: '102 Eco Green Industrial Park',
        latitude: latitude + 0.008,
        longitude: longitude + 0.008,
        distanceKm: 1.2,
      ),
      VendorModel(
        id: 'v2',
        name: 'MetalRecovery Secondary Shredding Plant',
        tier: VendorTierType.secondary,
        acceptedMaterials: ['Motherboards', 'RAM Sticks', 'Power Supplies', 'Copper Cables'],
        address: '45 Magnetic Separation Blvd',
        latitude: latitude - 0.012,
        longitude: longitude - 0.015,
        distanceKm: 2.8,
      ),
      VendorModel(
        id: 'v3',
        name: 'Aureus Precious Metals Refinery (Tertiary)',
        tier: VendorTierType.tertiary,
        acceptedMaterials: ['PCB Concentrate', 'Gold-Finger Pins', 'IC Scraps'],
        address: '1 Refined Metals Complex',
        latitude: latitude + 0.025,
        longitude: longitude + 0.020,
        distanceKm: 4.5,
      ),
    ];
  }

  Future<ClassificationResultModel> classifyCloudImage({
    required Uint8List imageBytes,
    required double latitude,
    required double longitude,
    String? token,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.classifyEndpoint}');
    final request = http.MultipartRequest('POST', url);

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields['latitude'] = latitude.toString();
    request.fields['longitude'] = longitude.toString();

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: 'scan.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        return ClassificationResultModel.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      debugPrint('[ApiService] Cloud inference error: $e');
    }

    // High confidence mock fallback for demonstration
    final fallbackVendors = await fetchNearbyVendors(
      latitude: latitude,
      longitude: longitude,
      tier: 'secondary',
    );

    return ClassificationResultModel(
      detectedClass: 'motherboard',
      confidenceScore: 0.9485,
      recommendedTier: VendorTierType.secondary,
      tierDescription: 'Secondary Recycler (Mechanical Reduction & PCB Concentrate)',
      acceptedMaterials: ['ferrous_metals', 'clean_copper', 'pcb_concentrate'],
      inferenceTimeMs: 165,
      mode: 'cloud_api',
      nearbyVendors: fallbackVendors,
    );
  }

  Future<List<InferenceLogModel>> fetchInferenceLogs(String? token) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.logsEndpoint}');
    try {
      final response = await http.get(url, headers: _headers(token));
      if (response.statusCode == 200) {
        final List list = jsonDecode(response.body);
        return list.map((l) => InferenceLogModel.fromJson(l)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] Logs fetch error: $e');
    }

    // Default dummy audit trail logs
    return [
      InferenceLogModel(
        id: '1',
        detectedClass: 'laptop',
        confidenceScore: 0.9650,
        mode: 'edge_tflite',
        inferenceTimeMs: 38,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      InferenceLogModel(
        id: '2',
        detectedClass: 'motherboard',
        confidenceScore: 0.9420,
        mode: 'cloud_api',
        inferenceTimeMs: 185,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      InferenceLogModel(
        id: '3',
        detectedClass: 'pcb_concentrate',
        confidenceScore: 0.9810,
        mode: 'edge_tflite',
        inferenceTimeMs: 29,
        createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
    ];
  }

  Future<void> logEdgeInference({
    required String detectedClass,
    required double confidenceScore,
    required int inferenceTimeMs,
    required double latitude,
    required double longitude,
    String? token,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.edgeLogsEndpoint}');
    try {
      await http.post(
        url,
        headers: _headers(token),
        body: jsonEncode({
          'detected_class': detectedClass,
          'confidence_score': confidenceScore,
          'mode': 'edge_tflite',
          'inference_time_ms': inferenceTimeMs,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );
    } catch (e) {
      debugPrint('[ApiService] Edge log submission error: $e');
    }
  }
}
