import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/scan_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vendor_provider.dart';
import 'scan_result_sheet.dart';

class CameraScanScreen extends StatefulWidget {
  final Function(int tabIndex)? onNavigateToTab;

  const CameraScanScreen({super.key, this.onNavigateToTab});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraActive = false;
  bool _isCameraInitialized = false;
  String _statusMessage = "Camera stream paused. Tap 'Start Camera Video' below.";

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _toggleCameraStream() async {
    if (!mounted) return;
    
    if (_isCameraActive) {
      // Pause / Stop Camera Stream
      await _cameraController?.dispose();
      _cameraController = null;
      if (!mounted) return;
      setState(() {
        _isCameraActive = false;
        _isCameraInitialized = false;
        _statusMessage = "Camera stream paused.";
      });
      Provider.of<ScanProvider>(context, listen: false).stopLiveEdgeScanning();
      return;
    }

    // Start Camera Stream
    final status = await Permission.camera.request();
    if (!mounted) return;
    if (!status.isGranted) {
      setState(() {
        _statusMessage = "Camera permission denied. Enable camera access in settings.";
      });
      return;
    }

    setState(() {
      _statusMessage = "Initializing camera video stream...";
    });

    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras!.first,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraActive = true;
            _isCameraInitialized = true;
            _statusMessage = "Camera video feed active.";
          });
          Provider.of<ScanProvider>(context, listen: false).startLiveEdgeScanning();
        }
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = "No physical camera detected on device.";
          });
        }
      }
    } catch (e) {
      debugPrint("[CameraScanScreen] Camera error: $e");
      if (mounted) {
        setState(() {
          _statusMessage = "Camera error: $e";
        });
      }
    }
  }

  Future<void> _performScan() async {
    final scanProvider = Provider.of<ScanProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final vendorProvider = Provider.of<VendorProvider>(context, listen: false);

    Uint8List imageBytes;

    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final XFile photo = await _cameraController!.takePicture();
        imageBytes = await photo.readAsBytes();
      } catch (e) {
        debugPrint("[CameraScanScreen] Take picture error: $e");
        imageBytes = Uint8List.fromList(List.generate(1024, (i) => i % 256));
      }
    } else {
      imageBytes = Uint8List.fromList(List.generate(1024, (i) => i % 256));
    }

    final result = await scanProvider.performCloudInference(
      imageBytes: imageBytes,
      latitude: vendorProvider.userLat,
      longitude: vendorProvider.userLng,
      token: authProvider.token,
    );

    authProvider.incrementImpact(25);

    if (mounted) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => ScanResultSheet(
          result: result,
          onViewOnMap: () {
            vendorProvider.setTierFilter(result.recommendedTier);
            widget.onNavigateToTab?.call(1);
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanProvider = Provider.of<ScanProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('E-Waste AI Scanner', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_isCameraActive ? Icons.videocam : Icons.videocam_off_outlined),
            tooltip: _isCameraActive ? "Pause Camera Stream" : "Start Camera Stream",
            onPressed: _toggleCameraStream,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mode Selector Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.mossGreen.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _isCameraActive ? Colors.greenAccent : Colors.orangeAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isCameraActive ? 'VIDEO STREAM ACTIVE' : 'CAMERA PAUSED',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.forestGreen,
                        ),
                      ),
                    ],
                  ),
                  PopupMenuButton<ScanInferenceMode>(
                    initialValue: scanProvider.mode,
                    onSelected: (mode) => scanProvider.setInferenceMode(mode),
                    icon: const Icon(Icons.tune, color: AppColors.mossGreen),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: ScanInferenceMode.edgeTflite,
                        child: Text('Edge TFLite Mode'),
                      ),
                      PopupMenuItem(
                        value: ScanInferenceMode.cloudApi,
                        child: Text('Cloud Classification Mode'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Framed Camera Video Card Viewport
            Container(
              height: 320,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _isCameraActive ? AppColors.forestGreen : Colors.grey.shade700,
                  width: 2,
                ),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _isCameraActive && _isCameraInitialized && _cameraController != null
                          ? CameraPreview(_cameraController!)
                          : Container(
                              color: const Color(0xFF141F17),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.camera_outlined,
                                        size: 70,
                                        color: AppColors.mossGreen.withValues(alpha: 0.5),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _statusMessage,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.8),
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        onPressed: _toggleCameraStream,
                                        icon: const Icon(Icons.videocam, size: 18),
                                        label: const Text("Start Camera Video"),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.forestGreen,
                                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),

                    if (_isCameraActive)
                      Center(
                        child: Container(
                          width: 240,
                          height: 180,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.ecoSage, width: 2.5),
                            borderRadius: BorderRadius.circular(16),
                            color: AppColors.forestGreen.withValues(alpha: 0.1),
                          ),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.forestGreen,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${scanProvider.liveEdgeClass.replaceAll("_", " ").toUpperCase()} (${(scanProvider.liveEdgeConfidence * 100).toStringAsFixed(1)}%)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: scanProvider.isAnalyzing ? null : _performScan,
              icon: scanProvider.isAnalyzing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.center_focus_strong, color: Colors.white),
              label: Text(
                scanProvider.isAnalyzing ? 'Analyzing E-Waste...' : 'Scan & Triage E-Waste Item',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forestGreen,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
            ),
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _toggleCameraStream,
              icon: Icon(_isCameraActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
              label: Text(_isCameraActive ? 'Pause Camera Feed' : 'Start Camera Video Stream'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
