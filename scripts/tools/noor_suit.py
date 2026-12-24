"""Blender -b -P scripts/tools/noor_suit.py from the project root.
Fit the director's second suit to the exported Noor bind pose, including fingers
and the three spring chains. Then run
blender -b -P scripts/tools/split_parts.py -- assets/source/characters/noor_field_rigged.glb assets/models/characters/noor_field --tex-max 4096 --share-textures assets/models/characters/kunoichi

For Suit III, run both commands from the project root:
blender -b --factory-startup -P scripts/tools/noor_suit.py -- --third
blender -b --factory-startup -P scripts/tools/split_parts.py -- assets/source/characters/noor_third_rigged.glb assets/models/characters/noor_third --tex-max 4096 --share-textures assets/models/characters/kunoichi
"""
import sys
import bpy
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree
import bmesh
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(p):
 bpy.ops.import_scene.gltf(filepath=str(Path(p).resolve()))
 return next(o for o in bpy.context.selected_objects if o.type=='MESH')
base=load('assets/models/characters/kunoichi/full.gltf')
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
third = '--third' in sys.argv
source = 'noor_costume_3_v2' if third else 'noor_field'
output = 'noor_third' if third else 'noor_field'
suit=load(f'assets/source/characters/{source}.glb')
def coords(obj):return np.array([obj.matrix_world@v.co for v in obj.data.vertices])
q=coords(base)
bm=bmesh.new();bm.from_mesh(suit.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00001)
bm.to_mesh(suit.data);bm.free()
if third:
 # Bake the resized game texture as PNG for Godot's importer.
 image=suit.data.materials[0].node_tree.nodes.get('Principled BSDF').inputs['Base Color'].links[0].from_node.image
 image.scale(4096,4096)
 image.file_format='PNG'
 image.pack()
 # Register the boot soles, knees, waist, shoulders, chin and ponytail.
 # Compensate for the field suit offsets applied in the shared pass below.
 me=suit.data
 p=coords(suit)
 h=p[:,2]-p[:,2].min()
 x=np.abs(p[:,0])
 sleeve=(h>.73)&(h<1.46)&(x>np.interp(h,[.80,1.05,1.20,1.36,1.46],[.28,.208,.153,.123,.14]))
 p[:,2]=np.interp(h,[0,.15,.57,1.03,1.4,1.51,h.max()],[0,.13,.512,.954,1.275,1.374,1.70])
 p[:,0]*=.90
 p[:,1]=p[:,1]*.90-np.interp(h,[0,.5,1,1.4,1.6],[.015,.009,.023,.035,.038])
 for i in np.flatnonzero(sleeve):
  z=h[i]
  p[i,2]=np.interp(z,[.73,.955,1.19,1.4,1.46],[.69,.881,1.082,1.275,1.33])
  p[i,0]+=np.sign(p[i,0])*np.interp(z,[.75,.955,1.19,1.4],[.012,.003,-.008,0])
  p[i,1]-=np.interp(z,[.75,.955,1.19,1.4],[0,.014,.006,0])
 groups=[[] for v in me.vertices]
 for e in me.edges:
  a,b=e.vertices;groups[a].append(b);groups[b].append(a)
 mask,sash,bands=set(),set(),set()
