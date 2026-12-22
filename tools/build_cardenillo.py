"""Relieve y obra de Isla Cardenillo.

Uso: python tools/build_cardenillo.py assets/isla_cardenillo   (Python con bpy 5.3 y numpy)
     blender --background --factory-startup --python tools/build_cardenillo.py -- assets/isla_cardenillo

Escribe relieve.bin (alturas cada metro), suelo.bin (capas del suelo), lugares.json (caminos, árboles,
rocas y puntos que usa scripts/cardenillo.gd) y un GLB por conjunto. Los materiales van solo con nombre:
scripts/cardenillo_mundo.gd les pone textura. Metros, Z arriba, mar en 0; el origen es (1180, 800) del mundo.
"""
import bpy, bmesh, math, sys, random, time
import numpy as np
from mathutils import Vector, Matrix
LADO = 220; random.seed(7); rng = np.random.default_rng(7)
TAU = math.tau
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
COL = {}
def col(name):
    if name not in COL:
        COL[name] = bpy.data.collections.new(name); S.collection.children.link(COL[name])
    return COL[name]
def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- ruido
_perm = rng.random((256, 256))
def vnoise(x, y):
    x = np.asarray(x, float); y = np.asarray(y, float)
    i = np.floor(x).astype(int); j = np.floor(y).astype(int)
    u = x - i; v = y - j; u = u*u*(3-2*u); v = v*v*(3-2*v)
    g = lambda a, b: _perm[a & 255, b & 255]
    return (g(i, j)*(1-u)+g(i+1, j)*u)*(1-v)+(g(i, j+1)*(1-u)+g(i+1, j+1)*u)*v
def fbm(x, y, f, o=4):
    s = 0; a = .5
    for k in range(o):
        s = s + a*(vnoise(x*f+17*k, y*f+31*k)*2-1); f *= 2.03; a *= .5
    return s

# ---------------------------------------------------------------- materiales
class _Mats(dict):
    """Solo cuenta el nombre: scripts/cardenillo_mundo.gd pone el material de cada uno."""
    def __missing__(s_, k_): s_[k_] = bpy.data.materials.new(k_); return s_[k_]
M = _Mats()
# ---------------------------------------------------------------- mallas
def mesh(name, v, f, material, where, sm=False, uv=None, mats=None, idx=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, q)) for q in v], [], [tuple(map(int, q)) for q in f])
    for k in (mats or [material]): me.materials.append(M[k])
    if idx is not None: me.polygons.foreach_set('material_index', idx)
    if uv is not None:
        l = me.uv_layers.new(); vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi)
        l.data.foreach_set('uv', np.asarray(uv, float)[vi].ravel())
    if sm: me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
    me.update(); o = bpy.data.objects.new(name, me)
    if where: col(where).objects.link(o)
    return o
class B:
    """Junta piezas en una sola malla con varios materiales."""
    def __init__(s): s.v = []; s.f = []; s.i = []; s.m = []
    def add(s, v, f, m):
        if m not in s.m: s.m.append(m)
        k = len(s.v); s.v += [tuple(q) for q in v]; s.f += [tuple(k+a for a in q) for q in f]; s.i += [s.m.index(m)]*len(f)
    def box(s, size, M4, m):
        x, y, z = (a/2 for a in size)
        v = [M4 @ Vector(q) for q in ((-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z))]
        s.add(v, ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)), m)
    def tube(s, r0, r1, h, M4, m, n=20, wall=0., cap=True):
        v = []; f = []
        for k in range(n):
            a = TAU*k/n; c, q = math.cos(a), math.sin(a); v += [M4 @ Vector((r0*c, r0*q, 0)), M4 @ Vector((r1*c, r1*q, h))]
        for k in range(n):
            a, b = 2*k, 2*((k+1) % n); f.append((a, b, b+1, a+1))
        if wall:
            k0 = len(v)
            for k in range(n):
                a = TAU*k/n; c, q = math.cos(a), math.sin(a); v += [M4 @ Vector(((r1-wall)*c, (r1-wall)*q, h)), M4 @ Vector(((r1-wall)*c, (r1-wall)*q, h-1.2))]
            for k in range(n):
                a, b = k0+2*k, k0+2*((k+1) % n); f += [(2*k+1, 2*((k+1) % n)+1, b, a), (a, b, b+1, a+1)]
            f.append(tuple(k0+2*k+1 for k in range(n)))
        elif cap: f += [tuple(2*k+1 for k in range(n)), tuple(2*k for k in reversed(range(n)))]
        s.add(v, f, m)
    def out(s, name, where, sm=False, bevel=0.):
        o = mesh(name, s.v, s.f, None, where, sm, mats=s.m, idx=s.i)
        if bevel:
            b = o.modifiers.new('Bisel', 'BEVEL'); b.width = bevel; b.segments = 2; b.limit_method = 'ANGLE'
        if sm: 
            o.data.shade_auto_smooth(angle=.7) if hasattr(o.data, 'shade_auto_smooth') else None
        return o
def T(x, y, z, yaw=0., rx=0., ry=0.):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Rotation(ry, 4, 'Y')
def sweep(prof, a0, a1, n, c, z0=0):
    """Barre un perfil (r, z) alrededor de c."""
    v = []; f = []; k = len(prof)
    for i in range(n+1):
        a = a0+(a1-a0)*i/n
        v += [(c[0]+r*math.cos(a), c[1]+r*math.sin(a), z+z0) for r, z in prof]
    for i in range(n):
        for j in range(k-1): p = i*k+j; f.append((p, p+k, p+k+1, p+1))
    return v, f

# ---------------------------------------------------------------- terreno
OC = np.array([-188., 4.]); OHALF = math.radians(50); STEP0 = 34.; NST = 10; TREAD = 1.6; RISE = .42; PLAZA = 3.7
STEP1 = STEP0+NST*TREAD; PL1 = 58.
PAT = np.array([18., -12.]); PRO = 36.; PRI = 31.; PTOP = 12.5; PFLO = .75; WOUT = 1.15          # patio de 72 m
PG0 = math.radians(33); PG1 = math.radians(75)                       # hueco de la cascada: ahi no hay rampa
TAJ = math.radians(-72); TAJD = np.array([math.cos(TAJ), math.sin(TAJ)])  # tajo que mete el mar
CEN = np.array([-66., 60.]); TANK = np.array([82., 70.]); TANKZ = 19.
PARK = np.array([8., 131.]); PADH = np.array([112., 14.]); DOCK = math.radians(131)
AROC = np.array([8., 335.]); AROZ = 2.0
def lob(a, c, w): return np.exp(-((np.angle(np.exp(1j*(a-c))))/w)**2)
def Rcoast(a):
    r = 154+11*np.sin(2*a-1.4)+8*np.sin(3*a+.6)+6*np.sin(5*a+2)
    r = r+20*lob(a, -1.25, .26)+15*lob(a, -.35, .2)-15*lob(a, -.80, .15)-20*lob(a, DOCK, .13)+9*lob(a, DOCK-.24, .08)+16*lob(a, 3.78, .24)
    return r+4*np.sin(11*a+1)+3*np.sin(19*a)+2*np.sin(31*a+2)+1.2*np.sin(53*a)
# caminos de tierra
PATHS_ = [[(8,122),(15,104),(31,84),(35,60),(29,42),(27.6,27.2)],
          [(27.6,27.2),(8,33),(-14,28),(-33,18),(-48,24),(-72,30),(-92,17),(-112,5),(-129,4)],
          [(-134,-24),(-124,-46),(-104,-62),(-84,-84),(-52,-88),(-24,-86),(4,-82),(28,-82),(50,-86),(74,-72),(84,-44),(98,-22),(110,8),(104,36),(96,56),(80,82),(58,92),(35,86)],
          [(-72,30),(-82,44),(-86,58)], [(16,108),(-14,102),(-44,106),(-76,100),(-88,106)]]
def catmull(P, step=1.):
    P = [np.array(p, float) for p in P]; P = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; o = []
    for i in range(1, len(P)-2):
        n = max(2, int(np.linalg.norm(P[i+1]-P[i])/step))
        for k in range(n):
            t = k/n; a, b, c, d = P[i-1:i+3]
            o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    o.append(P[-2]); return np.array(o)
SP0 = TANK+np.array([-5.2, -5.6]); SPD = PAT-SP0; SPD = SPD/np.linalg.norm(SPD); SPL = float(np.linalg.norm(PAT-SP0))-PRO-1.2; SPN = np.array([-SPD[1], SPD[0]])
def spine(x, y):
    dx, dy = x-SP0[0], y-SP0[1]; return dx*SPD[0]+dy*SPD[1], np.abs(dx*SPN[0]+dy*SPN[1])
