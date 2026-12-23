"""Cubiertas que conservan el perímetro de las fachadas de la Calle del Agua."""
from math import cos, sin, pi
from build_modernas import MARCO
from colonial_piezas import pretil


def pieza(m, x,y,z, w,d,h, color):
    m.caja(MARCO, (x,y,z), (w,d,h), color, 0, ('abajo',))


def mirador(m, p, z):
    # Tambor octagonal, linternilla y nervaduras de cobre.
    m.tapa(p,z,'azotea')
    pretil(m,p,z,.37,'cantera',True,.17,'moldura')
    n = 12 if m.det < 2 else 8
    m.torno((0,0,z),[(1.89,0),(1.89,.26),(1.66,.26),(1.66,1.28),(1.84,1.28),(1.84,1.46),(0,1.46)],n,'cantera')
    arco = [(1.86,1.43),(1.76,1.99),(1.48,2.54),(.98,3.03),(.34,3.31),(0,3.38)]
    m.torno((0,0,z),arco,n,'verdigris')
    if m.det<2:
        for k in range(n):
            a = k*2*pi/n
            for (r,h),(s,j) in zip(arco,arco[1:]):
                m.barra((r*cos(a),r*sin(a),z+h),(s*cos(a),s*sin(a),z+j),.045,'bronce',4)
            b = a+pi/n
            m.cara([(1.615*cos(b)-u*sin(b),1.615*sin(b)+u*cos(b),z+h)
                    for u,h in [(-.21,.37),(.21,.37),(.21,1.03),(0,1.19),(-.21,1.03)]],'vidrio',(cos(b),sin(b),0))
    m.torno((0,0,z+3.29),[(.29,0),(.24,.41),(.33,.45),(0,.87)],8,'cobre')


def terraza(m,p,z):
    m.tapa(p,z,'duela')
    pretil(m,p,z,.64,'muro',True,.14,'cantera')
    # Lona suspendida entre vigas altas, con una flecha al centro.
    for x in (-2.87,1.32):
        for y in (-1.36,1.75):
            pieza(m,x,y,z+1.28,.14,.14,2.56,'madera')
        pieza(m,x,.19,z+2.54,.16,3.58,.16,'madera')
    for i in range(9):
        y = -1.51+i*.39
        mat = 'tela_ocre' if i%2 else 'blanco'
        for a,b in [((-3,2.63),(-.78,2.28)),((-.78,2.28),(1.44,2.63))]:
            cara = [(a[0],y,z+a[1]),(b[0],y,z+b[1]),(b[0],y+.39,z+b[1]),(a[0],y+.39,z+a[1])]
            m.cara(cara,mat,(0,0,1))
            if m.det<2:
                m.cara(cara,mat,(0,0,-1))
    if m.det<2:
        for y in (-1,1.18):
            pieza(m,2.66,y,z+.29,1.14,1.27,.58,'barro')
            m.torno((2.66,y,z+.56),[(.54,0),(.73,.28),(.58,.81),(.27,1.09),(0,1.1)],7,'hoja')
        for x in (-1.92,.35):
            m.torno((x,.18,z),[(.18,0),(.13,.77),(.58,.77),(.58,.87),(0,.87)],8,'madera')
            for y in (-.73,1.09):
                pieza(m,x,y,z+.25,.84,.42,.5,'tela_azul')


def boveda(m,p,z):
    m.tapa(p,z,'azotea')
    n = 10 if not m.det else 6
    for s in (-1,1):
        y = 2.48*s
        perfil = [(2.77*cos(i*pi/n),y,z+1.64*sin(i*pi/n)) for i in range(n+1)]
        m.cara(perfil,'moldura',(0,s,0))
        if m.det<2:
            m.cara([(.51*cos(2*pi*i/12),y+s*.016,z+.77+.51*sin(2*pi*i/12)) for i in range(12)],'vidrio',(0,s,0))
        if s>0:
            for a,b in zip(perfil,perfil[1:]):
                m.cara([a,b,(b[0],-y,b[2]),(a[0],-y,a[2])],'barro',((a[0]+b[0])*.5,0,a[2]+b[2]-2*z))
                if m.det<2:
                    for yy in (-y,0,y):
                        m.barra((a[0],yy,a[2]),(b[0],yy,b[2]),.096,'cantera',4)


