"""Act II, Lowtide (D-290): the flooded city above the Lazaret, in the rain.

The chain: the Lazaret's lift comes up in the flooded subway -> the market (hub;
the noodle bar's relay node) -> the pawnshop's bolt cutters (a Picker ambush) cut
the canal gate's chain -> the canal and the sluice house: the valve has no handle
(the keeper's log: it went to the depot workshop) -> the alley and the rooftops: the
billboard breakers, set as the market's broken neon sign shows (A up, B down, C up;
the rooftop clipboard says to follow the sign) power the depot shutter -> the tram
depot: the valve handle in the workshop (a Hollow stalker), the tram key in the
depot office -> the sluice valve drains the canal (backdrop 'drained' in the canal
and the sluice) and the culvert to the old town opens -> the church: the crypt gate's
keypad wants this Sunday's hymn (the church notice), and the pawnshop ledger says the
pawned hymnal falls open at 314 -> the crypt (Relapses) is the back way into the
Orison post -> the post: sweepers dug in; cleared, the locker gives the bridge pass;
the defector's apartments: the log on the training relay -> the post unbolts the
server cafe (relay node) -> the cable yard -> the bridge gate (a sweeper captain and
a Hollow elite; the pass) -> the bridge: on to the Mast (mt_lobby, Act III).

Relay nodes: the noodle bar (by the market) and the server cafe (the way out).
Shortcuts: the depot's tram runs to the cable yard and back (the tram key); the
post's east door unbolts the way between the post and the server cafe.
"""
from kit import *

ACT = "II"
rooms = []


def R(id, title, **k):
    room = Room(id, ACT, title, **k)
    rooms.append(room)
    return room


NONE_LEFT = {"is": "enemies", "op": "==", "value": 0}
SOME_LEFT = {"is": "enemies", "op": ">", "value": 0}
CITY = ("Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, "
        "neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. ")

# --- Station and market -------------------------------------------------------------
subway = R("lt_subway", "Flooded subway", w=12, d=6, h=4.0, colors=LOWTIDE,
           purpose="The act's start: the Lazaret's lift comes up here. Two Greys; the stairs lead up to the market.",
           look=CITY + "Underground: a drowned subway platform. Cracked white tiles furred with mould, the station name in "
                "chipped mosaic, the track bed flooded with black water to the platform edge and a dead train sunk to its "
                "windows in it. Rain pours through a crack in the roof in a silver rope. Light from a flickering pink "
                "vending machine and cyan strip lights, warm light spilling down the stairs from the market above.")
market = R("lt_market", "Night market", w=14, d=12, h=7.0, colors=LOWTIDE,
           purpose="The act's hub. The canal gate is chained (bolt cutters); the depot shutter has no power (the rooftop "
                   "billboards). Its broken neon sign is the breaker clue. Pickers move in once you have the cutters.",
           look=CITY + "Outdoors: a night market in a square between towers, under sagging black cable and tarps. Food "
                "stalls with dead neon menus, plastic stools, puddles over the cobbles, steam, hanging lanterns. The walls "
                "are building fronts: shop shutters, a chained canal gate (west), the depot street's rolled-down shutter "
                "with a broken neon sign beside it (east), a pawnshop's barred door. Rain in the light, magenta and cyan "
                "neon, a few warm bulbs.")
noodle = R("lt_noodle_bar", "Noodle bar", w=7, d=6, h=3.0, colors=LOWTIDE,
           purpose="A relay node (save) off the market. Its Grey cook is still at the stove.",
           look=CITY + "A tiny noodle bar: a wooden counter with stools, steaming stock pots on a burner behind it, red vinyl "
                "booths, paper lanterns, menus in neon on the walls, rain on the window. The relay node stands in a shrine "
                "of cables, offerings and paper charms on the west wall, glowing cyan. Warm, close, the safest room in Lowtide.")
pawnshop = R("lt_pawnshop", "Pawnshop", w=6, d=6, h=3.0, colors=LOWTIDE,
             purpose="The bolt cutters in the cage behind the counter; taking them springs a Picker ambush. The ledger has "
                     "the hymnal (314).",
             look=CITY + "A cramped pawnshop: a counter behind a scratched bulletproof screen, a mesh cage of hocked tools "
                  "behind it, shelves of junk (cyberdecks, prosthetic hands in jars, a saxophone), a WE BUY PARTS neon sign. "
                  "One buzzing yellow tube and the pink sign; everything smells of oil and wet cardboard.")
clinic = R("lt_clinic", "Back-street clinic", w=6, d=7, h=3.0, colors=LOWTIDE,
           purpose="Healing, and the first look at what the Pickers want: you, whole. A Picker doctor and an assistant.",
           look=CITY + "A Picker chop clinic behind a market stall: a dentist's chair turned surgical table under a harsh "
                "lamp, a tray of saws, organ coolers with handwritten tags, a price board for body parts, a plastic curtain "
                "on a rail, shelves of stolen medicine. Sterile white light in a filthy room.")

# --- High route -----------------------------------------------------------------------
alley = R("lt_alley", "Neon alley", w=4, d=14, h=6.0, colors=LOWTIDE,
          purpose="The way up from the market to the rooftops. Once the billboards are on, a Hollow comes looking.",
          look=CITY + "Outdoors: a narrow alley between two towers, open to the rain above. Fire escapes zigzag up the "
               "east wall, vertical neon signs hang off both walls, black cable droops overhead in loops, a laundry vent "
               "breathes steam, a dumpster overflows. Wet asphalt mirrors the pink and cyan signs.")
rooftops = R("lt_rooftops", "Rooftops", w=14, d=10, h=5.0, colors=LOWTIDE,
             purpose="The billboard breakers: three levers, set as the market's broken sign shows (A up, B down, C up), "
                     "send the power back to the depot shutter.",
             look=CITY + "Outdoors: a flat tower roof in the rain, high above Lowtide. Three huge billboard frames along "
                  "the north edge, dark (variant 'lit': blazing with adverts), a weatherproof breaker housing, water tanks, "
                  "air-conditioning units, an antenna mast strangled in black cable. Parapets for walls; beyond them more "
                  "towers, cable bridges, and far off the Mast's light. Cold blue rain-light.")

# --- Low route ------------------------------------------------------------------------
canal = R("lt_canal", "Canal", w=14, d=8, h=6.0, colors=LOWTIDE,
          purpose="The low route: a towpath beside the flooded canal. The culvert to the old town is under water until the "
                  "sluice is opened (backdrop 'drained'). Sweepers come down into the mud once it drains.",
          look=CITY + "Outdoors: a canal between towers, its stone walls slick and green. A towpath with a railing along "
               "the north side, the canal brimming with black water, moored sampans with cracked neon signs, a cart half "
               "under water, a culvert arch in the west wall. Neon from the towers smears across the water in the rain. "
               "Variant 'drained': the water gone, mud, wrecks and the culvert mouth exposed.")
sluice = R("lt_sluice", "Sluice house", w=7, d=7, h=4.0, colors=LOWTIDE,
           purpose="The sluice valve: the handle from the depot drains the canal and opens the way to the church.",
           look=CITY + "A brick sluice house on the canal: the gate's huge winding gear, chains running down through the "
                "floor, a valve wheel spindle on the north wall with no handle, a water-level gauge board, a pump pit of "
                "black water, the keeper's desk and logbook. One amber caged lamp. Variant 'drained': the gauge near "
                "zero, the pit empty to its silt.")

# --- Depot ----------------------------------------------------------------------------
depot = R("lt_tram_depot", "Tram depot", w=14, d=10, h=6.0, colors=LOWTIDE,
          purpose="Behind the market's shutter. The workshop holds the valve handle (a Hollow stalker guards it); the tram "
                  "runs to the cable yard with the tram key.",
          look=CITY + "A tram depot shed: iron roof trusses dripping, rails sunk in the concrete, an old Lowtide tram car on "
               "the south road with its pantograph up to the wires, staff lockers, a workshop at the east end (bench, "
               "vice, thread-cutting lathe, hoist chain). Amber work lamps, neon leaking in through broken skylights.")
office = R("lt_depot_office", "Depot office", w=6, d=5, h=3.0, colors=LOWTIDE,
           purpose="The dispatcher's office: the tram key, with Pickers stripping the copper.",
           look=CITY + "A small dispatcher's office over the depot floor: a desk with route boards and a dead radio, a key "
                "cabinet on the wall, a route map of Lowtide's tram lines, an internal window onto the depot. A green desk "
                "lamp, the depot's amber light through the glass.")

# --- Old town -------------------------------------------------------------------------
church = R("lt_church", "St Ysolde's", w=10, d=14, h=8.0, colors=LOWTIDE,
           purpose="The drowned church. The crypt's gate has a keypad set to the hymn number (314: the pawnshop ledger).",
           look=CITY + "A drowned old-town church: a high nave, rows of wooden pews, the altar under a neon cross, saints' "
                "statues wrapped in black cable, stained glass broken out so that pink and cyan neon from outside falls "
                "across the floor, a skin of water over the flagstones, candles burnt down. Cold and echoing.")
crypt = R("lt_crypt", "Crypt", w=8, d=10, h=3.5, colors=LOWTIDE,
          purpose="Relapses, and an elder one. The back way into the Orison post, up through a storm drain.",
          look=CITY + "The church's crypt: a low vaulted ceiling, ossuary niches in the walls, stone tombs, water on the "
               "floor, black cable pushed through cracks in the vault. Under the storm drain at the north end, a heap of "
               "grey-wired bodies dumped from the Orison post above. Candlelight and a sick green glow from the wire.")
post = R("lt_orison_post", "Orison post", w=12, d=10, h=4.0, colors=LOWTIDE,
         purpose="Orison sweepers dug in. Cleared, the equipment locker gives the bridge pass. Unbolts the way to the server cafe.",
         look=CITY + "Outdoors: an Orison purge post in a walled yard: sandbag lines, a prefab command cabin with a dish, "
              "a white equipment locker, a burn barrel, floodlights on poles, a pile of burned bodies, Orison banners on "
              "the walls of the surrounding towers. Harsh white floodlight against the neon, steam off the wet sandbags.")
apartments = R("lt_apartments", "Defector's flat", w=8, d=10, h=3.0, colors=LOWTIDE,
               purpose="Story beat: the defector's log says what the training terminal really did.",
               look=CITY + "A small flat in a tower over the post: a bed, a kitchenette, a desk with a terminal still on, "
                    "a wall of printouts and photos about the Lazaret and the Mast, furniture dragged to barricade the door, "
                    "a rain-streaked window with the Mast's light far off. The defector is dead in the desk chair. A desk "
                    "lamp and the window's neon.")