else:
 p=coords(suit);p*=1.70/np.ptp(p[:,2]);p[:,2]-=p[:,2].min()
 me=suit.data
 # A web of triangles joins the inside of each sleeve to the ribs.
 # Open that seam up to the armpit before transferring any weights.
 bm=bmesh.new()
 bm.from_mesh(me)
 bm.verts.ensure_lookup_table()
 def sleeve(f):
  return np.mean([abs(p[v.index,0]) for v in f.verts])>.114
 web=[e for e in bm.edges if e.is_manifold and
      all(1.05<p[v.index,2]<1.208 and -.113<p[v.index,1]<.026 for v in e.verts)
      and sleeve(e.link_faces[0])!=sleeve(e.link_faces[1])]
 print('Sleeve seam',len(web))
 bmesh.ops.split_edges(bm,edges=web)
 bm.verts.index_update()
 bm.to_mesh(me)
 bm.free()
 p=coords(suit);p*=1.70/np.ptp(p[:,2]);p[:,2]-=p[:,2].min()
 groups=[[] for v in me.vertices]
 for e in me.edges:
  a,b=e.vertices;groups[a].append(b);groups[b].append(a)

 # The scarf is fused to the model. Select the fabric by its material colour,
 # then include narrow piping and the back of folds using mesh adjacency.
 mat=me.materials[0]
 image=mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].links[0].from_node.image
 pixels=np.empty(image.size[0]*image.size[1]*4,dtype=np.float32)
 image.pixels.foreach_get(pixels)
 rgb=pixels.reshape(image.size[1],image.size[0],4)
 red=set()
 for f in me.polygons:
  if f.material_index:continue
  for j in f.loop_indices:
   u,v=me.uv_layers.active.data[j].uv
   r,g,b,_=rgb[int(v*image.size[1])%image.size[1],int(u*image.size[0])%image.size[0]]
   if r>.024 and r>g*2.7 and r>b*1.7:red.add(me.loops[j].vertex_index)
 def grow(ids,allow):
  ids=set(ids)
  for _ in range(3):
   ids.update({j for i in ids for j in groups[i] if allow(*p[j]) and sum(v in ids for v in groups[j])>=2})
  return ids
 sash=grow([i for i in red if p[i,0]>.09 and p[i,2]<1.01],lambda x,y,z:x>.11 and z<.95)
 bands=grow([i for i in red if p[i,0]<-.08 and p[i,2]>1.21],lambda x,y,z:x<-.095 and z>1.21)
 # Exclude the red boot, belt canister and shoulder trim.
 sash={i for i in sash if p[i,2]>.21 and (p[i,0]>.155 or p[i,2]>.85) and (p[i,2]>.84 or p[i,1]>-.114 or p[i,0]>.18)}
 # The left bracer has red inlays at the same height as the knot.
 sash={i for i in sash if p[i,2]<.90 or p[i,0]<.215}
 # The hanging respirator and its buckle were fused to the thigh by Meshy.
 # Keep the hard shell and filter rims rigid, blending only the flexible strap.
 mask_seed={i for i,(x,y,z) in enumerate(p)
            if -.009<x<.144 and .728<z<.867 and y<-.128}
 sash-=mask_seed
 # Detach the lower folds at the fused thigh seam and close the hidden cut
 # with the existing dark suit material. Keep the knot connected at the waist.
 bm=bmesh.new()
 bm.from_mesh(me)
 bm.verts.ensure_lookup_table()
 shell={f for f in bm.faces if sum(v.index in mask_seed for v in f.verts)>=2}
 for _ in range(2):
  shell={f for f in bm.faces if sum(any(g in shell and g!=f for g in e.link_faces) for e in f.edges)>=2}
 faces={f for f in bm.faces if sum(v.index in sash for v in f.verts)>=2}
 for _ in range(3):
  faces={f for f in bm.faces if sum(any(g in faces and g!=f for g in e.link_faces) for e in f.edges)>=2}
 cut=[e for e in bm.edges if e.is_manifold and sum(f in faces for f in e.link_faces)==1 and max(p[v.index,2] for v in e.verts)<.875]
 faces-=shell
 bmesh.ops.split_edges(bm,edges=cut)
 hard={v for f in shell for v in f.verts}
 cloth={v for f in faces for v in f.verts}
 boundary=[e for e in bm.edges if e.is_boundary]
 caps=bmesh.ops.holes_fill(bm,edges=boundary,sides=0)['faces']
 for f in caps:f.material_index=3
 bmesh.ops.triangulate(bm,faces=list(caps))
 bm.verts.index_update()
 sash={v.index for v in cloth}
 mask={v.index for v in hard-cloth}
 assert len(mask)>150 and not mask.intersection(sash)
 print('Rigid respirator vertices',len(mask))
 bm.to_mesh(me);bm.free()
 me.validate(verbose=True)
 me.update()
 p=coords(suit);p*=1.70/np.ptp(p[:,2]);p[:,2]-=p[:,2].min()
 groups=[[] for v in me.vertices]
 for e in me.edges:
  a,b=e.vertices;groups[a].append(b);groups[b].append(a)
 bands={i for i in bands if p[i,1]>.03}
 for ids in [sash,bands]:
  a=p[list(ids)]
  print('fabric',len(ids),a.min(0),a.max(0))
