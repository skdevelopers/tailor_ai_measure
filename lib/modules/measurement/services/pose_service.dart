import 'dart:io';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

///
/// Pose Detection Service
/// Extracts body landmarks from image
///
class PoseService {
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.single,
      model: PoseDetectionModel.accurate, // use accurate for better precision
    ),
  );

  Future<Pose?> detectPose(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);

    final poses = await _poseDetector.processImage(inputImage);

    if (poses.isEmpty) return null;

    return poses.first;
  }

  void dispose() {
    _poseDetector.close();
  }
}