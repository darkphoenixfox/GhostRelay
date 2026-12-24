"""Orison insignia from the White Alter Ego head texture, in forehead orientation.
Run this module directly to export the vector master for print and UI.
"""
from math import cos, sin, pi, tau
from pathlib import Path


def strokes():
    # Normalized to unit width. Two swept lids taper into a pointed eye.
    for sign in (-1,1):
        half=[]
        for i in range(49):
            t=i/48
            x=-.477*(1-t)**3-3*.32*(1-t)**2*t-3*.18*(1-t)*t*t
            y=.006*(1-t)**3+3*.117*(1-t)**2*t+3*.265*(1-t)*t*t+.265*t**3
            half.append((x,sign*y))
        yield .044,half+[(-x,y) for x,y in reversed(half[:-1])]
    for k in range(3):
        a=k*pi/3
        loop=[]
        for i in range(97):
            t=i*tau/96
            x,y=.215*cos(t),.106*sin(t)
            loop.append((x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)))
        yield .023,loop


def insignia(x,z,h,w,m):
    import bpy
    from geometry import loc, pipe
    for weight,points in strokes():
        data=bpy.data.curves.new("Orison", "CURVE")
        data.dimensions="3D"
        data.bevel_depth=w*weight/2
        data.bevel_resolution=3
        data.use_fill_caps=True
        spline=data.splines.new("POLY")
        spline.points.add(len(points)-1)
        for pt,(u,v) in zip(spline.points,points):
            pt.co=(*loc(x+w*u,z,h+w*v),1)
        data.materials.append(m)
        obj=bpy.data.objects.new("Orison",data)
        bpy.context.scene.collection.objects.link(obj)
    pipe((x,z,h),(x,z+.012*w,h),.055*w,m)


if __name__=="__main__":
    lines=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="-500 -290 1000 580">']
    for weight,points in strokes():
        path=" ".join(f"{u*1000:.2f},{-v*1000:.2f}" for u,v in points)
        lines.append(f'<polyline points="{path}" stroke="currentColor" stroke-width="{weight*1000:g}" stroke-linecap="round" fill="none"/>')
    lines.append('<circle r="55" fill="currentColor"/></svg>')
    Path(__file__).with_name("library").joinpath("orison.svg").write_text("\n".join(lines)+"\n")