def base_h(x, y):
    r = np.hypot(x, y); a = np.arctan2(y, x); wob = 2.6*fbm(x, y, .07, 3); s = Rcoast(a)-r+wob
    cliff = np.clip(smooth(-.35, .45, np.cos(a+.45)), 0, 1); cliff = .5+(cliff-.5)*smooth(20, 85, r)
    top = 3.3+4.6*cliff; w = 16-11.5*cliff
    land = top*smooth(-1.5, w, s+cliff*2.4*fbm(x, y, .16, 3))
    land = land+11.5*np.exp(-(((x-88)/44)**2+((y-72)/40)**2))*smooth(3, 22, s)+3.2*np.exp(-(((x+70)/40)**2+((y-62)/32)**2))*smooth(4, 24, s)
    land = land+1.3*fbm(x, y, .028, 4)*smooth(6, 24, s)
    sea = np.maximum(-12, -.35+np.minimum(s, 1.)*(.12+.35*cliff)); h = np.where(s > -1.5, np.maximum(land, sea), sea)-.25*(s < 2)
    k = lob(a, 3.78, .30)*smooth(26, 17, s)*(s > -3)                 # repisa de las pozas de marea
    n_ = fbm(x, y, .10, 3)+.35*fbm(x, y, .32, 2); shelf = .62+.35*n_-3.4*smooth(-.02, -.17, n_)
    h = h+(shelf-h)*np.clip(k*2.2-.35, 0, 1); return h, s, cliff
def level(h, d, r0, r1, z): return z+(h-z)*smooth(r0, r1, d)
def cenote(x, y):
    dx, dy = x-CEN[0], y-CEN[1]; a = np.arctan2(dy, dx); return np.hypot(dx, dy)-(15.5+2.6*np.sin(2*a+.5)+1.7*np.sin(3*a+2)+.9*np.sin(7*a))
LAG = np.array([-50., -50.]); LAGZ = 6.0
def laguna(x, y):
    dx, dy = x-LAG[0], y-LAG[1]; a = np.arctan2(dy, dx); return np.hypot(dx/1.18, dy)-(17+3.2*np.sin(2*a+2.1)+2.6*np.sin(3*a+.4)+1.2*np.sin(5*a+1))
AR_ = [(-66,-57),(-76,-66),(-84,-69),(-92,-78),(-103,-82),(-112,-89),(-119,-93),(-125,-97)]
def tajo(x, y):
    dx, dy = x-PAT[0], y-PAT[1]; t = dx*TAJD[0]+dy*TAJD[1]; n_ = -dx*TAJD[1]+dy*TAJD[0]; t2 = np.maximum(t, 0)
    n_ = n_-5.5*np.sin((t2-PRO)*.052)*smooth(PRO, PRO+22, t2); return t, np.abs(n_), 2.5+1.3*smooth(PRO+4, PRO+60, t)+.9*fbm(x, y, .13, 3)*smooth(PRO+3, PRO+12, t)
def ground(x, y, cut=True):
    x = np.asarray(x, float); y = np.asarray(y, float); h, s, cliff = base_h(x, y)
    dp = np.hypot(x-PAT[0], y-PAT[1]); h = level(h, dp, PRO+4, PRO+42, PTOP-.05)
    lg = laguna(x, y); h = level(h, lg, 1.5, 20, LAGZ+.35); h = np.where(lg < 3, h-1.9*smooth(2.2, -7, lg), h)
    h = level(h, np.hypot(x-TANK[0], y-TANK[1]), 8, 24, TANKZ-1.1)
    t, n_ = spine(x, y); zc = TANKZ-1.3+(PTOP-.35-TANKZ+1.3)*np.clip(t/SPL, 0, 1); h = np.where((t > -2) & (t < SPL+1), level(h, n_, 3.2, 13, zc), h)
    d = np.maximum(np.abs(x-PARK[0])-13, np.abs(y-PARK[1])-9); h = level(h, d, 0, 14, 3.70)
    h = level(h, np.hypot(x-PADH[0], y-PADH[1]), 9.5, 24, 9.6)
    ro = np.hypot(x-OC[0], y-OC[1]); ao = np.abs(np.arctan2(y-OC[1], x-OC[0])); side = np.maximum(0, ao-OHALF-.04)*ro
    dd = np.maximum(side, np.maximum(0, ro-PL1)); h = np.where(ro > STEP1-8, level(h, dd, .5, 18, PLAZA-.07), h)
    if cut:
        c = cenote(x, y); h = np.where(c < 5, h+(-6.5-h)*(1-smooth(-2.6, 1.5, c+1.1*fbm(x, y, .16, 3))), h)
        t, n_, w = tajo(x, y); h = np.where((t > PRO-2) & (n_ < w+6), np.minimum(h, h+(-2.6-h)*(1-smooth(-.6, 3.0, n_-w))), h)
        h = np.where((ao < OHALF+.01) & (ro < STEP1-.8), -4., h); h = np.where(dp < PRO+.35, -2.6, h)
    return h, s, cliff
PATHS = [catmull(p) for p in PATHS_]
PH = []
for P in PATHS:
    z = ground(P[:, 0], P[:, 1], False)[0]; k = np.ones(15)/15; z = np.convolve(np.pad(z, 7, 'edge'), k, 'valid'); PH.append(z)
AP = np.concatenate(PATHS); AZ = np.concatenate(PH)
def path_near(x, y, big=14.):
    x = np.asarray(x, float).ravel(); y = np.asarray(y, float).ravel(); d = np.full(len(x), 1e3); z = np.zeros(len(x))
    for i in range(0, len(x), 20000):
        q = (x[i:i+20000, None]-AP[None, :, 0])**2+(y[i:i+20000, None]-AP[None, :, 1])**2
        k = q.argmin(1); d[i:i+20000] = np.sqrt(q[np.arange(len(k)), k]); z[i:i+20000] = AZ[k]
    return d, z
def full(x, y, cut=True):
    h, s, c = ground(x, y, cut); d, z = path_near(x, y); d = d.reshape(h.shape); z = z.reshape(h.shape)
    k = 1-smooth(2.7, 8, d); t, n_, w = tajo(x, y); k = np.where((h < 1.2) | (cenote(x, y) < 3) | (laguna(x, y) < 3) | ((t > PRO-2) & (n_ < w+3.5)) | (np.hypot(x-PAT[0], y-PAT[1]) < PRO+3), 0, k); return h+(z-.07-h)*k, s, c, d
AC_ = catmull([(TANK[0]-6.4, TANK[1]+2), (62, 74), (44, 70), (24, 52), (2, 42), (-20, 35), (-40, 32), (-60, 24.5), (-82, 17), (-104, 7.5), (-122, 4), (-137.2, 4)], .8)  # acequia
za = np.minimum.accumulate(np.convolve(np.pad(ground(AC_[:, 0], AC_[:, 1], False)[0], 6, 'edge'), np.ones(13)/13, 'valid')); za = np.maximum(za, PLAZA)+.02
def acequia(x, y, h):
    x = np.asarray(x, float); y = np.asarray(y, float); d = np.full(x.shape, 1e3).ravel(); zz = np.zeros(d.shape); xf, yf = x.ravel(), y.ravel(); m_ = np.where((np.abs(yf-38) < 52) & (np.abs(xf+30) < 125))[0]
    for k0 in range(0, len(m_), 20000):
        ii = m_[k0:k0+20000]; q = (xf[ii, None]-AC_[None, :, 0])**2+(yf[ii, None]-AC_[None, :, 1])**2; k_ = q.argmin(1); d[ii] = np.sqrt(q[np.arange(len(ii)), k_]); zz[ii] = za[k_]
    d = d.reshape(x.shape); zz = zz.reshape(x.shape); return np.where(d < 9, zz-.05+(h-zz+.05)*smooth(.95, 8, d), h)
