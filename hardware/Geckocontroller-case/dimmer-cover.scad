// Geckocontroller Rev 2.1 - insulation cover for the dimmer / zero-cross section
//
// All coordinates are KiCad board coordinates in mm (x right, y down) and are
// taken from Geckocontroller.kicad_pcb (footprint courtyards, 3D model bodies,
// the five 2mm cover mounting holes). Z = 0 is the top surface of the PCB.
//
// mode = "print": upside down, roof on the bed, ready for slicing
// mode = "fit":   in mounting position, for checking against the board STL

mode = "print";            // "print" | "fit"

/* [Shell] */
wall      = 1.6;           // wall thickness
roof      = 1.6;           // roof thickness
h_in      = 5.0;           // inner height above the PCB (tallest part inside: R80, 3.6mm)
clr       = 0.5;           // default lateral clearance around parts
clr_z     = 0.5;           // vertical clearance above parts passing under a wall

/* [Fixing] */
fixing    = "pin";         // "pin": pegs into the 2mm holes, "screw": pilot holes for M2 self-tapping screws from below
pin_d     = 1.85;          // peg diameter (PCB hole is 2.0)
pin_len   = 1.6 + 1.0;     // PCB thickness + protrusion below the board
boss_d    = 4.0;           // column diameter at each mounting hole
pilot_d   = 1.6;           // pilot hole for "screw" fixing

/* [Board edge clip] */
board_t    = 1.6;          // PCB thickness
board_edge = 142.0;        // right board edge (Edge.Cuts)
edge_gap   = 0.1;          // gap between board edge and the inner face of the right wall
clip_y     = 79.9;         // clip centre (board y), between the two right mounting holes
clip_w     = 8.0;          // clip tongue width
slit       = 0.6;          // slits on both sides of the tongue, let it flex
lip_depth  = 0.8;          // how far the lip reaches under the board
lip_h      = 1.2;          // lip height
lip_gap    = 0.1;          // play between lip and PCB bottom

/* [Marking] */
label       = "! 230V~ !";
label_size  = 5;
label_depth = 0.4;

$fn = 48;

// ---------------------------------------------------------------- data ----
holes = [ [112.6, 60.0], [140.0, 71.25], [140.0, 88.5], [122.0, 88.5], [100.5, 86.5] ];
    
wall_x = board_edge + edge_gap;        // inner face of the right wall
right  = wall_x + wall;                // outer face of the right wall

// outer outline of the cover (board coordinates, clockwise in KiCad view)
outline = [
    [100.8,  58.7],   // top left, left wall sits over the isolation slot at x=101.58
    [120.3,  58.7],   // left of J81
    [120.3,  69.1],   // below J81
    [right,  69.1],
    [right,  91.3],   // just above J91 (courtyard y=91.43)
    [119.5,  91.3],
    [119.5,  88.0],   // above relay K91
    [100.8,  88.0]
];

// parts that pass under a wall or through the roof: [x0, y0, x1, y1, height, clearance]
parts_through = [
    [ 96.83, 62.33, 106.14, 71.59,  3.68, clr],   // U81 6N139
    [ 96.84, 77.09, 106.16, 84.14,  3.68, clr],   // U82 FOD4208
    [125.00, 85.00, 138.00, 90.00, 10.00, 0.3],   // C80 X2 capacitor, through the roof; leaves a 1.0mm wall towards J91
];

// neighbouring parts the cover must not touch: [x0, y0, x1, y1, clearance]
keepouts = [
    [120.64, 58.43, 140.36,  68.57, 0.3],   // J81 WAGO 2604 (courtyard)
    [120.64, 91.43, 140.36, 101.57, 0.0],   // J91 WAGO 2604 (courtyard)
    [ 89.96, 88.48, 118.96, 101.18, 0.3],   // K91 relay body
    [ 71.15, 32.55, 117.35,  58.45, 0.3],   // IRM-05-12 power supply (courtyard)
];

