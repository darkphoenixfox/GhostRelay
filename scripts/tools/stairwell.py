"""Scenery for the B4 stairwell and both ends of the inter-floor lift."""
from math import pi
from mathutils import Vector
from scenic import Set, finish


def dress(spec, powered, light):
    lower = spec['id'] == 'lz_stairwell'
    dark = finish('Gunmetal', (.039,.052,.065), .43,.6)
    alloy = finish('Brushed steel', (.38,.43,.48), .38,.62)
    black = finish('Gasket', (.005,.01,.015))
    amber = finish('Safety paint', (.88,.39,.021))
    red = finish('Oxide', (.38,.026,.008))
    white = finish('Stencil', (.86,.88,.84), glow=.24)
    live = powered or not lower
    hue = (.01,.76,1) if live else (1,.042,.006)
    lamp = finish('Lift status', hue, glow=4)
    door = next(p for p in spec['props'] if p['name']==('door_lz_north_b3' if lower else 'door_lz_stairwell'))
    x,_,z = door['pos']
    lift = Set((x,-z,0), pi if lower else 0)
    box = lift.box
    box(0,0,1.24,1.55,.105,2.48,dark,.025)
    box(0,-.055,1.07,1.27,.025,2.14,black)
    for s in (-1,1):
        box(.704*s,-.074,1.23,.112,.13,2.46,alloy,.013)
        box(.31*s,-.07,1.065,.608,.03,2.1,alloy)
        box(.035*s,-.087,1.065,.023,.009,2.1,dark)
        box(.31*s,-.088,.45,.6,.01,.12,dark)
        box(.31*s,-.088,.55,.6,.01,.019,amber)
        for i in range(5):
            box(.31*s,-.088,1.86+i*.027,.38,.01,.012,dark)
    box(0,-.087,.014,1.27,.14,.028,alloy)
    box(0,-.07,2.3,1.27,.05,.255,black)
    lift.stamp('LIFT   /   '+('B3' if lower else 'B4'),0 if lower else .1,-.099,2.3,.16 if lower else .135,lamp)
    box(.703,-.15,1.14,.108,.032,.36,black)
    for h in (1.08,1.2):
        lift.rod((.703,-.17,h),(.703,-.18,h),.032,lamp)
    light(Vector((x,-z+(.36 if lower else -.36),2.3)),hue,18,.24)
    if not lower:
        box(-.63,-.17,2.36,.18,.27,.15,alloy,.025)
        lift.rod((-.63,-.3,2.36),(-.63,-.35,2.36),.065,black)
        lift.rod((-.63,-.35,2.36),(-.63,-.354,2.36),.029,dark)
        box(-.57,-.31,2.4,.015,.01,.015,lamp)
        return

    # The west flight ends in a raised side exit. Leave a torn gap in the
    # stringers and guard rails, keeping all debris inside the blocked strip.
    west = Set((-3,1.475,0),0)
    box = west.box
    rod = west.rod
    run = .28
    rise = .175
    for i in range(15):
        if 8 <= i <= 10:
            continue
        y = -(i+.5)*run
        h = (i+1)*rise
        box(0,y,h-.05,1.59,run,.1,dark)
        box(0,y+.115,h,1.59,.045,.013,amber)
        for offset in (-.08,-.03,.02,.07):
            box(0,y+offset,h,1.53,.014,.006,alloy)
        for s in (-1,1):
            box(.736*s,y,h-.16,.11,run+.01,.29,dark)
            rod((.78*s,y,h-.105),(.802*s,y,h-.105),.032,alloy,6)
    for i,angle in enumerate((.39,-.21,.13)):
        y = -2.44-i*.29
        box(0,y,.38+i*.24,1.46,.27,.12,dark).rotation_euler.y=angle
        box(0,y+.12,.44+i*.24,1.46,.046,.018,amber).rotation_euler.y=angle
    for s in (-1,1):
        x = .73*s
        for i in (4,7,11):
            height=(i+1)*rise-.22
            box(x,-(i+.5)*run,height/2,.095,.125,height,dark)
            box(x,-(i+.5)*run,.035,.15,.19,.07,alloy)
        for i in (0,4,7,11,14):
            y,h = -(i+.5)*run,(i+1)*rise
            rod((x,y,h-.12),(x,y,h+.94),.034,dark)
        for a,b in ((0,7),(11,14)):
            for h in (.48,.94):
                rod((x,-(a+.5)*run,(a+1)*rise+h),(x,-(b+.5)*run,(b+1)*rise+h),.03,amber if h>.5 else alloy)
        rod((x,-2.1,2.34),(x*.85,-2.56,1.64),.031,amber)
        rod((x,-3.22,3.04),(x*.91,-2.97,2.86),.031,amber)
    for s in (-1,1):
        box(0,-1.98+s*.045,1.9,1.64,.06,.133,red).rotation_euler.y=.47*s
    box(0,-1.9,1.9,.78,.045,.24,black)
    Set((-3,-.395,1.9),pi).stamp('CLOSED',0,-.002,0,.136,white)
    box(0,-4.84,1.31,1.6,1.28,2.62,dark)
    box(0,-4.84,2.62,1.62,1.28,.05,alloy)
    for y in (-4.2,-4.78,-5.4):
        rod((.73,y,2.62),(.73,y,3.59),.032,dark)
    rod((.73,-4.06,3.565),(.73,-5.4,3.59),.033,amber)
    exit_panel = Set((-3,-3.96,2.64),pi)
    exit_panel.box(0,0,1.16,1.45,.12,2.32,dark)
    exit_panel.box(0,-.07,1.07,1.17,.04,2.14,alloy)
    exit_panel.box(0,-.12,1,.95,.065,.09,red)
    exit_panel.stamp('EXIT',0,-.1,1.61,.21,black)
    light(Vector((-3,-3.14,4.14)),(1,.17,.044),58,.25)
    light(Vector((-3,-.67,2.95)),(.65,.8,1),90,.46)
    # Return flight on the north wall, above the landing support.
    upper = Set((-.3,3.144,2.8),0)
    for y in (-.72,.72):
        upper.box(1.8,y,1.29,4.52,.11,.22,dark).rotation_euler.y=-.661
    for i in range(16):
        x,h = (i+.5)*.225,(i+1)*.175
        upper.box(x,0,h-.09,.225,1.6,.18,dark)
        upper.box(x-.088,0,h,.046,1.6,.012,amber)
        if i%4==0:
            upper.rod((x,-.75,h),(x,-.75,h+.87),.03,alloy)
    upper.rod((.112,-.75,1.045),(3.1,-.75,3.37),.032,amber)


