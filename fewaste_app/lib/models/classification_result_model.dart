import 'vendor_model.dart';

class ClassificationResultModel {
  final String detectedClass;
  final double confidenceScore;
  final VendorTierType recommendedTier;
  final String tierDescription;
  final List<String> acceptedMaterials;
  final int inferenceTimeMs;
  final String mode;
  final List<VendorModel> nearbyVendors;

  ClassificationResultModel({
    required this.detectedClass,
    required this.confidenceScore,
    required this.recommendedTier,
    required this.tierDescription,
    required this.acceptedMaterials,
    required this.inferenceTimeMs,
    required this.mode,
    required this.nearbyVendors,
  });

  factory ClassificationResultModel.fromJson(Map<String, dynamic> json) {
    VendorTierType tierVal = VendorTierType.primary;
    final tStr = (json['recommended_tier'] ?? '').toString().toLowerCase();
    if (tStr.contains('secondary')) {
      tierVal = VendorTierType.secondary;
    } else if (tStr.contains('tertiary')) {
      tierVal = VendorTierType.tertiary;
    }

    final rawVendors = json['nearby_vendors'] as List? ?? [];
    final vendors = rawVendors.map((v) => VendorModel.fromJson(v)).toList();

    return ClassificationResultModel(
      detectedClass: json['detected_class'] ?? 'motherboard',
      confidenceScore: (json['confidence_score'] ?? 0.90).toDouble(),
      recommendedTier: tierVal,
      tierDescription: json['tier_description'] ?? '',
      acceptedMaterials: List<String>.from(json['accepted_materials'] ?? []),
      inferenceTimeMs: json['inference_time_ms'] ?? 45,
      mode: json['mode'] ?? 'cloud_api',
      nearbyVendors: vendors,
    );
  }
}
