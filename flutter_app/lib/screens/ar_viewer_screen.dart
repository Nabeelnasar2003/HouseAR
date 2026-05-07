import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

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

  static String getModelPath(String designName) {
    final name = designName.toLowerCase();
    if (name.contains('grand manor')) return 'assets/models/grand_manor.glb';
    if (name.contains('urban sanctuary')) return 'assets/models/urban_sanctuary.glb';
    if (name.contains('horizon retreat')) return 'assets/models/horizon_retreat.glb';
    return 'assets/models/default_house.glb';
  }

  @override
  State<ARViewerScreen> createState() => _ARViewerScreenState();
}

class _ARViewerScreenState extends State<ARViewerScreen>
    with TickerProviderStateMixin {
  ARSessionManager? _sessionManager;
  ARObjectManager? _objectManager;
  ARAnchorManager? _anchorManager;

  bool _arReady = false;
  bool _modelPlaced = false;
  bool _isPlacing = false;
  bool _showInstructions = true;

  String _statusText = 'Preparing model...';

  ARNode? _placedNode;
  ARAnchor? _placedAnchor;

  double _scale = 0.02;
  double _rotation = 0.0;

  String? _localGlbPath;
  bool _isWebModel = false;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    _pulseCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _prepareModel();

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _showInstructions = false);
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _sessionManager?.dispose();
    super.dispose();
  }

  Future<void> _prepareModel() async {
    try {
      setState(() => _statusText = 'Loading your 3D design...');

      final assetPath = ARViewerScreen.getModelPath(widget.design.name);
      final dir = await getApplicationDocumentsDirectory();
      final localPath = '${dir.path}/${widget.design.id}.glb';

      // Copy asset to local file for AR plugin
      final byteData = await rootBundle.load(assetPath);
      final file = File(localPath);
      await file.writeAsBytes(byteData.buffer.asUint8List());

      setState(() {
        _localGlbPath = localPath;
        _isWebModel = false;
        _statusText = 'Move camera to detect floor';
      });
    } catch (e) {
      print('AR Local Model Error: $e');
      setState(() {
        _localGlbPath = 'https://github.com/mrdoob/three.js/raw/dev/examples/models/gltf/LittlestTokyo.glb';
        _isWebModel = true;
        _statusText = 'Using fallback model (local error)';
      });
    }
  }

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
      if (_localGlbPath != null) {
        _statusText = 'Tap floor to place house';
      }
    });
  }

  Future<void> _onPlaneTap(List<ARHitTestResult> results) async {
    if (_isPlacing) return;
    if (_localGlbPath == null) return;

    final result = results.firstWhere(
      (r) => r.type == ARHitTestResultType.plane,
      orElse: () => results.first,
    );

    setState(() {
      _isPlacing = true;
      _statusText = 'Placing house...';
    });

    await _removePreviousModel();

    final anchor = ARPlaneAnchor(
      transformation: result.worldTransform,
    );

    final didAdd = await _anchorManager!.addAnchor(anchor);

    if (!(didAdd ?? false)) {
      setState(() {
        _isPlacing = false;
        _statusText = 'Anchor failed';
      });
      return;
    }

    _placedAnchor = anchor;

    final node = ARNode(
      type: _isWebModel ? NodeType.webGLB : NodeType.localGLTF2,
      uri: _localGlbPath!,
      scale: vm.Vector3(_scale, _scale, _scale),
      position: vm.Vector3.zero(),
      rotation: vm.Vector4(0, 1, 0, _rotation),
    );

    bool added = false;
    try {
      added = (await _objectManager!.addNode(node, planeAnchor: anchor)) ?? false;

      if (!added && !_isWebModel) {
        final fallbackNode = ARNode(
          type: NodeType.webGLB,
          uri: 'https://github.com/mrdoob/three.js/raw/dev/examples/models/gltf/LittlestTokyo.glb',
          scale: vm.Vector3(_scale, _scale, _scale),
          position: vm.Vector3.zero(),
          rotation: vm.Vector4(0, 1, 0, _rotation),
        );
        added = (await _objectManager!.addNode(fallbackNode, planeAnchor: anchor)) ?? false;
        if (added) _placedNode = fallbackNode;
      } else if (added) {
        _placedNode = node;
      }
    } catch (e) {
      print('AR Placement Error: $e');
    }

    if (added) {
      setState(() {
        _modelPlaced = true;
        _isPlacing = false;
        _statusText = 'House placed!';
      });
    } else {
      await _anchorManager!.removeAnchor(anchor);
      setState(() {
        _isPlacing = false;
        _statusText = 'Try tapping again';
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
    setState(() {
      _modelPlaced = false;
      _statusText = 'Tap floor to place house';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          ARView(
            onARViewCreated: _onARViewCreated,
            planeDetectionConfig: PlaneDetectionConfig.horizontal,
          ),
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    widget.design.name,
                    style: GoogleFonts.syne(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 110,
            left: 0,
            right: 0,
            child: Center(
              child: ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    _statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_modelPlaced)
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.zoom_out_map, color: Colors.white70, size: 20),
                        const SizedBox(width: 10),
                        const Text('Scale', style: TextStyle(color: Colors.white)),
                        Expanded(
                          child: Slider(
                            value: _scale,
                            min: 0.005,
                            max: 0.1,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              setState(() => _scale = val);
                              if (_placedNode != null) {
                                _placedNode!.scale = vm.Vector3(val, val, val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildRotateBtn(Icons.rotate_left, -0.5),
                        ElevatedButton.icon(
                          onPressed: _removePreviousModel,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('Reset'),
                        ),
                        _buildRotateBtn(Icons.rotate_right, 0.5),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRotateBtn(IconData icon, double delta) {
    return IconButton(
      onPressed: () {
        setState(() => _rotation += delta);
        if (_placedNode != null) {
          _placedNode!.rotation = vm.Matrix3.rotationY(_rotation);
        }
      },
      icon: Icon(icon, color: Colors.white, size: 30),
    );
  }
}