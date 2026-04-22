class HouseDesign {
  final String id;
  final String name;
  final String style;
  final String description;
  final List<String> features;
  final String estimatedCost;
  final String squareFootage;
  final String bedrooms;
  final String bathrooms;
  final String imagePrompt;
  String? imageUrl;

  HouseDesign({
    required this.id,
    required this.name,
    required this.style,
    required this.description,
    required this.features,
    required this.estimatedCost,
    required this.squareFootage,
    required this.bedrooms,
    required this.bathrooms,
    required this.imagePrompt,
    this.imageUrl,
  });

  factory HouseDesign.fromJson(Map<String, dynamic> json) => HouseDesign(
        id:            json['id']            ?? 'design_1',
        name:          json['name']          ?? 'House Design',
        style:         json['style']         ?? 'Modern',
        description:   json['description']   ?? '',
        features:      List<String>.from(json['features'] ?? []),
        estimatedCost: json['estimatedCost'] ?? 'N/A',
        squareFootage: json['squareFootage'] ?? 'N/A',
        bedrooms:      json['bedrooms']      ?? '3',
        bathrooms:     json['bathrooms']     ?? '2',
        imagePrompt:   json['imagePrompt']   ?? '',
      );
}

class PlotAnalysis {
  final double estimatedArea;
  final String shape;
  final String orientation;
  final List<String> recommendations;
  final String soilType;
  final bool isBuildbale;

  PlotAnalysis({
    required this.estimatedArea,
    required this.shape,
    required this.orientation,
    required this.recommendations,
    required this.soilType,
    required this.isBuildbale,
  });

  factory PlotAnalysis.fromJson(Map<String, dynamic> json) => PlotAnalysis(
        estimatedArea:   (json['estimatedArea'] ?? 200.0).toDouble(),
        shape:           json['shape']          ?? 'Rectangular',
        orientation:     json['orientation']    ?? 'North-South',
        recommendations: List<String>.from(json['recommendations'] ?? []),
        soilType:        json['soilType']       ?? 'Mixed',
        isBuildbale:     json['isBuildable']    ?? true,
      );
}

class UserRequirements {
  final int floors;
  final int bedrooms;
  final int bathrooms;
  final String style;
  final String budget;
  final List<String> specialRooms;
  final String roofType;
  final bool hasGarage;
  final bool hasGarden;

  UserRequirements({
    required this.floors,
    required this.bedrooms,
    required this.bathrooms,
    required this.style,
    required this.budget,
    required this.specialRooms,
    required this.roofType,
    required this.hasGarage,
    required this.hasGarden,
  });
}