def clamp(t):return min(1.,max(0.,t))
def smooth(t):
 t=clamp(t)
 return t*t*(3-2*t)
# Preserve vertex group names exactly. Runtime swaps the mesh onto the live skeleton.
for b in arm.data.bones:suit.vertex_groups.new(name=b.name)
def group(name):
 return suit.vertex_groups[name if name.startswith(('Sash','Band')) else 'mixamorig:'+name]
def weights(i,values):
 total=sum(values.values())
 for n,w in values.items():
  if w>0:group(n).add([i],float(w/total),'REPLACE')
def blend(i,a,b,t):
 k=smooth(t)
 weights(i,{a:1-k,b:k})
def fabric(i,chain,parent,t,count):
 u=clamp(t)*(count-.01)
 k=int(u)
 blend(i,parent if k==0 else chain+str(k-1),chain+str(k),u-k)
# Transfer the shoulder girdle from the shared bind pose. Include the
# clavicle, chest and upper arm on both sides of the armpit seam.
shoulders=KDTree(len(q))
for i,(x,y,z) in enumerate(q):
 if 1.10<z<1.38 and abs(x)>.04:shoulders.insert(Vector((x,y,z)),i)
shoulders.balance()
def shoulder(i,co,side):
 acc={}
 for _,vi,d in shoulders.find_n(Vector(co),8):
  for g in base.data.vertices[vi].groups:
   key=base.vertex_groups[g.group].name.split(':')[-1]
   if key in ('Spine1','Spine2','Neck',side+'Shoulder',side+'Arm'):
    acc[key]=acc.get(key,0)+g.weight/(d+.009)**2
 weights(i,dict(sorted(acc.items(),key=lambda x:-x[1])[:4]) or {'Spine2':1})
# Use connected regions below the armpits to keep the near arm clear of the harness.
arms=set()
todo=[i for i,(x,y,z) in enumerate(p) if abs(x)>.30 and .78<z<.92]
while todo:
 i=todo.pop()
 x,y,z=p[i]
 if i in arms or i in sash or z>1.186 or abs(x)<np.interp(z,[.68,.90,1.05,1.113],[.27,.215,.17,.096]) or z<.68:continue
 arms.add(i)
 todo.extend(groups[i])
