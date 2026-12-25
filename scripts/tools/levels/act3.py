"""Act III, the Mast (D-290): Orison's spire in the city, rotting from the inside, its
upper floors grown over with Greywire. At the top is the Choir.

The chain: the lobby's turnstiles (the security post's lockdown lever) -> the atrium
(hub) -> the escalator to the office floor -> two executive keys for the private lift:
the floor manager's desk (keypad 5527: "my staff number", from the archive's door log)
and the boardroom's Hollow elite -> the archive: Noor's file -> the lift stops at the
labs (Greywire chokes the shaft above) -> the R&D lab and the Hollow vats (stalkers wake
as you pass) -> the server floor: its stair to the top is held shut by heat -> the
cooling plant's three valves, in the chart's order (BYPASS, RETURN, PRIMARY) -> the
Choir antechamber (top-floor hub) -> Vey's office: the safe (6271: the years Lise Vey
had, from the roof garden's memorial plaque) holds Vey's badge -> the badge opens the
arena: the First Hollow -> its death unseals the Choir -> the Patron's core (eight
blows) -> the uplink: three consoles, three endings.

Relay nodes: the server floor (a third of the way in) and the roof garden (before the
arena). Shortcut: the R&D lab unbolts its service stair down to the atrium.
"""
from kit import *

ACT = "III"
rooms = []


def R(id, title, **k):
    room = Room(id, ACT, title, **k)
    rooms.append(room)
    return room


MARBLE = [0.78, 0.76, 0.72]
BRASS = [0.6, 0.48, 0.25]
PLANT = [0.12, 0.2, 0.1]

# --- Ground floor ---------------------------------------------------------------------
lobby = R("mt_lobby", "Mast lobby", w=12, d=10, h=6.0, colors=MAST,
          purpose="Where Act II's bridge ends. The turnstiles to the atrium are in lockdown; the security post's lever lifts it.",
          look="The ground-floor lobby of the Mast, Orison's spire: a double-height hall of pale veined marble, brushed steel and "
               "smoked glass, late 22nd century corporate cyberpunk. A curved reception desk under a dead hologram plinth, "
               "a wall of revolving glass doors behind the viewer with the storm and the bridge's lights beyond, a line of "
               "steel security turnstiles before the north doors. Thin black Greywire cable has crept in under the doors "
               "and up the marble in veins. Cold white light from a few ceiling coffers, the rest dead; rain light through the glass.")
security = R("mt_security", "Security post", w=7, d=6, h=3.0, colors=MAST,
             purpose="The lockdown lever that opens the turnstiles; the first Mast Greys in uniform; supplies.",
             look="The Mast's ground-floor security post: a console desk under a wall of CCTV screens showing the lobby, the "
                  "atrium and floors high above, a weapons locker, a lockdown panel with a heavy lever on the north wall, "
                  "Orison's logo in brushed steel. Grey carpet tiles, stained. Harsh white light, the screens casting blue.")
atrium = R("mt_atrium", "Atrium", w=12, d=14, h=8.0, colors=MAST,
           purpose="The ground-floor hub: the escalator up to the office floor, the service stair to the labs (a shortcut that opens from above).",
           look="The Mast's atrium, three storeys tall: a dry fountain of black stone in the middle, marble floors, a glass roof far "
                "above sagging under mats of black Greywire cable that hang down in ropes and curtains. A long escalator climbs the "
                "east side to a mezzanine and the office floor; planters of dead ficus, benches, a steel service door on the west wall. "
                "Grey storm light falls through the cable; a few amber uplights still burn.")

# --- Office floor -----------------------------------------------------------------------
elevator_hall = R("mt_elevator_hall", "Elevator hall", w=10, d=6, h=3.5, colors=MAST,
                  purpose="The office floor's hub. The private lift needs two executive keys; the public lifts are full of cable.",
                  look="The office floor's elevator hall: brushed-steel lift doors set in black glass, a polished stone floor, "
                       "recessed light strips. One public lift's doors have been forced and a mass of Greywire cable spills out of "
                       "the shaft across the floor. The private lift in the middle is brass and steel with two key slots. Doors to "
                       "the offices (west), the boardroom (east) and the archive (north). Cool white light, one strip flickering.")
offices = R("mt_offices", "Open-plan offices", w=12, d=9, h=3.0, colors=MAST,
            purpose="Greys at their desks. The floor manager's glass office: a desk with a keypad (5527) and the first executive key.",
            look="An open-plan office floor: rows of white cubicle desks with dead monitors, chairs pushed back, papers and coffee "
                 "cups, a water cooler, a printer. Floor-to-ceiling windows on the north wall show the storm and Lowtide's neon far "
                 "below. In the north-west corner the floor manager's office is a box of glass walls. Cable has come up through the "
                 "floor tiles in places. Cold light from ceiling panels, half dead; the blue of the storm through the glass.")
boardroom = R("mt_boardroom", "Boardroom", w=9, d=7, h=3.5, colors=MAST,
              purpose="A Hollow elite sits at the head of the table; it carries the second executive key.",
              look="Orison's boardroom: a long table of black stone with twelve leather chairs, a wall screen showing a looping "
                   "Orison logo, a drinks cabinet, a window wall on the north side with the storm. Dark wood panelling, brass "
                   "details. The chairs are full: the board are still sitting there, grey and cabled into their seats. Low "
                   "warm light from a pendant over the table.")
archive = R("mt_archive", "Records archive", w=6, d=8, h=3.0, colors=MAST,
            purpose="The story beat: Noor's file. The door log gives the floor manager's staff number for the desk keypad.",
            look="A records archive: rows of tall rolling steel shelves of grey file boxes, a reading desk with a green-shaded "
                 "lamp, an access terminal by the door. Dust, toppled boxes, papers across the floor. One working lamp and the "
                 "terminal's glow; the shelves fall into darkness.")

# --- Labs ---------------------------------------------------------------------------------
rnd_lab = R("mt_rnd_lab", "R&D lab", w=10, d=8, h=3.5, colors=MAST,
            purpose="Where the private lift stops. Hollow research; a Hollow stalker on a frame wakes. Unbolts the stair down to the atrium.",
            look="Orison's research and development lab high in the Mast: white benches, a glass clean room, a Hollow strapped "
                 "upright in a steel frame with cables in its spine, racks of forearm blades, a whiteboard of diagrams. "
                 "Greywire cable has grown in through the ceiling vents and down the walls. Clean, cold white light, very bright.")
hollow_vats = R("mt_hollow_vats", "Hollow vats", w=10, d=12, h=5.0, colors=MAST,
                purpose="A walk between vats of Hollows: stalkers wake as you pass. The stair up to the server floor.",
                look="A tall production hall of Hollow vats: two rows of upright glass coffins on steel plinths, each holding a "
                     "black-suited Hollow asleep in amber fluid, feed lines running up into the dark. Several coffins stand open "
                     "and empty, their fluid on the floor. Greywire is thick here, roots of cable across the floor. Amber light from "
                     "the vats, nothing else.")

# --- Server floor -------------------------------------------------------------------------
server_floor = R("mt_server_floor", "Server floor", w=12, d=12, h=3.5, colors=MAST,
                 purpose="A relay node (save). The stair up to the top is held shut by a heat lock until the cooling plant runs.",
                 look="A server floor grown over: rows of black server racks wrapped in Greywire cable like ivy, cables thick as arms "
                      "across a raised floor, heat shimmer in the air. A blast door on the north wall with a red HEAT LOCK display; a "
                      "relay node in a nest of cable on the west wall, glowing cyan. Red warning light and the racks' blue status "
                      "lights. Variant 'cooled': the shimmer gone, cold blue light, the heat lock display green.")
cooling = R("mt_cooling", "Cooling plant", w=9, d=9, h=5.0, colors=MAST,
            purpose="Three valves, opened in the order on the restart chart, cool the servers and release the heat lock.",
            look="The Mast's cooling plant: two tall chiller towers, a tangle of insulated pipes painted blue and red, three big "
                 "valve wheels on the north wall stencilled PRIMARY, BYPASS and RETURN, a restart chart on the west wall, steel "
                 "grating over a coolant sump. Steam from a split pipe. Amber work lights and red warning lamps.")

# --- The top ------------------------------------------------------------------------------
antechamber = R("mt_choir_antechamber", "Choir antechamber", w=10, d=10, h=5.0, colors=CHOIR,
                purpose="The top floor's hub: Vey's office (west), the arena (east, Vey's badge), the Choir (north, sealed until the First Hollow dies).",
                look="The antechamber outside the Choir, at the top of the Mast: once a grand executive vestibule of black marble and "
                     "brass, now almost buried in Greywire. Cable covers the walls in thick braids, hangs from the ceiling in loops, and "
                     "has swallowed the furniture into soft black mounds. The Choir's tall doors on the north wall pulse with faint "
                     "cyan light along their seams. Dim; cyan light leaking from the cable, a red lamp over the east door.")
vey_office = R("mt_vey_office", "Vey's office", w=9, d=7, h=4.0, colors=MAST,
               purpose="The safe (6271) holds Vey's badge. Vey's journal says the code is the years their daughter had.",
               look="Halden Vey's office: a wide desk of pale wood and steel, a window wall on the north side with glass doors out to "
                    "the roof garden and the storm beyond, shelves of real paper books, a painting of a child on the west wall that "
                    "hides a wall safe. Clean and kept, as if Greywire was told not to come in: only a few strands at the door. Warm "
                    "lamp light, lightning through the glass.")
roof_garden = R("mt_roof_garden", "Roof garden", w=12, d=10, h=6.0, colors=CHOIR,
                purpose="A relay node (save) before the arena, and the memorial plaque with Lise Vey's dates.",
                look="A roof garden at the top of the Mast, open to the storm: paved paths, raised beds of dead lavender and grass, "
                     "a single dead cherry tree over a small stone memorial, all fenced by tall glass balustrades (the room's walls) "
                     "with the city and the storm beyond them: rain, lightning, Lowtide's neon far below. Greywire has rooted in the "
                     "beds and climbs the glass. A relay node stands in a nest of cable by the east balustrade, glowing cyan. Storm "
                     "light, rain on everything, the node's glow.")
