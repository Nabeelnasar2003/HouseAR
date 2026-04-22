import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_constants.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';
import 'result_screen.dart';

class InputScreen extends StatefulWidget {
  final File plotImage;
  final PlotAnalysis plotAnalysis;
  const InputScreen({super.key, required this.plotImage, required this.plotAnalysis});
  @override State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  int _floors = 1, _bedrooms = 3, _bathrooms = 2;
  String _style = 'Modern', _budget = 'Medium (\$200k–\$400k)', _roofType = 'Hip';
  bool _hasGarage = false, _hasGarden = true;
  List<String> _specials = [];

  final _styles   = ['Modern','Traditional','Contemporary','Colonial','Mediterranean','Minimalist','Biophilic','Industrial'];
  final _budgets  = ['Budget (\$100k–\$200k)','Medium (\$200k–\$400k)','Premium (\$400k–\$800k)','Luxury (\$800k+)'];
  final _roofTypes= ['Flat','Gable','Hip','Mansard','Shed'];
  final _specialOpts = ['Home Office','Home Theater','Gym','Library','Wine Cellar','Studio','Pool Room','Rooftop Terrace'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.purple, size: 400, alignment: Alignment.topRight),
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
                        _buildPlotSummary(),
                        const SizedBox(height: 24),
                        _counter('Floors', 'How many storeys?', Icons.layers_outlined,
                            _floors, 1, 5, (v) => setState(() => _floors = v)),
                        const SizedBox(height: 16),
                        _counter('Bedrooms', 'Total bedroom count', Icons.bed_outlined,
                            _bedrooms, 1, 10, (v) => setState(() => _bedrooms = v)),
                        const SizedBox(height: 16),
                        _counter('Bathrooms', 'Full bathrooms', Icons.bathtub_outlined,
                            _bathrooms, 1, 8, (v) => setState(() => _bathrooms = v)),
                        const SizedBox(height: 20),
                        _dropdown('Architectural Style', Icons.architecture, _style, _styles,
                            (v) => setState(() => _style = v!)),
                        const SizedBox(height: 16),
                        _dropdown('Budget Range', Icons.attach_money, _budget, _budgets,
                            (v) => setState(() => _budget = v!)),
                        const SizedBox(height: 16),
                        _dropdown('Roof Type', Icons.roofing, _roofType, _roofTypes,
                            (v) => setState(() => _roofType = v!)),
                        const SizedBox(height: 20),
                        _toggle('Garage', Icons.garage_outlined, _hasGarage,
                            (v) => setState(() => _hasGarage = v)),
                        const SizedBox(height: 12),
                        _toggle('Garden / Outdoor Space', Icons.park_outlined, _hasGarden,
                            (v) => setState(() => _hasGarden = v)),
                        const SizedBox(height: 24),
                        _buildSpecialRooms(),
                        const SizedBox(height: 32),
                        PrimaryButton(
                          label: 'Generate Designs',
                          icon: Icons.auto_awesome,
                          gradient: AppColors.purpleGradient,
                          onTap: () => Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, anim, __) => ResultScreen(
                                plotImage: widget.plotImage,
                                plotAnalysis: widget.plotAnalysis,
                                requirements: UserRequirements(
                                  floors: _floors, bedrooms: _bedrooms, bathrooms: _bathrooms,
                                  style: _style, budget: _budget, specialRooms: _specials,
                                  roofType: _roofType, hasGarage: _hasGarage, hasGarden: _hasGarden,
                                ),
                              ),
                              transitionsBuilder: (_, anim, __, child) => SlideTransition(
                                position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                                    .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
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
        IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context)),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your Requirements',
              style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          Text('Tell us what you need',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const Spacer(),
        StepBadge(label: 'Step 2 of 3', color: AppColors.purple),
      ]),
    );
  }

  Widget _buildPlotSummary() {
    final a = widget.plotAnalysis;
    return GlassCard(
      borderRadius: 20, padding: const EdgeInsets.all(16),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10),
            child: Image.file(widget.plotImage, width: 64, height: 64, fit: BoxFit.cover)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Plot Analyzed ✅',
              style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _Chip('${a.estimatedArea.toStringAsFixed(0)} m²', AppColors.primary),
            _Chip(a.shape, AppColors.purple),
            _Chip(a.orientation, AppColors.gold),
          ]),
        ])),
      ]),
    );
  }

  Widget _counter(String title, String sub, IconData icon, int value, int min, int max, ValueChanged<int> fn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder)),
      child: Row(children: [
        Container(width: 40, height: 40,
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.primary, size: 20)),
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
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder)),
      child: DropdownButtonFormField<String>(
        value: value, items: opts.map((o) => DropdownMenuItem(value: o,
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

  Widget _toggle(String label, IconData icon, bool value, ValueChanged<bool> fn) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder)),
      child: Row(children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500))),
        Switch.adaptive(value: value, onChanged: fn, activeColor: AppColors.primary),
      ]),
    );
  }

  Widget _buildSpecialRooms() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Special Rooms',
          style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      const SizedBox(height: 4),
      Text('Select additional spaces',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8,
          children: _specialOpts.map((r) => _RoomChip(
            label: r,
            isSelected: _specials.contains(r),
            onTap: () => setState(() {
              _specials.contains(r) ? _specials.remove(r) : _specials.add(r);
            }),
          )).toList()),
    ]);
  }
}

class _Chip extends StatelessWidget {
  final String label; final Color color;
  const _Chip(this.label, this.color);
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3))),
    child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

class _CBtn extends StatelessWidget {
  final IconData icon; final VoidCallback? onTap;
  const _CBtn({required this.icon, this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(width: 30, height: 30,
        decoration: BoxDecoration(
          color: onTap != null ? AppColors.primary.withOpacity(0.15) : AppColors.cardBorder,
          borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16,
            color: onTap != null ? AppColors.primary : AppColors.textHint)),
  );
}

class _RoomChip extends StatelessWidget {
  final String label; final bool isSelected; final VoidCallback onTap;
  const _RoomChip({required this.label, required this.isSelected, required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1)),
      child: Text(label, style: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400)),
    ),
  );
}
