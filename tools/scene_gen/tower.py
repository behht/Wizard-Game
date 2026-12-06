"""Generates scenes/world/wizard_tower/wizard_tower.tscn. Run: python3 tower.py"""
import sys, math, random, os
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from tscn import *
TOP=30.0          # the top floor (cauldron + open arches)
ARC_H=4.6         # height of the open arcade at the top
WT=TOP+ARC_H      # top of the walls
DY=WT-9.6         # how much higher the roof sits than in the old short tower
RAMP2=(140.0, 140.0+(TOP-5.2)/0.027, 5.2, TOP)  # second ramp: bedroom -> top
random.seed(7)
S=Scene()
E=S.ext_res
s_builder=E('Script','res://scenes/world/wizard_tower/tower_builder.gd','1_builder')
sh_cobble=E('Shader','res://shaders/cobblestone.gdshader','2_cobble')
sh_roof=E('Shader','res://shaders/roof_shingles.gdshader','3_roof')
sh_wood=E('Shader','res://shaders/wood.gdshader','4_wood')
sh_liquid=E('Shader','res://shaders/brew_liquid.gdshader','5_liquid')
sh_robe=E('Shader','res://shaders/robe.gdshader','6_robe')
s_cauldron=E('Script','res://scenes/world/wizard_tower/cauldron.gd','7_cauldron')
s_crate=E('Script','res://scenes/world/wizard_tower/bottle_crate.gd','8_crate')
s_hammock=E('Script','res://scenes/world/wizard_tower/hammock.gd','9_hammock')
s_floaty=E('Script','res://scenes/world/wizard_tower/floaty.gd','10_floaty')
s_lift=E('Script','res://scenes/world/wizard_tower/lift_rune.gd','14_lift')
a_bubbles=E('AudioStream','res://audio/sfx/cauldron_loop.wav','11_bubbles')
p_goblin=E('PackedScene','res://scenes/enemies/goblin.tscn','12_goblin')
s_gerald=E('Script','res://scenes/world/secrets/gerald.gd','13_gerald')
V=lambda x,y,z: f'Vector3({x}, {y}, {z})'
def R(id): return f'SubResource("{id}")'
def shm(id, shader, **params):
    return S.res('ShaderMaterial', id, shader=shader, **{f'shader_parameter/{k}':v for k,v in params.items()})
cobble=shm('Mat_cobble',sh_cobble)
cobble_dark=shm('Mat_cobble_dark',sh_cobble,stone_light=col(0.38,0.35,0.5),stone_dark=col(0.2,0.18,0.3),seam_glow_amount=0.6,stones_per_meter=1.3)
cobble_path=shm('Mat_cobble_path',sh_cobble,stones_per_meter=2.2,seam_glow_amount=0.15)
roof=shm('Mat_roof',sh_roof)
wood_world=shm('Mat_wood_floor',sh_wood)
wood=shm('Mat_wood',sh_wood,world_aligned='false')
wood_dark=shm('Mat_wood_dark',sh_wood,world_aligned='false',wood_light=col(0.26,0.16,0.1),wood_dark=col(0.12,0.07,0.05))
liquid=shm('Mat_liquid',sh_liquid)
blanket=shm('Mat_blanket',sh_robe,show_hem='false',robe_color=col(0.25,0.08,0.5),folds=6.0)
iron=mat(S,'Mat_iron',col(0.1,0.1,0.12),0.45,metallic=0.8)
gold=mat(S,'Mat_gold',col(0.95,0.72,0.3),0.3,metallic=1.0)
brass=mat(S,'Mat_brass',col(0.75,0.55,0.25),0.35,metallic=0.9)
bone=mat(S,'Mat_bone',col(0.88,0.84,0.72),0.7)
dark=mat(S,'Mat_dark',col(0.02,0.02,0.03),1.0)
linen=mat(S,'Mat_linen',col(0.85,0.82,0.9),1.0)
rug=mat(S,'Mat_rug',col(0.35,0.06,0.18),1.0)
rug2=mat(S,'Mat_rug2',col(0.08,0.1,0.35),1.0)
cloth=mat(S,'Mat_cloth',col(0.3,0.1,0.55),0.9,rim=True)
leaf=mat(S,'Mat_leaf',col(0.2,0.4,0.15),1.0)
straw=mat(S,'Mat_straw',col(0.7,0.55,0.25),1.0)
paper=mat(S,'Mat_paper',col(0.9,0.85,0.7),1.0)
rune_page=mat(S,'Mat_rune_page',col(0.9,0.85,0.7),emission=col(0.3,0.6,1.0),energy=0.8)
wax=mat(S,'Mat_wax',col(0.95,0.92,0.8),0.6)
flame=mat(S,'Mat_flame',col(1,0.7,0.3),emission=col(1,0.6,0.15),energy=6.0)
fire=mat(S,'Mat_fire',col(1,0.45,0.1),emission=col(1,0.4,0.05),energy=5.0)
crystal=mat(S,'Mat_crystal',col(0.6,0.5,1.0),0.05,emission=col(0.5,0.3,1.0),energy=3.0)
crystal_cyan=mat(S,'Mat_crystal_cyan',col(0.4,0.9,1.0),0.05,emission=col(0.2,0.8,1.0),energy=3.0)
starm=mat(S,'Mat_star',col(1,0.85,0.4),emission=col(1,0.8,0.3),energy=5.0)
window=S.res('StandardMaterial3D','Mat_window',albedo_color=col(1,0.75,0.35,0.55),transparency=1,emission_enabled='true',emission=col(1,0.6,0.2),emission_energy_multiplier=1.6,roughness=0.1)
glass=S.res('StandardMaterial3D','Mat_glass',albedo_color=col(0.6,0.85,1,0.4),transparency=1,roughness=0.05,rim_enabled='true')
POT_COLORS=[(1,0.25,0.75),(0.3,1,0.4),(0.35,0.6,1),(1,0.55,0.15),(0.75,0.3,1),(1,0.9,0.3),(0.2,1,0.9)]
pots=[mat(S,f'Mat_potion{i}',col(*c),0.2,emission=col(*c),energy=2.2) for i,c in enumerate(POT_COLORS)]
BOOK_COLORS=[(0.45,0.1,0.12),(0.1,0.2,0.4),(0.15,0.3,0.12),(0.35,0.2,0.45),(0.4,0.3,0.12),(0.12,0.12,0.12)]
books=[mat(S,f'Mat_book{i}',col(*c),0.8) for i,c in enumerate(BOOK_COLORS)]