STEP = 1.; ax = np.arange(-LADO, LADO+.5, STEP); X, Y = np.meshgrid(ax, ax, indexing='ij'); n = len(ax)
H, SS, CL, PD = full(X, Y)
H = np.where(np.hypot(X-OC[0], Y-OC[1]) < PL1+.5, H, acequia(X, Y, H)); gx, gy = np.gradient(H, STEP); slope = np.hypot(gx, gy)
rockm = smooth(.42, .85, slope)*(PD > 3)
crag = fbm(X, Y, .22, 5)*1.7+np.abs(fbm(X, Y, .5, 3))*.9
Hf = H+crag*np.where((cenote(X, Y) < 6) | ((tajo(X, Y)[0] > PRO) & (tajo(X, Y)[1] < 9)), .28, 1.)*smooth(.3, 1.1, slope)*(PD > 4)*(H > -1.2)
ro_ = np.hypot(X-OC[0], Y-OC[1]); ao_ = np.abs(np.arctan2(Y-OC[1], X-OC[0]))
Hf = np.where((ro_ < PL1+4) & (ao_ < OHALF+.02), H, Hf); Hf = np.where((ro_ < PL1-.8) & (ao_ < OHALF+.004), np.minimum(Hf, np.where(ro_ > STEP1+.8, PLAZA-.5, -4.)), Hf)
dp_ = np.hypot(X-PAT[0], Y-PAT[1]); t_, nn2, w_ = tajo(X, Y); intaj = (t_ > PRO-2) & (nn2 < w_+2.4)
Hf = np.where((dp_ < PRO+2.6) & ~intaj, np.where(dp_ > PRO+.95, PTOP-.05, -2.6), Hf)
Hf = np.where((dp_ < PRO+1.0) & intaj, -2.6, Hf); ts_, ns_ = spine(X, Y); Hf = np.where((ts_ > -3) & (ts_ < SPL+1) & (ns_ < 3.4), H-.1, Hf)
camino = (1-smooth(-.35, .55, PD-2.35+.9*fbm(X, Y, .45, 3)))*(.62+.38*smooth(.25, .75, np.abs(PD-.5)))*(Hf > 1.2)
rockm = np.maximum(rockm, np.clip(lob(np.arctan2(Y, X), 3.78, .30)*smooth(27, 18, SS)*2-.3, 0, 1)); beach = (1-CL)*(1-smooth(5, 14, SS))*(1-rockm); wet = 1-smooth(.15, .75, Hf+.3*fbm(X, Y, .4, 3))
idx = np.arange(n*n).reshape(n, n); q = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
q = q[Hf.ravel()[q].max(1) > -6]
def bigmesh(name, V, Q, m, where, attrs, sm=True):
    me = bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.astype('f4').ravel())
    me.loops.add(Q.size); me.loops.foreach_set('vertex_index', Q.astype('i4').ravel()); me.polygons.add(len(Q))
    me.polygons.foreach_set('loop_start', np.arange(0, Q.size, 4, dtype='i4')); me.update(calc_edges=True)
    if sm: me.polygons.foreach_set('use_smooth', np.ones(len(Q), bool))
    for k, a in attrs.items():
        t = me.attributes.new(k, 'FLOAT', 'POINT'); t.data.foreach_set('value', a.astype('f4').ravel())
    me.materials.append(M[m]); o = bpy.data.objects.new(name, me); col(where).objects.link(o); return o
def gz(x, y):
    i = np.clip((np.asarray(x)+LADO)/STEP, 0, n-1.01); j = np.clip((np.asarray(y)+LADO)/STEP, 0, n-1.01)
    a = i.astype(int); b = j.astype(int); u = i-a; v = j-b
    return (Hf[a, b]*(1-u)+Hf[a+1, b]*u)*(1-v)+(Hf[a, b+1]*(1-u)+Hf[a+1, b+1]*u)*v
# mar

# ---------------------------------------------------------------- el recorrido del agua
def ribbon(P, z, w, prof_, bb):
    d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; nn = np.stack([-d[:, 1], d[:, 0]], 1)
    for o0, o1, z0, z1, m in prof_:
        v = []; f = []
        for i in range(len(P)): v += [(*(P[i]+nn[i]*o0*w), z[i]+z0), (*(P[i]+nn[i]*o1*w), z[i]+z1)]
        for i in range(len(P)-1): f.append((2*i, 2*i+1, 2*i+3, 2*i+2))
        bb.add(v, f, m)
b = B()                                                              # aljibe
v, f = sweep([(6.3, -3), (6.3, .55), (5.5, .55), (5.5, -1.2)], 0, TAU, 72, TANK, TANKZ); b.add(v, [tuple(reversed(q)) for q in f], 'muro')
v, f = sweep([(.01, .12), (5.6, .12)], 0, TAU, 64, TANK, TANKZ); b.add(v, f, 'canal')
v, f = sweep([(1.5, -.5), (1.5, .75), (.01, .95)], 0, TAU, 24, TANK, TANKZ); b.add(v, [tuple(reversed(q)) for q in f], 'muro')
for i in range(5): a = TAU*i/5+.3; b.tube(.16, .13, .9+.35*(i % 3), T(TANK[0]+.7*math.cos(a), TANK[1]+.7*math.sin(a), TANKZ+.7), 'cobre', 16)
NS = 12; ang = math.atan2(SPD[1], SPD[0]); zt = np.linspace(TANKZ-.05, PTOP+.15, NS)     # escalera de agua
def sp(t, n_, z): return (SP0[0]+SPD[0]*t+SPN[0]*n_, SP0[1]+SPD[1]*t+SPN[1]*n_, z)
for i in range(NS):
    t0, t1 = SPL*i/NS, SPL*(i+1)/NS; z = zt[i]; hw = 1.7+.12*((i*7) % 3)
    b.add([sp(t0, -hw, z), sp(t1, -hw, z), sp(t1, hw, z), sp(t0, hw, z)], [(0, 1, 2, 3)], 'canal')
    zn = zt[i+1] if i < NS-1 else PTOP+.02
    b.add([sp(t1, -hw+.1, z+.01), sp(t1+.10, -hw+.1, z-.05), sp(t1+.24, -hw+.1, zn-.02), sp(t1, hw-.1, z+.01), sp(t1+.10, hw-.1, z-.05), sp(t1+.24, hw-.1, zn-.02)], [(0, 1, 4, 3), (1, 2, 5, 4)], 'canal')
    b.box((.5, 2*hw+1.0, 1.5), T(*sp(t1-.27, 0, z-.80), ang), 'muro')
    for sg in (-1, 1): b.box((t1-t0+.35, .62, 1.7), T(*sp((t0+t1)/2, sg*(hw+.28), z-.50+.06*((i+sg) % 2)), ang), 'muro')
b.box((1.6, 3.4, .5), T(*sp(-1.0, 0, TANKZ-.12), ang), 'muro'); b.box((1.8, 2.6, .5), T(*sp(-1.0, 0, TANKZ-.10), ang), 'canal')
gA = np.linspace(PG0+.02, PG1-.02, 40)                               # canal del borde que reparte la cascada
v, f = sweep([(PRO+3.1, PTOP-1), (PRO+3.1, PTOP+.42), (PRO+2.6, PTOP+.42), (PRO+2.6, PTOP+.10)], PG0, PG1, 40, PAT)
f = [q for q in f if not (min(v[q[0]][k_] for k_ in (0,)) > 1e9)]
mid = math.atan2(SP0[1]-PAT[1], SP0[0]-PAT[0]); f = [q for q in f if abs(math.atan2(v[q[0]][1]-PAT[1], v[q[0]][0]-PAT[0])-mid) > 2.1/PRO]; b.add(v, [tuple(reversed(q)) for q in f], 'muro')
v, f = sweep([(PRO-.28, PTOP+.16), (PRO+2.7, PTOP+.18)], PG0+.01, PG1-.01, 40, PAT); b.add(v, f, 'canal')
v, f = sweep([(PRO, PTOP-1), (PRO, PTOP+.12), (PRO+.5, PTOP+.12)], PG0, PG1, 40, PAT); b.add(v, f, 'muro')
ribbon(AC_, za, 1., [(-.52, .52, .06, .06, 'canal'), (-.55, -.55, -.5, .20, 'muro'), (-.55, -.90, .20, .20, 'muro'), (-.90, -.90, .20, -.8, 'muro'), (.55, .55, .20, -.5, 'muro'), (.90, .55, .20, .20, 'muro'), (.90, .90, -.8, .20, 'muro')], b)
AR = catmull(AR_, .8); zr = np.minimum.accumulate(gz(AR[:, 0], AR[:, 1])+.03); zr = np.minimum(zr, LAGZ+.02); zr = np.maximum(zr, gz(AR[:, 0], AR[:, 1])+.02)
ribbon(AR, zr, 1., [(-.70, .70, .16, .16, 'canal')], b)
b.out('Recorrido_del_agua', 'Agua', sm=True)
la = np.linspace(0, TAU, 160, endpoint=False); lr = 17+3.2*np.sin(2*la+2.1)+2.6*np.sin(3*la+.4)+1.2*np.sin(5*la+1)+1.6
mesh('Laguna', [(LAG[0], LAG[1], LAGZ)]+[(LAG[0]+1.18*q*math.cos(a), LAG[1]+q*math.sin(a), LAGZ) for a, q in zip(la, lr)], [(0, i+1, (i+1) % 160+1) for i in range(160)], 'laguna', 'Agua')
v = []; f = []; r_ = STEP1+.4; pts = [(r_, PLAZA+.05)]               # cascada por en medio del organo
for i in range(NST-1, -1, -1): r_ = STEP0+i*TREAD; z = -.5+RISE*(i+1); pts += [(r_+.04, z+.05), (r_-.09, z+.02), (r_-.13, z-RISE+.06 if i else -.1)]
for r_, z in pts:
    for k_ in range(9): a = (k_/8-.5)*2.5/r_*(1+.10*math.sin(r_*2)); v.append((OC[0]+r_*math.cos(a), OC[1]+r_*math.sin(a), z+.012*math.sin(k_*2.1+r_*3)))
