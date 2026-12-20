"""Fit the director's Meshy C03 to the clinical skeleton. Run from repo root with NumPy and ffmpeg."""
import json
from pathlib import Path
import struct
import subprocess

import numpy as np


def read(path):
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20+size]), data[28+size:]


def block(doc, binary, index):
    view = doc["bufferViews"][index]
    offset = view.get("byteOffset", 0)
    return binary[offset:offset+view["byteLength"]]


def smooth(x, start, end):
    u = np.clip((x-start)/(end-start), 0, 1)
    return u*u*(3-2*u)


def fit(p, bones, faces):
    # Work in metres, with soles on the floor. Fit the narrower A pose
    # to the staff bind pose without changing the animation tracks.
    p[:, 1] -= p[:, 1].min()
    x, y, z = p.T.copy()
    side, a = np.sign(x), abs(x)
    w = np.zeros((len(p), len(bones)), dtype=np.float32)

    def put(name, value):
        w[:, bones.index(name)] = value

    # Inner sleeve boundary follows the armpit, then the open space by the tunic.
    arm = smooth(a + .28*(y-1.3), .145, .202)*smooth(y, .74, .8)*smooth(y, 1.59, 1.49)
    arm[y < 1.3] = ((a > .245) & (y < 1.3))[y < 1.3]
    arm[(y >= 1.3) & (y < 1.4)] = smooth(a[(y >= 1.3) & (y < 1.4)], .15, .205)
    leg = smooth(y, 1.06, .84)*smooth(a, .0, .08)*(1-arm)
    torso = 1-arm-leg
    spine = smooth(y, 1.01, 1.22)
    chest = smooth(y, 1.16, 1.35)
    upper = smooth(y, 1.31, 1.47)
    neck = smooth(y, 1.51, 1.61)*smooth(a, .14, .065)
    head = smooth(y+.25*np.maximum(z,0), 1.58, 1.66)
    neck = np.maximum(neck, head)
    put("Hips", torso*(1-spine))
    put("Spine", torso*(spine-chest))
    put("Spine1", torso*(chest-upper))
    put("Spine2", torso*(upper-neck))
    put("Neck", torso*(neck-head))
    put("Head", torso*head)

    shoulder = smooth(a+.5*(1.49-y), .13, .245)
    elbow = smooth(1.25-y+.48*(a-.31), -.09, .09)
    wrist = smooth(.975-y+.45*(a-.43), -.055, .055)
    knee = smooth(y, .64, .41)
    ankle = smooth(y, .20, .06)
    toe = smooth(z, .045, .15)*smooth(y,.12,.07)
    for sign, prefix in [(1,"Left"),(-1,"Right")]:
        hand = arm*(side == sign)
        foot = leg*(side == sign)
        put(prefix+"Shoulder", hand*(1-shoulder))
        put(prefix+"Arm", hand*(shoulder-elbow))
        put(prefix+"ForeArm", hand*(elbow-wrist))
        put(prefix+"Hand", hand*wrist)
        put(prefix+"UpLeg", foot*(1-knee))
        put(prefix+"Leg", foot*(knee-ankle))
        put(prefix+"Foot", foot*(ankle-toe))
        put(prefix+"ToeBase", foot*toe)

    # Smooth the sleeve and hem transitions across welded UV seams.
    _, ids = np.unique(p,axis=0,return_inverse=True)
    ids = ids.ravel()
    tri = ids[faces]
    i, j = tri.ravel(), np.roll(tri,1,axis=1).ravel()
    count = np.bincount(i,minlength=ids.max()+1)
    first = np.zeros(len(count),int)
    first[ids] = np.arange(len(p))
    w = w[first].clip(0,1)
    for _ in range(3):
        avg = np.zeros_like(w)
        np.add.at(avg,i,w[j])
        w = .6*w+.4*avg/count.clip(1)[:,None]
    w = w[ids]
    joints = np.argsort(-w,axis=1)[:,:4].astype("u1")
    weights = np.take_along_axis(w,joints,axis=1)
    weights /= weights.sum(axis=1,keepdims=True)
    assert np.isfinite(weights).all()

    arm = w[:,[i for i,n in enumerate(bones) if n.endswith(("Arm","Hand","Shoulder"))]].sum(1)
    p[:,0] += side*(arm*np.interp(y,[.8,.98,1.25,1.5],[.14,.11,.065,.022])
                    + leg*np.interp(y,[.1,.52,.98],[.035,.03,0]))
    p[:,1] += arm*np.interp(y,[.8,.98,1.25,1.5],[.10,.098,.016,0])
    p[:,2] += arm*np.interp(y,[.8,.98,1.25,1.5],[.077,.046,-.01,0])
    return joints, weights.astype("<f4")


def build():
    root = Path("assets/models/characters")
    doc, data = read(root/"clinical_staff/clinical_staff.glb")
    src, raw = read("assets/source/characters/mortuary_staff/c03zombie.glb")
    bones = [doc["nodes"][i]["name"].split(":")[-1] for i in doc["skins"][0]["joints"]]
    mesh = doc["meshes"][0]
    mesh["name"] = "C03"
    badge_start = mesh["primitives"][1]["attributes"]["POSITION"]
    mesh["primitives"] = mesh["primitives"][:1]
    # The donor's separate badge is already painted into the new body.
    doc["accessors"] = doc["accessors"][:badge_start]
    doc["bufferViews"] = doc["bufferViews"][:doc["images"][3]["bufferView"]]
    doc["images"] = doc["images"][:3]
    doc["materials"] = doc["materials"][:1]
    doc["textures"] = doc["textures"][:3]
    p = np.frombuffer(block(src,raw,0),"<f4").reshape(-1,3).copy()
    faces = np.frombuffer(block(src,raw,3),"<u2").reshape(-1,3)
    joints, weights = fit(p,bones,faces)
    replacement = [p.tobytes(), block(src,raw,1), block(src,raw,2),
                   joints.tobytes(), weights.tobytes(), faces.tobytes()]
    for i, acc in enumerate(doc["accessors"][:6]):
        acc["count"] = faces.size if i == 5 else len(p)
    doc["accessors"][0].update(min=p.min(0).tolist(),max=p.max(0).tolist())
    for i, image in enumerate(doc["images"]):
        codec = "mjpeg" if i == 2 else "png"
        image["mimeType"] = "image/jpeg" if i == 2 else "image/png"
        size = 4096 if i == 1 else 2048
        replacement.append(subprocess.run([
            "ffmpeg","-v","error","-i","pipe:0","-vf",f"scale={size}:{size}:flags=lanczos",
            "-frames:v","1","-threads","2","-c:v",codec,"-q:v","2","-f","image2pipe","pipe:1"
        ],input=block(src,raw,src["images"][i]["bufferView"]),stdout=subprocess.PIPE,check=True).stdout)
    out = bytearray()
    for i, view in enumerate(doc["bufferViews"]):
        chunk = replacement[i] if i < len(replacement) else block(doc,data,i)
        view.update(byteOffset=len(out),byteLength=len(chunk))
        out.extend(chunk)
        out.extend(bytes(-len(out)%4))
    doc["buffers"][0]["byteLength"] = len(out)
    meta = json.dumps(doc,separators=(",",":")).encode()
    meta += b" "*(-len(meta)%4)
    target = root/"mortuary_staff/mortuary_staff.glb"
    target.parent.mkdir(exist_ok=True)
    target.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(out),len(meta),b"JSON")
                       +meta+struct.pack("<I4s",len(out),b"BIN\0")+out)


if __name__ == "__main__":
    build()
