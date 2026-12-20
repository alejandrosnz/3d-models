// Customizable Desk Hook for Backpacks - parametric
// License: CC BY-NC-SA 4.0 (https://creativecommons.org/licenses/by-nc-sa/4.0/)
//
// Clamps onto the edge of a table or desk and holds a backpack, bag or purse
// off the floor. The profile is drawn in the XY plane and extruded along Z
// (part_width). Print it lying on its side (profile flat on the bed) so the
// layers run parallel to the profile and do not split when the load pulls down.

/* [Main parameters] */
// Tabletop thickness PLUS at least 0.5 mm of extra tolerance, e.g. an 18 mm table needs 18.5 or more. This is the height of the slot (mm)
table_thickness = 9.5; // [5:0.1:60]
// Length of both arms, i.e. how far the clamp reaches over the tabletop (mm)
arm_length = 10; // [8:1:60]
// Horizontal distance between the hook and the upper arm: the space where the bag or strap hangs (mm)
hook_gap = 20; // [10:1:60]
// Tilt from vertical, shared by the hook and the front face of the upper arm. The hook leans outward and the arm face leans the opposite way (degrees)
tilt_angle = 20; // [0:1:35]
// Width of the part (extrusion width). It affects strength the most (mm)
part_width = 40; // [15:1:100]

/* [Arms] */
// Thickness of both arms, the one above the table and the one below it (mm)
arm_thickness = 5; // [3:0.5:15]

/* [Hook shape] */
// Height of the rear hook above the baseline (mm)
hook_height = 7; // [4:0.5:30]
// Thickness of the hook (mm)
hook_thickness = 3; // [2:0.5:10]
// Round the tip of the hook
hook_tip_rounded = true;

/* [Body shape] */
// Angle of the lower diagonal brace. Controls how far the body drops (degrees)
brace_angle = 130; // [110:1:160]
// Radius of the inner bends (hook base and arm base) (mm)
bend_radius = 2; // [0:0.5:6]

/* [Screw hole] */
// Add a hole in the lower arm for a screw that grips the plastic
add_screw_hole = true;
// Number of holes, spread evenly across the part width. Reduced automatically if they do not fit
screw_hole_count = 1; // [1:1:6]
// Hole diameter. For a tight fit in the plastic use about 0.2 to 0.3 mm less than the screw thread diameter (mm). Test print recommended
screw_hole_diameter = 3.8; // [2:0.1:8]
// Distance from the tip of the lower arm to the center of the hole (mm)
screw_hole_offset = 5; // [3:0.5:30]
// Chamfer on the outer face of the hole, the underside of the lower arm. 0 = none. The inner face always has 0.5 mm (mm)
screw_hole_chamfer = 0.5; // [0:0.1:2]

/* [Edges] */
// Chamfer / rounding of the outer edges. 0 = sharp edges, which also renders faster (mm)
chamfer = 0.8; // [0:0.1:2]

/* [Hidden] */
$fn = 48;
eps = 0.01;
hole_inner_chamfer = 0.5;

// ---------- Derived values ----------
t = tilt_angle;
b = brace_angle;
slot_h = table_thickness;
x_as = hook_gap + arm_thickness * tan(t);   // where the upper arm top edge starts
x_wall = x_as + arm_thickness;              // back wall of the slot
x_end = x_wall + arm_length;                // tip of both arms
y_bot = -(slot_h + arm_thickness);          // underside of the lower arm

// Hook geometry
n_out = [-cos(t), -sin(t)];                 // outward normal of the hook
A = [-hook_height * tan(t), hook_height];   // top of the inner hook face
O = A + hook_thickness * n_out;             // top of the outer hook face
s_brace = hook_thickness / (-cos(t + b));   // where the brace meets the hook
V = s_brace * [cos(b), -sin(b)];            // brace / hook corner

ch = max(0, min(chamfer,
        min(hook_thickness / 2 - 0.05,
        min(arm_thickness / 2 - 0.05, part_width / 2 - 0.05))));

assert(t + b > 90, "tilt_angle + brace_angle must be greater than 90");

// ---------- 2D profile ----------
module solid_profile() {
    polygon([
        [0, 0],
        [hook_gap, 0],
        [x_as, arm_thickness],
        [x_end, arm_thickness],
        [x_end, y_bot],
        [x_as, y_bot],
        V,
        O,
        A
    ]);
}

module rounded_profile() {
    union() {
        // fillet the inner (concave) bends
        if (bend_radius > 0)
            offset(r = -bend_radius) offset(delta = bend_radius) solid_profile();
        else
            solid_profile();
        // round hook tip
        if (hook_tip_rounded)
            translate((A + O) / 2) circle(d = hook_thickness);
    }
}

module profile2d() {
    difference() {
        rounded_profile();
        translate([x_wall, -slot_h]) square([arm_length + 1, slot_h]);
    }
}

// ---------- 3D ----------
module bicone(r) {
    union() {
        cylinder(h = r, r1 = r, r2 = 0, $fn = 16);
        mirror([0, 0, 1]) cylinder(h = r, r1 = r, r2 = 0, $fn = 16);
    }
}

module body() {
    if (ch > 0) {
        minkowski() {
            translate([0, 0, ch])
                linear_extrude(part_width - 2 * ch)
                    offset(delta = -ch) profile2d();
            bicone(ch);
        }
    } else {
        linear_extrude(part_width) profile2d();
    }
}

module one_hole(x_h, z_h, hd, c_out, c_in) {
    y_top = y_bot + arm_thickness;

    // through hole
    translate([x_h, y_bot - eps, z_h])
        rotate([-90, 0, 0])
            cylinder(d = hd, h = arm_thickness + 2 * eps);

    // outer chamfer (underside)
    if (c_out > 0)
        translate([x_h, y_bot - eps, z_h])
            rotate([-90, 0, 0])
                cylinder(d1 = hd + 2 * (c_out + eps), d2 = hd, h = c_out + eps);

    // inner chamfer (slot side), always 0.5 mm
    translate([x_h, y_top + eps, z_h])
        rotate([90, 0, 0])
            cylinder(d1 = hd + 2 * (c_in + eps), d2 = hd, h = c_in + eps);
}

module screw_hole() {
    hd = screw_hole_diameter;
    c_out = max(0, min(screw_hole_chamfer, arm_thickness - hole_inner_chamfer - 1));
    c_in = hole_inner_chamfer;
    r_outer = hd / 2 + max(c_out, c_in);
    // keep the holes inside the lower arm, clear of the slot wall and the tip
    off = max(min(screw_hole_offset, arm_length - r_outer - 0.5), r_outer + 1);
    x_h = x_end - off;
    // holes sit at the center of equal slices of the width; keep at least 4 mm between them
    n = max(1, min(screw_hole_count, floor(part_width / (2 * r_outer + 4))));
    for (i = [0 : n - 1])
        one_hole(x_h, part_width * (i + 0.5) / n, hd, c_out, c_in);
}

difference() {
    body();
    if (add_screw_hole) screw_hole();
}
