/// Bounded zoom state for one tree viewport.
///
/// The camera only owns the zoom factor; pan offsets stay with the scroll
/// controllers and card coordinates stay with the immutable domain layout.
/// 0042 adds three semantic zoom stops (overview/standard/detail) while fit-all
/// and pinch can travel down to [minZoom] (0.05).
class CameraController {
  CameraController({double initialZoom = 1.0})
    : _zoom = _initialZoom(initialZoom);

  static const double minZoom = 0.05;
  static const double maxZoom = 2.0;
  static const double overviewZoom = 0.5;
  static const double standardZoom = 1.0;
  static const double detailZoom = 1.6;
  static const List<double> zoomStops = <double>[
    overviewZoom,
    standardZoom,
    detailZoom,
  ];

  double _zoom;

  double get zoom => _zoom;
  bool get canZoomIn => _zoom < detailZoom - _epsilon;
  bool get canZoomOut => _zoom > overviewZoom + _epsilon;

  /// Next semantic stop above the current zoom, or `null` at the top stop.
  double? nextZoomIn() {
    for (final double stop in zoomStops) {
      if (stop > _zoom + _epsilon) {
        return stop;
      }
    }
    return null;
  }

  /// Next semantic stop below the current zoom, or `null` at the overview stop.
  double? nextZoomOut() {
    for (final double stop in zoomStops.reversed) {
      if (stop < _zoom - _epsilon) {
        return stop;
      }
    }
    return null;
  }

  double zoomIn() {
    final double? target = nextZoomIn();
    return target == null ? _zoom : setZoom(target);
  }

  double zoomOut() {
    final double? target = nextZoomOut();
    return target == null ? _zoom : setZoom(target);
  }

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
