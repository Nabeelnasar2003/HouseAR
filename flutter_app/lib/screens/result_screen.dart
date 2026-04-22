import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/app_constants.dart';
import '../models/models.dart';
import '../services/ai_service.dart';
import '../services/backend_service.dart';
import '../widgets/common_widgets.dart';
import 'ar_viewer_screen.dart';

class ResultScreen extends StatefulWidget {
  final File plotImage;
  final PlotAnalysis plotAnalysis;
  final UserRequirements requirements;

  const ResultScreen({
    super.key,
    required this.plotImage,
    required this.plotAnalysis,
    required this.requirements,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with TickerProviderStateMixin {
  final _ai      = AIService();
  final _backend = BackendService();

  List<HouseDesign> _designs      = [];
  Map<String, dynamic>? _modelMeta;
  bool   _isLoadingDesigns = true;
  bool   _isLoadingModel   = true;
  String _designStatus     = 'Generating AI designs…';
  String _modelStatus      = 'Building 3D model…';
  double _modelProgress    = 0;
  int    _selectedDesign   = 0;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _generate();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    await Future.wait([_generateDesigns(), _generate3D()]);
  }

  Future<void> _generateDesigns() async {
    setState(() { _isLoadingDesigns = true; _designStatus = 'Analysing with Gemini…'; });
    try {
      setState(() => _designStatus = 'Generating 3 unique designs…');
      final designs = await _ai.generateDesigns(
          plotAnalysis: widget.plotAnalysis, requirements: widget.requirements);
      for (final d in designs) {
        d.imageUrl = _ai.getPollinationsUrl(d.imagePrompt);
      }
      if (mounted) setState(() { _designs = designs; _isLoadingDesigns = false; });
    } catch (_) {
      if (mounted) setState(() { _isLoadingDesigns = false; _designStatus = 'Using sample designs'; });
    }
  }

  Future<void> _generate3D() async {
    setState(() { _isLoadingModel = true; _modelStatus = 'Uploading plot image…'; });
    try {
      final result = await _backend.generateModel(
        imageFile: widget.plotImage,
        floors: widget.requirements.floors,
        onProgress: (p) => setState(() => _modelProgress = p),
      );
      if (mounted) {
        setState(() {
          _modelMeta      = result['metadata'] as Map<String, dynamic>?;
          _isLoadingModel = false;
          _modelStatus    = '3D model ready!';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() { _isLoadingModel = false; _modelStatus = 'Backend offline — demo mode'; });
      }
    }
  }

  // ── Navigate to AR Viewer ─────────────────────────────────────
  void _openAR() {
    if (_designs.isEmpty) {
      _snack('Designs not ready yet — please wait');
      return;
    }
    final design = _designs[_selectedDesign];
    final glbUrl = _isLoadingModel ? '' : _backend.getGlbUrl();

    if (glbUrl.isEmpty) {
      _snack('3D model is still generating. Try again shortly.');
      return;
    }

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => ARViewerScreen(
          glbUrl: glbUrl,
          design: design,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.gold,    size: 350, alignment: Alignment.topLeft),
          const GlowOrb(color: AppColors.primary, size: 300, alignment: Alignment.bottomRight),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 8),
                _buildTabBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildDesignsTab(),
                      _build3DTab(),
                    ],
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
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your Designs',
              style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          Text('AI-generated options',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const Spacer(),
        StepBadge(label: 'Step 3 of 3', color: AppColors.gold),
      ]),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.black,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: const [Tab(text: 'AI Designs'), Tab(text: '3D Model')],
        ),
      ),
    );
  }

  // ── Designs tab ───────────────────────────────────────────────

  Widget _buildDesignsTab() {
    if (_isLoadingDesigns) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          _loadingOrb(),
          const SizedBox(height: 24),
          Text(_designStatus, style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ]),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      children: [
        _buildPlotRow(),
        const SizedBox(height: 20),
        Text('Choose Your Design',
            style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text('${_designs.length} options generated for your plot',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        ..._designs.asMap().entries.map((e) => _DesignCard(
          design: e.value,
          isSelected: _selectedDesign == e.key,
          onTap: () => setState(() => _selectedDesign = e.key),
          onViewAR: _openAR,
        )),
        const SizedBox(height: 16),
        // Big AR CTA
        _buildARCallToAction(),
      ],
    );
  }

  Widget _buildARCallToAction() {
    return GestureDetector(
      onTap: _openAR,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF9B5DE5), Color(0xFF4ECDC4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: AppColors.purple.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.view_in_ar, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('View in AR',
                style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 4),
            Text('Place your selected house on real ground',
                style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.75))),
          ])),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ),
        ]),
      ),
    );
  }

  // ── 3D Model tab ──────────────────────────────────────────────

  Widget _build3DTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      children: [
        _build3DViewer(),
        const SizedBox(height: 20),
        _buildModelMeta(),
        const SizedBox(height: 20),
        if (!_isLoadingModel) _buildARLaunchCard(),
        const SizedBox(height: 20),
        _buildRecommendations(),
      ],
    );
  }

  Widget _build3DViewer() {
    return GlassCard(
      borderRadius: 24, padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 260,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            gradient: LinearGradient(
              colors: [AppColors.surface, AppColors.primary.withOpacity(0.05)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
          child: _isLoadingModel ? _buildModelLoading() : _buildModelReady(),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(
              _isLoadingModel ? Icons.hourglass_empty : Icons.check_circle,
              color: _isLoadingModel ? AppColors.gold : AppColors.primary, size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(_modelStatus,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
            if (_isLoadingModel && _modelProgress > 0)
              Text('${(_modelProgress * 100).toInt()}%',
                  style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildModelLoading() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(
          width: 80, height: 80,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(
              value: _modelProgress > 0 ? _modelProgress : null,
              strokeWidth: 3, color: AppColors.primary,
              backgroundColor: AppColors.cardBorder,
            ),
            Icon(Icons.view_in_ar, color: AppColors.primary, size: 36),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Building your 3D house…',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
      ]),
    );
  }

  Widget _buildModelReady() {
    return Stack(children: [
      Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.home_work_rounded, size: 80, color: AppColors.primary.withOpacity(0.7)),
          const SizedBox(height: 12),
          Text('3D Model Generated',
              style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 6),
          Text('house.glb · ready', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ]),
      ),
      Positioned(
        top: 12, right: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.check_circle, color: AppColors.primary, size: 12),
            const SizedBox(width: 4),
            Text('Ready', style: TextStyle(color: AppColors.primary, fontSize: 11)),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildARLaunchCard() {
    return GestureDetector(
      onTap: _openAR,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A3A6E), Color(0xFF0D1F42)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.blue.withOpacity(0.3)),
        ),
        child: Row(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF4ECDC4), Color(0xFF9B5DE5)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.view_in_ar, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('View in Augmented Reality',
                style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 3),
            Text('Point camera at ground → tap to place house',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ])),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(Icons.arrow_forward_ios, color: AppColors.primary, size: 14),
          ),
        ]),
      ),
    );
  }

  Widget _buildModelMeta() {
    if (_isLoadingModel) return const SizedBox.shrink();
    final meta = _modelMeta;
    return GlassCard(
      borderRadius: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Model Details',
            style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          StatChip(label: 'Plot Area',
              value: meta != null ? '${meta['plot_area_sqm']} m²' : '~200 m²',
              icon: Icons.square_foot, color: AppColors.primary),
          StatChip(label: 'Floors', value: '${widget.requirements.floors}',
              icon: Icons.layers, color: AppColors.purple),
          StatChip(label: 'Wall Height',
              value: meta != null ? '${meta['wall_height_m']}m' : '${widget.requirements.floors * 3}m',
              icon: Icons.height, color: AppColors.gold),
          StatChip(label: 'Points',
              value: meta != null ? '${meta['contour_points']}' : '4',
              icon: Icons.crop_free, color: AppColors.accent),
        ]),
      ]),
    );
  }

  Widget _buildRecommendations() {
    return GlassCard(
      borderRadius: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.recommend_outlined, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Text('Plot Recommendations',
              style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
        const SizedBox(height: 14),
        ...widget.plotAnalysis.recommendations.map((rec) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.arrow_right, color: AppColors.primary, size: 20),
            const SizedBox(width: 4),
            Expanded(child: Text(rec,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4))),
          ]),
        )),
      ]),
    );
  }

  Widget _buildPlotRow() {
    final a = widget.plotAnalysis;
    return GlassCard(
      borderRadius: 16, padding: const EdgeInsets.all(14),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10),
            child: Image.file(widget.plotImage, width: 50, height: 50, fit: BoxFit.cover)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${a.estimatedArea.toStringAsFixed(0)} m² · ${a.shape}',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          Text('${widget.requirements.style} · ${widget.requirements.floors} floor(s)',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (a.isBuildbale ? AppColors.primary : AppColors.accent).withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(a.isBuildbale ? '✅ Buildable' : '⚠️ Check',
              style: TextStyle(
                  color: a.isBuildbale ? AppColors.primary : AppColors.accent,
                  fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _loadingOrb() {
    return Container(
      width: 90, height: 90,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [AppColors.primary.withOpacity(0.5), AppColors.primary.withOpacity(0)]),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3)),
    );
  }
}

