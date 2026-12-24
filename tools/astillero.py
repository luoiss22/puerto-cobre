"""Blender en segundo plano, en metros. Proa +X, babor +Y, flotación Z=0.
blender -b -t 4 --factory-startup -P tools/astillero.py -- <directorio temporal>
godot --headless --script tools/hornear_flota.gd -- <mismo directorio>
"""
import math as m
from pathlib import Path
from struct import pack
import sys
import bpy
from mathutils import Vector

dest = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
vertices, faces, colors = [], [], []
IV, W, INK, GL, SEA = 'e8debf','faf6e9','122c40','255369','368797'
WOOD, TEAK, AMBER, RED = '76422b','bb8153','e3ac54','ba4630'


def face(points, color):
    i = len(vertices)
    vertices.extend(points)
    faces.append(list(range(i, len(vertices))))
    colors.append(color)


def export(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    pal = list(dict.fromkeys(colors))
    for color in pal:
        mat = bpy.data.materials.get(color) or bpy.data.materials.new(color)
        mat.diffuse_color = [pow(v/255, 2.2) for v in bytes.fromhex(color)] + [1]
        mesh.materials.append(mat)
    for p, col in zip(mesh.polygons, colors):
        p.material_index = pal.index(col)
    mesh.calc_loop_triangles()
    with (dest / (name + '.flota')).open('wb') as f:
        for t in mesh.loop_triangles:
            # Godot usa Y vertical y frente horario.
            f.write(bytes.fromhex(pal[t.material_index]))
            for i in reversed(t.vertices):
                x, y, z = mesh.vertices[i].co
                f.write(pack('<3f', x, z, -y))
    print(name, len(mesh.loop_triangles))
    vertices.clear()
    colors.clear()
    faces.clear()


def loft(rings, paints, cap=None, planks=False):
    face(rings[0][::-1], paints[0])
    for a,b,col in zip(rings,rings[1:],paints):
        for i in range(len(a)):
            face([a[i-1],a[i],b[i],b[i-1]], col)
    if planks:
        # El arrufo no es plano. Cerrar cada sección por separado evita que
        # una diagonal larga de popa a proa entierre la escotilla central.
        p = rings[-1]
        for i in range(len(p)//2-1):
            face([p[i], p[i+1], p[-i-2], p[-i-1]],cap)
    else:
        face(rings[-1], cap or paints[-1])


def outline(x,y,l,w,r,n=3):
    r = min(r,l*.499,w*.499)
    return [(x+i*(l/2-r)+r*m.cos(t), y+j*(w/2-r)+r*m.sin(t))
            for k,(i,j) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1)))
            for t in [(k+h/n)*m.pi/2 for h in range(n+1)]]


def slab(x,y,z,l,w,h,c,r=.02,top=None,shift=0,shrink=1):
    pts = outline(0,0,l,w,r,1 if r<.12 else 3)
    loft([[(x+u,y+v,z) for u,v in pts],
          [(x+u*shrink+shift,y+v*shrink,z+h) for u,v in pts]], [c],top)


def spar(a,b,r,c,n=5,tip=1):
    d = (Vector(b)-Vector(a)).normalized()
    u = d.orthogonal().normalized()*r
    v = d.cross(u)
    ring = [u*m.cos(m.tau*i/n)+v*m.sin(m.tau*i/n) for i in range(n)]
    loft([[Vector(a)+q for q in ring],[Vector(b)+q*tip for q in ring]],[c])


def hull(profile,levels,paints,deck):
    # Secciones de popa a proa. La última coordenada da el arrufo de la cubierta.
    plan = [(x,-w,d) for x,w,d in profile]+list(reversed(profile))
    rings = [[(x*l,y*b,z+d*rise) for x,y,d in plan] for z,l,b,rise in levels]
    loft(rings,paints,deck,planks=True)
    return rings[-1]


def canvas(x,end,z,h,tint,reverse=False):
    # Paños con curvatura y franjas en la baluma.
    def pt(u,v):
        w = (1-v)*u
        return (x+(end-x)*w, (.65*m.sin(u*m.pi)+.32*u)*(1-v), z+h*v+.25*w)
    for j,(v,t) in enumerate(zip([0,.13,.19,.62,.68],[.13,.19,.62,.68,1])):
        for i in range(4):
            a,b = i/4,(i+1)/4
            pts = [pt(a,v),pt(b,v),pt(b,t)]
            if t<1:
                pts.append(pt(a,t))
            color = tint if (j in (0,3)) != reverse else W
            face(pts,color)
            face(pts[::-1],color)