arena = R("mt_arena", "The arena", w=14, d=14, h=8.0, colors=CHOIR,
          purpose="The act's boss fight: the First Hollow, alone. Its death unseals the Choir.",
          look="Vey's private training hall, the First Hollow's arena: a round sunken floor of scarred black stone ringed by tiers "
               "of empty seats, a high dome ribbed with steel and grown through with Greywire, cable hanging in long ropes. Old "
               "blade marks cut across the floor. One hard white spotlight from the dome on the centre, cyan cable glow at the edges.")
choir = R("mt_choir", "The Choir", w=14, d=16, h=8.0, colors=CHOIR,
          purpose="The Patron's server hall: their core, which cracks under your blows. Their voice grows with every body you've lost.",
          look="The Choir, the Patron's server hall at the top of the Mast: a cathedral of Greywire. Server towers stand like "
               "organ pipes under cable so thick it has become walls and vaults; between them hang Tenant bodies in cable cocoons, "
               "rows and rows of them, all with your face. At the far end the Patron's core: a great sphere of black glass and "
               "cable on a plinth, lit from inside. Cyan light pulses along every cable toward it, like breathing.")
uplink = R("mt_uplink", "The uplink", w=7, d=7, h=4.0, colors=CHOIR,
           purpose="The end: three consoles, three endings.",
           look="The uplink room at the very top of the Mast: a round chamber around the base of the antenna mast, which rises "
                "through the ceiling into the storm. Three consoles in a crescent before it, each still lit. Cable runs up the mast "
                "like roots. Rain drips through the ceiling ring; lightning outside; the consoles' glow.")

# --- Doors -----------------------------------------------------------------------------------
link(lobby, "n", 0.0, atrium, "s", 0.0, lock_a=True, width=1.6,
     label_a="a row of steel security turnstiles before tall glass doors to the atrium, a red LOCKDOWN light over them",
     label_b="the tall glass doors to the lobby")
link(lobby, "e", -2.0, security, "w", 0.0, label_a="a steel door marked SECURITY, STAFF ONLY", label_b="the door to the lobby")
link(atrium, "n", 1.2, elevator_hall, "s", 0.0, label_a="glass doors under the mezzanine, beside the escalator's top: the way up to the office floor",
     label_b="the glass doors down to the atrium's escalator")
link(atrium, "w", 2.0, rnd_lab, "e", 1.0, label_a="a steel service door, SERVICE STAIR, chained shut from the other side",
     label_b="the service stair door down to the atrium, a heavy bolt on this side")
bolted(atrium, rnd_lab)
link(elevator_hall, "n", -1.0, rnd_lab, "w", 1.5, lock_a=True, width=1.8,
     label_a="the private lift: brass and steel doors with two executive key slots", label_b="the private lift's brass doors")
link(elevator_hall, "n", 3.2, archive, "s", 0.0, label_a="a plain grey door, RECORDS, with an access terminal", label_b="the door to the elevator hall")
link(elevator_hall, "w", 0.0, offices, "e", 0.0, label_a="glass doors to the open-plan offices", label_b="the glass doors to the elevator hall")
link(elevator_hall, "e", 0.0, boardroom, "w", 0.0, label_a="tall double doors of dark wood, BOARDROOM in brass", width=1.6,
     label_b="the dark wood doors to the elevator hall")
link(rnd_lab, "n", 2.0, hollow_vats, "s", 0.0, label_a="a pressure door marked VESSEL PRODUCTION", label_b="the pressure door to the lab")
link(hollow_vats, "n", -2.0, server_floor, "s", 0.0, label_a="a steel stair door up, SERVERS", label_b="the stair door down to the vats")
link(server_floor, "e", 2.0, cooling, "w", 0.0, label_a="a plant room door, COOLING, frost on its window", label_b="the door to the server floor")
link(server_floor, "n", 0.0, antechamber, "s", 0.0, lock_a=True, width=1.6,
     label_a="a blast door to the stair up to the top floor, a red HEAT LOCK display beside it",
     label_b="the blast door down to the server floor, half buried in cable")
link(antechamber, "w", 0.0, vey_office, "e", 0.0, label_a="a tall door of pale wood, H. VEY", label_b="the door to the antechamber")
link(vey_office, "n", -1.5, roof_garden, "s", 0.0, label_a="glass doors out to the roof garden, rain streaming down them",
     label_b="the glass doors into Vey's office")
link(antechamber, "e", 0.0, arena, "w", 0.0, lock_a=True, width=1.6,
     label_a="black double doors with a badge reader and a red lamp above", label_b="the black doors to the antechamber")
link(antechamber, "n", 0.0, choir, "s", 0.0, lock_a=True, width=1.8,
     label_a="the Choir's tall doors, cyan light pulsing along their seams", label_b="the tall doors to the antechamber")
link(choir, "n", 0.0, uplink, "s", 0.0, lock_a=True, label_a="a narrow door behind the core, grown shut with cable",
     label_b="the door down to the Choir")

# --- The lobby ----------------------------------------------------------------------------------
lb = lobby
lb.prop("revolving", 0, 4.96, 6.0, 0.06, 3.2, GLASS, block=False, desc="the revolving glass doors to the street, the storm and the bridge's lights beyond")
lb.prop("reception", -3.0, -0.5, 3.6, 1.0, 1.1, MARBLE, desc="a curved reception desk of white marble with a brushed-steel top")
lb.prop("holo", -3.0, -2.2, 1.0, 1.0, 0.6, STEEL, shape="cylinder", desc="a dead hologram plinth behind the desk, ORISON in its glass")
lb.prop("turnstiles_w", -2.0, -3.2, 2.4, 0.5, 1.0, STEEL, desc="a bank of steel security turnstiles before the north doors")
lb.prop("turnstiles_e", 2.0, -3.2, 2.4, 0.5, 1.0, STEEL, desc="a bank of steel security turnstiles, a red LOCKDOWN light on each gate")
lb.prop("sofas", 3.2, 1.8, 2.4, 0.9, 0.7, DARK, desc="low black leather sofas round a glass table")
lb.prop("planter_w", -5.2, 3.6, 0.9, 0.9, 1.0, MARBLE, desc="a marble planter, its tree dead and wrapped in cable")
lb.prop("planter_e", 5.2, 3.6, 0.9, 0.9, 1.0, MARBLE, desc="a marble planter with a dead tree")
lb.prop("veins", -1.0, 0.5, 6.0, 4.0, 0.01, CABLE, block=False, desc="black Greywire veins creeping across the marble from under the doors")
lb.prop("directory", 5.95, 2.0, 0.04, 1.2, 1.6, SCREEN, y=0.8, block=False, emit=1, desc="a floor directory screen, flickering: LABS 40-44, SERVERS 61, EXECUTIVE 70")
lb.light(-3.0, -0.5, COLD, power=250, energy=0.8, range_=9)
lb.light(2.5, 3.5, [0.6, 0.7, 0.9], power=200, energy=0.6, range_=8, y=3.0)
lb.spawn("from_bridge", 0.0, 3.8, 180)
lb.spawn("act3", 0.8, 3.4, 180)
lb.enemy("zombie", -3.0, -1.4, yaw=180, id="receptionist", down=True, wake_sees=True)
lb.enemy("grey_guard", 2.0, -2.5, yaw=90, patrol=[[-2.0, -3.0], [4.0, -3.0]])
lb.item("blodex", 3.2, 1.8, y=0.7, yaw=20)
lb.on({"on": "enter_room"}, {"do": "control", "on": True}, once=True, name="Arrival from the bridge: control back")
lb.on({"on": "enter_room"}, msg("The Mast. The beacon in my HUD stops drifting: it's somewhere above me, very high."), once=True)
lb.on(when_door("to_mt_atrium"), msg("The turnstiles are locked down. A red sign: LOCKDOWN. RELEASE AT SECURITY."), stop(), cond=[door_locked("to_mt_atrium")])
look_at(lb, "directory", "LABS 40-44. SERVERS 61. EXECUTIVE 70. Someone has scratched a word over the top floor: CHOIR.")
lb.see = {
    "a": "From high in the south-west corner by the revolving doors, looking north-east across the lobby: the reception desk and the dead hologram plinth in the middle, the Greywire veins over the marble and the leather sofas on the right, the turnstile banks and the atrium's glass doors on the far north wall, the security door on the east wall (right).",
    "b": "From high over the south wall, right of the revolving doors, looking north: the Greywire veins across the marble, the reception desk and the hologram plinth on the left, the turnstile banks before the atrium doors ahead, the security door on the east wall (right).",
    "c": "From high in the south-east corner, looking north-west: the flickering directory screen and the leather sofas just below, the security door on the east wall, the veins across the floor, the reception desk and hologram plinth on the left, the turnstiles and the atrium doors on the far north wall.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north over the whole lobby: both cable-wrapped planters at the sides, the sofas and directory screen (right), the reception desk (left), the turnstiles and atrium doors on the far wall.",
}

sc = security
sc.prop("screens", 0.5, -2.8, 4.0, 0.4, 1.4, DARK, y=1.1, block=False, desc="a wall of CCTV screens: the lobby, the atrium, cable-choked floors high above")
sc.prop("screen_glow", 0.5, -2.58, 3.8, 0.02, 1.2, SCREEN, y=1.2, emit=2, block=False, desc="the screens' blue glow")
sc.prop("console", 0.5, -2.0, 4.0, 0.8, 0.8, DARK, desc="the security console desk, a cold coffee and an open duty log on it")
sc.prop("locker", 3.2, 1.6, 0.5, 1.2, 2.0, STEEL, desc="a steel weapons locker, its door hanging open")
sc.prop("lock_panel", -2.2, -2.97, 1.0, 0.04, 1.0, [0.4, 0.1, 0.08], y=0.9, block=False, desc="the lockdown panel on the north wall, red, with a heavy lever")
sc.prop("logo", 2.6, -2.97, 1.0, 0.02, 0.5, STEEL, y=2.2, block=False, desc="Orison's logo in brushed steel")
sc.mesh("lockdown_lever", "lever", -2.2, -2.7, yaw=180, state="up")
sc.light(0.5, -1.0, COLD, power=200, energy=0.8)
sc.enemy("grey_guard", 1.0, -1.2, yaw=180, id="desk_guard", down=True, wake_sees=True)
sc.enemy("grey_guard", -1.5, 1.5, yaw=90)
sc.item("magazine", 3.1, 1.6, y=1.0, yaw=0)
sc.item("magazine", 3.2, 1.2, y=0.4, yaw=40)
sc.on(when_mesh("lockdown_lever"), state("lockdown_lever", "down"), unlock("to_mt_atrium", "mt_lobby"), setv("mt_lockdown_off"),
      sound("room/lever.mp3"), msg("The lever thunks down. Out in the lobby the turnstiles' lights turn green."), stop(), cond=[mesh_is("lockdown_lever", "up")])