// ── Design card ───────────────────────────────────────────────

class _DesignCard extends StatelessWidget {
  final HouseDesign design;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onViewAR;

  const _DesignCard({
    required this.design,
    required this.isSelected,
    required this.onTap,
    required this.onViewAR,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.cardBorder,
              width: isSelected ? 2 : 1),
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 20, spreadRadius: 2)]
              : [],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Preview image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: design.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: design.imageUrl!,
                    height: 180, width: double.infinity, fit: BoxFit.cover,
                    placeholder: (_, __) => Shimmer.fromColors(
                      baseColor: AppColors.card, highlightColor: AppColors.cardBorder,
                      child: Container(height: 180, color: AppColors.card)),
                    errorWidget: (_, __, ___) => _placeholderImg(),
                  )
                : _placeholderImg(),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Title row
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(design.name,
                      style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(design.style,
                      style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                ])),
                if (isSelected)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: Colors.black, size: 16),
                  ),
              ]),
              const SizedBox(height: 10),
              Text(design.description,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
              const SizedBox(height: 14),

              // Stats
              Row(children: [
                _StatItem(Icons.bed_outlined,     '${design.bedrooms} Beds',  AppColors.purple),
                const SizedBox(width: 14),
                _StatItem(Icons.bathtub_outlined, '${design.bathrooms} Baths', AppColors.primary),
                const SizedBox(width: 14),
                _StatItem(Icons.square_foot,      design.squareFootage,        AppColors.gold),
              ]),
              const SizedBox(height: 14),

              // Cost
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Estimated Cost',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  Text(design.estimatedCost,
                      style: TextStyle(color: AppColors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 12),

              // Features
              Wrap(
                spacing: 6, runSpacing: 6,
                children: design.features.map((f) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Text(f,
                      style: TextStyle(color: AppColors.primary.withOpacity(0.9), fontSize: 11)),
                )).toList(),
              ),
              const SizedBox(height: 16),

              // "View in AR" button — appears on selected card
              if (isSelected)
                GestureDetector(
                  onTap: onViewAR,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF9B5DE5), Color(0xFF4ECDC4)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purple.withOpacity(0.35),
                          blurRadius: 18, offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.view_in_ar, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Text('View in AR',
                          style: GoogleFonts.syne(
                              fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white,
                              letterSpacing: 0.5)),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _placeholderImg() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.card, AppColors.primary.withOpacity(0.1)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.home_work_rounded, color: AppColors.primary.withOpacity(0.4), size: 64)),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon; final String label; final Color color;
  const _StatItem(this.icon, this.label, this.color);
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: color, size: 14),
    const SizedBox(width: 4),
    Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
  ]);
}