f = [(9*i+k_, 9*i+k_+1, 9*i+k_+10, 9*i+k_+9) for i in range(len(pts)-1) for k_ in range(8)]; mesh('Cascada_organo', v, f, 'canal', 'Organo', sm=False)

# ---------------------------------------------------------------- Patio de los Ausentes
b = B(); D = PTOP-PFLO; SW = TAU-(PG1-PG0); NR = 300; AW = 3.1/PRO
def rz(a): return PTOP-D*np.clip(((a-PG1) % TAU)/SW, 0, 1)           # altura de la rampa
def arch(a, hw, h0=2.0, rise=1.5):
    d = abs(math.atan2(math.sin(a-TAJ), math.cos(a-TAJ)))/hw; return h0+rise*math.sqrt(1-d*d) if d < 1 else None
def wall(R, a0, a1, n_, top, bot, inward, hw):
    v = []; f = []
    for i in range(n_+1):
        a = a0+(a1-a0)*i/n_; z0 = arch(a, hw) if hw else None; z0 = bot if z0 is None else z0
        for z in (z0, top(a)): v.append((PAT[0]+R*math.cos(a), PAT[1]+R*math.sin(a), z))
    for i in range(n_): f.append((2*i, 2*i+1, 2*i+3, 2*i+2))
    b.add(v, f, 'muro')
wall(PRO, 0, TAU, 720, lambda a: PTOP+.0, -2.6, True, AW)
RI = [PG1+SW*i/NR for i in range(NR+1)]; NE = int(NR*.955)           # el pretil termina antes para salir al agua
v = []; f = []
for i, a in enumerate(RI):
    z = float(PTOP-D*i/NR); v += [(PAT[0]+r*math.cos(a), PAT[1]+r*math.sin(a), z) for r in ((PRO+1.6 if i < 9 else PRO+.02), PRI)]
for i in range(NR): f.append((2*i, 2*i+1, 2*i+3, 2*i+2))
b.add(v, f, 'losa')
for R_, m_ in ((PRI, 0), (PRI-.45, 1)):                              # muro interior, con el arco del tajo
    v = []; f = []
    for a in np.linspace(PG1, PG1+SW*.955, 640):
        z0 = arch(a, 3.1/PRI); z0 = -2.6 if z0 is None else z0
        zz = PTOP-D*((a-PG1)/SW); bot_ = z0 if m_ else max(z0, zz-.02); v += [(PAT[0]+R_*math.cos(a), PAT[1]+R_*math.sin(a), bot_), (PAT[0]+R_*math.cos(a), PAT[1]+R_*math.sin(a), zz+.95)]
    f = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(639)]; b.add(v, f, 'muro')
v = []
for a in np.linspace(PG1, PG1+SW*.955, 400): zz = PTOP-D*((a-PG1)/SW)+.95; v += [(PAT[0]+(PRI+.06)*math.cos(a), PAT[1]+(PRI+.06)*math.sin(a), zz), (PAT[0]+(PRI-.51)*math.cos(a), PAT[1]+(PRI-.51)*math.sin(a), zz)]
b.add(v, [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(399)], 'losa')
a = PG1; b.add([(PAT[0]+r*math.cos(a), PAT[1]+r*math.sin(a), z) for r, z in ((PRI-.45, -2.6), (PRO, -2.6), (PRO, PTOP), (PRI-.45, PTOP+.95))], [(0, 1, 2, 3)], 'muro')
v = []; n_ = 18                                                      # boveda del tajo bajo la rampa
for i in range(n_+1):
    a = TAJ+(-1+2*i/n_)*.999*AW; z = arch(a, AW); off = (a-TAJ)*PRO
    for R_ in (PRI-.45, PRO+.0, PRO+3.0): k_ = off/R_; v.append((PAT[0]+R_*math.cos(TAJ+k_), PAT[1]+R_*math.sin(TAJ+k_), z))
f = [(3*i+j, 3*i+j+1, 3*i+j+4, 3*i+j+3) for i in range(n_) for j in (0, 1)]; b.add(v, f, 'muro')
for sg in (-1, 1): k_ = sg*AW*PRO; b.add([(PAT[0]+R_*math.cos(TAJ+k_/R_), PAT[1]+R_*math.sin(TAJ+k_/R_), z) for R_, z in ((PRI-.45, -2.6), (PRO+3, -2.6), (PRO+3, 2.05), (PRI-.45, 2.05))], [(0, 1, 2, 3)], 'muro')
da = np.linspace(TAJ-7.5/PRO, TAJ+7.5/PRO, 40); v = []; f = []       # portada del tajo por afuera
for a in da: z0 = arch(a, AW); z0 = -2.6 if z0 is None else z0; v += [(PAT[0]+(PRO+3)*math.cos(a), PAT[1]+(PRO+3)*math.sin(a), z0), (PAT[0]+(PRO+3)*math.cos(a), PAT[1]+(PRO+3)*math.sin(a), PTOP+.1)]
b.add(v, [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(39)], 'muro'); v = []
for a in da: v += [(PAT[0]+r*math.cos(a), PAT[1]+r*math.sin(a), PTOP+.1) for r in (PRO, PRO+3)]
b.add(v, [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(39)], 'losa')
v, f = sweep([(PRO+3.3, PTOP-.45), (PRO+3.3, PTOP), (PRO+.05, PTOP)], PG1-.02, PG0+TAU+.02, 150, PAT); b.add(v, [tuple(reversed(q)) for q in f], 'losa')   # andador del borde
r3 = random.Random(3); a = PG1+.14                                  # pretil de afuera, de bloques desiguales
while a < PG0+TAU-.01:
    w_ = r3.uniform(.8, 1.7); am = a+w_/2/PRO; h_ = .62+r3.uniform(-.09, .10)
    if r3.random() > .035: b.box((WOUT+r3.uniform(-.12, .12), w_-.03, h_+.7), T(PAT[0]+(PRO+WOUT/2-.02)*math.cos(am), PAT[1]+(PRO+WOUT/2-.02)*math.sin(am), PTOP+h_/2-.45, am+r3.gauss(0, .012)), 'muro')
    a += w_/PRO