def ladder(spec, light):
    up = spec['id']=='lz_pharmacy'
    name = 'door_lz_maintenance' if up else 'door_lz_pharmacy'
    x,_,z = next(p['pos'] for p in spec['props'] if p['name']==name)
    shaft = Set((x,-z,0),0)
    box,rod = shaft.box,shaft.rod
    dark = finish('Recess', (.017,.026,.034))
    alloy = finish('Steel', (.32,.38,.42),.34,.56)
    amber = finish('Guard', (.96,.45,.012))
    glow = finish('Guide', (.19,.88,1),glow=3)
    box(0,0,1.48,1.19,.084,2.96,dark)
    box(0,-.055,1.53,1.09,.035,2.8,alloy)
    box(0,-.08,1.59,1.08,.04,.48,dark)
    shaft.stamp('B3' if up else 'B4',0,-.103,1.63,.24,glow)
    shaft.stamp('UP' if up else 'DOWN',0,-.104,1.45,.113,glow)
    height = spec['wall_h'] if up else .97
    for s in (-1,1):
        rod((.35*s,-.218,.04),(.35*s,-.218,height),.039,amber)
        for h in (.18,height-.08):
            rod((.35*s,-.218,h),(.35*s,0,h),.034,alloy)
        for j in range(2):
            box(s*.479,-.096,1.46+j*.14,.16,.026,.044,amber).rotation_euler.y=s*(.57 if up else -.57)
    for i in range(10 if up else 2):
        h=.25+i*.293
        rod((-.36,-.218,h),(.36,-.218,h),.026,alloy)
    h=height-.033 if up else .022
    box(0,-.31,h,1.08,.61,.039,dark)
    for i in range(9):
        box((i-4)*.105,-.31,h+(-.022 if up else .022),.093,.51,.015,alloy)
    for s in (-1,1):
        box(.517*s,-.31,h,.053,.62,.074,amber)
        if not up:
            rod((.35*s,-.218,.97),(.35*s,-.502,.97),.039,amber)
            rod((.35*s,-.502,.97),(.35*s,-.502,.05),.039,amber)
    light(Vector((x,-z-.52,2.35)),(.29,.74,1),28,.26)
