import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/models.dart';
import '../models/app_constants.dart';

class AIService {
  late final GenerativeModel _model;

  AIService() {
    _model = GenerativeModel(
      model: AppConstants.geminiModel,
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
    final response = await _model.generateContent(content);
    final cleaned = _stripMarkdown(response.text ?? '{}');
    try {
      return PlotAnalysis.fromJson(jsonDecode(cleaned) as Map<String, dynamic>);
    } catch (_) {
      return PlotAnalysis(
        estimatedArea: 200.0, shape: 'Rectangular', orientation: 'North-South',
        recommendations: ['Ensure proper drainage', 'Check local building codes', 'Consider wind direction'],
        soilType: 'Mixed', isBuildbale: true,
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
    "estimatedCost": "<range in USD>",
    "squareFootage": "<total sqft>",
    "bedrooms": "${requirements.bedrooms}",
    "bathrooms": "${requirements.bathrooms}",
    "imagePrompt": "<detailed photorealistic architectural prompt for image generation>"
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
        estimatedCost: '\$280,000–\$340,000', squareFootage: '2,200 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Modern minimalist house exterior, white walls, large glass windows, lush garden, photorealistic'),
    HouseDesign(id: 'design_2', name: 'The Heritage Classic', style: 'Traditional Colonial',
        description: 'Timeless architecture with modern amenities, classic columns and warm interiors.',
        features: ['Classic facade','Grand foyer','Crown moldings','Fireplace','Wrap-around porch'],
        estimatedCost: '\$320,000–\$400,000', squareFootage: '2,600 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Colonial style house exterior, brick facade, white columns, manicured lawn, photorealistic'),
    HouseDesign(id: 'design_3', name: 'The Eco Haven', style: 'Sustainable Biophilic',
        description: 'Nature-inspired design with green roofs, natural materials and passive cooling.',
        features: ['Living green roof','Bamboo flooring','Passive ventilation','Rain garden','Solar panels'],
        estimatedCost: '\$260,000–\$320,000', squareFootage: '2,000 sqft',
        bedrooms: '${req.bedrooms}', bathrooms: '${req.bathrooms}',
        imagePrompt: 'Eco-friendly biophilic house, green roof, wood and stone, surrounded by trees, photorealistic'),
  ];

  /// Pollinations.ai URL for a design preview image
  String getPollinationsUrl(String prompt, {int width = 512, int height = 384}) {
    final encoded = Uri.encodeComponent(
        '$prompt, architectural photography, 8K, photorealistic render, golden hour');
    return 'https://image.pollinations.ai/prompt/$encoded?width=$width&height=$height&nologo=true&enhance=true';
  }
}