_mesh_cache={}
def mesh(kind, mat_, **p):
    key=(kind,mat_,tuple(sorted(p.items())))
    if key in _mesh_cache: return _mesh_cache[key]
    id=f'M{len(_mesh_cache)}'
    if kind=='box': r=S.res('BoxMesh',id,material=mat_,size=V(*p['size']))
    elif kind=='cyl': r=S.res('CylinderMesh',id,material=mat_,top_radius=p['top'],bottom_radius=p['bot'],height=p['h'],radial_segments=p.get('seg',12),rings=1)
    elif kind=='sph': r=S.res('SphereMesh',id,material=mat_,radius=p['r'],height=p.get('h',2*p['r']),radial_segments=p.get('seg',12),rings=p.get('rings',6))
    elif kind=='tor': r=S.res('TorusMesh',id,material=mat_,inner_radius=p['i'],outer_radius=p['o'],rings=p.get('rings',16),ring_segments=p.get('seg',6))
    elif kind=='cap': r=S.res('CapsuleMesh',id,material=mat_,radius=p['r'],height=p['h'],radial_segments=p.get('seg',8),rings=2)
    _mesh_cache[key]=r; return r
_names={}
def uniq(parent,name):
    k=(parent,name); _names[k]=_names.get(k,0)+1
    return name if _names[k]==1 else f'{name}{_names[k]}'
def put(parent, name, m, pos=(0,0,0), rot=None, scale=(1,1,1), shadow=True):
    name=uniq(parent,name)
    props={'transform':xf(pos,rot,scale),'mesh':m}
    if not shadow: props['cast_shadow']=0
    S.node(name,'MeshInstance3D',parent,**props); return f'{parent}/{name}' if parent!='.' else name
def group(parent,name,pos=(0,0,0),rot=None,script=None,scale=(1,1,1)):
    name=uniq(parent,name)
    props={'transform':xf(pos,rot,scale)}
    if script: props['script']=script
    S.node(name,'Node3D',parent,**props); return f'{parent}/{name}' if parent!='.' else name
_shapes={}
def solid(parent,size,offset=(0,0,0),rot=None):
    key=tuple(size)
    if key not in _shapes: _shapes[key]=S.res('BoxShape3D',f'Shape{len(_shapes)}',size=V(*size))
    b=uniq(parent,'Solid'); S.node(b,'StaticBody3D',parent,transform=xf(offset,rot))
    S.node('CollisionShape3D','CollisionShape3D',f'{parent}/{b}',shape=_shapes[key])
def light(parent,name,pos,c,energy,rng,shadow=False):
    p={'transform':xf(pos),'light_color':col(*c),'light_energy':energy,'omni_range':rng}
    if shadow: p['shadow_enabled']='true'
    S.node(name,'OmniLight3D',parent,**p); return f'{parent}/{name}'
def wallpos(theta,r,y=0): a=math.radians(theta); return (r*math.sin(a),y,r*math.cos(a))
def at_wall(parent,name,theta,r,y):  # group whose local -Z faces the tower middle
    return group(parent,name,wallpos(theta,r,y),ry(math.radians(theta)))

# ---------------------------------------------------------------- shell --
S.node('WizardTower','Node3D',None,script=s_builder,wood_material=wood,inner_radius=4.2,
       ramps=f'Array[Vector4]([Vector4(40, 295, 0.6, 5.2), Vector4({RAMP2[0]}, {RAMP2[1]:.2f}, {RAMP2[2]}, {RAMP2[3]})])',
       floors=f'Array[Vector3]([Vector3(5.2, 150, 295), Vector3({TOP}, 240, 340)])')
# The walls are stacked in sections (the stone bands hide the seams). Each
# section is its own mesh, so no single mesh gets lit by too many lights
# (the Mobile renderer only does 8 per mesh).
SEGS=[0.0,6.0,12.0,18.0,24.0,WT]
for i in range(len(SEGS)-1):
    y0,y1=SEGS[i],SEGS[i+1]; c=(y0+y1)/2; w=f'Walls{i}'
    S.node(w,'CSGCylinder3D','.',transform=xf((0,c,0)),use_collision='true',radius=4.8,height=y1-y0,sides=40,material=cobble)
    S.node('Hollow','CSGCylinder3D',w,transform=xf((0,0.5 if i==0 else 0.0,0)),operation=2,radius=4.2,height=(y1-y0)+(0.0 if i==0 else 1.0),sides=40)
WC=(SEGS[0]+SEGS[1])/2
S.node('Doorway','CSGBox3D','Walls0',transform=xf((0,1.9-WC,4.5)),operation=2,size=V(1.7,2.6,1.6))
S.node('DoorArch','CSGCylinder3D','Walls0',transform=xf((0,3.2-WC,4.5),rx(math.pi/2)),operation=2,radius=0.85,height=1.6,sides=16)
# the open arcade at the very top: 8 big arches, sill at waist height so you don't fall out
TC=(SEGS[-2]+SEGS[-1])/2; TW=f'Walls{len(SEGS)-2}'
for i in range(8):
    th=45*i; x,_,z=wallpos(th,4.5)
    S.node(f'Arch{i}','CSGBox3D',TW,transform=xf((x,TOP+0.95+1.2-TC,z),ry(math.radians(th))),operation=2,size=V(2.3,2.4,1.6))
    S.node(f'ArchTop{i}','CSGCylinder3D',TW,transform=xf((x,TOP+3.35-TC,z),mul(ry(math.radians(th)),rx(math.pi/2))),operation=2,radius=1.15,height=1.6,sides=16)
# stone bands so the tall shaft isn't one plain tube
for k,yb in enumerate([6.0,12.0,18.0,24.0,TOP-0.1]):
    S.node(f'Band{k}','CSGCylinder3D','.',transform=xf((0,yb,0)),use_collision='true',radius=5.0,height=0.35,sides=40,material=cobble_dark)
    S.node('Hole','CSGCylinder3D',f'Band{k}',operation=2,radius=4.3,height=0.6,sides=40)
WINDOWS=[(300,3.0),(100,3.1)]
for i,(th,y) in enumerate(WINDOWS):
    x,_,z=wallpos(th,4.5)
    S.node(f'Window{i}','CSGBox3D','Walls0',transform=xf((x,y-0.2-WC,z),ry(math.radians(th))),operation=2,size=V(0.9,1.2,1.6))
    S.node(f'WindowArch{i}','CSGCylinder3D','Walls0',transform=xf((x,y+0.4-WC,z),mul(ry(math.radians(th)),rx(math.pi/2))),operation=2,radius=0.45,height=1.6,sides=12)
    g=at_wall('.',f'WindowGlass{i}',th,4.5,y)
    put(g,'Pane',mesh('box',window,size=(0.92,1.2,0.04)),(0,-0.2,0),shadow=False)
    put(g,'PaneTop',mesh('cyl',window,top=0.46,bot=0.46,h=0.04,seg=12),(0,0.4,0),rx(math.pi/2),shadow=False)
    put(g,'Sill',mesh('box',cobble_dark,size=(1.2,0.12,0.5)),(0,-0.85,0.15))