sc.on(when_mesh("lockdown_lever"), msg("The lockdown is off. I'll leave it that way."), cond=[mesh_is("lockdown_lever", "down")])
note(sc, "console", "The duty log, the last page:\n\n_\"Day 9 since the board went up to the Choir and didn't come down. The cable's past the 50s now. Mr Vey's orders: keep the lobby shut, keep the city out, let the cable have the rest. The private lift is executive keys only, two keys, and the board have both. Nobody is going up to ask for them.\"_", preview="clipboard")
sc.see = {
    "a": "From high in the south-west corner, looking north-east: the door to the lobby just below on the left, the console desk under the wall of CCTV screens on the far north wall, the red lockdown panel and its lever beside them, Orison's steel logo above.",
    "b": "From high in the south-east corner, looking north-west: the Orison logo on the right, the console desk and the CCTV screens on the north wall, the red lockdown panel at the far left end of that wall, the door to the lobby on the west wall.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north: the door to the lobby on the left, the console and the wall of CCTV screens ahead, the lockdown panel on the left of the north wall, the logo on the right.",
}

at = atrium
at.prop("fountain", 0, 0.5, 3.2, 3.2, 0.7, DARK, shape="cylinder", desc="a dry fountain of black stone, Greywire roots in its basin")
at.prop("fountain_spire", 0, 0.5, 0.6, 0.6, 2.4, DARK, y=0.7, shape="cylinder", block=False, desc="the fountain's stone spire, cable coiled up it")
at.prop("escalator", 4.9, -1.0, 1.6, 9.0, 4.0, STEEL, shape="wedge", rot=180, desc="a long escalator climbing the east side to the mezzanine")
at.prop("mezzanine", 2.5, -6.1, 7.0, 1.8, 0.3, MARBLE, y=4.0, block=False, desc="the mezzanine along the north wall, glass-railed, the escalator arriving at its east end")
at.prop("cable_ropes", -1.5, -1.0, 6.0, 6.0, 3.5, CABLE, y=4.5, block=False, desc="ropes and curtains of black Greywire cable hanging from the glass roof")
at.prop("roof", 0, 0, 12, 14, 0.1, GLASS, y=7.9, block=False, desc="the glass roof far above, dark with mats of cable, storm light coming through")
at.prop("bench_1", -4.0, 3.5, 2.0, 0.6, 0.45, WOOD, desc="a wooden bench")
at.prop("bench_2", -4.0, -3.0, 2.0, 0.6, 0.45, WOOD, desc="a wooden bench, a coat left on it")
at.prop("ficus_1", -5.3, 5.8, 0.9, 0.9, 1.8, PLANT, shape="cylinder", desc="a dead ficus in a steel pot")
at.prop("ficus_2", 1.5, 5.8, 0.9, 0.9, 1.8, PLANT, shape="cylinder", desc="a dead ficus in a steel pot")
at.light(-3.0, 3.0, AMBER, power=150, energy=0.6, y=0.3)
at.light(3.0, -4.0, AMBER, power=150, energy=0.6, y=0.3)
at.light(0, 0, [0.6, 0.65, 0.75], power=400, energy=0.7, range_=14)
at.enemy("zombie", -2.5, 2.0, yaw=90, patrol=[[-3.5, 4.5], [-3.0, -4.0]])
at.enemy("zombie", 1.2, 2.8, yaw=180, id="at_fountain", down=True, wake_sees=True)
at.enemy("grey_guard", 2.2, -3.5, yaw=0)
at.enemy("grey_runner", -4.0, 5.0, yaw=180, id="at_runner", off=True)
at.on({"on": "enter_room"}, spawn_enemy("at_runner"), cond=[var("mt_lift_open")], once=True, name="Later, a runner comes down from the cable")
at.see = {
    "a": "From high on the west wall, north of centre, looking east across the atrium: ropes of hanging cable in the foreground, the dry fountain and its spire on the right, the mezzanine and the doors to the office floor ahead on the north side, the escalator climbing the east side.",
    "b": "From high on the east wall, south of centre, looking west: the glass doors to the lobby (left), the mezzanine and the office floor doors on the right, the fountain under its curtains of cable in the middle, the ficus and benches and the service stair door on the far west wall.",
    "c": "From high in the south-west corner, looking east and north: the cable ropes on the left, the lobby doors ahead on the south wall, a bench, the fountain, a dead ficus, the mezzanine and the office floor doors far off on the left, the escalator on the far east side.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north the length of the atrium: the hanging cable, the service stair door and a bench on the left, the fountain in the middle, the escalator on the right, the mezzanine and the office floor doors on the far north wall.",
}

# --- The office floor -------------------------------------------------------------------------
eh = elevator_hall
eh.prop("public_lift", -3.8, -2.96, 1.4, 0.06, 2.4, STEEL, block=False, desc="a public lift, its doors forced apart, black cable pouring out of the shaft")
eh.prop("cable_spill", -3.2, -1.8, 2.6, 2.0, 0.4, CABLE, desc="a mound of Greywire cable spilled across the floor from the public lift")
eh.prop("key_panel", 0.3, -2.94, 0.4, 0.08, 0.5, BRASS, y=1.1, block=False, desc="a brass panel beside the private lift with two key slots")
eh.prop("bench", 1.5, 2.4, 2.0, 0.5, 0.45, DARK, desc="a black leather bench")
eh.prop("art", 0.0, 2.96, 2.4, 0.04, 1.2, [0.4, 0.3, 0.5], y=1.0, block=False, desc="a big abstract canvas, slashed")
eh.light(-2.5, 0, COLD, power=180, energy=0.7)
eh.light(2.5, 0, COLD, power=180, energy=0.6)
eh.enemy("grey_guard", 2.0, 0.5, yaw=-90, patrol=[[-1.5, 0.8], [3.5, 0.8]])
eh.on(when_door("to_mt_rnd_lab"), unlock("to_mt_rnd_lab"), setv("mt_lift_open"), sound("room/key_turn.mp3"),
      msg("Two keys, two turns. The brass doors slide open. The lift goes up as far as the labs."), stop(),
      cond=[door_locked("to_mt_rnd_lab"), has("exec_key", 2)], name="The private lift: both executive keys")
eh.on(when_door("to_mt_rnd_lab"), msg("One key turns. The second slot is still empty."), stop(), cond=[door_locked("to_mt_rnd_lab"), has("exec_key")])
eh.on(when_door("to_mt_rnd_lab"), msg("The private lift. Two key slots: EXECUTIVE ACCESS, TWO KEYS REQUIRED."), stop(), cond=[door_locked("to_mt_rnd_lab")])
look_at(eh, "public_lift", "The shaft is solid cable, as far up as I can see. Nobody is taking this lift.")
eh.see = {
    "a": "From high in the south-west corner, looking north-east: the glass doors to the offices just below on the left, the forced public lift and its spill of cable, the brass private lift and its key panel ahead, the archive door further along the north wall, the boardroom doors on the east wall (right), the bench on the right.",
    "b": "From high in the south-east corner, looking north-west: the boardroom doors below on the right, the bench on the left, the archive door, the brass private lift and its key panel ahead, the cable spill and the forced public lift far off, the glass doors to the offices on the west wall.",
}

of = offices
for i, (x, z) in enumerate(((-0.5, 0.0), (3.0, 0.0), (-0.5, 2.6), (3.0, 2.6))):
    of.prop(f"desks_{i}", x, z, 2.8, 1.6, 0.75, WHITE, desc="a block of four white cubicle desks with dead monitors, papers and cups")
of.prop("windows", 0, -4.47, 12, 0.06, 2.6, GLASS, y=0.2, block=False, desc="floor-to-ceiling windows: the storm, and Lowtide's neon far below")
of.prop("glass_s", -4.75, -1.0, 2.5, 0.06, 2.6, GLASS, glass=True, desc="the manager's office's glass wall")
of.prop("glass_e", -2.5, -2.75, 0.06, 3.5, 2.6, GLASS, glass=True, desc="the manager's office's glass wall, a sticky note on it")
of.prop("manager_desk", -4.6, -3.6, 1.8, 0.8, 0.78, WOOD, desc="the floor manager's desk, a drawer with a keypad lock")
of.prop("cooler", 5.6, -3.8, 0.4, 0.4, 1.3, [0.6, 0.75, 0.85], desc="a water cooler")
of.prop("printer", 5.4, 3.6, 1.0, 0.7, 1.0, WHITE, desc="a big office printer, paper spilled")
of.prop("floor_cable", 1.2, -2.5, 2.0, 1.2, 0.3, CABLE, block=False, desc="Greywire cable bursting up through the floor tiles")
of.light(-4.4, -2.8, WARM, power=120, energy=0.6, y=2.4)
of.light(1.2, 1.2, COLD, power=250, energy=0.7, range_=9)
of.enemy("zombie", -0.5, 1.2, yaw=180, id="of_desk1", down=True, wake_sees=True)
of.enemy("zombie", 3.0, 1.3, yaw=0, id="of_desk2", down=True, wake_sees=True)
of.enemy("zombie", 1.2, -1.6, yaw=90, patrol=[[-1.5, -1.6], [5.0, -1.6]])
of.enemy("grey_runner", 5.0, 1.3, yaw=-90)
of.item("magazine", 3.0, 2.6, y=0.75, yaw=50)
of.panels["desk_pad"] = {"type": "keypad", "code": "5527"}
of.on(when_prop("manager_desk"), {"do": "panel", "panel": "desk_pad"}, cond=[var("mt_desk_open", neg=True)])
of.on({"on": "panel_solved", "panel": "desk_pad"}, setv("mt_desk_open"), sound("room/drawer.mp3"), {"do": "offer", "item": "exec_key"}, setv("mt_desk_key"))
of.on(when_prop("manager_desk"), {"do": "offer", "item": "exec_key"}, setv("mt_desk_key"), cond=[var("mt_desk_open"), var("mt_desk_key", neg=True)])
of.on(when_prop("manager_desk"), read("CONTAINER_EMPTY", note=False), cond=[var("mt_desk_key")])
note(of, "glass_e", "A sticky note on the glass, facing in:\n\n_\"Desk lock is my staff number. If you need the board's spare key, you can ask me for it like a grown-up. - R. Achterberg, Floor Manager\"_", preview="sticky")
of.see = {
    "a": "From high in the south-west corner, looking north-east: the manager's glass office ahead with the desk inside, the blocks of cubicle desks on the right, the cable bursting through the floor, the window wall and the storm beyond, the burning bin and the water cooler far off on the right.",
    "b": "From high over the south wall, east of centre, looking north: the cubicle desks below, the burning bin and the water cooler on the right, the cable through the floor, the window wall ahead, the manager's glass office on the far left.",
    "c": "From high in the south-east corner, looking north-west: the doors to the elevator hall just below on the right, the cubicle desks, the burning bin, the cable through the floor, the window wall, and the manager's glass office in the far north-west corner (left).",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north over the whole floor: the four blocks of desks, the manager's glass office on the left, the doors to the elevator hall and the burning bin on the right, the window wall and the storm ahead.",
}

