import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

class ModelViewerScreen extends StatelessWidget {
  final String glbUrl;
  final String title;
  final bool isAsset;

  const ModelViewerScreen({
    super.key,
    required this.glbUrl,
    required this.title,
    this.isAsset = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.black,
      ),
      body: ModelViewer(
        src: glbUrl,
        autoRotate: true,
        cameraControls: true,
        backgroundColor: Colors.black,
        cameraOrbit: "0deg 75deg 4m",
      ),
    );
  }
}
