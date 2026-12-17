"""Fit approximate facades to mapped sites without overlapping the carriageway."""
from pathlib import Path
import json
import math
from shapely.geometry import Point, LineString, Polygon
from shapely.ops import unary_union

assets = Path(__file__).resolve().parents[1] / "assets"
data = json.loads((assets / "delta.json").read_text())
roads = [r for tile in data["tiles"].values() for r in tile]
sites = {}
for x, z, name, category in data["labels"]:
    if category != "rail" and not (category == "place_of_worship" and "مسجد" in name):
        continue
    anchor = Point(x, z)
    nearby = [(LineString([r[:2], r[2:4]]), r[4]/2) for r in roads
              if math.dist((x,z), r[:2]) < 160]
    avoid = unary_union([line.buffer(width+1.8) for line,width in nearby])
    size = 1.6 if "الدسوقي" in name else 1.
    candidates = []
    for road, width in nearby:
        if road.distance(anchor) > 38 or road.length < 1:
            continue
        dx, dz = [(b-a)/road.length for a,b in zip(*road.coords)]
        for sign in [-1, 1]:
            fx, fz = sign*dz, -sign*dx
            for offset in [0,-5,5,-10,10]:
                front = road.interpolate(max(0, road.project(anchor)+offset))
                for factor in [size, size*.8, size*.65]:
                    distance = width+3.4+factor*6
                    cx, cz = front.x-fx*distance, front.y-fz*distance
                    footprint = Polygon([(cx+factor*(i*fz+j*fx),cz+factor*(j*fz-i*fx))
                                         for i,j in [(-7,-6),(7,-6),(7,6),(-7,6)]])
                    if not footprint.intersects(avoid):
                        score = anchor.distance(Point(cx,cz)) + (size-factor)*32
                        candidates.append((score, [round(cx,2),round(cz,2),round(math.atan2(fx,fz),5),factor]))
    sites[name] = min(candidates)[1]
    print(name, sites[name])
(assets / 'landmarks.json').write_text(json.dumps(sites, ensure_ascii=False, indent=2)+'\n')
