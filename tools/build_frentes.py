"""Frentes de la ampliación. Blender en modo background, -- carpeta con el catálogo de urbanas."""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_canada as c
import build_urbanas as bu
from colonial_piezas import Muro, V, pared, vano, moldura, toldo, contorno

bu.MODELOS.clear()


def cubierta(M, planta, h, pico, mat, vuelo):
    # Faldones con alero y sofito. El ochavo llega también al tejado.
    dx = max(x for x, y in planta)
    dy = max(y for x, y in planta)
    borde = [(x * (1 + vuelo / dx), y * (1 + vuelo / dy)) for x, y in planta]
    z = h - .09
    for i, a in enumerate(borde):
        b = borde[(i+1) % len(borde)]
        mu = Muro(a, b)
        M.cara([(*a,z), (*b,z), (0,0,h+pico)], mat, (0,0,1))
        if M.det < 2:
            M.cara([(*a,z-.13), (*b,z-.13), (*b,z), (*a,z)], 'madera', mu.n3)
            M.cara([(*a,z-.13), (*b,z-.13), (*planta[(i+1)%len(borde)],z-.13), (*planta[i],z-.13)], 'duela', (0,0,-1))
            M.barra((*a,z+.02), (0,0,h+pico), .055, 'barro' if mat=='teja' else 'madera', 4)


def fachada(M, r, mu, k, frente, tipo):
    n = max(1, round(mu.l / 2.45))
    z = k * 3.28
    vanos = []
    for i in range(n):
        puerta = frente and not k and i == n-1
        vidriera = frente and not k and tipo in ('cafe', 'lonja') and not puerta
        arco = 'medio' if frente and tipo in ('torre','arcada','lonja') else 'rebajado' if frente else ''
        v = V(u=mu.l*(i+.5)/n, z=z+(.01 if puerta else .75 if not k else .54),
              w=min(mu.l/n-.68, 1.66 if vidriera else 1.18 if frente else .98),
              h=2.72 if puerta else 2.03 if frente else 1.51, arco=arco,
              t='puerta_vidrio' if puerta else 'ventana', marco='moldura', jamba=.125)
        if puerta:
            bu.entra(M, mu, v.u, v.w)
        vanos.append(v)
    if not M.det and frente:
        pared(M, mu, z, z+3.28, vanos, 'muro')
        for v in vanos:
            vano(M, mu, v, r)
    else:
        f = mu.p
        M.cara([f(0,0,z),f(mu.l,0,z),f(mu.l,0,z+3.28),f(0,0,z+3.28)], 'muro', mu.n3, ao=[.83,.83,.68,.68])
        for v in vanos:
            if M.det < 2:
                M.cara([f(u,.022,h) for u,h in contorno(V(u=v.u,w=v.w+.24,z=v.z-.08,h=v.h+.23,arco=v.arco),5)], 'moldura', mu.n3)
                M.caja(f,(v.u,.075,v.z-.06),(v.w+.38,.19,.13),'cantera',0,('atras',))
            M.cara([f(u,.052,h) for u,h in contorno(v,4)],'vidrio' if v.z>.1 else 'madera',mu.n3)
            if not M.det:
                for s in (-1,1):
                    M.caja(f,(v.u+s*.72,.067,v.z+.75),(.28,.10,1.6),'madera',.014,('atras',))
                M.caja(f,(v.u,.075,v.z+.75),(.06,.06,1.52),'duela')
    if not k and M.det < 2:
        ancho = mu.l if not frente else vanos[-1].u-vanos[-1].w/2-.16
        M.caja(mu.p,(ancho/2,.016,.24),(ancho,.065,.48),'piedra',0,('atras','abajo'))
    if frente and k==1 and M.det<2:
        c.balcon_g(M,mu,.12,mu.l-.12,z,.67)


def casa(M,r,w,d,n,tipo,alta=False):
    a,b = w/2,d/2
    ch = min(a*.47,1.32) if tipo in ('torre','cafe','lonja') else .2
    P = [(-a+ch,-b),(a-ch,-b),(a,-b+ch),(a,b),(-a,b),(-a,-b+ch)]
    bu.base(M,P,'piedra')
    h = 3.28*n
    M.solidos.append((P,0,h))
    for i,p in enumerate(P):
        mu = Muro(p,P[(i+1)%len(P)])
        for k in range(n):
            if mu.l>1.95:
                fachada(M,r,mu,k,i==0,tipo)
            elif k==0:
                M.cara([(*p,0),(*P[(i+1)%len(P)],0),(*P[(i+1)%len(P)],h),(*p,h)],'cantera' if ch<.5 else 'segunda',mu.n3)
                if ch>.5 and M.det<2:
                    for j in range(n):
                        c.ventana(M,mu,mu.l/2,j*3.28+.92,.74,1.44)
    if M.det<2:
        for k in range(1,n+1):
            moldura(M,P,k*3.28-.24,[(0,0),(.11,.035),(.13,.14),(0,.17)],'moldura',True)
    fr = Muro(*P[:2])
    if tipo in ('cafe','lonja','taller') and M.det<2:
        toldo(M,fr,0,fr.l,2.91,1.12,'tela_azul' if tipo=='lonja' else 'acento')
    if not M.det:
        if n>=2:
            c.macetas(M,-fr.l*.44,fr.l*.44,-b-.35,3.275,4,.93)
            c.bugambilia(M,fr,.36,2.65,1.14,2.43,r)
        if tipo=='cafe':
            c.bugambilia(M,fr,fr.l-.26,1.04,1.15,3.1,r)
        if tipo=='torre':
            c.bajante(M,fr,fr.l-.15,0,h-.16)
        if tipo in ('cafe','taller'):
            M.caja(fr.p,(fr.l*.5,.09,3.02),(fr.l-.08,.18,.48),'tela_azul',.025)
    if tipo=='lonja':
        # Sombra corta en los costados del mercado.
        for i in (2,4):
            lateral = Muro(P[i],P[i+1])
            if M.det<2:
                toldo(M,lateral,.12,lateral.l-.12,2.78,.72,'tela_azul')
    if alta:
        from cubiertas import TECHOS
        TECHOS[tipo](M,P,h)
        return
    if tipo=='taller':
        M.tapa(P,h,'azotea')
        c.pretil(M,P,h,.32,'muro',True,.14,'moldura')
        if M.det<2:
            c.tendedero(M,-a+.34,a-.34,-b+.8,h,r)
            c.tinaco_g(M,a-.9,b-.88,h+.01)
    else:
        cubierta(M,P,h,2.12 if tipo=='torre' else 1.16,'teja',.29)
        if tipo=='torre':
            M.torno((0,0,h+2.01),[(.16,0),(.21,.15),(.08,.36),(0,.74)],8,'bronce')