def velero(i):
    color = [SEA,RED,'27548a','39685d'][i]
    hull([(-3.75,.83,.12),(-3.45,1.16,.08),(-2.3,1.4,.03),(-.4,1.51,0),
          (1,1.4,.07),(2.5,.98,.21),(3.6,.33,.37),(4,.028,.44)],
         [(-.65,.83,.45,0),(.09,.93,.85,.12),(.18,.95,.90,.14),(.78,1,1,1),(.91,1,1,1)],
         [INK,W,color if i!=2 else IV,INK],TEAK)
    slab(.08,0,.90,3.65,2.15,.38,IV,.58,shift=-.15,shrink=.90)
    slab(-.07,0,1.28,3.25,1.91,.48,GL,.46,shift=-.21,shrink=.78)
    slab(-.28,0,1.76,2.76,1.65,.14,W,.46)
    slab(-2.66,0,.9,1.55,1.65,.15,WOOD,.23)
    for s in (-1,1):
        slab(-2.64,s*.82,.93,1.62,.47,.37,IV,.14)
        for x in (-1.2,.0,.87):
            spar((x,s*.99,1.23),(x-.17,s*.72,1.78),.045,IV)
        for a,b in zip([(-3.45,1.1,1.51),(-.6,1.42,1.46),(2.42,.91,1.63)],
                       [(-.6,1.42,1.46),(2.42,.91,1.63),(3.94,0,1.82)]):
            p = (a[0],s*a[1],a[2])
            spar(p,(b[0],s*b[1],b[2]),.023,W,4)
            spar(p,(p[0],p[1],p[2]-.64),.027,W,4)
    if i == 3:
        slab(-2.51,0,2.26,2.05,2.1,.14,color,.25)
        for s in (-1,1):
            spar((-3,s*.91,1.28),(-2.77,s*.91,2.28),.048,INK)
        spar((-.5,0,1.87),(-.72,0,3.3),.055,W)
        return
    h = [10.2,8.6,9.48][i]
    spar((.56,0,1.7),(.56,0,h),.082,IV,7,.55)
    spar((.56,0,2.34),(-3.24,.27,2.53),.065,WOOD)
    spar((.56,0,h-.3),(3.88,0,1.3),.018,INK,4)
    spar((.56,0,h-.22),(-3.6,0,1.05),.018,INK,4)
    if i != 2:
        canvas(.51,-3.16,2.36,h-2.75,color,i==1)
        canvas(.72,3.42,1.97,h-3.18,color)
    else:
        spar((.56,0,2.46),(-3.21,.27,2.67),.158,color,6)
    flag = [(.55,0,h),(-.62,.15,h-.19),(.55,0,h-.39)]
    face(flag,RED)
    face(flag[::-1],RED)


for idx in range(4):
    velero(idx)
    export(['brisa','coral','fondeo','bahia'][idx])


def rails(plan, height, metal, hand, step):
    for a,b in zip(plan,plan[1:]+plan[:1]):
        a,b = Vector(a), Vector(b)
        up = Vector((0,0,height))
        spar(a+up,b+up,.054,hand)
        spar(a+up*.54,b+up*.54,.024,metal,4)
        count = max(1,m.ceil((a-b).length/step))
        for j in range(count):
            p = a.lerp(b,j/count)
            spar(p,p+up,.036,metal,4)


