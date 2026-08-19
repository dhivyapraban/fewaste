import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/network/api_service.dart';
import '../models/vendor_model.dart';

class VendorProvider extends ChangeNotifier {
  List<VendorModel> _vendors = [];
  VendorModel? _selectedVendor;
  VendorTierType? _activeTierFilter;
  double _userLat = 12.9716; // Default fallback (e.g. Bangalore tech hub center)
  double _userLng = 77.5946;
  bool _isLoading = false;
  bool _isLocationPermissionGranted = false;

  List<VendorModel> get vendors => _vendors;
  VendorModel? get selectedVendor => _selectedVendor;
  VendorTierType? get activeTierFilter => _activeTierFilter;
  double get userLat => _userLat;
  double get userLng => _userLng;
  bool get isLoading => _isLoading;
  bool get isLocationPermissionGranted => _isLocationPermissionGranted;

  VendorProvider() {
    initLiveLocation();
  }

  Future<void> initLiveLocation() async {
    try {
      // 1. Request Location Permission
      final status = await Permission.location.request();
      if (status.isGranted) {
        _isLocationPermissionGranted = true;
        // 2. Fetch Real GPS Position
        final Position position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
        _userLat = position.latitude;
        _userLng = position.longitude;
      } else {
        _isLocationPermissionGranted = false;
      }
    } catch (e) {
      debugPrint('[VendorProvider] Geolocator position error: $e');
    }
    fetchNearbyVendors();
  }

  void setUserLocation(double lat, double lng) {
    _userLat = lat;
    _userLng = lng;
    fetchNearbyVendors();
  }

  void setTierFilter(VendorTierType? tier) {
    _activeTierFilter = tier;
    fetchNearbyVendors();
  }

  void selectVendor(VendorModel? vendor) {
    _selectedVendor = vendor;
    notifyListeners();
  }

  Future<void> fetchNearbyVendors() async {
    _isLoading = true;
    notifyListeners();

    try {
      String? tierStr;
      if (_activeTierFilter == VendorTierType.primary) {
        tierStr = 'primary';
      } else if (_activeTierFilter == VendorTierType.secondary) {
        tierStr = 'secondary';
      } else if (_activeTierFilter == VendorTierType.tertiary) {
        tierStr = 'tertiary';
      }

      _vendors = await ApiService().fetchNearbyVendors(
        latitude: _userLat,
        longitude: _userLng,
        radiusKm: 50.0,
        tier: tierStr,
      );
    } catch (e) {
      debugPrint('[VendorProvider] Fetch error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }
}
