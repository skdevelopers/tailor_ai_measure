import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

///
/// Draws pose skeleton on screen
///
class PosePainter extends CustomPainter {
  final Pose pose;

  PosePainter(this.pose);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 3;

    for (final landmark in pose.landmarks.values) {
      canvas.drawCircle(
        Offset(landmark.x, landmark.y),
        4,
        paint,
      );
    }

    /// Draw simple connections
    _drawLine(canvas, PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
    _drawLine(canvas, PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
    _drawLine(canvas, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
    _drawLine(canvas, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
    _drawLine(canvas, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
    _drawLine(canvas, PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);
  }

  void _drawLine(Canvas canvas, PoseLandmarkType a, PoseLandmarkType b) {
    final p1 = pose.landmarks[a];
    final p2 = pose.landmarks[b];

    if (p1 != null && p2 != null) {
      canvas.drawLine(
        Offset(p1.x, p1.y),
        Offset(p2.x, p2.y),
        Paint()
          ..color = Colors.blue
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}