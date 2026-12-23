"""Acabados traseros de las hileras, visibles al bajar al Agua y desde el aire."""
from colonial_piezas import Muro


def traspatio(M, x0, x1, y, pisos, h, techo):
    paño = Muro((x1,y),(x0,y))
    f = paño.p
    w = x1-x0
    for k in range(pisos):
        for u in (w*.25,w*.75):
            z = k*h+.92
            if M.det<2:
                M.cara([f(u+a,.023,z+b) for a,b in [(-.76,-.13),(.76,-.13),(.76,1.49),(-.76,1.49)]],'moldura',paño.n3)
                M.caja(f,(u,.11,z-.08),(1.63,.25,.15),'cantera',0,('atras',))
            M.cara([f(u+a,.047,z+b) for a,b in [(-.61,0),(.61,0),(.61,1.34),(-.61,1.34)]],'vidrio',paño.n3)
            if not M.det:
                for s in (-1,1):
                    M.caja(f,(u+s*.91,.065,z+.66),(.43,.105,1.46),'madera',0,('atras',))
                M.caja(f,(u,.07,z+.67),(.062,.064,1.35),'moldura')
    if M.det<2:
        M.caja(f,(w/2,.045,.31),(w,.10,.63),'piedra',0,('atras','abajo'))
        if pisos>1:
            M.caja(f,(w/2,.068,h),(w,.15,.18),'cantera',0,('atras',))
        M.barra(f(.28,.11,-.45),f(.28,.11,pisos*h-.19),.067,'metal',5)
    if techo=='teja' and w>6.7:
        z = pisos*h
        M.caja(f,(w*.73,-2.3,z+1.29),(.75,.72,1.94),'ladrillo')
        if M.det<2:
            M.caja(f,(w*.73,-2.3,z+2.30),(.97,.94,.18),'cantera')
