"""Variantes para lotes angostos, reutilizan la planta de las hileras."""
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_canada as c
from cubiertas import pieza
from colonial_piezas import Muro, cuatro_aguas, dos_aguas


@c.modelo(7.4,8.4,'hilera')
def tira_mansarda(m,r):
    """Terraza con estudio retranqueado a cuatro aguas y pretil bajo."""
    h = c.volumen(m,-3.7,-3.8,3.7,4.2,0,2,'muro',
        [(x,k,1.18,1.62,.68,'marco') for x in (1.38,3.69,6.02) for k in range(2) if x!=3.69 or k],
        *[[(x,k,1.04,1.31,.85,'marco') for x in (1.45,5.72) for k in range(2)]]*2,
        atras=[(x,k,1.23,1.36,.9,'marco') for x in (1.34,3.69,6.) for k in range(2)],
        zocalo_='mamposteria',pret=.61)
    calle = Muro((-3.7,-3.8),(3.7,-3.8))
    c.puerta(m,calle,3.69,1.48,2.36,'verde')
    c.balcon_g(m,calle,.53,6.84,c.H,.57)
    c.volumen(m,-2.86,-.67,1.73,3.76,h,1,'segunda',
        [(1.06,0,1.08,2.11,.08,'marco'),(3.21,0,1.36,1.22,.92,'marco')],
        [(1.92,0,1.1,1.16,.96,'marco')],[(1.92,0,1.1,1.16,.96,'marco')],
        atras=[(1.85,0,1.19,1.34,.9,'marco')],alto=2.55,pret=0)
    cuatro_aguas(m,-2.86,1.73,-.67,3.76,h+2.55,1.59,.38)
    if m.det<2:
        c.macetas(m,-2.86,1.06,-3.29,h,4,.88)
        c.tinaco_g(m,2.59,2.44,h,.17)
        c.bugambilia(m,calle,.45,1.31,1.45,4.7,r)


@c.modelo(7.,8.4,'hilera')
def tira_fogon(m,r):
    """Una planta y corredor a lo ancho con chimenea de ladrillo."""
    h = c.volumen(m,-3.5,-2.37,3.5,4.2,0,1,'segunda',
        [(x,0,1.32,1.44,.86,'marco') for x in (3.42,5.72)],
        *[[(x,0,1.,1.29,.93,'marco') for x in (1.53,5.04)]]*2,
        atras=[(x,0,1.37,1.25,.95,'marco') for x in (1.2,5.8)],zocalo_='piedra',pret=0,alto=3.45)
    calle = Muro((-3.5,-2.37),(3.5,-2.37))
    c.puerta(m,calle,1.32,1.3,2.37,'madera')
    dos_aguas(m,-3.5,3.5,-2.37,4.2,h,1.09,.33,.09,'muro')
    for x in (-3.18,-.97,1.11,3.18):
        pieza(m,x,-3.89,.73,.17,.17,4.04,'madera')
    m.cara([(-3.51,-4.26,2.61),(3.51,-4.26,2.61),(3.51,-2.31,3.24),(-3.51,-2.31,3.24)],'teja_v',(0,-.3,1))
    pieza(m,0,-3.89,2.63,7.01,.17,.2,'duela')
    pieza(m,1.48,2.39,4.12,.82,.95,2.69,'ladrillo')
    pieza(m,1.48,2.39,5.48,1.05,1.18,.23,'cantera')
    if m.det<2:
        c.macetas(m,.23,2.82,-3.29,.07,3,1.06)
        c.bugambilia(m,calle,6.5,.05,.85,2.6,r)


if __name__ == '__main__':
    c.bu.main()
