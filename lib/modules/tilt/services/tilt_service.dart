import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';

///
/// FINAL Tilt Service (Stable + Device Agnostic)
/// Works correctly across Samsung / Xiaomi / etc
///
class TiltService {
  StreamSubscription? _subscription;

  Function(bool isAligned)? onTiltChanged;

  void start() {
    _subscription = accelerometerEvents.listen((event) {
      final double x = event.x;
      final double y = event.y;
      final double z = event.z;

      /// Magnitude (gravity normalization)
      final double g = sqrt(x * x + y * y + z * z);

      final double nx = x / g;
      final double ny = y / g;
      final double nz = z / g;

      /// ---------------------------
      /// CORE LOGIC
      /// ---------------------------

      /// Flat phone → Z ≈ ±1
      final bool isFlat = nz.abs() > 0.85;

      /// Vertical phone → Z small
      final bool isVertical = nz.abs() < 0.6;

      /// Side tilt check (avoid extreme sideways)
      final bool notSideways = nx.abs() < 0.6;

      /// Final condition
      final bool isAligned = isVertical && !isFlat && notSideways;

      if (onTiltChanged != null) {
        onTiltChanged!(isAligned);
      }
    });
  }

  void stop() {
    _subscription?.cancel();
  }
}