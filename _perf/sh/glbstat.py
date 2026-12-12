import sys, pygltflib
g = pygltflib.GLTF2().load(sys.argv[1])
def tris(mi):
    m = g.meshes[mi]; t=0; prims=len(m.primitives)
    for p in m.primitives:
        if p.indices is not None: t += g.accessors[p.indices].count//3
        else: t += g.accessors[p.attributes.POSITION].count//3
    return t, prims
def walk(n, depth, acc):
    node = g.nodes[n]
    t=p=0
    if node.mesh is not None:
        t,p = tris(node.mesh)
    for c in node.children or []:
        ct,cp = walk(c, depth+1, acc); t+=ct; p+=cp
    acc.append((depth, node.name, t, p))
    return t,p
for s in g.scenes:
    for r in s.nodes:
        acc=[]; walk(r,0,acc)
        for d,name,t,p in sorted(acc, key=lambda x:x[0]):
            if d<=int(sys.argv[2]) : print('  '*d, name, t, 'tris', p, 'surf')
print('images', len(g.images), 'materials', len(g.materials))