# --- Way out --------------------------------------------------------------------------
cafe = R("lt_server_cafe", "Server cafe", w=8, d=7, h=3.2, colors=LOWTIDE,
         purpose="A relay node (save) before the bridge. Greys slumped in the booths.",
         look=CITY + "A net cafe turned server hall: rows of terminal booths with screens still scrolling, a counter with a "
              "dead noodle machine, the ceiling a jungle of black cable, a relay node in a cable cage on the east wall "
              "glowing cyan. Blue screen light, everything else in shadow.")
yard = R("lt_cable_yard", "Cable yard", w=14, d=12, h=7.0, colors=LOWTIDE,
         purpose="The tram's far end (the shortcut) and the way to the bridge gate. Pickers camp here; sweepers once you "
                 "carry the bridge pass.",
         look=CITY + "Outdoors: a utility yard by the river: cable drums taller than a person wound with black cable, "
              "pylons strangled in it, a tram terminus with a tram car standing at it, a Picker camp of tarps around a "
              "burning barrel. Towers all round, the bridge's lights to the north. Rain, firelight, neon.")
gate = R("lt_bridge_gate", "Bridge gate", w=12, d=10, h=6.0, colors=LOWTIDE,
         purpose="The act's boss fight: an Orison sweeper captain and a Hollow elite. The bridge pass opens the gate.",
         look=CITY + "Outdoors: Orison's checkpoint at the foot of the bridge: a barrier gate with a pass reader and a "
              "scanner arch (north), toll booths, concrete blocks, a burned-out car, a searchlight tower. Searchlight "
              "white and warning red against the rain and the neon.")
bridge = R("lt_bridge", "The bridge", w=6, d=16, h=6.0, colors=LOWTIDE,
           purpose="The end of the act: the bridge to the Mast (Act III).",
           look=CITY + "Outdoors: a long road bridge over the river in the rain: guard rails, abandoned cars, cable stays "
                "slanting up into the dark, every one choked with black cable, the river far below. At the north end, "
                "the Mast: a corporate spire of light rising out of the city.")

# --- Doors ------------------------------------------------------------------------------
link(subway, "n", 4.0, market, "s", -3.0, label_a="tiled stairs up to the market, rainwater running down them",
     label_b="the subway stairs going down, a LOWTIDE CENTRAL sign over them")
link(market, "s", 4.0, clinic, "n", 0.0, label_a="a stall's back flap with a red cross daubed on it", label_b="the flap back to the market")
link(market, "n", -4.0, alley, "s", 0.0, label_a="the mouth of a neon alley between two towers", label_b="the alley's mouth to the market")
link(market, "n", 3.0, noodle, "s", 2.0, label_a="a noodle bar's sliding door under a red neon bowl", label_b="the sliding door to the market")
link(market, "w", 0.0, canal, "e", -2.0, lock_a=True, label_a="the canal gate, iron bars with a heavy chain and padlock",
     label_b="the iron gate to the market")
link(market, "e", -2.0, depot, "w", 2.0, lock_a=True, label_a="the depot street's rolled-down shutter, its motor dead",
     label_b="the shutter to the market")
link(market, "e", 3.5, pawnshop, "w", 0.0, label_a="the pawnshop's barred door under a pink WE BUY PARTS sign",
     label_b="the barred door to the market")
link(alley, "n", 0.0, rooftops, "s", -4.0, label_a="the fire escape's ladder up to the rooftops",
     label_b="the top of the fire escape, down to the alley")
link(canal, "n", 3.0, sluice, "s", 1.5, label_a="the sluice house's iron door", label_b="the iron door to the canal")
link(canal, "w", 1.5, church, "e", 4.0, lock_a=True,
     label_a="the culvert arch under the old town, flooded to its keystone (open and dripping when drained)",
     label_b="a side door to the culvert and the canal")
link(depot, "n", 4.0, office, "s", 1.5, label_a="a door with frosted glass: DISPATCH", label_b="the door to the depot floor")
link(church, "n", -3.0, crypt, "s", -2.0, lock_a=True, label_a="an iron gate over the crypt stairs with a keypad bolted to it",
     label_b="the stairs up to the church")
link(crypt, "n", 2.0, post, "s", -4.0, label_a="a rusted ladder up through a storm drain grate",
     label_b="a storm drain grate in the yard, a ladder down into the dark")
link(post, "n", 2.0, apartments, "s", 0.0, label_a="a tower's stair door, a flat number scrawled on it",
     label_b="the flat's door, its barricade dragged aside")
link(post, "e", 0.0, cafe, "w", 1.0, label_a="a steel side gate out of the yard, barred on this side",
     label_b="a steel back door with a bar across the far side")
bolted(cafe, post)
link(cafe, "e", 1.0, yard, "w", -2.0, label_a="the cafe's glass street door", label_b="the server cafe's glass door, screens glowing behind it")
link(yard, "n", 3.0, gate, "s", -3.0, label_a="a gap in the yard fence toward the bridge lights", label_b="the gap in the fence back to the cable yard")
link(gate, "n", 2.0, bridge, "s", 0.0, lock_a=True, label_a="the barrier gate onto the bridge, a pass reader glowing red",
     label_b="the barrier gate back to the checkpoint", width=1.8)

# --- Subway ----------------------------------------------------------------------------
s = subway
s.prop("lift", -5.96, 0.0, 0.08, 1.8, 2.6, STEEL, block=False, desc="the Lazaret's service lift doors in the west wall, wrenched open, the lift car behind them")
s.prop("water", 0.0, 2.2, 12.0, 1.6, 0.2, WATER, block=True, desc="the flooded track bed, black water up to the platform edge")
s.prop("train", 2.5, 2.2, 6.0, 1.4, 2.4, STEEL, desc="a dead subway train sunk to its windows in the flooded track bed")
s.prop("bench", -1.5, -2.5, 2.0, 0.5, 0.45, WOOD, desc="a platform bench")
s.prop("vending", 1.5, -2.6, 0.9, 0.6, 1.9, DARK, desc="a vending machine, its pink screen still flickering")
s.prop("turnstiles", 5.3, -1.4, 0.8, 1.2, 1.0, STEEL, desc="ticket turnstiles in front of the stairs")
s.prop("sign", -2.0, -2.97, 2.4, 0.04, 0.5, WHITE, y=2.4, block=False, desc="the station name in chipped mosaic: LOWTIDE CENTRAL")
s.prop("leak", -2.5, 0.3, 0.4, 0.4, 3.6, GLASS, block=False, desc="rain pouring through a crack in the roof in a silver rope, a puddle spreading under it")
s.prop("cables", 0.0, -1.0, 12.0, 0.3, 0.2, CABLE, y=3.5, block=False, desc="black cable bundles sagging along the ceiling")
s.light(-3.0, -1.0, NEON_CYAN, power=150, energy=0.7)
s.light(1.5, -2.2, NEON_PINK, power=100, energy=0.8, y=1.5)
s.light(4.0, -2.5, WARM, power=150, energy=0.7)
s.spawn("from_lazaret", -5.1, 0.0, 90)
s.spawn("act2", -4.4, 0.0, 90)
s.enemy("zombie", 0.5, -0.6, yaw=-90, id="sub_down", down=True, wake_sees=True)
s.enemy("zombie", 0.0, 0.6, yaw=90, patrol=[[-3.0, 0.6], [3.5, 0.6]])
s.on({"on": "enter_room"}, {"do": "control", "on": True}, msg("Rain. Real rain, coming through the roof. I'm out of the Lazaret."),
     once=True, name="Up from the Lazaret: control back")

# --- Market ------------------------------------------------------------------------------
mk = market
for i, (x, z) in enumerate(((-3.5, -2.0), (0.0, -2.5), (-2.0, 2.5), (2.0, 2.5))):
    mk.prop(f"stall_{i}", x, z, 2.4, 1.6, 2.4, WOOD, desc="a food stall under a torn tarp, its neon menu dead, plastic stools round it")
mk.prop("crates", -5.5, -4.6, 1.2, 1.0, 1.0, WOOD, desc="stacked fish crates")
mk.prop("neon_sign", 6.95, -4.3, 0.06, 1.6, 1.0, PINK, y=2.0, emit=2, block=False,
        desc="the depot street's old neon sign on the east wall beside the shutter: three arrows next to the letters A, B and C; only A (up), B (down) and C (up) still flicker")
mk.prop("cables", 0.0, 0.0, 14.0, 0.3, 0.3, CABLE, y=6.0, block=False, desc="black cable sagging across the square between the towers, lanterns hung from it")
mk.prop("puddles", 0.5, 0.2, 9.0, 3.0, 0.01, WATER, block=False, desc="wide puddles over the cobbles, full of reflected neon")
mk.prop("fronts_n", 0.0, -5.97, 14.0, 0.04, 7.0, [0.12, 0.11, 0.14], block=False, desc="tower fronts to the north: shop shutters, balconies, signs climbing into the rain")
mk.light(-3.5, -2.0, NEON_PINK, power=200, energy=0.8, y=2.6)
mk.light(2.0, 2.5, NEON_CYAN, power=200, energy=0.8, y=2.6)
mk.light(0.0, -2.5, WARM, power=150, energy=0.6, y=2.6)
mk.light(6.2, -4.3, NEON_PINK, power=80, energy=0.7, y=2.2)
mk.enemy("picker", -4.0, 0.2, yaw=90, patrol=[[-5.0, 0.2], [5.0, 0.2]])
mk.enemy("zombie", -2.0, 4.6, yaw=0, id="mk_grey", down=True, wake_sees=True, respawn=1)
mk.enemy("picker", 5.0, 4.6, yaw=-90, id="mk_picker2", off=True)
mk.enemy("picker_bruiser", -5.5, -3.0, yaw=90, id="mk_bruiser", off=True)
mk.on({"on": "enter_room"}, spawn_enemy("mk_picker2"), spawn_enemy("mk_bruiser"), msg("Word travels. The Pickers know what I look like now."),
      cond=[var("cutters")], once=True, name="With the cutters, the Pickers come for you")
mk.on(when_door("to_lt_canal"), unlock("to_lt_canal"), sound("room/chain_cut.mp3"), msg("The cutters bite through the chain. It slithers off the gate."),
      stop(), cond=[door_locked("to_lt_canal"), has("bolt_cutters")])
mk.on(when_door("to_lt_canal"), msg("The canal gate is chained shut. I'd need something to cut it."), stop(), cond=[door_locked("to_lt_canal")])
mk.on(when_door("to_lt_tram_depot"), msg("The shutter's motor is dead. Its power cable climbs the wall toward the billboards on the rooftops."),
      stop(), cond=[door_locked("to_lt_tram_depot")])
