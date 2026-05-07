import '../models/models.dart';

class BackendService {
  String getModelPath(HouseDesign design) {
    final name = design.name.toLowerCase();

    if (name.contains('manor')) {
      return 'assets/models/grand_manor.glb';
    }

    if (name.contains('villa')) {
      return 'assets/models/modern_villa.glb';
    }

    if (name.contains('urban')) {
      return 'assets/models/urban_sanctuary.glb';
    }

    if (name.contains('retreat') || name.contains('horizon')) {
      return 'assets/models/horizon_retreat.glb';
    }

    return 'assets/models/default_house.glb';
  }
}
