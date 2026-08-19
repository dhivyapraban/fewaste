enum VendorTierType { primary, secondary, tertiary }

class VendorModel {
  final String id;
  final String name;
  final VendorTierType tier;
  final List<String> acceptedMaterials;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;

  VendorModel({
    required this.id,
    required this.name,
    required this.tier,
    required this.acceptedMaterials,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
  });

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    VendorTierType tierVal = VendorTierType.primary;
    final tStr = (json['tier'] ?? '').toString().toLowerCase();
    if (tStr.contains('secondary')) {
      tierVal = VendorTierType.secondary;
    } else if (tStr.contains('tertiary')) {
      tierVal = VendorTierType.tertiary;
    }

    return VendorModel(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Recycling Facility',
      tier: tierVal,
      acceptedMaterials: List<String>.from(json['accepted_materials'] ?? []),
      address: json['address'] ?? '',
      latitude: (json['latitude'] ?? 12.9716).toDouble(),
      longitude: (json['longitude'] ?? 77.5946).toDouble(),
      distanceKm: (json['distance_km'] ?? 0.0).toDouble(),
    );
  }

  String get tierDisplayName {
    switch (tier) {
      case VendorTierType.primary:
        return "Primary Recycler (Triage)";
      case VendorTierType.secondary:
        return "Secondary Recycler (Reduction)";
      case VendorTierType.tertiary:
        return "Tertiary Recycler (Refining)";
    }
  }

  String get tierBadgeText {
    switch (tier) {
      case VendorTierType.primary:
        return "Primary (Triage)";
      case VendorTierType.secondary:
        return "Secondary (Reduction)";
      case VendorTierType.tertiary:
        return "Tertiary (Refining)";
    }
  }
}