S.node('Plinth','CSGCylinder3D','.',transform=xf((0,0.3,0)),use_collision='true',radius=5.3,height=0.6,sides=32,material=cobble_dark)
S.node('Cornice','CSGCylinder3D','.',transform=xf((0,WT+0.15,0)),use_collision='true',radius=5.2,height=0.4,sides=32,material=cobble_dark)
S.node('CorniceHole','CSGCylinder3D','Cornice',operation=2,radius=4.3,height=0.6,sides=32)
for i in range(8):
    th=22.5+45*i
    g=at_wall('.',f'Buttress{i}',th,5.0,0)
    put(g,'Pillar',mesh('box',cobble_dark,size=(0.7,WT-0.8,0.7)),(0,(WT-0.8)/2,0))
    put(g,'Cap',mesh('cyl',cobble_dark,top=0.0,bot=0.5,h=0.6,seg=4),(0,WT-0.5,0),ry(math.pi/4))
# entry ramp + door
S.node('EntryRamp','CSGBox3D','.',transform=xf((0,0.22,6.0),rx(0.266)),use_collision='true',size=V(2.0,0.3,2.4),material=cobble_dark)
g=group('.','Door',(0.85,0.6,4.55),ry(-1.35))
put(g,'Panel',mesh('box',wood_dark,size=(1.65,2.55,0.1)),(-0.83,1.28,0))
put(g,'Arch',mesh('cyl',wood_dark,top=0.83,bot=0.83,h=0.1,seg=16),(-0.83,2.55,0),rx(math.pi/2))
for y in (0.5,2.0):
    put(g,'Hinge',mesh('box',iron,size=(1.0,0.08,0.13)),(-0.45,y,0))
put(g,'Knocker',mesh('tor',brass,i=0.06,o=0.09),(-1.4,1.3,-0.08),rx(math.pi/2))
sign=group('.','Sign',(0,3.75,4.9))
put(sign,'Board',mesh('box',wood_dark,size=(1.8,0.45,0.06)),(0,0,0))
S.node('Text','Label3D',sign,transform=xf((0,0,0.04)),pixel_size=0.004,font_size=40,outline_size=0,modulate=col(1,0.85,0.5),text='"NO GOBLINS\\n(except gerald)"')
for side in (-1,1):
    lg=group('.','Lantern',(side*1.35,2.9,4.95))
    put(lg,'Bracket',mesh('box',iron,size=(0.05,0.05,0.35)),(0,0.25,-0.12))
    put(lg,'Cage',mesh('cyl',iron,top=0.1,bot=0.13,h=0.32,seg=6),(0,0,0))
    put(lg,'Glow',mesh('sph',flame,r=0.09,seg=8,rings=4),(0,0,0),shadow=False)
    put(lg,'Top',mesh('cyl',iron,top=0.0,bot=0.15,h=0.12,seg=6),(0,0.22,0))
light('.','DoorLight',(0,3.0,5.6),(1,0.65,0.3),1.6,7.0)
# roof
put('.','RoofRim',mesh('tor',wood_dark,i=5.5,o=6.05,rings=32,seg=6),(0,9.95+DY,0))
put('.','Roof1',mesh('cyl',roof,top=2.1,bot=6.0,h=4.6,seg=32),(0,12.25+DY,0))
put('.','Roof2',mesh('cyl',roof,top=0.9,bot=2.1,h=2.6,seg=24),(0,14.55+1.26+DY,0.32),rx(0.25))
put('.','Roof3',mesh('cyl',roof,top=0.0,bot=0.9,h=2.2,seg=16),(0,17.07+0.84+DY,1.35),rx(0.7))
g=group('.','RoofStar',(0,18.8+DY,2.15),script=s_floaty)
put(g,'Star',mesh('sph',starm,r=0.28,h=0.56,seg=4,rings=2),(0,0,0),shadow=False)
put(g,'Ring',mesh('tor',gold,i=0.36,o=0.42),(0,0,0),rx(math.pi/2))
ch=group('.','Chimney',(2.7,12.2+DY,-2.4))
put(ch,'Stack',mesh('box',cobble_dark,size=(0.8,3.0,0.8)),(0,0,0))
put(ch,'Top',mesh('box',cobble_dark,size=(1.0,0.2,1.0)),(0,1.55,0))
grad=S.res('Gradient','Smoke_gradient',offsets='PackedFloat32Array(0, 0.15, 1)',colors='PackedColorArray(0.5, 0.4, 0.8, 0, 0.5, 0.4, 0.8, 0.5, 0.3, 0.3, 0.4, 0)')
gtex=S.res('GradientTexture1D','Smoke_tex',gradient=grad)
ppm=S.res('ParticleProcessMaterial','Smoke_process',emission_shape=1,emission_sphere_radius=0.25,direction=V(0.2,1,0),spread=15.0,initial_velocity_min=0.6,initial_velocity_max=1.0,gravity=V(0.15,0.2,0),scale_min=1.0,scale_max=2.5,color_ramp=gtex)
smoke_m=S.res('StandardMaterial3D','Smoke_mat',transparency=1,shading_mode=0,vertex_color_use_as_albedo='true',billboard_mode=3)
smoke_q=S.res('QuadMesh','Smoke_quad',material=smoke_m,size='Vector2(0.6, 0.6)')
S.node('Smoke','GPUParticles3D',ch,transform=xf((0,1.7,0)),amount=24,lifetime=5.0,preprocess=5.0,visibility_aabb='AABB(-3, -1, -3, 6, 9, 6)',process_material=ppm,draw_pass_1=smoke_q)
# beams under the roof
for a in (0,90):
    put('.','RoofBeam',mesh('box',wood_dark,size=(8.4,0.25,0.25)),(0,9.4+DY,0),ry(math.radians(a)))

# ------------------------------------------------------------ ground floor --
put('.','FloorPlanks',mesh('cyl',wood_world,top=4.2,bot=4.2,h=0.04,seg=32),(0,0.62,0),shadow=False)
put('.','Rug',mesh('cyl',rug,top=1.7,bot=1.7,h=0.02,seg=32),(0,0.65,-0.3),shadow=False)
put('.','RugTrim',mesh('tor',gold,i=1.5,o=1.6,rings=32,seg=4),(0,0.655,-0.3),scale=(1,0.1,1),shadow=False)
# cauldron
c=group('.','Cauldron',(0,TOP,-0.8))
put(c,'Pot',mesh('sph',iron,r=0.78,h=1.25,seg=20,rings=10),(0,0.72,0))
put(c,'Rim',mesh('tor',iron,i=0.6,o=0.76,rings=24,seg=8),(0,1.22,0))
liq=put(c,'Liquid',mesh('cyl',liquid,top=0.62,bot=0.62,h=0.02,seg=24),(0,1.18,0),shadow=False)
for i in range(3):
    a=i*2*math.pi/3
    put(c,'Leg',mesh('cyl',iron,top=0.07,bot=0.05,h=0.4,seg=6),(math.sin(a)*0.55,0.2,math.cos(a)*0.55))
for a in (0.4,-0.6):
    put(c,'Log',mesh('cyl',wood_dark,top=0.07,bot=0.07,h=0.9,seg=6),(0,0.08,0),mul(ry(a),rz(math.pi/2)))
for i,(x,z,h) in enumerate([(0,0,0.45),(0.15,0.1,0.32),(-0.14,-0.08,0.36),(0.05,-0.15,0.28)]):
    put(c,'Flame',mesh('cyl',fire,top=0.0,bot=0.12,h=h,seg=6),(x,0.12+h/2,z),shadow=False)
