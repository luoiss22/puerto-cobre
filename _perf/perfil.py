"""Perfil por función del juego, conectado al depurador de Godot.

    python _perf/perfil.py [segundos]

Recorre los sitios de _perf/perfil_recorrido.gd y muestra, en cada uno, el tiempo por cuadro, las
funciones que más gastan y los cuatro peores cuadros. Los tiempos salen inflados por el propio
perfilador: sirven para comparar, no como FPS.
"""
import socket,struct,sys,time,subprocess,collections,pathlib,tempfile
sys.stdout.reconfigure(encoding='utf8')
proj=str(pathlib.Path(__file__).resolve().parent.parent)
exe=proj+'/.tools/godot/Godot.exe';script=proj+'/_perf/perfil_recorrido.gd'
out=tempfile.gettempdir()+'/puerto_cobre_perfil';limite=float(sys.argv[1]) if len(sys.argv)>1 else 120.0
def enc(v):
    if v is None: return struct.pack('<I',0)
    if isinstance(v,bool): return struct.pack('<II',1,int(v))
    if isinstance(v,int): return struct.pack('<Ii',2,v)
    if isinstance(v,float): return struct.pack('<If',3,v)
    if isinstance(v,str):
        b=v.encode(); return struct.pack('<II',4,len(b))+b+b'\0'*(-len(b)%4)
    if isinstance(v,list): return struct.pack('<II',28,len(v))+b''.join(map(enc,v))
def dec(b,p):
    h,=struct.unpack_from('<I',b,p);p+=4;t=h&0xff;w=h>>16&1
    if t==0:return None,p
    if t==1:return bool(struct.unpack_from('<I',b,p)[0]),p+4
    if t==2:return (struct.unpack_from('<q',b,p)[0],p+8) if w else (struct.unpack_from('<i',b,p)[0],p+4)
    if t==3:return (struct.unpack_from('<d',b,p)[0],p+8) if w else (struct.unpack_from('<f',b,p)[0],p+4)
    if t in(4,21):
        n,=struct.unpack_from('<I',b,p);p+=4;return b[p:p+n].decode('utf8','replace'),p+n+(-n%4)
    if t==28:
        n,=struct.unpack_from('<I',b,p);p+=4;n&=0x7fffffff;a=[]
        for _ in range(n):
            v,p=dec(b,p);a.append(v)
        return a,p
    if t==32:
        n,=struct.unpack_from('<I',b,p);return struct.unpack_from('<%df'%n,b,p+4),p+4+4*n
    if t==33:
        n,=struct.unpack_from('<I',b,p);return struct.unpack_from('<%dd'%n,b,p+4),p+4+8*n
    if t==34:
        n,=struct.unpack_from('<I',b,p);p+=4;a=[]
        for _ in range(n):
            v,p=dec(b'\x04\0\0\0'+b[p:],0)[0],p+4+struct.unpack_from('<I',b,p)[0]+(-struct.unpack_from('<I',b,p)[0]%4);a.append(v)
        return a,p
    if t==30:
        n,=struct.unpack_from('<I',b,p);return list(struct.unpack_from('<%di'%n,b,p+4)),p+4+4*n
    raise ValueError(t)
srv=socket.socket();srv.bind(('127.0.0.1',0));srv.listen(1);port=srv.getsockname()[1]
pr=subprocess.Popen([exe,'--path',proj,'--position','-3000,0','--remote-debug','tcp://127.0.0.1:%d'%port,'--script',script],stdout=open(out+'.txt','w'),stderr=subprocess.STDOUT)
srv.settimeout(60);c,_=srv.accept();c.settimeout(1)
def send(m,a):
    x=enc([m,1,a]);c.sendall(struct.pack('<I',len(x))+x)
buf=b'';sig={};fr=[];end=time.time()+limite;cur=None;on=False;kinds=collections.Counter()
seg=None
while time.time()<end:
    try:
        x=c.recv(1<<20)
        if not x:break
        buf+=x
    except socket.timeout:pass
    except OSError:break
    while len(buf)>=4:
        n,=struct.unpack_from('<I',buf)
        if len(buf)<4+n:break
        m=buf[4:4+n];buf=buf[4+n:]
        try:v,_=dec(m,0)
        except Exception as e:kinds['err '+str(e)]+=1;continue
        name=v[0];a=v[-1];kinds[name]+=1
        if name=='debug_enter':send('continue',[])
        if name=='output':
            for s in a[0]:
                if 'PERFILA' in s and not on:
                    on=True;send('profiler:servers',[True,[1024,False]]);send('profiler:scripts',[True,[1024,False]])
                if 'SITIO' in s:seg=s.strip()
                if 'FIN' in s:end=min(end,time.time()+1)
        if 'function_signature' in name:sig[a[1]]=a[0]
        if name.endswith('profile_frame'):fr.append((seg,a))
if pr.poll() is None:pr.kill()
fr=[f for f in fr if len(f[1])>6 and isinstance(f[1][6],int)]
by=collections.defaultdict(list)
for s,a in fr:
    n=a[6];p=7;srv={}
    try:
        for _ in range(n):
            nm=a[p];c=a[p+1];p+=2
            for i in range(0,c,2):srv[nm+'/'+str(a[p+i])]=a[p+i+1]
            p+=c
        c=a[p];p+=1;fn={}
        st=5
        for i in range(0,c,st):fn[a[p+i]]=(a[p+i+1],a[p+i+2],a[p+i+3])
    except Exception as e:continue
    by[s].append((a,srv,fn))
for s,l in by.items():
    l=l[60:]
    if not l:continue
    N=len(l);q=lambda i:sorted(x[0][i]*1000 for x in l)
    t=q(1);print('\n==',s,N,'cuadro med %.1f p95 %.1f max %.1f'%(t[N//2],t[int(N*.95)],t[-1]),' proceso med %.1f fisica med %.1f p95 %.1f script med %.1f p95 %.1f'%(q(2)[N//2],q(3)[N//2],q(3)[int(N*.95)],q(5)[N//2],q(5)[int(N*.95)]))
    sv=collections.Counter()
    for a,srv,fn in l:
        for x,y in srv.items():sv[x]+=y*1000/N
    print('  serv',[(x,round(y,2)) for x,y in sv.most_common(8)])
    f=collections.Counter();c=collections.Counter();m=collections.Counter()
    for a,srv,fn in l:
        for x,(n,se,to) in fn.items():
            f[x]+=se*1000/N;c[x]+=n/N;m[x]=max(m[x],se*1000)
    for x,y in f.most_common(12):print('  %6.2f ms  max %6.1f  x%.1f  %s'%(y,m[x],c[x],sig.get(x,x)))
    w=sorted(l,key=lambda x:-x[0][1])[:4]
    for a,srv,fn in w:print('  PEOR %.0f fis %.0f script %.0f'%(a[1]*1000,a[3]*1000,a[5]*1000),[(sig.get(x,x)[-45:],y[0],round(y[1]*1000,1)) for x,y in sorted(fn.items(),key=lambda z:-z[1][1])[:4]],[(x,round(y*1000,1)) for x,y in sorted(srv.items(),key=lambda z:-z[1])[:3]])
