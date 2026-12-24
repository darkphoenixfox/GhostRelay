## Bake a horizontal reflection mask from compiled depth. Arguments are room,
## output directory and optionally the name of a rectangular tabletop prop.
extends SceneTree

const Planes = preload("res://game/rooms/reflect_planes.gd")

func _initialize():
    var args = OS.get_cmdline_user_args()
    var dir = "res://assets/rooms/" + args[0] + "/"
    var room = JSON.parse_string(FileAccess.get_file_as_string(dir + "room.json"))
    var table = {}
    var height = 0.0
    var suffix = "_reflect.png"
    if args.size() > 2:
        var spec = JSON.parse_string(FileAccess.get_file_as_string(dir + "spec.json"))
        for prop in spec.props:
            if prop.name == args[2]:
                table = prop
                break
        if table.is_empty():
            push_error("No such tabletop: " + args[2])
            quit(1)
            return
        height = table.pos[1] + table.size[1]
        suffix = "_reflect_" + args[2] + ".png"
    for cam in room.cameras:
        var stem = "cam_" + cam.id
        var depth = Image.load_from_file(dir + stem + "_art_depth.png")
        var w = depth.get_width()
        var h = depth.get_height()
        var mask = Image.create(w,h,false,Image.FORMAT_L8)
        var eye = Vector3(cam.pos[0],cam.pos[1],cam.pos[2])
        var fwd = (Vector3(cam.look[0],cam.look[1],cam.look[2])-eye).normalized()
        var tangent = tan(deg_to_rad(cam.fov)*0.5)
        var right = fwd.cross(Vector3.UP).normalized()
        var up = right.cross(fwd)
        var far = room.get("depth_far",64.0)
        var flat = PackedByteArray()
        flat.resize(w*h)
        for y in h:
            var slope = fwd.y + up.y * (1.0 - (y+0.5)*2/h)*tangent
            for x in w:
                var c = depth.get_pixel(x,y)
                var d = (c.r8*65536 + c.g8*256 + c.b8) * far/16777215.0
                if absf(eye.y + slope*d - height) >= 0.00002:
                    continue
                if not table.is_empty():
                    var hit = eye + (fwd + right * ((2*x+1.0-w)/h*tangent) + up * ((1.0-(2*y+1.0)/h)*tangent)) * d
                    var offset = Vector2(hit.x-table.pos[0], hit.z-table.pos[2]).rotated(deg_to_rad(table.get("rot",0)))
                    if absf(offset.x) > table.size[0]*0.5 or absf(offset.y) > table.size[2]*0.5:
                        continue
                flat[y*w+x]=1
        # The mirror solver samples a three-pixel neighbourhood. Suppress edges
        # where it could infer a slanted mirror from two different surfaces.
        var r = Planes.REACH
        for y in range(r,h-r):
            for x in range(r,w-r):
                var i = y*w+x
                if flat[i] and flat[i+r] and flat[i+w*r] and flat[i-r] and flat[i-w*r]:
                    mask.set_pixel(x,y,Color.WHITE)
        var found = Planes.find(depth,[mask],cam,far)
        print(stem,found)
        # Plane fitting amplifies depth quantisation at grazing angles. Keep
        # the strict pixel test above and allow 0.1 mm on the fitted height.
        if found.size() != 1 or Vector3(found[0].x, found[0].y, found[0].z) != Vector3.UP or absf(found[0].w - height) > 0.0001 or mask.save_png(args[1]+"/"+stem+suffix) != OK:
            quit(1)
            return
    quit()
