import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/app_constants.dart';
import '../models/models.dart';
import '../services/ai_service.dart';
import '../widgets/common_widgets.dart';

class PlanResultScreen extends StatefulWidget {
  final int floors;
  final int bedrooms;
  final int bathrooms;
  final String style;
  final String budget;
  final double plotArea;
  final List<String> specialRooms;

  const PlanResultScreen({
    super.key,
    required this.floors,
    required this.bedrooms,
    required this.bathrooms,
    required this.style,
    required this.budget,
    required this.plotArea,
    required this.specialRooms,
  });

  @override
  State<PlanResultScreen> createState() => _PlanResultScreenState();
}

class _PlanResultScreenState extends State<PlanResultScreen> {
  final _ai = AIService();

  List<FloorPlan> _plans = [];
  bool _isLoading = true;
  String _statusText = 'Generating floor plans…';

  @override
  void initState() {
    super.initState();
    _generatePlans();
  }

  Future<void> _generatePlans() async {
    setState(() {
      _isLoading = true;
      _statusText = 'AI is drawing your floor plans…';
    });

    try {
      final plans = await _ai.generateFloorPlans(
        floors: widget.floors,
        bedrooms: widget.bedrooms,
        bathrooms: widget.bathrooms,
        style: widget.style,
        budget: widget.budget,
        plotArea: widget.plotArea,
        specialRooms: widget.specialRooms,
      );

      for (final p in plans) {
        p.imageUrl = _ai.getFloorPlanImageUrl(p.imagePrompt);
      }

      if (!mounted) return;

      setState(() {
        _plans = plans;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      print("AI Error: $e");
      setState(() {
        _plans = [
          FloorPlan(
            id: 'sample_1',
            name: 'Modern Open Concept',
            description: 'A spacious layout focusing on natural light and open flow between the kitchen and living areas.',
            rooms: ['Master Bedroom 15x14ft', 'Guest Room 12x12ft', 'Kitchen 10x12ft', 'Living Room 20x15ft'],
            totalArea: '1200 sqft',
            dimensions: '30x40 ft',
            imagePrompt: 'modern house floor plan',
            aiNote: 'Sample Plan: Try changing your model to gemini-1.5-flash in constants to use real AI.',
          ),
          FloorPlan(
            id: 'sample_2',
            name: 'Compact Family Home',
            description: 'Efficient use of space with 3 bedrooms and a shared central living area.',
            rooms: ['Bedroom 1 12x10ft', 'Bedroom 2 12x10ft', 'Bedroom 3 10x10ft', 'Living Area 18x14ft'],
            totalArea: '1000 sqft',
            dimensions: '25x40 ft',
            imagePrompt: 'compact house floor plan',
            aiNote: 'Sample Plan: This layout is optimized for smaller plots.',
          ),
        ];
        
        for (final p in _plans) {
          p.imageUrl = _ai.getFloorPlanImageUrl(p.imagePrompt);
        }

        _isLoading = false;
        _statusText = 'Using sample plans (AI failed)';
      });
    }
  }

  Future<void> _downloadImage(String imageUrl) async {
    try {
      _snack('Downloading plan…');
      final status = await Permission.storage.request();
      if (status.isGranted || await Permission.photos.request().isGranted) {
        final response = await Dio().get(
          imageUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        final result = await ImageGallerySaverPlus.saveImage(
          Uint8List.fromList(response.data),
          quality: 100,
          name: 'floor_plan_${DateTime.now().millisecondsSinceEpoch}',
        );
        if (result['isSuccess'] == true) {
          _snack('Plan saved to Gallery!');
        } else {
          _snack('Failed to save.');
        }
      } else {
        _snack('Permission denied.');
      }
    } catch (_) {
      _snack('Error downloading plan.');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.purple, size: 350, alignment: Alignment.topLeft),
          const GlowOrb(color: AppColors.gold, size: 300, alignment: Alignment.bottomRight),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _isLoading ? _buildLoading() : _buildPlansList(),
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
          Text('Floor Plans',
              style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          Text('AI-generated layouts',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const Spacer(),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_outlined, color: AppColors.textSecondary, size: 14),
              const SizedBox(width: 4),
              Text('Edit', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.purple),
            onPressed: _generatePlans,
            tooltip: 'Regenerate Plans',
          ),
        ),
      ]),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              AppColors.purple.withOpacity(0.5),
              AppColors.purple.withOpacity(0),
            ]),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.purple, strokeWidth: 3),
          ),
        ),
        const SizedBox(height: 24),
        Text(_statusText,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
      ]),
    );
  }

  Widget _buildPlansList() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      children: [
        // Summary bar
        GlassCard(
          borderRadius: 16,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(Icons.draw_outlined, color: AppColors.purple, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${widget.plotArea.toInt()} m² · ${widget.budget} · ${widget.floors} floor(s)',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              Text('${widget.bedrooms} bed · ${widget.bathrooms} bath',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.purple.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('${_plans.length} Plans',
                  style: TextStyle(color: AppColors.purple, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        Text('Your Floor Plans',
            style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text('Tap on a plan to explore details',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 16),

        ..._plans.map((plan) => _PlanCard(
          plan: plan,
          onDownload: plan.imageUrl != null ? () => _downloadImage(plan.imageUrl!) : null,
        )),
      ],
    );
  }
}

// ============================================
// PLAN CARD
// ============================================
class _PlanCard extends StatefulWidget {
  final FloorPlan plan;
  final VoidCallback? onDownload;

  const _PlanCard({required this.plan, this.onDownload});

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Blueprint image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: plan.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: plan.imageUrl!,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 220,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.card, AppColors.purple.withOpacity(0.1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: AppColors.purple, strokeWidth: 2),
                          const SizedBox(height: 12),
                          Text('Rendering blueprint…',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      )),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 220,
                      color: AppColors.surface,
                      child: Center(child: Icon(Icons.draw_outlined,
                          color: AppColors.purple.withOpacity(0.4), size: 64)),
                    ),
                  )
                : Container(
                    height: 220,
                    color: AppColors.surface,
                    child: Center(child: Icon(Icons.draw_outlined,
                        color: AppColors.purple.withOpacity(0.4), size: 64)),
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Title
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(plan.name,
                      style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(Icons.square_foot, color: AppColors.gold, size: 14),
                    const SizedBox(width: 4),
                    Text(plan.totalArea, style: TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 12),
                    Icon(Icons.crop_free, color: AppColors.primary, size: 14),
                    const SizedBox(width: 4),
                    Text(plan.dimensions, style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ])),
                if (widget.onDownload != null)
                  GestureDetector(
                    onTap: widget.onDownload,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: const Icon(Icons.download_rounded, color: Colors.white, size: 20),
                    ),
                  ),
              ]),

              const SizedBox(height: 12),

              // Description
              Text(plan.description,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),

              const SizedBox(height: 14),

              // Rooms toggle
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(children: [
                    Icon(Icons.meeting_room_outlined, color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Text('${plan.rooms.length} Rooms',
                        style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Icon(
                      _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: AppColors.primary, size: 20,
                    ),
                  ]),
                ),
              ),

              // Expanded rooms list
              if (_expanded) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: plan.rooms.map((room) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(room, style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                  )).toList(),
                ),
              ],

              // AI Note
              if (plan.aiNote.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.gold.withOpacity(0.1), AppColors.gold.withOpacity(0.05)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.auto_awesome, color: AppColors.gold, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('AI Insight',
                          style: GoogleFonts.syne(color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(plan.aiNote,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
                    ])),
                  ]),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}
