/// Bounded zoom state for one tree viewport.
///
/// The camera only owns the zoom factor; pan offsets stay with the scroll
/// controllers and card coordinates stay with the immutable domain layout.
/// Zoom is kept across center changes, branch collapse and scene history so
/// camera navigation never changes the tree geometry.
class CameraController {
  CameraController({double initialZoom = 1.0})
    : _zoom = _initialZoom(initialZoom);

  static const double minZoom = 0.5;
  static const double maxZoom = 2.0;
  static const double zoomStep = 0.25;

  double _zoom;

  double get zoom => _zoom;
  bool get canZoomIn => _zoom < maxZoom - _epsilon;
  bool get canZoomOut => _zoom > minZoom + _epsilon;

  double zoomIn() => setZoom(_zoom + zoomStep);
  double zoomOut() => setZoom(_zoom - zoomStep);

  /// Applies [value] clamped to [minZoom]..[maxZoom] and returns the result.
  double setZoom(double value) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'zoom must be finite');
    }
    _zoom = _clamp(value);
    return _zoom;
  }

  static double _initialZoom(double value) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'initialZoom', 'zoom must be finite');
    }
    return _clamp(value);
  }

  static double _clamp(double value) {
    return value.clamp(minZoom, maxZoom);
  }
}

const double _epsilon = 1e-9;