br = boardroom
br.prop("table", 0.3, 0, 5.0, 1.6, 0.76, DARK, desc="a long table of black stone")
for i, x in enumerate((-1.6, -0.3, 1.0, 2.3)):
    br.prop(f"chairs_n{i}", x, -1.25, 0.6, 0.6, 1.1, [0.2, 0.12, 0.08], desc="a leather chair, a grey board member cabled into it")
    br.prop(f"chairs_s{i}", x, 1.25, 0.6, 0.6, 1.1, [0.2, 0.12, 0.08], desc="a leather chair, its occupant slumped in cable")
br.prop("head_chair", 3.6, 0, 0.7, 0.7, 1.3, [0.2, 0.12, 0.08], desc="the chairman's high-backed chair at the table's head")
br.prop("screen", 4.46, 0, 0.06, 2.8, 1.5, SCREEN, y=0.9, emit=2, block=False, desc="a wall screen looping Orison's logo")
br.prop("window", 0, -3.47, 9, 0.06, 2.4, GLASS, y=0.4, block=False, desc="the window wall, the storm beyond")
br.prop("cabinet", -3.6, 3.0, 1.4, 0.6, 1.0, WOOD, desc="a drinks cabinet, decanters smashed")
br.light(0.3, 0, WARM, power=200, energy=0.8, y=2.4)
br.enemy("hollow_elite", 3.4, 1.3, yaw=-90, id="board_elite")
br.enemy("zombie", -0.95, -2.3, yaw=180, id="board_member", down=True, wake_sees=True)
br.on({"on": "enemy_sees", "enemy": "board_elite"}, msg("At the head of the table, a Hollow rises. The board's spare key hangs at its neck."), once=True)
br.on({"on": "enemy_dead", "enemy": "board_elite"}, give("exec_key"), sound("room/key_pickup.mp3"),
      msg("I take the key from the Hollow's neck. An executive lift chip."), once=True, name="The Hollow elite's executive key")
br.see = {
    "a": "From high in the south-west corner, looking north-east: the doors to the elevator hall just below on the left, the long black table and its rows of cabled board members, the chairman's chair and the looping wall screen on the right, the window wall and the storm ahead.",
    "b": "From high in the south-east corner, looking north-west: the wall screen and the chairman's chair just below, the table and its rows of cabled occupants, the doors to the elevator hall on the left, the window wall and the storm beyond.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north: the backs of the south row of chairs below, the table, the chairman's chair and the wall screen on the right, the doors to the elevator hall on the left, the window wall ahead.",
}

ac = archive
for i, x in enumerate((-1.2, 1.2)):
    ac.prop(f"shelves_{i}", x, -1.6, 0.9, 4.0, 2.4, STEEL, desc="a tall rolling steel shelf of grey file boxes")
ac.prop("desk", -1.6, 2.4, 1.6, 0.8, 0.76, WOOD, desc="a reading desk with a green-shaded lamp and an open file")
ac.prop("noor_file", -1.6, 2.4, 0.4, 0.3, 0.03, WHITE, y=0.76, block=False, desc="an open personnel file on the desk, half its lines blacked out")
ac.prop("door_log", 1.4, 3.95, 0.5, 0.06, 0.4, SCREEN, y=1.2, emit=2, block=False, desc="the archive's access terminal beside the door, its screen showing the door log")
ac.prop("boxes", 1.6, 2.0, 1.2, 1.0, 0.5, [0.45, 0.45, 0.42], desc="toppled file boxes, papers across the floor")
ac.light(-1.6, 2.4, [0.8, 1.0, 0.7], power=100, energy=0.8, y=1.2)
ac.enemy("relapse", 0.0, -2.5, yaw=180, id="ar_relapse", down=True)
ac.area("stacks", -3.0, -4.0, 3.0, -0.8)
ac.on({"on": "enter_area", "area": "stacks"}, wake("ar_relapse"), once=True)
ac.on({"on": "enemy_dead", "enemy": "ar_relapse"}, msg("Another one with my face. It was reading the files, like me."), once=True)
note(ac, "door_log", "RECORDS: DOOR LOG, LAST TEN ENTRIES.\n\n_\"VEY H. (EXEC) / ACHTERBERG R. #5527 / ACHTERBERG R. #5527 / SECURITY OVERRIDE / ACHTERBERG R. #5527 / VEY H. (EXEC) / [NO BADGE] / [NO BADGE] / [NO BADGE] / [NO BADGE]\"_\n\nWhatever came in last didn't need a badge.", preview="screen")
note(ac, "noor_file", "A personnel file, PROJECT TENANT, open at its first page:\n\n_\"NAME: NOOR ████████\nSTATUS: ████████ (see addendum)\nASSIGNED: The Lazaret, B4. Clearance ██\nINTAKE / START DATE: 14 March\nCONSENT: on file. Witnessed: H. Vey\nNOTES: ███████████████████████. Selected for continuity of ██████. ██████ has no next of kin.\"_\n\nThe addendum has been torn out. Noor. The name sits in my mouth like it's been there before.")
ac.on(when_prop("noor_file"), msg("Noor. I say it out loud. Nothing answers, but it doesn't feel wrong."), cond=[var("mt_noor_named", neg=True)])
ac.on(when_prop("noor_file"), setv("mt_noor_named"))
ac.aisles([(-3.0, -1.2, -2.3), (-1.2, 1.2, 0.0), (1.2, 3.0, 2.3)])
ac.see = {
    "a": "From high on the south wall at its west end, looking straight north up the west aisle: the reading desk with the open file under its green lamp just below on the right, then the aisle between the west wall and the first tall rolling shelf of grey file boxes, narrowing into darkness at the north wall.",
    "b": "From high over the door in the middle of the south wall, looking straight north up the middle aisle: the toppled file boxes and spilled papers below, then the aisle between the two tall shelves of file boxes, a long dark slot to the north wall.",
    "c": "From high on the south wall at its east end, looking straight north up the east aisle: the access terminal beside the door just below on the left, the toppled boxes, then the aisle between the second shelf and the east wall, fading into darkness.",
}

# --- The labs -----------------------------------------------------------------------------------
rl = rnd_lab
rl.prop("bench_1", -1.5, 1.5, 3.0, 0.9, 0.92, WHITE, desc="a white lab bench with blade prototypes and tools")
rl.prop("bench_2", 2.0, 1.5, 2.6, 0.9, 0.92, WHITE, desc="a white lab bench, a smashed microscope on it")
rl.prop("cleanroom", -3.2, -2.3, 3.4, 3.2, 2.6, GLASS, glass=True, desc="a glass clean room in the north-west corner, its door cracked")
rl.prop("frame", 1.0, -2.6, 1.2, 0.8, 2.4, STEEL, desc="a steel frame holding a Hollow upright, cables plugged into its spine")
rl.prop("blade_rack", 4.7, -2.5, 0.4, 1.8, 1.6, STEEL, desc="a rack of forearm blades on the east wall")
rl.prop("whiteboard", -2.2, 3.96, 2.0, 0.04, 1.1, WHITE, y=1.0, block=False, desc="a whiteboard of diagrams: a body, a mind, an arrow between them crossed out")
rl.prop("vent_cable", 3.0, 3.0, 1.5, 1.5, 0.8, CABLE, y=2.7, block=False, desc="Greywire cable growing in through a ceiling vent")
rl.light(-1.0, 0.5, COLD, power=280, energy=1.0)
rl.light(2.5, -1.5, COLD, power=200, energy=0.8)
rl.enemy("hollow_stalker", 1.0, -1.8, yaw=0, id="frame_hollow", down=True)
rl.enemy("hollow_stalker", -1.5, 3.0, yaw=180, id="rl_stalker", off=True)
rl.area("frame_near", -1.0, -4.0, 4.0, -0.5)
rl.on({"on": "enter_area", "area": "frame_near"}, wake("frame_hollow"), msg("The cables pop out of its spine one by one. It steps down off the frame."), once=True)
rl.on({"on": "enter_room"}, spawn_enemy("rl_stalker"), cond=[var("mt_cooled")], once=True, name="Once the cooling runs, a stalker comes back down")
rl.on({"on": "enter_room"}, msg("The lift grinds to a halt. Above the labs, the shaft is solid cable."), once=True)
note(rl, "whiteboard", "Diagrams in three colours of marker. A body labelled VESSEL, a mind labelled PATRON, and an arrow between them, crossed out and redrawn four times. Under it:\n\n_\"Hollows are obedient because they are EMPTY. Stop calling them failures. They are furniture until the right mind moves in.\"_")
rl.see = {
    "a": "From high in the south-west corner, looking north-east: the two lab benches on the right, the glass clean room ahead in the north-west corner, the Hollow in its steel frame, the vat hall's pressure door on the north wall, the blade rack and the service stair door on the east wall (right).",
    "b": "From high in the south-east corner, looking north-west: cable growing through the ceiling vent just above, the service stair door below on the right, the benches, the blade rack on the right, the Hollow's frame and the pressure door ahead, the clean room and the private lift's doors on the far west side (left).",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north: the two benches below, the clean room on the left, the Hollow in its frame in the middle, the blade rack on the right, the pressure door to the vats on the far wall.",
}

