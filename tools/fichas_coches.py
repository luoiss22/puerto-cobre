"""Escribe assets/vehicles/*.tres: medidas, conducción, pinturas de fábrica y variantes de cada coche.

Los nombres de archivo viejos (blue-sedan-car, compact-cargo-van...) se conservan porque los scripts
de la ciudad y de las islas piden los coches por ellos.
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(RAIZ, "assets", "vehicles")
NEUTROS = "e8e8e4 a9b0b3 5a6066 1c1f23"
# archivo: modelo, nombre en el juego, (ancho, alto, largo), radio de rueda, masa, velocidad, aceleración, pinturas
FICHAS = {
    "electrico": ("electrico", "VOLTIO", (1.93, 1.4, 4.6), .345, 1950, 41.0, 24.0, NEUTROS + " 0c4550 6d2028 2f4a3c"),
    "sedan_sport": ("sedan_sport", "SOMBRA S", (1.92, 1.45, 4.81), .345, 1620, 43.5, 22.4, "4a5057 1c1f23 e8e8e4 27365c 7d1a22"),
    "suv": ("suv", "NÁCAR", (1.99, 1.84, 4.97), .39, 2050, 36.5, 17.8, NEUTROS + " b9a684 3c5f86 5c2a2c 34463a"),
    "limusina": ("limusina", "IMPERIAL", (1.96, 1.64, 5.49), .39, 2350, 38.0, 16.5, "b3a68c 1c1f23 e8e8e4"),
    "compacto": ("compacto", "PULGA", (1.66, 1.5, 3.6), .29, 900, 31.0, 19.5, "90c2b4 e8dcc0 d9a441 b4473a 6f93b0 e8e8e4"),
    "superdeportivo": ("superdeportivo", "RELÁMPAGO", (1.99, 1.14, 4.46), .33, 1420, 49.0, 27.0, "e4a80f c23b1e 1c1f23 e8e8e4"),
    "pickup": ("pickup", "ARRIERO", (1.9, 1.94, 5.63), .405, 2250, 34.0, 16.0, NEUTROS + " 0f3a86 7d1a22 4c5a3a b9a684"),
    "pickup_todoterreno": ("pickup_todoterreno", "ARRIERO 4X4", (1.9, 2.01, 5.63), .405, 2350, 34.5, 16.4, "8a7d66 1c1f23 a8501f 4c5a3a"),
    "camion": ("camion", "CARGA COSTA", (2.18, 3.3, 6.65), .42, 4000, 26.0, 10.5, "14213f 7d1a22 e8e8e4 2f4a3c"),
    "camion_comida": ("camion_comida", "ANTOJITOS", (2.27, 2.85, 6.52), .4, 3400, 25.0, 10.5, "0c4550 a8501f d9a441 7d1a22"),
    "ambulancia": ("ambulancia", "AMBULANCIA", (2.12, 2.94, 6.57), .345, 3100, 36.0, 15.5, ""),
    "patrulla": ("patrulla", "PATRULLA", (1.88, 1.6, 5.05), .345, 1700, 43.0, 22.5, ""),
    "swat": ("swat", "FUERZAS ESPECIALES", (1.99, 1.84, 4.97), .39, 2400, 38.5, 19.0, ""),
    "ejercito": ("ejercito", "EJÉRCITO", (1.9, 2.16, 4.81), .405, 2600, 36.0, 17.5, ""),
    "blue-sedan-car": ("sedan", "COSTA S", (1.89, 1.49, 5.01), .345, 1560, 40.3, 20.0, NEUTROS + " 3c5f86 6d2028 b9a684"),
    "brown-hatchback-car": ("hatchback", "BAHÍA", (1.86, 1.5, 4.22), .325, 1150, 35.1, 23.8, "a8141c e8e8e4 a9b0b3 27365c d98a1f 2f6d73"),
    "compact-cargo-van": ("van", "FURGÓN COSTA", (2.06, 2.61, 5.97), .345, 2400, 29.9, 15.0, "dcdedb a9b0b3 1c1f23 3c5f86"),
    "yellow-taxi-cab": ("taxi", "TAXI COBRE", (1.89, 1.49, 5.01), .345, 1580, 36.4, 20.0, ""),
    "cobre_gt": ("cobre_gt", "COBRE GT", (1.89, 1.25, 4.34), .335, 1350, 42.0, 23.0, ""),
    "grand-tourer": ("bahia_gt", "BAHÍA GT", (1.95, 1.32, 4.78), .355, 1580, 44.2, 21.2, ""),
    "muscle-coupe": ("brasa_v8", "BRASA V8", (1.96, 1.36, 4.87), .35, 1700, 42.9, 22.5, ""),
    "boxy-off-roader": ("sierra", "SIERRA 4X4", (1.9, 2.16, 4.81), .405, 2150, 33.8, 16.2, ""),
}
# archivo: (peso propio, variantes). Repetir una la hace salir más
VARIANTES = {
    "blue-sedan-car": (4, ["electrico", "electrico", "sedan_sport", "sedan_sport", "suv", "suv", "suv", "limusina", "superdeportivo"]),
    "brown-hatchback-car": (3, ["compacto", "compacto", "suv"]),
    "compact-cargo-van": (2, ["pickup", "pickup", "pickup_todoterreno", "camion", "camion_comida"]),
}

for archivo, (modelo, titulo, caja, radio, masa, tope, acel, pinturas) in FICHAS.items():
    peso, otras = VARIANTES.get(archivo, (1, []))
    distintas = sorted(set(otras))
    t = '[gd_resource type="Resource" script_class="VehicleDefinition" format=3]\n\n'
    t += '[ext_resource type="Script" path="res://scripts/vehicle_definition.gd" id="1"]\n'
    t += '[ext_resource type="PackedScene" path="res://assets/vehicles/coches/%s.glb" id="2"]\n' % modelo
    for v in distintas:
        t += '[ext_resource type="Resource" path="res://assets/vehicles/%s.tres" id="%s"]\n' % (v, v)
    t += '\n[resource]\nscript = ExtResource("1")\ntitle = "%s"\nmodel = ExtResource("2")\ndetail_range = 32.0\n' % titulo
    t += "collision_size = Vector3(%s, %s, %s)\nwheel_radius = %s\ntop_speed = %s\nacceleration = %s\nmass_kg = %s\n" % (*caja, radio, tope, acel, float(masa))
    if otras:
        t += "peso = %d\nvariantes = Array[ExtResource(\"1\")]([%s])\n" % (peso, ", ".join('ExtResource("%s")' % v for v in otras))
    if pinturas:
        n = []
        for h in pinturas.split():
            n += ["%.4f" % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)] + ["1"]
        t += "pinturas = PackedColorArray(%s)\n" % ", ".join(n)
    with open(os.path.join(D, archivo + ".tres"), "w", encoding="utf-8", newline="\n") as f:
        f.write(t)
print("fichas", len(FICHAS))