look_at(mk, "neon_sign", "The depot street's old neon sign. Most of it died years ago. Three arrows still flicker beside the letters: A up, B down, C up.")

# --- Noodle bar --------------------------------------------------------------------------
nb = noodle
nb.prop("counter", -0.5, -1.9, 4.0, 0.7, 1.05, WOOD, desc="the noodle counter with chopsticks, bowls and a rain of condensation")
nb.prop("pots", -1.5, -2.8, 1.6, 0.4, 0.5, STEEL, y=1.0, block=False, desc="big stock pots on a burner behind the counter, one still steaming")
nb.prop("booth", -2.3, 2.3, 2.0, 1.0, 1.0, [0.5, 0.08, 0.1], desc="a red vinyl booth, its table sticky with old broth")
nb.prop("menu", 0.5, -2.97, 2.4, 0.04, 0.8, PINK, y=1.7, emit=2, block=False, desc="neon menu boards over the stove")
nb.prop("relay_shrine", -3.3, 0.0, 0.4, 1.6, 2.6, CABLE, block=False, desc="a shrine of cables, paper charms and offerings on the west wall around the relay node, glowing cyan")
nb.prop("lanterns", 0.0, 0.5, 5.0, 0.3, 0.3, [0.9, 0.3, 0.2], y=2.5, block=False, desc="paper lanterns strung under the ceiling")
nb.prop("flyer", 3.47, 0.5, 0.04, 0.5, 0.7, WHITE, y=1.2, block=False, desc="an Orison flyer pasted to the east wall")
relay_node(nb, -3.0, 0.0, yaw=90, tank=(2.8, -2.35, 0), chair=(2.7, -0.2, -90))
nb.light(-0.5, -1.5, WARM, power=150, energy=0.8)
nb.light(-3.0, 0.0, NEON_CYAN, power=120, energy=0.9, y=1.2)
nb.emitter("stock_steam", "smoke", -1.5, -2.8, y=1.5)
nb.enemy("zombie", -0.5, -2.6, yaw=0, id="cook_grey")
nb.on({"on": "enemy_dead", "enemy": "cook_grey"}, msg("Still in an apron. Still stirring. The wire doesn't know the shift is over."), once=True)
note(nb, "flyer", "An Orison flyer, printed on plastic so the rain can't take it:\n\n_\"ANYTHING THAT COMES OUT OF THE LAZARET IS INFECTED. DO NOT APPROACH. REPORT IT TO THE ORISON POST IN THE OLD TOWN. REWARD PAID IN CLEAN WATER.\"_")

# --- Pawnshop ------------------------------------------------------------------------------
pw = pawnshop
pw.prop("counter", 0.5, -0.8, 4.0, 0.7, 1.0, WOOD, desc="the pawn counter under a scratched bulletproof screen")
pw.prop("screen", 0.5, -0.8, 4.0, 0.05, 1.0, GLASS, y=1.0, glass=True, block=False, desc="the bulletproof screen over the counter, a slot at its foot")
pw.prop("cage", 1.5, -2.65, 2.4, 0.6, 2.2, [0.2, 0.2, 0.22], desc="a mesh cage behind the counter full of hocked tools; a pair of bolt cutters hangs inside")
pw.prop("shelves", 2.65, 1.5, 0.6, 2.5, 2.2, WOOD, desc="shelves of hocked junk: cyberdecks, prosthetic hands in jars, a saxophone")
pw.prop("ledger", -0.8, -0.8, 0.4, 0.3, 0.05, WHITE, y=1.0, block=False, desc="the pawn ledger lying open on the counter")
pw.prop("sign", 0.0, 2.97, 1.6, 0.04, 0.5, PINK, y=2.2, emit=2, block=False, desc="a pink neon WE BUY PARTS sign on the south wall")
pw.light(0.5, -1.5, AMBER, power=120, energy=0.6)
pw.light(0.0, 2.5, NEON_PINK, power=80, energy=0.6, y=2.2)
pw.enemy("picker", -1.8, 1.8, yaw=90, id="pw_a", off=True)
pw.enemy("picker", 1.2, 1.8, yaw=-90, id="pw_b", off=True)
pw.on(when_prop("cage"), {"do": "offer", "item": "bolt_cutters"}, setv("cutters"), spawn_enemy("pw_a"), spawn_enemy("pw_b"),
      sound("room/shop_bell.mp3"), msg("The bell over the door jangles. Pickers. They were waiting for someone to touch the stock."),
      cond=[var("cutters", neg=True)], name="The bolt cutters: a Picker ambush")
pw.on(when_prop("cage"), msg("Nothing else in there I can carry."), cond=[var("cutters")])
note(pw, "ledger", "The pawn ledger. Most entries are body parts, priced by the gram. One isn't:\n\n_\"Lot 0612. Hymnal, black leather, from St Ysolde's on the canal. Pawned by the verger, who swore to be back for it before Sunday. Spine broken: it falls open at hymn 314 whatever you do. Sold on.\"_")

# --- Clinic ----------------------------------------------------------------------------------
cl = clinic
cl.prop("chair", 0.5, 0.5, 0.8, 2.0, 1.0, WHITE, desc="a dentist's chair turned surgical table, with straps and a tray of saws")
cl.prop("lamp", 0.5, 0.5, 0.8, 0.8, 0.2, WHITE, y=2.4, block=False, desc="a harsh surgical lamp over the chair")
cl.prop("coolers", 2.3, -2.6, 0.8, 0.6, 0.6, [0.2, 0.4, 0.6], desc="organ coolers with handwritten Picker tags")
cl.prop("price_board", -2.97, -1.0, 0.04, 1.4, 1.0, WHITE, y=1.2, block=False, desc="a price board for body parts: eyes, kidneys, clean skin by the square inch, a work order pinned to it")
cl.prop("curtain", -1.2, 1.8, 0.04, 2.4, 2.0, [0.7, 0.75, 0.8], y=0.2, block=False, desc="a plastic curtain on a rail, smeared")
cl.prop("shelves", 2.6, 1.5, 0.7, 2.0, 2.0, STEEL, desc="steel shelves of stolen medicine")
cl.light(0.5, 0.5, [1.0, 1.0, 0.97], power=250, energy=1.1, y=2.5)
cl.item("blodex", 2.6, 1.0, y=1.0, yaw=20)
cl.item("blodex", 2.6, 2.0, y=1.0, yaw=-30)
cl.item("magazine", -2.2, 2.6, yaw=50)
cl.enemy("picker_bruiser", 1.2, -0.8, yaw=0, id="clinic_doc")
cl.enemy("picker", -1.8, 0.0, yaw=0)
cl.on({"on": "enemy_sees", "enemy": "clinic_doc"}, msg("\"That's the clean one. Don't mark the skin.\""), once=True)
note(cl, "price_board", "A work order pinned over the prices, copied to every Picker crew in Lowtide:\n\n_\"Something came up the old Lazaret lift. Tenant stock: clean, no wire in it anywhere. Bring it in whole. Alive pays triple. Don't damage the spine. - Doc Marrow\"_")

# --- Alley -------------------------------------------------------------------------------------
al = alley
al.prop("dumpster", -1.4, 3.0, 1.0, 1.8, 1.3, [0.15, 0.3, 0.2], desc="a dumpster overflowing with sodden bags")
al.prop("crates", -1.5, -4.5, 0.9, 0.9, 0.9, WOOD, desc="crates under a tarp")
al.prop("fire_escape", 1.75, -3.0, 0.5, 7.0, 0.1, RUST, y=2.8, block=False, desc="the fire escape zigzagging up the east wall toward the rooftops")
al.prop("vent", -1.95, -1.0, 0.1, 0.6, 0.5, STEEL, y=0.3, block=False, desc="a laundry vent breathing steam into the alley")
al.prop("signs_w", -1.9, 1.0, 0.1, 1.2, 3.0, NEON_PINK, y=2.5, emit=2, block=False, desc="vertical neon signs down the west wall")
al.prop("signs_e", 1.9, 4.5, 0.1, 1.0, 2.5, NEON_CYAN, y=2.5, emit=2, block=False, desc="a vertical cyan sign on the east wall")
al.prop("cables", 0.0, 0.0, 0.3, 14.0, 0.3, CABLE, y=5.0, block=False, desc="black cable drooping in loops overhead")
al.light(-1.0, 1.0, NEON_PINK, power=150, energy=0.8, y=3.0)
al.light(1.0, 4.5, NEON_CYAN, power=120, energy=0.7, y=3.0)
al.light(0.0, -5.0, COLD, power=120, energy=0.5)
al.emitter("vent_steam", "smoke", -1.9, -1.0, y=0.55, normal=(1, 0, 0))
al.enemy("zombie", 0.5, 1.0, yaw=180, id="al_down", down=True, wake_sees=True)
al.enemy("grey_runner", -0.5, -3.5, yaw=0)
al.enemy("hollow_stalker", 0.0, -5.2, yaw=0, id="al_hollow", off=True)
al.on({"on": "enter_room"}, spawn_enemy("al_hollow"), msg("Something tall drops from the fire escape without a sound. A Hollow. It came looking for me."),
      cond=[var("billboards")], once=True, name="With the billboards on, a Hollow comes looking")

# --- Rooftops ----------------------------------------------------------------------------------
rt = rooftops
for i, x in enumerate((-5.0, -1.5, 2.0)):
    rt.prop(f"billboard_{i}", x, -4.7, 3.0, 0.3, 3.0, DARK, y=1.2, block=False,
            desc="a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert)")
rt.prop("breaker_plate", 4.6, -4.97, 2.0, 0.04, 1.2, STEEL, y=0.8, block=False, desc="a weatherproof breaker housing with three lever slots marked A, B and C")
for i, x in enumerate((3.9, 4.6, 5.3)):
    rt.mesh("breaker_" + "abc"[i], "lever", x, -4.75, yaw=180, state=("down", "up", "down")[i])
