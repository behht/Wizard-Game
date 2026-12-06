"""Generates scenes/world/test_map.tscn. Run: python3 map.py"""
import sys, math, os
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from tscn import *
sh_cobble=None
S=Scene()
E=S.ext_res
s_map=E('Script','res://scenes/world/test_map.gd','1_map')
p_player=E('PackedScene','res://scenes/player/player.tscn','2_player')
p_goblin=E('PackedScene','res://scenes/enemies/goblin.tscn','3_goblin')
p_hud=E('PackedScene','res://scenes/ui/hud.tscn','4_hud')
s_gate=E('Script','res://scenes/world/boss_gate.gd','6_gate')
s_terrain=E('Script','res://scenes/world/terrain/terrain.gd','7_terrain')
sh_sky=E('Shader','res://shaders/night_sky.gdshader','8_sky')
s_moonw=E('Script','res://scenes/world/secrets/moon_watcher.gd','9_moonwatch')
s_altar=E('Script','res://scenes/world/secrets/altar_blessing.gd','10_altar')
p_tower=E('PackedScene','res://scenes/world/wizard_tower/wizard_tower.tscn','11_tower')
sh_cobble=E('Shader','res://shaders/cobblestone.gdshader','12_cobble')

skymat=S.res('ShaderMaterial','Sky_mat',shader=sh_sky)
sky=S.res('Sky','Sky_main',sky_material=skymat,process_mode=2,radiance_size=0)
env=S.res('Environment','Env_main',
  background_mode=2, sky=sky,
  ambient_light_source=2, ambient_light_color=col(0.35,0.4,0.85), ambient_light_energy=0.55,
  reflected_light_source=1,
  tonemap_mode=2, tonemap_exposure=1.05,
  glow_enabled='true', glow_intensity=0.9, glow_bloom=0.06, glow_hdr_threshold=0.9,
  fog_enabled='true', fog_light_color=col(0.12,0.13,0.38), fog_density=0.009, fog_aerial_perspective=0.55, fog_sky_affect=0.0,
  adjustment_enabled='true', adjustment_saturation=1.15)
# the old flat grey boxes get the same stone as the wizard tower
stone=S.res('ShaderMaterial','Mat_stone',shader=sh_cobble,**{'shader_parameter/stones_per_meter':1.6,'shader_parameter/seam_glow_amount':0.25})
dstone=S.res('ShaderMaterial','Mat_dark_stone',shader=sh_cobble,**{'shader_parameter/stone_light':col(0.3,0.28,0.4),'shader_parameter/stone_dark':col(0.14,0.13,0.22),'shader_parameter/seam_glow_amount':0.4,'shader_parameter/stones_per_meter':1.3})
iron=mat(S,'Mat_iron',col(0.12,0.1,0.12),0.6,metallic=0.6)
window=mat(S,'Mat_window',col(1,0.75,0.3),emission=col(1,0.65,0.2),energy=3.0)
candle=mat(S,'Mat_candle',col(1,0.85,0.5),emission=col(1,0.7,0.3),energy=4.0)
hat=mat(S,'Mat_gerald_hat',col(0.2,0.1,0.42))

S.node('TestMap','Node3D',None,script=s_map)
S.node('WorldEnvironment','WorldEnvironment','.',environment=env)
S.node('Moon','DirectionalLight3D','.',transform='Transform3D(-0.9417, -0.1515, 0.3003, 0, 0.8928, 0.4504, -0.3363, 0.4242, -0.8408, 0, 20, 0)',
  light_color=col(0.68,0.76,1),light_energy=1.15,shadow_enabled='true',directional_shadow_max_distance=45.0)
S.node('Terrain','Node3D','.',script=s_terrain,
  keep_clear='Array[Vector3]([Vector3(-14, -14, 3.8), Vector3(12, -8, 1.8), Vector3(60.0, -52.0, 6.5), Vector3(53.69, -44.90, 2.8)])',
  gnarled_trees='Array[Vector3]([Vector3(-6, 6, 0.9), Vector3(-22, -24, 1.15), Vector3(31, -12, 1.0), Vector3(28, 6, 0.85), Vector3(-28, 22, 1.25), Vector3(6, 24, 0.95), Vector3(-30, -8, 1.05), Vector3(10, -26, 1.0), Vector3(48, -60, 1.3), Vector3(70, -46, 1.1)])')