hv = hollow_vats
for row, x in enumerate((-3.0, 3.0)):
    for i, z in enumerate((-3.5, -0.5, 2.5)):
        empty = (row * 3 + i) in (1, 3, 5)
        hv.prop(f"vat_{row}{i}", x, z, 1.4, 1.0, 2.6, GLASS, y=0.4, glass=not empty, block=False,
                desc="an empty, open glass coffin, amber fluid dripping from it" if empty else "an upright glass coffin, a Hollow asleep in amber fluid")
        hv.prop(f"vat_{row}{i}_base", x, z, 1.6, 1.2, 0.4, STEEL, desc="a coffin's steel plinth")
hv.prop("feeds", 0, -0.5, 7.0, 0.4, 0.3, CABLE, y=4.4, block=False, desc="feed lines and cable running up into the dark")
hv.prop("roots", 0, 1.0, 2.5, 8.0, 0.15, CABLE, block=False, desc="roots of Greywire cable along the floor between the rows")
hv.prop("fluid", 0, -1.0, 2.0, 3.0, 0.01, AMBER, block=False, desc="spilled amber fluid pooled on the floor")
hv.prop("terminal", 4.6, 5.0, 0.5, 0.8, 1.1, DARK, desc="a production terminal by the door, its screen lit")
hv.prop("terminal_screen", 4.45, 5.0, 0.06, 0.6, 0.4, SCREEN, y=1.1, emit=2, block=False, desc="the terminal's screen")
hv.light(-3.0, -0.5, AMBER, power=220, energy=1.0, y=2.0)
hv.light(3.0, -0.5, AMBER, power=220, energy=1.0, y=2.0)
hv.enemy("hollow_stalker", -1.8, 1.0, yaw=90, id="hv_1", down=True)
hv.enemy("hollow_stalker", 1.8, -2.0, yaw=-90, id="hv_2", down=True)
hv.enemy("hollow_stalker", -1.5, -4.5, yaw=180, id="hv_3", down=True)
hv.area("row_mid", -2.3, -1.5, 2.3, 3.5)
hv.area("row_far", -2.3, -6.0, 2.3, -1.5)
hv.on({"on": "enter_area", "area": "row_mid"}, wake("hv_1"), sound("room/vat_open.mp3"), once=True)
hv.on({"on": "enter_area", "area": "row_far"}, wake("hv_2"), wake("hv_3"), sound("room/vat_open.mp3"), once=True)
note(hv, "terminal", "VESSEL PRODUCTION LOG:\n\n_\"VESSEL 1: upload failed. Retained as warden (the FIRST).\nVESSELS 2-61: upload failed. Retained as staff.\nTENANT: upload not attempted. Awaiting a living mind to break it in.\"_\n\nBreak it in. That's what the training was.", preview="screen")
hv.see = {
    "a": "From high on the west wall, north of centre, looking east across the hall: the feed lines overhead, the stair door up to the servers on the left, cable roots and spilled amber fluid on the floor, the east row of glass coffins (one empty) on the right.",
    "b": "From high on the east wall, south of centre, looking west: the nearest coffins of the east row on the right, the feed lines, the roots and fluid on the floor, the west row of coffins ahead, sleeping Hollows and empty ones, the stair door to the servers on the far north wall (right).",
    "c": "From high in the south-west corner, looking east: the nearest coffin of the west row on the left, the door to the lab ahead, the roots and fluid, the east row of coffins and the production terminal glowing by the south-east wall.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north between the two rows of coffins: the feed lines, the cable roots and the amber fluid down the middle, the stair door to the servers on the far north wall.",
}

# --- The server floor -------------------------------------------------------------------------
sf = server_floor
for i, x in enumerate((-2.5, 1.0, 4.0)):
    sf.prop(f"racks_{i}", x, 0.5, 1.0, 6.0, 2.4, DARK, desc="a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable")
sf.prop("floor_cable", 0, 4.0, 10.0, 1.0, 0.25, CABLE, block=False, desc="cables thick as arms across the raised floor")
sf.prop("heat_display", 1.3, -5.96, 0.6, 0.04, 0.35, EMERGENCY, y=1.5, emit=2, block=False, desc="the blast door's HEAT LOCK display, red (green in the 'cooled' variant)")
sf.prop("nest", -5.6, -1.0, 0.8, 2.4, 2.8, CABLE, block=False, desc="a nest of cable on the west wall around the relay node, glowing cyan")
sf.prop("terminal", 5.6, -4.5, 0.5, 0.8, 1.1, DARK, desc="a maintenance terminal")
relay_node(sf, -5.0, -1.0, yaw=90, tank=(-3.65, 1.0, -90), chair=(-3.85, 2.4))
sf.light(0, 0, EMERGENCY, power=220, energy=0.8, range_=10)
sf.light(-5.0, -1.0, NEON_CYAN, power=120, energy=0.9, y=1.2)
sf.enemy("zombie", -0.8, 2.5, yaw=0, patrol=[[-0.8, 4.5], [-0.8, -3.5]])
sf.enemy("zombie", 2.5, -4.0, yaw=180, id="sf_tech", down=True, wake_sees=True)
sf.enemy("grey_runner", 5.2, 4.5, yaw=-90, id="sf_runner", off=True)
sf.on({"on": "enter_room"}, backdrop("cooled"), spawn_enemy("sf_runner"), cond=[var("mt_cooled")], name="Cooled: the shimmer is gone, and something came up with the cold")
sf.on(when_door("to_mt_choir_antechamber"), msg("The blast door is too hot to touch. HEAT LOCK: SERVER CORE OVER TEMPERATURE. RESTART COOLING."), stop(),
      cond=[door_locked("to_mt_choir_antechamber")])
note(sf, "terminal", "A maintenance ticket, never closed:\n\n_\"Chillers tripped again. The racks up here don't belong to us any more, they belong to the cable, and the cable runs HOT. Heat lock has sealed the stair to 70. Restart the plant per the chart on its wall. Do NOT open PRIMARY first.\"_", preview="screen")
sf.aisles([(-6.0, -2.5, -4.5), (-2.5, 1.0, -0.75), (1.0, 4.0, 2.5), (4.0, 6.0, 5.25)])
_unused_sf_see = {
    "a": "From high on the west wall, north of centre, looking east: the cable-wrapped server rows on the right, the blast door with its red HEAT LOCK display on the north wall (ahead, left), the cooling plant door on the east wall, the maintenance terminal far off. Variant 'cooled': no shimmer, cold blue light, the display green.",
    "b": "From high on the east wall, south of centre, looking west: the server rows, the cables thick as arms across the floor on the left, the blast door and its HEAT LOCK display on the right, the relay node glowing cyan in its nest of cable on the far west wall. Variant 'cooled': cold blue light, the display green.",
    "c": "From high in the south-west corner, looking east: the west server row on the left, the stair door to the vats ahead on the south wall, the cables across the floor, the far rows, the HEAT LOCK display (left) and the cooling plant door far off. Variant 'cooled' as above.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north over the whole floor: the cables across the floor below, the three cable-wrapped server rows, the relay node's glowing nest on the left, the terminal on the right, the blast door and its HEAT LOCK display on the far north wall. Variant 'cooled' as above.",
}
sf.see = {
    "a": "From high on the south wall at its west end, looking straight north up the west aisle: the cables thick as arms across the floor below, then the aisle between the west wall and the first cable-wrapped server row, the relay node glowing cyan in its nest of cable on the west wall (left), the north wall far off. Variant 'cooled': no heat shimmer, cold blue light.",
    "b": "From high on the south wall west of the stair door, looking straight north up the aisle between the first and second server rows: cables across the floor below, the two rows of black racks wrapped in Greywire like ivy, blue status lights under the cable, and at the far end the blast door with its red HEAT LOCK display. Variant 'cooled': cold blue light, the display green.",
    "c": "From high on the south wall east of the stair door, looking straight north up the aisle between the second and third server rows: the racks close on both sides, and the HEAT LOCK display's red glow far off on the left. Variant 'cooled' as above.",
    "d": "From high on the south wall at its east end, looking straight north up the east aisle: the third server row on the left, the cooling plant door on the east wall (right), the maintenance terminal at the far end. Variant 'cooled' as above.",
}

