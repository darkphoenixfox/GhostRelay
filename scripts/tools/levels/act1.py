"""Act I, the Lazaret (D-290): Orison's sealed quarantine lab, four levels underground.

The chain: armor (code 2142) -> hall -> office keycard -> Lab Storage, decontamination
and the data core -> the B4 corridor -> three power cores (medbay cabinet 0417, kitchen,
morgue drawer 2) -> generator: power -> the stairwell lift restarts -> B3 research
-> the coolant levers (A down, B up, C down, from Observation) -> the tank hall: the
paired Relapses, and the Orison security card -> the security wing: the armory (3091,
from the dorms), the captain's safe (1206, from the research log) for the lift key
-> the checkpoint: the Alter Ego -> the lift lobby (lift key, and the data core)
-> the shaft: up to Lowtide.

Relay nodes: the tank in the start room (the game's first), the server room (B3) and
maintenance (B2). Shortcuts: the stairwell unbolts the hall's east door; maintenance
unbolts its hatch down to the stairwell.
"""
from kit import *
import layout
import map_act1 as PLAN

ACT = "I"
rooms = []


def R(id, title, **k):
    room = Room(id, ACT, title, **k)
    rooms.append(room)
    return room


# --- The rooms that exist (painted): only new doors, spawns, meshes and events -------
start = R("lz_tank_room", "Tank room", keep=True)
hall = R("lz_hall", "Hall", keep=True)
lab_storage = R("lz_decontamination", "Lab Storage", keep=True)
office = R("lz_office", "Office", keep=True)

# --- B4 ----------------------------------------------------------------------------
corridor = R("lz_corridor", "B4 east corridor", w=3.2, d=16, h=3.0, colors=LAZARET,
             purpose="The spine of B4. Every B4 room opens off it; Greys come back here once the power is on.",
             look="A long clinical corridor of the Lazaret, Orison's underground quarantine lab: white composite wall panels "
                  "streaked with grime and dried blood, a grey epoxy floor with yellow hazard lines along its edges, a "
                  "suspended ceiling with half its panels missing and cable bundles hanging through. Strip lights are dead "
                  "except the red emergency lamps every few metres. Late 22nd century, cyberpunk, abandoned for weeks.")
medbay = R("lz_medbay", "Medbay", w=7, d=6, colors=LAZARET,
           purpose="Healing and the first code puzzle: the drug cabinet (0417) holds a fuse.",
           look="The Lazaret's medical bay: three hospital beds with torn privacy curtains on ceiling rails, a nurse's "
                "station, a glass-fronted drug cabinet with a keypad on the far wall, IV stands, scattered dressings and "
                "dark stains. Cold white light from one working ceiling panel, the rest flickers.")
cafeteria = R("lz_cafeteria", "Cafeteria", w=9, d=8, colors=LAZARET,
              purpose="A combat room with the first half of the cabinet clue (Ines's birthday card, 17 April).",
              look="The staff cafeteria: long tables with bolted stools, trays and food left to rot, a serving counter "
                   "with sneeze glass along the north wall, a dead vending machine, a noticeboard with pinned cards and "
                   "flyers. Warm yellow light, half the tubes out; chairs knocked over, a barricade of tables that failed.")
kitchen = R("lz_kitchen", "Kitchen", w=6, d=6, colors=LAZ_DARK,
            purpose="A short fight with a Grey brute guarding the second fuse.",
            look="The cafeteria's kitchen: stainless steel prep counters, a range of industrial hobs, an extractor hood, "
                 "a walk-in freezer door on the east wall standing ajar with frost on its seal, pans on the floor. Dim, "
                 "one fluorescent tube buzzing over the counters, the freezer's pale blue light spilling out.")
morgue = R("lz_morgue", "Morgue", w=6, d=8, colors=LAZ_DARK,
           purpose="The third core in drawer 2 (the clipboard says so); drawer 3 holds a Grey.",
           look="The Lazaret morgue: a wall of eight square steel body drawers on the west wall, two steel autopsy "
                "tables with drains, a hanging scale, a clipboard on a hook, tiled walls in pale green. Very cold, "
                "breath-fog light: one surgical lamp over the tables, the rest dark.")
stairwell = R("lz_stairwell", "B4 stairwell", w=8, d=8, h=6.0, colors=LAZARET,
              purpose="The B4 lift to B3 needs power. The stairs have collapsed.",
              look="A tall concrete stairwell two storeys high: flights of steel stairs with yellow-striped nosings zigzag "
                   "up the north and west walls to a landing; a red security shutter blocks the top flight. Exposed "
                   "conduit, level markers painted on the concrete (B4, B3), a fire hose cabinet. Red emergency light "
                   "from below; when the power returns, white light from the landing.")
generator = R("lz_generator", "Generator room", w=7, d=9, h=4.0, colors=LAZ_DARK,
              purpose="The power array: three cores bring the power back, restart the stairwell lift and wake the corridor.",
              look="An industrial plant room: two big cylindrical backup generators in yellow-and-black housings, a "
                   "steel catwalk along the east wall, thick cable trays overhead, a power core array behind the column, warning "
                   "signage, an oil-stained floor with drain grates. Dark except a few red lamps; when powered, the "
                   "generators' status lights glow green and work lights come on.")

# --- B3 ----------------------------------------------------------------------------
research = R("lz_research", "B3 research lab", w=10, d=8, h=3.2, colors=LAZARET,
             purpose="The B3 hub. The coolant levers open the tank hall; the terminal log gives the date the lab was sealed (12 June).",
             look="Project Tenant's research floor: rows of lab benches with fume hoods, centrifuges and smashed "
                  "monitors, specimen fridges with cracked doors, a wall of three heavy coolant levers by the north door, "
                  "a terminal still lit. Clean white light from long ceiling panels, a few flickering; papers everywhere.")
observation = R("lz_observation", "Observation room", w=6, d=4, colors=LAZ_DARK,
                purpose="The lever settings, and the first look at the tank hall below through the glass.",
                look="A narrow observation room: a long sloped window filling the north wall, looking down into the tank "
                     "hall (rows of tall glass vats lit sickly green); a control desk under the window with a coolant "
                     "diagram pinned up, two office chairs. Dark room, lit by the green glow through the glass.")
tank_hall = R("lz_tank_hall", "Tank hall", w=10, d=12, h=5.0, colors=LAZ_DARK,
              purpose="Story beat: the earlier Tenant bodies. Two Relapses; the Orison security card.",
              look="Two banks of live glass vats sit on steel plinths. Feed pipes disappear into the ceiling. "
                   "The middle vats hold two Relapses. Keep both landing spots clear.")
server = R("lz_server", "Server room", w=7, d=7, colors=LAZ_DARK,
           purpose="A relay node (save). A log on what the training terminal sends up the relay.",
           look="A server room: racks of blinking servers in two rows, a raised floor with perforated tiles, cold air "
                "fog, a relay node standing in a cage of cables against the east wall glowing soft cyan. Blue status "
                "lights; the calmest room in the Lazaret.")
dorms = R("lz_dorms", "Staff dorms", w=8, d=10, colors=LAZARET,
          purpose="Supplies, the armory code (3091) and the first hint of who Noor was.",
          look="Staff dormitory: double bunks along both long walls, personal lockers between them, clothes and "
               "photos left behind, a small table with a kettle, curtains made from sheets. Warm, low light from bunk "
               "lamps, most of the room in shadow.")

# --- B2 ----------------------------------------------------------------------------
security = R("lz_security", "Security wing", w=8, d=7, colors=LAZARET,
             purpose="The armory (3091) and the captain's safe (1206) with the lift key.",
             look="The security office: a bank of CCTV monitors on the north wall showing static and empty corridors, a "
                  "long desk with a console, the captain's wall safe with a keypad, a holding cell with bars in the "
                  "corner, an Orison logo on the wall. Harsh white light, some monitors casting blue.")
armory = R("lz_armory", "Armory", w=5, d=6, colors=LAZ_DARK,
           purpose="A reward room: ammunition and healing.",
           look="A small armory: steel gun racks (mostly empty), ammunition crates, a workbench with a vice, body armour "
                "hanging on hooks. One caged ceiling lamp.")
maintenance = R("lz_maintenance", "Maintenance passage", w=4, d=12, colors=LAZ_DARK,
                purpose="A relay node before the checkpoint, and a hatch down to the stairwell (a shortcut).",
                look="A narrow maintenance passage: pipes and ducts along both walls, steam from a cracked joint, grated "
                     "floor over a sump, tool lockers, a floor hatch with a ladder down at the south end. A relay node in "
                     "an alcove glowing cyan. Amber work lights.")
checkpoint = R("lz_checkpoint", "Orison checkpoint", w=10, d=10, h=3.5, colors=LAZARET,
               purpose="The act's boss fight: the first Hollow, with two Grey guards.",
               look="Orison's checkpoint between the lab and the lift: sandbags flanking the lift lobby console on the "
                    "north side, a guard booth with bulletproof glass, burned bodies, scorch marks, spent casings, an "
                    "Orison banner. Floodlights on stands throw harsh white light and long shadows.")