def reina():
    plan = hull([(-30,3.25,.05),(-29.65,4.65,.03),(-28.3,5.97,0),(-26,6.6,0),
                 (-22,6.78,0),(12,6.78,0),(17,6.64,.18),(20,6.22,.43),
                 (23,5.35,.75),(26,3.91,1),(29,1.87,1.21),(31,.04,1.4)],
                [(-1.45,.93,.80,0),(.35,.965,.92,0),(.53,.97,.94,0),
                 (4.37,.995,.994,.84),(4.56,.996,.996,.91),(5.2,1,1,1)],
                ['8b3830',IV,INK,AMBER,W],TEAK)
    rails(plan,.94,IV,W,2.15)
    for s in [-1,1]:
        for j in range(-10,8):
            x = j*2.03
            spar((x,s*6.49,2.83),(x,s*6.81,2.83),.31,IV,9)
            spar((x,s*6.81,2.83),(x,s*6.84,2.83),.226,GL,9)
    # Salones acristalados con aleros, balcones y puente volado sobre la proa.
    for i,(x,l,w) in enumerate([(1.6,42.2,11.64),(2.7,39.6,11.04),
                                (2.85,34.6,10.44),(3.55,30.3,9.98)]):
        z = 5.2+i*2.45
        slab(x,0,z,l,w,.54,IV,3.45)
        slab(x,0,z+.54,l-.15,w-.15,1.52,GL,3.42)
        slab(x,0,z+2.06,l+.65,w+.78,.39,W,3.67,TEAK)
        for s in [-1,1]:
            for j in range(m.ceil((l-7)/2.17)):
                u = x-l/2+3.55+j*2.17
                slab(u,s*(w/2-.05),z+.45,.125,.24,1.68,W)
            if i:
                y = s*(w/2+.53)
                spar((x-l/2+3,y,z+.87),(x+l/2-3,y,z+.87),.052,IV)
                for j in range(int((l-6)/2)+1):
                    u = x-l/2+3+j*2
                    spar((u,y,z-.06),(u,y,z+.87),.03,IV,4)
    for s in [-1,1]:
        for x in (-14,-8.7,-3.4,1.9,7.2,12.5):
            y=s*6.25
            slab(x,y,5.55,4.6,1.47,.65,'de5221',.7,shrink=1.04)
            slab(x,y,6.2,4.42,1.4,.5,'eb7025',.65,IV,shrink=.78)
            for u in [-1.25,0,1.25]:
                slab(x+u,s*6.91,6.23,.92,.08,.29,INK)
            for u in [-1.78,1.78]:
                spar((x+u,s*5.78,7.49),(x+u,y,6.38),.078,IV)
    # Puente y mirador de proa.
    slab(15,0,12.88,6.6,11.66,1.8,INK,2.6,shift=.47,shrink=1.07)
    slab(15.5,0,14.68,7.48,12.73,.36,W,2.72,IV)
    for y in range(-3,4):
        spar((18.33,y,12.89),(19.055,y*1.06,14.69),.065,IV)
    slab(2,0,14.98,16.6,6.5,.56,IV,2.14)
    # Chimenea de tiro inclinado, dos escapes, mástil de señales y radomos.
    slab(-3.6,0,15.54,6.8,4.48,3.51,RED,2.1,shift=-1.83,shrink=.83)
    slab(-5.43,0,19.05,5.95,4,.9,INK,1.96,shift=-.31)
    for s in [-1,1]:
        spar((-5.7,s*.91,19.83),(-5.98,s*.91,20.58),.65,INK,12)
        x,y = 8.3,s*2.26
        spar((x,y,15.41),(x,y,16.36),.58,GL,10)
        loft([[(x+r*m.cos(t*m.tau/12),y+r*m.sin(t*m.tau/12),z) for t in range(12)]
              for r,z in [(.7,16.3),(1.1,16.78),(1.11,17.4),(.82,17.97),(.41,18.21)]],[W]*4)
    spar((3,0,15.5),(2,0,22.41),.38,IV,9,.24)
    for z,w in [(18,6.8),(20.13,4.2),(21.85,2.4)]:
        slab(3-(z-15.5)/7,0,z,.43,w,.24,W)
    slab(-24.5,0,5.2,7.91,8.6,.47,IV,2.92)
    slab(-24.5,0,5.67,7.12,7.9,.06,'2396a1',2.62,'35b9c6')
    for s in [-1,1]:
        for j in range(5):
            slab(-26.62+j*1.3,s*4.98,5.2,.83,1.54,.32,W,.2,SEA)
    # Cabrestantes y terrazas escalonadas.
    for s in [-1,1]:
        spar((24,s*1.71,5.75),(24,s*1.71,6.65),.63,INK,10)
        spar((24,s*1.71,6.65),(24,s*1.71,6.83),.74,AMBER,10)
    rails([(u,v,15) for u,v in outline(3.55,0,30.27,10.27,3.5)],.8,W,IV,2)


reina()
export('reina')


