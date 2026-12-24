"""Transfer the director's five costume 4 views onto the v2 atlas."""
import numpy as np
from PIL import Image
from noor_costume_3_textures import ROOT, sample, smooth, chart_ids, V2_FACE, V2_HAIR


def raster(xy, tri, wh):
    for start in range(0, len(tri), 256):
        t = tri[start:start + 256]
        corners = xy[t]
        lo = np.maximum(0, np.floor(corners.min(1)).astype(int))
        extent = np.maximum(0, np.minimum(wh, np.ceil(corners.max(1)).astype(int)) - lo)
        counts = extent.prod(1)
        k = np.repeat(np.arange(len(t)), counts)
        i = np.arange(len(k)) - np.repeat(counts.cumsum() - counts, counts)
        x = lo[k, 0] + i % extent[k, 0]
        y = lo[k, 1] + i // extent[k, 0]
        a, b, c = corners.transpose(1, 2, 0)
        h, j = b - a
        l, m = c - a
        det = h * m - j * l
        det[det == 0] = np.nan
        dx = x + 0.5 - a[0, k]
        dy = y + 0.5 - a[1, k]
        u = (dx * m[k] - dy * l[k]) / det[k]
        v = (dy * h[k] - dx * j[k]) / det[k]
        ok = (u >= 0) & (v >= 0) & (u + v <= 1)
        yield (x[ok], y[ok], t[k[ok]], np.stack((1 - u - v, u, v), 1)[ok], start + k[ok])


def finish(p, normals, uv, tri, color, orm, normal, weights):
    refs = [np.asarray(Image.open(ROOT/'noor_costume_4_refs'/('costume 4'+key+'.jpeg')).convert('RGB'))
            for key in ('',' back',' left',' right',' face')]
    size = orm.width
    base = np.asarray(color.resize(orm.size, Image.Resampling.BOX))
    out = base.copy()
    material = np.array(orm)
    relief = np.array(normal)
    valid = np.zeros(base.shape[:2],bool)
    ids = np.asarray(chart_ids(uv,tri))
    for u,v,t,b,index in raster(uv*size,tri,[size,size]):
        if not len(u):
            continue
        valid[v,u] = True
        x,y,z = np.einsum('ijk,ij->ki',p[t],b)*410
        y = 400-y
        nx,ny,nz = np.einsum('ijk,ij->ki',normals[t],b)
        chart = ids[index]
        old = base[v,u].astype(float)
        r,g,blue = old.T
        rough,metal = material[v,u,1:].astype(float).T
        face = np.isin(chart,list(V2_FACE))
        hair = np.isin(chart,list(V2_HAIR)) & (r<110)
        skin = face | ((r>120)&(g>75)&(r>g*1.1)&(y<248)&(abs(x)<42))
        red = (r>g*1.65)&(r>49)&~skin&~hair
        leg = weights[3][v,u]>.04
        gloss = ((rough<90)|leg)&(metal<90)&(y>360)&~red
        latex = gloss&(y<605)
        # Registration in the 410 px/unit orthographic inspection views.
        fy = np.interp(y,[11,100,129,170,195,247,309,369,425,605,790],
                         [21,106,134,176,200,252,314,372,428,605,800])
        by = np.interp(y,[11,155,196,238,280,306,354,425,605,790],
                         [19,161,200,243,285,312,356,427,605,796])
        sy = np.interp(y,[11,170,310,365,605,790],[21,175,314,370,605,802])
        shift = np.interp(y,[10,150,300,450,600,790],[24,27,24,10,3,-4])
        total = np.zeros(len(u))
        ref = np.zeros_like(old)
        for im,dx,dy,dot in zip(refs,(x,-x,-z+shift,z-shift),(fy,by,sy,sy),(nz,-nz,nx,-nx)):
            w = np.maximum(dot,0)**4
            k = w>.001
            ref[k] += sample(im,(205+dx[k])*1408/410,dy[k]*1408/410)*w[k,None]
            total += w
        ref /= np.maximum(total,.001)[:,None]
        # Limit the contribution of studio reflections and reject cross-material bleed.
        light = ref.mean(1)
        neutral = smooth((44-np.ptp(ref,axis=1))/32)
        paint = old*.65 + 9 + np.minimum(old,65)*.22
        cloth = ~skin&~red&~gloss&~hair
        k = cloth
        paint[k] += (np.minimum(ref[k],92)-paint[k])*(neutral[k,None]*.29)
        paint[hair] = old[hair]*.75 + np.clip(ref[hair],12,80)*.25
        paint[gloss] = old[gloss]*.52 + [10,10,13] + np.clip(light[gloss,None]-12,0,85)*.12
        k = red
        paint[red] = old[red]*[.78,.76,.83]+[4,4,6]
        saturation = smooth((ref[k,0]-ref[k,1])/55)
        dye = np.clip(ref[k,0],58,151)[:,None]*[1,.12,.21]
        paint[k] += (dye-paint[k])*(saturation[:,None]*.32)
        paint[skin] = old[skin]
        # Match portrait eyes, nose, lips and chin independently.
        px = x*1400/410+300
        py = (y-400)*1400/410+1022
        k = face & (z>20) & (py<240)
        rx = 288+(px[k]-299)*1.09
        ry = np.interp(py[k],[-8,60,95,160,189,235],[235,305,337,400,432,482])
        portrait = sample(refs[4],rx*3,ry*3)
        w = smooth((78-abs(px[k]-299))/14)*smooth((py[k]+5)/18)*smooth((233-py[k])/20)
        paint[k] += (portrait-paint[k])*w[:,None]*.88
        chest = skin&~face&(py>285)&(py<505)&(z>25)
        portrait = sample(refs[4],(288+(px[chest]-300)*1.12)*3,(py[chest]+244)*3)
        w = smooth((portrait[:,1]-80)/70)*smooth((py[chest]-285)/30)
        paint[chest] += (portrait-paint[chest])*w[:,None]*.72
        out[v,u] = np.clip(paint+.5,0,255)
        # glTF green = perceptual roughness, blue = metallic.
        target = np.clip(rough*.62+49,98,185)
        target[metal>90] = 87
        target[hair] = 139
        target[skin] = 148
        target[red] = 65
        target[gloss] = 55
        target[latex] = 39
        lips = weights[4][v,u]
        target += (31-target)*lips
        material[v,u,1] = target
        material[v,u,2] = np.where(gloss|skin|red|hair,0,metal)
        strength = np.where(gloss,.28,np.where(red,.55,.82))
        relief[v,u] = [128,128,255]+(relief[v,u].astype(float)-[128,128,255])*strength[:,None]
    for _ in range(3):
        for axis in (0,1):
            for d in (-1,1):
                y,x = np.nonzero(np.roll(valid,d,axis)&~valid)
                for a in (out,material,relief):
                    a[y,x] = a[(y-d*(axis==0))%size,(x-d*(axis==1))%size]
                valid[y,x] = True
    # Retain high-frequency grain without the original clipped white flecks.
    detail = np.array(color)
    for i in range(3):
        low = np.asarray(Image.fromarray(base[:,:,i]).resize(color.size))
        high = np.asarray(Image.fromarray(out[:,:,i]).resize(color.size))
        delta = detail[:,:,i].astype(np.int16)-low
        detail[:,:,i] = np.clip(high+np.clip(delta,-45,45)*.72,0,255)
    return Image.fromarray(detail), Image.fromarray(material), Image.fromarray(relief)