lift_lobby = R("lz_lift_lobby", "Lift lobby", w=8, d=6, colors=LAZARET,
               purpose="Biobank evacuation mode requires the sealed data core and the lift key.",
               look="The service lift lobby: a pair of heavy lift doors on the north wall with a key switch, Orison's "
                    "sealing order stencilled across them, benches, a dead plant, an evacuation map. Cold light.")
exit_shaft = R("lz_exit_shaft", "Lift shaft", w=4, d=4, colors=LAZ_DARK,
               purpose="The end of the act: the lift climbs to Lowtide.",
               look="Inside a service lift car: scratched steel walls, a control panel, a grille ceiling with the shaft "
                    "above, a single caged light.")

# --- The plan's new spaces (D-299): corridors and the rooms they lead to -------------
north_b4 = R("lz_north_b4", "B4 north corridor", w=20.6, d=3.2, colors=LAZARET,
             purpose="Joins the west corridor, the stairwell, the east service corridor and the pharmacy store.",
             look="A long low service corridor: scuffed linoleum, conduit along the ceiling, fire doors, red emergency light.")
east_b4 = R("lz_east_b4", "B4 east service corridor", w=3.2, d=24.7, colors=LAZ_DARK,
            purpose="The back way: the generator room, and the service bay behind the hall.",
            look="A narrow service corridor of bare concrete and pipe runs, cable trays overhead, puddles under dripping joints.")
service = R("lz_service", "Service bay", w=5.7, d=9.5, colors=LAZ_DARK,
            purpose="Behind the hall: its fire door to the hall is bolted on this side (a shortcut back to the start).",
            look="A cramped service bay: tool racks, a parked electric cart, coolant pipes running east into the pump room.")
pharmacy = R("lz_pharmacy", "Pharmacy store", w=7.2, d=7.8, colors=LAZARET,
             purpose="Locked from the corridor, bolted on this side; reached first by the hatch down from maintenance on B3 (a shortcut).",
             look="A pharmacy store room: floor-to-ceiling steel shelving of boxed medicine, a dispensing hatch, a ladder up to a ceiling hatch.")
north_b3 = R("lz_north_b3", "B3 north corridor", w=16.0, d=3.2, colors=LAZARET,
             purpose="The B3 lift landing: the observation room, the west corridor, maintenance and the checkpoint.",
             look="A clean research corridor gone dark: white panels, glass doors with frosted labels, a security camera hanging by its cable.")
west_b3 = R("lz_west_b3", "B3 west corridor", w=3.2, d=16.8, colors=LAZARET,
            purpose="The research lab, the staff dorms and the server room open off it.",
            look="A research corridor: white wall panels, handrails, a burst ceiling panel trailing insulation.")
east_b3 = R("lz_east_b3", "B3 east corridor", w=3.2, d=34.2, colors=LAZ_DARK,
            purpose="The long security corridor: maintenance, the security wing (Orison card) and the checkpoint.",
            look="A long security corridor: grey panels, card-reader doors, a scorched barricade of desks halfway down.")

nb = north_b4
nb.prop("conduit", 0, -1.4, 20.0, 0.12, 0.12, RUST, y=2.6, block=False, desc="conduit along the north wall near the ceiling")
nb.prop("trolley", 4.5, 1.0, 1.0, 0.6, 1.0, STEEL, desc="an abandoned laundry trolley")
nb.light(-6, 0, EMERGENCY, power=120, energy=0.8, range_=6)
nb.light(5, 0, EMERGENCY, power=120, energy=0.8, range_=6)
nb.enemy("zombie", 2.0, 0.3, yaw=-90, patrol=[[-6.0, 0.3], [7.0, 0.3]])
nb.physics("box_1", "cardboard_box", 7.5, -0.9, yaw=20)
eb = east_b4
eb.prop("pipes", 1.4, 0, 0.3, 24.0, 0.3, RUST, y=2.3, block=False, desc="pipe runs along the east wall")
eb.prop("puddle", 0, 3.0, 1.4, 2.0, 0.01, DARK, block=False, desc="a puddle under a dripping joint")
eb.light(0, -8, EMERGENCY, power=110, energy=0.7, range_=6)
eb.light(0, 6, EMERGENCY, power=110, energy=0.7, range_=6)
eb.enemy("grey_runner", 0.0, -4.0, yaw=180, respawn=1, body="decontamination_worker")
eb.physics("bucket_1", "bucket", -1.1, 3.4)
sb = service
sb.prop("racks", 2.4, -2.0, 0.6, 3.0, 2.0, STEEL, desc="tool racks against the east wall")
sb.prop("cart", -0.6, 1.8, 1.4, 2.4, 1.2, AMBER, desc="a parked electric service cart")
sb.light(0, 0, AMBER, power=150, energy=0.7)
sb.item("magazine", 2.3, -1.2, y=1.0, yaw=30)
sb.enemy("zombie", 1.0, -3.0, yaw=180, id="sb_down", down=True, wake_sees=True, body="decontamination_worker")
ph = pharmacy
for i, z in enumerate((-0.4, 2.0)):
    ph.prop(f"shelf_{i}", 0.6, z, 4.4, 0.6, 1.7, STEEL, desc="steel shelving of boxed medicine, half of it ransacked")
ph.prop("ladder", -2.8, -3.6, 0.6, 0.1, 3.0, STEEL, block=False, desc="a steel ladder up to the ceiling hatch")
ph.light(0, -2.0, COLD, energy=0.8)
ph.item("blodex", 2.2, -2.6, yaw=40)
ph.item("blodex", -1.0, 2.9, yaw=-20)
ph.enemy("grey_runner", 1.1, 1.0, yaw=0, body="clinical_staff")
nc = north_b3
nc.prop("camera", -3.0, -1.4, 0.3, 0.3, 0.3, DARK, y=2.2, block=False, desc="a security camera hanging by its cable")
nc.light(-4, 0, COLD, power=140, energy=0.6)
nc.light(4, 0, COLD, power=140, energy=0.6)
nc.enemy("zombie", 3.0, 0.2, yaw=90, id="nb3_down", down=True, wake_sees=True, body="clinical_staff")
wc = west_b3
wc.prop("insulation", 0.4, 2.0, 1.4, 2.2, 0.5, [0.7, 0.62, 0.4], y=2.4, block=False, desc="a burst ceiling panel trailing yellow insulation")
wc.light(0, -5, COLD, power=130, energy=0.6, range_=6)
wc.light(0, 5, COLD, power=130, energy=0.6, range_=6)
wc.enemy("grey_runner", 0.0, -2.0, yaw=0, body="clinical_staff")
ec = east_b3
ec.prop("barricade", -0.6, 2.0, 1.8, 1.2, 1.0, WOOD, desc="a scorched barricade of office desks")
ec.light(0, -10, COLD, power=130, energy=0.6, range_=6)
ec.light(0, 4, COLD, power=130, energy=0.6, range_=6)
ec.prop("south_collapse", 0, 11.4525, 3.2, 11.305, 3, [0.27, 0.23, 0.21], block=True, desc="fallen concrete slabs and a buckled steel girder blocking the entire passage")
ec.enemy("grey_guard", 0.0, -6.0, yaw=180, patrol=[[0.0, -12.0], [0.0, -2.0]])
ec.enemy("zombie", -0.55, 4.35, yaw=180, body="decontamination_worker")

# --- B4 content ----------------------------------------------------------------------------
# Lab storage: the data core in its sealed case (story: the last clean biobank backup).
lab_storage.mesh("data_case", "data_case", 1.345, -6.6, y=1.28, yaw=-90, state="sealed")
lab_storage.on(when_mesh("data_case"), ask("The data core is locked in place. Scan your fingerprint to release it?"), state("data_case", "open"), sound("room/seal_hiss.mp3"),
               {"do": "offer", "item": "data_core"}, state("data_case", "empty"), cond=[mesh_is("data_case", "sealed")], name="The data core")
lab_storage.on(when_mesh("data_case"), {"do": "offer", "item": "data_core"}, state("data_case", "empty"), cond=[mesh_is("data_case", "open")])
lab_storage.on(when_mesh("data_case"), read("CONTAINER_EMPTY", note=False), cond=[mesh_is("data_case", "empty")])

c = corridor
c.prop("gurney", 0.8, 4.5, 0.7, 2.0, 0.9, STEEL, desc="an overturned hospital gurney against the east wall", rot=15)
c.prop("pipes_e", 1.5, 0, 0.12, 16, 0.12, RUST, y=2.6, block=False, desc="pipes along the east wall near the ceiling")
c.prop("pipes_w", -1.5, 0, 0.12, 16, 0.12, RUST, y=2.7, block=False, desc="pipes along the west wall near the ceiling")
c.prop("crates", -1.1, -3.0, 0.9, 1.2, 1.0, WOOD, desc="a failed barricade of supply crates against the west wall")
c.prop("cart", 1.0, -6.5, 0.6, 1.0, 1.0, WHITE, desc="a medicine trolley on its side")
c.prop("smear", 0.0, 1.0, 1.2, 3.0, 0.01, RED, block=False, desc="a long blood smear on the floor, dragged toward the medbay")
c.prop("sign_b4", 0.0, -7.9, 1.0, 0.04, 0.4, WHITE, y=2.2, block=False, desc="a sign over the north door: B4 STAIRS / B3 RESEARCH")
for i, z in enumerate((5.5, 0.0, -5.5)):
    c.light(0, z, EMERGENCY, power=120, energy=0.8, range_=6)
