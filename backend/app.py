"""
House AI — Python Flask Backend
Generates 3D GLB models from plot images using OpenCV + Trimesh
"""

import os
import logging
import numpy as np
from flask import Flask, request, jsonify, send_file
from flask_cors import CORS

try:
    import cv2
except ImportError:
    cv2 = None

try:
    import trimesh
    from trimesh.creation import extrude_polygon
    import shapely.geometry as sg
except ImportError:
    trimesh = None

app = Flask(__name__)
CORS(app)

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

OUTPUT_DIR = "output"
os.makedirs(OUTPUT_DIR, exist_ok=True)


def detect_plot_contour(image_bytes: bytes):
    if cv2 is None:
        raise RuntimeError("opencv-python not installed")
    nparr = np.frombuffer(image_bytes, np.uint8)
    img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
    if img is None:
        raise ValueError("Could not decode image")
    h, w = img.shape[:2]
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (7, 7), 0)
    edges = cv2.Canny(blurred, 30, 150)
    kernel = np.ones((5, 5), np.uint8)
    closed = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel)
    contours, _ = cv2.findContours(closed, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return np.array([[w*0.1,h*0.1],[w*0.9,h*0.1],[w*0.9,h*0.9],[w*0.1,h*0.9]]), w, h
    largest = max(contours, key=cv2.contourArea)
    epsilon = 0.02 * cv2.arcLength(largest, True)
    approx = cv2.approxPolyDP(largest, epsilon, True)
    pts = approx.reshape(-1, 2).astype(float)
    if len(pts) < 3:
        pts = np.array([[w*0.1,h*0.1],[w*0.9,h*0.1],[w*0.9,h*0.9],[w*0.1,h*0.9]])
    return pts, w, h


def normalize_points(pts, img_w, img_h, scale=20.0):
    pts_norm = pts.copy()
    pts_norm[:, 0] = (pts[:, 0] / img_w) * scale
    pts_norm[:, 1] = (pts[:, 1] / img_h) * scale
    return pts_norm


def build_house_mesh(floor_pts_2d, wall_height=3.0, roof_height=2.0):
    if trimesh is None:
        raise RuntimeError("trimesh not installed")
    poly = sg.Polygon(floor_pts_2d)
    if not poly.is_valid:
        poly = poly.convex_hull

    floor_mesh = extrude_polygon(poly, height=0.2)
    floor_mesh.apply_translation([0, 0, -0.2])

    wall_mesh = extrude_polygon(poly, height=wall_height)

    centroid = np.array(poly.centroid.coords[0])
    roof_pts = []
    for coord in floor_pts_2d:
        direction = centroid - coord
        mag = np.linalg.norm(direction)
        shrunk = coord + direction * 0.6 if mag > 0 else coord
        roof_pts.append(shrunk)
    roof_base = sg.Polygon(roof_pts)
    if not roof_base.is_valid:
        roof_base = roof_base.convex_hull
    roof_mesh = extrude_polygon(roof_base, height=roof_height)
    roof_mesh.apply_translation([0, 0, wall_height])

    house = trimesh.util.concatenate([floor_mesh, wall_mesh, roof_mesh])
    face_count = len(house.faces)
    colors = np.ones((face_count, 4), dtype=np.uint8) * 200
    floor_f = len(floor_mesh.faces)
    wall_f = len(wall_mesh.faces)
    colors[:floor_f] = [210, 190, 160, 255]
    colors[floor_f:floor_f+wall_f] = [240, 235, 225, 255]
    colors[floor_f+wall_f:] = [180, 90, 60, 255]
    house.visual.face_colors = colors
    return house


@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "ok", "service": "House AI Backend"})


@app.route("/generate", methods=["POST"])
def generate():
    try:
        if "image" not in request.files:
            return jsonify({"error": "No image file provided"}), 400
        image_file = request.files["image"]
        image_bytes = image_file.read()
        wall_height = float(request.form.get("wall_height", 3.0))
        floors = int(request.form.get("floors", 1))
        effective_wall_height = wall_height * floors
        logger.info(f"Processing image: {len(image_bytes)} bytes")
        pts, img_w, img_h = detect_plot_contour(image_bytes)
        floor_pts = normalize_points(pts, img_w, img_h, scale=20.0)
        house_mesh = build_house_mesh(floor_pts, wall_height=effective_wall_height)
        glb_path = os.path.join(OUTPUT_DIR, "house.glb")
        house_mesh.export(glb_path)
        file_size = os.path.getsize(glb_path)
        poly = sg.Polygon(floor_pts)
        plot_area = poly.area
        return jsonify({
            "success": True,
            "message": "3D model generated successfully",
            "glb_url": "/house.glb",
            "metadata": {
                "contour_points": len(pts),
                "plot_area_sqm": round(plot_area, 2),
                "wall_height_m": effective_wall_height,
                "floors": floors,
                "glb_size_bytes": file_size,
            }
        })
    except Exception as e:
        logger.error(f"Generation error: {e}", exc_info=True)
        return jsonify({"error": str(e)}), 500


@app.route("/house.glb", methods=["GET"])
def serve_glb():
    glb_path = os.path.join(OUTPUT_DIR, "house.glb")

    if not os.path.exists(glb_path):
        return jsonify({"error": "No model generated yet"}), 404

    response = send_file(
        glb_path,
        mimetype="application/octet-stream",
        as_attachment=False
    )

    response.headers["Content-Type"] = "model/gltf-binary"
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Cache-Control"] = "no-cache"
    response.headers["Content-Disposition"] = "inline; filename=house.glb"

    return response


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
