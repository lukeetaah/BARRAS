"""Build the compact, offline Barracas map bundle from BA Data and OSM extracts."""

from __future__ import annotations

import json
import math
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOUNDS = (-58.3788, -34.6552, -58.3723, -34.6520)
ORIGIN_LON, ORIGIN_LAT = -58.3788, -34.6536
WORLD_ORIGIN_X, WORLD_ORIGIN_Z, SCALE = -43.5, 2.2, 0.18


def ensure_source_file(path: Path, url: str) -> None:
    if path.is_file() and path.stat().st_size > 10_000:
        return
    request = urllib.request.Request(url, headers={"User-Agent": "BARRAS-offline-map-builder/1.0 (source data preparation)"})
    with urllib.request.urlopen(request, timeout=45) as response:
        path.write_bytes(response.read())


def world(point: tuple[float, float]) -> list[float]:
    lon, lat = point
    x = WORLD_ORIGIN_X + (lon - ORIGIN_LON) * 92_000.0 * SCALE
    z = WORLD_ORIGIN_Z - (lat - ORIGIN_LAT) * 111_000.0 * SCALE
    return [round(x, 2), round(z, 2)]


def inside(point: tuple[float, float]) -> bool:
    west, south, east, north = BOUNDS
    return west <= point[0] <= east and south <= point[1] <= north


def rdp(points: list[list[float]], epsilon: float = 0.7) -> list[list[float]]:
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    denom = math.hypot(dx, dy)
    best_i, best_d = 0, -1.0
    for i, p in enumerate(points[1:-1], 1):
        d = math.hypot(p[0] - a[0], p[1] - a[1]) if denom < 1e-8 else abs(dy * p[0] - dx * p[1] + b[0] * a[1] - b[1] * a[0]) / denom
        if d > best_d:
            best_i, best_d = i, d
    if best_d <= epsilon:
        return [a, b]
    return rdp(points[: best_i + 1], epsilon)[:-1] + rdp(points[best_i:], epsilon)


def clip_segment(a: tuple[float, float], b: tuple[float, float]) -> tuple[tuple[float, float], tuple[float, float]] | None:
    west, south, east, north = BOUNDS
    dx, dy = b[0] - a[0], b[1] - a[1]
    p = (-dx, dx, -dy, dy)
    q = (a[0] - west, east - a[0], a[1] - south, north - a[1])
    lo, hi = 0.0, 1.0
    for pi, qi in zip(p, q):
        if abs(pi) < 1e-12:
            if qi < 0:
                return None
        else:
            t = qi / pi
            if pi < 0:
                lo = max(lo, t)
            else:
                hi = min(hi, t)
            if lo > hi:
                return None
    return (a[0] + lo * dx, a[1] + lo * dy), (a[0] + hi * dx, a[1] + hi * dy)


def build_streets() -> list[dict]:
    source_path = ROOT / "data/maps/callejero_ba.geojson"
    ensure_source_file(source_path, "https://cdn.buenosaires.gob.ar/datosabiertos/datasets/jefatura-de-gabinete-de-ministros/calles/callejero.geojson")
    source = json.loads(source_path.read_text(encoding="latin-1"))
    result: list[dict] = []
    for feature in source["features"]:
        props = feature.get("properties", {})
        if props.get("barrio") != "Barracas":
            continue
        geom = feature.get("geometry") or {}
        lines = geom.get("coordinates", [])
        if geom.get("type") == "LineString":
            lines = [lines]
        for line in lines:
            segments = []
            for raw_a, raw_b in zip(line, line[1:]):
                clipped = clip_segment((float(raw_a[0]), float(raw_a[1])), (float(raw_b[0]), float(raw_b[1])))
                if clipped:
                    a, b = map(world, clipped)
                    if math.dist(a, b) > 0.2:
                        if not segments or math.dist(segments[-1][-1], a) > 0.35:
                            segments.append([a, b])
                        else:
                            segments[-1].append(b)
            for segment in segments:
                points = rdp(segment)
                if len(points) > 1:
                    result.append({"name": props.get("nomoficial") or props.get("nom_mapa") or "Calle", "kind": props.get("tipo_c", "CALLE"), "points": points})
    return result


def build_osm() -> tuple[list[dict], list[dict], list[dict]]:
    source_path = ROOT / "data/maps/barracas_station.osm"
    ensure_source_file(source_path, "https://api.openstreetmap.org/api/0.6/map?bbox=-58.3788,-34.6552,-58.3723,-34.6520")
    root = ET.parse(source_path).getroot()
    nodes = {int(n.get("id", "0")): (float(n.get("lon", "0")), float(n.get("lat", "0"))) for n in root.findall("node")}
    buildings: list[dict] = []
    landmarks: list[dict] = []
    areas: list[dict] = []
    for way in root.findall("way"):
        tags = {tag.get("k", ""): tag.get("v", "") for tag in way.findall("tag")}
        refs = [int(nd.get("ref", "0")) for nd in way.findall("nd")]
        coords = [nodes[ref] for ref in refs if ref in nodes]
        if len(coords) < 2:
            continue
        if tags.get("building") and coords[0] == coords[-1] and len(coords) >= 4:
            if any(inside(point) for point in coords):
                points = rdp([world(point) for point in coords], 0.35)
                buildings.append({"kind": tags.get("building", "yes"), "levels": int(tags.get("building:levels", "2") or "2"), "points": points})
        area_kind = tags.get("leisure") or tags.get("landuse")
        if area_kind in ("park", "playground", "pitch", "recreation_ground") and coords[0] == coords[-1] and len(coords) >= 4:
            if any(inside(point) for point in coords):
                areas.append({"kind": area_kind, "name": tags.get("name", ""), "points": rdp([world(point) for point in coords], 0.35)})
        if tags.get("railway") in ("rail", "light_rail", "subway") and any(inside(point) for point in coords):
            landmarks.append({"kind": "railway", "name": tags.get("name", "Ferrocarril Roca"), "points": rdp([world(p) for p in coords if inside(p)], 0.5)})
    for node in root.findall("node"):
        tags = {tag.get("k", ""): tag.get("v", "") for tag in node.findall("tag")}
        point = (float(node.get("lon", "0")), float(node.get("lat", "0")))
        if inside(point) and (tags.get("railway") in ("station", "halt") or tags.get("public_transport") == "station"):
            landmarks.append({"kind": "station", "name": tags.get("name", "Estación Hipólito Yrigoyen"), "point": world(point)})
    return buildings, landmarks, areas


def main() -> None:
    streets = build_streets()
    buildings, landmarks, areas = build_osm()
    payload = {
        "version": 1,
        "area": "Barracas, Buenos Aires — entorno de Estación Hipólito Yrigoyen",
        "bounds": list(BOUNDS),
        "world_origin": [WORLD_ORIGIN_X, WORLD_ORIGIN_Z],
        "world_scale": SCALE,
        "streets_source": "BA Data / Buenos Aires Ciudad, Calles, CC-BY-2.5-AR",
        "osm_source": "© OpenStreetMap contributors, ODbL 1.0",
        "streets": streets,
        "buildings": buildings,
        "areas": areas,
        "landmarks": landmarks,
    }
    target = ROOT / "data/maps/barracas_station.json"
    target.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Built {target.relative_to(ROOT)}: {len(streets)} streets, {len(buildings)} buildings, {len(areas)} park/playground/pitch polygons, {len(landmarks)} rail features, {target.stat().st_size} bytes")


if __name__ == "__main__":
    main()
