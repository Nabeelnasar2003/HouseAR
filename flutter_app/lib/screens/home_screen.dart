import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_constants.dart';
import '../widgets/common_widgets.dart';
import 'plot_scan_screen.dart';
import 'plan_input_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  String _userName = 'Architect';
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.95, end: 1.05)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _userName = prefs.getString('user_name') ?? 'Architect');
  }

  @override
  void dispose() { _pulseCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.primary, size: 500, alignment: Alignment(1.5, -1.0)),
          const GlowOrb(color: AppColors.purple,  size: 350, alignment: Alignment(-1.5, 1.0)),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 8),
                      _buildHeroBanner(),
                      const SizedBox(height: 28),
                      _buildQuickStats(),
                      const SizedBox(height: 28),
                      const SectionHeader(title: 'Start a Project',
                          subtitle: 'Scan a plot and let AI do the work'),
                      const SizedBox(height: 20),
                      _buildStartCard(),
                      const SizedBox(height: 28),
                      const SectionHeader(title: 'Features',
                          subtitle: 'What PlanovA can do'),
                      const SizedBox(height: 16),
                      _buildFeatureGrid(),
                      const SizedBox(height: 32),
                      _buildTipsSection(),
                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      pinned: false,
      floating: true,
      expandedHeight: 70,
      flexibleSpace: FlexibleSpaceBar(
        background: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.architecture, color: Colors.black, size: 20),
              ),
              const SizedBox(width: 10),
              Text(AppConstants.appName,
                  style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
              const Spacer(),
              GestureDetector(
                onTap: () => _showProfile(context),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.accent.withOpacity(0.4), blurRadius: 12)],
                  ),
                  child: Center(
                    child: Text(_userName[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return GlassCard(
      borderRadius: 28, padding: const EdgeInsets.all(28),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hello, $_userName 👋',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Text('Design your\ndream home',
                    style: GoogleFonts.syne(fontSize: 28, fontWeight: FontWeight.w800,
                        color: Colors.white, height: 1.2)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 6, height: 6,
                          decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text('AI-powered by Gemini',
                          style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(scale: _pulseAnim.value, child: child),
            child: Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withOpacity(0.3), AppColors.primary.withOpacity(0.05)]),
              ),
              child: Icon(Icons.home_work_rounded, size: 52, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      children: [
        Expanded(child: StatChip(label: 'Designs', value: '12', icon: Icons.design_services, color: AppColors.primary)),
        const SizedBox(width: 12),
        Expanded(child: StatChip(label: 'Plots', value: '4', icon: Icons.map_outlined, color: AppColors.accent)),
        const SizedBox(width: 12),
        Expanded(child: StatChip(label: 'AR Views', value: '3', icon: Icons.view_in_ar, color: AppColors.purple)),
      ],
    );
  }

  Widget _buildStartCard() {
    return Row(
      children: [
        // Scan Plot card
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const PlotScanScreen())),
            child: Container(
              height: 170,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4ECDC4), Color(0xFF2BA8A0), Color(0xFF1A6E6A)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: Stack(
                children: [
                  Positioned(right: -15, bottom: -15,
                      child: Container(width: 100, height: 100,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(0.1)))),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 22),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Scan Plot',
                                style: GoogleFonts.syne(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.black)),
                            const SizedBox(height: 4),
                            Text('Capture land &\ndesign with AI',
                                style: TextStyle(fontSize: 11, color: Colors.black.withOpacity(0.7), height: 1.3)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        // Draw Plan card
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const PlanInputScreen())),
            child: Container(
              height: 170,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF9B5DE5), Color(0xFF7B3FCC), Color(0xFF5A27A6)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: Stack(
                children: [
                  Positioned(right: -15, bottom: -15,
                      child: Container(width: 100, height: 100,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(0.1)))),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.draw_outlined, color: Colors.white, size: 22),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Draw Plan',
                                style: GoogleFonts.syne(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 4),
                            Text('AI floor plan\nblueprint maker',
                                style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.75), height: 1.3)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureGrid() {
    final features = [
      ('Plot Analysis', 'AI reads land shape & area', Icons.analytics_outlined,    AppColors.primary),
      ('3D Modeling',   'Generate GLB from floor plan', Icons.view_in_ar_rounded,  AppColors.purple),
      ('AI Designs',    '3 custom home options',        Icons.auto_awesome,        AppColors.gold),
      ('AR Viewer',     'Place house on real land',     Icons.view_in_ar,          AppColors.accent),
    ];
    return GridView.count(
      crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
      childAspectRatio: 1.3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      children: features.map((f) => _FeatureCard(title: f.$1, desc: f.$2, icon: f.$3, color: f.$4)).toList(),
    );
  }

  Widget _buildTipsSection() {
    return GlassCard(
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.lightbulb_outline, color: AppColors.gold, size: 20),
            const SizedBox(width: 8),
            Text('Pro Tips', style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
          ]),
          const SizedBox(height: 16),
          ...['Take plot photos from ≥ 2m height for best contour detection',
              'Mark boundary lines with chalk or rope for clearer results',
              'Use AR mode outdoors in good lighting for best placement'].map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 6, height: 6, margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tip,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showProfile(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.cardBorder, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),
          Text(_userName,
              style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.accent),
            title: const Text('Sign Out', style: TextStyle(color: Colors.white)),
            onTap: () async {
              Navigator.pop(context);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('is_logged_in', false);
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                    context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
              }
            },
          ),
        ]),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final String title, desc;
  final IconData icon;
  final Color color;
  const _FeatureCard({required this.title, required this.desc, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        const Spacer(),
        Text(title, style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text(desc, style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.3)),
      ]),
    );
  }
}