def csg(name,parent,typ,pos,rot=None,collide=True,**props):
    if collide: props={'use_collision':'true',**props}
    S.node(name,typ,parent,transform=xf(pos,rot),**props)
V=lambda x,y,z: f'Vector3({x}, {y}, {z})'
S.node('Walls','Node3D','.')
# the east wall has a gap where the road down from the wizard tower comes in
for n,p,sz in [('WallNorthL',(-22,2,-39),V(36,4,2)),('WallNorthR',(22,2,-39),V(36,4,2)),('WallSouth',(0,2,39),V(80,4,2)),('WallEastA',(39,2,-34.5),V(2,4,11)),('WallEastB',(39,2,8.5),V(2,4,63)),('WallWest',(-39,2,0),V(2,4,80))]:
    csg(n,'Walls','CSGBox3D',p,size=sz,material=dstone)
# tower
csg('RuinedTower','.','CSGCylinder3D',(-14,4.5,-14),radius=3.5,height=9.0,sides=10,material=stone)
csg('Hollow','RuinedTower','CSGCylinder3D',(0,0,0),collide=False,operation=2,radius=2.8,height=10.0,sides=10)
csg('Doorway','RuinedTower','CSGBox3D',(0,-3,3.2),collide=False,operation=2,size=V(2,3.5,2))
csg('BrokenTop','RuinedTower','CSGBox3D',(3,5.5,0),rz(0.4),collide=False,operation=2,size=V(9,4,9))
S.mesh('TowerWindow','.',S.res('BoxMesh','M_window',material=window,size=V(0.6,1.0,0.2)),(-16.6,4.6,-11.9),ry(-0.75))
S.node('TowerTorch','OmniLight3D','.',transform=xf((-14,3,-10)),light_color=col(1,0.6,0.25),light_energy=1.8,omni_range=9.0)
S.node('WindowGlow','OmniLight3D','.',transform=xf((-17.2,4.6,-11.2)),light_color=col(1,0.65,0.25),light_energy=1.0,omni_range=5.0)
# stone circle
S.node('StoneCircle','Node3D','.',transform=xf((12,0,-8)))
for n,p,r,sz in [('Pillar1',(0,2,-5),None,V(1.2,4,1.2)),('Pillar2',(4.75,2,-1.55),None,V(1.2,4,1.2)),('Pillar3',(2.9,1.8,4.05),rz(0.3),V(1.2,4,1.2)),('Pillar4',(-2.9,2,4.05),None,V(1.2,4,1.2)),('FallenPillar',(-4.75,0.6,-1.55),None,V(1.2,1.2,4))]:
    csg(n,'StoneCircle','CSGBox3D',p,r,size=sz,material=stone)
csg('Altar','StoneCircle','CSGBox3D',(0,0.5,0),size=V(2.5,1,1.5),material=dstone)
S.node('AltarGlow','OmniLight3D','StoneCircle',transform=xf((0,1.6,0)),light_color=col(0.5,1,0.6),light_energy=1.3,omni_range=6.0)
ash=S.res('BoxShape3D','Shape_altar',size=V(2.4,1.2,1.4))
S.node('AltarBlessing','Area3D','StoneCircle',transform=xf((0,1.6,0)),collision_layer=0,collision_mask=2,script=s_altar)
S.node('CollisionShape3D','CollisionShape3D','StoneCircle/AltarBlessing',shape=ash)
# graveyard
S.node('Graveyard','Node3D','.',transform=xf((16,0,14)))
for n,p,r in [('Tomb1',(0,0.6,0),None),('Tomb2',(2,0.55,0.3),rz(0.3)),('Tomb3',(4,0.6,0),None),('Tomb4',(1,0.6,3),None),('Tomb5',(3,0.55,3),rx(0.3))]:
    csg(n,'Graveyard','CSGBox3D',p,r,size=V(0.8,1.2,0.25),material=stone)
S.node('Epitaph','Label3D','Graveyard',transform=xf((4,0.75,0.14)),pixel_size=0.003,modulate=col(0.75,0.75,0.85),outline_size=0,font_size=32,text='"RIP KEVIN\\nhe tried"')
cm=S.res('CylinderMesh','M_candle',material=candle,top_radius=0.04,bottom_radius=0.05,height=0.18,radial_segments=6,rings=1)
for i,p in enumerate([(0.5,0.09,-0.4),(2.6,0.09,-0.2),(1.6,0.09,2.4)]):
    S.mesh(f'Candle{i}','Graveyard',cm,p)