def registrar(nombre,w,d,n,tipo):
    def construir(M,r):
        casa(M,r,w,d,n,tipo)
    bu.MODELOS['pc_'+nombre]=(construir,w,d,('frente',))
    if tipo != 'lonja':
        def alta(M,r):
            casa(M,r,w,d,n,tipo,True)
        bu.MODELOS['pc_alta_'+nombre]=(alta,w,d,('frente',))


registrar('reloj',6.7,5.6,3,'torre')
registrar('neveria',7.8,5.2,2,'cafe')
registrar('taller',4.8,4.2,1,'taller')
registrar('arqueria',5.6,4.8,2,'arcada')

def corredor(M,r,w,d,playa,alto,patio):
    # Terraza delantera. Los pilares son sólo visuales y quedan adentro del solar.
    a,b = w/2,d/2
    y = -b+1.66
    z = alto*3.08
    mat = 'duela' if playa else 'muro'
    c.volumen(M,-a,y,a,b,0,alto,mat,
        [(u,k,1.28,1.46,.86,'marco') for u in (1.36,w-1.36) for k in range(alto)],
        *[[(u,k,1.,1.33,.96,'marco') for k in range(alto) for u in (1.46,b*2-3.)]]*2,
        atras=[(w*q,k,1.28,1.32,.9,'marco') for k in range(alto) for q in (.24,.74)],
        zocalo_='concreto' if playa else 'acento',pret=0,alto=3.08)
    fr = Muro((-a,y),(a,y))
    c.puerta(M,fr,a,1.54,2.35,'tela_azul' if playa else 'madera')
    for k in range(1,alto):
        c.ventana(M,fr,a,k*3.08+.12,1.32,2.21)
    if playa:
        # Techo de palma, dos capas solapadas.
        cubierta(M,[(-a,-b),(a,-b),(a,b),(-a,b)],z,2.04,'palma',.41)
        if M.det<2:
            cubierta(M,[(-a*.73,-b*.73),(a*.73,-b*.73),(a*.73,b*.73),(-a*.73,b*.73)],z+.42,1.84,'palma',.22)
    else:
        c.dos_aguas(M,-a,a,-b,b,z,1.74,.44,.22,'moldura')
        if M.det<2:
            M.caja(c.MARCO,(a-1.,.68,z+1.54),(.78,.69,1.65),'ladrillo')
            M.caja(c.MARCO,(a-1.,.68,z+2.39),(.98,.89,.16),'cantera')
    if M.det<2:
        for i in range(4):
            x = (a-.26)*(i/1.5-1)
            M.barra((x,-b+.22,-1.6),(x,-b+.22,z),.105,'madera',6)
            for s in (-1,1):
                if 0<=i+s<=3:
                    M.barra((x,-b+.22,z-.82),(x+s*.62,-b+.22,z-.21),.067,'madera',4)
        M.caja(c.MARCO,(0,-b+.22,z-.21),(w,.2,.24),'madera')
        M.caja(c.MARCO,(0,-b+.81,z-.06),(w,1.74,.12),'duela')
        if alto==2:
            c.balcon_g(M,fr,.06,w-.06,3.08,1.42)
        if patio:
            c.bugambilia(M,fr,.23,.22,1.3,2.6,r)
        if playa:
            c.toldo(M,fr,.31,w-.31,2.69,1.79,'tela_azul')



def solar(nombre,w,d,playa,n,patio):
    def construir(M,r):
        corredor(M,r,w,d,playa,n,patio)
    bu.MODELOS['pc_'+nombre]=(construir,w,d,('frente',))


solar('posada',9.2,8.2,True,2,True)
solar('palmar',7.4,7.5,True,1,False)
solar('horno',8.4,7.6,False,1,True)
solar('casona',10.6,8.4,False,2,False)
registrar('lonja',9.4,6.2,1,'lonja')

if __name__=='__main__':
    bu.main()