if third: arms=set(np.flatnonzero(sleeve & (p[:,2]<1.186)))
for i,(x,y,z) in enumerate(p):
 sign=1 if x>0 else -1
 side='Left' if x>0 else 'Right'
 a=abs(x)
 X,Y,Z=x,y-.029,z
 if i in mask:
  X+=.014
  Y-=.044
  weights(i,{'LeftUpLeg':1})
 elif i in sash:
  t=clamp((.974-z)/.70)
  X+=.078*smooth((t-.12)*3)
  Y+=.135*smooth((t-.12)*3)
  fabric(i,'Sash_','Hips',t,4)
 elif i in bands:
  # Upper and lower tail diverge below the knot.
  upper=z>1.50+x*.59
  t=clamp((a-.08)/.17)
  fabric(i,'Band0_' if upper else 'Band1_','Head',t,3)
 elif i in arms or (1.186<z<1.339 and a>max(.095,.12-(z-1.16)*.2) and y<.05):
  X+=sign*np.interp(z,[.70,.86,1.08,1.26],[.017,.026,.022,.005])
  Y-=np.interp(z,[.74,.87,1.1,1.26],[.065,.038,0,0])
  Z+=np.interp(z,[.71,.86,1.1,1.26],[.031,.034,.02,0])
  if i in arms and 1.10<Z<1.20:
   X=sign*max(abs(X),.180-.55*(Z-1.10))
  # Measure bends along the angled limb, keeping each bracer on the forearm.
  wrist=(Z-.910)-.45*(abs(X)-.335)+.30*(Y+.154)
  elbow=(Z-1.103)-.52*(abs(X)-.221)
  if Z<1:blend(i,side+'Hand',side+'ForeArm',(wrist+.024)/.052)
  elif Z<1.20:blend(i,side+'ForeArm',side+'Arm',(elbow+.044)/.092)
  else:shoulder(i,(X,Y,Z),side)
 elif 1.20<z<1.345 and a>.07:
  shoulder(i,(X,Y,Z),side)
 elif z>1.324:
  blend(i,'Neck','Head',(z-1.325)/.062)
 elif z>1.248:blend(i,'Spine2','Neck',(z-1.286)/.05)
 elif z>1.118:blend(i,'Spine1','Spine2',(z-1.142)/.084)
 elif z>1.038:blend(i,'Spine','Spine1',(z-1.05)/.086)
 elif z>.948:blend(i,'Hips','Spine',(z-.97)/.077)
 else:
  X+=sign*np.interp(z,[0,.13,.51,.84,.948],[.081,.077,.05,.01,0])*smooth(a/.056)
  Y-=np.interp(z,[0,.13,.51,.84],[.014,.005,.038,0])
  if z>.65:
   # The inner seam needs pelvis influence at the crotch only. Otherwise
   # the raised thigh hangs from the hips halfway down to the knee.
   seam=max(0.,1-a/.065)
   if third:seam*=smooth((z-.695)/.115)
   blend(i,side+'UpLeg','Hips',max((z-.785)/.155,seam))
  elif z>.31:blend(i,side+'Leg',side+'UpLeg',(z-.453)/.117)
  elif z<.081:blend(i,side+'Foot',side+'ToeBase',(-Y-.145)/.085)
  else:blend(i,side+'Foot',side+'Leg',(z-.085)/.09)
 if third and i in arms and Z<.95:
  # Narrow the glove overlap to the wrist without flaring the cut edge.
  k=smooth((.95-Z)/.055)
  X+=k*(sign*.337-X)*.39
  Y+=k*(-.154-Y)*.25
 me.vertices[i].co=(X,Y,Z)
# Feather attachments on fused boundaries. No weights cross disconnected folds.
for _ in range(5):
 old=[{g.group:g.weight for g in v.groups} for v in me.vertices]
 for i,adj in enumerate(groups):
  if i in mask or not adj or p[i,2]<.70 or (i in arms and p[i,2]<.86):continue
  total={n:w*.6 for n,w in old[i].items()}
  for j in adj:
   for n,w in old[j].items():total[n]=total.get(n,0)+.4*w/len(adj)
  total=dict(sorted(total.items(),key=lambda v:-v[1])[:4])
  for g in old[i]:suit.vertex_groups[g].remove([i])
  for g,w in total.items():suit.vertex_groups[g].add([i],w/sum(total.values()),'REPLACE')
# A single bone preserves all pairwise distances under every animation.
for i in mask:
 assigned=me.vertices[i].groups
 assert len(assigned)==1 and assigned[0].group==group('LeftUpLeg').index and assigned[0].weight==1
suit.matrix_world.identity()