def panga(color):
    hull([(-2.45,.7,.01),(-2.29,.91,0),(.4,1.04,.04),(1.36,.83,.16),
          (2.13,.41,.26),(2.5,.05,.3)],
         [(-.38,.87,.52,0),(.15,.94,.89,.32),(.47,1,1,1),(.6,1,1,1)],
         [INK,color,IV],TEAK)
    slab(-.55,0,.61,3.35,1.54,.06,WOOD,.3)
    for x in (-1.59,-.35):
        slab(x,0,.66,.55,1.48,.28,IV,.13)
        slab(x-.23,0,.91,.12,1.43,.31,color)
    slab(.74,0,.68,.56,1.59,.36,IV,.2)
    slab(.74,0,1.04,.34,1.58,.48,GL,.14,shift=-.27,shrink=.82)
    slab(-2.54,0,.24,.52,.6,.67,INK,.21)
    if color == SEA:
        for x in (-1.76,.48):
            for s in (-1,1):
                spar((x,s*.76,.66),(x+.26,s*.76,2.08),.035,IV,4)
        slab(-.43,0,2.08,2.77,1.84,.09,SEA,.23)


panga(SEA)
export('toldo')
panga(RED)
export('panga')


def square_sail(x,z,width,h,angle):
    def cloth(u,v):
        edge = 1-u*u
        return (x+.16+u*angle*(1-v*.25)+edge*(.43*v+1.14*m.sin(v*m.pi)),
                u*width*(1-.21*v), z-h*v+.48*v*edge-.11*edge)
    spar((x-angle,-width-.47,z),(x+angle,width+.47,z),.117,WOOD,7)
    for j,(t,b) in enumerate(zip((0,.14,.48,.81,.92),(.14,.48,.81,.92,1))):
        for k in range(-5,5):
            a,c = k/5,(k+1)/5
            panel = [cloth(a,t),cloth(c,t),cloth(c,b),cloth(a,b)]
            tint = ['f9e4bc','edd4a7'][k%2]
            if j == 4:
                tint = RED
            face(panel,tint)
            face(panel[::-1],tint)
    for s in [-1,1]:
        spar((x,0,z+1.42),cloth(s,0),.029,INK,4)
        spar(cloth(s,1),(x-1.16,s*3,3.91),.024,WOOD,4)


