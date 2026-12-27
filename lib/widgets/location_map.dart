import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';

class LocationMap extends StatefulWidget {
  const LocationMap({
    super.key,
    required this.initialLocation,
    this.onLocationChanged,
    this.initialZoom = 13,
    this.hasSelection = true,
    this.showHint = true,
  });

  /// The middle of the country: where the map starts (zoomed out, with
  /// [hasSelection] false) when there is no pin yet.
  static const india = LatLng(22.5937, 78.9629);

  final LatLng initialLocation;
  final double initialZoom;
  final bool hasSelection;

  /// The line under the map. Off where the screen says it itself: the job
  /// form showed two lines and raw latitude / longitude.
  final bool showHint;
  final ValueChanged<LatLng>? onLocationChanged;

  @override
  State<LocationMap> createState() => _LocationMapState();
}

class _LocationMapState extends State<LocationMap> {
  final MapController _controller = MapController();
  late LatLng _selectedLocation;
  late double _zoom;
  late bool _hasSelection;
  bool _mapReady = false;
  // The map ignores drags until it is tapped once. A page scroll that
  // started over the map used to move the pin and rewrite the address.
  bool _unlocked = false;
  Timer? _dragReport;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _zoom = widget.initialZoom;
    _hasSelection = widget.hasSelection;
  }

  /// The parent moved the pin (an area was picked, an address looked up):
  /// move the map to it. The map used to be rebuilt from scratch for this,
  /// which locked it again after every tap, so it could never be dragged.
  @override
  void didUpdateWidget(covariant LocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hasSelection = widget.hasSelection;
    if (widget.initialLocation == oldWidget.initialLocation ||
        widget.initialLocation == _selectedLocation) {
      return;
    }
    // A drag still waiting to be reported is older than this move.
    _dragReport?.cancel();
    _selectedLocation = widget.initialLocation;
    _zoom = !widget.hasSelection
        ? widget.initialZoom
        : math.max(_zoom, widget.initialZoom);
    if (_mapReady) _controller.move(_selectedLocation, _zoom);
  }

  @override
  void dispose() {
    _dragReport?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _select(LatLng point) {
    _dragReport?.cancel();
    _controller.move(point, _zoom);
    setState(() {
      _selectedLocation = point;
      _hasSelection = true;
      _unlocked = true;
    });
    widget.onLocationChanged?.call(point);
  }

  void _changeZoom(double amount) {
    _zoom = (_zoom + amount).clamp(3, 18);
    _controller.move(_controller.camera.center, _zoom);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ColoredBox(
              color: const Color(0xFFE8EEF0),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _controller,
                    options: MapOptions(
                      initialCenter: widget.initialLocation,
                      initialZoom: _zoom,
                      minZoom: 3,
                      maxZoom: 18,
                      onMapReady: () => setState(() => _mapReady = true),
                      interactionOptions: InteractionOptions(
                        flags: _unlocked
                            ? InteractiveFlag.all & ~InteractiveFlag.rotate
                            : InteractiveFlag.none,
                      ),
                      onPositionChanged: (camera, hasGesture) {
                        _zoom = camera.zoom;
                        if (hasGesture && _unlocked) {
                          _selectedLocation = camera.center;
                          _hasSelection = true;
                          setState(() {});
                          // Report once the drag settles, not on every frame
                          // (each report looks the address up again).
                          _dragReport?.cancel();
                          final center = camera.center;
                          _dragReport = Timer(
                            const Duration(milliseconds: 500),
                            () => widget.onLocationChanged?.call(center),
                          );
                        }
                      },
                      onTap: (_, point) => _select(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.example.employer_kariger_app',
                        maxNativeZoom: 19,
                      ),
                      const RichAttributionWidget(
                        attributions: [
                          TextSourceAttribution('OpenStreetMap contributors'),
                        ],
                      ),
                    ],
                  ),
                  if (!_mapReady)
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Column(
                      children: [
                        _MapButton(
                          icon: LucideIcons.plus,
                          onTap: () => _changeZoom(1),
                        ),
                        const SizedBox(height: 6),
                        _MapButton(
                          icon: LucideIcons.minus,
                          onTap: () => _changeZoom(-1),
                        ),
                      ],
                    ),
                  ),
                  const Center(
                    child: IgnorePointer(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 44),
                        child: Icon(
                          LucideIcons.mapPin,
                          size: 56,
                          color: AppColors.primary,
                          shadows: [Shadow(color: Colors.white, blurRadius: 6)],
                        ),
                      ),
                    ),
                  ),
                  const Center(
                    child: IgnorePointer(
                      child: Icon(
                        LucideIcons.plus,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.showHint) const SizedBox(height: 7),
        if (widget.showHint)
          Text(
            !_hasSelection
                ? 'Tap the map to select a location'
                : 'Selected: ${_selectedLocation.latitude.toStringAsFixed(5)}, '
                      '${_selectedLocation.longitude.toStringAsFixed(5)}'
                      '${_unlocked ? '' : ' · Tap the map to move the pin'}',
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      elevation: 2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 38, height: 38, child: Icon(icon, size: 20)),
      ),
    );
  }
}
