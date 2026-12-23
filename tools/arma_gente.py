"""Viste el esqueleto de Luis con los cuerpos de Microsoft Rocketbox (MIT) y escribe assets/gente/.

Los huesos conservan el nombre, la jerarquía y los ejes de luis.glb: con eso sirven tal cual los
clips, el golpe, la pose de apuntar y la de manejar. Los largos son los de cada cuerpo.

Uso: python tools/arma_gente.py CARPETA_DE_TRABAJO
La carpeta trae descargas/rocketbox (texturas) y listos/crudo (mallas que saca rb_dump.py de Blender).
"""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TRABAJO = sys.argv[1]
CRUDO = os.path.join(TRABAJO, "listos", "crudo")
TEXTURAS = os.path.join(TRABAJO, "descargas", "rocketbox", "gente")
SALIDA = os.path.join(RAIZ, "assets", "gente")
FUENTE = os.path.join(RAIZ, "assets", "fonts", "barlow-condensed.ttf")
JUGADOR = "Male_Adult_07"
UNIFORMES = {"policia": "Police_Male_01", "detective": "Police_Male_07", "swat": "Police_Male_02", "ejercito": "Military_Male_03"}
CIVILES = {
    "mujer_blusa": "Female_Adult_01", "hombre_polo": "Male_Adult_01", "mujer_morado": "Female_Adult_03", "hombre_chamarra": "Male_Adult_04",
    "mujer_playera": "Female_Adult_08", "hombre_gorra": "Wood_Male_01", "mujer_falda": "Female_Party_02", "hombre_pants": "Male_Adult_10",
    "hombre_rojo": "Male_Adult_06", "mujer_verde": "Female_Adult_17", "hombre_camisa": "Business_Male_06", "mujer_vestido": "Female_Adult_11",
    "hombre_obrero": "Construction_Male_07", "mujer_traje": "Business_Female_01", "hombre_negro": "Male_Adult_09", "mujer_deporte": "Sports_Female_02",
    "hombre_mezclilla": "Male_Adult_12", "mujer_cafe": "Female_Adult_07", "hombre_sueter": "Male_Adult_02", "mujer_chaleco": "Female_Adult_13",
    "hombre_chaleco": "Male_Adult_05", "mujer_abrigo": "Female_Adult_14", "hombre_formal": "Male_Adult_14", "hombre_azul": "Male_Adult_16",
    "hombre_sport": "Male_Adult_17", "hombre_sudadera": "Male_Adult_20", "hombre_verde": "Male_Adult_11", "mujer_medica": "Medical_Female_01",
}


