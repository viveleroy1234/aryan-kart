"""Bake the supplied C centerlines to uniform horizontal steps for the Godot racer."""
import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CIRCUITS = [
    "luigi_raceway", "moo_moo_farm", "koopa_troopa_beach", "kalimari_desert",
    "toads_turnpike", "frappe_snowland", "choco_mountain", "mario_raceway",
    "wario_stadium", "sherbet_land", "royal_raceway", "bowsers_castle",
    "dks_jungle_parkway", "yoshi_valley", "banshee_boardwalk", "rainbow_road",
]


def bake(name):
    source = (ROOT / "mk64-master" / "courses" / name / "course_data.c").read_text()
    block = re.search(r"TrackPathPoint \w+_track_path\[\] = \{(.*?)\};", source, re.S)[1]
    points = [tuple(int(c) * 0.1 for c in xyz) for xyz in
              re.findall(r"\{\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),", block)
              if xyz[0] != "-32768"]
    if math.dist(points[-1], points[0]) < 0.8:
        points.pop()
    # Suppress the small steps introduced by integer coordinates. The road
    # follows the main route through forks, including the vertical crossings.
    n = len(points)
    for _ in range(5):
        points = [tuple((a + 2*b + c) / 4 for a, b, c in
                        zip(points[i-1], points[i], points[(i+1) % n])) for i in range(n)]
    if name in {"sherbet_land","bowsers_castle","dks_jungle_parkway","banshee_boardwalk"}:
        # Round out the inside rail of tight hairpins before sampling.
        weights = [math.exp(-j*j/50) for j in range(-15, 16)]
        points = [tuple(sum(w*points[(i+j-15)%n][k] for j,w in enumerate(weights))/sum(weights)
                        for k in range(3)) for i in range(n)]
    if name == "dks_jungle_parkway":
        points = [(x,y+5*math.exp(-((i-207)/25)**2),z) for i,(x,y,z) in enumerate(points)]
    scale = {"sherbet_land":1.52, "banshee_boardwalk":1.48, "dks_jungle_parkway":1.18}.get(name,1)
    points = [(x*scale,y,z*scale) for x,y,z in points]
    points.append(points[0])
    distances = [0]
    for a, b in zip(points, points[1:]):
        distances.append(distances[-1] + math.dist(a[::2], b[::2]))
    steps = round(distances[-1] / 2)
    result = []
    j = 0
    for i in range(steps):
        d = distances[-1] * i / steps
        while distances[j+1] <= d:
            j += 1
        t = (d - distances[j]) / (distances[j+1] - distances[j])
        result.append([round(a+(b-a)*t, 3) for a,b in zip(points[j],points[j+1])])
    step = distances[-1]/steps
    for _ in range(60):
        for i,p in enumerate(result):
            prev = result[i-1]
            excess = abs(p[1]-prev[1])-0.32*step
            if excess > 0:
                delta = math.copysign(excess*0.5,p[1]-prev[1])
                p[1] -= delta
                prev[1] += delta
    for direction in [1,-1]:
        for j in range(steps*2):
            i = (j*direction)%steps
            result[i][1] = min(result[i][1],result[(i-direction)%steps][1]+0.32*step)
    for _ in range(3):
        ys = [(result[i-1][1]+2*p[1]+result[(i+1)%steps][1])/4 for i,p in enumerate(result)]
        for p,y in zip(result,ys):
            p[1] = round(y,3)
    # End the earthen embankment before a bridge goes over a lower road.
    bridges = [i for i,(x,y,z) in enumerate(result)
               if any(y-b>4 and (x-a)**2+(z-c)**2 < 43**2
                      for j,(a,b,c) in enumerate(result[::4])
                      if 24 < abs(i-j*4) < steps-24)]
    return dict(source=name, step=step, points=result, bridges=bridges)


if __name__ == "__main__":
    data = [bake(name) for name in CIRCUITS]
    (ROOT / "archive" / "circuits.json").write_text(json.dumps(data, separators=(",",":"))+"\n")