c.enemy("zombie", 0.4, 1.5, yaw=180, id="corr_down", down=True, wake_sees=True)
c.enemy("zombie", 0.0, -4.0, yaw=0, patrol=[[0.0, -6.5], [0.0, -1.0]], body="decontamination_worker")
c.enemy("grey_runner", 0.0, -6.5, yaw=180, id="corr_runner", off=True)
c.enemy("grey_runner", 0.5, 6.0, yaw=0, id="corr_runner2", off=True, body="clinical_staff")
c.on({"on": "enter_room"}, spawn_enemy("corr_runner"), spawn_enemy("corr_runner2"), cond=[var("power")], once=True,
     name="With the power on, more of them come")
c.see = {
    "a": "Looking north from the south end: the decontamination door behind the viewer, the overturned gurney and the blood smear, the cafeteria's double doors on the left.",
    "b": "The middle stretch: the medbay door on the right, the cafeteria doors on the left behind, the failed crate barricade ahead on the left.",
    "c": "The north end: the morgue's heavy steel door on the left, the medicine trolley, and the stairwell fire door ahead with the B4 sign over it.",
}

m = medbay
for i, x in enumerate((-2.2, 0.0, 2.2)):
    m.prop(f"bed_{i}", x, -1.6, 0.9, 2.0, 0.65, WHITE, desc="a hospital bed with stained sheets")
    m.prop(f"curtain_{i}", x - 0.6, -1.6, 0.04, 2.2, 1.9, [0.4, 0.6, 0.6], y=0.3, block=False, desc="a torn privacy curtain on a ceiling rail")
m.prop("station", 1.8, 1.8, 2.2, 0.8, 1.05, WHITE, desc="the nurse's station counter with a dead monitor")
m.prop("drug_cabinet", 3.2, -0.2, 0.4, 1.4, 1.9, GLASS, glass=True, desc="a glass-fronted drug cabinet with a keypad lock, shelves of vials inside")
m.prop("note_board", -3.45, 1.2, 0.04, 1.0, 0.7, WHITE, y=1.2, block=False, desc="a cork board with rota sheets and a handwritten note")
m.light(0, -1.0, COLD, energy=0.9)
m.light(2.0, 2.0, COLD, power=150, energy=0.5)
m.item("blodex", 1.4, 1.9, y=1.05, yaw=30)
m.enemy("zombie", 2.2, -1.6, yaw=-90, id="med_bed", down=True, body="clinical_staff")
m.area("cabinet", 1.5, -2.5, 3.5, 2.0)
m.on({"on": "enter_area", "area": "cabinet"}, wake("med_bed"), once=True)
m.panels["drug_cabinet"] = {"type": "keypad", "code": "0417"}
m.on(when_prop("drug_cabinet"), {"do": "panel", "panel": "drug_cabinet"}, cond=[var("med_open", neg=True)])
m.on({"on": "panel_solved", "panel": "drug_cabinet"}, setv("med_open"), {"do": "offer", "item": "fuse"}, setv("med_fuse"))
m.on(when_prop("drug_cabinet"), {"do": "offer", "item": "fuse"}, setv("med_fuse"), cond=[var("med_open"), var("med_fuse", neg=True)])
m.on(when_prop("drug_cabinet"), read("Painkillers, all out of date. Nothing else I can use.", note=False), cond=[var("med_fuse")])
note(m, "note_board", "A note in neat handwriting is pinned over the rota:\n\n_\"Whoever keeps borrowing the spare power core for the sterilizer: it's in the drug cabinet now. The code is my birthday, month first. Sorry, no cake. - I.O.\"_", preview="sticky")
m.see = {"a": "The whole medbay from the door's corner: three beds with torn curtains, the nurse's station on the right, the glass drug cabinet glowing faintly on the far right wall, the cork board on the left wall."}

cf = cafeteria
for i, (x, z) in enumerate(((-2.5, -0.5), (0.5, -0.5), (-2.5, 2.2), (0.5, 2.2))):
    cf.prop(f"table_{i}", x, z, 2.2, 0.9, 0.75, WHITE, desc="a long cafeteria table with trays of rotten food")
cf.prop("counter", -1.0, -3.4, 5.0, 0.8, 1.0, STEEL, desc="the serving counter with sneeze glass, empty food wells")
cf.prop("vending", 3.9, -1.5, 0.9, 0.7, 2.0, DARK, desc="a dead vending machine, its glass cracked")
cf.prop("noticeboard", -4.45, 0.5, 0.04, 1.4, 0.9, WOOD, y=1.1, block=False, desc="a noticeboard: flyers, a rota and a birthday card")
cf.prop("barricade", 2.8, 2.6, 1.6, 1.2, 0.9, WHITE, rot=30, desc="tables stacked as a failed barricade")
cf.light(-1.5, 0, WARM, energy=0.9)
cf.light(2.5, -1.0, WARM, power=150, energy=0.5)
cf.enemy("zombie", 0.5, 1.4, yaw=180, id="caf_sit", down=True, wake_sees=True)
cf.enemy("zombie", -3.0, -2.2, yaw=90, patrol=[[-3.5, -2.3], [2.5, -2.3]], body="decontamination_worker")
cf.enemy("grey_runner", 3.0, 0.8, yaw=-90, respawn=1, body="clinical_staff")
cf.item("magazine", 0.6, -0.5, y=0.75, yaw=20)
note(cf, "noticeboard", "Among the flyers there's a birthday card, signed by half the ward:\n\n_\"Happy birthday Ines! 17 April. From all of us on B4. Don't let the Patron's people catch you with cake in the lab.\"_", preview="card")
cf.see = {
    "a": "From the corner by the corridor doors (east), looking across the tables to the serving counter and the kitchen door behind it on the north wall; the noticeboard far left.",
    "b": "From the north-west by the counter, looking back over the tables to the corridor double doors, the stacked-table barricade and the dead vending machine.",
}
cf.cams = None

k = kitchen
k.prop("prep_1", -1.6, 0.0, 0.9, 3.0, 0.92, STEEL, desc="a stainless steel prep counter")
k.prop("hobs", 0.3, -2.55, 3.2, 0.8, 0.92, DARK, desc="an industrial range of hobs under an extractor hood")
k.prop("hood", 0.3, -2.55, 3.2, 0.9, 0.6, STEEL, y=2.1, block=False, desc="the extractor hood")
k.prop("freezer", 2.6, -1.2, 0.8, 2.2, 2.3, [0.7, 0.8, 0.85], desc="the walk-in freezer's door standing ajar, frost on its seal, pale blue light inside")
k.light(-0.5, 0, COLD, power=180, energy=0.7)
k.light(2.2, -1.2, [0.6, 0.8, 1.0], power=60, energy=0.35, y=1.5)
k.item("fuse", 1.9, 1.2, yaw=40)
k.item("blodex", -1.6, 1.0, y=0.92, yaw=-10)
k.enemy("grey_brute", 1.0, 0.8, yaw=180, id="cook", body="decontamination_worker")
k.on({"on": "enemy_dead", "enemy": "cook"}, msg("A cook's apron, stretched over grey wire. Whoever it was is gone."), once=True)
k.see = {"a": "From above the door, the kitchen: the prep counter on the left, the range and hood on the far wall, the walk-in freezer door ajar on the right spilling cold blue light."}

mg = morgue
for i in range(8):
    zz = -2.8 + (i % 4) * 1.15
    yy = 0.2 if i < 4 else 1.2
    mg.prop(f"drawer_{i + 1}", -2.85, zz, 0.3, 0.9, 0.85, STEEL, y=yy, block=(i < 4), desc=f"body drawer {i + 1}, a square steel door with a handle and a name slot")
mg.prop("table_1", 0.4, -1.5, 0.9, 2.0, 0.9, STEEL, desc="a steel autopsy table with a drain")
mg.prop("table_2", 0.4, 1.5, 0.9, 2.0, 0.9, STEEL, desc="a second autopsy table, a sheet over a shape")
mg.prop("clipboard", 2.95, -1.0, 0.04, 0.35, 0.45, WHITE, y=1.3, block=False, desc="a clipboard hanging on a hook")
mg.light(0.4, 0, [0.85, 1.0, 0.95], power=200, energy=1.0)
mg.enemy("zombie", -2.0, -1.65, yaw=90, id="drawer_grey", off=True, body="clinical_staff")
note(mg, "clipboard", "The mortuary log. The last entry is in a guard's block capitals:\n\n_\"DRAWER 2: SGT PELL'S EFFECTS. HIS TOOLS AND THE POWER CORE HE HAD ON HIM. DRAWER 3: DO NOT OPEN. IT WAS STILL MOVING.\"_", preview="clipboard")
mg.on(when_prop("drawer_2"), {"do": "offer", "item": "fuse"}, setv("morgue_fuse"), cond=[var("morgue_fuse", neg=True)])
mg.on(when_prop("drawer_2"), msg("Sergeant Pell's effects. Nothing else of use."), cond=[var("morgue_fuse")])
mg.on(when_prop("drawer_3"), msg("Something inside slams against the door. It bursts open!"), spawn_enemy("drawer_grey"), setv("drawer3"), cond=[var("drawer3", neg=True)])
mg.on(when_prop("drawer_3"), msg("Empty now."), cond=[var("drawer3")])
for i in (1, 4):   # only the lower row answers: a drawer above another can't be told apart from it (D-305)
    mg.on(when_prop(f"drawer_{i}"), msg("A body under a sheet. A lab coat folded at its feet."))