cp = cooling
cp.prop("chiller_1", -2.3, 0.8, 2.0, 2.0, 4.0, [0.3, 0.4, 0.5], shape="cylinder", desc="a tall chiller tower, frost-streaked steel")
cp.prop("chiller_2", 2.0, 2.2, 2.0, 2.0, 4.0, [0.3, 0.4, 0.5], shape="cylinder", desc="a second chiller tower")
cp.prop("pipes", 0, -4.1, 8.0, 0.6, 0.6, [0.2, 0.3, 0.6], y=2.6, block=False, desc="insulated pipes along the north wall, painted blue and red")
cp.prop("valve_plate", 0, -4.47, 6.6, 0.04, 0.4, WHITE, y=2.0, block=False, desc="stencilled labels over the three valve wheels: PRIMARY, BYPASS, RETURN")
cp.prop("chart", -4.46, -1.0, 0.04, 1.2, 0.9, WHITE, y=1.2, block=False, desc="a laminated restart chart on the west wall")
cp.prop("grating", 1.0, -1.5, 3.0, 2.0, 0.01, DARK, block=False, desc="steel grating over a coolant sump")
cp.prop("split_pipe", 3.8, -1.0, 0.4, 3.0, 0.4, RUST, y=1.6, block=False, desc="a split pipe on the east wall, hissing steam")
cp.mesh("valve_primary", "valve_wheel", -2.5, -4.1, y=0.0, yaw=180, state="shut")
cp.mesh("valve_bypass", "valve_wheel", 0.0, -4.1, y=0.0, yaw=180, state="shut")
cp.mesh("valve_return", "valve_wheel", 2.5, -4.1, y=0.0, yaw=180, state="shut")
cp.emitter("steam", "smoke", 3.7, -1.0, y=1.6, normal=(-1, 0, 0))
cp.light(0, -2.0, AMBER, power=180, energy=0.8)
cp.light(-3.0, 3.0, EMERGENCY, power=120, energy=0.6)
cp.enemy("grey_brute", 0.5, 0.5, yaw=180, id="cp_brute")
cp.item("blodex", -3.8, 3.8, yaw=30)
cp.item("magazine", 3.5, 3.8, yaw=-60)
note(cp, "chart", "RESTART AFTER A HEAT TRIP:\n\n_\"1. Open BYPASS.\n2. Open RETURN.\n3. Open PRIMARY.\nIn that order ONLY. A valve opened out of turn trips the plant and every valve slams shut.\"_", preview="diagram")
order = ["valve_bypass", "valve_return", "valve_primary"]
reset = [state(v, "shut") for v in order] + [setv("mt_cool_step", 0), sound("room/steam_hiss.mp3"), {"do": "emitter_on", "emitter": "vent", "room": ""},
                                              msg("A shriek of steam. The plant trips, and every valve slams shut again."),
                                              {"do": "wait", "seconds": 2.5}, {"do": "emitter_off", "emitter": "vent", "room": ""}]
for n, v in enumerate(order):
    cp.on(when_mesh(v), state(v, "open"), addv("mt_cool_step"), sound("room/valve_turn.mp3"), msg("The wheel turns, stiff, then free. Coolant thumps into the pipe."), stop(),
          cond=[mesh_is(v, "shut"), var("mt_cool_step", "==", n), var("mt_cooled", neg=True)])
    cp.on(when_mesh(v), *reset, stop(), cond=[mesh_is(v, "shut"), var("mt_cooled", neg=True)])
    cp.on(when_mesh(v), msg("It's open."), cond=[mesh_is(v, "open")])
cp.on({"on": "var", "var": "mt_cool_step"}, setv("mt_cooled"), unlock("to_mt_choir_antechamber", "mt_server_floor"), sound("room/chillers_start.mp3"),
      msg("The chillers shudder and roar. Somewhere upstairs a heat lock clunks open."), cond=[var("mt_cool_step", ">=", 3), var("mt_cooled", neg=True)],
      once=True, name="Cooling restarted: the heat lock releases")
cp.see = {
    "a": "From high on the west wall, halfway along, looking north-east: the blue and red pipes and the three valve wheels under their stencilled labels on the north wall (left), the sump grating, the split pipe steaming on the east wall, the second chiller tower on the right.",
    "b": "From high in the south-east corner, looking north-west: the second chiller tower just below, the sump grating and the three valve wheels under the pipes on the right, the first chiller, the door to the server floor and the restart chart on the far west wall.",
}

# --- The top --------------------------------------------------------------------------------------
an = antechamber
an.prop("cable_w", -4.6, -2.5, 0.8, 4.0, 4.5, CABLE, desc="thick braids of Greywire cable covering the west wall")
an.prop("cable_e", 4.6, 2.8, 0.8, 3.5, 4.5, CABLE, desc="braids of cable covering the east wall")
an.prop("mound_1", -2.5, 2.8, 1.8, 1.4, 1.0, CABLE, desc="a soft black mound of cable that was once a sofa")
an.prop("mound_2", 2.6, -2.8, 1.4, 1.4, 1.2, CABLE, desc="a mound of cable over what was a reception desk")
an.prop("loops", 0, 0, 7.0, 7.0, 1.0, CABLE, y=3.8, block=False, desc="loops of cable hanging from the ceiling")
an.prop("seams", 0, -4.96, 2.2, 0.04, 3.6, NEON_CYAN, y=0.2, emit=2, block=False, desc="cyan light pulsing along the seams of the Choir's doors")
an.prop("red_lamp", 4.96, 0, 0.04, 0.3, 0.3, EMERGENCY, y=2.6, emit=3, block=False, desc="a red lamp over the east doors")
an.prop("marble", 0, 0, 10, 10, 0.01, [0.06, 0.06, 0.07], block=False, desc="black marble floor, cable roots across it")
an.light(0, -3.0, NEON_CYAN, power=200, energy=0.8)
an.light(4.0, 0, EMERGENCY, power=100, energy=0.5, y=2.5)
an.enemy("relapse_elder", 0.0, -2.0, yaw=0, id="an_elder")
an.enemy("hollow_stalker", -2.0, 1.0, yaw=90, patrol=[[-3.0, 1.5], [3.0, 1.5]])
an.on({"on": "enemy_sees", "enemy": "an_elder"}, msg("An old Relapse, its cable gone white. It wears my face like a mask it's tired of."), once=True)
item_door(an, "to_mt_arena", "vey_badge")
an.on(when_door("to_mt_choir"), msg("The Choir's doors won't move. Something on the other side of the badge door is holding the seal."), stop(),
      cond=[door_locked("to_mt_choir")])
an.see = {
    "a": "From high on the west wall, halfway along, looking north-east: loops of cable hanging from the ceiling, the black marble and its cable roots, the Choir's tall doors with their pulsing cyan seams (left), the cable mound that was a desk, the black badge doors under their red lamp on the east wall (right).",
    "b": "From high in the south-east corner, looking north-west: the blast door down to the servers on the left, the hanging loops, the cable mounds, the Choir's tall doors on the right, the door to Vey's office and the cable-braided west wall far off ahead.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north: the hanging loops, the sofa-mound on the left, Vey's office door on the west wall (left), the badge doors under the red lamp on the east wall (right), the Choir's tall doors on the far north wall.",
}

vo = vey_office
vo.prop("desk", 0.5, -0.8, 2.6, 1.1, 0.78, WOOD, desc="a wide desk of pale wood and steel, a journal and a framed photo on it")
vo.prop("journal", 0.0, -0.8, 0.3, 0.22, 0.04, [0.3, 0.1, 0.1], y=0.78, block=False, desc="Vey's leather journal")
vo.prop("photo", 1.2, -1.0, 0.2, 0.05, 0.25, WHITE, y=0.78, block=False, desc="a framed photo of a girl in a garden")
vo.prop("chair", 0.5, -1.8, 0.7, 0.7, 1.2, DARK, desc="a high-backed chair")
vo.prop("window", 0, -3.47, 9, 0.06, 3.4, GLASS, y=0.2, block=False, desc="the window wall, the roof garden and the storm beyond")
vo.prop("books", 1.5, 3.2, 3.6, 0.5, 2.6, WOOD, desc="shelves of real paper books")
vo.prop("painting", -4.46, 0.5, 0.04, 1.4, 1.1, [0.5, 0.45, 0.35], y=1.1, block=False, desc="a painting of a child among lavender, the wall safe behind it")
vo.prop("strands", 4.3, 1.1, 0.3, 0.8, 1.5, CABLE, block=False, desc="a few strands of cable creeping in at the door")
vo.light(0.5, -0.8, WARM, power=150, energy=0.8, y=1.4)
vo.light(-3.0, 1.5, WARM, power=120, energy=0.5)
vo.panels["vey_safe"] = {"type": "keypad", "code": "6271"}
vo.on(when_prop("painting"), {"do": "panel", "panel": "vey_safe"}, cond=[var("mt_safe_open", neg=True)])
vo.on({"on": "panel_solved", "panel": "vey_safe"}, setv("mt_safe_open"), sound("room/safe_open.mp3"), {"do": "offer", "item": "vey_badge"}, setv("mt_badge_taken"))
vo.on(when_prop("painting"), {"do": "offer", "item": "vey_badge"}, setv("mt_badge_taken"), cond=[var("mt_safe_open"), var("mt_badge_taken", neg=True)])
vo.on(when_prop("painting"), read("Behind the painting, the empty safe. Just a child's drawing taped inside the door.", note=False), cond=[var("mt_badge_taken")])
note(vo, "journal", "Vey's journal, the last page in a careful hand:\n\n_\"The safe opens to the years Lise had: when she came, when she went, two digits each. I wanted a number I could never forget. Everything else of mine is going into the Choir. That part stays here.\"_")
look_at(vo, "photo", "A girl in a garden with a lot of sky behind her. On the frame, engraved: L.")
vo.see = {
    "a": "From high in the south-west corner, looking north-east: the painting over the safe on the west wall just below (left), the wide desk with the journal and photo and its chair, the window wall with the glass doors to the roof garden and the storm, the door to the antechamber on the east wall (right).",
    "b": "From high in the south-east corner, looking north-west: the door to the antechamber just below on the right, the desk with the photo and journal and its chair, the window wall and the glass doors to the roof garden ahead, the painting on the west wall (left).",
}