RW = 26.2                                                            # andador al ras del agua
v, f = sweep([(RW, -.6), (RW, PFLO), (PRI-.4, PFLO)], PG1, PG1+TAU-.0, 160, PAT); f = [q for q in f if not (PG0+.03 < (math.atan2(sum(v[k_][1] for k_ in q)/4-PAT[1], sum(v[k_][0] for k_ in q)/4-PAT[0]) % TAU) < PG1-.03)]; b.add(v, [tuple(reversed(q)) for q in f], 'losa')
v, f = sweep([(RW, -.6), (RW, PFLO), (RW+2.4, PFLO), (RW+2.4, -.6)], PG0, PG1, 30, PAT); b.add(v, [tuple(reversed(q)) for q in f], 'losa')
v = [(PAT[0]+r*math.cos(PG0+d_), PAT[1]+r*math.sin(PG0+d_), PFLO+.005) for r in (RW, PRO) for d_ in (-.10, .035)]; b.add(v, [(0, 2, 3, 1)], 'losa')
v = []                                                               # costado de la rampa al llegar al agua
for a in np.linspace(PG1+SW*.95, PG1+SW, 24): zz = PTOP-D*((a-PG1)/SW); v += [(PAT[0]+PRI*math.cos(a), PAT[1]+PRI*math.sin(a), zz), (PAT[0]+PRI*math.cos(a), PAT[1]+PRI*math.sin(a), PFLO-.3)]
b.add(v, [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(23)], 'losa'); v = []
for a in np.linspace(PG1+SW*.94, PG1+SW+.06, 24): v += [(PAT[0]+q*math.cos(a), PAT[1]+q*math.sin(a), PFLO-.004) for q in (PRI-.9, PRI+.05)]
b.add(v, [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(23)], 'losa')
v = [(PAT[0]+q*math.cos(PG1+d_), PAT[1]+q*math.sin(PG1+d_), PFLO-.006) for q in (RW, PRI+.3) for d_ in (-.075, .05)]; b.add(v, [(0, 2, 3, 1)], 'losa')
IS = 5.4; v, f = sweep([(IS+1.1, -.6), (IS+1.1, .32), (IS, .32), (IS, PFLO), (.01, PFLO)], 0, TAU, 72, PAT); b.add(v, [tuple(reversed(q)) for q in f], 'losa')
wa = math.radians(218); u_ = np.array([math.cos(wa), math.sin(wa)])  # piedras de paso hacia la campana
for i in range(15): d_ = IS+.05+(RW-IS+.1)*(i+.5)/15; b.box((1.2, 2.1+.25*r3.uniform(-1, 1), .9), T(PAT[0]+u_[0]*d_, PAT[1]+u_[1]*d_, PFLO-.47+r3.uniform(-.03, .03), wa+r3.gauss(0, .03)), 'losa')
b.out('Patio', 'Patio')
b = B(); r3 = random.Random(9)                                       # nichos, con huecos y alturas desiguales
def nicho(r, a, z, k_):
    m4 = T(PAT[0]+r*math.cos(a), PAT[1]+r*math.sin(a), z, a+math.pi) @ Matrix.Scale(k_, 4)
    b.box((.10, .62, .80), m4 @ T(.03, 0, 0), 'negro'); b.box((.20, .78, .08), m4 @ T(.08, 0, .43), 'cobre'); b.box((.26, .78, .08), m4 @ T(.11, 0, -.43), 'cobre')
    for sg in (-1, 1): b.box((.20, .08, .80), m4 @ T(.08, sg*.38, 0), 'cobre')
    if r3.random() < .72: b.tube(.065, .05, .16+r3.random()*.12, m4 @ T(.16, 0, -.38), 'luz_nicho', 5)
def far_t(a, r): return abs(math.atan2(math.sin(a-TAJ), math.cos(a-TAJ)))*r > 4.2
for i in range(5, 168):
    a = PG1+SW*i/170; z = float(rz(a))
    for lv in (1.5, 2.65, 3.8):
        if z+lv+.6 < PTOP and r3.random() < (.86, .66, .34)[int(lv/1.2)-1] and (far_t(a, PRO) or z+lv > 5): nicho(PRO-.02, a+r3.gauss(0, .002), z+lv+r3.gauss(0, .05), r3.uniform(.85, 1.1))
for i in range(4, 156):
    a = PG1+SW*i/165; z = float(rz(a))
    for j, zz in enumerate(np.arange(PFLO+1.35, z-.15, 1.2)):
        if r3.random() < .80-.05*j and (far_t(a, PRI) or zz > 4.6): nicho(PRI-.46, a+r3.gauss(0, .002), zz+r3.gauss(0, .05), r3.uniform(.85, 1.1))
b.out('Nichos', 'Nichos')
b = B(); q_ = 1.75                                                   # campana
for sg in (-1, 1): b.box((.5, .5, 9.4), T(PAT[0]+sg*2.6*math.sin(wa), PAT[1]-sg*2.6*math.cos(wa), PFLO+4.7, wa), 'cobre')
b.box((.6, 6.4, .6), T(PAT[0], PAT[1], PFLO+9.4, wa), 'cobre')
for r0, r1, z0, h in ((.78, .60, 3.0, .28), (.60, .46, 3.28, .75), (.46, .20, 4.03, .28), (.06, .06, 4.3, 1.0)): b.tube(r0*q_, r1*q_, h*q_, T(PAT[0], PAT[1], PFLO+z0*q_-.6), 'cobre', 32)
b.out('Campana', 'Patio', sm=True)
def curtain(name, mt_, r0, out, a0, a1, top, bot, seed, gap):        # cortina de agua
    v = []; uv = []; f = []; na, nz = 90, 16; r5 = random.Random(seed)
    for i in range(na+1):
        a = a0+(a1-a0)*i/na; j_ = .22*math.sin(i*.9+seed)+.14*math.sin(i*2.3+seed)
        for k_ in range(nz+1): u = k_/nz; z = top+(bot-top)*u; R_ = r0-(out+j_*u)*math.sqrt(u); v.append((PAT[0]+R_*math.cos(a), PAT[1]+R_*math.sin(a), z)); uv.append(((a-a0)*PRO, z))
    for i in range(na):
        if gap(i/na): continue
        for k_ in range(nz): p = i*(nz+1)+k_; f.append((p, p+1, p+nz+2, p+nz+1))
    mesh(name, v, f, mt_, 'Patio', sm=True, uv=uv)
curtain('Cascada_1', 'caida', PRO-.28, 1.5, PG0+.03, PG1-.03, PTOP+.17, -.05, 1, lambda u: False)
curtain('Cascada_2', 'caida2', PRO-.33, 2.0, PG0+.05, PG1-.05, PTOP+.16, -.05, 5, lambda u: .43 < u < .50)
curtain('Cascada_3', 'caida2', PRO-.2, 1.0, PG0+.04, PG1-.04, PTOP+.15, -.05, 8, lambda u: False)

# ---------------------------------------------------------------- puente del tajo, muelle, lanchas
b = B(); c3 = PATHS[2]; t3, n3, _ = tajo(c3[:, 0], c3[:, 1]); cx_ = c3[np.argmin(np.where(t3 > PRO, n3, 1e9))].copy()   # donde el camino cruza el tajo
zb = float(np.max(gz(cx_[0]+np.array([-8., 8.]), cx_[1]+np.array([0., 0.]))))+.12
for i in range(46): b.box((.34, 4.6, .09), T(cx_[0]-8+i*.36, cx_[1]-(i-23)*.02, zb-.25*math.sin(math.pi*i/45)+random.gauss(0, .008), random.gauss(0, .02)), 'madera')
for sg in (-1, 1):
    for i in range(9): b.tube(.06, .06, 1.15, T(cx_[0]-8+i*2.02, cx_[1]+sg*2.25, zb-.25*math.sin(math.pi*i/8)), 'madera', 8)
    for h_ in (.6, 1.1):
        for i in range(8): z0, z1 = (zb-.25*math.sin(math.pi*k_/8)+h_ for k_ in (i, i+1)); b.box((2.06, .05, .06), T(cx_[0]-7+i*2.02, cx_[1]+sg*2.25, (z0+z1)/2, 0, 0, -math.atan2(z1-z0, 2.02)), 'madera')
da_ = DOCK; dr = float(Rcoast(np.array(da_))); u_ = np.array([math.cos(da_), math.sin(da_)]); n_ = np.array([-u_[1], u_[0]])
DKU, DKN, DKR = u_.copy(), n_.copy(), dr
for i in range(74): p = u_*(dr-7+i*.36); b.box((.33, 2.4+random.uniform(-.1, .1), .08), T(*p, 1.25+random.gauss(0, .01), da_+random.gauss(0, .012)), 'madera')
for i in range(8):
    for sg in (-1, 1): p = u_*(dr-5+i*3.4)+n_*sg*1.15; b.tube(.13, .12, 4.4+.35*((i*3+sg) % 2), T(*p, -2.6), 'madera', 10)