mg.see = {
    "a": "From the south-east corner: the wall of eight body drawers in two rows on the left, the two autopsy tables under the surgical lamp, the clipboard on the right wall.",
    "b": "From the north-east corner looking back: the drawers on the right, the sheet-covered table, the steel door to the corridor.",
}
mg.cams = None

st = stairwell
st.prop("flight_1", -3.0, 1.0, 1.6, 4.5, 2.6, STEEL, shape="wedge", rot=180, desc="the first flight of steel stairs up the west wall")
st.prop("landing", -2.0, -3.1, 3.6, 1.6, 0.2, STEEL, y=2.8, block=False, desc="the mid landing high on the north-west corner")
st.prop("landing_post", -2.0, -3.1, 3.6, 1.6, 2.8, CONCRETE, desc="the concrete under the landing")
st.prop("flight_2", 1.5, -3.1, 3.6, 1.6, 2.8, STEEL, y=2.8, shape="wedge", rot=-90, block=False, desc="the second flight up along the north wall to B3")
st.prop("shutter", 2.0, -3.95, 1.4, 0.06, 2.4, RED, y=3.2, block=False, desc="a red security shutter rolled down over the top of the stairs")
st.prop("hose", 3.9, 1.5, 0.15, 0.8, 1.0, RED, y=0.9, block=False, desc="a fire hose cabinet")
st.prop("mark_b4", -3.95, 2.5, 0.02, 1.0, 0.6, WHITE, y=1.5, block=False, desc="B4 painted large on the concrete")
st.light(0, 2.0, EMERGENCY, power=200, energy=0.9)
st.light(-2.0, -3.0, COLD, power=200, energy=0.6, y=5.5)
st.enemy("zombie", 0.5, -1.5, yaw=180)
st.on(when_door("to_lz_north_b3"), msg("The stairs have collapsed. The lift to B3 has no power."), stop(), cond=[var("power", neg=True)])
st.on({"on": "enter_room"}, backdrop("powered"), cond=[var("power")], name="With the power on, the stairwell is lit")
st.see = {"a": "The whole stairwell from the south-east, high up: the stairs climbing the west wall to the landing, the second flight along the north wall to the red shutter, the fire doors to the corridor (south) and the hall (west), the plant room door (east). Two painted variants: no power (red emergency light only) and powered (backdrop set 'powered', white light from the landing, the lift online)."}

g = generator
g.prop("gen_1", -1.5, -1.5, 2.2, 2.2, 2.4, AMBER, shape="cylinder", desc="a backup generator in a yellow-and-black housing")
g.prop("gen_2", -1.5, 2.2, 2.2, 2.2, 2.4, AMBER, shape="cylinder", desc="a second backup generator")
g.prop("catwalk", 2.9, 0, 1.2, 9.0, 0.1, STEEL, y=2.2, block=False, desc="a steel catwalk along the east wall with a railing")
g.prop("trays", 0, 0, 7.0, 0.5, 0.2, DARK, y=3.4, block=False, desc="thick cable trays overhead")
g.prop("drain", 0.6, 0.5, 1.0, 1.0, 0.01, DARK, block=False, desc="a drain grate in an oil stain")
g.prop("array_column", -0.64, 0, 1.16, 1.16, 4, STEEL, block=True, desc="power array service column")
g.mesh("fuse_box", "fuse_box", -1.42, 0, yaw=-90, state="dead")
g.light(0, 0, EMERGENCY, power=180, energy=0.8, range_=8)
g.light(1.5, -3.5, AMBER, power=120, energy=0.6)
g.enemy("grey_guard", 1.6, 1.0, yaw=0, patrol=[[1.6, 3.5], [1.6, -3.0]], body="decontamination_worker")
g.item("magazine", 2.6, 3.8, yaw=70)
done = [state("fuse_box", "live"), setv("power"), unlock("to_lz_north_b3", "lz_stairwell"), unlock("to_lz_stairwell", "lz_north_b3"), {"do": "wait", "seconds": 0.25}, sound("room/generator_start.mp3"), backdrop("powered"),
        msg("The third core locks in. The generators roar to life. The stairwell lift is back online.")]
for count, stage in [(1, "one"), (2, "two")]:
    g.on({"on": "enter_room"}, state("fuse_box", stage), cond=[var("fuses", "==", count)])
g.on(when_mesh("fuse_box"), take("fuse"), addv("fuses"), state("fuse_box", "one"), msg("The core locks in. Two slots left."), stop(), cond=[has("fuse"), var("fuses", "==", 0)])
g.on(when_mesh("fuse_box"), take("fuse"), addv("fuses"), state("fuse_box", "two"), msg("The second core locks in. One slot left."), stop(), cond=[has("fuse"), var("fuses", "==", 1)])
g.on(when_mesh("fuse_box"), take("fuse"), addv("fuses"), *done, stop(), cond=[has("fuse"), var("fuses", "==", 2)])
g.on(when_mesh("fuse_box"), msg("The generators are running."), stop(), cond=[var("power")])
g.on(when_mesh("fuse_box"), msg("The array takes three power cores. I need to find more."), cond=[has("fuse", neg=True)])
g.on({"on": "enter_room"}, backdrop("powered"), cond=[var("power")])
g.see = {
    "a": "From the south end high on the catwalk side: the two big generators on the left, the power core array behind the column, cable trays overhead. Variant 'powered': status lights green, work lights on.",
    "b": "From the north end looking south: the power array behind the column, the generators on the right, the catwalk on the left, the door to the stairwell on the far west wall.",
}

# --- B3 content ----------------------------------------------------------------------------
rs = research
for i, (x, z) in enumerate(((-2.5, 0.5), (1.5, 0.5), (-2.5, 2.6), (1.5, 2.6))):
    rs.prop(f"bench_{i}", x, z, 2.6, 0.9, 0.92, WHITE, desc="a lab bench with centrifuges, racks of sample tubes and a smashed monitor")
rs.prop("hoods", -4.55, -2.0, 0.8, 2.6, 2.3, STEEL, desc="fume hoods along the west wall")
rs.prop("fridges", 4.6, 0.3, 0.7, 2.2, 2.0, WHITE, desc="specimen fridges with cracked glass doors")
rs.prop("terminal", -4.75, 2.4, 0.5, 1.0, 1.1, DARK, desc="a terminal on a stand, its screen still lit with a log")
rs.prop("terminal_screen", -4.6, 2.4, 0.06, 0.8, 0.5, SCREEN, y=1.1, emit=3, block=False, desc="the terminal's screen")
rs.prop("lever_plate", 0.5, -3.97, 2.0, 0.04, 1.2, STEEL, y=0.8, block=False, desc="a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge")
for i, x in enumerate((-0.2, 0.5, 1.2)):
    rs.mesh("lever_" + "abc"[i], "lever", x, -3.75, yaw=180, state="up")
rs.light(-2.0, 1.0, COLD)
rs.light(2.5, 1.0, COLD)
rs.enemy("termininja", -0.5, 1.6, yaw=90, patrol=[[-4.0, 1.6], [3.5, 1.6]])
rs.enemy("zombie", 3.0, -2.5, yaw=-90, id="rs_down", down=True, wake_sees=True, body="clinical_staff")
rs.enemy("grey_runner", -3.5, -1.5, yaw=90, body="decontamination_worker")
note(rs, "terminal", "The terminal shows the facility log:\n\n_\"12 June. Orison has sealed every exit from outside. The strike team welded the lift and left. They say Tenant must never wake. Half the staff have the grey in their blood already. If anyone reads this: they meant to bury us with it.\"_", preview="screen")
lever_set(rs, ["lever_a", "lever_b", "lever_c"], {"lever_a": "down", "lever_b": "up", "lever_c": "down"},
          [unlock("to_lz_tank_hall"), sound("room/coolant_vent.mp3"), msg("Coolant roars through the pipes. The pressure door to the vats unlocks.")], "coolant")
rs.on(when_door("to_lz_tank_hall"), msg("The pressure door is locked. I need the coolant bypass sequence from Observation."), stop(), cond=[door_locked("to_lz_tank_hall")])
rs.see = {
    "a": "From the south-east corner looking north-west: the lab benches, the fume hoods on the north wall, the lever plate by the pressure door (north wall, right of centre), the observation door (north wall, left), the terminal on the west wall.",
    "b": "From the north-west corner looking south-east: the benches, the specimen fridges on the east wall, the server door and the security door (east wall), the stairwell door (south wall, left).",
}