rt.prop("tank", -2.0, 1.5, 1.8, 1.8, 2.4, RUST, shape="cylinder", desc="a rusty rooftop water tank on legs")
rt.prop("ac_unit", 3.0, 2.0, 1.6, 1.2, 1.2, STEEL, desc="an air-conditioning unit with a clipboard cable-tied to it")
rt.prop("mast", -5.5, 2.5, 0.6, 0.6, 4.5, CABLE, shape="cylinder", desc="an antenna mast strangled in black cable")
rt.prop("parapet", 0.0, 4.95, 14.0, 0.1, 1.0, CONCRETE, block=False, desc="the south parapet, and beyond it the tower tops of Lowtide in the rain")
rt.light(-3.0, 0.0, NEON_CYAN, power=200, energy=0.6)
rt.light(3.0, -3.0, NEON_PINK, power=150, energy=0.5)
rt.enemy("termininja", 0.0, 0.0, yaw=90, id="rt_hollow", patrol=[[-4.0, -0.5], [4.0, -0.5]])
rt.enemy("zombie", 2.0, 3.6, yaw=180, id="rt_down", down=True, wake_sees=True)
rt.enemy("grey_runner", 5.5, 2.5, yaw=-90)
rt.on({"on": "enemy_sees", "enemy": "rt_hollow"}, msg("A Hollow, blades out, waiting by the billboards. It knew I'd come up here."), once=True)
lever_set(rt, ["breaker_a", "breaker_b", "breaker_c"], {"breaker_a": "up", "breaker_b": "down", "breaker_c": "up"},
          [unlock("to_lt_tram_depot", "lt_market"), sound("room/billboard_power.mp3"), backdrop("lit"),
           msg("The breakers thunk home. One by one the billboards stutter awake, and down on the street a shutter motor groans.")],
          "billboards")
rt.on({"on": "enter_room"}, backdrop("lit"), cond=[var("billboards")], name="With the power on, the billboards blaze")
note(rt, "ac_unit", "A clipboard cable-tied to the air-conditioning unit:\n\n_\"Billboard breakers A, B and C feed the depot street. If they trip, set them the way the depot street sign shows. That sign's only got three tubes left, and they're the right three. - Lowtide Power, crew 6\"_", preview="clipboard")

# --- Canal -------------------------------------------------------------------------------------
cn = canal
cn.prop("water", 0.0, 1.25, 14.0, 5.5, 0.02, WATER, block=False,
        desc="the canal: black water to the brim, neon smeared across it by the rain (variant 'drained': mud, rubbish and wrecks)")
cn.prop("railing", 1.25, -1.5, 11.5, 0.1, 1.0, STEEL, desc="the towpath railing along the canal's edge")
cn.prop("steps", -5.75, -1.0, 2.5, 1.0, 0.1, CONCRETE, block=False, desc="stone steps down from the towpath into the canal, under the water until it drains")
cn.prop("sampan", 2.0, 2.0, 4.0, 1.4, 0.8, WOOD, desc="a moored sampan with a cracked neon sign (variant 'drained': lying in the mud)")
cn.prop("cart", -2.5, 2.8, 1.2, 0.8, 0.7, RUST, desc="a market cart on its side, half under the water (variant 'drained': high and dry)")
cn.prop("far_wall", 0.0, 3.95, 14.0, 0.05, 6.0, [0.12, 0.14, 0.13], block=False,
        desc="the far canal wall, green and slick, with towers choked in black cable rising above it, neon bleeding into the rain")
cn.prop("bollards", 0.0, -2.0, 0.3, 0.3, 0.6, DARK, shape="cylinder", desc="an iron mooring bollard on the towpath")
cn.light(-3.0, -2.5, NEON_CYAN, power=200, energy=0.7, y=4.0)
cn.light(3.0, 2.0, NEON_PINK, power=200, energy=0.7, y=4.0)
cn.enemy("zombie", -1.0, -2.8, yaw=90, id="cn_down", down=True, wake_sees=True)
cn.enemy("picker", 3.0, -2.8, yaw=-90, patrol=[[-4.0, -2.8], [5.0, -2.8]])
cn.enemy("sweeper", -5.0, 2.5, yaw=90, id="cn_sweep1", off=True)
cn.enemy("sweeper", 0.0, 3.0, yaw=-90, id="cn_sweep2", off=True)
cn.on({"on": "enter_room"}, backdrop("drained"), cond=[var("drained")], name="The canal is drained")
cn.on({"on": "enter_room"}, spawn_enemy("cn_sweep1"), spawn_enemy("cn_sweep2"), msg("Orison sweepers, down in the mud. They followed the water out."),
      cond=[var("drained")], once=True, name="Sweepers in the drained canal")
cn.on(when_door("to_lt_church"), msg("The culvert to the old town is flooded to its arch. The sluice house could let the water out."),
      stop(), cond=[door_locked("to_lt_church")])
cn.on(when_prop("cart"), msg("Most of it is under the water."), stop(), cond=[var("drained", neg=True)])
cn.on(when_prop("cart"), {"do": "offer", "item": "magazine"}, setv("cart_ammo"), stop(), cond=[var("cart_ammo", neg=True)])
cn.on(when_prop("cart"), msg("Mud and rotten fruit. Nothing else."))

# --- Sluice house -------------------------------------------------------------------------------
sl = sluice
sl.mesh("valve", "valve_wheel", 0.0, -3.1, yaw=180, state="shut")
sl.prop("gear", -2.2, -2.3, 2.0, 1.6, 3.0, RUST, desc="the sluice gate's winding gear: huge cogs, a chain running down through the floor")
sl.prop("gauge", 3.45, -1.0, 0.04, 1.2, 0.9, WHITE, y=1.2, block=False, desc="a water-level gauge board, its needle in the red (variant 'drained': near zero)")
sl.prop("pit", 0.5, 0.8, 2.6, 1.6, 0.3, WATER, block=True, desc="a pump pit full of black water (variant 'drained': empty to its silt, a ladder down)")
sl.prop("desk", 2.8, 1.8, 0.8, 1.2, 0.9, WOOD, desc="the keeper's desk with a logbook")
sl.light(0.0, -1.5, AMBER, power=180, energy=0.8)
sl.enemy("zombie", -1.5, 1.6, yaw=90, id="sl_keeper", down=True, wake_sees=True)
sl.enemy("grey_runner", 1.0, -1.8, yaw=180)
note(sl, "desk", "The sluice keeper's log:\n\n_\"Valve handle's gone to the tram depot workshop to have its thread recut. Until it comes back the canal stays up, and the culvert to the old town stays drowned. Not that anyone goes to the old town now.\"_", preview="valve_handle")
sl.on(when_mesh("valve"), msg("The sluice is open. The canal is pouring out into the tide."), stop(), cond=[mesh_is("valve", "open")])
sl.on(when_mesh("valve"), take("valve_handle"), state("valve", "open"), setv("drained"), unlock("to_lt_church", "lt_canal"),
      sound("room/sluice_drain.mp3"), backdrop("drained"),
      msg("The handle bites. You heave, and far below a gate grinds open. The whole canal drains with a roar."),
      stop(), cond=[mesh_is("valve", "shut"), has("valve_handle")], name="The valve handle drains the canal")
sl.on(when_mesh("valve"), msg("The valve's spindle is bare. Someone has taken its handle off."), cond=[mesh_is("valve", "shut")])
sl.on({"on": "enter_room"}, backdrop("drained"), cond=[var("drained")], name="The sluice is drained")

# --- Tram depot ----------------------------------------------------------------------------------
dp = depot
dp.prop("tram", 0.0, 3.6, 8.0, 2.2, 3.0, [0.55, 0.45, 0.2], desc="an old Lowtide tram car on its rails along the south road, pantograph up to the black wires")
dp.prop("tram_cab", -4.7, 3.6, 1.4, 2.2, 3.0, [0.5, 0.4, 0.18], desc="the tram's cab at its west end, a key switch beside the controls")
dp.prop("wires", 0.0, 3.6, 14.0, 0.1, 0.1, CABLE, y=5.0, block=False, desc="overhead tram wires, sagging and wrapped in black cable")
dp.prop("bench", 5.5, 1.0, 1.0, 2.4, 0.95, WOOD, desc="the workshop bench with a vice")
dp.prop("lathe", 6.3, -1.5, 0.9, 1.4, 1.3, DARK, desc="a thread-cutting lathe")
dp.prop("hoist", 4.5, -2.5, 0.3, 0.3, 2.5, STEEL, y=3.0, block=False, desc="a hoist chain hanging from the roof truss")
dp.prop("lockers", -2.0, -4.6, 2.0, 0.5, 2.0, [0.3, 0.35, 0.4], desc="staff lockers, doors hanging open")
dp.prop("sign", -1.0, -4.97, 4.0, 0.04, 0.6, WHITE, y=3.5, block=False, desc="LOWTIDE TRAMWAYS DEPOT in faded paint on the north wall")
dp.prop("skylights", 0.0, 0.0, 10.0, 2.0, 0.05, GLASS, y=5.95, block=False, desc="broken skylights, neon and rain coming in")
dp.light(-3.0, -1.0, AMBER, power=200, energy=0.8, y=4.5)
dp.light(5.0, 0.0, AMBER, power=200, energy=0.9, y=3.5)
dp.light(0.0, 2.0, NEON_CYAN, power=120, energy=0.5, y=5.5)
dp.spawn("tram", -3.0, 1.9, 180)
dp.item("valve_handle", 5.5, 0.4, y=0.95, yaw=20)
dp.item("magazine", -2.6, -4.0, yaw=70)
dp.enemy("hollow_stalker", 4.5, -0.8, yaw=-90, id="ws_stalker")
dp.enemy("zombie", -2.0, -2.0, yaw=90, patrol=[[-5.0, -2.0], [2.0, -2.0]])
dp.enemy("grey_guard", 1.0, -3.6, yaw=180)
dp.on({"on": "enemy_sees", "enemy": "ws_stalker"}, msg("The shape by the lathe unfolds. A Hollow, blades out. It was waiting by the handle."), once=True)
dp.on({"on": "enter_room"}, {"do": "control", "on": True}, name="Off the tram: control back")
dp.on(when_prop("tram_cab"), ask("Take the tram to the cable yard?"), {"do": "control", "on": False}, sound("room/tram_run.mp3"),
      msg("The tram jolts, whines, and slides out of the depot into the rain."), {"do": "wait", "seconds": 2.0},
      {"do": "move", "room": "lt_cable_yard", "spawn": "tram"}, stop(), cond=[has("tram_key")], name="The tram to the cable yard")
dp.on(when_prop("tram_cab"), msg("The controls are locked to a key switch. The dispatcher will have the key."))