for sg in (-1, 1): b.box((26, .16, .2), T(*(u_*(dr+6)+n_*sg*.95), 1.1, da_), 'madera')
b.out('Muelle', 'Muelle')
def lancha(x, y, z, yaw, c, tilt=0.):
    b = B(); m4 = Matrix.Identity(4); v = []; nx = 9; st = []
    for i in range(nx):
        u = i/(nx-1); X_ = -3.2+6.6*u; w = 1.0*min(1, 1.05-max(0, u-.45)**2*3.35)*(.9+.1*min(1, u*4)); w = max(.03, w); sh = .62+.55*max(0, u-.4)**2*2.2; k0 = -.28+.75*max(0, u-.72)**1.6*3
        st.append([(X_, -w, sh), (X_, -w*.86, .12+k0*.3), (X_, 0, k0), (X_, w*.86, .12+k0*.3), (X_, w, sh)])
    for s_ in st: v += [m4 @ Vector(q) for q in s_]
    f = [(5*i+j, 5*i+j+1, 5*i+j+6, 5*i+j+5) for i in range(nx-1) for j in range(4)]+[(0, 1, 2, 3, 4)]; b.add(v, f, c)
    v = []
    for s_ in st: v += [m4 @ Vector((q[0], q[1]*.93, max(q[2], .16) if j in (1, 2, 3) else q[2])) for j, q in enumerate(s_)]
    b.add(v, [(5*i+j, 5*i+j+5, 5*i+j+6, 5*i+j+1) for i in range(nx-1) for j in range(4)], 'lancha2')
    for X_ in (-1.7, -.2, 1.2): b.box((.34, 1.8 if X_ < 1 else 1.5, .05), m4 @ T(X_, 0, .48), 'madera')
    b.box((.35, .4, .75), m4 @ T(-3.35, 0, .75), 'negro'); b.box((.12, .12, .8), m4 @ T(-3.4, 0, .1), 'negro'); o = b.out('Lancha', 'Lanchas', sm=True); o.location = (x, y, z); o.rotation_euler = (tilt, 0, yaw)
for i, (d_, s_, k_) in enumerate(((3, 2.5, .05), (10, 2.6, -.06), (7, -2.5, 3.2), (14.5, -2.6, 3.1), (17, 7.5, .5))): p = u_*(dr+d_)+n_*s_; lancha(p[0], p[1], .02, da_+k_, 'lancha%d' % i, random.gauss(0, .03))
p = u_*(dr-5.5)+n_*9; lancha(p[0], p[1], float(gz(p[0], p[1]))+.24, da_+.6, 'lancha0', .16)
p = np.array([CEN[0]-17.0, CEN[1]-4.5]); zc = float(gz(p[0]-2.5, p[1])); b = B()                     # plataforma del cenote
for i in range(13): b.box((.42, 3.4, .1), T(p[0]-2.4+i*.45, p[1], zc+.18), 'madera')
for sg in (-1, 1): b.box((6, .18, .22), T(p[0]+.2, p[1]+sg*1.4, zc+.03), 'madera'); b.tube(.10, .10, 8, T(p[0]+2.6, p[1]+sg*1.4, zc-7), 'madera', 10)
b.out('Plataforma_cenote', 'Muelle')

# ---------------------------------------------------------------- órgano de mar
prof = [(STEP0, -5.)]
for i in range(NST):
    prof += [(STEP0+i*TREAD, -.5+RISE*(i+1)-.42+.0 if i == 0 else -.5+RISE*i), (STEP0+i*TREAD, -.5+RISE*(i+1))]
    prof[-2] = (STEP0+i*TREAD, -5. if i == 0 else -.5+RISE*i)
prof = prof[1:]+[(PL1, PLAZA), (PL1, PLAZA-.6)]
v, f = sweep(prof, -OHALF, OHALF, 160, OC)
b = B(); b.add(v, [tuple(reversed(q)) for q in f], 'concreto')
for i in range(1, NST):                                              # filos de cobre
    if i % 3 == 0:
        z = -.5+RISE*(i+1); r = STEP0+i*TREAD
        v, f = sweep([(r-.015, z-.09), (r-.015, z+.012), (r+.13, z+.012), (r+.13, z-.05)], -OHALF, OHALF, 160, OC); b.add(v, [tuple(reversed(q)) for q in f], 'cobre')
for sgn in (-1, 1):                                                  # muros laterales
    a = sgn*(OHALF+.012); u = Vector((math.cos(a), math.sin(a), 0)); w = Vector((-u.y, u.x, 0))*.5; c = Vector((*OC, 0))
    pts = [(STEP0-1.5, -5), (STEP0-1.5, .55), (STEP1, PLAZA+.55), (PL1, PLAZA+.55), (PL1, -5)]
    v = [c+u*r+w*k_+Vector((0, 0, z)) for k_ in (-1, 1) for r, z in pts]
    b.add(v, [(0,1,2,3,4), (9,8,7,6,5)]+[(i, i+5, (i+1) % 5+5, (i+1) % 5) for i in range(5)], 'concreto')
for deg in (-40, -22, 22, 40, 4.6, -4.6):                              # pasillos con medio escalon para subir a pie
    a_ = math.radians(deg)
    for i in range(NST):
        r_ = STEP0+i*TREAD; z_ = -.5+RISE*(i+1)
        if i < NST-1: b.box((TREAD/2, 1.3, RISE/2), T(OC[0]+(r_+TREAD*.75)*math.cos(a_), OC[1]+(r_+TREAD*.75)*math.sin(a_), z_+RISE/4, a_), 'concreto')
b.out('Escalinata', 'Organo')
b = B(); gl = B()
for i in (2, 4, 5, 7, 8):                                            # ranuras por donde sale el sonido
    r = STEP0+i*TREAD; z = -.5+RISE*(i+.52); cnt = int(r*2*OHALF/1.9)
    for k_ in range(cnt):
        a = -OHALF+2*OHALF*(k_+.5)/cnt; m4 = T(OC[0]+r*math.cos(a), OC[1]+r*math.sin(a), z, a)
        b.box((.05, .62, .19), m4, 'cobre'); b.box((.07, .52, .09), m4, 'negro')
for k_ in range(30):                                                 # bocas en el agua
    a = -OHALF+2*OHALF*(k_+.5)/30; b.tube(.24, .24, 2.6, T(OC[0]+(STEP0+.4)*math.cos(a), OC[1]+(STEP0+.4)*math.sin(a), .02, a) @ Matrix.Rotation(-math.pi/2-.09, 4, 'Y'), 'tubo', 16, .04)
RP = 54.6; NP = 65; TOPS = []
v, f = sweep([(RP-.95, PLAZA-.1), (RP-.95, PLAZA+.46), (RP+.75, PLAZA+.46), (RP+.75, PLAZA-.1)], math.radians(3.6), OHALF-.05, 70, OC); b.add(v, [tuple(reversed(q)) for q in f]+[(0,1,2,3), tuple(range(len(v)-1, len(v)-5, -1))], 'concreto')
v, f = sweep([(RP-.95, PLAZA-.1), (RP-.95, PLAZA+.46), (RP+.75, PLAZA+.46), (RP+.75, PLAZA-.1)], -OHALF+.05, -math.radians(3.6), 70, OC); b.add(v, [tuple(reversed(q)) for q in f]+[(0,1,2,3), tuple(range(len(v)-1, len(v)-5, -1))], 'concreto')
for i in range(NP):                                                  # tubos en forma de ola
    u = i/(NP-1); a = (-1+2*u)*(OHALF-.075)
    if abs(a) < math.radians(4.2): continue
    h = 2.6+6.8*(.5+.5*math.sin(u*TAU*1.55-.55))**1.25+1.6*math.sin(u*TAU*4.1+1)*.35; h = max(2.2, h)
    r = .235+.031*h+(.03 if i % 2 else 0); p = (OC[0]+RP*math.cos(a), OC[1]+RP*math.sin(a)); z = PLAZA+.46
    m4 = T(*p, z, a+math.pi)                                         # +X local mira al mar
    b.tube(r*1.13, r*1.13, .16, m4, 'cobre', 16); b.tube(r, r, h, m4, 'tubo', 18, .045)
    b.tube(r*1.05, r*1.05, .09, m4 @ T(0, 0, h-.55), 'cobre', 16, cap=True) if h > 4 else None
    mz = .75+.05*h
    b.box((.12, r*1.15, .30+r*.35), m4 @ T(r*.90, 0, mz), 'negro')
    b.box((.05, r*1.35, .34), m4 @ T(r*.98, 0, mz+.33+r*.18) @ Matrix.Rotation(.33, 4, 'Y'), 'cobre')
    b.box((.09, r*1.3, .07), m4 @ T(r*.99, 0, mz-.19-r*.18), 'cobre')
    for sg in (-1, 1): b.box((.13, .045, .42+r*.35), m4 @ T(r*.92, sg*r*.62, mz), 'cobre')
    gl.tube(.09, .09, .03, m4 @ T(r+.24, 0, .0), 'luz_tubo', 10)
o = b.out('Organo_de_Mar', 'Organo', sm=True)
gc = B()
for a0_, a1_ in ((math.radians(4), OHALF-.06), (-OHALF+.06, -math.radians(4))):
    v, f = sweep([(RP-.86, PLAZA+.475), (RP-.74, PLAZA+.475)], a0_, a1_, 80, OC); gl.add(v, [tuple(reversed(q)) for q in f], 'luz_tubo')