ob = observation
ob.prop("window", 0, -1.97, 5.6, 0.06, 1.6, GLASS, y=0.9, glass=True, block=False, desc="the long sloped observation window; beyond it, far below, the tank hall's green-lit vats")
ob.prop("desk", 0, -1.55, 5.0, 0.7, 0.9, DARK, desc="a control desk under the window")
ob.prop("diagram", -1.5, -1.5, 0.6, 0.02, 0.4, WHITE, y=0.9, block=False, desc="a coolant diagram on the desk")
ob.prop("log_pad", 1.8, -1.5, 0.3, 0.2, 0.03, SCREEN, y=0.9, emit=2, block=False, desc="a data pad glowing on the desk")
ob.light(0, -2.5, SICK, power=150, energy=0.8, y=0.5)
ob.item("blodex", 2.4, -1.5, y=0.9, yaw=60)
note(ob, "diagram", "A coolant diagram with a handwritten correction in red:\n\n_\"EMERGENCY BYPASS TO THE VATS: A DOWN, B UP, C DOWN. Anything else floods the hall.\"_", preview="diagram")
note(ob, "log_pad", "A research log:\n\n_\"Subject 3 rejected the mind as well. The body is perfect: immune, strong, fast. But the minds won't take. The Patron says the next one will be different, because the next one will be a volunteer. I asked who. Nobody would tell me.\"_", preview="screen")
ob.see = {"a": "From the door looking north: the long sloped window filling the wall with the tank hall's green-lit vats far below, the control desk with the diagram and a glowing pad, two office chairs."}

th = tank_hall
for row, x in enumerate((-2.8, 2.8)):
    for i, z in enumerate((-4.0, -1.0, 2.0)):
        th.prop(f"vat_{row}{i}_base", x, z, 1.6, 1.6, 0.4, STEEL, vessel=True, desc="steel plinth for a live containment vat")
th.prop("glass_floor", 0, -1.0, 3.0, 6.0, 0.01, GLASS, block=False, desc="broken glass and green fluid across the floor")
th.prop("feeds", 0, -1.0, 8.0, 0.4, 0.3, CABLE, y=4.5, block=False, desc="feed pipes and cables running up into the dark")
th.prop("obs_window", 0, 5.97, 5.6, 0.06, 1.5, GLASS, y=3.0, block=False, desc="the observation window high on the south wall")
th.light(-2.8, -1.0, SICK, power=250, energy=1.2, y=2.0)
th.light(2.8, -1.0, SICK, power=250, energy=1.2, y=2.0)
th.enemy("relapse", -1.08, 1.52, yaw=180, id="relapse_1", off=True, hp_scale=2)
th.enemy("relapse", 1.08, 1.52, yaw=180, id="relapse_2", off=True, hp_scale=2)
th.extra["containment"] = dict(subject="vat_01_base", enemy="relapse_1", state="hall_breach", timer="hall_release",
                               linked=[dict(subject="vat_11_base", enemy="relapse_2")])
sealed_vat = [var("hall_breach", value=0), var("met_relapse", value=0)]
for vat in ("vat_01_base", "vat_11_base"):
    th.on(when_prop(vat), setv("hall_breach"), cond=sealed_vat)
    th.on({"on": "hit", "what": "prop", "id": vat}, setv("hall_breach"), cond=sealed_vat)
th.on({"on": "enemy_dead", "enemy": ""}, msg("Under the grey wire, they both have your face."), setv("met_relapse"),
      cond=[{"is": "enemies", "op": "==", "value": 0}, var("hall_breach", value=2)], once=True)
th.on({"on": "pickup", "item": "orison_card"}, setv("hall_breach"), cond=sealed_vat)
th.on({"on": "var", "var": "hall_breach"}, {"do": "control", "on": False}, {"do": "camera", "cam": "breach"},
      {"do": "timer", "timer": "hall_release", "seconds": 2.4}, sound("room/containment.wav"),
      {"do": "wait", "seconds": 0.75}, {"do": "camera", "cam": "b"}, cond=[var("hall_breach")])
th.on({"on": "timer", "timer": "hall_release"}, setv("hall_breach", 2), spawn_enemy("relapse_1"), spawn_enemy("relapse_2"),
      {"do": "camera", "cam": ""}, {"do": "control", "on": True})
th.item("orison_card", 3.4, -4.8, yaw=30)
th.see = {
    "a": "From the south door, high: the two rows of vats receding into green darkness, the broken glass and fluid on the floor, the feed pipes above.",
    "b": "From the north end looking back south: the dead guard against the north wall in the foreground, the vats, the pressure door, and the observation window high on the south wall.",
}

sv = server
for i, x in enumerate((-2.0, -0.3)):
    sv.prop(f"rack_{i}", x, -1.9, 0.9, 2.8, 2.0, DARK, desc="a row of server racks running north-south, blinking blue status lights")
sv.prop("raised_floor", 0, 0, 7, 7, 0.01, [0.25, 0.27, 0.3], block=False, desc="perforated raised floor tiles, cold fog curling up")
sv.prop("relay_cage", 3.1, 0, 0.6, 2.2, 2.8, CABLE, block=False, desc="a cage of cables on the east wall around the relay node, glowing cyan")
sv.prop("log_terminal", -3.2, -3.0, 0.5, 0.6, 1.1, DARK, desc="a console terminal")
relay_node(sv, 2.5, 0.12, yaw=-90, tank=(2.6, -1.28, -90), chair=(2.48, 1.58))
sv.light(0, 0, NEON_CYAN, power=200, energy=0.8)
sv.light(2.6, 0, NEON_CYAN, power=120, energy=0.9, y=1.2)
note(sv, "log_terminal", "A system note on the console:\n\n_\"NEURAL TRAINING: all combat telemetry is mirrored to the relay in real time, as Mr Vey requested. Training data is not to be logged locally. Do not discuss this with the subject.\"_", preview="screen")
sv.see = {"a": "From the south-east corner, high: the two rows of server racks running away along the north-west, fog over the raised floor, the console terminal in the far corner, the door to the lab on the west wall, and close on the right, against the east wall, the relay node in its cage of cables, glowing cyan."}
sv.cams = [("a", [3.2, 2.75, 3.2], [-1.5, 0.6, -1.5], [[-3.5, 3.5], [3.5, 3.5], [3.5, -3.5], [-3.5, -3.5]])]

dm = dorms
for i, z in enumerate((-3.5, -1.0, 1.5)):
    dm.prop(f"bunk_w{i}", -3.4, z, 1.0, 2.0, 1.8, STEEL, desc="a steel double bunk with rumpled bedding")
    dm.prop(f"bunk_e{i}", 3.4, z - 1.0, 1.0, 2.0, 1.8, STEEL, desc="a steel double bunk, a sheet hung as a curtain")
dm.prop("lockers", -3.7, 3.8, 0.5, 2.0, 2.0, [0.3, 0.35, 0.4], desc="a bank of personal lockers, some forced open")
dm.prop("table", 0.5, 3.4, 1.2, 0.8, 0.75, WOOD, desc="a small table with a kettle and mugs")
dm.prop("photo_bunk", 3.4, 1.5, 1.0, 2.0, 0.7, WHITE, desc="a lower bunk with a photo tucked into the frame")
dm.light(-2.0, 0, WARM, power=120, energy=0.6, y=1.5)
dm.light(2.0, 2.0, WARM, power=120, energy=0.5, y=1.5)
dm.enemy("zombie", -2.2, -3.5, yaw=90, id="dm_bunk", down=True, wake_sees=True, body="clinical_staff")
dm.enemy("grey_runner", 1.5, -4.0, yaw=180, body="decontamination_worker")
dm.enemy("zombie", 0.0, 0.5, yaw=0, patrol=[[0.0, -4.0], [0.0, 3.0]])
dm.item("magazine", 0.5, 3.4, y=0.75, yaw=-30)
dm.item("blodex", -3.4, 1.5, y=0.5, yaw=0)
dm.item("magazine", 3.4, -4.3, y=0.5, yaw=80)
note(dm, "lockers", "In a forced locker, a note taped inside the door:\n\n_\"ARMORY 3091. Don't write it down, Pell. - Sgt. Pell\"_\n\nUnder it, in another hand: _\"Idiot.\"_", preview="sticky")
note(dm, "photo_bunk", "A photo tucked into the bunk frame: two women in lab coats laughing at a party. One of them has your face. On the back:\n\n_\"N., her first day. Welcome to the Lazaret!\"_", preview="first_day")
dm.see = {
    "a": "From the south-east corner: the two lines of bunks receding north, the lockers and the kettle table in the foreground, warm bunk-lamp light pools.",
    "b": "From the north end looking back south: the bunks, the curtained bunk on the left with the photo, the door to the lab on the east wall.",
}