fire_light=light(c,'FireLight',(0,0.45,0),(1,0.5,0.15),1.6,4.5)
brew_light=light(c,'BrewLight',(0,1.9,0),(0.3,1,0.45),1.5,5.0)
bppm=S.res('ParticleProcessMaterial','Bubble_process',emission_shape=1,emission_sphere_radius=0.45,direction=V(0,1,0),spread=10.0,initial_velocity_min=0.3,initial_velocity_max=0.8,gravity=V(0,0.2,0),scale_min=0.4,scale_max=1.2,color_ramp=gtex)
bub_m=S.res('StandardMaterial3D','Bubble_mat',transparency=1,blend_mode=1,shading_mode=0,vertex_color_use_as_albedo='true',albedo_color=col(0.6,2.2,0.9),billboard_mode=3)
bub_q=S.res('QuadMesh','Bubble_quad',material=bub_m,size='Vector2(0.09, 0.09)')
S.node('Bubbles','GPUParticles3D',c,transform=xf((0,1.2,0)),amount=30,lifetime=1.6,process_material=bppm,draw_pass_1=bub_q)
S.node('BubbleSound','AudioStreamPlayer3D',c,transform=xf((0,1.2,0)),stream=a_bubbles,volume_db=-8.0,unit_size=3.0,max_distance=18.0)
solid(c,(1.5,1.3,1.5),(0,0.65,0))
cz=S.res('SphereShape3D','Shape_brew',radius=2.0)
S.node('BrewZone','Area3D',c,' node_paths=PackedStringArray("liquid", "bubble_sound")',transform=xf((0,1,0)),script=s_cauldron,liquid=f'NodePath("../Liquid")',bubble_sound='NodePath("../BubbleSound")')
S.node('CollisionShape3D','CollisionShape3D',c+'/BrewZone',shape=cz)

def bottle(parent,pos,color_mat,scale=1.0,name='Potion'):
    g=group(parent,name,pos,scale=(scale,scale,scale))
    put(g,'Glass',mesh('sph',glass,r=0.07,h=0.15,seg=10,rings=5),(0,0.075,0),shadow=False)
    if color_mat: put(g,'Liquid',mesh('sph',color_mat,r=0.058,h=0.1,seg=10,rings=5),(0,0.06,0),shadow=False)
    put(g,'Neck',mesh('cyl',glass,top=0.02,bot=0.03,h=0.08,seg=8),(0,0.17,0),shadow=False)
    put(g,'Cork',mesh('cyl',wood,top=0.024,bot=0.02,h=0.04,seg=6),(0,0.22,0))
def skull(parent,pos,rot=None,s=1.0):
    g=group(parent,'Skull',pos,rot,scale=(s,s,s))
    put(g,'Cranium',mesh('sph',bone,r=0.12,h=0.22,seg=12,rings=7),(0,0.13,0))
    put(g,'Jaw',mesh('box',bone,size=(0.13,0.06,0.1)),(0,0.04,-0.05))
    for x in (-0.045,0.045): put(g,'Eye',mesh('sph',dark,r=0.032,seg=8,rings=4),(x,0.13,-0.1))
    put(g,'Nose',mesh('cyl',dark,top=0.0,bot=0.02,h=0.04,seg=3),(0,0.08,-0.115))
def candle(parent,pos,h=0.18):
    g=group(parent,'Candle',pos)
    put(g,'Wax',mesh('cyl',wax,top=0.03,bot=0.035,h=h,seg=8),(0,h/2,0))
    put(g,'Flame',mesh('sph',flame,r=0.022,h=0.06,seg=6,rings=3),(0,h+0.03,0),shadow=False)
def book(parent,pos,rot=None,size=(0.05,0.24,0.18),c=None):
    put(parent,'Book',mesh('box',c if c else random.choice(books),size=size),pos,rot)
def shelf(parent,name,theta,r,y,w=1.4,h=2.2,d=0.4,rows=4,fill='potions'):
    g=at_wall(parent,name,theta,r,y)
    for x in (-w/2,w/2): put(g,'Side',mesh('box',wood_dark,size=(0.06,h,d)),(x,h/2,0))
    put(g,'Back',mesh('box',wood_dark,size=(w,h,0.03)),(0,h/2,d/2-0.015))
    for k in range(rows+1):
        y0=0.05+k*(h-0.1)/rows
        put(g,'Board',mesh('box',wood,size=(w,0.04,d)),(0,y0,0))
        if k==rows: continue
        x=-w/2+0.08
        while x<w/2-0.1:
            if fill=='potions' and random.random()<0.6:
                bottle(g,(x,y0+0.02,random.uniform(-0.08,0.06)),random.choice(pots),random.uniform(0.8,1.4)); x+=0.17
            elif random.random()<0.85:
                bh=random.uniform(0.2,(h-0.1)/rows-0.06); bw=random.uniform(0.04,0.08)
                tilt=rz(random.uniform(-0.15,0.15)) if random.random()<0.2 else None
                book(g,(x+bw/2,y0+0.02+bh/2,0),tilt,(bw,bh,random.uniform(0.16,0.24))); x+=bw+0.01
            else: x+=0.1
    solid(g,(w,h,d),(0,h/2,0))
    return g
def table(parent,name,theta,r,y,w=1.6,d=0.8,h=0.9):
    g=at_wall(parent,name,theta,r,y)
    put(g,'Top',mesh('box',wood,size=(w,0.07,d)),(0,h,0))
    for x in (-w/2+0.08,w/2-0.08):
        for z in (-d/2+0.08,d/2-0.08): put(g,'Leg',mesh('box',wood_dark,size=(0.07,h,0.07)),(x,h/2,z))
    solid(g,(w,h,d),(0,h/2,0))
    return g

# crate of bottles by the door
cr=at_wall('.','BottleCrate',22,3.45,0.6)
put(cr,'Box',mesh('box',wood,size=(0.95,0.55,0.6)),(0,0.275,0))
for x in (-0.48,0.48): put(cr,'Band',mesh('box',iron,size=(0.03,0.56,0.62)),(x,0.275,0))
for i in range(4):
    for j in range(3):
        bottle(cr,(-0.33+i*0.22,0.5,-0.18+j*0.18),None,1.1,'Bottle')