for i in (2, 5, 8):                                                  # luz calida bajo el filo de los escalones
    r_ = STEP0+i*TREAD; z_ = -.5+RISE*(i+1)-.10; v, f = sweep([(r_-.03, z_), (r_-.03, z_+.035)], -OHALF, OHALF, 120, OC); gl.add(v, [tuple(reversed(q)) for q in f], 'luz')
gl.out('Luces_organo', 'Organo')

# ---------------------------------------------------------------- El Aro
R0 = 20.6; N = 160; v = []; uv = []; f = []; K = 4*6
yaw = 0.; AC = Vector((*AROC, 3.7+R0-2.06))
MA = Matrix.Translation(AC) @ Matrix.Rotation(yaw, 4, 'Z')
def sect(t):
    lo = .5+.5*math.cos(t)                                           # 1 abajo, 0 arriba
    return 1.25+1.55*lo**1.4, .62+.85*lo**1.4, t/2                   # medio ancho, medio grueso, giro
def aro_pt(t, a, c):
    w, th, tw = sect(t); rad = Vector((math.sin(t), 0, -math.cos(t))); y = Vector((0, 1, 0))
    return rad*(R0+a*th*math.cos(tw)-c*w*math.sin(tw))+y*(a*th*math.sin(tw)+c*w*math.cos(tw))
corn = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
for i in range(N):
    t = TAU*i/N
    for e in range(4):
        p, q_ = corn[e], corn[(e+1) % 4]
        for j in range(7): 
            s_ = j/6; v.append(MA @ aro_pt(t, p[0]+(q_[0]-p[0])*s_, p[1]+(q_[1]-p[1])*s_)); uv.append((i/N*52, s_*(1 if e % 2 else 2)+e*3))
f = []; W = 28
for i in range(N):
    for e in range(4):
        for j in range(6):
            a = i*W+e*7+j
            if i < N-1: c_ = (i+1)*W+e*7+j; f.append((a, a+1, c_+1, c_))
            else:                                                    # media vuelta: la seccion cierra girada
                e2 = (e+2) % 4; c_ = e2*7+j; f.append((a, a+1, c_+1, c_))
o = mesh('El_Aro', v, f, 'aro', 'Aro', uv=uv)
b = B()
for i in range(N):                                                   # luz en un canto
    if i % 2: continue
    pts = [MA @ aro_pt(TAU*(i+e_)/N, 1.025, c) for e_ in (0, 1.5) for c in (-.05, .05)]
    b.add(pts, [(0, 1, 3, 2)], 'luz_aro')
b.out('Luz_del_aro', 'Aro')
# ---------------------------------------------------------------- calzada, estacionamiento, helipuerto
b = B(); cx = PARK[0]; y0 = 136; y1 = 524
b.box((10.4, y1-y0, 2.6), T(cx, (y0+y1)/2, 2.35), 'concreto'); b.box((8.8, y1-y0, .1), T(cx, (y0+y1)/2, 3.66), 'asfalto')
for sg in (-1, 1): b.box((.45, y1-y0-8, .75), T(cx+sg*4.95, (y0+y1)/2+8, 3.95), 'concreto')
for y in range(150, y1, 9): b.box((.13, 3.2, .02), T(cx, y, 3.72), 'blanco')
for y in range(148, y1, 26):
    b.tube(.09, .06, 5.2, T(cx+5.0, y, 3.7), 'cobre', 10); b.box((1.5, .12, .10), T(cx+4.35, y, 8.85), 'cobre'); b.box((.55, .2, .06), T(cx+3.8, y, 8.78), 'luz')
b.box((9, 9, .4), T(PARK[0], PARK[1]+5.5, 3.5), 'asfalto')
b.tube(9, 9, .5, T(*PADH, 9.32), 'losa', 64); v, f = sweep([(7.4, .51), (8.0, .51)], 0, TAU, 72, PADH, 9.32); b.add(v, f, 'blanco')
for x, y, w, h in ((-1.6, 0, .7, 5), (1.6, 0, .7, 5), (0, 0, 3.2, .7)): b.box((w, h, .02), T(PADH[0]+x, PADH[1]+y, 9.83), 'blanco')
for i in range(12): a = TAU*i/12; b.tube(.12, .12, .12, T(PADH[0]+8.5*math.cos(a), PADH[1]+8.5*math.sin(a), 9.8), 'luz', 10)
b.out('Calzada', 'Calzada')

# ---------------------------------------------------------------- rocas
LUGARES = {}
def inst(kind, x, y, z, s, where=None, rot=None):
    if kind.startswith('isla_mata'): s = tuple(q*.55 for q in s) if isinstance(s, tuple) else s*.55
    LUGARES.setdefault(kind, []).append([round(float(q), 3) for q in (x, y, z, *(rot or (0, 0, random.random()*TAU)), *(s if isinstance(s, tuple) else (s, s, s)))])
RO = ['roca_%d' % i for i in range(6)]
def rock(x, y, z, s): inst(random.choice(RO), x, y, z-.12*s, s, 'Rocas', (random.gauss(0, .3), random.gauss(0, .3), random.random()*TAU))
def in_org(x, y, m=0.): 
    r = math.hypot(x-OC[0], y-OC[1]); return abs(math.atan2(y-OC[1], x-OC[0])) < OHALF+m/40 and r < PL1+m
for k_ in range(1500):
    a = random.random()*TAU; r = float(Rcoast(np.array(a)))+random.gauss(-.5, 3.6); x, y = r*math.cos(a), r*math.sin(a)
    if in_org(x, y, 1.6) or (abs(x-cx) < 6 and y > 0): continue
    c = max(float(smooth(-.2, .5, math.cos(a+.45))), .55*float(lob(a, 3.78, .3))); t, n_, w = tajo(x, y)
    if (t > 0 and n_ < w+.4) or abs(math.atan2(math.sin(a-DOCK), math.cos(a-DOCK))) < .09: continue
    if random.random() > .35+.65*c: continue
    rock(x, y, float(gz(x, y))+.1, random.choice((.5, .7, .9, 1.2, 1.6, 2.3))*(.7+.6*c))
for k_ in range(90):                                                 # farallones
    a = random.gauss(-.75, .9); r = float(Rcoast(np.array(a)))+random.uniform(3, 17); x, y = r*math.cos(a), r*math.sin(a)
    if not in_org(x, y, 4): rock(x, y, random.uniform(-1.4, .1), random.uniform(1.2, 3.4))
for sg in (-1, 1):                                                   # escollera
    for y in np.arange(152, y1, 2.0):
        for _ in range(2 if y < 330 else 1): rock(cx+sg*random.uniform(5.7, 9.2), y+random.random(), random.uniform(-.3, 1.5), random.uniform(.9, 1.6))
for sg in (-1, 1):
    for k_ in range(26):
        a = sg*(OHALF+random.uniform(.03, .10)); r = random.uniform(36, 50); rock(OC[0]+r*math.cos(a), OC[1]+r*math.sin(a), (r-36)*.2-.2, random.uniform(.8, 1.7))
for k_ in range(420):                                                # islote del Aro
    a = random.random()*TAU; r = random.uniform(5, 17); x, y = AROC[0]+r*math.cos(a), AROC[1]+r*math.sin(a)*.8
    if abs(x-cx) > 6.4: rock(x, y, 2.9-(r-5)*.27, random.uniform(.7, 1.9))
for k_ in range(230):                                                # tajo y cenote
    t = random.uniform(PRO+4, 128); sg = random.choice((-1, 1)); c_ = PAT+TAJD*t; nv = np.array([-TAJD[1], TAJD[0]]); w = float(tajo(c_[0], c_[1])[2]); p = c_+nv*(5.5*math.sin((t-PRO)*.052)*float(smooth(PRO, PRO+22, t))+sg*(w+random.uniform(-.1, .9)))
    rock(p[0], p[1], random.uniform(-.5, .5), random.uniform(.5, 1.3))
for k_ in range(150):
    a = random.random()*TAU; r = 15.5+2.6*math.sin(2*a+.5)+1.7*math.sin(3*a+2)+.9*math.sin(7*a)+random.choice((random.uniform(-1.6, -.6), random.uniform(1.6, 3.6))); x, y = CEN[0]+r*math.cos(a), CEN[1]+r*math.sin(a)
    if abs(a-math.pi) > .35: rock(x, y, float(gz(x, y)) if r > 16 else random.uniform(-.4, .3), random.uniform(.4, 1.5))
