import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/vendor_model.dart';
import '../../providers/vendor_provider.dart';

class VendorMapScreen extends StatefulWidget {
  const VendorMapScreen({super.key});

  @override
  State<VendorMapScreen> createState() => _VendorMapScreenState();
}

class _VendorMapScreenState extends State<VendorMapScreen> {
  final MapController _mapController = MapController();

  Color _getTierColor(VendorTierType tier) {
    switch (tier) {
      case VendorTierType.primary:
        return AppColors.primaryTier;
      case VendorTierType.secondary:
        return AppColors.secondaryTier;
      case VendorTierType.tertiary:
        return AppColors.tertiaryTier;
    }
  }

  IconData _getTierIcon(VendorTierType tier) {
    switch (tier) {
      case VendorTierType.primary:
        return Icons.warehouse_rounded;
      case VendorTierType.secondary:
        return Icons.precision_manufacturing_rounded;
      case VendorTierType.tertiary:
        return Icons.local_fire_department_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendorProvider = Provider.of<VendorProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userPos = LatLng(vendorProvider.userLat, vendorProvider.userLng);

    // Build map markers
    final List<Marker> markers = [
      // User current position marker
      Marker(
        point: userPos,
        width: 50,
        height: 50,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
              ),
            ),
          ),
        ),
      ),
    ];

    // Add vendor markers
    for (var vendor in vendorProvider.vendors) {
      final color = _getTierColor(vendor.tier);
      final isSelected = vendorProvider.selectedVendor?.id == vendor.id;

      markers.add(
        Marker(
          point: LatLng(vendor.latitude, vendor.longitude),
          width: isSelected ? 54 : 44,
          height: isSelected ? 54 : 44,
          child: GestureDetector(
            onTap: () {
              vendorProvider.selectVendor(vendor);
              _mapController.move(LatLng(vendor.latitude, vendor.longitude), 14.5);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.amber : Colors.white,
                  width: isSelected ? 3.5 : 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: isSelected ? 12 : 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                _getTierIcon(vendor.tier),
                color: Colors.white,
                size: isSelected ? 28 : 22,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // OpenStreetMap View Layer
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: userPos,
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.fewaste.fewaste_app',
              ),
              if (vendorProvider.selectedVendor != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [
                        userPos,
                        LatLng(
                          vendorProvider.selectedVendor!.latitude,
                          vendorProvider.selectedVendor!.longitude,
                        ),
                      ],
                      strokeWidth: 4.0,
                      color: _getTierColor(vendorProvider.selectedVendor!.tier),
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
          ),

          // Top Tier Filter Chips Overlay
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(
                    context,
                    label: 'All Tiers',
                    isSelected: vendorProvider.activeTierFilter == null,
                    color: AppColors.forestGreen,
                    onTap: () => vendorProvider.setTierFilter(null),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    context,
                    label: 'Primary (Triage)',
                    isSelected: vendorProvider.activeTierFilter == VendorTierType.primary,
                    color: AppColors.primaryTier,
                    onTap: () => vendorProvider.setTierFilter(VendorTierType.primary),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    context,
                    label: 'Secondary (Reduction)',
                    isSelected: vendorProvider.activeTierFilter == VendorTierType.secondary,
                    color: AppColors.secondaryTier,
                    onTap: () => vendorProvider.setTierFilter(VendorTierType.secondary),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    context,
                    label: 'Tertiary (Refining)',
                    isSelected: vendorProvider.activeTierFilter == VendorTierType.tertiary,
                    color: AppColors.tertiaryTier,
                    onTap: () => vendorProvider.setTierFilter(VendorTierType.tertiary),
                  ),
                ],
              ),
            ),
          ),

          // Location Refresh Action Floating Button
          Positioned(
            right: 16,
            bottom: vendorProvider.selectedVendor != null ? 240 : 20,
            child: FloatingActionButton(
              heroTag: 'recenter_map',
              backgroundColor: AppColors.forestGreen,
              onPressed: () {
                vendorProvider.initLiveLocation();
                _mapController.move(userPos, 14.0);
              },
              child: const Icon(Icons.my_location, color: Colors.white),
            ),
          ),

          // Selected Vendor Bottom Card
          if (vendorProvider.selectedVendor != null)
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                color: isDark ? AppColors.darkSurface : Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              vendorProvider.selectedVendor!.name,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.forestGreen,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => vendorProvider.selectVendor(null),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getTierColor(vendorProvider.selectedVendor!.tier).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              vendorProvider.selectedVendor!.tierBadgeText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _getTierColor(vendorProvider.selectedVendor!.tier),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.near_me, size: 14, color: AppColors.mossGreen),
                          const SizedBox(width: 4),
                          Text(
                            '${vendorProvider.selectedVendor!.distanceKm} km away',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Address: ${vendorProvider.selectedVendor!.address}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Accepted Outputs:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: vendorProvider.selectedVendor!.acceptedMaterials.map((mat) {
                          return Chip(
                            label: Text(mat, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      selectedColor: color,
      backgroundColor: Colors.white,
      onSelected: (_) => onTap(),
      elevation: 4,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}