if third:
 # Long diagonals across the hinge otherwise leave the kneecap faceted.
 bm=bmesh.new()
 bm.from_mesh(me)
 edges=[e for e in bm.edges if e.calc_length()>.019
        and any(.422<v.co.z<.602 for v in e.verts)]
 bmesh.ops.subdivide_edges(bm,edges=edges,cuts=2,use_grid_fill=True)
 bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
 # Soften the small ridges on the inside of the bend. Keep the front
 # seam and boot cuff out of the smoothing region.
 crease=[v for v in bm.verts if .445<v.co.z<.575 and v.co.y>-.11]
 for _ in range(5):
  bmesh.ops.smooth_vert(bm,verts=crease,factor=.55,use_axis_x=True,
                        use_axis_y=True,use_axis_z=True)
 bm.to_mesh(me)
 bm.free()
 for v in me.vertices:
  x,y,z=v.co
  if not .412<z<.622:continue
  side='Left' if x>0 else 'Right'
  pivot=arm.matrix_world@arm.data.bones['mixamorig:'+side+'Leg'].head_local
  # Follow the angled leg. Spread compression behind the knee over a
  # wider band than the patella, stopping above the boot rim.
  h=z-pivot.z-.14*(abs(x)-abs(pivot.x))
  back=smooth((y-pivot.y+.035)/.08)
  radius=.073+.023*back
  for g in list(v.groups):suit.vertex_groups[g.group].remove([v.index])
  blend(v.index,side+'Leg',side+'UpLeg',.5+.5*h/radius)
 # Continue the thigh taper through the knee into the top of the calf.
 # Work around each cross-section, including the straps and holster.
 for v in me.vertices:
  x,y,z=v.co
  # Start the outer hip at the waist, carrying belt and holster with it.
  # Leave the centre seam and the overlapping forearms in place.
  if .68<z<1.035 and abs(x)<.265 and v.index not in arms:
   flare=smooth((1.035-z)/.20)*smooth((z-.68)/.16)
   outside=smooth((abs(x)-.055)/.10)
   v.co.x+=np.sign(x)*.019*flare*outside
   v.co.y-=.006*flare*outside*smooth((-y-.10)/.06)
  # Carry the calf into the boot shaft with a gradual taper. Keep the
  # sole and toe fixed and move the buckles with their leather panels.
  if .075<z<=.400:
   cx=np.interp(z,[.075,.15,.25,.35,.40],[.210,.202,.190,.174,.168])
   cy=np.interp(z,[.075,.15,.25,.35,.40],[.090,.075,.075,.086,.095])
   fullness=np.interp(z,[.075,.115,.18,.265,.345,.400],[0,.055,.135,.16,.065,0])
   v.co.x+=(x-np.sign(x)*cx)*fullness
   v.co.y+=(y+cy)*fullness*.8
  if not .400<z<.87 or abs(x)>.265:continue
  levels=[.405,.445,.485,.512,.565,.64,.72,.80,.87]
  cx=np.interp(z,levels,[.168,.160,.151,.146,.136,.121,.112,.104,.095])
  cy=np.interp(z,levels,[.095,.105,.119,.123,.128,.126,.118,.106,.094])
  width=np.interp(z,levels,[0,.12,.17,.18,.18,.17,.13,.065,0])
  depth=np.interp(z,levels,[0,.15,.20,.14,.18,.155,.105,.05,0])
  v.co.x+=(x-np.sign(x)*cx)*width*smooth(abs(x)/.07)
  v.co.y+=(y+cy)*depth
  # Carry the front of the shin into the boot. The source kneecap
  # projects too far forward just below the shared skeleton's hinge.
  front=smooth((-v.co.y-.090)/.082)
  profile=np.interp(z,[.400,.404,.410,.425,.445,.470,.485,.500,.525,.550,.570],
                      [0,.009,.014,.017,.007,-.014,-.023,-.022,-.009,-.002,0])
  v.co.y-=front*profile

# Long diagonal triangles bridge the elbow. Add short spans, then weight
# the sleeve around the actual hinge rather than averaging across the cuff.
bm=bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
def elbow_height(co):
 return co.z-1.103-.52*(abs(co.x)-.221)
edges=[e for e in bm.edges if e.calc_length()>.016
       and all(v.index in arms for v in e.verts)
       and any(abs(elbow_height(v.co))<.080 for v in e.verts)]