for k_ in range(170):                                                # piedras del arroyo
    i = random.randrange(len(AR)); p = AR[i]+np.array([random.gauss(0, .25), random.gauss(0, .25)]); d_ = AR[min(i+1, len(AR)-1)]-AR[max(i-1, 0)]; d_ = d_/np.linalg.norm(d_); sg = random.choice((-1, 1)); p = p+np.array([-d_[1], d_[0]])*sg*random.uniform(.65, 1.15); rock(p[0], p[1], float(gz(p[0], p[1])), random.uniform(.18, .55))
def free(x, y, m):
    """Punto de tierra firme lejos de caminos, agua y obra."""
    if math.hypot(x, y) > float(Rcoast(np.array(math.atan2(y, x))))-7 or in_org(x, y, m) or path_near([x], [y])[0][0] < 1.6+m*.4: return False
    if math.hypot(x-PAT[0], y-PAT[1]) < PRO+2.5+m*.6 or math.hypot(x-PADH[0], y-PADH[1]) < 11+m or cenote(x, y) < 2+m*.3 or laguna(x, y) < 1.2+m*.3 or np.min(np.hypot(AR[:, 0]-x, AR[:, 1]-y)) < 1.2+m*.3 or math.hypot(x-TANK[0], y-TANK[1]) < 7.5+m*.5: return False
    if float(gz(x, y)) < 2.6: return False
    t, n_, w = tajo(x, y); t2, n2 = spine(x, y)
    if (t > 0 and n_ < w+3) or (-2 < t2 < SPL+3 and n2 < 3.4+m*.3) or (abs(x-PARK[0]) < 14+m*.4 and y > PARK[1]-10): return False
    return np.min(np.hypot(AC_[:, 0]-x, AC_[:, 1]-y)) > 1.4+m*.3
for k_ in range(420):
    x, y = random.uniform(-150, 165), random.uniform(-165, 145)
    if free(x, y, 1.5) and float(fbm(x, y, .06, 2)) > -.05: rock(x, y, float(gz(x, y)), random.choice((.25, .4, .5, .8, 1.3)))

# ---------------------------------------------------------------- pinos doblados por el viento (sopla del oeste)
def blocks(x, y):
    for a, c, w in ((PAT+np.array([-24., -46.]), PAT+np.array([20., 30.]), 9), ((-60, 30), (-64, 48), 9), ((-140, -112), (-70, -68), 9), (PAT, SP0, 4)):
        a, c = Vector(tuple(a)), Vector(tuple(c)); p = Vector((x, y)); t = max(0, min(1, (p-a).dot(c-a)/(c-a).length_squared))
        if (p-(a+(c-a)*t)).length < w: return True
    return False
PI = ['arbol_0', 'arbol_1']; GR = ['isla_pasto']*9+['isla_mata_1', 'isla_mata_2']; BU = ['isla_mata_flor', 'isla_mata_2']
pp = []; tries = 0
while len(pp) < 330 and tries < 60000:                               # manchones: densos a sotavento y junto al cenote
    tries += 1; x, y = random.uniform(-150, 165), random.uniform(-165, 145); near = max(math.exp(-((cenote(x, y)-5)/9)**2), .8*math.exp(-((laguna(x, y)-4)/7)**2))
    k_ = float(fbm(x, y, .030, 2))*2.2+.40*float(smooth(-70, 90, x))-.10+.9*near
    if random.random() > k_ or not free(x, y, 3.2) or blocks(x, y) or any(math.hypot(x-a, y-c) < 3.4 for a, c in pp): continue
    pp.append((x, y)); inst(random.choice(PI), x, y, float(gz(x, y))-.12, random.uniform(1.1, 2.0)*(1+.15*near), 'Arboles')
# pasto
xs = rng.uniform(-155, 172, 70000); ys = rng.uniform(-178, 150, 70000); d, _ = path_near(xs, ys); i_ = ((xs+LADO)/STEP).astype(int); j_ = ((ys+LADO)/STEP).astype(int)
ok = (d > 1.7) & (slope[i_, j_] < .55) & (Hf[i_, j_] > 2.0) & (beach[i_, j_] < .45) & (rockm[i_, j_] < .5) & (laguna(xs, ys) > .6) & (np.hypot(xs-PAT[0], ys-PAT[1]) > PRO+1.7) & (np.hypot(xs-PADH[0], ys-PADH[1]) > 9.8) & (np.hypot(xs-TANK[0], ys-TANK[1]) > 6.8)
ts, ns = spine(xs, ys); ok &= ~((ts > -2) & (ts < SPL+3) & (ns < 2.8)) & ~((np.abs(xs-PARK[0]) < 13) & (ys > PARK[1]-9)) & ~((np.hypot(xs-OC[0], ys-OC[1]) < PL1+.8) & (np.abs(np.arctan2(ys-OC[1], xs-OC[0])) < OHALF+.03)) & (fbm(xs, ys, .07, 3) > -.25)
ia = np.where(ok)[0]; ia = [k_ for k_ in ia if np.min(np.hypot(AC_[:, 0]-xs[k_], AC_[:, 1]-ys[k_])) > 1.25]
for n_, k_ in enumerate(ia[::9]): inst(random.choice(BU) if n_ % 17 == 0 else random.choice(GR), xs[k_], ys[k_], float(gz(xs[k_], ys[k_])), random.uniform(1.0, 1.7), 'Pasto')
for k_ in range(260):                                                # tules en la orilla de la laguna
    a = random.gauss(random.choice((.4, 2.6, 4.9)), .42); q = 17+3.2*math.sin(2*a+2.1)+2.6*math.sin(3*a+.4)+1.2*math.sin(5*a+1)+random.uniform(-2.2, 1.0); x, y = LAG[0]+1.18*q*math.cos(a), LAG[1]+q*math.sin(a); inst(random.choice(GR), x, y, max(float(gz(x, y)), LAGZ-.5), (random.uniform(.9, 1.3),)*2+(random.uniform(1.5, 2.4),), 'Pasto')

# ---------------------------------------------------------------- salida para Godot
import json, os
def escribir(out):
    os.makedirs(out, exist_ok=True)
    # Fila por fila de norte a sur, como HeightMapShape3D: z de Godot = -y
    alturas = Hf.T[::-1]; alturas.astype('<f4').tofile(out+'/relieve.bin')
    capas = np.stack([rockm, beach, camino, np.clip(1-smooth(0, 5, np.abs(laguna(X, Y))), 0, 1)], -1).transpose(1, 0, 2)[::-1]
    np.clip(capas*255, 0, 255).astype('u1').tofile(out+'/suelo.bin')
    datos = {'lado': LADO, 'centro_patio': PAT.tolist(), 'cenote': CEN.tolist(), 'laguna': LAG.tolist(), 'laguna_y': LAGZ, 'aljibe': [*TANK.tolist(), TANKZ], 'organo': [*OC.tolist(), STEP0, STEP1, PL1, OHALF],
             'aro': AROC.tolist(), 'muelle': [*(DKU*DKR).tolist(), DOCK], 'puente': [float(cx_[0]), float(cx_[1]), float(zb)], 'helipuerto': [*PADH.tolist(), 9.83], 'patio': [PRO, PRI, PTOP, PFLO, PG0, PG1, TAJ],
             'estacionamiento': PARK.tolist(), 'calzada': [float(cx), float(y0), float(y1)], 'caminos': [[[round(float(a), 2), round(float(b), 2), round(float(c), 2)] for (a, b), c in zip(P[::6].tolist()+[P[-1].tolist()], PH[i][::6].tolist()+[float(PH[i][-1])])] for i, P in enumerate(PATHS)],
             'acequia': [[round(float(q), 2) for q in (*p, z)] for p, z in zip(AC_[::8], za[::8])], 'arroyo': [[round(float(q), 2) for q in (*p, z)] for p, z in zip(AR[::6], zr[::6])], 'lugares': LUGARES}
    json.dump(datos, open(out+'/lugares.json', 'w'), separators=(',', ':'))
    for nombre, c in COL.items():
        if not c.objects: continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in c.objects: o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f'{out}/{nombre.lower()}.glb', export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_materials='EXPORT', export_animations=False, export_image_format='NONE')
        print(nombre, sum(len(o.data.loop_triangles) or (o.data.calc_loop_triangles() or len(o.data.loop_triangles)) for o in c.objects), 'triangulos')
    print({k: len(v) for k, v in LUGARES.items()})
if __name__ == '__main__': escribir(sys.argv[-1])
