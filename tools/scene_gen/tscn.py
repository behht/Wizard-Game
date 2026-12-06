import math
def rx(a):
    c,s=math.cos(a),math.sin(a); return [[1,0,0],[0,c,-s],[0,s,c]]
def ry(a):
    c,s=math.cos(a),math.sin(a); return [[c,0,s],[0,1,0],[-s,0,c]]
def rz(a):
    c,s=math.cos(a),math.sin(a); return [[c,-s,0],[s,c,0],[0,0,1]]
def mul(A,B): return [[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
I=[[1,0,0],[0,1,0],[0,0,1]]
def xf(pos=(0,0,0), rot=None, scale=(1,1,1)):
    R = rot if rot else I
    S=[[scale[0],0,0],[0,scale[1],0],[0,0,scale[2]]]
    M=mul(R,S)
    f=lambda v: ('%.4f'%v).rstrip('0').rstrip('.') if abs(v)>1e-6 else '0'
    vals=[M[i][j] for i in range(3) for j in range(3)]+list(pos)
    return 'Transform3D(' + ', '.join(f(v) for v in vals) + ')'
def col(r,g,b,a=1): return f'Color({r}, {g}, {b}, {a})'
class Scene:
    def __init__(s): s.ext=[]; s.sub=[]; s.nodes=[]
    def ext_res(s, typ, path, id): s.ext.append(f'[ext_resource type="{typ}" path="{path}" id="{id}"]'); return f'ExtResource("{id}")'
    def res(s, typ, id, **props):
        lines=[f'[sub_resource type="{typ}" id="{id}"]']+[f'{k} = {v}' for k,v in props.items()]
        s.sub.append('\n'.join(lines)); return f'SubResource("{id}")'
    def node(s, name, typ=None, parent=None, extra='', **props):
        h=f'[node name="{name}"'+(f' type="{typ}"' if typ else '')+(f' parent="{parent}"' if parent is not None else '')+extra+']'
        s.nodes.append('\n'.join([h]+[f'{k} = {v}' for k,v in props.items()]))
    def mesh(s, name, parent, mesh, pos=(0,0,0), rot=None, scale=(1,1,1), **props):
        s.node(name,'MeshInstance3D',parent,transform=xf(pos,rot,scale),mesh=mesh,**props)
    def write(s, path):
        out='[gd_scene format=3]\n\n'+'\n'.join(s.ext)+('\n\n' if s.ext else '')+'\n\n'.join(s.sub)+'\n\n'+'\n\n'.join(s.nodes)+'\n'
        open(path,'w').write(out)
def mat(sc, id, color, rough=0.9, emission=None, energy=1.0, rim=False, metallic=None):
    p={'albedo_color':color,'roughness':rough}
    if metallic is not None: p['metallic']=metallic
    if rim: p.update({'rim_enabled':'true','rim':0.35,'rim_tint':0.6})
    if emission: p.update({'emission_enabled':'true','emission':emission,'emission_energy_multiplier':energy})
    return sc.res('StandardMaterial3D', id, **p)