bmesh.ops.subdivide_edges(bm,edges=edges,cuts=2,use_grid_fill=True)
bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
bm.to_mesh(me)
bm.free()
for v in me.vertices:
 h=elbow_height(v.co)
 if abs(h)>.076 or abs(v.co.x)<.14:continue
 side='Left' if v.co.x>0 else 'Right'
 lower=group(side+'ForeArm')
 upper=group(side+'Arm')
 if sum(g.weight for g in v.groups if g.group in (lower.index,upper.index))<.98:continue
 # Round the outside of the joint to compensate for volume lost in linear skinning.
 strength=smooth(1-abs(h)/.070)
 center=Vector((np.sign(v.co.x)*(.221-.41*h),-.079+min(h,0)*.30,1.103+.79*h))
 v.co+=(v.co-center)*(.21*strength)
 for g in list({g.group for g in v.groups}):suit.vertex_groups[g].remove([v.index])
 blend(v.index,side+'ForeArm',side+'Arm',(h+.056)/.112)
# Meshy's fused pointer cannot follow the independent trigger chain.
# Keep the reference gloves' bind coordinates, UVs and weights exactly.
# The cuts overlap inside the field bracers, clear of the sash and mask.
def trim_wrist(obj,level,keep_glove):
 bm=bmesh.new()
 bm.from_mesh(obj.data)
 for v in bm.verts:v.co=obj.matrix_world@v.co
 region=[v for v in bm.verts if abs(v.co.x)>.28 and v.co.y<(-.083 if keep_glove or not third else -.025) and .68<v.co.z<.96]
 edges={e for v in region for e in v.link_edges}
 faces={f for v in region for f in v.link_faces}
 result=bmesh.ops.bisect_plane(bm,geom=region+list(edges)+list(faces),
   plane_co=(0,0,level),plane_no=(0,0,1),dist=.000001)
 def discard(v):
  x,y,z=v.co
  wrist=abs(x)>.28 and y<(-.083 if keep_glove or not third else -.025) and z>.68
  if keep_glove:
   return not (wrist and z<level+.000002)
  return wrist and z<level-.000001
 drop=[v for v in bm.verts if discard(v)]
 bmesh.ops.delete(bm,geom=drop,context='VERTS')
 cuts=[e for e in result['geom_cut'] if isinstance(e,bmesh.types.BMEdge) and e.is_valid and e.is_boundary]
 if cuts:
  caps=bmesh.ops.holes_fill(bm,edges=cuts,sides=0)['faces']
  for f in caps:f.material_index=0 if keep_glove or third else 3
  bmesh.ops.triangulate(bm,faces=list(caps))
 bm.to_mesh(obj.data)
 bm.free()
 obj.matrix_world.identity()
trim_wrist(suit,.895,False)
trim_wrist(base,.909,True)
bpy.ops.object.select_all(action='DESELECT')
base.select_set(True);suit.select_set(True)
bpy.context.view_layer.objects.active=suit
bpy.ops.object.join()
# Bone presence alone won't catch a transfer that silently leaves empty groups.
used=set()
for v in suit.data.vertices:
 if abs(sum(g.weight for g in v.groups)-1)>.001:
  raise ValueError(f'Unnormalized weights on vertex {v.index}')
 used.update(suit.vertex_groups[g.group].name.split(':')[-1] for g in v.groups if g.weight>.01)
for side in ('Left','Right'):
 for joint in ('Shoulder','Arm','ForeArm','Hand','HandPointer1','HandPointer2','HandPointer3'):
  if side+joint not in used:
   raise ValueError(f'No skin weights for {side}{joint}')
suit.parent=arm
suit.modifiers.new('Skin','ARMATURE').object=arm
bpy.ops.object.select_all(action='DESELECT')
suit.select_set(True);arm.select_set(True)
bpy.context.view_layer.objects.active=arm
bpy.ops.export_scene.gltf(filepath=str(Path(f'assets/source/characters/{output}_rigged.glb').resolve()),use_selection=True,export_format='GLB',export_animations=False)