cs=group(cr,'CrateSign',(0,0.75,-0.32))
put(cs,'Board',mesh('box',wood_dark,size=(0.7,0.22,0.03)),(0,0,0))
S.node('Text','Label3D',cs,transform=xf((0,0,-0.02),ry(math.pi)),pixel_size=0.003,font_size=36,outline_size=0,modulate=col(1,0.9,0.6),text='"FREE BOTTLES\\n(infinite lol)"')
solid(cr,(0.95,0.55,0.6),(0,0.275,0))
crz=S.res('BoxShape3D','Shape_crate_zone',size=V(2.2,2.0,2.2))
S.node('GrabZone','Area3D',cr,transform=xf((0,1,-0.3)),script=s_crate)
S.node('CollisionShape3D','CollisionShape3D',cr+'/GrabZone',shape=crz)
# potion shelf left of the door
pg=shelf('.','PotionShelf',335,3.85,0.6)
skull(pg,(0.35,2.22,0))
candle(pg,(-0.45,2.22,0))
# broom by the door
g=at_wall('.','Broom',10,3.95,0.6)
put(g,'Stick',mesh('cyl',wood,top=0.02,bot=0.02,h=1.5,seg=6),(0,0.95,0),rz(0.25))
put(g,'Bristles',mesh('cyl',straw,top=0.06,bot=0.16,h=0.4,seg=8),(0.05,0.2,0),rz(0.25))
# workbench under the ramp
wb=table('.','Workbench',190,3.5,0.6)
skull(wb,(0.5,0.94,0.05),ry(0.4))
for x in (-0.6,-0.45): candle(wb,(x,0.94,0.15),random.uniform(0.12,0.22))
put(wb,'Mortar',mesh('cyl',cobble_dark,top=0.09,bot=0.06,h=0.1,seg=10),(0.05,0.98,0.1))
put(wb,'Pestle',mesh('cyl',cobble_dark,top=0.02,bot=0.025,h=0.2,seg=6),(0.08,1.05,0.1),rz(0.5))
put(wb,'OpenBook',mesh('box',paper,size=(0.4,0.02,0.28)),(-0.15,0.95,-0.1),ry(0.2))
put(wb,'Scroll',mesh('cyl',paper,top=0.03,bot=0.03,h=0.35,seg=8),(0.3,0.97,-0.25),rz(math.pi/2))
for i in range(4): bottle(wb,(-0.2+i*0.12,0.94,0.25),random.choice(pots),random.uniform(0.8,1.2))
light(wb,'CandleLight',(-0.5,1.3,0),(1,0.65,0.3),0.9,3.0)
g=group(wb,'Stool',(0.2,0,-0.7))
put(g,'Seat',mesh('cyl',wood,top=0.2,bot=0.2,h=0.06,seg=10),(0,0.55,0))
for i in range(3):
    a=i*2*math.pi/3; put(g,'Leg',mesh('cyl',wood_dark,top=0.025,bot=0.03,h=0.55,seg=5),(math.sin(a)*0.14,0.27,math.cos(a)*0.14))
# tall bookshelf
shelf('.','BookShelf',245,3.9,0.6,1.6,2.5,0.4,5,'books')
# lectern with a glowing spellbook
g=at_wall('.','Lectern',130,2.0,0.6)
put(g,'Base',mesh('cyl',wood_dark,top=0.25,bot=0.3,h=0.08,seg=8),(0,0.04,0))
put(g,'Post',mesh('cyl',wood_dark,top=0.06,bot=0.08,h=1.0,seg=8),(0,0.55,0))
put(g,'Top',mesh('box',wood,size=(0.6,0.05,0.45)),(0,1.08,0),rx(0.35))
put(g,'Spellbook',mesh('box',rune_page,size=(0.5,0.04,0.36)),(0,1.12,0.02),rx(0.35))
put(g,'Ribbon',mesh('box',rug,size=(0.03,0.01,0.3)),(0.05,1.15,0.05),rx(0.35))
solid(g,(0.6,1.1,0.5),(0,0.55,0))
# hanging herbs under the bedroom floor
for i,(x,z) in enumerate([(-1.1,1.2),(0.9,1.5),(1.6,-1.4),(-1.7,-0.9),(0.2,2.0)]):
    g=group('.','Herbs',(x,4.9,z))
    put(g,'String',mesh('cyl',straw,top=0.005,bot=0.005,h=0.5,seg=4),(0,-0.25,0))
    put(g,'Bundle',mesh('cyl',random.choice([leaf,straw,leaf]),top=0.05,bot=0.12,h=0.35,seg=7),(0,-0.65,0))
# chandelier
ch=group('.','Chandelier',(0,3.9,-0.4))
put(ch,'Chain',mesh('cyl',iron,top=0.015,bot=0.015,h=0.9,seg=4),(0,0.5,0))
put(ch,'Ring',mesh('tor',iron,i=0.5,o=0.56,rings=20,seg=6),(0,0,0))
for i in range(5):
    a=i*2*math.pi/5; candle(ch,(math.sin(a)*0.53,0.02,math.cos(a)*0.53),0.15)
chan_light=light(ch,'Light',(0,0.1,0),(1,0.7,0.4),2.2,9.0,True)

# ---------------------------------------------------------------- bedroom --
F=5.2
put('.','BedroomRug',mesh('cyl',rug2,top=1.4,bot=1.4,h=0.02,seg=32),(0,F+0.02,0.6),shadow=False)
put('.','BedroomRugTrim',mesh('tor',gold,i=1.25,o=1.33,rings=32,seg=4),(0,F+0.03,0.6),scale=(1,0.1,1),shadow=False)
# bed against the wall at 90 degrees
b=at_wall('.','Bed',90,3.1,F)
put(b,'Frame',mesh('box',wood_dark,size=(1.3,0.35,2.1)),(0,0.25,0))
put(b,'Mattress',mesh('box',linen,size=(1.2,0.18,2.0)),(0,0.5,0))
put(b,'Blanket',mesh('box',blanket,size=(1.26,0.08,1.3)),(0,0.6,-0.35))
put(b,'Pillow',mesh('cap',linen,r=0.14,h=0.85),(0,0.66,0.75),rz(math.pi/2))
put(b,'Headboard',mesh('box',wood_dark,size=(1.4,1.1,0.1)),(0,0.7,1.02))
put(b,'Moon',mesh('sph',starm,r=0.16,seg=12,rings=6),(0,1.05,0.96),scale=(1,1,0.3),shadow=False)
for x in (-0.65,0.65):
    for z in (-1.0,1.0): put(b,'Post',mesh('cyl',wood_dark,top=0.05,bot=0.05,h=0.9 if z>0 else 0.6,seg=6),(x,0.45 if z>0 else 0.3,z))