// boss parts that would stick out past a wall are trimmed flush: [x0, y0, x1, y1]
boss_trim = [
    [ 90.0, 88.0, 110.0, 100.0],            // bottom left boss, flush with the bottom wall
];

// ------------------------------------------------------------- helpers ----
function P(p) = [p[0], -p[1]];                 // board (y down) -> OpenSCAD (y up)
H = h_in + roof;
big = 50;
z_bot = -(board_t + lip_gap + lip_h);          // lowest point of the clip

module box(b, z0, z1, grow = 0) {
    translate([b[0] - grow, -b[3] - grow, z0])
        cube([b[2] - b[0] + 2 * grow, b[3] - b[1] + 2 * grow, z1 - z0]);
}

module footprint2d() { polygon([for (p = outline) P(p)]); }

module shell() {
    difference() {
        linear_extrude(H) footprint2d();
        translate([0, 0, -0.01]) linear_extrude(h_in + 0.01) offset(delta = -wall) footprint2d();
    }
}

module bosses() {
    difference() {
        for (h = holes) {
            translate(concat(P(h), 0)) cylinder(d = boss_d, h = H);
            // bosses next to the right wall get a web over to it
            if (wall_x - h[0] < boss_d)
                box([h[0], h[1] - boss_d / 2, wall_x + 0.01, h[1] + boss_d / 2], 0, H);
        }
        for (t = boss_trim) box(t, -1, H + 1);
    }
}

module pins() {
    if (fixing == "pin")
        for (h = holes) translate(concat(P(h), -pin_len)) cylinder(d = pin_d, h = pin_len + 0.01);
}

module pin_tips() {
    // cone-shaped tips so the pegs find the holes
    if (fixing == "pin")
        for (h = holes) translate(concat(P(h), -pin_len - 0.01))
            difference() {
                cylinder(d = pin_d + 1, h = 0.4);
                cylinder(d1 = pin_d - 0.6, d2 = pin_d + 0.2, h = 0.41);
            }
}

module pilots() {
    if (fixing == "screw")
        for (h = holes) translate(concat(P(h), -0.01)) cylinder(d = pilot_d, h = H - 1.0);
}

// right wall: continues down along the board edge, with a snap clip hooking under the board
module edge_skirt() {
    y0 = outline[3][1]; y1 = outline[4][1];
    // skirt covering the board edge
    box([wall_x, y0, right, y1], -board_t, 0.01);
    // clip tongue below the skirt
    box([wall_x, clip_y - clip_w / 2, right, clip_y + clip_w / 2], z_bot, -board_t + 0.01);
    // lip: flat top under the PCB, ramp below so it snaps over the edge
    translate([0, -(clip_y + clip_w / 2), 0]) rotate([-90, 0, 0])
        linear_extrude(clip_w) polygon([
            [wall_x + 0.01,         board_t + lip_gap],
            [wall_x - lip_depth,    board_t + lip_gap],
            [wall_x - lip_depth,    board_t + lip_gap + 0.3],
            [wall_x + 0.01,        -z_bot]
        ]);
}

module clip_slits() {
    for (s = [-1, 1])
        translate([wall_x - lip_depth - 0.01, -(clip_y + s * (clip_w / 2 + slit / 2)) - slit / 2, z_bot - 0.01])
            cube([right - wall_x + lip_depth + 0.02, slit, h_in - z_bot + 0.01]);
}

module cutouts() {
    for (p = parts_through) box(p, -1, p[4] + clr_z > h_in ? H + 1 : p[4] + clr_z, p[5]);
    for (k = keepouts) box(k, -big, big, k[4]);
}

module marking() {
    translate(concat(P([120.0, 77.0]), H - label_depth))
        linear_extrude(label_depth + 0.01)
            text(label, size = label_size, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
}

module cover() {
    difference() {
        union() { shell(); bosses(); pins(); edge_skirt(); }
        cutouts();
        clip_slits();
        pilots();
        marking();
        pin_tips();
    }
}

if (mode == "print") rotate([180, 0, 0]) translate([0, 0, -H]) cover();
else cover();