def taller(m,p,z):
    m.tapa(p,z,'azotea')
    pretil(m,p,z,.38,'cantera',True,.13,'moldura')
    for y in (-1.77,.02):
        a,b = y,y+1.76
        m.cara([(-2.2,a,z+.24),(2.2,a,z+.24),(2.2,b,z+1.28),(-2.2,b,z+1.28)],'lamina',(0,-1,1))
        m.cara([(-2.2,b,z),(2.2,b,z),(2.2,b,z+1.28),(-2.2,b,z+1.28)],'vidrio',(0,1,0))
        for s in (-1,1):
            x = 2.2*s
            m.cara([(x,a,z+.24),(x,b,z+.24),(x,b,z+1.28)],'moldura',(s,0,0))
        if m.det<2:
            pieza(m,0,b,z+1.29,4.58,.15,.13,'moldura')


TECHOS = {'torre':mirador,'cafe':terraza,'arcada':boveda,'taller':taller}

def ladera(m,x0,x1,y0,y1,z,n,tipo,mat):
    from colonial_piezas import cuatro_aguas
    x = (x0+x1)*.5
    w = x1-x0
    if tipo=='teja' and n==1 and x < -1.0:
        cuatro_aguas(m,x0+.28,x1-.28,y0,y1,z,1.47,.29)
        return True
    if tipo=='teja' and n==2 and abs(x)<.01:
        # Galería escalonada, pérgola de vigas y macetones sobre el muro que da al valle.
        pretil(m,[(x0,y0),(x1,y0),(x1,y1),(x0,y1)],z,.65,mat,True,.14,'cantera')
        for u in (x0+.53,x-.25):
            for v in (y0+.74,y1-1.6):
                pieza(m,u,v,z+1.26,.17,.17,2.52,'madera')
            pieza(m,u,-.21,z+2.52,.18,6.36,.18,'madera')
        for j in range(10 if m.det<2 else 5):
            pieza(m,x-1.72,y0+.68+j*(.66 if m.det<2 else 1.48),z+2.68,3.91,.29 if m.det<2 else .73,.19,'duela')
        for y in (-2.65,.45):
            pieza(m,x+2.56,y,z+.36,1.12,1.48,.71,'barro')
            m.torno((x+2.56,y,z+.69),[(.46,0),(.77,.43),(.6,1.04),(0,1.32)],7,'hoja')
        return True
    if tipo=='teja' and n==3:
        # Cumbrera perpendicular a la calle y óculos en los dos hastiales.
        for a in (-1,1):
            u = x + a*(w*.5+.06)
            m.cara([(u,y0-.24,z),(u,y1+.24,z),(x,y1+.24,z+2.42),(x,y0-.24,z+2.42)],'teja',(a,0,1))
            y = y0 if a<0 else y1
            m.cara([(x0,y,z),(x1,y,z),(x,y,z+2.43)],mat,(0,a,0))
            if m.det<2:
                for d,r,color in ((.022,.72,'moldura'),(.047,.52,'vidrio')):
                    m.cara([(x+r*cos(i*pi/6),y+d*a,z+.99+r*sin(i*pi/6)) for i in range(12)],color,(0,a,0))
        m.barra((x,y0-.25,z+2.43),(x,y1+.25,z+2.43),.113,'barro',5)
        return True
    if tipo=='agua' and x1>10:
        # Bastidor de un colector solar siguiendo la pendiente, con remate de aluminio.
        for i in range(3):
            a = x0+.78+i*1.71
            for hueco,desfase,color in [(0,.069,'cantera'),(.075,.094,'tela_azul')]:
                m.cara([(u,v,z+1.8*(v-y0+.5)/(y1-y0+.5)+desfase) for u,v in
                        [(a+hueco,-2+hueco),(a+1.64-hueco,-2+hueco),(a+1.64-hueco,1.2-hueco),(a+hueco,1.2-hueco)]],
                       color,(0,-.2,1))
    return False