# --- B2 content ----------------------------------------------------------------------------
se = security
se.prop("monitors", -0.5, -3.3, 4.0, 0.4, 1.6, DARK, y=1.0, block=False, desc="a wall bank of CCTV monitors, some showing static, some empty corridors")
se.prop("monitor_glow", -0.5, -3.08, 3.8, 0.02, 1.4, SCREEN, y=1.1, emit=2, block=False, desc="the monitors' glow")
se.prop("desk", -0.5, -2.4, 4.0, 0.8, 0.8, DARK, desc="the long console desk")
se.prop("safe", 3.95, 1.8, 0.1, 0.7, 0.7, STEEL, y=1.0, block=False, desc="the captain's wall safe with a keypad")
se.prop("cell", -3.2, 2.2, 1.6, 2.6, 2.6, [0.2, 0.2, 0.22], desc="a holding cell of steel bars in the south-west corner, its door open")
se.prop("logo", 1.5, -3.47, 1.2, 0.02, 0.6, WHITE, y=2.2, block=False, desc="the Orison logo on the wall")
se.light(-0.5, -1.0, COLD)
se.light(2.5, 1.5, COLD, power=150, energy=0.6)
se.enemy("grey_guard", 1.5, -0.5, yaw=180)
se.enemy("grey_guard", -1.5, 1.0, yaw=0, id="cell_guard", down=True, wake_sees=True)
se.panels["armory_pad"] = {"type": "keypad", "code": "3091"}
se.panels["safe_pad"] = {"type": "keypad", "code": "1206"}
se.on(when_door("to_lz_armory"), {"do": "panel", "panel": "armory_pad"}, stop(), cond=[door_locked("to_lz_armory")])
se.on({"on": "panel_solved", "panel": "armory_pad"}, unlock("to_lz_armory"), msg("The keypad chirps. The armory door unlocks."))
se.on(when_prop("safe"), {"do": "panel", "panel": "safe_pad"}, cond=[var("safe_open", neg=True)])
se.on({"on": "panel_solved", "panel": "safe_pad"}, setv("safe_open"), {"do": "offer", "item": "lift_key"}, setv("safe_taken"))
se.on(when_prop("safe"), {"do": "offer", "item": "lift_key"}, setv("safe_taken"), cond=[var("safe_open"), var("safe_taken", neg=True)])
se.on(when_prop("safe"), read("CONTAINER_EMPTY", note=False), cond=[var("safe_taken")])
note(se, "desk", "A sticky note on the console, the captain's:\n\n_\"New safe code: the day they sealed us in. Day first. So none of us forget.\"_", preview="sticky")
se.see = {
    "a": "From the south-east corner: the console desk under the wall of CCTV monitors, the Orison logo, the armory door on the east wall and the checkpoint door on the north wall (left).",
    "b": "From the north-west looking back: the holding cell in the south-west corner, the captain's wall safe on the east wall, the doors to the lab (west) and to maintenance (south).",
}
se.cams = None

ar = armory
ar.prop("racks", 0, -2.75, 3.6, 0.4, 2.0, STEEL, desc="steel gun racks along the north wall, mostly empty")
ar.prop("crates", 1.8, 1.8, 1.0, 1.4, 0.8, [0.2, 0.25, 0.15], desc="olive ammunition crates")
ar.prop("bench", -1.6, 1.5, 1.0, 2.0, 0.9, WOOD, desc="a workbench with a vice and tools")
ar.prop("vests", 2.45, -0.5, 0.1, 1.5, 1.2, [0.15, 0.17, 0.2], y=0.8, block=False, desc="body armour vests hanging on hooks")
ar.light(0, 0, WARM, power=150, energy=0.8)
ar.item("magazine", 1.8, 1.4, y=0.8, yaw=10)
ar.item("magazine", 1.6, 2.2, y=0.8, yaw=-40)
ar.item("magazine", -1.6, 1.0, y=0.9, yaw=60)
ar.item("blodex", -1.6, 2.0, y=0.9, yaw=0)
ar.see = {"a": "From the door's corner: gun racks on the north wall, the workbench on the left, ammunition crates on the right, vests on hooks; one caged lamp."}

mt = maintenance
mt.prop("pipes_w", -1.75, 0, 0.4, 12, 0.4, RUST, y=1.8, block=False, desc="thick pipes along the west wall")
mt.prop("ducts_e", 1.75, 0, 0.5, 12, 0.6, STEEL, y=2.2, block=False, desc="ducts along the east wall")
mt.prop("lockers", 1.7, -2.0, 0.5, 1.6, 1.9, [0.5, 0.35, 0.1], desc="orange tool lockers")
mt.prop("grate", 0, 1.0, 3.0, 4.0, 0.01, DARK, block=False, desc="a floor grate over a dark sump")
mt.prop("alcove", -1.7, -4.0, 0.6, 1.8, 2.5, CABLE, block=False, desc="an alcove of cables where the relay node stands, glowing cyan")
relay_node(mt, -1.2, -4.0, yaw=90, tank=(-0.39, -2.28, 90), chair=(-0.27, -0.73))
mt.light(0, -3.0, AMBER, power=150, energy=0.7)
mt.light(0, 3.0, AMBER, power=150, energy=0.7)
mt.emitter("steam", "smoke", -1.5, 2.0, y=1.8, normal=(1, 0, 0))
mt.see = {
    "a": "The south half from the hatch end: pipes and ducts on both walls, the floor grate over the sump, steam from a cracked joint.",
    "b": "The north half: the relay node glowing cyan in its alcove of cables on the west wall, orange tool lockers on the east wall, the service door to security ahead.",
}

ck = checkpoint
ck.prop("sandbags_w", -3.0, -3.4, 3.0, 0.8, 1.1, [0.45, 0.4, 0.3], desc="a sandbag wall")
ck.prop("sandbags_e", 3.0, -3.4, 3.0, 0.8, 1.1, [0.45, 0.4, 0.3], desc="a sandbag wall")
ck.prop("gate_controls", 1.2, -4.6, 0.6, 0.4, 1.2, DARK, desc="the lift lobby control panel between the sandbags")
ck.prop("booth", -3.8, 2.8, 2.0, 2.0, 2.6, [0.3, 0.32, 0.35], desc="a guard booth with bulletproof glass")
ck.prop("flood_1", -4.3, -1.0, 0.6, 0.6, 2.4, DARK, desc="a floodlight on a stand, blazing")
ck.prop("flood_2", 4.3, 1.5, 0.6, 0.6, 2.4, DARK, desc="a floodlight on a stand")
ck.prop("bodies", 1.0, 1.5, 2.0, 1.0, 0.25, [0.1, 0.08, 0.07], block=True, desc="a raised metal vent with a small fire on top")
ck.prop("banner", 0, -4.95, 3.0, 0.02, 1.5, WHITE, y=1.6, block=False, desc="an Orison sign over the controls")
ck.light(-4.0, -1.0, [1.0, 0.97, 0.9], power=400, energy=1.4, range_=12, y=2.4)
ck.light(4.0, 1.5, [1.0, 0.97, 0.9], power=300, energy=1.1, range_=10, y=2.4)
ck.enemy("alter_ego", 0.0, -2.0, yaw=180, id="first_hollow_meet", body="kunoichi_white")
ck.enemy("grey_guard", -2.0, 0.5, yaw=90)
ck.enemy("grey_guard", 2.5, -1.0, yaw=-90)
ck.on({"on": "enemy_sees", "enemy": "first_hollow_meet"}, msg("She moves just like me."), once=True)
ck.on(when_prop("gate_controls"), unlock("to_lz_lift_lobby"), sound("beeps/beep_02.wav"), msg("Lift lobby door unlocked. It's on the wall beside the sandbags."), stop(),
      cond=[{"is": "enemies", "op": "==", "value": 0}, door_locked("to_lz_lift_lobby")])
ck.on(when_prop("gate_controls"), msg("I need to clear the checkpoint before I can use the panel."), cond=[{"is": "enemies", "op": ">", "value": 0}])
ck.on(when_prop("gate_controls"), msg("The lift lobby door is already unlocked."), cond=[door_locked("to_lz_lift_lobby", False)])
ck.on(when_door("to_lz_lift_lobby"), msg("The lift lobby door is locked. The control panel is between the sandbags."), stop(), cond=[door_locked("to_lz_lift_lobby")])
ck.see = {
    "a": "From the south-east corner: the floodlit checkpoint, sandbag walls flanking the lift lobby controls on the north side under an Orison banner, the burned bodies, the lift lobby control panel.",
    "b": "From the north-west corner looking back: the guard booth, the floodlight stands, the scorch marks, the door to security in the south wall.",
}
ck.cams = None

ll = lift_lobby
ll.prop("lift_doors", 0, -2.95, 2.0, 0.08, 2.6, STEEL, block=False, desc="heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across")
ll.prop("key_switch", 1.4, -2.9, 0.3, 0.1, 0.4, AMBER, y=1.2, block=False, desc="a key switch panel beside the lift")
ll.prop("benches", -2.5, 1.5, 2.0, 0.5, 0.45, WOOD, desc="a bench")
ll.prop("plant", 3.4, 2.3, 0.6, 0.6, 1.2, [0.2, 0.3, 0.15], shape="cylinder", desc="a dead potted plant")
ll.prop("map", -3.95, -0.5, 0.02, 1.2, 0.8, WHITE, y=1.2, block=False, desc="an evacuation map on the west wall")
ll.light(0, 0, COLD)
ll.enemy("termininja", -1.5, -1.5, yaw=180)
ll.enemy("zombie", 2.0, 0.5, yaw=-90, id="ll_down", down=True, wake_sees=True, body="decontamination_worker")
ll.on(when_door("to_lz_exit_shaft"), msg("BIOBANK EVACUATION MODE. Lift locked until the sealed data core is aboard. Last scan at B4 Decontamination."), stop(), cond=[has("data_core", neg=True)])
item_door(ll, "to_lz_exit_shaft", "lift_key", used="LOCK_USED")
note(ll, "map", "An evacuation map of the Lazaret: B4 labs and storage, B3 research and vats, B2 security, the service lift up to the surface. Someone has scratched over the lift: _\"WELDED. THEY WELDED IT.\"_ Someone else has scratched under it: _\"Not the top hatch.\"_", preview="map")
ll.see = {"a": "From the south-west corner: the heavy lift doors on the north wall with Orison's stencilled order and the key switch, the bench, the dead plant, the evacuation map on the left wall."}