# --- Depot office ---------------------------------------------------------------------------------
of = office
of.prop("desk", -0.5, -1.6, 2.2, 0.8, 0.8, WOOD, desc="the dispatcher's desk: route boards, a dead radio, a green lamp, the last dispatch sheet")
of.prop("key_cabinet", -2.95, 0.5, 0.1, 0.6, 0.8, STEEL, y=1.1, block=False, desc="a key cabinet on the west wall, tram keys on numbered hooks")
of.prop("window", -1.2, 2.45, 2.4, 0.05, 1.0, GLASS, y=1.0, glass=True, block=False, desc="an internal window in the south wall over the depot floor")
of.prop("route_map", 1.0, -2.47, 1.6, 0.04, 1.0, WHITE, y=1.2, block=False, desc="a route map of Lowtide's tram lines on the north wall")
of.prop("lockers", 2.6, -1.4, 0.6, 1.2, 1.9, [0.3, 0.35, 0.4], desc="a pair of lockers")
of.light(-0.5, -1.6, [0.6, 1.0, 0.6], power=80, energy=0.7, y=1.2)
of.light(-1.2, 2.0, AMBER, power=100, energy=0.5)
of.enemy("picker_bruiser", -1.0, 0.5, yaw=90)
of.enemy("picker", 0.8, -0.5, yaw=180)
of.on(when_prop("key_cabinet"), {"do": "offer", "item": "tram_key"}, setv("tram_taken"), stop(), cond=[var("tram_taken", neg=True)])
of.on(when_prop("key_cabinet"), msg("Empty hooks. The Pickers took the rest for the brass."))
note(of, "desk", "The last dispatch sheet:\n\n_\"Tram 9 parked in the depot, charged off the billboard feed. Route: depot to the cable yard by the bridge, and back. Key's in the cabinet. If the Pickers come, let them have the copper. Not the key.\"_", preview="tram_key")

# --- Church ----------------------------------------------------------------------------------------
ch = church
for side, x in (("w", -2.75), ("e", 2.75)):
    for i, z in enumerate((-3.0, -1.0, 1.0, 3.0)):
        ch.prop(f"pew_{side}{i}", x, z, 3.5, 0.6, 0.9, WOOD, desc="a wooden pew, water lapping round its feet")
ch.prop("altar", 0.0, -5.6, 2.4, 1.0, 1.0, WHITE, desc="the altar, candles burnt down to stubs")
ch.prop("cross", 0.0, -6.95, 1.6, 0.05, 2.5, NEON_CYAN, y=2.8, emit=3, block=False, desc="a neon cross on the north wall, buzzing cyan")
ch.prop("statue_w", -4.3, -5.5, 0.8, 0.8, 2.4, CONCRETE, shape="cylinder", desc="a saint's statue wrapped in black cable")
ch.prop("statue_e", 4.3, -5.5, 0.8, 0.8, 2.4, CONCRETE, shape="cylinder", desc="a second statue, its face lost under cable")
ch.prop("hymn_board", 4.95, -2.0, 0.04, 0.8, 1.2, WOOD, y=1.4, block=False, desc="the hymn board on the east wall, its number cards gone")
ch.prop("notice", -4.97, 1.0, 0.04, 0.6, 0.8, WHITE, y=1.3, block=False, desc="a parish notice pinned to the west wall")
ch.prop("windows", -4.97, -1.0, 0.04, 6.0, 4.0, PINK, y=3.0, block=False, desc="tall stained-glass windows in the west wall, broken out, pink and cyan neon pouring through")
ch.prop("flood", 0.0, 0.5, 9.0, 12.0, 0.01, WATER, block=False, desc="a skin of water over the flagstones, the neon reflected in it")
ch.light(0.0, -5.5, WARM, power=150, energy=0.7, y=1.6)
ch.light(0.0, -6.5, NEON_CYAN, power=200, energy=0.8, y=3.5)
ch.light(-4.0, -1.0, NEON_PINK, power=200, energy=0.7, y=4.0)
ch.light(0.0, 3.0, COLD, power=150, energy=0.4, y=7.0)
ch.item("blodex", 0.6, -5.6, y=1.0, yaw=0)
ch.enemy("zombie", -2.5, -2.0, yaw=90, id="ch_pew1", down=True, wake_sees=True)
ch.enemy("zombie", 2.5, 2.0, yaw=-90, id="ch_pew2", down=True, wake_sees=True)
ch.enemy("zombie", 0.0, 0.0, yaw=0, patrol=[[0.0, -4.0], [0.0, 5.0]])
ch.enemy("grey_runner", -3.5, 5.5, yaw=180)
ch.panels["crypt_pad"] = {"type": "keypad", "code": "314"}
ch.on(when_door("to_lt_crypt"), {"do": "panel", "panel": "crypt_pad"}, stop(), cond=[door_locked("to_lt_crypt")])
ch.on({"on": "panel_solved", "panel": "crypt_pad"}, unlock("to_lt_crypt"), sound("room/iron_gate.mp3"),
      msg("The keypad chirps. The iron gate unlatches with a clang that rings round the nave."))
note(ch, "notice", "A parish notice, the ink run with damp:\n\n_\"The crypt is locked to keep the drowned out, and its lock is set to this Sunday's hymn. Members, ask the verger. Our hymnal has gone to the pawnshop by the market until the collection can buy it back.\"_")
look_at(ch, "hymn_board", "The hymn board. The cards for this Sunday's hymn are gone; only their hooks are left.")

# --- Crypt ---------------------------------------------------------------------------------------
cr = crypt
cr.prop("tomb_1", -1.5, -1.0, 1.0, 2.2, 0.9, CONCRETE, desc="a stone tomb, its lid cracked")
cr.prop("tomb_2", 1.5, 1.2, 1.0, 2.2, 0.9, CONCRETE, desc="a stone tomb with a carved effigy")
cr.prop("niches_w", -3.75, 0.0, 0.5, 9.0, 2.2, [0.25, 0.23, 0.2], y=0.4, block=False, desc="ossuary niches along the west wall, skulls and candles")
cr.prop("niches_e", 3.75, 0.0, 0.5, 9.0, 2.2, [0.25, 0.23, 0.2], y=0.4, block=False, desc="ossuary niches along the east wall")
cr.prop("heap", 0.0, -4.2, 2.4, 1.2, 0.5, [0.3, 0.32, 0.3], desc="a heap of grey-wired bodies under the storm drain, burned, dumped from the post above")
cr.prop("vault_cable", 0.0, 0.0, 0.3, 10.0, 0.3, CABLE, y=3.2, block=False, desc="black cable forced through the cracks of the vault")
cr.prop("floodwater", 0.0, 1.0, 7.0, 7.0, 0.01, WATER, block=False, desc="water on the crypt floor")
cr.light(0.0, 2.0, WARM, power=100, energy=0.5, y=1.0)
cr.light(0.0, -4.0, SICK, power=150, energy=0.7, y=0.8)
cr.item("magazine", -3.3, 3.5, yaw=30)
cr.item("blodex", 3.3, -2.0, yaw=-40)
cr.enemy("relapse_elder", 0.0, -2.6, yaw=0, id="cr_elder")
cr.enemy("relapse", -2.5, 2.5, yaw=90, id="cr_r1", down=True, wake_sees=True)
cr.enemy("relapse", 2.6, -3.2, yaw=-90, id="cr_r2", down=True, wake_sees=True)
cr.on({"on": "enemy_sees", "enemy": "cr_elder"}, msg("More of them with my face. One looks older than the rest, as if it has had years in the wire."), once=True)
cr.on({"on": "enemy_dead", "enemy": "cr_elder"}, msg("Orison drops them down the drain and burns what's left. They didn't burn enough."), once=True)

# --- Orison post ------------------------------------------------------------------------------------
po = post
po.prop("sandbags_1", -1.5, 1.0, 3.0, 0.8, 1.1, [0.45, 0.4, 0.3], desc="a sandbag line, steaming in the rain")
po.prop("sandbags_2", 2.5, -1.5, 2.4, 0.8, 1.1, [0.45, 0.4, 0.3], desc="a second sandbag line")
po.prop("cabin", -4.0, -3.0, 3.0, 2.6, 2.8, WHITE, desc="a prefab Orison command cabin with a satellite dish, a purge order taped to its door")
po.prop("locker", -1.0, -4.6, 1.2, 0.6, 2.0, [0.85, 0.85, 0.88], desc="a white Orison equipment locker")
po.prop("barrel", 3.5, 2.5, 0.7, 0.7, 1.0, RUST, shape="cylinder", desc="a burn barrel, flames licking out")
po.prop("flood", 5.0, -4.0, 0.6, 0.6, 3.5, DARK, desc="a floodlight on a pole, blazing")
po.prop("bodies", -4.5, 2.6, 2.2, 1.4, 0.3, [0.1, 0.08, 0.07], block=False, desc="a pile of burned bodies")
po.prop("banners", 0.0, -4.97, 6.0, 0.04, 2.0, WHITE, y=1.8, block=False, desc="Orison banners hung on the tower walls round the yard")
po.light(5.0, -4.0, [1.0, 0.97, 0.9], power=400, energy=1.3, range_=12, y=3.4)
po.light(3.5, 2.5, [1.0, 0.55, 0.2], power=120, energy=0.9, y=1.3)
po.light(-3.0, 1.0, NEON_PINK, power=120, energy=0.4)
po.emitter("barrel_fire", "fire_smoke", 3.5, 2.5, y=1.0)
po.enemy("sweeper", 0.5, -2.6, yaw=180, id="po_sweep1")
po.enemy("sweeper", 0.0, -0.3, yaw=90, patrol=[[-3.0, -0.3], [4.0, -0.3]])
po.enemy("sweeper", 3.5, -3.5, yaw=180)
po.on({"on": "enemy_sees", "enemy": "po_sweep1"}, msg("Orison. They burn anything that comes out of the Lazaret. That includes me."), once=True)
po.on(when_prop("locker"), msg("Not while they're still shooting at me."), stop(), cond=[SOME_LEFT])
po.on(when_prop("locker"), {"do": "offer", "item": "bridge_pass"}, setv("pass"), stop(), cond=[var("pass", neg=True)])
po.on(when_prop("locker"), msg("Spare filters and fuel for the flamers. Nothing else I can use."))
note(po, "cabin", "Orison purge order 77-L, taped to the cabin door:\n\n_\"Anything that comes up out of the Lazaret is to be burned on sight. That includes our own staff. Especially anything that looks clean. The bridge stays shut to all traffic without an Orison pass.\"_")