def matriz(n):
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    s = n.get("scale", [1, 1, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(s)
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def giro_entre(a, b):
    """Giro más corto que lleva la dirección a a la dirección b."""
    a = a / np.linalg.norm(a)
    b = b / np.linalg.norm(b)
    v = np.cross(a, b)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1.0 + a @ b)


class Esqueleto:
    """El de luis.glb: nodos, orientación de cada hueso en reposo y dirección de los brazos."""

    def __init__(self):
        b = open(os.path.join(RAIZ, "assets", "models", "pedestrian.glb"), "rb").read()
        largo = struct.unpack("<I", b[12:16])[0]
        self.doc = json.loads(b[20:20 + largo])
        self.bin = b[20 + largo + 8:]
        n = self.doc["nodes"]
        self.padre = {c: i for i, x in enumerate(n) for c in x.get("children", [])}
        self.mundo = {}
        for i in range(len(n)):
            self.global_(i)
        self.i = {x.get("name"): i for i, x in enumerate(n)}
        self.huesos = self.doc["skins"][0]["joints"]
        self.arm = self.i["HumanArmature"]

    def global_(self, i):
        if i not in self.mundo:
            m = matriz(self.doc["nodes"][i])
            self.mundo[i] = self.global_(self.padre[i]) @ m if i in self.padre else m
        return self.mundo[i]

    def pos(self, nombre):
        return self.mundo[self.i[nombre]][:3, 3]

    def rot(self, nombre):
        m = self.mundo[self.i[nombre]][:3, :3]
        return m / np.linalg.norm(m, axis=0)


LADOS = {"L": "L", "R": "R"}


def destino(h):
    """Reparto de cada hueso de Rocketbox entre los de Luis."""
    h = h.replace("Bip01 ", "")
    fijo = {"Pelvis": [("Hips", 1)], "Spine": [("Abdomen", 1)], "Spine1": [("Abdomen", .45), ("Torso", .55)], "Spine2": [("Torso", 1)], "Neck": [("Neck", 1)]}
    if h in fijo:
        return fijo[h]
    if h[:2] in ("L ", "R "):
        s, r = h[0], h[2:]
        for clave, hueso in (("Clavicle", "Shoulder"), ("UpperArm", "UpperArm"), ("Forearm", "LowerArm"), ("Hand", "Palm"), ("Thigh", "UpperLeg"), ("Calf", "LowerLeg"), ("Foot", "Foot"), ("Toe", "Foot")):
            if r.startswith(clave):
                return [(hueso + "." + s, 1)]
        if r == "Finger0":
            return [("Thumb1." + s, 1)]
        if r.startswith("Finger0"):
            return [("Thumb2." + s, 1)]
        if r.startswith("Finger"):
            return [("Fingers." + s, 1)]
    return [("Head", 1)]


def articulaciones(z, esq):
    """Posición y giro de cada hueso: 'reposo' con los brazos en T, como Luis, y 'malla' como venía."""
    nombres = list(z["huesos"])
    cab = z["cab"] * np.array([-1.0, 1.0, -1.0])
    p = lambda h: cab[nombres.index("Bip01 " + h)]
    cadera = p("L Thigh")[1]
    malla = {"Bone": esq.pos("Bone"), "Body": np.array([0.0, cadera - 0.013, -0.083]), "Hips": np.array([0.0, cadera - 0.076, -0.039]),
        "Abdomen": p("Spine"), "Torso": (p("Spine1") + p("Spine2")) * 0.5, "Neck": p("Neck"), "Head": p("Head")}
    for s in "LR":
        base = np.mean([p("%s Finger%d" % (s, k)) for k in (1, 2, 3, 4)], axis=0)
        malla.update({"Shoulder." + s: p(s + " Clavicle"), "UpperArm." + s: p(s + " UpperArm"), "LowerArm." + s: p(s + " Forearm"), "Palm." + s: p(s + " Hand"),
            "MiddleHand." + s: p(s + " Hand") * 0.4 + base * 0.6, "Fingers." + s: base, "Thumb1." + s: p(s + " Finger0"), "Thumb2." + s: p(s + " Finger01"),
            "UpperLeg." + s: p(s + " Thigh"), "LowerLeg." + s: p(s + " Calf"), "Foot." + s: p(s + " Foot")})
        x = np.sign(malla["Foot." + s][0]) * 0.12
        malla["PoleTarget." + s] = np.array([x, 0.45, -0.7])
    reposo = dict(malla)
    giro = {h: np.eye(3) for h in malla}
    for s in "LR":
        a, b, c, d = ("UpperArm." + s, "LowerArm." + s, "Palm." + s, "MiddleHand." + s)
        for uno, otro in ((a, b), (b, c), (c, d)):
            luis = esq.pos(otro) - esq.pos(uno)
            suyo = malla[otro] - malla[uno]
            giro[uno] = giro_entre(luis, suyo)
            reposo[otro] = reposo[uno] + luis / np.linalg.norm(luis) * np.linalg.norm(suyo)
        # La mano va rígida: los dedos conservan la curva con la que fueron modelados
        for h in ("MiddleHand.", "Fingers.", "Thumb1.", "Thumb2."):
            giro[h + s] = giro[c]
            reposo[h + s] = reposo[c] + giro[c].T @ (malla[h + s] - malla[c])
    return malla, reposo, giro


class Glb:
    def __init__(self, doc):
        self.d = doc
        self.b = bytearray()
        doc["bufferViews"], doc["accessors"] = [], []

    def dato(self, a, tipo, comp, meta=None, limites=False):
        a = np.ascontiguousarray(a)
        while len(self.b) % 4:
            self.b.append(0)
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": a.nbytes}
        if meta:
            v["target"] = meta
        self.b += a.tobytes()
        self.d["bufferViews"].append(v)
        x = {"bufferView": len(self.d["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": tipo}
        if limites:
            x["min"], x["max"] = [float(q) for q in np.atleast_1d(a.min(0))], [float(q) for q in np.atleast_1d(a.max(0))]
        self.d["accessors"].append(x)
        return len(self.d["accessors"]) - 1

    def guarda(self, ruta):
        while len(self.b) % 4:
            self.b.append(0)
        self.d["buffers"] = [{"byteLength": len(self.b)}]
        h = json.dumps(self.d, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
        h += b" " * (-len(h) % 4)
        with open(ruta, "wb") as f:
            f.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(h) + len(self.b), len(h), b"JSON") + h + struct.pack("<I4s", len(self.b), b"BIN\0") + self.b)


def parche(texto, ancho, alto, fondo, tinta, borde=None):
    k = 4
    m = Image.new("RGBA", (ancho * k, alto * k), fondo)
    d = ImageDraw.Draw(m)
    if borde:
        d.rounded_rectangle((3 * k // 2, 3 * k // 2, ancho * k - 2 * k, alto * k - 2 * k), 3 * k, outline=borde, width=2 * k)
    t = alto * k
    while True:
        f = ImageFont.truetype(FUENTE, t)
        x0, y0, x1, y1 = d.multiline_textbbox((0, 0), texto, font=f, align="center", spacing=0)
        if x1 - x0 < (ancho - 9) * k and y1 - y0 < (alto - 7) * k:
            break
        t -= 2
    d.multiline_text(((ancho * k - x1 - x0) / 2, (alto * k - y1 - y0) / 2), texto, font=f, fill=tinta, align="center", spacing=0)
    return m.resize((ancho, alto), Image.LANCZOS)


def escudo(n, redondo):
    """Insignia de Puerto Cobre: sol de cobre sobre el mar."""
    k = 6
    m = Image.new("RGBA", (n * k, n * k), (0, 0, 0, 0))
    mascara = Image.new("L", m.size, 0)
    dm = ImageDraw.Draw(mascara)
    if redondo:
        dm.ellipse((0, 0, n * k - 1, n * k - 1), fill=255)
    else:
        dm.rounded_rectangle((0, 0, n * k - 1, n * k - 1), n * k // 8, fill=255)
    d = Image.new("RGBA", m.size, "#1d2c4a")
    p = ImageDraw.Draw(d)
    c = n * k / 2
    for a in range(12):
        t = a * np.pi / 6
        p.line((c, c, c + np.cos(t) * c * .74, c + np.sin(t) * c * .74), fill="#e0a05a", width=int(n * k * .05))
    p.ellipse((c * .56, c * .56, c * 1.44, c * 1.44), fill="#c46a2f")
    p.rectangle((0, c * 1.12, n * k, n * k), fill="#1f6f80")
    for y in (1.32, 1.56):
        p.line((c * .35, c * y, c * 1.65, c * y), fill="#e9e2d0", width=int(n * k * .035))
    if redondo:
        p.ellipse((k, k, n * k - k, n * k - k), outline="#e9c98e", width=2 * k)
    else:
        p.rounded_rectangle((k, k, n * k - k, n * k - k), n * k // 8, outline="#e9c98e", width=2 * k)
    m.paste(d, (0, 0), mascara)
    return m.resize((n, n), Image.LANCZOS)


def verde(im):
    """Camuflaje gris a verde, sin tocar la piel."""
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    gris = (a[..., :3].max(-1) - a[..., :3].min(-1)) < 46
    a[..., :3] = np.where(gris[..., None], a[..., :3] * np.array([.66, .74, .48]), a[..., :3])
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def repinta(quien, im):
    """Quita banderas y letreros ajenos. Coordenadas sobre la textura de 1024."""
    im = im.convert("RGBA")

    def pon(m, centro, giro=0):
        m = m.rotate(giro, expand=True, resample=Image.BICUBIC)
        im.alpha_composite(m, (int(centro[0] - m.width / 2), int(centro[1] - m.height / 2)))
    if quien == "Police_Male_01":
        pon(escudo(66, False), (149, 536))
        pon(escudo(66, True), (871, 539))
    elif quien == "Police_Male_02":
        amarillo, negro = "#e0b030", "#141414"
        pon(parche("FUERZAS\nESPECIALES", 126, 56, negro, amarillo, amarillo), (510, 292), 180)
        pon(parche("F. E.", 82, 38, negro, amarillo, amarillo), (448, 457), -4)
    elif quien == "Police_Male_07":
        pon(parche("POLICÍA", 120, 52, "#0c0d10", "#f2f2f2"), (514, 299), 180)
        pon(parche("POLICÍA", 58, 28, "#0c0d10", "#f2f2f2"), (556, 596))
    elif quien == "Military_Male_03":
        im = verde(im)
        pon(escudo(58, False), (190, 535), -25)
        pon(escudo(58, False), (838, 546), 20)
    return im.convert("RGB")


def arma(quien, nombre, esq, jugador=False):
    z = np.load(os.path.join(CRUDO, quien + ".npz"))
    carpeta = os.path.join(TRABAJO, "descargas", "rocketbox", "jugador") if jugador else os.path.join(TEXTURAS, quien)
    malla, reposo, giro = articulaciones(z, esq)
    doc = {"asset": {"version": "2.0", "generator": "tools/arma_gente.py"}, "scene": 0, "scenes": [{"nodes": list(esq.doc["scenes"][0]["nodes"])}]}
    nodos = json.loads(json.dumps(esq.doc["nodes"]))
    doc["nodes"] = nodos
    g = Glb(doc)
    esc = np.linalg.norm(esq.mundo[esq.i["Head"]][:3, 0])
    G_rep, IBM = {}, []
    G_arm = esq.mundo[esq.arm]
    for j in esq.huesos:
        h = nodos[j]["name"]
        for d, p, r in ((G_rep, reposo[h], esq.rot(h)),):
            m = np.eye(4)
            m[:3, :3] = r * esc
            m[:3, 3] = p
            d[j] = m
        m = np.eye(4)
        m[:3, :3] = giro[h] @ esq.rot(h) * esc
        m[:3, 3] = malla[h]
        IBM.append((np.linalg.inv(m) @ G_arm).T.reshape(16))
    for j in esq.huesos:
        pa = esq.padre[j]
        local = np.linalg.inv(G_rep.get(pa, esq.mundo[pa])) @ G_rep[j]
        # La rotación local es la de Luis; solo cambia la distancia al padre
        nodos[j]["translation"] = [float(v) for v in local[:3, 3]]
        nodos[j].pop("scale", None)
    # Malla
    P = z["P"] * np.array([-1.0, 1.0, -1.0])
    N = z["N"] * np.array([-1.0, 1.0, -1.0])
    inv = np.linalg.inv(G_arm)
    V = (np.c_[P, np.ones(len(P))] @ inv.T)[:, :3]
    Rn = np.linalg.inv(G_arm[:3, :3]).T
    N = N @ np.linalg.inv(Rn).T
    N = N @ np.eye(3)
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    # Las tiras del pelo se iluminan como una cabeza redonda; con la normal de cada tira salen rayas
    es_pelo = np.isin(z["MI"], [k for k, m in enumerate(z["mats"]) if str(m).endswith("_opacity")])
    if es_pelo.any():
        centro = malla["Head"] + np.array([0.0, 0.07, 0.0])
        redonda = P[es_pelo] - centro
        redonda = redonda / (np.linalg.norm(redonda, axis=1, keepdims=True) + 1e-9) + np.array([0.0, 0.25, 0.0])
        N[es_pelo] = redonda @ G_arm[:3, :3] / esc
        N[es_pelo] /= np.linalg.norm(N[es_pelo], axis=1, keepdims=True)
    orden = {nodos[j]["name"]: k for k, j in enumerate(esq.huesos)}
    W = np.zeros((len(P), len(esq.huesos)), np.float32)
    for k, h in enumerate(z["huesos"]):
        for d, f in destino(str(h)):
            for c in range(z["PES"].shape[1]):
                sel = z["HUE"][:, c] == k
                W[sel, orden[d]] += z["PES"][sel, c] * f
    ix = np.argsort(-W, axis=1)[:, :4]
    w = np.take_along_axis(W, ix, 1)
    w /= w.sum(1, keepdims=True)
    ix = np.where(w > 0, ix, 0)
    # Texturas
    UV = np.clip(z["UV"], 0.002, 0.998)
    mats = [str(m) for m in z["mats"]]
    tipo = [m.split("_", 1)[1] for m in mats]
    abre = lambda m, c="color": Image.open(os.path.join(carpeta, "%s_%s.png" % (m, c)))
    grupos, doc["materials"], doc["images"] = [], [], []

    def material(nom, img, corte=False, normal=None, rugoso=0.82):
        def imagen(i, arch):
            ruta = os.path.join(SALIDA, arch)
            i.save(ruta, quality=92) if arch.endswith("jpg") else i.save(ruta)
            doc["images"].append({"uri": arch, "name": arch.rsplit(".", 1)[0]})
            return {"index": len(doc["images"]) - 1}
        m = {"name": nom, "pbrMetallicRoughness": {"baseColorTexture": imagen(img, "%s_%s.%s" % (nombre, nom.lower(), "png" if corte else "jpg")), "metallicFactor": 0.0, "roughnessFactor": rugoso}}
        if normal is not None:
            m["normalTexture"] = imagen(normal, "%s_%s_normal.jpg" % (nombre, nom.lower()))
        if corte:
            m.update(alphaMode="MASK", alphaCutoff=0.4)
        doc["materials"].append(m)

    pelo = [k for k, t in enumerate(tipo) if t == "opacity"]
    if jugador:
        for k, t in enumerate(tipo):
            if t == "opacity":
                continue
            lado = 2048 if t == "body" else 1024
            c, n = abre(mats[k]).convert("RGB").resize((lado, lado), Image.LANCZOS), abre(mats[k], "normal").convert("RGB").resize((1024, 1024), Image.LANCZOS)
            material({"body": "Ropa", "head": "Cara"}[t], c, normal=n, rugoso=0.8 if t == "body" else 0.62)
            grupos.append([k])
    else:
        hoja = Image.new("RGB", (1536, 1024), "#202020")
        extra = [k for k, t in enumerate(tipo) if t not in ("body", "head", "opacity")]
        cajas = {}
        for k, t in enumerate(tipo):
            if t == "body":
                cajas[k] = (0, 0, 1024, 1024)
            elif t == "head":
                cajas[k] = (1024, 0, 512, 512)
        for q, k in enumerate(extra):
            cajas[k] = (1024, 512, 512, 512) if len(extra) == 1 else (1024 + q % 2 * 256, 512 + q // 2 * 256, 256, 256)
        for k, (x, y, a, b) in cajas.items():
            im = abre(mats[k])
            if tipo[k] == "body":
                im = repinta(quien, im)
            elif quien == "Military_Male_03" and tipo[k] in ("helmet", "equipment"):
                im = verde(im)
            im = im.convert("RGB")
            hoja.paste(im.resize((a, b), Image.LANCZOS), (x, y))
            s = z["MI"] == k
            UV[s] = (UV[s] * np.array([a, b]) + np.array([x, y])) / np.array([1536.0, 1024.0])
        material("Cuerpo", hoja)
        grupos.append(list(cajas))
    if pelo:
        im = abre(mats[pelo[0]]).convert("RGBA")
        # El color se extiende bajo lo transparente para que el pelo no saque orillas oscuras
        a = np.asarray(im).astype(np.float32)
        al = a[..., 3:4] / 255.0
        if al.min() < 0.5:
            medio = (a[..., :3] * al).sum((0, 1)) / max(al.sum(), 1.0)
            a[..., :3] = a[..., :3] * np.clip(al * 1.6, 0, 1) + medio * (1 - np.clip(al * 1.6, 0, 1))
        lado = 1024 if jugador else 512
        material("Pelo", Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").resize((lado, lado), Image.LANCZOS), corte=True, rugoso=0.7)
        grupos.append(pelo)
    doc["textures"] = [{"source": k} for k in range(len(doc["images"]))]
    prims, tris = [], 0
    for m, lista in enumerate(grupos):
        T = z["T"][np.isin(z["MI"][z["T"][:, 0]], lista)]
        if doc["materials"][m]["name"] == "Pelo":
            T = np.r_[T, T[:, ::-1]]
        usados, nuevo = np.unique(T, return_inverse=True)
        tris += len(T)
        prims.append({"material": m, "indices": g.dato(nuevo.reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963), "attributes": {
            "POSITION": g.dato(V[usados].astype(np.float32), "VEC3", 5126, 34962, True), "NORMAL": g.dato(N[usados].astype(np.float32), "VEC3", 5126, 34962),
            "TEXCOORD_0": g.dato(UV[usados].astype(np.float32), "VEC2", 5126, 34962), "JOINTS_0": g.dato(ix[usados].astype(np.uint8), "VEC4", 5121, 34962),
            "WEIGHTS_0": g.dato(w[usados].astype(np.float32), "VEC4", 5126, 34962)}})
    doc["meshes"] = [{"name": "Cuerpo", "primitives": prims}]
    for n in nodos:
        if "mesh" in n:
            n["mesh"], n["skin"], n["name"] = 0, 0, "Cuerpo"
    doc["skins"] = [{"joints": esq.huesos, "inverseBindMatrices": g.dato(np.array(IBM, np.float32), "MAT4", 5126)}]
    # Un clip con giros, para que el importador deje su AnimationPlayer con la ruta de siempre
    v = esq.doc
    a = [x for x in v["animations"] if x["name"].endswith("Man_Idle")][0]
    clip = {"name": a["name"], "channels": [], "samplers": []}

    def copia(k):
        x = v["accessors"][k]
        bv = v["bufferViews"][x["bufferView"]]
        n = {"SCALAR": 1, "VEC4": 4}[x["type"]]
        ini = bv.get("byteOffset", 0) + x.get("byteOffset", 0)
        d = np.frombuffer(esq.bin[ini:ini + 4 * n * x["count"]], np.float32).reshape(-1, n)
        return g.dato(d if n > 1 else d[:, 0], x["type"], 5126, limites=n == 1)
    for c in a["channels"]:
        if c["target"]["path"] == "rotation":
            s = a["samplers"][c["sampler"]]
            clip["samplers"].append({"input": copia(s["input"]), "output": copia(s["output"]), "interpolation": s.get("interpolation", "LINEAR")})
            clip["channels"].append({"sampler": len(clip["samplers"]) - 1, "target": dict(c["target"])})
    doc["animations"] = [clip]
    g.guarda(os.path.join(SALIDA, nombre + ".glb"))
    print("%-18s %-22s %5d triangulos %d materiales" % (nombre, quien, tris, len(grupos)))


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    e = Esqueleto()
    solo = sys.argv[2:]
    for nom, q in [("jugador", JUGADOR)] + list(UNIFORMES.items()) + list(CIVILES.items()):
        if not solo or nom in solo:
            arma(q, nom, e, nom == "jugador")