solid(b,(1.3,0.6,2.1),(0,0.3,0))
# nightstand with skull candle
n=at_wall('.','Nightstand',62,3.75,F)
put(n,'Box',mesh('box',wood,size=(0.5,0.6,0.45)),(0,0.3,0))
put(n,'Knob',mesh('sph',brass,r=0.025,seg=6,rings=3),(0,0.4,-0.23))
skull(n,(0.08,0.6,0),ry(0.3),0.8)
candle(n,(0.08,0.79,0),0.08)
bottle(n,(-0.15,0.6,0.05),pots[4])
solid(n,(0.5,0.6,0.45),(0,0.3,0))
# chest at the foot of the bed
c2=at_wall('.','Chest',90,1.55,F)
put(c2,'Box',mesh('box',wood,size=(0.9,0.45,0.55)),(0,0.225,0))
put(c2,'Lid',mesh('cyl',wood,top=0.275,bot=0.275,h=0.9,seg=12),(0,0.45,0),rz(math.pi/2),scale=(1,1,0.6))
for x in (-0.3,0.3): put(c2,'Band',mesh('box',gold,size=(0.05,0.47,0.57)),(x,0.235,0))
put(c2,'Lock',mesh('box',gold,size=(0.1,0.12,0.04)),(0,0.4,-0.29))
solid(c2,(0.9,0.6,0.55),(0,0.3,0))
# desk with crystal ball by the window
d=table('.','Desk',20,3.55,F,1.4,0.7,0.85)
cb=group(d,'CrystalBall',(0.3,0.89,0),script=s_floaty)
S.node('bob_height','Node',cb) if False else None
put(cb,'Ball',mesh('sph',crystal,r=0.16,seg=16,rings=8),(0,0.2,0),shadow=False)
put(d,'BallStand',mesh('cyl',gold,top=0.08,bot=0.12,h=0.08,seg=10),(0.3,0.93,0))
ball_light=light(d,'BallLight',(0.3,1.3,0),(0.55,0.35,1),1.4,4.5)
put(d,'InkPot',mesh('cyl',dark,top=0.035,bot=0.045,h=0.07,seg=8),(-0.4,0.92,0.1))
put(d,'Quill',mesh('cyl',linen,top=0.002,bot=0.025,h=0.3,seg=4),(-0.38,1.05,0.1),rz(0.3))
put(d,'Scroll',mesh('box',paper,size=(0.35,0.01,0.25)),(-0.1,0.89,-0.05),ry(-0.2))
for i in range(3): book(d,(-0.55,0.91+i*0.05,-0.15),ry(random.uniform(-0.3,0.3)),(0.25,0.045,0.18))
bottle(d,(0.6,0.885,0.2),pots[2]); bottle(d,(0.52,0.885,0.25),pots[0],0.8)
g=group(d,'Chair',(0,0,-0.6))
put(g,'Seat',mesh('box',wood,size=(0.45,0.05,0.45)),(0,0.48,0))
put(g,'Back',mesh('box',wood_dark,size=(0.45,0.55,0.05)),(0,0.78,-0.22))
for x in (-0.19,0.19):
    for z in (-0.19,0.19): put(g,'Leg',mesh('box',wood_dark,size=(0.04,0.48,0.04)),(x,0.24,z))
# bookshelf, wardrobe, hat stand, telescope
sg=shelf('.','BedroomShelf',340,3.9,F,1.4,2.6,0.4,5,'mixed')
skull(sg,(0.3,2.62,0),ry(-0.4))
w=at_wall('.','Wardrobe',125,3.85,F)
put(w,'Body',mesh('box',wood_dark,size=(1.2,2.3,0.6)),(0,1.15,0))
for x in (-0.3,0.3): put(w,'Door',mesh('box',cloth,size=(0.55,2.1,0.03)),(x,1.15,-0.31))
for x in (-0.06,0.06): put(w,'Handle',mesh('sph',gold,r=0.03,seg=6,rings=3),(x,1.2,-0.34))
put(w,'Star',mesh('sph',starm,r=0.08,h=0.16,seg=4,rings=2),(0,2.0,-0.33),shadow=False)
solid(w,(1.2,2.3,0.6),(0,1.15,0))
h=at_wall('.','HatStand',312,3.4,F)
put(h,'Pole',mesh('cyl',wood_dark,top=0.03,bot=0.04,h=1.6,seg=6),(0,0.8,0))
put(h,'Base',mesh('cyl',wood_dark,top=0.2,bot=0.25,h=0.06,seg=8),(0,0.03,0))
put(h,'HatBrim',mesh('cyl',cloth,top=0.38,bot=0.4,h=0.03,seg=16),(0,1.62,0))
put(h,'HatCone',mesh('cyl',cloth,top=0.0,bot=0.2,h=0.6,seg=12),(0,1.93,0.05),rx(0.3))
t=at_wall('.','Telescope',320,3.3,F)
for i in range(3):
    a=i*2*math.pi/3; put(t,'Leg',mesh('cyl',wood_dark,top=0.02,bot=0.02,h=1.25,seg=5),(math.sin(a)*0.22,0.58,math.cos(a)*0.22),mul(ry(a),rx(0.2)))
put(t,'Tube',mesh('cyl',brass,top=0.07,bot=0.05,h=1.0,seg=12),(0,1.3,0.15),rx(-1.1))
put(t,'Lens',mesh('cyl',crystal_cyan,top=0.072,bot=0.072,h=0.02,seg=12),(0,1.53,0.6),rx(-1.1),shadow=False)
# sword relic + banner on the wall above the hole
s=at_wall('.','RelicSword',230,4.1,F+1.6)
put(s,'Blade',mesh('box',crystal_cyan,size=(0.08,1.0,0.02)),(0,0.2,0),shadow=False)
put(s,'Guard',mesh('box',gold,size=(0.35,0.05,0.06)),(0,-0.32,0))
put(s,'Grip',mesh('cyl',wood_dark,top=0.025,bot=0.025,h=0.25,seg=6),(0,-0.47,0))
put(s,'Pommel',mesh('sph',crystal,r=0.04,seg=8,rings=4),(0,-0.62,0),shadow=False)
bn=at_wall('.','Banner',265,4.12,F+1.0)
put(bn,'Rod',mesh('cyl',gold,top=0.02,bot=0.02,h=1.0,seg=6),(0,1.6,0),rz(math.pi/2))
put(bn,'Cloth',mesh('box',cloth,size=(0.85,1.5,0.02)),(0,0.85,0))
put(bn,'Moon',mesh('sph',starm,r=0.15,seg=12,rings=6),(0,1.0,-0.02),scale=(1,1,0.2),shadow=False)
put(bn,'Tip',mesh('cyl',cloth,top=0.0,bot=0.3,h=0.3,seg=3),(0,0.0,0),rz(math.pi),scale=(1.4,1,0.07))
# floating artifacts in the middle of the bedroom
for i,(m,pos) in enumerate([(crystal,(-0.8,F+1.6,0.3)),(crystal_cyan,(0.7,F+1.9,0.9)),(starm,(0.0,F+2.3,-0.4))]):
    g=group('.','Artifact',pos,script=s_floaty)
    put(g,'Orb',mesh('sph',m,r=0.13,seg=12,rings=6),(0,0,0),shadow=False)
    put(g,'RingA',mesh('tor',gold,i=0.18,o=0.21,rings=20,seg=4),(0,0,0),rx(0.8))
g=group('.','FloatingCrystal',(0,F+3.2,0.4),script=s_floaty)
put(g,'Crystal',mesh('sph',crystal,r=0.25,h=0.9,seg=4,rings=2),(0,0,0),shadow=False)
g=group('.','FloatingBook',(-1.2,F+2.0,1.5),script=s_floaty)
put(g,'Cover',mesh('box',books[3],size=(0.4,0.04,0.3)),(0,0,0),rz(0.3))
put(g,'Pages',mesh('box',rune_page,size=(0.37,0.05,0.27)),(0,0.01,0),rz(0.3))
# railing around the hole
for i in range(8):
    th=152+i*(140/7)
    put('.','RailPost',mesh('cyl',wood_dark,top=0.04,bot=0.04,h=0.95,seg=6),wallpos(th,2.62,F+0.47))
