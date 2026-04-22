import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin/datatypes/node_types.dart';
import 'package:ar_flutter_plugin/datatypes/hittest_result_types.dart';
import 'package:ar_flutter_plugin/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/models/ar_anchor.dart';
import 'package:ar_flutter_plugin/models/ar_hittest_result.dart';
import 'package:ar_flutter_plugin/models/ar_node.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import '../models/app_constants.dart';
import '../models/models.dart';

class ARViewerScreen extends StatefulWidget {
  final String glbUrl;
  final HouseDesign design;

  const ARViewerScreen({
    super.key,
    required this.glbUrl,
    required this.design,
  });

  @override
  State<ARViewerScreen> createState() => _ARViewerScreenState();
}

class _ARViewerScreenState extends State<ARViewerScreen>
    with TickerProviderStateMixin {
  // AR managers
  ARSessionManager? _sessionManager;
  ARObjectManager? _objectManager;
  ARAnchorManager? _anchorManager;

  // State
  bool _arReady = false;
  bool _modelPlaced = false;
  bool _isPlacing = false;
  bool _showInstructions = true;
  String _statusText = 'Move camera to detect a flat surface…';
  ARNode? _placedNode;
  ARAnchor? _placedAnchor;

  // Scale & rotation controls
  double _scale = 0.01; // 1 cm per unit → real-world-ish
  double _rotation = 0.0;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Hide instructions after 5s
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _showInstructions = false);
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _sessionManager?.dispose();
    super.dispose();
  }

  // ── AR Lifecycle ─────────────────────────────────────────────

  void _onARViewCreated(
    ARSessionManager sessionManager,
    ARObjectManager objectManager,
    ARAnchorManager anchorManager,
    ARLocationManager locationManager,
  ) {
    _sessionManager = sessionManager;
    _objectManager = objectManager;
    _anchorManager = anchorManager;

    _sessionManager!.onInitialize(
      showAnimatedGuide: true,
      showFeaturePoints: false,
      showWorldOrigin: false,
      handleTaps: true,
      handlePans: false,
      handleRotation: false,
    );

    _objectManager!.onInitialize();

    _sessionManager!.onPlaneOrPointTap = _onPlaneTap;

    setState(() {
      _arReady = true;
      _statusText = 'Surface detected! Tap to place your house';
    });
  }

  Future<void> _onPlaneTap(List<ARHitTestResult> results) async {
    if (_isPlacing) return;
    final result = results.firstWhere(
      (r) => r.type == ARHitTestResultType.plane,
      orElse: () => results.first,
    );

    setState(() {
      _isPlacing = true;
      _statusText = 'Placing house model…';
    });

    // Remove previous model if any
    await _removePreviousModel();

    // Create anchor at tap point
    final anchor = ARPlaneAnchor(transformation: result.worldTransform);
    final didAdd = await _anchorManager!.addAnchor(anchor);
    if (!(didAdd ?? false)) {
      setState(() {
        _isPlacing = false;
        _statusText = 'Failed to anchor. Try again.';
      });
      return;
    }
    _placedAnchor = anchor;

    // Create node with the GLB model
    final node = ARNode(
      type: NodeType.webGLB,
      uri: widget.glbUrl,
      scale: vm.Vector3(_scale, _scale, _scale),
      position: vm.Vector3(0.0, 0.0, 0.0),
      rotation: vm.Vector4(0.0, 1.0, 0.0, _rotation),
    );

    final nodeAdded = await _objectManager!.addNode(node, planeAnchor: anchor);
    if (nodeAdded ?? false) {
      _placedNode = node;
      setState(() {
        _modelPlaced = true;
        _isPlacing = false;
        _statusText = 'House placed! Use controls to adjust';
      });
    } else {
      await _anchorManager!.removeAnchor(anchor);
      _placedAnchor = null;
      setState(() {
        _isPlacing = false;
        _statusText = 'Could not place model. Try again.';
      });
    }
  }

  Future<void> _removePreviousModel() async {
    if (_placedNode != null) {
      await _objectManager?.removeNode(_placedNode!);
      _placedNode = null;
    }
    if (_placedAnchor != null) {
      await _anchorManager?.removeAnchor(_placedAnchor!);
      _placedAnchor = null;
    }
    setState(() => _modelPlaced = false);
  }

  Future<void> _removeModel() async {
    await _removePreviousModel();
    setState(() => _statusText = 'Tap a surface to place the house again');
  }

  Future<void> _updateScale(double newScale) async {
    if (_placedNode == null) return;
    await _objectManager?.removeNode(_placedNode!);

    final newNode = ARNode(
      type: NodeType.webGLB,
      uri: widget.glbUrl,
      scale: vm.Vector3(newScale, newScale, newScale),
      position: vm.Vector3(0.0, 0.0, 0.0),
      rotation: vm.Vector4(0.0, 1.0, 0.0, _rotation),
    );
    if (_placedAnchor != null) {
      final added = await _objectManager?.addNode(newNode,
          planeAnchor: _placedAnchor as ARPlaneAnchor);
      if (added ?? false) {
        _placedNode = newNode;
        setState(() => _scale = newScale);
      }
    }
  }

  Future<void> _updateRotation(double delta) async {
    if (_placedNode == null) return;
    final newRot = _rotation + delta;
    await _objectManager?.removeNode(_placedNode!);
    final newNode = ARNode(
      type: NodeType.webGLB,
      uri: widget.glbUrl,
      scale: vm.Vector3(_scale, _scale, _scale),
      position: vm.Vector3(0.0, 0.0, 0.0),
      rotation: vm.Vector4(0.0, 1.0, 0.0, newRot),
    );
    if (_placedAnchor != null) {
      final added = await _objectManager?.addNode(newNode,
          planeAnchor: _placedAnchor as ARPlaneAnchor);
      if (added ?? false) {
        _placedNode = newNode;
        setState(() => _rotation = newRot);
      }
    }
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── AR View ──
          ARView(
            onARViewCreated: _onARViewCreated,
            planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          ),

          // ── Top bar ──
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 12),
                _buildStatusBanner(),
              ],
            ),
          ),

          // ── Instruction overlay (first 5s) ──
          if (_showInstructions && !_modelPlaced) _buildInstructionOverlay(),

          // ── Tap hint ──
          if (_arReady && !_modelPlaced && !_isPlacing && !_showInstructions)
            _buildTapHint(),

          // ── Placing spinner ──
          if (_isPlacing)
            Container(
              color: Colors.black.withOpacity(0.4),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 3),
                    const SizedBox(height: 16),
                    Text('Placing house…',
                        style: GoogleFonts.syne(
                            color: Colors.white, fontSize: 16)),
                  ],
                ),
              ),
            ),

          // ── Bottom controls (shown when model is placed) ──
          if (_modelPlaced)
            Positioned(
                bottom: 0, left: 0, right: 0, child: _buildBottomControls()),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Back
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AR Viewer',
                    style: GoogleFonts.syne(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text(widget.design.name,
                    style: TextStyle(
                        fontSize: 12, color: Colors.white.withOpacity(0.6))),
              ],
            ),
          ),
          // AR badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.view_in_ar, color: Colors.black, size: 14),
              const SizedBox(width: 4),
              Text('LIVE AR',
                  style: GoogleFonts.syne(
                      color: Colors.black,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, child) =>
                  Transform.scale(scale: _pulseAnim.value, child: child),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _modelPlaced ? AppColors.primary : AppColors.gold,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(_statusText,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.65),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, child) =>
                    Transform.scale(scale: _pulseAnim.value, child: child),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: Icon(Icons.phone_iphone,
                      color: AppColors.primary, size: 40),
                ),
              ),
              const SizedBox(height: 24),
              Text('Point at a flat surface',
                  style: GoogleFonts.syne(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                  textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'Slowly move your phone to detect floors or outdoor ground. A grid will appear when a surface is found.',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                    height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              _buildInstructionStep('1', 'Detect surface', Icons.grid_on),
              const SizedBox(height: 12),
              _buildInstructionStep('2', 'Tap to place house', Icons.touch_app),
              const SizedBox(height: 12),
              _buildInstructionStep(
                  '3', 'Scale & rotate freely', Icons.open_with),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionStep(String num, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
              gradient: AppColors.primaryGradient, shape: BoxShape.circle),
          child: Center(
              child: Text(num,
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w800))),
        ),
        const SizedBox(width: 12),
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      ]),
    );
  }

  Widget _buildTapHint() {
    return Center(
      child: AnimatedBuilder(
        animation: _pulseAnim,
        builder: (_, child) =>
            Transform.scale(scale: _pulseAnim.value, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.primary.withOpacity(0.5)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.touch_app, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text('Tap surface to place house',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withOpacity(0.85), Colors.transparent],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Design info chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.home_work_rounded, color: AppColors.primary, size: 16),
              const SizedBox(width: 8),
              Text(widget.design.name,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              Text('· ${widget.design.style}',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 16),

          // Scale slider
          _buildSliderRow(
            icon: Icons.open_in_full,
            label: 'Scale',
            value: _scale,
            min: 0.003,
            max: 0.05,
            onChanged: (v) => _updateScale(v),
          ),
          const SizedBox(height: 12),

          // Rotation control row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ControlBtn(
                icon: Icons.rotate_left,
                label: 'Rotate L',
                onTap: () => _updateRotation(-0.2617), // -15°
              ),
              const SizedBox(width: 12),
              _ControlBtn(
                icon: Icons.delete_outline,
                label: 'Remove',
                color: AppColors.accent,
                onTap: _removeModel,
              ),
              const SizedBox(width: 12),
              _ControlBtn(
                icon: Icons.rotate_right,
                label: 'Rotate R',
                onTap: () => _updateRotation(0.2617), // +15°
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: Colors.white.withOpacity(0.2),
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withOpacity(0.2),
              trackHeight: 3,
            ),
            child:
                Slider(value: value, min: min, max: max, onChanged: onChanged),
          ),
        ),
        Text('${(value * 100).toStringAsFixed(1)}x',
            style: TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _ControlBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ControlBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: c.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withOpacity(0.4)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: c, size: 22),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: c, fontSize: 10, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
