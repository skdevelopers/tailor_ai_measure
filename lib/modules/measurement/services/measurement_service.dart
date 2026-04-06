import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../models/body_measurements.dart';

class MeasurementService {
  final double userHeightCm;

  MeasurementService({
    required this.userHeightCm,
  });

  BodyMeasurements calculate(Pose pose) {
    final Map<PoseLandmarkType, PoseLandmark> landmarks = pose.landmarks;

    final PoseLandmark? leftAnkle = landmarks[PoseLandmarkType.leftAnkle];
    final PoseLandmark? rightAnkle = landmarks[PoseLandmarkType.rightAnkle];
    final PoseLandmark? nose = landmarks[PoseLandmarkType.nose];
    final PoseLandmark? leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final PoseLandmark? rightShoulder =
    landmarks[PoseLandmarkType.rightShoulder];
    final PoseLandmark? leftWrist = landmarks[PoseLandmarkType.leftWrist];

    if (leftAnkle == null ||
        rightAnkle == null ||
        nose == null ||
        leftShoulder == null ||
        rightShoulder == null ||
        leftWrist == null) {
      throw Exception('Required landmarks missing for measurement calculation');
    }

    final double bottomY = (leftAnkle.y + rightAnkle.y) / 2.0;
    final double topY = nose.y;
    final double bodyPixelHeight = (bottomY - topY).abs();

    if (bodyPixelHeight == 0) {
      throw Exception('Invalid body pixel height');
    }

    final double scale = userHeightCm / bodyPixelHeight;

    final double shoulderPixels = _distance(
      leftShoulder.x,
      leftShoulder.y,
      rightShoulder.x,
      rightShoulder.y,
    );

    final double armPixels = _distance(
      leftShoulder.x,
      leftShoulder.y,
      leftWrist.x,
      leftWrist.y,
    );

    return BodyMeasurements(
      heightCm: userHeightCm,
      shoulderCm: shoulderPixels * scale,
      armLengthCm: armPixels * scale,
      bodyPixelHeight: bodyPixelHeight,
      scale: scale,
    );
  }

  double _distance(double x1, double y1, double x2, double y2) {
    return sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
  }
}