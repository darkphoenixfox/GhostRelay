"""Each act's floor plan (D-297): where every drafted room lies on the map, so that the
place could be built. A room is (x, z of its north-west corner on the map, turn in
degrees[, (w, d) a new size]); the map's x runs east, z south. Rooms that link share a
stretch of wall, and their doors go in its middle. `passages` draws a corridor room
between two doors that can't meet: map points from the first room's door to the
second's, turning only at right angles.

The painted rooms (lz_tank_room, lz_hall, lz_decontamination, lz_office) keep their places in world.json.
"""

ACT_I = {
    "rooms": {
        # B4: the corridor runs north from lab storage; the canteen and morgue to the west,
        # the medbay to the east, the stairwell at its north end.
        "lz_corridor": (-8.93, -19.91, 0),
        "lz_cafeteria": (-17.93, -11.91, 0),
        "lz_kitchen": (-20.93, -17.91, 0),
        "lz_morgue": (-14.93, -19.91, 0),
        "lz_medbay": (-5.73, -11.91, 0),
        "lz_stairwell": (-11.33, -27.91, 0),
        "lz_generator": (-20.33, -26.91, 90),
        "lz_maintenance": (-3.33, -27.91, 90),
        # B3: the research lab over the stairwell, its wings around it.
        "lz_research": (-11.33, -37.91, 0, (14, 10)),
        "lz_dorms": (-21.33, -35.91, 90),
        "lz_server": (-18.33, -42.91, 0),
        "lz_observation": (-11.33, -41.91, 0),
        "lz_tank_hall": (-5.33, -49.91, 0),
        "lz_security": (2.67, -34.91, 0),
        "lz_armory": (10.67, -34.41, 0),
        "lz_checkpoint": (4.67, -44.91, 0),
        "lz_lift_lobby": (5.67, -50.91, 0),
        "lz_exit_shaft": (7.67, -54.91, 0),
    },
    "passages": {
        # The hall's east door: a service tunnel round the office and up to the stairwell.
        ("lz_hall", "lz_stairwell"): [(6.0, 9.4), (10.0, 9.4), (10.0, -21.9), (-3.33, -21.9)],
    },
}

ACT_II = {
    "rooms": {
        # The night market is the hub: the subway you come up from to the south, the
        # shops and the depot to the east, the alley to the rooftops north, the canal west.
        "lt_market": (160.0, -6.0, 0),
        "lt_subway": (161.0, 6.0, 0),
        "lt_pawnshop": (174.0, 0.0, 0),
        "lt_tram_depot": (174.0, -10.0, 0),
        "lt_depot_office": (182.0, -15.0, 0),
        "lt_noodle_bar": (167.0, -12.0, 0),
        "lt_alley": (161.0, -20.0, 0),
        "lt_rooftops": (156.0, -30.0, 0),
        "lt_clinic": (153.0, -8.0, 90),
        "lt_canal": (146.0, -2.0, 0),
        "lt_sluice": (146.0, -9.0, 0),
        # West over the canal: the church, its crypt, and north from there the way out.
        "lt_church": (136.0, -6.0, 0),
        "lt_crypt": (137.0, -16.0, 0),
        "lt_orison_post": (135.0, -26.0, 0),
        "lt_apartments": (127.0, -26.0, 0),
        "lt_server_cafe": (144.6, -33.0, 0),   # its door to the yard clear of the tram
        "lt_cable_yard": (134.0, -45.0, 0),
        "lt_bridge_gate": (135.0, -55.0, 0),
        "lt_bridge": (138.0, -71.0, 0),
    },
}

ACT_III = {
    "rooms": {
        # Up the Mast: lobby, atrium, and the elevator hall with its floors around it.
        "mt_lobby": (314.0, 0.0, 0),
        "mt_security": (326.0, 2.0, 0),
        "mt_atrium": (314.0, -14.0, 0),
        "mt_elevator_hall": (316.0, -24.0, 0, (10, 10)),
        "mt_rnd_lab": (306.0, -22.0, 0),
        "mt_boardroom": (326.0, -21.0, 0),
        "mt_archive": (326.0, -30.0, 0),
        "mt_offices": (314.0, -33.0, 0),
        # Down the lab's side: the vats, the server floor, and the Choir above them.
        "mt_hollow_vats": (304.0, -34.0, 0),
        "mt_server_floor": (302.0, -46.0, 0),
        "mt_cooling": (293.0, -43.0, 0),
        "mt_choir_antechamber": (302.0, -58.0, 0, (12, 12)),
        "mt_vey_office": (293.0, -56.0, 0),
        "mt_roof_garden": (290.0, -66.0, 0),
        "mt_arena": (314.0, -58.0, 0),
        "mt_choir": (302.0, -74.0, 0),
        "mt_uplink": (305.5, -81.0, 0),
    },
}

PLANS = {"I": ACT_I, "II": ACT_II, "III": ACT_III}
