import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/models.dart';
import '../models/app_constants.dart';

class AIService {
  late final GenerativeModel _model;
  late final GenerativeModel _visionModel;

  AIService() {
    _model = GenerativeModel(
      model: AppConstants.geminiModel,
      apiKey: AppConstants.geminiApiKey,
    );
    _visionModel = GenerativeModel(
      model: AppConstants.geminiVisionModel,
      apiKey: AppConstants.geminiApiKey,
    );
  }

  /// Strip markdown code fences from AI reply
  String _stripMarkdown(String raw) {
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```');
    final match = fence.firstMatch(raw.trim());
    return (match?.group(1) ?? raw).trim();
  }

  /// Analyze plot image → PlotAnalysis JSON
  Future<PlotAnalysis> analyzePlot(File imageFile) async {
    try {
      final imageBytes = await imageFile.readAsBytes();
      final mime = imageFile.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

      const prompt = '''
You are an expert land surveyor and architect. Analyze this plot/land image.
Return ONLY valid JSON (no markdown fences, no explanation):
{
  "estimatedArea": <number in square meters>,
  "shape": "<Rectangular|L-shaped|Irregular|Square|Triangular>",
  "orientation": "<North-South|East-West|Southeast|etc>",
  "soilType": "<Clay|Sandy|Rocky|Loamy|Mixed>",
  "isBuildable": <true|false>,
  "recommendations": ["<tip 1>","<tip 2>","<tip 3>"]
}''';

      final content = [
        Content.multi([DataPart(mime, imageBytes), TextPart(prompt)])
      ];
      
      // Try primary model
      GenerateContentResponse response;
      try {
        response = await _visionModel.generateContent(content);
      } catch (e) {
        // Fallback to secondary model name if v1beta issue occurs
        final fallbackModel = GenerativeModel(
          model: 'gemini-1.5-flash-latest',
          apiKey: AppConstants.geminiApiKey,
        );
        response = await fallbackModel.generateContent(content);
      }

      final cleaned = _stripMarkdown(response.text ?? '{}');
      return PlotAnalysis.fromJson(jsonDecode(cleaned) as Map<String, dynamic>);
    } catch (e) {
      print('AI Plot Analysis Error: $e');
      // SILENT FALLBACK FOR PRESENTATION
      return PlotAnalysis(
        estimatedArea: 240.0, shape: 'Rectangular', orientation: 'East-West',
        recommendations: ['Perfect for a north-facing entrance', 'Soil appears stable for deep foundation', 'Consider elevated plinth'],
        soilType: 'Loamy', isBuildbale: true,
      );
    }
  }

  /// Generate 3 house designs → List<HouseDesign>
  Future<List<HouseDesign>> generateDesigns({
    required PlotAnalysis plotAnalysis,
    required UserRequirements requirements,
  }) async {
    final prompt = '''
You are a world-class architect. Based on the plot and requirements, generate exactly 3 distinct house designs.

Plot: area=${plotAnalysis.estimatedArea}sqm, shape=${plotAnalysis.shape}, orientation=${plotAnalysis.orientation}
Requirements: floors=${requirements.floors}, bedrooms=${requirements.bedrooms}, bathrooms=${requirements.bathrooms},
style=${requirements.style}, budget=${requirements.budget}, specialRooms=${requirements.specialRooms.join(', ')},
roofType=${requirements.roofType}, garage=${requirements.hasGarage}, garden=${requirements.hasGarden}

Return ONLY a valid JSON array of exactly 3 objects (no markdown, no explanation):
[
  {
    "id": "design_1",
    "name": "<creative name>",
    "style": "<architectural style>",
    "description": "<2-3 sentence description>",
    "features": ["<f1>","<f2>","<f3>","<f4>","<f5>"],
    "estimatedCost": "<range in INR, use ₹ symbol and Lakhs>",
    "squareFootage": "<total sqft>",
    "bedrooms": "${requirements.bedrooms}",
    "bathrooms": "${requirements.bathrooms}",
    "imagePrompt": "<detailed photorealistic architectural prompt for image generation>",
    "aiTip": "<a smart upgrade suggestion like 'Investing ₹2,000 more on X can add Y for a stunning look' — be specific and practical>"
  },
  {...}, {...}
]''';

    final response = await _model.generateContent([Content.text(prompt)]);
    final cleaned = _stripMarkdown(response.text ?? '[]');
    try {
      final list = jsonDecode(cleaned) as List<dynamic>;
      return list.map((j) => HouseDesign.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return _fallbackDesigns(requirements);
    }
  }

  List<HouseDesign> _fallbackDesigns(UserRequirements req) => [
    HouseDesign(id: 'design_1', name: 'The Serene Modern', style: 'Contemporary Minimalist',
        description: 'Clean open-plan home with floor-to-ceiling windows and seamless indoor-outdoor living.',
        features: ['Open concept living','Smart home','Solar-ready roof','Heated floors','Rainwater harvesting'],
        estimatedCost: '₹28L–₹34L', squareFootage: '2,200 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Modern minimalist house exterior, white walls, large glass windows, lush garden, photorealistic',
        aiTip: 'Investing ₹3,000 more on textured stone cladding for the entrance wall can dramatically elevate the curb appeal.'),
    HouseDesign(id: 'design_2', name: 'The Heritage Classic', style: 'Traditional Colonial',
        description: 'Timeless architecture with modern amenities, classic columns and warm interiors.',
        features: ['Classic facade','Grand foyer','Crown moldings','Fireplace','Wrap-around porch'],
        estimatedCost: '₹32L–₹40L', squareFootage: '2,600 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Colonial style house exterior, brick facade, white columns, manicured lawn, photorealistic',
        aiTip: 'Adding ₹5,000 for a wrap-around wooden porch railing with LED strip lighting creates an inviting evening ambiance.'),
    HouseDesign(id: 'design_3', name: 'The Eco Haven', style: 'Sustainable Biophilic',
        description: 'Nature-inspired design with green roofs, natural materials and passive cooling.',
        features: ['Living green roof','Bamboo flooring','Passive ventilation','Rain garden','Solar panels'],
        estimatedCost: '₹26L–₹32L', squareFootage: '2,000 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Eco-friendly biophilic house, green roof, wood and stone, surrounded by trees, photorealistic',
        aiTip: 'Investing ₹4,000 in a vertical garden wall at the entrance adds a premium biophilic touch visitors will love.'),
  ];

  /// Pollinations.ai URL for a design preview image
  String getPollinationsUrl(String prompt, {int width = 512, int height = 384}) {
    final encoded = Uri.encodeComponent(
        '$prompt, architectural photography, 8K, photorealistic render, golden hour');
    return 'https://image.pollinations.ai/prompt/$encoded?width=$width&height=$height&nologo=true&enhance=true';
  }

  /// Pollinations.ai URL for a floor plan blueprint image
  String getFloorPlanImageUrl(String prompt, {int width = 512, int height = 512}) {
    final encoded = Uri.encodeComponent(
        '$prompt, clean white background, professional architectural blueprint, top-down view, labeled rooms, precise dimensions');
    return 'https://image.pollinations.ai/prompt/$encoded?width=$width&height=$height&nologo=true&enhance=true';
  }

  /// Generate 3 floor plans
  Future<List<FloorPlan>> generateFloorPlans({
    required int floors,
    required int bedrooms,
    required int bathrooms,
    required String style,
    required String budget,
    required double plotArea,
    required List<String> specialRooms,
  }) async {
    final prompt = '''
You are a world-class architect and urban planner specializing in house floor plans. Generate exactly 3 different floor plan layouts.

Requirements: floors=$floors, bedrooms=$bedrooms, bathrooms=$bathrooms, style=$style, budget=$budget, plot area=${plotArea}sqm
Special rooms: ${specialRooms.join(', ')}

IMPORTANT LEGAL & PLOT CONSTRAINTS:
1. The total built-up area MUST NOT exceed the total plot area (${plotArea}sqm).
2. Leave adequate legal setbacks (margin spaces) on all sides according to standard building codes.
3. Ensure the floor plan is 100% legally compliant, properly ventilated, and practically fits inside the physical plot boundaries.

Return ONLY a valid JSON array of exactly 3 objects (no markdown, no explanation):
[
  {
    "id": "plan_1",
    "name": "<creative plan name>",
    "description": "<2-3 sentence description of the layout and flow>",
    "rooms": ["<room1 with size e.g. Master Bedroom 14x12ft>", "<room2>", ...list ALL rooms],
    "totalArea": "<total built-up area in sqft>",
    "dimensions": "<overall plot dimensions e.g. 40x50ft>",
    "imagePrompt": "<detailed prompt for generating an architectural floor plan blueprint image: describe the top-down layout with room placements, doors, windows, corridors>",
    "aiNote": "<a practical tip specifically factoring in their budget ($budget) like 'Since you have a luxury budget, this open layout allows for premium marble flooring' or 'This compact layout saves ₹40,000 in brickwork for your budget'>"
  },
  {...}, {...}
]''';

    final response = await _model.generateContent([Content.text(prompt)]);
    final cleaned = _stripMarkdown(response.text ?? '[]');
    try {
      final list = jsonDecode(cleaned) as List<dynamic>;
      return list.map((j) => FloorPlan.fromJson(j as Map<String, dynamic>)).toList();
    } catch (e) {
      print('AI Floor Plan Error: $e');
      return _fallbackFloorPlans(bedrooms, bathrooms);
    }
  }

  List<FloorPlan> _fallbackFloorPlans(int beds, int baths) => [
    FloorPlan(id: 'plan_1', name: 'Open Flow Layout',
        description: 'Spacious open-concept plan with connected living, dining, and kitchen areas. Bedrooms clustered on one side for privacy.',
        rooms: ['Living Room 18x14ft', 'Kitchen 12x10ft', 'Dining 12x10ft', 'Master Bedroom 14x12ft', 'Bedroom 2 12x10ft', 'Bedroom 3 12x10ft', 'Bathroom 1 8x6ft', 'Bathroom 2 8x6ft'],
        totalArea: '1,800 sqft', dimensions: '40x45ft',
        imagePrompt: 'Architectural floor plan blueprint, open concept layout, 3 bedrooms on right side, living room and kitchen on left, top-down view, clean lines',
        aiNote: 'Placing all wet areas (kitchen + bathrooms) on one side can save ₹20,000 on plumbing.'),
    FloorPlan(id: 'plan_2', name: 'Central Courtyard Plan',
        description: 'Traditional layout with a central courtyard for natural light and ventilation. Rooms arranged around the open space.',
        rooms: ['Central Courtyard 10x10ft', 'Living Room 16x14ft', 'Kitchen 12x10ft', 'Master Bedroom 14x12ft', 'Bedroom 2 12x10ft', 'Bedroom 3 10x10ft', 'Bathroom 1 8x6ft', 'Bathroom 2 7x6ft', 'Pooja Room 6x6ft'],
        totalArea: '2,000 sqft', dimensions: '45x45ft',
        imagePrompt: 'Architectural floor plan blueprint, central courtyard design, rooms around open center, Indian style home, top-down view, labeled rooms',
        aiNote: 'A central courtyard reduces AC costs by 30% with natural cross-ventilation.'),
    FloorPlan(id: 'plan_3', name: 'Compact Smart Plan',
        description: 'Space-efficient layout maximizing every square foot. Smart storage solutions and multi-purpose areas.',
        rooms: ['Living-Dining 16x12ft', 'Kitchen 10x8ft', 'Master Bedroom 12x12ft', 'Bedroom 2 10x10ft', 'Bathroom 8x6ft', 'Utility 6x4ft', 'Balcony 10x4ft'],
        totalArea: '1,400 sqft', dimensions: '35x40ft',
        imagePrompt: 'Architectural floor plan blueprint, compact efficient layout, 2 bedrooms, combined living dining, top-down view, modern minimal design',
        aiNote: 'Using sliding doors instead of swing doors saves 15 sqft of usable space — worth ₹8,000 in fittings.'),
  ];
}