# --- Apartments ------------------------------------------------------------------------------------
ap = apartments
ap.prop("bed", -2.8, -3.5, 1.4, 2.0, 0.6, [0.4, 0.4, 0.45], desc="an unmade bed")
ap.prop("kitchen", 3.6, -2.0, 0.7, 2.4, 0.95, WHITE, desc="a kitchenette: a hotplate, ration tins, a water filter")
ap.prop("desk", -3.4, 1.0, 0.9, 1.6, 0.8, DARK, desc="a desk with a terminal still logged in")
ap.prop("screen", -3.6, 1.0, 0.05, 0.9, 0.5, SCREEN, y=0.9, emit=2, block=False, desc="the terminal's screen, glowing")
ap.prop("defector", -2.6, 1.0, 0.6, 0.6, 1.0, [0.3, 0.32, 0.36], block=False, desc="the defector, dead in the desk chair, an Orison uniform jacket over its back")
ap.prop("window", 0.0, -4.97, 3.0, 0.05, 1.4, GLASS, y=1.0, block=False, desc="a rain-streaked window over Lowtide, the Mast's light far off")
ap.prop("evidence", 3.95, 2.5, 0.04, 2.0, 1.2, WHITE, y=1.0, block=False, desc="a wall of printouts and photos: the Lazaret, the Mast, Halden Vey's face circled in red")
ap.prop("barricade", -1.6, 4.2, 1.2, 0.6, 1.2, WOOD, desc="a wardrobe dragged aside from the door")
ap.light(-3.0, 1.0, WARM, power=100, energy=0.6, y=1.3)
ap.light(0.0, -4.0, NEON_PINK, power=100, energy=0.5, y=1.5)
ap.item("blodex", 3.6, -2.6, y=0.95, yaw=20)
ap.item("magazine", 3.6, -1.4, y=0.95, yaw=-60)
ap.item("magazine", -2.8, -2.2, yaw=30)
ap.enemy("zombie", 1.5, -3.6, yaw=180, id="ap_down", down=True, wake_sees=True)
ap.enemy("hollow_stalker", 0.0, 3.0, yaw=180, id="ap_hollow", off=True)
note(ap, "desk", "The terminal is still logged in. The last entries, by an Orison data officer:\n\n_\"I ran the Lazaret's training relay for two years. I thought we were teaching Tenant to fight. We weren't. Every session, every dodge and every kill went up the relay to the Mast, into the next body Vey is growing. The subject isn't the student. The subject is the teacher.\"_\n\n_\"Whoever is in that tank is training the Patron's next body, and every time they practise, Halden Vey learns how they move. I told the post commander. Tomorrow I try the bridge.\"_", preview="screen")
ap.on(when_prop("desk"), setv("read_log"), spawn_enemy("ap_hollow"), msg("Every fight I've had went up the wire to them. Behind me, the door creaks. A Hollow ducks in."),
      once=True, name="The log read: a Hollow comes in")

# --- Server cafe ------------------------------------------------------------------------------------
sc = cafe
sc.prop("booths", -1.0, -2.9, 5.0, 0.8, 1.2, DARK, desc="a row of terminal booths along the north wall, screens still scrolling")
sc.prop("booth_glow", -1.0, -3.3, 4.8, 0.02, 0.6, SCREEN, y=1.0, emit=2, block=False, desc="the booths' screens")
sc.prop("tables", 0.0, -0.8, 4.0, 0.8, 0.75, DARK, desc="a middle row of terminal tables, chairs pushed back")
sc.prop("counter", 0.0, 2.9, 3.0, 0.8, 1.0, WOOD, desc="the cafe counter, a dead noodle machine and a tip jar")
sc.prop("relay_cage", 3.75, -2.0, 0.4, 1.4, 2.8, CABLE, block=False, desc="a cage of cables on the east wall round the relay node, glowing cyan")
sc.prop("ceiling", 0.0, 0.0, 8.0, 7.0, 0.3, CABLE, y=2.9, block=False, desc="a jungle of black cable hanging from the ceiling")
relay_node(sc, 3.4, -2.0, yaw=-90, tank=(-3.35, -1.9, 90), chair=(-3.2, -0.3))
sc.light(-1.0, -2.0, SCREEN, power=150, energy=0.6, y=1.5)
sc.light(3.4, -2.0, NEON_CYAN, power=120, energy=0.9, y=1.2)
sc.enemy("zombie", -2.0, -2.1, yaw=180, id="sc_booth1", down=True, wake_sees=True)
sc.enemy("zombie", 0.5, -2.1, yaw=180, id="sc_booth2", down=True, wake_sees=True)
note(sc, "booths", "A message left open on one of the booth screens:\n\n_\"If you're reading this you got past the post. The relay here still syncs, and it'll bring you back if you fall. Don't trust it. Everything it saves goes to the Mast.\"_", preview="screen")

# --- Cable yard -----------------------------------------------------------------------------------
cy = yard
cy.prop("tram", 0.5, 4.8, 8.0, 2.2, 3.0, [0.55, 0.45, 0.2], desc="the tram standing at the terminus along the south side")
cy.prop("tram_cab", -4.2, 4.8, 1.4, 2.2, 3.0, [0.5, 0.4, 0.18], desc="the tram's cab, its key switch")
cy.prop("platform", 0.5, 3.4, 9.0, 0.6, 0.2, CONCRETE, block=False, desc="the terminus platform edge")
cy.prop("spool_1", -3.5, -2.5, 2.4, 2.4, 1.6, WOOD, shape="cylinder", desc="a cable drum taller than a person, wound with black cable")
cy.prop("spool_2", 2.0, -0.5, 2.0, 2.0, 1.4, WOOD, shape="cylinder", desc="a second cable drum")
cy.prop("pylon", 5.5, -4.0, 0.8, 0.8, 6.5, CABLE, desc="a pylon strangled in black cable")
cy.prop("barrel", -5.5, 1.5, 0.7, 0.7, 1.0, RUST, shape="cylinder", desc="a burning barrel")
cy.prop("camp", 5.0, 1.5, 2.4, 2.0, 1.8, [0.3, 0.3, 0.35], desc="a Picker camp: tarps over a scrap shelter, stripped cable in coils")
cy.prop("bridge_lights", 0.0, -5.97, 14.0, 0.04, 7.0, [0.12, 0.12, 0.15], block=False, desc="the fence and towers to the north, the bridge's lights beyond")
cy.light(-5.5, 1.5, [1.0, 0.55, 0.2], power=150, energy=1.0, y=1.3)
cy.light(2.0, -3.0, NEON_CYAN, power=200, energy=0.6, y=5.0)
cy.light(0.0, 3.0, WARM, power=150, energy=0.6, y=4.0)
cy.emitter("barrel_fire", "fire_smoke", -5.5, 1.5, y=1.0)
cy.spawn("tram", -2.0, 2.8, 180)
cy.item("blodex", 5.0, 0.2, yaw=40)
cy.enemy("picker", -4.6, 0.6, yaw=90, id="cy_fire", down=True, wake_sees=True)
cy.enemy("picker_bruiser", 0.0, 2.3, yaw=90, patrol=[[-3.0, 2.3], [3.0, 2.3]])
cy.enemy("grey_runner", 0.0, -4.0, yaw=0)
cy.enemy("sweeper", 3.0, -3.0, yaw=180, id="cy_sweep", off=True)
cy.on({"on": "enter_room"}, {"do": "control", "on": True}, name="Off the tram: control back")
cy.on({"on": "enter_room"}, spawn_enemy("cy_sweep"), msg("A sweeper on my trail. They know someone took a pass from the post."),
      cond=[var("pass")], once=True, name="With the pass, a sweeper follows")
cy.on(when_prop("tram_cab"), ask("Take the tram back to the depot?"), {"do": "control", "on": False}, sound("room/tram_run.mp3"),
      msg("The tram lurches off into the rain, back toward the market."), {"do": "wait", "seconds": 2.0},
      {"do": "move", "room": "lt_tram_depot", "spawn": "tram"}, stop(), cond=[has("tram_key")], name="The tram back to the depot")
cy.on(when_prop("tram_cab"), msg("The controls are locked to a key switch."))

# --- Bridge gate ------------------------------------------------------------------------------------
bg = gate
bg.prop("booth_1", -2.0, -2.0, 1.4, 2.0, 2.6, [0.3, 0.32, 0.35], desc="a toll booth with smashed glass")
bg.prop("booth_2", 4.0, -2.0, 1.4, 2.0, 2.6, [0.3, 0.32, 0.35], desc="a second toll booth with an Orison logo")
bg.prop("block_1", -4.0, 1.5, 2.0, 0.8, 0.9, CONCRETE, desc="a concrete road block")
bg.prop("block_2", 1.5, 1.0, 2.0, 0.8, 0.9, CONCRETE, desc="a concrete road block, sprayed with Picker tags")
bg.prop("car", -4.5, -3.5, 2.0, 1.2, 1.3, [0.15, 0.12, 0.1], desc="a burned-out car")
bg.prop("arch", 2.0, -3.6, 2.4, 0.3, 3.0, STEEL, block=False, desc="a scanner arch in front of the barrier gate, its pass reader glowing red")
bg.prop("tower", 5.3, 3.8, 0.8, 0.8, 5.0, DARK, desc="a searchlight tower")
bg.prop("barrier", 0.0, -4.97, 12.0, 0.04, 3.5, [0.5, 0.45, 0.2], block=False, desc="Orison's barrier wall across the bridge approach, the gate in it")
bg.light(5.3, 3.8, [1.0, 0.97, 0.9], power=400, energy=1.3, range_=12, y=5.0)
bg.light(2.0, -4.0, EMERGENCY, power=150, energy=0.8, y=3.0)
bg.light(-3.0, 0.0, NEON_PINK, power=150, energy=0.4)
bg.enemy("sweeper_captain", 2.0, -2.4, yaw=0, id="bg_captain")
bg.enemy("hollow_elite", -2.5, 0.0, yaw=90, id="bg_elite")
bg.enemy("sweeper", 3.5, 1.8, yaw=0)
bg.on({"on": "enemy_sees", "enemy": "bg_captain"}, msg("An Orison captain, and a Hollow in black armour beside them. They aren't working together. They both just want me."), once=True)
bg.on({"on": "enemy_dead", "enemy": "bg_elite"}, msg("It fought like I do. It learned from me."), once=True)
bg.on(when_door("to_lt_bridge"), msg("Not with them still on me."), stop(), cond=[door_locked("to_lt_bridge"), SOME_LEFT])
item_door(bg, "to_lt_bridge", "bridge_pass", used="The reader blinks green. The barrier gate grinds up.")

# --- Bridge -------------------------------------------------------------------------------------
br = bridge
br.prop("car_1", -1.5, 2.0, 1.6, 3.4, 1.3, [0.25, 0.3, 0.35], desc="an abandoned car, doors open, rain pooling on its seats")
br.prop("car_2", 1.5, -3.0, 1.6, 3.4, 1.3, [0.4, 0.15, 0.1], desc="an abandoned car on its rims")
br.prop("rail_w", -2.95, 0.0, 0.1, 16.0, 1.1, STEEL, block=False, desc="the west guard rail, the river far below")
br.prop("rail_e", 2.95, 0.0, 0.1, 16.0, 1.1, STEEL, block=False, desc="the east guard rail")
br.prop("stays", 0.0, 0.0, 6.0, 16.0, 0.1, CABLE, y=5.8, block=False, desc="cable stays slanting up into the dark, every one choked with black cable")
br.prop("mast_view", 0.0, -7.95, 6.0, 0.05, 6.0, [0.2, 0.22, 0.3], block=False, desc="the bridge running on north into the rain, and at its end the Mast: a spire of light over the city")
br.light(0.0, 4.0, COLD, power=200, energy=0.5, y=5.0)
br.light(0.0, -6.0, [0.8, 0.85, 1.0], power=250, energy=0.7, y=5.0)
br.enemy("hollow_stalker", 0.0, -2.0, yaw=180, patrol=[[0.0, -1.0], [0.0, -6.0]])
br.enemy("relapse", 1.0, 5.0, yaw=180, id="br_down", down=True, wake_sees=True)
br.area("far_end", -3.0, -8.0, 3.0, -6.2)
br.on({"on": "enter_area", "area": "far_end"}, {"do": "control", "on": False},
      msg("The bridge runs on into the rain. At the far end, the Mast. Whatever I was, the answer is up there."),
      {"do": "wait", "seconds": 2.0}, {"do": "move", "room": "mt_lobby", "spawn": "from_bridge"},
      once=True, name="End of Act II: on to the Mast")