rg = roof_garden
rg.prop("balustrade_n", 0, -4.96, 12, 0.06, 1.6, GLASS, block=False, desc="the tall glass balustrade, the storm and the city's lights far below beyond it")
rg.prop("balustrade_w", -5.96, 0, 0.06, 10, 1.6, GLASS, block=False, desc="the glass balustrade, rain sheeting down it, cable climbing it")
rg.prop("balustrade_e", 5.96, 0, 0.06, 10, 1.6, GLASS, block=False, desc="the glass balustrade, lightning beyond")
rg.prop("bed_w", -3.8, -1.0, 2.4, 4.0, 0.6, [0.25, 0.2, 0.15], desc="a raised bed of dead lavender, Greywire rooted in it")
rg.prop("bed_e", 3.0, 2.5, 3.0, 2.0, 0.6, [0.25, 0.2, 0.15], desc="a raised bed of dead grass")
rg.prop("tree", 0.5, -2.8, 0.5, 0.5, 4.0, WOOD, shape="cylinder", desc="a dead cherry tree, its branches bare and dripping")
rg.prop("memorial", 0.5, -1.9, 1.0, 0.5, 0.9, CONCRETE, desc="a small stone memorial under the tree with a brass plaque")
rg.prop("nest", 5.3, -2.0, 1.0, 2.0, 2.4, CABLE, block=False, desc="a nest of cable against the east balustrade around the relay node, glowing cyan")
rg.prop("paths", 0, 1.0, 2.0, 7.0, 0.01, CONCRETE, block=False, desc="wet paved paths")
relay_node(rg, 4.8, -2.0, yaw=-90, tank=(5.3, 0.15, -90), chair=(5.18, 1.12))
rg.light(4.8, -2.0, NEON_CYAN, power=150, energy=1.0, y=1.2)
rg.light(0, 0, [0.6, 0.7, 0.9], power=300, energy=0.6, range_=12)
rg.item("blodex", -3.0, 3.5, yaw=10)
rg.item("magazine", 3.0, 4.0, yaw=-30)
note(rg, "memorial", "A brass plaque, polished where a thumb has rubbed it:\n\n_\"LISE VEY\n2162 - 2171\nShe asked for a garden at the top of the world.\"_", preview="plaque")
rg.see = {
    "a": "From high in the south-west corner, looking north-east: the west glass balustrade and the storm beyond, the lavender bed, the wet paths on the right, the dead cherry tree and its memorial, the relay node in its nest against the east balustrade far right, the north balustrade and the city far below.",
    "b": "From high over the south side, east of centre, looking north: the wet paths below, the relay node glowing in its nest on the right, the cherry tree and its memorial ahead, the lavender bed on the left, the storm beyond the north balustrade.",
    "c": "From high in the south-east corner, looking north-west: the east balustrade with lightning beyond, the relay node in its nest, the paths, the cherry tree and memorial, the lavender bed and the west balustrade far off (left).",
}

ar = arena
ar.prop("floor_ring", 0, 0, 9.0, 9.0, 0.01, [0.08, 0.08, 0.09], shape="cylinder", block=False, desc="the round sunken fighting floor of scarred black stone, blade marks across it")
ar.prop("tiers_n", 0, -5.9, 12.0, 2.0, 1.4, [0.15, 0.15, 0.17], desc="tiers of empty seats along the north side")
ar.prop("tiers_s", 0, 5.9, 12.0, 2.0, 1.4, [0.15, 0.15, 0.17], desc="tiers of empty seats along the south side")
ar.prop("tiers_e", 5.9, 0, 2.0, 8.0, 1.4, [0.15, 0.15, 0.17], desc="tiers of seats on the east side, cable spilling down them")
ar.prop("dome_ribs", 0, 0, 13, 13, 0.4, STEEL, y=7.5, block=False, desc="the dome's steel ribs far above, cable grown through them")
ar.prop("ropes", 2.0, -1.0, 4.0, 4.0, 4.0, CABLE, y=3.8, block=False, desc="long ropes of cable hanging from the dome")
ar.light(0, 0, [1.0, 0.98, 0.95], power=600, energy=1.6, range_=14, y=7.5)
ar.light(-5.5, 0, NEON_CYAN, power=120, energy=0.5, y=1.0)
ar.enemy("first_hollow", 1.5, 0.0, yaw=-90, id="first_hollow")
ar.on({"on": "enter_room"}, music("boss_1.ogg"), cond=[{"is": "enemies", "op": ">", "value": 0}])
ar.on({"on": "enemy_sees", "enemy": "first_hollow"}, lock("to_mt_choir_antechamber"), sound("room/door_seal.mp3"),
      msg("The doors seal behind me. The first of them. It has been herding me here since the Lazaret."))
ar.on({"on": "room_clear"}, unlock("to_mt_choir_antechamber"), unlock("to_mt_choir", "mt_choir_antechamber"), setv("mt_warden_dead"), music(""),
      sound("room/choir_unseal.mp3"), msg("The First Hollow folds up like it was never full. Far off, heavy doors unseal."), once=True, name="The First Hollow is dead: the Choir opens")
ar.see = {
    "a": "From high on the west wall, north of centre, looking east: the dome's ribs overhead, ropes of cable hanging, the round black fighting floor under its one hard spotlight, the north tiers ahead, the east tiers far off.",
    "b": "From high on the east wall, south of centre, looking west: ropes of cable, the south tiers on the left, the spotlit fighting floor, the north tiers on the right, the black doors to the antechamber on the far west wall.",
    "c": "From high in the south-west corner over the south tiers, looking east: the dome's ribs, the south tiers below, the cable ropes, the fighting floor and its blade marks on the left, the east tiers with cable spilling down them far off.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north over the whole fighting floor: the cable ropes, the doors to the antechamber on the west wall (left), the east tiers on the right, the north tiers beyond.",
}

ch = choir
for i, (x, z) in enumerate(((-5.0, -4.0), (5.0, -4.0), (-5.0, 1.5), (5.0, 1.5), (-5.0, 6.0), (5.0, 6.0))):
    ch.prop(f"tower_{i}", x, z, 1.6, 1.6, 7.0, DARK, desc="a server tower like an organ pipe, sheathed in cable to the vault")
for i, (x, z) in enumerate(((-3.0, -1.0), (3.0, -1.0), (-3.0, 3.8), (3.0, 3.8))):
    ch.prop(f"cocoons_{i}", x, z, 1.2, 0.8, 2.2, CABLE, y=1.6, block=False, desc="Tenant bodies hanging in cable cocoons, rows of them, every one with your face")
ch.prop("vault", 0, 0, 14, 16, 0.5, CABLE, y=7.5, block=False, desc="a vault of cable so thick it has become the ceiling")
ch.prop("plinth", 0, -4.5, 2.2, 2.2, 0.6, DARK, shape="cylinder", desc="the core's black plinth, cable pouring into it from every side")
ch.prop("veins", 0, 2.0, 2.0, 10.0, 0.1, NEON_CYAN, emit=1, block=False, desc="cyan veins of light along the floor cables, pulsing toward the core")
ch.mesh("patron_core", "patron_core", 0, -4.5, y=0.6, state="whole")
ch.light(0, -4.5, NEON_CYAN, power=400, energy=1.3, range_=12, y=2.5)
ch.light(0, 4.0, NEON_CYAN, power=150, energy=0.4)
ch.on({"on": "enter_room"}, music("boss_1.ogg"), cond=[var("mt_core_broken", neg=True)])
voice = [
    (8, "_\"THERE YOU ARE. We've done this so many times, Noor, I've stopped telling us apart. Come closer. There's hardly any of you left to argue with.\"_"),
    (4, "_\"Look at them all, Noor. Every body you dropped, I carried home. Do you still count them? I do. Give me this one and we can stop counting.\"_"),
    (1, "_\"Noor. You died on the way up. I felt it. Every time you wake, a little more of you is me. Why fight what you're becoming?\"_"),
]
for n, line in voice:
    ch.on({"on": "enter_room"}, read("A voice from every cable at once:\n\n" + line, note=False), stop(),
          cond=[{"is": "relays", "op": ">=", "value": n}, var("mt_core_broken", neg=True)], once=True, name=f"The Patron speaks: {n}+ bodies lost")
ch.on({"on": "enter_room"}, read("A voice from every cable at once, almost gentle:\n\n_\"Noor. One body, all the way up. I couldn't have trained you better. That body is mine. I built it to come home in.\"_", note=False),
      cond=[{"is": "relays", "op": "==", "value": 0}, var("mt_core_broken", neg=True)], once=True, name="The Patron speaks: no bodies lost")
ch.on({"on": "hit", "what": "mesh", "id": "patron_core"}, addv("core_hits"), sound("room/core_hit.mp3"), cond=[var("mt_core_broken", neg=True)])
ch.on({"on": "var", "var": "core_hits"}, state("patron_core", "cracked"), setv("mt_core_cracked"), sound("room/core_crack.mp3"), {"do": "hurt", "value": 10},
      msg("The glass cracks. The voice screams through the cables, and through me."), cond=[var("core_hits", ">=", 4), var("mt_core_cracked", neg=True)], once=True, name="The core cracks")
ch.on({"on": "var", "var": "core_hits"}, state("patron_core", "broken"), setv("mt_core_broken"), unlock("to_mt_uplink"), music(""), sound("room/core_break.mp3"),
      msg("The core breaks. The cyan dies out of every cable in the hall. Behind it, the cable falls away from a narrow door."),
      cond=[var("core_hits", ">=", 8), var("mt_core_broken", neg=True)], once=True, name="The core breaks: the uplink opens")
ch.on(when_mesh("patron_core"), msg("The Patron's core. It hums against my teeth."), cond=[mesh_is("patron_core", "whole")])
ch.on(when_mesh("patron_core"), msg("Cracked. Something inside is still awake."), cond=[mesh_is("patron_core", "cracked")])
ch.on(when_mesh("patron_core"), msg("Dark glass. Whatever's left of the Patron isn't in here any more. It's in the uplink."), cond=[mesh_is("patron_core", "broken")])
ch.on(when_door("to_mt_uplink"), msg("Cable has grown over the door like a fist. It's all feeding the core."), stop(), cond=[door_locked("to_mt_uplink")])
look_at(ch, "cocoons_0", "My face. And again. And again. I stop counting at forty.")
ch.see = {
    "a": "From high on the west wall, north of the middle, looking east: the cable vault overhead, cyan veins along the floor, the Patron's core on its plinth ahead, the narrow cable-choked uplink door behind it, cocoons and cable-sheathed towers on the east side.",
    "b": "From high on the east wall, south of the middle, looking west: cocoons with your face hanging close on the left, the towers, the cyan veins, the core on its plinth far right with the uplink door beyond, the tall doors to the antechamber on the left, more towers and cocoons on the west side.",
    "c": "From high in the south-west corner, looking east and north up the hall: the nearest tower and cocoons on the left, the tall doors to the antechamber ahead, the veins on the floor, rows of cocoons and towers, the core glowing on its plinth far off (left) with the uplink door behind it.",
    "fight": "A fight camera high over the middle of the south wall, wide, looking north the whole length of the Choir: towers like organ pipes on both sides, the rows of cocoons, the cyan veins running up the middle to the core on its plinth, the narrow uplink door on the far north wall.",
}