for i in range(7):
    th=152+(i+0.5)*(140/7)
    put('.','Rail',mesh('box',wood,size=(0.08,0.06,2*2.62*math.sin(math.radians(10))+0.05)),wallpos(th,2.6,F+0.95),ry(math.radians(th)+math.pi/2))
# hanging star lanterns from the beams
for i,(x,z) in enumerate([(2.0,0),(-2.0,0),(0,2.0),(0,-2.0)]):
    g=group('.','StarLantern',(x,F+4.25,z),script=s_floaty)
    put(g,'Star',mesh('sph',starm,r=0.09,h=0.18,seg=4,rings=2),(0,-0.85,0),shadow=False)
bed_light=light('.','BedroomLight',(0,F+2.6,0.3),(1,0.7,0.45),1.8,8.0,True)

# ---------------------------------------------------------------- outside --
# cobblestone path from the door with glowing edges
put('.','Path',mesh('box',cobble_path,size=(2.4,0.2,5.0)),(0,0.1,9.5))
edge=mat(S,'Mat_glow_edge',col(0.3,0.55,1),emission=col(0.25,0.5,1),energy=3.0)
for x in (-1.25,1.25): put('.','PathGlow',mesh('box',edge,size=(0.1,0.06,5.0)),(x,0.2,9.5),shadow=False)
for z in (8.0,11.5):
    for x in (-1.7,1.7):
        g=group('.','PathLantern',(x,0,z))
        put(g,'Post',mesh('cyl',wood_dark,top=0.05,bot=0.07,h=1.4,seg=6),(0,0.7,0))
        put(g,'Lamp',mesh('sph',flame,r=0.11,seg=8,rings=4),(0,1.5,0),shadow=False)
        put(g,'Cap',mesh('cyl',iron,top=0.0,bot=0.16,h=0.14,seg=6),(0,1.65,0))
# hammock
hm=group('.','HammockSpot',(7.2,0,0.5),ry(0.3))
hammock_mat=shm('Mat_hammock',sh_robe,show_hem='false',robe_color=col(0.55,0.25,0.15),folds=18.0)
hz=S.res('BoxShape3D','Shape_hammock_zone',size=V(2.4,2.0,4.4))
S.node('Hammock','Area3D',hm,transform=xf((0,0,0)),script=s_hammock,length=3.2,sag=0.38,cloth_material=hammock_mat)
S.node('CollisionShape3D','CollisionShape3D',hm+'/Hammock',transform=xf((0,1,0)),shape=hz)
S.node('LiePoint','Marker3D',hm+'/Hammock',transform=xf((0,0.45,0.95)))
S.node('ExitPoint','Marker3D',hm+'/Hammock',transform=xf((1.4,0.2,0)))
for z in (-1.95,1.95):
    put(hm,'Post',mesh('cyl',wood_dark,top=0.08,bot=0.1,h=1.9,seg=8),(0,0.95,z))
    put(hm,'Rope',mesh('cyl',straw,top=0.012,bot=0.012,h=0.55,seg=4),(0,1.25,z*0.92),rx(0.6 if z<0 else -0.6))
    solid(hm,(0.2,1.9,0.2),(0,0.95,z))
# jail cell for Gerald, on the ground floor under the bedroom
JA0,JA1,JR,G0=262.0,322.0,2.75,0.6
bar_shape=S.res('CylinderShape3D','Shape_bar',radius=0.06,height=2.7)
for i in range(13):
    th=JA0+i*(JA1-JA0)/12
    p=wallpos(th,JR,G0+1.35)
    put('.','JailBar',mesh('cyl',iron,top=0.032,bot=0.032,h=2.7,seg=6),p)
    b=uniq('.','JailBarSolid'); S.node(b,'StaticBody3D','.',transform=xf(p))
    S.node('CollisionShape3D','CollisionShape3D',b,shape=bar_shape)
for i in range(12):
    th=JA0+(i+0.5)*(JA1-JA0)/12
    for y in (G0+0.12,G0+1.3,G0+2.62):
        put('.','JailRail',mesh('box',iron,size=(0.06,0.07,2*JR*math.sin(math.radians(2.5))+0.04)),wallpos(th,JR,y),ry(math.radians(th)+math.pi/2))
for th in (JA0-1.5,JA1+1.5):
    g=at_wall('.','JailWall',th,(JR+4.2)/2,G0)
    put(g,'Stone',mesh('box',cobble_dark,size=(0.3,2.8,1.55)),(0,1.4,0))
    solid(g,(0.3,2.8,1.55),(0,1.4,0))
jg=at_wall('.','JailStuff',292,JR,G0)
put(jg,'Padlock',mesh('box',brass,size=(0.16,0.2,0.08)),(0.0,1.25,-0.06))
put(jg,'Shackle',mesh('tor',brass,i=0.04,o=0.06),(0.0,1.39,-0.06),rx(math.pi/2))
put(jg,'Straw',mesh('sph',straw,r=0.6,seg=10,rings=5),(0.4,0.02,0.9),scale=(1.2,0.25,0.9))
put(jg,'Bucket',mesh('cyl',iron,top=0.17,bot=0.13,h=0.32,seg=10),(-0.55,0.16,1.0))
put(jg,'Stool',mesh('cyl',wood,top=0.18,bot=0.18,h=0.06,seg=8),(-0.2,0.45,0.55))
put(jg,'StoolLeg',mesh('cyl',wood_dark,top=0.03,bot=0.03,h=0.45,seg=5),(-0.2,0.22,0.55))
for x in (-0.5,0.5):
    put(jg,'Chain',mesh('cyl',iron,top=0.015,bot=0.015,h=0.7,seg=4),(x,1.6,1.38))
    put(jg,'Cuff',mesh('tor',iron,i=0.05,o=0.07),(x,1.22,1.36),rx(math.pi/2))
js=group(jg,'JailSign',(0,2.05,-0.08),ry(math.pi))
put(js,'Board',mesh('box',wood,size=(0.8,0.38,0.04)),(0,0,0))
S.node('Text','Label3D',js,transform=xf((0,0,0.03)),pixel_size=0.003,font_size=40,outline_size=0,modulate=col(0.2,0.1,0.05),text='"DO NOT FEED\\nTHE GERALD"')
S.node('Tally','Label3D',jg,transform=xf((0.55,1.9,1.42),ry(math.pi)),pixel_size=0.004,font_size=48,outline_size=0,modulate=col(0.85,0.85,0.95,0.7),text='"|||| |||| |||| ||"')
light(jg,'CellTorch',(0,2.2,1.1),(1,0.6,0.3),0.8,3.5)
gp=at_wall('.','GeraldSpot',292,3.45,G0)
S.node('Gerald',None,gp,f' instance={p_goblin}',transform=xf((0,0.0,0)),script=s_gerald)
S.node('SpeechBubble','Label3D',gp+'/Gerald',transform=xf((0,1.9,0)),billboard=1,modulate=col(1,1,1),outline_size=8,font_size=40,text='"..."')