# --- Life: tones, named lights, particles, loose things with physics ----------------------------------
TONES = {subway: NEON_CYAN, market: NEON_PINK, noodle: WARM, pawnshop: AMBER, clinic: COLD, alley: NEON_PINK,
         rooftops: COLD, canal: NEON_CYAN, sluice: AMBER, depot: AMBER, office: WARM, church: COLD, crypt: WARM,
         post: COLD, apartments: WARM, cafe: NEON_CYAN, yard: WARM, gate: COLD, bridge: COLD}
for room, tone in TONES.items():
    room.tone = tone
LIGHT_NAMES = {
    subway: ["strip_light", "vending_glow", "stairs_spill"],
    market: ["stall_neon_w", "stall_neon_e", "lanterns", "depot_sign"],
    noodle: ["counter_lamp", "relay_glow"],
    pawnshop: ["tube", "parts_sign"],
    clinic: ["surgical_lamp"],
    alley: ["pink_signs", "cyan_sign", "rain_light"],
    rooftops: ["city_cyan", "city_pink"],
    canal: ["tower_neon_n", "tower_neon_s"],
    sluice: ["caged_lamp"],
    depot: ["work_lamp_w", "work_lamp_workshop", "skylight_neon"],
    office: ["desk_lamp", "depot_window"],
    church: ["altar_candles", "neon_cross", "window_neon", "high_window"],
    crypt: ["candles", "wire_glow"],
    post: ["floodlight", "barrel_glow", "tower_neon"],
    apartments: ["desk_lamp", "window_neon"],
    cafe: ["booth_screens", "relay_glow"],
    yard: ["barrel_glow", "pylon_neon", "tram_lamp"],
    gate: ["searchlight", "gate_warning", "street_neon"],
    bridge: ["bridge_lamp_s", "mast_glow"],
}
for room, names in LIGHT_NAMES.items():
    for li, nm in zip(room.lights, names):
        li.setdefault("name", nm)

# Subway
subway.physics("bin", "trash_can", -3.5, -2.5)
subway.physics("box", "cardboard_box", 0.2, -2.5, yaw=20)
subway.physics("bucket", "bucket", -2.9, 0.7)
subway.physics("cone", "traffic_cone", 2.6, -1.2)

# Market: steam from a grate, a broken sign spitting sparks
market.prop("grate", 2.0, -0.3, 1.0, 1.0, 0.01, DARK, block=False, desc="a storm grate in the cobbles breathing steam")
market.emitter("grate_steam", "smoke", 2.0, -0.3, y=0.05, rate=0.7)
market.emitter("sign_sparks", "sparks", 6.85, -4.3, y=2.6, normal=(-1, 0, 0), rate=0.4)
market.physics("chair_1", "plastic_chair", -3.0, -0.7, yaw=30)
market.physics("chair_2", "plastic_chair", 0.6, -1.3, yaw=-60)
market.physics("stool", "stool", -1.5, 1.3)
market.physics("bin", "trash_can", 5.2, 0.8)
market.physics("cone", "traffic_cone", -5.2, 4.0)
market.physics("barrel", "barrel", -6.3, 3.5)

# Noodle bar
for i, x in enumerate((-2.0, -1.0, 0.0, 1.0)):
    noodle.physics(f"stool_{i}", "stool", x, -1.2, yaw=15 * i)
noodle.physics("chair", "plastic_chair", -0.6, 2.2, yaw=90)

# Pawnshop
pawnshop.physics("box_1", "cardboard_box", -2.3, -2.4)
pawnshop.physics("box_2", "cardboard_box", 0.0, 2.5, yaw=40)
pawnshop.physics("bucket", "bucket", 2.7, -0.1)

# Clinic
clinic.physics("iv", "iv_stand", -0.4, 0.3)
clinic.physics("cart", "med_cart", 1.4, 2.2, yaw=90)
clinic.physics("bucket", "bucket", -1.2, -1.5)

# Alley
alley.physics("bin", "trash_can", 1.4, 1.5)
alley.physics("box", "cardboard_box", -1.4, 4.4, yaw=25)
alley.physics("cone", "traffic_cone", 1.2, -1.5)

# Rooftops: the middle billboard sparks as the power comes back
rooftops.emitter("bb_sparks", "sparks", -1.5, -4.5, y=3.0, normal=(0, 0, 1), off=True)
rooftops.on({"on": "var", "var": "billboards"}, {"do": "emitter_on", "emitter": "bb_sparks", "room": ""}, cond=[var("billboards")],
            once=True, name="The billboard spits sparks as it comes on")
rooftops.physics("bucket", "bucket", -0.5, 2.8)
rooftops.physics("canister", "gas_canister", 6.3, -3.0)
rooftops.physics("crate", "crate", -4.0, -1.5, yaw=15)

# Canal
canal.physics("crate", "crate", -3.5, -3.4, yaw=10)
canal.physics("barrel", "barrel", 5.2, -3.3)
canal.physics("bucket", "bucket", -1.0, 1.0)

# Sluice
sluice.physics("bucket", "bucket", -2.6, 2.6)
sluice.physics("canister", "gas_canister", 2.9, -2.8)

# Depot
depot.physics("crate_1", "crate", -4.4, -4.2)
depot.physics("crate_2", "crate", -5.1, -4.2, yaw=25)
depot.physics("barrel", "barrel", 6.3, -3.5)
depot.physics("canister", "gas_canister", 3.5, 1.2)
depot.physics("box", "cardboard_box", 2.5, -4.2)

# Depot office
office.physics("chair", "office_chair", -0.5, -0.9, yaw=160)
office.physics("box", "cardboard_box", 2.5, 0.2)

# Church
church.physics("bucket", "bucket", 3.6, -4.4)
church.physics("box", "cardboard_box", 4.2, 6.0, yaw=30)

# Crypt
crypt.physics("bucket", "bucket", -3.0, -3.5)

# Orison post: the burned bodies still smoulder
post.emitter("bodies_smoke", "smoke", -4.5, 2.6, y=0.3, rate=0.5)
post.physics("barrel", "barrel", 4.6, 3.6)
post.physics("crate", "crate", -2.0, -2.4)
post.physics("canister", "gas_canister", 0.1, -4.5)
post.physics("cone", "traffic_cone", 1.0, 3.5)

# Apartments
apartments.physics("bin", "trash_can", 3.5, 0.0)
apartments.physics("box", "cardboard_box", 1.6, 4.2)
apartments.physics("chair", "plastic_chair", 1.0, -1.0, yaw=-30)

# Server cafe: a cut cable in the ceiling spits sparks
cafe.emitter("cable_sparks", "sparks", -2.5, 1.5, y=2.8, normal=(0, -1, 0), rate=0.5)
cafe.physics("chair_1", "office_chair", -1.5, 0.0, yaw=170)
cafe.physics("chair_2", "office_chair", 0.5, 0.0, yaw=200)
cafe.physics("chair_3", "office_chair", -0.8, -2.0)
cafe.physics("bin", "trash_can", -3.4, 2.7)

# Cable yard
yard.physics("barrel", "barrel", -6.2, 3.0)
yard.physics("cone_1", "traffic_cone", 0.5, -3.0)
yard.physics("cone_2", "traffic_cone", -0.8, -4.6)
yard.physics("canister", "gas_canister", 6.2, 3.2)
yard.physics("crate", "crate", -6.0, -4.5)

# Bridge gate: the burned-out car still smokes
gate.emitter("car_smoke", "smoke", -4.5, -3.5, y=1.3, rate=0.6)
gate.physics("cone_1", "traffic_cone", 0.2, -3.8)
gate.physics("cone_2", "traffic_cone", 0.5, -0.3)
gate.physics("cone_3", "traffic_cone", -3.0, 3.0)
gate.physics("barrel", "barrel", -5.3, 0.2)

# Bridge: a severed cable stay sparks against the east rail
bridge.emitter("stay_sparks", "sparks", 2.9, -5.0, y=3.0, normal=(-1, 0, 0), rate=0.4)
bridge.physics("cone_1", "traffic_cone", -1.6, 5.8)
bridge.physics("cone_2", "traffic_cone", 2.0, 4.0)
bridge.physics("barrel", "barrel", -2.2, -3.5)

