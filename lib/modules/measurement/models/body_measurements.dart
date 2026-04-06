class BodyMeasurements {
  final double heightCm;
  final double shoulderCm;
  final double armLengthCm;
  final double bodyPixelHeight;
  final double scale;

  BodyMeasurements({
    required this.heightCm,
    required this.shoulderCm,
    required this.armLengthCm,
    required this.bodyPixelHeight,
    required this.scale,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'height_cm': heightCm,
      'shoulder_cm': shoulderCm,
      'arm_length_cm': armLengthCm,
      'body_pixel_height': bodyPixelHeight,
      'scale': scale,
    };
  }
}