# lift runes: E on the glowing circle floats you up / down
rune_mat=mat(S,'Mat_rune',col(0.4,0.6,1),emission=col(0.35,0.55,1),energy=3.0)
for nm,pos,target,prompt in (('LiftDown',(0,0.6,-0.4),(1.3,TOP+0.3,0.75),'Float to the top'),
                             ('LiftUp',(1.3,TOP,0.75),(0,0.9,-0.4),'Float down')):
    g=group('.',nm,pos)
    put(g,'Ring',mesh('tor',rune_mat,i=0.62,o=0.7,rings=32,seg=4),(0,0.05,0),scale=(1,0.15,1),shadow=False)
    put(g,'Inner',mesh('tor',rune_mat,i=0.32,o=0.36,rings=24,seg=4),(0,0.05,0),scale=(1,0.15,1),shadow=False)
    rz_=S.res('CylinderShape3D',f'Shape_{nm}',radius=0.75,height=2.0)
    S.node('Zone','Area3D',g,transform=xf((0,1,0)),script=s_lift,prompt=f'"{prompt}"',target=f'Vector3({target[0]}, {target[1]}, {target[2]})')
    S.node('CollisionShape3D','CollisionShape3D',g+'/Zone',shape=rz_)

# glowing crystal sconces up the long ramp, a few real lights
for k in range(14):
    A=RAMP2[0]+k*(RAMP2[1]-RAMP2[0])/14+20
    yA=RAMP2[2]+(A-RAMP2[0])*0.027+1.7
    if yA>TOP-0.5: break
    g=at_wall('.','Sconce',A%360,4.12,yA)
    put(g,'Bracket',mesh('box',iron,size=(0.08,0.08,0.3)),(0,0,0.0))
    put(g,'Crystal',mesh('sph',crystal_cyan if k%2 else crystal,r=0.09,h=0.3,seg=6,rings=3),(0,0.12,-0.12),shadow=False)
    if k in (3,7,11):
        light(g,'Glow',(0,0.3,-0.6),(0.5,0.6,1.0),1.4,7.0)

# ---------------------------------------------------------------- top floor --
put('.','TopRug',mesh('cyl',rug,top=1.9,bot=1.9,h=0.02,seg=32),(0,TOP+0.02,-0.2),shadow=False)
put('.','TopRugTrim',mesh('tor',gold,i=1.75,o=1.85,rings=32,seg=4),(0,TOP+0.03,-0.2),scale=(1,0.1,1),shadow=False)
cr2=at_wall('.','TopBottleCrate',112.5,3.55,TOP)
put(cr2,'Box',mesh('box',wood,size=(0.95,0.55,0.6)),(0,0.275,0))
for i in range(4):
    for j in range(3):
        bottle(cr2,(-0.33+i*0.22,0.5,-0.18+j*0.18),None,1.1,'Bottle')
solid(cr2,(0.95,0.55,0.6),(0,0.275,0))
S.node('GrabZone','Area3D',cr2,transform=xf((0,1,-0.3)),script=s_crate)
S.node('CollisionShape3D','CollisionShape3D',cr2+'/GrabZone',shape=crz)
tp=shelf('.','TopShelf',157.5,3.8,TOP,1.2,2.2,0.4,4,'potions')
skull(tp,(0.3,2.22,0))
tl=at_wall('.','TopTelescope',45,3.0,TOP)
put(tl,'Tripod',mesh('cyl',wood_dark,top=0.03,bot=0.12,h=1.2,seg=3),(0,0.6,0))
put(tl,'Tube',mesh('cyl',brass,top=0.06,bot=0.1,h=1.1,seg=10),(0,1.35,0.15),rx(-1.1))
for i in range(8):
    th=242+i*(96/7)
    put('.','TopRailPost',mesh('cyl',wood_dark,top=0.04,bot=0.04,h=0.95,seg=6),wallpos(th,2.62,TOP+0.47))
for i in range(7):
    th=242+(i+0.5)*(96/7)
    put('.','TopRail',mesh('box',wood,size=(0.08,0.06,2*2.62*math.sin(math.radians(96/14))+0.05)),wallpos(th,2.6,TOP+0.95),ry(math.radians(th)+math.pi/2))
light('.','TopLight',(0,TOP+3.4,0),(1,0.75,0.5),1.6,9.0)

# barrels, firewood, mailbox
for i,(x,z) in enumerate([(3.6,5.6),(4.4,5.0),(-3.8,5.4)]):
    g=group('.','Barrel',(x,0,z),ry(random.uniform(0,6)))
    put(g,'Body',mesh('cyl',wood,top=0.36,bot=0.36,h=1.0,seg=14),(0,0.5,0),scale=(1,1,1))
    put(g,'Belly',mesh('sph',wood,r=0.42,h=0.9,seg=14,rings=6),(0,0.5,0))
    for y in (0.15,0.85): put(g,'Hoop',mesh('tor',iron,i=0.37,o=0.41,rings=16,seg=4),(0,y,0))
    put(g,'Lid',mesh('cyl',wood_dark,top=0.35,bot=0.35,h=0.03,seg=14),(0,0.99,0))
    solid(g,(0.8,1.0,0.8),(0,0.5,0))
fw=group('.','Firewood',(-4.6,0,4.0),ry(0.6))
for row in range(3):
    for k in range(4-row):
        put(fw,'Log',mesh('cyl',wood_dark,top=0.11,bot=0.11,h=1.1,seg=7),(-0.33+k*0.22+row*0.11,0.11+row*0.19,0),rx(math.pi/2))
solid(fw,(1.0,0.7,1.1),(0,0.35,0))
mb=group('.','Mailbox',(2.0,0,8.8),ry(0.2))
put(mb,'Post',mesh('box',wood_dark,size=(0.1,1.1,0.1)),(0,0.55,0))
put(mb,'Box',mesh('cyl',cloth,top=0.16,bot=0.16,h=0.5,seg=12),(0,1.2,0),rx(math.pi/2))
put(mb,'Flag',mesh('box',rug,size=(0.02,0.18,0.12)),(0.17,1.32,0.05))
S.node('Text','Label3D',mb,transform=xf((0.17,1.2,0),ry(math.pi/2)),pixel_size=0.003,font_size=32,outline_size=0,modulate=col(1,0.85,0.4),text='"WIZ"')
# flicker list for the builder
S.nodes[0]=S.nodes[0].replace('[node name="WizardTower" type="Node3D"]','[node name="WizardTower" type="Node3D" node_paths=PackedStringArray("flicker_lights")]')
S.nodes[0]+=f'\nflicker_lights = [NodePath("{fire_light}"), NodePath("{chan_light}"), NodePath("{ball_light}")]'
S.write(os.path.join(HERE,'..','..','scenes','world','wizard_tower','wizard_tower.tscn'))
print(len(S.nodes),'nodes',len(S.sub),'subresources')
