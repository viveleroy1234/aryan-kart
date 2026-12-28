"""Report sharp, steep, and poorly separated geometry in baked circuits."""
import json
import math
from collections import defaultdict
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / "archive" / "circuits.json"
ROAD_HALF_WIDTH = 8.0
MIN_CROSSING_CLEARANCE = 8.0

def inspect(course):
    pts, step = course["points"], course["step"]
    n = len(pts)
    worst_curve = (0.0, 0)
    worst_grade = (0.0, 0)
    for i, b in enumerate(pts):
        a, c = pts[i - 1], pts[(i + 1) % n]
        ux, uz, vx, vz = b[0]-a[0], b[2]-a[2], c[0]-b[0], c[2]-b[2]
        la, lb = math.hypot(ux, uz), math.hypot(vx, vz)
        angle = abs(math.atan2(ux*vz-uz*vx, ux*vx+uz*vz))
        curvature = angle / max(step, 1e-6)
        grade = abs(c[1]-a[1]) / max(la+lb, 1e-6)
        worst_curve = max(worst_curve, (curvature, i))
        worst_grade = max(worst_grade, (grade, i))

    # Spatial bins keep the nonlocal segment crossing check cheap.
    bins, cell = defaultdict(list), 24.0
    for i, a in enumerate(pts):
        b = pts[(i+1) % n]
        x0, x1 = sorted((a[0], b[0])); z0, z1 = sorted((a[2], b[2]))
        for gx in range(math.floor(x0/cell), math.floor(x1/cell)+1):
            for gz in range(math.floor(z0/cell), math.floor(z1/cell)+1):
                bins[gx, gz].append(i)
    pairs = set()
    for ids in bins.values():
        for k, i in enumerate(ids):
            for j in ids[k+1:]:
                if min((i-j) % n, (j-i) % n) > 5:
                    pairs.add((min(i,j), max(i,j)))
    crossings = []
    for i,j in pairs:
        a,b = pts[i],pts[(i+1)%n]; c,d = pts[j],pts[(j+1)%n]
        rx,rz=b[0]-a[0],b[2]-a[2]; sx,sz=d[0]-c[0],d[2]-c[2]
        den=rx*sz-rz*sx
        if abs(den)<1e-8: continue
        qx,qz=c[0]-a[0],c[2]-a[2]
        t=(qx*sz-qz*sx)/den; u=(qx*rz-qz*rx)/den
        if 0<=t<=1 and 0<=u<=1:
            ya=a[1]+t*(b[1]-a[1]); yb=c[1]+u*(d[1]-c[1])
            clearance=abs(ya-yb)
            if clearance < MIN_CROSSING_CLEARANCE:
                crossings.append((i,j,clearance))
    return worst_curve, worst_grade, crossings

def main():
    for course in json.loads(DATA.read_text()):
        curve, grade, crossings = inspect(course)
        print(f"{course['source']}: max curvature {curve[0]:.3f}/m at {curve[1]}, max grade {grade[0]:.0%} at {grade[1]}")
        if curve[0] > 0.12: print("  WARN: very tight turn (radius under 8.3 m)")
        if grade[0] > 0.40: print("  WARN: very steep grade")
        for i,j,clearance in crossings:
            print(f"  WARN: centerlines cross near segments {i}/{j}, vertical clearance {clearance:.1f} m (road width {2*ROAD_HALF_WIDTH:g} m)")

if __name__ == "__main__": main()
