# 🏠 House AI — Full Stack App with AR Viewer

> AI-powered architectural design system with **Live AR placement** of generated 3D house models.
> Flutter + Python Flask + Gemini AI + OpenCV + Trimesh + ARKit/ARCore

---

## ✨ What's inside

| Feature | Stack |
|---|---|
| Plot image analysis | Gemini 2.0 Flash (vision) |
| 3 AI architectural designs | Gemini 2.0 Flash (text) |
| Design visual previews | Pollinations.ai (free) |
| 3D GLB model generation | OpenCV contour + Trimesh |
| **AR placement on real ground** | ar_flutter_plugin (ARKit iOS / ARCore Android) |
| Premium glassmorphism UI | Flutter + Google Fonts (Syne) |
| Auth flow | SharedPreferences |

---

## 📁 Project Structure

```
house_ai/
├── backend/
│   ├── app.py                   # Flask: POST /generate, GET /house.glb
│   ├── requirements.txt
│   └── setup.sh
│
└── flutter_app/
    ├── pubspec.yaml             # Dependencies incl. ar_flutter_plugin
    ├── android/app/src/main/
    │   └── AndroidManifest.xml  # ARCore + camera permissions
    ├── ios/Runner/
    │   └── Info.plist           # ARKit + camera permissions
    └── lib/
        ├── main.dart
        ├── models/
        │   ├── app_constants.dart
        │   └── models.dart
        ├── services/
        │   ├── ai_service.dart       # Gemini integration
        │   └── backend_service.dart  # Dio + Flask API
        ├── widgets/
        │   └── common_widgets.dart   # GlassCard, PrimaryButton…
        └── screens/
            ├── login_screen.dart
            ├── register_screen.dart
            ├── home_screen.dart
            ├── plot_scan_screen.dart
            ├── input_screen.dart
            ├── result_screen.dart    # Design cards + "View in AR" button
            └── ar_viewer_screen.dart # ← Full AR placement screen
```

---

## 🚀 Setup

### 1 — Backend

```bash
cd house_ai/backend
chmod +x setup.sh && ./setup.sh
source venv/bin/activate
python app.py
# Runs on http://0.0.0.0:5000
```

Test:
```bash
curl http://localhost:5000/health
curl -X POST http://localhost:5000/generate -F "image=@plot.jpg" -F "floors=2"
```

### 2 — Flutter: configure keys

Edit `flutter_app/lib/models/app_constants.dart`:
```dart
static const String backendBaseUrl = 'http://YOUR_SERVER_IP:5000';
static const String geminiApiKey   = 'YOUR_GEMINI_API_KEY';
```
Get a free Gemini key at https://aistudio.google.com/

### 3 — Flutter: install & run

```bash
cd house_ai/flutter_app
flutter pub get
flutter run
```

---

## 📱 AR Viewer — How it works

```
Result Screen
    │
    ├─ "View in AR" button on selected design card
    └─ "View in Augmented Reality" card on the 3D Model tab
              │
              ▼
       ARViewerScreen
              │
    ┌─────────┴──────────┐
    │  ar_flutter_plugin  │
    │  ARKit  (iOS)       │
    │  ARCore (Android)   │
    └─────────┬──────────┘
              │
    Detects horizontal plane
              │
    User taps surface
              │
    ARNode with NodeType.webGLB
    loaded from /house.glb URL
              │
    ┌─────────┴──────────┐
    │  Bottom Controls    │
    │  • Scale slider     │
    │  • Rotate L / R     │
    │  • Remove model     │
    └────────────────────┘
```

### AR screen controls

| Control | Action |
|---|---|
| Move camera | Detect flat surface |
| Tap detected surface | Place house model |
| Scale slider | Resize the model (0.3× – 5×) |
| Rotate L / R | Spin house 15° per tap |
| Remove | Clear and re-place |

---

## 🔌 Backend API

| Method | Endpoint | Description |
|---|---|---|
| GET | `/health` | Server status |
| POST | `/generate` | Upload plot image → GLB model |
| GET | `/house.glb` | Stream the generated GLB |

**POST /generate params (multipart/form-data):**
- `image` — plot image file (JPEG/PNG)
- `floors` — number of floors (int, default 1)
- `wall_height` — per-floor height in metres (float, default 3.0)

---

## ⚙️ Key implementation notes

### AR — ar_flutter_plugin
```dart
ARView(
  onARViewCreated: _onARViewCreated,
  planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
);

// On plane tap → create anchor → add GLB node
final anchor = ARPlaneAnchor(transformation: result.worldTransform);
await _anchorManager!.addAnchor(anchor);

final node = ARNode(
  type: NodeType.webGLB,       // loads GLB from URL
  uri: glbUrl,                 // http://YOUR_IP:5000/house.glb
  scale: Vector3(scale, scale, scale),
  rotation: Vector4(0, 1, 0, rotation),
);
await _objectManager!.addNode(node, planeAnchor: anchor);
```

### JSON fence stripping (Gemini)
```dart
String _stripMarkdown(String raw) {
  final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```');
  return fence.firstMatch(raw.trim())?.group(1)?.trim() ?? raw.trim();
}
```

### OpenCV → Trimesh pipeline
```python
# Canny edges → morphological close → find contours → approxPolyDP
edges    = cv2.Canny(blurred, 30, 150)
contours = cv2.findContours(closed, RETR_EXTERNAL, CHAIN_APPROX_SIMPLE)
approx   = cv2.approxPolyDP(largest, epsilon, True)

# Shapely polygon → extrude floor + walls + roof
floor = extrude_polygon(poly, height=0.2)
walls = extrude_polygon(poly, height=wall_height)
roof  = extrude_polygon(roof_base, height=roof_height)
house = trimesh.util.concatenate([floor, walls, roof])
house.export("output/house.glb")
```

---

## 📦 Key dependencies

| Package | Purpose |
|---|---|
| `google_generative_ai` | Gemini 2.0 Flash AI |
| `ar_flutter_plugin` | ARKit (iOS) + ARCore (Android) |
| `image_picker` | Camera / gallery |
| `dio` | HTTP multipart upload |
| `cached_network_image` | Pollinations.ai design previews |
| `shimmer` | Skeleton loading |
| `google_fonts` | Syne + Plus Jakarta Sans |
| `flask + flask-cors` | REST backend |
| `opencv-python-headless` | Contour detection |
| `trimesh + shapely` | 3D mesh generation + export |

---

## 🛡️ Error handling

- **AR unavailable device** → ar_flutter_plugin shows an error; fall back to 3D tab
- **Backend offline** → demo mode with mock metadata; AR button shows snackbar
- **AI parse failure** → 3 fallback designs always available
- **No contour detected** → default rectangular 20×20m plot
- **Camera permission denied** → permission_handler prompt with settings redirect

---

## 🔮 Roadmap

- [ ] ARCore Cloud Anchors — share AR position with others
- [ ] AR screenshot / screen record
- [ ] Multiple room materials in 3D
- [ ] Drone video → frame extraction for better contour
- [ ] Save projects to Firestore
- [ ] PDF architectural report

---

*Built with Flutter · Gemini AI · ARKit · ARCore · OpenCV · Trimesh*