ex = exit_shaft
ex.prop("panel", 1.9, -1.0, 0.1, 0.5, 0.8, STEEL, y=1.0, block=False, desc="the lift's control panel")
ex.prop("grille", 0, 0, 3.8, 3.8, 0.05, DARK, y=2.95, block=False, desc="a grille ceiling with the dark shaft above")
ex.light(0, 0, WARM, power=100, energy=0.8)
ex.on({"on": "enter_room"}, {"do": "control", "on": False}, msg("The lift groans upward, past the weld, past B1. Rain hammers on the roof long before you reach it."),
      {"do": "wait", "seconds": 2.0}, {"do": "move", "room": "lt_subway", "spawn": "from_lazaret"}, name="End of Act I: up to Lowtide", once=True)
ex.see = {"a": "Inside the lift car from a top corner: scratched steel walls, the control panel, the grille ceiling."}


# --- Light, particles and loose things (D-290) ------------------------------------------
TONES = {corridor: EMERGENCY, medbay: COLD, cafeteria: WARM, kitchen: COLD, morgue: [0.85, 1.0, 0.95], stairwell: EMERGENCY,
         generator: EMERGENCY, research: COLD, observation: SICK, tank_hall: SICK, server: NEON_CYAN, dorms: WARM,
         security: COLD, armory: WARM, maintenance: AMBER, checkpoint: [1.0, 0.97, 0.9], lift_lobby: COLD, exit_shaft: WARM}
for room, tone in TONES.items():
    room.tone = tone
corridor.fight_cam = False   # 3.2 m wide: the stretch cameras already see the whole width

corridor.emitter("ceil_sparks", "sparks", 0.9, -2.0, y=2.95, normal=(0, -1, 0), rate=0.6)
kitchen.emitter("hob_fire", "fire", 0.0, -2.55, y=0.92, rate=0.6, size=0.7)
kitchen.emitter("hob_smoke", "fire_smoke", 0.0, -2.55, y=1.2, rate=0.6)
generator.emitter("cut_cable", "sparks", 2.0, 1.5, y=0.2, rate=0.8)
generator.emitter("gen_exhaust", "smoke", -1.5, -1.5, y=2.4, off=True, cold=True)
stairwell.emitter("shutter_motor", "sparks", 2.0, -3.8, y=5.4, normal=(0, -1, 0), rate=0.5)
generator.on({"on": "var", "var": "power"}, {"do": "emitter_on", "emitter": "gen_exhaust", "room": ""},
             {"do": "emitter_off", "emitter": "shutter_motor", "room": "lz_stairwell"}, cond=[var("power")], once=True,
             name="Powered: the generators smoke, the upper shutter motor stops sparking")
research.emitter("monitor_sparks", "sparks", 1.5, 0.5, y=1.1, rate=0.4)
tank_hall.emitter("vat_leak", "gas", -2.8, -4.0, y=0.3, rate=0.5)
server.emitter("floor_fog_1", "smoke", 0.8, 0.0, rate=0.5, size=1.5)
server.emitter("floor_fog_2", "smoke", 0.8, 2.2, rate=0.4, size=1.5)
checkpoint.emitter("bodies_fire", "fire", 1.0, 1.5, y=0.2, rate=0.4, size=0.6)
checkpoint.emitter("bodies_smoke", "fire_smoke", 1.0, 1.5, y=0.4, rate=0.7)
security.emitter("monitor_sparks", "sparks", -1.5, -3.1, y=1.6, normal=(0, 0, 1), rate=0.3)

corridor.physics("iv_1", "iv_stand", 1.2, 3.0, yaw=20)
corridor.physics("box_1", "cardboard_box", -1.15, -0.8, yaw=10)
corridor.physics("canister_1", "gas_canister", 1.25, -5.0)
corridor.physics("bucket_1", "bucket", -1.2, 6.3)
medbay.physics("iv_1", "iv_stand", -1.2, -2.5)
medbay.physics("iv_2", "iv_stand", 1.1, -2.5, yaw=40)
medbay.physics("cart_1", "med_cart", -2.6, 2.0, yaw=90)
medbay.physics("stool_1", "stool", 0.3, 2.0)
cafeteria.physics("chair_1", "plastic_chair", -2.5, 0.5, yaw=10)
cafeteria.physics("chair_2", "plastic_chair", 0.5, 0.55, yaw=190)
cafeteria.physics("chair_3", "plastic_chair", -2.0, 3.25, yaw=160)
cafeteria.physics("chair_4", "plastic_chair", 1.3, -1.5, yaw=-30)
cafeteria.physics("trash_1", "trash_can", 4.0, 3.6)
kitchen.physics("bucket_1", "bucket", -0.4, 2.3)
kitchen.physics("stool_1", "stool", -0.6, 0.9)
kitchen.physics("box_1", "cardboard_box", -2.4, 2.4, yaw=15)
morgue.physics("cart_1", "med_cart", 1.9, -2.9)
morgue.physics("bucket_1", "bucket", -1.5, 3.3)
stairwell.physics("bucket_1", "bucket", 2.6, 1.0)
stairwell.physics("box_1", "cardboard_box", 0.6, 0.6, yaw=30)
generator.physics("barrel_1", "barrel", 2.7, -0.4)
generator.physics("barrel_2", "barrel", 2.75, 0.35)
generator.physics("canister_1", "gas_canister", 0.5, 4.0)
research.physics("chair_1", "office_chair", -0.6, 1.55, yaw=70)
research.physics("chair_2", "office_chair", 3.1, 1.6, yaw=-120)
research.physics("box_1", "cardboard_box", 3.9, -3.2)
research.physics("cart_1", "med_cart", -2.0, -1.0, yaw=30)
observation.physics("chair_1", "office_chair", -1.1, -0.7, yaw=170)
observation.physics("chair_2", "office_chair", 1.1, -0.6, yaw=200)
tank_hall.physics("canister_1", "gas_canister", -4.4, -5.3)
tank_hall.physics("canister_2", "gas_canister", -4.4, -4.7)
tank_hall.physics("cart_1", "med_cart", 4.2, 3.6, yaw=90)
tank_hall.physics("iv_1", "iv_stand", 1.5, 3.0)
server.physics("box_1", "cardboard_box", -2.85, 2.7)
server.physics("chair_1", "office_chair", -3.0, -2.0, yaw=200)
dorms.physics("chair_1", "plastic_chair", 1.6, 3.4, yaw=-90)
dorms.physics("stool_1", "stool", -0.7, 3.3)
dorms.physics("bucket_1", "bucket", -2.2, 4.4)
dorms.physics("box_1", "cardboard_box", 2.4, 4.4, yaw=20)
dorms.mesh("centre_nw", "dorm_bunk", -3.46, -0.72, yaw=0)
dorms.mesh("centre_ne", "dorm_bunk_used", 3.42, -0.57, yaw=180)
dorms.mesh("centre_sw", "dorm_bunk_used", -3.46, 1.82, yaw=0)
dorms.mesh("centre_se", "dorm_bunk", 3.42, 1.98, yaw=180)
security.physics("chair_1", "office_chair", -0.8, -1.5, yaw=180)
security.physics("chair_2", "office_chair", 0.8, -1.4, yaw=150)
security.physics("trash_1", "trash_can", 3.4, 2.9)
armory.physics("crate_1", "crate", 0.6, -1.7, yaw=10)
armory.physics("box_1", "cardboard_box", -1.6, -1.9)
armory.physics("target_1", "range_target", -1.26, -0.56, yaw=12)
armory.physics("target_2", "range_target", 1.32, 0.35, yaw=-15)
maintenance.physics("bucket_1", "bucket", 1.3, 2.5)
maintenance.physics("canister_1", "gas_canister", -1.4, 3.6)
checkpoint.physics("cone_1", "traffic_cone", 2.0, 3.0)
checkpoint.physics("cone_2", "traffic_cone", 2.7, 3.4)
checkpoint.physics("barrel_1", "barrel", 4.0, -2.0)
checkpoint.physics("barrel_2", "barrel", 2.6, -2.2)
checkpoint.physics("crate_1", "crate", -2.0, -2.3, yaw=20)
lift_lobby.physics("box_1", "cardboard_box", -3.2, -2.0)
lift_lobby.physics("trash_1", "trash_can", 2.8, -2.2)