def galeon():
    deep = '41272a'
    amber = 'd49541'
    deck = hull([(-12,2.3,1.12),(-11.27,3.25,.89),(-9,3.82,.51),(-6.4,4.17,.08),
                 (-4,4.34,0),(1.2,4.39,0),(5.5,4.11,.14),(8.1,3.51,.44),
                 (10.45,2.25,.88),(11.8,.86,1.36),(12.34,.05,1.61)],
                [(-1.5,.82,.5,0),(.22,.94,.84,.1),(.45,.95,.91,.16),
                 (1.87,.99,1,.46),(2.11,1,1,.55),(3.01,1,1,.92),
                 (3.22,1,1,1),(3.74,1,.985,1),(3.92,1,1,1)],
                [deep,amber,WOOD,amber,INK,amber,WOOD,amber],TEAK)
    rails(deck,.85,deep,amber,1.49)
    # Galería de popa y linternas. Troneras empotradas en las cintas oscuras.
    slab(-8.64,0,3.93,6.33,6.94,1.03,WOOD,1.43,shift=-.36,shrink=.96)
    slab(-9,0,4.96,6.27,6.8,.25,amber,1.25)
    slab(-9,0,5.21,6.23,6.57,1.36,GL,1.36,shift=-.26)
    slab(-9.3,0,6.57,6.92,7.03,.28,deep,1.45,TEAK)
    rails([(a,b,6.85) for a,b in outline(-9.3,0,6.81,6.93,1.4)],.91,WOOD,amber,1)
    for j in range(-3,4):
        spar((-12.18,j*.59,5.17),(-12.44,j*.59,6.62),.085,amber)
    for s in [-1,1]:
        for x in (-10.81,-10,-9.19,-8.38,-7.57):
            spar((x,s*3.33,5.19),(x-.26,s*3.33,6.64),.081,amber)
        for x,y in [(-6.12,4.25),(-4.19,4.37),(-2.25,4.4),(-.3,4.42),
                    (1.64,4.39),(3.58,4.31),(5.54,4.15),(7.47,3.74)]:
            z = 2.53+max(0,abs(x)-4)*.084
            spar((x,s*(y-.26),z),(x,s*(y+.05),z),.39,amber,10)
            spar((x,s*(y+.05),z),(x,s*(y+.12),z),.295,deep,10)
        spar((-12,s*2.38,6.83),(-12,s*2.38,8.02),.093,WOOD)
        spar((-12,s*2.38,8),(-12,s*2.38,8.62),.27,'ffcf68',6)
        spar((-12,s*2.38,8.62),(-12,s*2.38,8.95),.34,INK,6,.09)
    # Escotilla de carga, gradas al alcázar y rueda del timón.
    slab(2.21,0,3.84,3.45,2.68,.39,WOOD,.18,deep)
    for j in range(9):
        slab(.79+j*.354,0,4.23,.09,2.58,.061,TEAK)
    for j in range(6):
        slab(2.21,-1.18+j*.47,4.23,3.28,.076,.047,TEAK)
    for j in range(10):
        slab(-3.31-j*.29,0,3.83+j*.29,.36,1.61,.25,WOOD,.036,TEAK)
    for s in [-1,1]:
        spar((-3.31,s*.84,5.03),(-5.92,s*.84,7.64),.06,amber)
        for j in (0,3,6,9):
            x,z = -3.31-j*.29,4.08+j*.29
            spar((x,s*.84,z-.12),(x,s*.84,z+.95),.048,deep)
        for j in range(3):
            x,y = -2.75+j*.96,s*2.32
            spar((x,y,3.88),(x,y,4.92),.398,WOOD,10)
            for z in (4.13,4.71):
                spar((x,y,z),(x,y,z+.092),.416,deep,10)
    spar((-9.53,0,6.82),(-9.53,0,7.96),.153,deep)
    for k in range(12):
        p = m.tau*k/12
        def rim(t,r):
            return (-9.41,r*m.sin(t),7.9+r*m.cos(t))
        spar(rim(p,0),rim(p,.96),.048,WOOD)
        spar(rim(p,.74),rim(p+m.pi/6,.74),.079,amber)
    # Bauprés y jarcia.
    spar((7.3,0,4.19),(15.11,0,7.22),.23,WOOD,8,.4)
    spar((15.11,0,7.22),(6.42,0,17.6),.047,deep)
    for x,height,w,yard in [(6.42,18,4.26,1.45),(-.88,22.42,5.85,2.55),(-8.14,16.68,3.38,1.26)]:
        spar((x,0,3.91),(x,0,height),.29,WOOD,9,.38)
        lower = height-7.18 if x>-7 else height-3.61
        for s in [-1,1]:
            for n in (-1,0,1):
                spar((x+n,s*3.26,3.91),(x,s*.11,lower+.53),.034,deep,4)
            for j in range(1,11):
                t=j/12
                p = (s*(3.26-3.15*t),3.91+(lower-3.38)*t)
                spar((x-1+t,*p),(x+1-t,*p),.022,WOOD,4)
        spar((x,0,lower+.36),(x,0,lower+1.17),.49,deep,9,1.78)
        spar((x,0,lower+1.17),(x,0,lower+1.31),.94,amber,9)
        square_sail(x,lower,w,lower-(8.4 if x < -7 else 6.31),yard)
        if x>-7:
            square_sail(x,height-1.74,w*.74,3.86,yard*.74)
        pennant = [(x,0,height),(x-2,.36,height-.06),(x-3.27,.04,height-.36),
                   (x-2.01,.21,height-.86),(x,0,height-.87)]
        face(pennant,RED)
        face(pennant[::-1],RED)
    spar((-8.14,0,16.66),(-.88,0,22.24),.038,INK)
    spar((-.88,0,22.24),(6.42,0,17.95),.038,INK)


galeon()
export('galeon')
# Disposición de trabajo exclusiva del .blend. El origen de cada malla queda en el agua.
for name, x, y in [('reina',0,15),('galeon',-16,-5),('brisa',6,-2),('coral',17,-2),
                   ('fondeo',6,-10),('bahia',17,-10),('panga',24,-2),('toldo',24,-10)]:
    bpy.data.objects[name].location = (x,y,0)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            view = area.spaces.active
            view.region_3d.view_distance = 71
            view.region_3d.view_location = (0,2,5)
            view.region_3d.view_rotation = Vector((-0.38,1,-.69)).to_track_quat('-Z','Y')
            view.shading.color_type = 'MATERIAL'
            view.overlay.show_overlays = False
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'astillero.blend'))
