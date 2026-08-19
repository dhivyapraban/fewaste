class InferenceLogModel {
  final String id;
  final String detectedClass;
  final double confidenceScore;
  final String mode; // 'edge_tflite' vs 'cloud_api'
  final int inferenceTimeMs;
  final DateTime createdAt;

  InferenceLogModel({
    required this.id,
    required this.detectedClass,
    required this.confidenceScore,
    required this.mode,
    required this.inferenceTimeMs,
    required this.createdAt,
  });

  factory InferenceLogModel.fromJson(Map<String, dynamic> json) {
    return InferenceLogModel(
      id: json['id'] ?? '',
      detectedClass: json['detected_class'] ?? 'motherboard',
      confidenceScore: (json['confidence_score'] ?? 0.90).toDouble(),
      mode: json['mode'] ?? 'edge_tflite',
      inferenceTimeMs: json['inference_time_ms'] ?? 42,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  bool get isEdgeMode => mode == 'edge_tflite';
}