# --- What each camera sees (D-290), for the cameras the kit places --------------------
FIGHT = "High over the middle of the south wall, wide: the whole floor at once, for fights. "
corridor.see = {
    "a": "Hung on the west side halfway up the corridor, looking north: the north stretch, the morgue's steel door on the left, the crate barricade, the sparking ceiling panel, the stairwell fire door at the end under the B4 sign.",
    "b": "On the east side at the corridor's middle, looking north: the medbay door on the right, the cafeteria's double doors behind on the left, the crate barricade ahead.",
    "c": "From the south end by the decontamination door, looking north: the overturned gurney on the right, the long blood smear, the IV stand, the cafeteria doors on the left.",
}
medbay.see = {
    "a": "From the south-west corner looking north-east: the west bed and its torn curtain, the middle bed, the cork board on the west wall, the door to the corridor on the left.",
    "b": "From the south-east corner looking north-west: the nurse's station in the foreground, the east bed, the glass drug cabinet on the east wall glowing faintly.",
}
cafeteria.see = {
    "a": "From the south-west corner looking north-east: the western tables with their trays, the noticeboard on the west wall, the serving counter along the north wall.",
    "b": "From the south-east corner looking north-west: the stacked-table barricade in the foreground, the dead vending machine on the east wall, the double doors to the corridor, the kitchen's swing door behind the counter.",
    "fight": FIGHT + "All four tables, the counter, the barricade and both doors.",
}
kitchen.see = {
    "a": "From the west wall at the room's middle, looking north-east: the prep counter below, the range under its hood on the north wall with a burner still alight, the walk-in freezer's door on the east wall spilling blue light.",
    "b": "From the south-east corner by the door, looking north-west: the freezer door close on the right, the prep counter, the hob fire and hood beyond.",
}
morgue.see = {
    "a": "From the west wall at the room's middle, looking north-east: the upper body drawers beside the camera, the first autopsy table under the surgical lamp, the north wall's tiles.",
    "b": "From the south-east corner looking north-west: the steel door to the corridor on the right, the sheet-covered table, the wall of eight drawers on the far left, the clipboard on the east wall.",
}
stairwell.see = {
    "a": "Very high on the west wall at the middle, looking north-east: the landing below, the second flight climbing along the north wall to the red shutter and its sparking motor; the plant room door on the east wall. Variant 'powered': white light from the landing, the lift online, no sparks.",
    "b": "High in the south-east corner looking north-west: the B3 lift beside the B4 corridor door. The west stairs have a barricade, broken treads and a bent rail below an elevated exit. Variant 'powered' as for a.",
}
generator.see = {
    "a": "High on the west wall at the middle, looking north-east: the first generator below, the power core array behind the column, the catwalk along the east wall, cable trays overhead. Variant 'powered': green status lights, work lights on, exhaust smoke from the generator.",
    "b": "High in the south-east corner looking north-west: the steel drums and the catwalk on the right, both generators, the sparking cut cable, the plant room door on the west wall. Variant 'powered' as for a.",
}
research.see = {
    "a": "From the south-west corner looking north-east: the western benches, the fume hoods along the west wall, the terminal glowing, the observation door in the north wall.",
    "b": "From the south-east corner looking north-west: the eastern benches with the sparking monitor, the specimen fridges on the east wall, the lever plate and the pressure door to the vats in the north wall.",
    "fight": FIGHT + "All four benches, the lever plate, every door.",
}
observation.see = {
    "a": "From the south-west corner looking north-east: the long sloped window and the green-lit vats far below, the desk with the coolant diagram.",
    "b": "From the south-east corner looking north-west: the window, the desk with the glowing data pad, the two office chairs.",
}
tank_hall.see = {
    "a": "High on the west wall, north third, looking north-east: the north vats, the card on the north floor, vapour near the cylinders.",
    "b": "High on the east wall at the middle, looking north-west: the middle vats of both rows, the glass and fluid across the floor, the feed pipes above.",
    "c": "High in the south-west corner looking north-east: the pressure door from the lab in the south wall, the nearest vats, the IV stand and cart, the observation window high on the south wall behind.",
}
server.see = {"a": "From the south-east corner, high: the two rows of server racks running away along the north-west, fog curling off the floor, the console terminal in the far corner, the door to the lab on the west wall, and close on the right, against the east wall, the relay node in its cage of cables, glowing cyan."}
dorms.see = {
    "a": "On the west wall at the middle, looking north-east: the northern bunks of both walls, bunk-lamp light pools, the far end in shadow.",
    "b": "From the south-east corner looking north-west: the lockers and the kettle table in the foreground, the curtained bunk with the photo, the door to the lab on the east wall.",
    "fight": FIGHT + "Both lines of bunks and the floor between them.",
}
security.see = {
    "a": "From the south-west corner looking north-east: the holding cell beside the camera, the console desk under the CCTV wall, the reinforced door to the lab in the west wall.",
    "b": "From the south-east corner looking north-west: the CCTV monitors (one sparking), the Orison logo, the checkpoint door in the north wall, the armory door and the captain's safe on the east wall.",
    "fight": FIGHT + "The desk, the monitors, the cell and every door.",
}
armory.see = {
    "a": "On the west wall at the middle, looking north-east: the gun racks on the north wall, the vests on hooks on the east wall.",
    "b": "From the south-east corner looking north-west: the ammunition crates in the foreground, the workbench, the door to security on the west wall.",
}
maintenance.see = {
    "a": "On the west wall, north third, looking north-east: the relay node glowing in its alcove beside the camera, the orange tool lockers, the service door to security at the north end.",
    "b": "On the east wall at the middle, looking north: pipes and ducts on both walls, the floor grate over the sump, steam from a cracked joint.",
    "c": "From the south-west corner looking north-east: the hatch end, the bucket and gas canister, the grate and the steam beyond.",
}
checkpoint.see = {
    "a": "On the west wall at the middle, looking north-east: the sandbag walls flanking the lift lobby controls under the Orison banner, the lift lobby control panel, the floodlight on the west side.",
    "b": "From the south-east corner looking north-west: the traffic cones, the burning bodies under their scorch mark, the guard booth, the door to security in the south wall.",
    "fight": FIGHT + "The whole floodlit checkpoint: barricade, console, booth, bodies.",
}
lift_lobby.see = {
    "a": "From the south-west corner looking north-east: the bench, the evacuation map on the west wall, the lift doors with Orison's stencilled order.",
    "b": "From the south-east corner looking north-west: the dead plant in the foreground, the lift doors and their key switch, the trash can.",
    "fight": FIGHT + "The lobby from wall to wall and the lift doors.",
}


# --- The plan (D-299): sizes, places, doors; then which doors lock and why ------------------
PLACED, ZONES, NAMES = layout.build(rooms, {"B4": PLAN.B4, "B3": PLAN.B3}, PLAN.DOORS,
                                    home={"lz_stairwell": "B4", "lz_tank_hall": "B3", "lz_exit_shaft": "B3"},
                                    keep_doors={("lz_hall", "lz_service"): "to_lz_stairwell", ("lz_decontamination", "lz_corridor"): "to_lz_corridor"})
link(maintenance, "n", -2.5, pharmacy, "n", -2.5, label_a="a floor hatch with a ladder down to B4",
     label_b="a ceiling hatch at the top of a ladder, up to B3")


def lock_door(room, door):
    for d in room.doors:
        if d["id"] == door:
            d["locked"] = True


# Power enables the B3 lift. The damaged stairs remain closed.
lock_door(stairwell, "to_lz_north_b3")
lock_door(north_b3, "to_lz_stairwell")
north_b3.on(when_door("to_lz_stairwell"), msg("The lift to B4 has no power."), stop(), cond=[door_locked("to_lz_stairwell")])
# The vats: the coolant levers open the pressure door.
lock_door(research, "to_lz_tank_hall")
tank_hall.cams = tank_hall.camera_list() + [
    ("breach", [0.3, 2.15, 3.25], [-3.45, 1.66, -0.91],
     [[-4.7, -0.76], [-3.72, -0.76], [-3.72, -1.45], [-4.7, -1.45]], {"fov": 41})]
# The security wing: the Orison card from the tank hall.
lock_door(east_b3, "to_lz_security")
item_door(east_b3, "to_lz_security", "orison_card")
# The armory's keypad, the checkpoint's gate, the lift.
lock_door(security, "to_lz_armory")
lock_door(checkpoint, "to_lz_lift_lobby")
lock_door(lift_lobby, "to_lz_exit_shaft")
# Shortcuts: the service bay unbolts the hall's fire door; the pharmacy unbolts its door to the corridor.
for d in hall.doors:
    if d["id"] == "to_lz_stairwell":
        d["locked"] = True
lock_door(service, "to_hall")
hall.on(when_door("to_lz_stairwell"), msg("It won't open. It's bolted from the other side."), stop(), cond=[door_locked("to_lz_stairwell")])
service.on(when_door("to_hall"), unlock("to_hall"), unlock("to_lz_stairwell", "lz_hall"), msg("You slide the heavy bolt back. The way through is open."), stop(), cond=[door_locked("to_hall")])
bolted(north_b4, pharmacy)
TONES2 = {north_b4: EMERGENCY, east_b4: EMERGENCY, service: AMBER, pharmacy: COLD, north_b3: COLD, west_b3: COLD, east_b3: COLD}
for room, tone in TONES2.items():
    room.tone = tone
