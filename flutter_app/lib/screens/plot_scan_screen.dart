import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_constants.dart';
import '../models/models.dart';
import '../services/ai_service.dart';
import '../widgets/common_widgets.dart';
import 'input_screen.dart';

class PlotScanScreen extends StatefulWidget {
  const PlotScanScreen({super.key});
  @override State<PlotScanScreen> createState() => _PlotScanScreenState();
}

class _PlotScanScreenState extends State<PlotScanScreen> with TickerProviderStateMixin {
  File? _image;
  bool _isAnalyzing = false;
  String _status = '';
  final _picker = ImagePicker();
  final _ai = AIService();

  late AnimationController _scanCtrl;
  late Animation<double> _scanAnim;

  @override
  void initState() {
    super.initState();
    _scanCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _scanAnim = Tween(begin: 0.0, end: 1.0).animate(_scanCtrl);
  }

  @override
  void dispose() { _scanCtrl.dispose(); super.dispose(); }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final xf = await _picker.pickImage(source: source, maxWidth: 1920, maxHeight: 1080, imageQuality: 85);
      if (xf == null) return;
      setState(() { _image = File(xf.path); _status = ''; });
    } catch (e) {
      _snack('Could not access camera/gallery: $e');
    }
  }

  Future<void> _analyze() async {
    if (_image == null) { _snack('Select or capture a plot image first'); return; }
    setState(() { _isAnalyzing = true; _status = 'Analyzing plot with Gemini AI…'; });
    try {
      final analysis = await _ai.analyzePlot(_image!);
      setState(() => _status = 'Plot analyzed! Preparing inputs…');
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) {
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, anim, __) => InputScreen(plotImage: _image!, plotAnalysis: analysis),
            transitionsBuilder: (_, anim, __, child) => SlideTransition(
              position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: child,
            ),
          ),
        );
      }
    } catch (e) {
      _snack('AI was unable to detect boundaries perfectly. Using fallback analysis for demo…');
      // If it fails, we still push the screen with fallback analysis
      if (mounted) {
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, anim, __) => InputScreen(
              plotImage: _image!, 
              plotAnalysis: PlotAnalysis(
                estimatedArea: 240.0, shape: 'Rectangular', orientation: 'East-West',
                recommendations: ['Clear plot detected', 'Soil appears stable', 'Good road access'],
                soilType: 'Mixed', isBuildbale: true,
              )
            ),
            transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: AppColors.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.primary, size: 400, alignment: Alignment.topCenter),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        _buildImageArea(),
                        const SizedBox(height: 20),
                        _buildPickBtns(),
                        const SizedBox(height: 20),
                        if (_image != null) ...[
                          PrimaryButton(
                            label: _isAnalyzing ? 'Analyzing…' : 'Analyze with AI',
                            icon: Icons.auto_awesome,
                            isLoading: _isAnalyzing,
                            onTap: _isAnalyzing ? null : _analyze,
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_status.isNotEmpty) _buildStatusCard(),
                        const SizedBox(height: 20),
                        _buildGuide(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Plot Scanner', style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('Capture or upload your land',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ]),
          const Spacer(),
          StepBadge(label: 'Step 1 of 3', color: AppColors.primary),
        ],
      ),
    );
  }

  Widget _buildImageArea() {
    return GestureDetector(
      onTap: () => _pickImage(ImageSource.gallery),
      child: Container(
        width: double.infinity, height: 280,
        decoration: BoxDecoration(
          color: AppColors.card, borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: _image != null ? AppColors.primary : AppColors.cardBorder, width: 1.5),
        ),
        child: _image != null
            ? Stack(
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(22),
                      child: Image.file(_image!, width: double.infinity,
                          height: double.infinity, fit: BoxFit.cover)),
                  if (_isAnalyzing)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        color: Colors.black.withOpacity(0.5),
                        child: AnimatedBuilder(
                          animation: _scanAnim,
                          builder: (_, __) => Stack(children: [
                            Positioned(
                              top: 280 * _scanAnim.value, left: 0, right: 0,
                              child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [
                                    Colors.transparent, AppColors.primary, Colors.transparent])),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  if (!_isAnalyzing)
                    Positioned(top: 12, right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.check_circle, color: AppColors.primary, size: 14),
                          const SizedBox(width: 4),
                          Text('Ready', style: TextStyle(color: AppColors.primary,
                              fontSize: 12, fontWeight: FontWeight.w600)),
                        ]),
                      )),
                ],
              )
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 34),
                ),
                const SizedBox(height: 16),
                Text('Tap to upload plot image',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 15, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text('JPG, PNG supported',
                    style: TextStyle(color: AppColors.textHint, fontSize: 12)),
              ]),
      ),
    );
  }

  Widget _buildPickBtns() {
    return Row(
      children: [
        Expanded(child: _PickBtn(label: 'Camera', icon: Icons.camera_alt_rounded,
            color: AppColors.accent, onTap: () => _pickImage(ImageSource.camera))),
        const SizedBox(width: 12),
        Expanded(child: _PickBtn(label: 'Gallery', icon: Icons.photo_library_rounded,
            color: AppColors.primary, onTap: () => _pickImage(ImageSource.gallery))),
      ],
    );
  }

  Widget _buildStatusCard() {
    return GlassCard(
      borderRadius: 14, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
          const SizedBox(width: 12),
          Expanded(child: Text(_status,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildGuide() {
    return GlassCard(
      borderRadius: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.tips_and_updates_outlined, color: AppColors.gold, size: 18),
          const SizedBox(width: 8),
          Text('Capture Guidelines',
              style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
        const SizedBox(height: 14),
        ...[ ('📷', 'Shoot from directly above the plot'),
             ('☀️', 'Ensure adequate natural lighting'),
             ('🪨', 'Clear boundaries help AI detect shape'),
             ('📐', 'Get all 4 corners in frame') ].map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Text(item.$1, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Text(item.$2, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _PickBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _PickBtn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