# --- What each camera sees (D-290 cameras: on the viewer's side, alternate corners; 'fight' high over the south wall) ---
FIGHT = "High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: "
subway.see = {
    "a": "From the south-west corner high over the flooded track, looking north-east: the wrenched-open lift doors near on the left (west wall), the rope of rain through the roof, the LOWTIDE CENTRAL mosaic and the bench on the north wall, the pink vending machine, the turnstiles and the stairs up to the market far right.",
    "b": "From the middle of the south side over the black water, looking north-west: the rope of rain on the left, the bench and the station-name mosaic ahead, the vending machine near right, the lift doors on the far west wall.",
    "c": "From the south-east corner over the sunk train, looking north-west: the train's roof just below on the left, the turnstiles on the right, the tiled stairs up to the market ahead, the vending machine, the mosaic and the lift doors far off at the west end.",
    "fight": FIGHT + "the sunk train and black water below, the platform with the bench, vending machine and mosaic, the turnstiles and stairs to the right.",
}
market.see = {
    "a": "From the south-west corner high up, looking north-east across the square: food stalls under tarps on the right, the chained canal gate on the west wall (left), the steaming storm grate and puddles, the fish crates, the alley mouth and the noodle bar's door on the north side, the depot shutter and the sparking neon sign on the far east wall (right).",
    "b": "From the middle of the south side high up, looking north-west: a stall near on the left, the steaming grate and puddles, the depot shutter and the broken neon sign on the right, the canal gate far left, the tower fronts on the north side with the noodle bar and the alley mouth.",
    "c": "From the south-east corner high up, looking north-west: stalls on the left, the depot shutter and its sparking neon sign close on the right (east wall), the canal gate across the square far left, the noodle bar and the alley mouth in the north tower fronts.",
    "fight": FIGHT + "the stalls, puddles and steaming grate, the pawnshop door and the depot shutter on the right, the canal gate on the left, the noodle bar and the alley ahead.",
}
noodle.see = {
    "a": "From the south-west corner, looking north-east: the relay node glowing in its cable shrine near on the left (west wall), paper lanterns, the counter with its steaming pots and neon menus ahead, the Orison flyer on the east wall (right).",
    "b": "From the south-east corner by the sliding door, looking north-west: the Orison flyer near on the right, the counter, the steaming pots and neon menus, the relay node's cyan shrine far left on the west wall.",
}
pawnshop.see = {
    "a": "From high on the west wall beside the door, looking north-east: the ledger open on the counter behind its bulletproof screen, the mesh cage of tools behind, the junk shelves on the right (east wall).",
    "b": "From the south-east corner, looking north-west: the pink WE BUY PARTS sign near on the left, the counter and its screen on the right with the ledger, the barred door to the market on the far west wall.",
}
clinic.see = {
    "a": "From high on the west wall, looking north-east: the surgical lamp and chair close on the right, the medicine shelves, the organ coolers in the far corner, the flap to the market on the north wall (left).",
    "b": "From the south-east corner, looking north-west: the lamp and the surgical chair, the plastic curtain, the price board with the work order on the far west wall, the flap to the market far right.",
    "fight": FIGHT + "the curtain on the left, the chair under its lamp, the shelves on the right, the price board and the coolers beyond, the flap to the market ahead.",
}
alley.see = {
    "a": "The north stretch from high on the west side, looking north-east: the fire escape on the east wall (right), the crates, the ladder up to the rooftops at the end of the alley.",
    "b": "The middle from high on the east side, looking north-west: the pink signs on the west wall (left), the dumpster, the fire escape on the right, the steaming laundry vent, the crates and the ladder far off.",
    "c": "From the south end high on the west side, looking north-east: the cyan sign on the right, the pink signs on the left, the dumpster, the vent's steam, the fire escape climbing the east wall.",
    "fight": FIGHT + "the whole alley ahead: signs, dumpster, steam, the fire escape and the ladder at the far end.",
}
rooftops.see = {
    "a": "From the south-west corner high over the parapet, looking north-east: the cable-strangled antenna mast near, the water tank, the air-conditioning unit on the right, the dark billboards along the north edge receding right, the breaker housing at their far end. Variant 'lit': the billboards blaze with adverts, coloured light over the wet roof, the middle one spitting sparks.",
    "b": "From the middle of the south parapet, looking north-west: the water tank on the left, the billboards along the north edge, the breaker housing on the right. Variant 'lit' as camera a.",
    "c": "From the south-east corner, looking north-west: the air-conditioning unit near on the left, the breaker housing ahead under the third billboard, the billboards and the water tank receding left. Variant 'lit' as camera a.",
    "fight": FIGHT + "the tank and the air-conditioning unit, the three billboards and the breaker housing along the north edge. Variant 'lit' as camera a.",
}
canal.see = {
    "a": "From the south-west corner high over the water, looking north-east: the half-sunk cart near on the right, the stone steps down from the towpath, the black canal with the moored sampan, the bollard and the railing along the towpath, the sluice house door and the market gate far right. Variant 'drained': mud instead of water, the cart and sampan stranded.",
    "b": "From the middle of the south side over the water, looking north-west: the cart on the left, the canal, the towpath railing, the drowned culvert arch far left in the west wall, the sluice house door on the right, the steps. Variant 'drained': the culvert exposed and dripping, the canal bed walkable.",
    "c": "From the south-east corner over the water, looking north-west: the sampan near on the left, the market gate on the right (east wall), the cart, the railing, the sluice house door ahead, the steps far left. Variant 'drained' as camera a.",
    "fight": FIGHT + "the canal and the towpath, the culvert on the left, the sampan and the market gate on the right, the sluice house door ahead. Variant 'drained' as camera b.",
}
sluice.see = {
    "a": "From high on the west wall, looking north-east: the winding gear close on the left, the valve spindle on the north wall (the valve wheel is a mesh), the pump pit and the keeper's desk on the right, the gauge board ahead on the east wall. Variant 'drained': the gauge near zero, the pit empty.",
    "b": "From the south-east corner, looking north-west: the pump pit in the middle, the valve spindle on the north wall, the winding gear on the far side. Variant 'drained' as camera a.",
    "fight": FIGHT + "the desk on the right, the pump pit, the gauge board, the winding gear on the left and the valve on the north wall. Variant 'drained' as camera a.",
}
depot.see = {
    "a": "From the south-west corner high over the tram, looking north-east: broken skylights, the staff lockers and the faded depot sign on the north wall, the workshop far right (bench, hoist chain, lathe), the DISPATCH door far along the north wall.",
    "b": "From the middle of the south side high up, looking north-west: the tram wires overhead, the hoist and lathe on the right, the market shutter on the far west wall (left), the DISPATCH door, the depot sign and the lockers.",
    "c": "From the south-east corner over the workshop, looking north-west: the workbench near, the hoist chain and the lathe, the DISPATCH door, the depot sign, the lockers far left.",
    "fight": FIGHT + "the tram and its cab just below, the market shutter on the left, the workshop on the right, the lockers, sign and DISPATCH door ahead.",
}
office.see = {
    "a": "From the south-west corner, looking north-east: the key cabinet close on the left (west wall), the dispatcher's desk with its green lamp, the route map on the north wall, the lockers on the right.",
    "b": "From the south-east corner by the door, looking north-west: the lockers on the right, the desk, the route map, the key cabinet on the far west wall (left).",
}
church.see = {
    "a": "From high on the west side near the altar end, looking north-east: the crypt gate on the left (north wall), the neon cross, the altar, the east pews on the right, the hymn board on the east wall, the cable-wrapped statue in the corner.",
    "b": "From high on the east side mid-nave, looking north-west: the east statue on the right, the pews in two blocks, water on the flagstones, the neon cross and the altar, the broken neon windows and the parish notice on the west wall, the crypt gate beyond.",
    "c": "From the south-west corner high up, looking north-east up the nave: the west pews close on the left, the east pews, the side door to the culvert on the east wall, the hymn board, the altar and statue far off.",
    "fight": FIGHT + "the whole nave: the pews either side of the aisle, the broken windows and notice on the left, the culvert door and hymn board on the right, the altar, statues and neon cross at the far end with the crypt gate.",
}
crypt.see = {
    "a": "From high on the west side, looking north-east: the cable through the vault, the carved tomb on the right, the heap of grey-wired bodies under the drain, the east niches, the rusted ladder up to the drain grate ahead.",
    "b": "From the south-east corner, looking north-west: the carved tomb near, the stairs up to the church on the left, water on the floor, the cracked tomb, the heap of bodies on the right, the west niches.",
    "fight": FIGHT + "both tombs, the niches either side, the water, the heap of bodies lit green and the ladder at the far end.",
}
post.see = {
    "a": "From the south-west corner high up, looking north-east: the sandbag lines on the right, the command cabin ahead, the white equipment locker and the Orison banners on the north side, the floodlight pole and the tower stair door far right.",
    "b": "From the middle of the south side, looking north-west: the burned bodies on the left, the sandbags, the floodlight on the right, the tower stair door, the cabin, the banners and the locker.",
    "c": "From the south-east corner, looking north-west: the burn barrel near on the left, the barred side gate on the right (east wall), the sandbags, the floodlight, the tower stair door, the cabin and the locker beyond.",
    "fight": FIGHT + "the burn barrel and the smouldering bodies either side, the sandbag lines, the cabin, the locker, the banners and the stair door ahead, the side gate on the right.",
}
apartments.see = {
    "a": "From high on the west side, looking north-east: the unmade bed close on the left, the rain-streaked window with the Mast's light, the kitchenette ahead on the east wall.",
    "b": "From the south-east corner by the door, looking north-west: the door and the dragged-aside wardrobe close on the left, the desk with its glowing terminal and the dead defector, the window on the right, the bed far off.",
    "fight": FIGHT + "the desk, the terminal and the defector on the left, the kitchenette on the right, the bed and the window ahead.",
}
cafe.see = {
    "a": "From the south-west corner, looking north-east: the steel back door close on the left, black cable hanging from the ceiling (sparking where one is cut), the tables, the glowing booths along the north wall, the glass street door and the relay node's cable cage far right.",
    "b": "From the south-east corner, looking north-west: the glass street door close on the right, the relay node in its cage, the tables, the booths, the back door on the far west wall.",
    "fight": FIGHT + "the tables and booths ahead, the back door on the left, the street door and the relay node on the right, the cable jungle overhead.",
}
yard.see = {
    "a": "From the south-west corner high up, looking north-east: the burning barrel and the terminus platform, the server cafe's door on the west wall, the Picker camp on the right, the cable drums, the strangled pylon and the fence gap toward the bridge far right.",
    "b": "From the middle of the south side high over the tram, looking north-west: the smaller drum, the barrel on the left, the pylon on the right, the big drum, the cafe door far left, the fence gap to the bridge on the right.",
    "c": "From the south-east corner, looking north-west: the Picker camp ahead, the platform on the left, the drums, the barrel, the pylon, the cafe door far left and the fence gap ahead.",
    "fight": FIGHT + "the tram and its cab below, the platform, the barrel and camp either side, the drums, the pylon and the fence gap ahead.",
}
gate.see = {
    "a": "From the south-west corner high up, looking north-east: the concrete blocks, the toll booths, the smoking burned-out car, the scanner arch and the red-lit barrier gate in the barrier wall ahead.",
    "b": "From the middle of the south side, looking north-west: the tagged block, the other block on the left, the toll booths, the scanner arch and the gate on the right, the burned-out car far off.",
    "c": "From the south-east corner, looking north-west: the blocks on the left, the Orison toll booth, the scanner arch and the gate ahead, the burned-out car far left.",
    "fight": FIGHT + "the blocks, the booths either side, the scanner arch and the gate ahead, the smoking car on the left.",
}
bridge.see = {
    "a": "The north stretch from high on the west side, looking north-east: the car on its rims on the right, and at the end of the bridge the Mast rising out of the city.",
    "b": "The middle from high on the east side, looking north-west: the open-doored car on the left, the car on its rims on the right, the west rail, the Mast far off.",
    "c": "From the south end high on the west side, looking north-east: the barrier gate behind on the right, the open-doored car close on the left, the rails, the other car, the Mast far off.",
    "fight": FIGHT + "the bridge running north between its rails, both cars, the cable stays converging toward the Mast.",
}
