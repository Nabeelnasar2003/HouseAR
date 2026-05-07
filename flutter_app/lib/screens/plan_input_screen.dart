import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_constants.dart';
import '../widgets/common_widgets.dart';
import 'plan_result_screen.dart';

class PlanInputScreen extends StatefulWidget {
  const PlanInputScreen({super.key});
  @override
  State<PlanInputScreen> createState() => _PlanInputScreenState();
}

class _PlanInputScreenState extends State<PlanInputScreen> {
  int _floors = 1, _bedrooms = 3, _bathrooms = 2;
  double _plotArea = 200;
  String _style = 'Modern';
  String _budget = 'Medium (₹20L–₹40L)';
  List<String> _specials = [];

  final _styles = [
    'Modern', 'Traditional', 'Contemporary', 'Colonial',
    'Mediterranean', 'Minimalist', 'Indian Vastu', 'Industrial',
  ];

  final _budgets = [
    'Budget (₹10L–₹20L)', 'Medium (₹20L–₹40L)',
    'Premium (₹40L–₹80L)', 'Luxury (₹80L+)'
  ];

  final _specialOpts = [
    'Home Office', 'Pooja Room', 'Gym', 'Library',
    'Store Room', 'Servant Quarter', 'Terrace Garden', 'Car Parking',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.gold, size: 400, alignment: Alignment.topRight),
          const GlowOrb(color: AppColors.purple, size: 300, alignment: Alignment.bottomLeft),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildInfoBanner(),
                        const SizedBox(height: 24),
                        _buildPlotAreaSlider(),
                        const SizedBox(height: 20),
                        _counter('Floors', 'Number of storeys', Icons.layers_outlined,
                            _floors, 1, 4, (v) => setState(() => _floors = v)),
                        const SizedBox(height: 16),
                        _counter('Bedrooms', 'Total bedrooms', Icons.bed_outlined,
                            _bedrooms, 1, 8, (v) => setState(() => _bedrooms = v)),
                        const SizedBox(height: 16),
                        _counter('Bathrooms', 'Total bathrooms', Icons.bathtub_outlined,
                            _bathrooms, 1, 6, (v) => setState(() => _bathrooms = v)),
                        const SizedBox(height: 20),
                        _dropdown('Architectural Style', Icons.architecture, _style, _styles,
                            (v) => setState(() => _style = v!)),
                        const SizedBox(height: 16),
                        _dropdown('Estimated Budget', Icons.account_balance_wallet_outlined, _budget, _budgets,
                            (v) => setState(() => _budget = v!)),
                        const SizedBox(height: 24),
                        _buildSpecialRooms(),
                        const SizedBox(height: 32),
                        PrimaryButton(
                          label: 'Generate Floor Plans',
                          icon: Icons.draw_outlined,
                          gradient: AppColors.purpleGradient,
                          onTap: () => Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, anim, __) => PlanResultScreen(
                                floors: _floors,
                                bedrooms: _bedrooms,
                                bathrooms: _bathrooms,
                                style: _style,
                                budget: _budget,
                                plotArea: _plotArea,
                                specialRooms: _specials,
                              ),
                              transitionsBuilder: (_, anim, __, child) => SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(1, 0), end: Offset.zero,
                                ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                                child: child,
                              ),
                            ),
                          ),
                        ),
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
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Draw Floor Plan',
              style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          Text('Tell AI what you need',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.purple.withOpacity(0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.auto_awesome, color: AppColors.purple, size: 14),
            const SizedBox(width: 4),
            Text('AI Plan', style: TextStyle(color: AppColors.purple, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.purple.withOpacity(0.15), AppColors.gold.withOpacity(0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purple.withOpacity(0.2)),
      ),
      child: Row(children: [
        Icon(Icons.draw_outlined, color: AppColors.purple, size: 28),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Floor Plan Generator',
                style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 4),
            Text('Enter your requirements and AI will draw 3 unique floor plan layouts for your house.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildPlotAreaSlider() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.square_foot, color: AppColors.gold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Plot Area', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            Text('Total land area in square meters', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ])),
          Text('${_plotArea.toInt()} m²',
              style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gold)),
        ]),
        const SizedBox(height: 12),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.gold,
            inactiveTrackColor: AppColors.cardBorder,
            thumbColor: AppColors.gold,
            overlayColor: AppColors.gold.withOpacity(0.2),
          ),
          child: Slider(
            value: _plotArea,
            min: 50,
            max: 1000,
            divisions: 19,
            onChanged: (v) => setState(() => _plotArea = v),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('50 m²', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          Text('1000 m²', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ]),
      ]),
    );
  }

  Widget _counter(String title, String sub, IconData icon, int value, int min, int max, ValueChanged<int> fn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          Text(sub, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ])),
        Row(children: [
          _CBtn(icon: Icons.remove, onTap: value > min ? () => fn(value - 1) : null),
          SizedBox(width: 36, child: Center(
            child: Text('$value', style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
          )),
          _CBtn(icon: Icons.add, onTap: value < max ? () => fn(value + 1) : null),
        ]),
      ]),
    );
  }

  Widget _dropdown(String title, IconData icon, String value, List<String> opts, ValueChanged<String?> fn) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        items: opts.map((o) => DropdownMenuItem(value: o,
            child: Text(o, style: const TextStyle(color: Colors.white, fontSize: 14)))).toList(),
        onChanged: fn,
        dropdownColor: AppColors.surface,
        style: const TextStyle(color: Colors.white),
        icon: Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
        decoration: InputDecoration(
          labelText: title,
          labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildSpecialRooms() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Special Rooms',
          style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      const SizedBox(height: 4),
      Text('Select rooms to include in the plan',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8, runSpacing: 8,
        children: _specialOpts.map((r) => GestureDetector(
          onTap: () => setState(() {
            _specials.contains(r) ? _specials.remove(r) : _specials.add(r);
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _specials.contains(r) ? AppColors.purple.withOpacity(0.2) : AppColors.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _specials.contains(r) ? AppColors.purple : AppColors.cardBorder,
                width: _specials.contains(r) ? 1.5 : 1,
              ),
            ),
            child: Text(r, style: TextStyle(
              color: _specials.contains(r) ? AppColors.purple : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: _specials.contains(r) ? FontWeight.w600 : FontWeight.w400,
            )),
          ),
        )).toList(),
      ),
    ]);
  }
}

class _CBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CBtn({required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 30, height: 30,
      decoration: BoxDecoration(
        color: onTap != null ? AppColors.primary.withOpacity(0.15) : AppColors.cardBorder,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16,
          color: onTap != null ? AppColors.primary : AppColors.textHint),
    ),
  );
}
