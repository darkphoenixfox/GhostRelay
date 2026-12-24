"""Audit Lowtide fixed-camera coverage and packed-depth occlusion on a 10 cm grid."""
from pathlib import Path
import json
import numpy as np
from PIL import Image

def project(c,points):
    eye=np.array(c['pos'])
    forward=c['look']-eye
    forward/=np.linalg.norm(forward)
    right=np.cross(forward,[0,1,0])
    right/=np.linalg.norm(right)
    delta=points-eye
    depth=delta@forward
    scale=540/np.tan(np.deg2rad(c['fov']/2))/depth
    return (960+(delta@right)*scale).astype(int),(540-(delta@np.cross(right,forward))*scale).astype(int),depth

def inside(poly,pts,pad=0):
    lo=np.min(poly,axis=0)-pad
    hi=np.max(poly,axis=0)+pad
    return ((pts>=lo)&(pts<=hi)).all(axis=1)

def audit(folder):
    room=json.loads((folder/'room.json').read_text())
    w,d=np.max(room['floor'],axis=0)
    pts=np.mgrid[-w+.3:w-.29:.1,-d+.3:d-.29:.1].reshape(2,-1).T
    for o in room['obstacles']:pts=pts[~inside(o,pts,.27)]
    covered=np.zeros(len(pts),bool)
    missing=0
    for c in room['cameras']:
        zone=inside(c['zone'],pts)
        if not c.get('combat'):covered|=zone
        p=pts[zone]
        stem=folder/('cam_'+c['id'])
        path=Path(str(stem)+'_depth.png')
        art=Path(str(stem)+'_paint.png')
        if not art.exists() or not path.exists() or art.stat().st_mtime>path.stat().st_mtime:
            missing+=1
            continue
        assert Image.open(art).size==(2560,1440)
        dep=np.asarray(Image.open(path).convert('RGB'))
        occluded=np.ones(len(p),bool)
        for y in [0,.9,1.58,1.95]:
            x,t,z=project(c,np.insert(p,1,y,axis=1))
            assert x.min()>=0 and x.max()<1920 and t.min()>=0 and t.max()<1080,stem
            if y in (.9,1.58):
                occluded&=(dep[t,x]@[65536.,256.,1.])*64/16777215<z-.08
        if occluded.any():
            spawns=[k for k,v in room['spawns'].items() if np.min(np.linalg.norm(p[occluded]-v[:2],axis=1))<.2]
            print(stem,round(occluded.mean()*100,2),spawns)
    assert covered.all(),folder
    return missing

if __name__=='__main__':
    print('Pending views:',sum(audit(f) for f in Path('assets/rooms').glob('lt_*') if f.is_dir()))
