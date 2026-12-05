# Question for Claude — How to make a generated UCFL housing read as ONE cast part in SketchUp

## 1. What I am building

A SketchUp extension (Ruby, runs in SketchUp 2018/2020/2025) that generates
pillow block / flange bearing housings from catalog dimensions (FYH).
Current task: **UCFL = 2-bolt flange unit** (36 metric sizes, d 12–120 mm).

The generated component contains these groups:
- `Flange` — the flange plate
- `Ribs` — a raised feature on the plate (see below)
- `Boss` — a tube around the bearing
- `Bearing Outer/Inner/Fill`, `Screw`, optional `Shaft`

Geometry is **procedural triangle meshes** (`Geom::PolygonMesh` +
`add_faces_from_mesh(mesh, AUTO_SOFTEN)`), not SketchUp primitives, because
the whole builder must run headless in plain Ruby for tests.

## 2. Hard constraints

1. **No boolean operations.** On the user's SketchUp 2020, `Group#subtract`
   is broken (verified repeatedly: it deletes the body or returns a tool
   fragment). `intersect_with` also produced bad results in a previous
   project. So: constructive geometry only, or a single hand-built mesh.
2. **Pure mesh generation in Ruby** (no SketchUp API calls inside the builder)
   so it can be unit-tested headless (CI-style, plain `ruby`).
3. Must be watertight (every edge used exactly twice) and the mass must stay
   within ~±15% of the catalog unit mass.
4. Units: mm, 1:1. Shaft axis = X. Mounting face at x = 0. The flange plate
   lies in the Y–Z plane.

## 3. What the real part looks like (catalog)

FYH UCFL (e.g. UCFL205, UCFL210):
- Flange outline = convex hull of three circles: central boss circle of
  radius **L/2** (L = flange height) and two ear circles of radius
  **(H−J)/2** centred at y = ±J/2. Joined by external tangent lines.
  (Verified against the catalog drawing: the drawing is to scale and is
  UCFL210, L/J = 115/157.)
- Plate thickness **A1** (e.g. 13 mm for 205).
- Central boss = cylinder of radius ≈ L/2, length **A2** from the mounting
  face (e.g. 16 mm for 205; for UCFL319 A1 = 40, A2 = 59, L = 250).
- Two bolt holes ØN through the plate at y = ±J/2.
- A **raised bead / edge rib** runs along the wing edges, roughly parallel
  to the outline, and wraps around each bolt hole. In the front view this is
  the "inner contour" you see in the catalog drawing. It is a few mm wide
  and only a few mm high, NOT as high as the boss.

Target look: a single cast flange whose wing surface flows into the boss and
into the bead, with no visible joint lines between "sub-parts".

## 4. Current implementation (v0.11.1) and how it is built

Files (all in `D:\AI PROJECT\sketchup\chiisa_pillowblock_src\`):
- `chiisa_pillowblock/builder.rb` — geometry
- `chiisa_pillowblock/geom.rb` — mesh primitives
- `chiisa_pillowblock/data.rb` — dimension tables
- `_test/` — headless tests and preview renderers

Current UCFL construction (all separate closed shells, merged into groups):

1. `ucfl_plate_mesh` — plate of thickness A1:
   - `plate_ring(0,0, bore, center_poly, 0, A1)` (a ring between the bore
     and a "hull minus ears" polygon with concave ear arcs), plus
   - two `plate_ring(±J/2, 0, hole_r, ear_circle, 0, A1)` ear annuli.
   The center ring and the ear annuli are **adjacent along the ear near
   arcs** but have independently generated boundary vertices, so SketchUp
   draws a seam line there (and the ring quads can overlap where the ear
   arc is not radially monotone from the origin).
2. `ucfl_cone_mesh` — the bead: a ring between the outer hull and an inner
   hull (boss circle + pad circles), whose top surface slopes from A1 at the
   outline up to A1+bead_h (1.2–3.5 mm) at the inner hull. Separate shell.
3. `ucfl_boss_mesh` — a tube (loft) radius L/2−0.2 from x=0.5 to A2.
   Separate shell.

Result in SketchUp: it still reads as separate parts — visible edge lines
where the bead sits on the plate, a "facet" on the wing that looks like a
loose plate, steps at the ears, and a seam circle around the boss. The user
says it looks "berantakan, gak nyatu" (messy, not unified).

## 5. Things I tried that failed (so we don't repeat them)

a) **Separate solids for plate + rib + bolt pads** (earlier version):
   washers around the holes + a narrow lollipop rib = looked assembled.

b) **A "rim" ring reaching the outline**: made the flange edge as thick as
   the boss (A2), which is wrong (for UCFL319 that is 59 mm vs 40 mm).

c) **Radial ring meshes with a concave boundary polygon**: the ear near-arc
   is not monotonically ordered in polar angle around the flange centre, so
   consecutive quads overlap and the volume is wrong (+5–17%).

d) **Triangulating the plate top face with holes**:
   - Ear clipping with hole bridging: the clip got stuck / produced
     incomplete triangulations (duplicate bridge vertices).
   - Bowyer–Watson Delaunay over boundary points then filtering by centroid:
     produced extra/degenerate triangles and open edges (278–360 open edges).
   Both were abandoned to keep the release stable.

## 6. The core difficulty

The housing is essentially a **flat plate with through-holes plus raised
features (boss, bead)**. A single watertight shell requires either:

- a 2.5D height-field mesh over the footprint (with holes), or
- a proper constrained triangulation of the footprint (with holes), or
- some other constructive decomposition that still shares vertices/edges.

SketchUp's `AUTO_SOFTEN` only hides an edge if the two adjacent faces
**share** that edge and are nearly coplanar. Separate shells never share
edges, so every interface is drawn as a hard line (and coincident faces
z-fight).

## 7. Questions for Claude

1. Given the constraints (no booleans, pure Ruby mesh output, watertight,
   SketchUp display), what is the most robust way to generate this housing
   as **one continuous shell**?
2. Concretely: how would you mesh a "plate with 3 holes + a raised boss +
   a raised peripheral bead" as a single vertex-shared mesh? Please sketch
   the algorithm (data structures, how to handle the holes, how to keep the
   boss/bead transitions smooth and free of seams).
3. Is a constrained Delaunay triangulation (CDT) the right tool? If yes,
   what is a compact, dependency-free Ruby implementation strategy
   (or a simpler alternative that is robust enough)?
4. If a height-field is the answer, how do you sample it so the bolt holes
   and the boss circle are not stair-stepped, without a full CDT?
5. Any SketchUp-specific trick to make adjacent separate meshes look
   continuous (welding vertices, `soften`/`smooth` flags, materials,
   hiding internal faces) that does not require booleans?
6. If you think the right answer is "don't build one shell — build fewer,
   well-chosen shells with shared boundary loops", what decomposition would
   you choose for this exact shape?

## 8. Key parameters (for reasoning)

UCFL205: H=130, L=68, A=27, J=99, N=16, A1=13, A2=16, B=34.1, S=14.3,
bearing OD=52, C=17.
UCFL319: H=405, L=250, A=94, J=330, N=41, A1=40, A2=59, B=103, S=41,
bearing OD=200, C=50.

Bore radius used for the plate = bearing OD/2 + 0.8; boss bore =
bearing OD/2 + 0.2. The boss outer radius = L/2 − 0.2.

Thank you — any concrete algorithm or decomposition is welcome. I can supply
the current Ruby source if needed.