up = uplink
up.prop("mast", 0, -1.2, 1.2, 1.2, 4.0, STEEL, shape="cylinder", desc="the base of the antenna mast, rising through the ceiling into the storm, cable up it like roots")
up.prop("console_sever", -2.2, -0.2, 1.1, 0.7, 1.0, DARK, rot=-30, desc="a console lit red: SIGNAL / SEVER")
up.prop("console_keep", 0, 0.6, 1.1, 0.7, 1.0, DARK, desc="a console lit cyan: RELAY / ROUTING")
up.prop("console_accept", 2.2, -0.2, 1.1, 0.7, 1.0, DARK, rot=30, desc="a console lit white: UPLOAD / ACCEPT")
up.prop("ring", 0, -1.2, 3.0, 3.0, 0.2, STEEL, y=3.8, shape="cylinder", block=False, desc="the ceiling ring around the mast, rain dripping through")
up.light(0, -1.2, [0.85, 0.9, 1.0], power=250, energy=0.8, y=3.5)
up.light(0, 0.5, NEON_CYAN, power=100, energy=0.5, y=1.2)
up.on({"on": "enter_room"}, msg("Three consoles. The Patron's voice is thin now, coming from all three at once: \"Choose, then.\""), once=True)
endings = [
    ("console_sever", 1, "Sever the signal? Every relay goes dark. If I die after this, I stay dead.",
     "I pull the uplink's heart out and the mast goes quiet. Across the city, every relay node goes dark at once: no more bodies, no more waking, no more Patron.\n\n"
     "I walk down the Mast as Noor, the only one of me there is. Somewhere below the storm is breaking up. I still have the data core.\n\n"
     "If I die now, I stay dead. It's the first thing in a long time that feels like mine."),
    ("console_keep", 2, "Keep the relay? The Patron goes. The nodes stay, and they answer to me.",
     "I cut the Patron out of the relay, line by line, and leave the rest humming. Every node in the city answers to me now. If I fall, I wake.\n\n"
     "I tell myself I'm still Noor. The Mast's lights come back on, floor by floor, and I don't remember asking them to.\n\n"
     "Down in Lowtide, a new beacon starts to blink."),
    ("console_accept", 3, "Accept the upload? The Patron gets this body. I don't know what I get.",
     "I open the door and the Patron comes home. It doesn't hurt. It's like being folded neatly and put away.\n\n"
     "Greywire hums in one voice now. Down in the city every Grey lifts its head at the same moment. I stand at the window and wait for orders.\n\n"
     "They come in my own voice."),
]
for pid, n, q, text in endings:
    up.on(when_prop(pid), ask(q), setv("ending", n), read(text, note=False), {"do": "end"}, cond=[var("ending", "==", 0)], name=f"Ending {n}")
up.see = {
    "a": "From high on the west wall, halfway along, looking north-east: the ceiling ring dripping rain, the antenna mast rising through it, the cyan console in front of the mast and the white console on the right.",
    "b": "From high in the south-east corner over the door, looking north-west: the white console just below, the door to the Choir on the left, the cyan console, the mast rising through the ceiling ring into the storm, the red console on the far side.",
}

# --- Life: light tones, motivated lights, particles ------------------------------------------
for room, tone in ((lobby, COLD), (security, COLD), (atrium, COLD), (elevator_hall, COLD), (offices, COLD), (boardroom, WARM),
                   (archive, WARM), (rnd_lab, COLD), (hollow_vats, AMBER), (server_floor, EMERGENCY), (cooling, AMBER),
                   (antechamber, NEON_CYAN), (vey_office, WARM), (roof_garden, COLD), (arena, COLD), (choir, NEON_CYAN), (uplink, NEON_CYAN)):
    room.tone = tone
arena.fight_cam = True
choir.fight_cam = True

STORM = [0.55, 0.65, 0.95]
lb.light(0, 4.2, STORM, power=220, energy=0.6, range_=8, y=2.5, name="storm_through_doors")
lb.emitter("holo_sparks", "sparks", -3.0, -2.2, y=0.6, rate=0.4)
at.emitter("cable_sparks", "sparks", -1.5, -1.0, y=4.6, normal=(0, -1, 0), rate=0.3)
eh.emitter("lift_sparks", "sparks", -3.8, -2.8, y=2.2, normal=(0, -1, 0.3), rate=0.4)
of.light(0, -4.0, STORM, power=200, energy=0.6, range_=8, y=1.6, name="storm_through_windows")
of.prop("bin_fire", 5.0, -2.6, 0.5, 0.5, 0.7, DARK, shape="cylinder", desc="a steel waste bin, burning: someone's last fire")
of.emitter("bin_fire", "fire", 5.0, -2.6, y=0.7, size=0.5)
of.emitter("bin_smoke", "smoke", 5.0, -2.6, y=1.2, rate=0.5)
br.light(0, -3.1, STORM, power=180, energy=0.5, range_=7, y=1.6, name="storm_through_window")
rl.emitter("frame_sparks", "sparks", 1.0, -2.6, y=1.8, off=True)
rl.on({"on": "enter_area", "area": "frame_near"}, {"do": "emitter_on", "emitter": "frame_sparks", "room": ""}, once=True)
hv.emitter("vat_vapour", "gas", -3.0, -0.5, y=0.5, rate=0.4)
sf.light(1.0, 0.5, [0.3, 0.5, 1.0], power=120, energy=0.6, range_=5, y=1.2, name="rack_leds")
sf.emitter("heat_haze", "smoke", 1.0, 0.5, y=2.5, rate=0.5)
sf.emitter("cable_sparks", "sparks", 4.0, -2.0, y=2.0, rate=0.3)
sf.on({"on": "enter_room"}, {"do": "emitter_off", "emitter": "heat_haze", "room": ""}, cond=[var("mt_cooled")])
cp.emitter("vent", "smoke", 0.0, -3.9, y=2.2, normal=(0, 0, 1), off=True, cold=True, rate=2)
an.emitter("cable_sparks", "sparks", 2.6, -2.8, y=1.2, rate=0.3)
vo.light(0, -3.0, STORM, power=200, energy=0.6, range_=8, y=2.0, name="lightning_through_glass")
rg.light(0, -4.5, STORM, power=350, energy=0.8, range_=12, y=4.0, name="storm_light")
ar.light(-4.0, 4.0, NEON_CYAN, power=100, energy=0.4, y=1.0, name="cable_glow_s")
ch.emitter("core_sparks", "sparks", 0, -4.5, y=1.4, off=True)
ch.emitter("core_smoke", "smoke", 0, -4.5, y=1.6, off=True, cold=True)
ch.on({"on": "var", "var": "mt_core_cracked"}, {"do": "emitter_on", "emitter": "core_sparks", "room": ""}, once=True)
ch.on({"on": "var", "var": "mt_core_broken"}, {"do": "emitter_off", "emitter": "core_sparks", "room": ""},
      {"do": "emitter_on", "emitter": "core_smoke", "room": ""}, once=True)
up.light(0, 2.5, STORM, power=150, energy=0.5, range_=6, y=3.5, name="storm_through_ring")

# --- Physics props (D-268): loose things to push, kick and topple -------------------------------
PHYS = {
    lobby: [("chair_1", "office_chair", -0.6, -1.5), ("bin_1", "trash_can", 4.8, 0.0), ("box_1", "cardboard_box", -4.8, 2.0), ("cone_1", "traffic_cone", 3.5, -4.2)],
    security: [("chair_1", "office_chair", -0.6, -1.1), ("box_1", "cardboard_box", 2.6, -0.2), ("bin_1", "trash_can", -3.0, 2.2)],
    atrium: [("bin_1", "trash_can", -5.4, -0.8), ("box_1", "cardboard_box", -2.0, 5.5), ("cone_1", "traffic_cone", 2.5, 4.0), ("chair_1", "plastic_chair", -3.2, -4.5)],
    elevator_hall: [("box_1", "cardboard_box", 3.4, 2.0), ("bin_1", "trash_can", -2.0, 2.4)],
    offices: [("chair_1", "office_chair", -1.6, -1.35), ("chair_2", "office_chair", 4.0, 1.3), ("chair_3", "office_chair", -1.5, 3.9),
              ("chair_4", "office_chair", -3.2, -3.0), ("box_1", "cardboard_box", -5.4, -1.7), ("bin_1", "trash_can", 5.6, -1.7)],
    boardroom: [("chair_1", "office_chair", -2.6, -2.3), ("chair_2", "office_chair", 2.8, -2.3), ("chair_3", "office_chair", -2.6, 2.2), ("chair_4", "office_chair", 1.0, 2.4)],
    archive: [("box_1", "cardboard_box", 0.0, 1.2), ("box_2", "cardboard_box", -0.85, 0.9), ("stool_1", "stool", -1.6, 3.2)],
    rnd_lab: [("cart_1", "med_cart", 3.5, -0.3), ("gas_1", "gas_canister", 4.5, -1.0), ("iv_1", "iv_stand", -0.6, -1.2), ("stool_1", "stool", -2.2, 2.5)],
    hollow_vats: [("gas_1", "gas_canister", 0.8, 3.5), ("barrel_1", "barrel", -4.5, 5.0), ("crate_1", "crate", 4.5, 1.0), ("cart_1", "med_cart", -0.8, -2.5)],
    server_floor: [("crate_1", "crate", -4.5, 4.5), ("box_1", "cardboard_box", 2.5, 4.8), ("bin_1", "trash_can", 5.0, -1.5), ("chair_1", "office_chair", 4.8, -3.9)],
    cooling: [("bucket_1", "bucket", -3.6, 2.6), ("barrel_1", "barrel", 3.8, 0.3), ("gas_1", "gas_canister", -3.8, -3.0)],
    antechamber: [("crate_1", "crate", -4.2, 4.2), ("bin_1", "trash_can", 3.8, 3.8)],
    vey_office: [("bin_1", "trash_can", -3.6, -2.6)],
    roof_garden: [("bucket_1", "bucket", -4.5, 3.5), ("chair_1", "plastic_chair", 1.5, 0.3)],
}
for room, things in PHYS.items():
    for pid, kind, x, z in things:
        room.physics(pid, kind, x, z, yaw=(sum(map(ord, pid + kind)) % 5) * 30 - 60)

for room in rooms:   # every light gets a name
    for i, li in enumerate(room.lights):
        li.setdefault("name", f"lamp_{i}")