S.node('CandleGlow','OmniLight3D','Graveyard',transform=xf((1.8,0.6,0.8)),light_color=col(1,0.7,0.3),light_energy=1.2,omni_range=5.0)
# boss arch
S.node('BossArch','Node3D','.',transform=xf((0,0,-39)))
csg('PillarL','BossArch','CSGBox3D',(-4,3.5,0),size=V(1.5,7,2.5),material=dstone)
csg('PillarR','BossArch','CSGBox3D',(4,3.5,0),size=V(1.5,7,2.5),material=dstone)
csg('Top','BossArch','CSGBox3D',(0,7.75,0),size=V(9.5,1.5,2.5),material=dstone)
S.node('BossGate','Node3D','BossArch',script=s_gate,required_flag='&"boss_swamp_king_defeated"')
csg('Bars','BossArch/BossGate','CSGBox3D',(0,3.5,0),size=V(6.5,7,0.4),material=iron)
S.node('Sign','Label3D','BossArch/BossGate',transform=xf((0,3.8,0.3)),modulate=col(1,0.3,0.2),outline_modulate=col(0,0,0),text='"SEALED\\nbeat the Swamp King first\\n(he isn\'t real yet lol)"',font_size=64)
S.node('GateGlow','OmniLight3D','BossArch',transform=xf((0,6,2.5)),light_color=col(1,0.2,0.15),light_energy=1.5,omni_range=7.0)
# ambient sparkles
grad=S.res('Gradient','Fade_gradient',offsets='PackedFloat32Array(0, 0.2, 0.8, 1)',colors='PackedColorArray(1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0)')
gtex=S.res('GradientTexture1D','Fade_texture',gradient=grad)
def motes(name,color,amount,size,box_h,y):
    ppm=S.res('ParticleProcessMaterial',f'{name}_process',emission_shape=3,emission_box_extents=V(36,box_h,36),direction=V(0,1,0),spread=180.0,
        initial_velocity_min=0.05,initial_velocity_max=0.3,gravity=V(0,0.04,0),color_ramp=gtex,scale_min=0.6,scale_max=1.3)
    m=S.res('StandardMaterial3D',f'{name}_mat',transparency=1,blend_mode=1,shading_mode=0,vertex_color_use_as_albedo='true',albedo_color=color,billboard_mode=3)
    q=S.res('QuadMesh',f'{name}_quad',material=m,size=f'Vector2({size}, {size})')
    S.node(name,'GPUParticles3D','.',transform=xf((0,y,0)),amount=amount,lifetime=7.0,preprocess=7.0,visibility_aabb='AABB(-40, -5, -40, 80, 14, 80)',process_material=ppm,draw_pass_1=q)
motes('MagicSparkles',col(1.6,0.8,2.6),260,0.05,1.8,1.6)
motes('Fireflies',col(2.4,1.8,0.6),110,0.07,1.2,1.0)
# player, goblins, spawns
S.node('WizardTower',None,'.',f' instance={p_tower}',transform=xf((60.0,18.0,-52.0),ry(-0.7266)))
S.node('Player',None,'.',f' instance={p_player}',transform=xf((54.69,19.0,-46.02)),start_yaw_degrees=-41.6)
S.node('Goblins','Node3D','.')
for i,p in enumerate([(6,1,-4),(-6,1,-8),(14,1,6),(-12,1,-2)]):
    S.node(f'Goblin{i+1}',None,'Goblins',f' instance={p_goblin}',transform=xf(p))
S.node('ShroomGoblin',None,'Goblins',f' instance={p_goblin}',transform=xf((-18,1,10)),variant='&"shroom"')
S.node('FrostGoblin',None,'Goblins',f' instance={p_goblin}',transform=xf((8,1,22)),variant='&"frost"')
S.node('GoblinSpawns','Node3D','.')
for i,p in enumerate([(-28,1,-28),(33,1,-6),(30,1,28),(-30,1,2),(-14,1,-9),(4,1,30)]):
    S.node(f'Spawn{i+1}','Marker3D','GoblinSpawns',transform=xf(p))
# secrets
S.node('Secrets','Node3D','.')
S.node('MoonWatcher','Node','Secrets',' node_paths=PackedStringArray("moon", "world_environment")',script=s_moonw,moon='NodePath("../../Moon")',world_environment='NodePath("../../WorldEnvironment")')
S.node('HUD',None,'.',f' instance={p_hud}')
S.write(os.path.join(HERE,'..','..','scenes','world','test_map.tscn'))
