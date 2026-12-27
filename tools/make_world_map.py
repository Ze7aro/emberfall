"""Dibuja las islas del mapa de campaña (assets/mundo/mapa/).

    python tools/make_world_map.py

Requiere Pillow y NumPy. El terreno se genera (ruido con semilla fija: siempre
sale igual) y los decorados y jefes se toman del arte del juego. Solo hace
falta volver a correrlo para retocarlo. Las posiciones de las etapas (izq, der)
son las mismas de scripts/ui/CampaignMapModal.gd.
"""
from pathlib import Path

import numpy as np
from PIL import Image

A = str(Path(__file__).resolve().parent.parent / "assets") + "/"
OUT = A + "mundo/mapa/"
Path(OUT).mkdir(exist_ok=True)
W,H=270,215   # pixeles de cada isla (x2 en el mundo)
CL=30         # alto del acantilado
def noise(rng,w,h,cell):
    g=rng.random((h//cell+3,w//cell+3));y,x=np.mgrid[0:h,0:w]/cell
    i,j=y.astype(int),x.astype(int);f=lambda t:t*t*(3-2*t);u,v=f(y-i),f(x-j)
    return (g[i,j]*(1-v)+g[i,j+1]*v)*(1-u)+(g[i+1,j]*(1-v)+g[i+1,j+1]*v)*u
def fbm(rng,w,h,c):
    s=0;a=1;t=0
    while c>=2: s=s+a*noise(rng,w,h,int(c));t+=a;a*=.5;c/=2
    return s/t
hx=lambda s:[int(s[i:i+2],16) for i in(0,2,4)]
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
P={1:['241a35','35264d','463363','5a427b','715695','9076b0'],2:['12302f','1a4540','245d50','347a5d','56996a','8abb7b'],
3:['1a1218','291b20','3a2628','4d3230','66413a','85564a'],4:['3f7896','5c9cb8','83bfd3','aedbe6','d3eff3','f4fdff'],5:['1f1d57','2d2b7a','403f9f','5a5cc0','7d86dc','aebcf5']}
ROCK={1:['120d1c','1d152c','2b2040'],2:['0a1a1d','102a2b','1a3d3b'],3:['100a0e','1e1115','331a18'],4:['16344a','23506b','376f8c'],5:['100f33','1b1a4c','2a2a6b']}
GL={2:('0d4a5c','1a7f8c','5fe0d0'),3:('b8330f','ff7a1f','ffd75a'),4:('2f7fa3','56b4d0','c8f6ff'),5:('5a4de0','8f7bff','e2d8ff'),1:('3a1f78','6b3fd0','b89cff')}
# decorado: archivo, x, y de la base (0-1), alto en pixeles
D={1:[('pilar',.13,.42,40),('lapida',.40,.30,26),('roca',.84,.42,22),('cristal',.60,.78,24),('huesos',.27,.78,16),('pilar',.74,.30,36),('lapida',.52,.24,22)],
2:[('cristal',.16,.50,30),('roca_1',.45,.30,22),('pilar',.82,.40,44),('huesos',.62,.80,15),('cristal',.36,.80,24),('roca_2',.68,.26,22),('lapida',.86,.60,24)],
3:[('brasero',.42,.28,28),('pilar',.82,.42,40),('cristal',.64,.80,24),('roca_llameante',.30,.80,28),('roca',.66,.26,22)],
4:[('roca_cristal',.15,.52,32),('tronco_congelado',.40,.32,38),('cristales_glaciales',.84,.42,38),('arbusto_congelado',.64,.80,28),('tronco_congelado',.30,.82,32),('cristales_glaciales',.66,.28,30)],
5:[('obelisco_runico',.17,.52,46),('cristales_glaciales',.42,.30,34),('obelisco_runico',.82,.42,46),('roca_cristal',.62,.82,30),('cristales_glaciales',.32,.82,30),('arco_ruinas',.68,.28,40)]}
def sprite(c,n,h,tint=True):
    im=Image.open(f'{A}mundo/decorados/cap{c}/{n}.png').convert('RGBA');im=im.crop(im.getbbox())
    im=im.resize((max(1,round(im.width*h/im.height)),h),Image.LANCZOS);a=np.array(im).astype(int)
    if c==5: a[...,:3]=np.stack([a[...,0]*.75+a[...,1]*.32,a[...,1]*.74,a[...,2]*1.08+18],-1)
    a[...,3]=np.where(a[...,3]>120,255,0);return Image.fromarray(np.clip(a,0,255).astype('uint8'))
for c in range(1,6):
    rng=np.random.default_rng(40+c);y,x=np.mgrid[0:H,0:W];cy,cx=(H-CL)/2,W/2
    r=np.hypot((x-cx)/(W/2-6),(y-cy)/((H-CL)/2-5));n=fbm(rng,W,H,48);m=r+(n-.5)*.75<.86
    e=fbm(rng,W,H,36);k=1-np.abs(fbm(rng,W,H,44)*2-1)*(2.6 if c!=4 else 2)
    ht=e+(.35*k if c in(4,) else .12*k);gy,gx=np.gradient(ht)
    lum=(e-.5)*1.5+.48+(-gx-gy)*(9 if c==4 else 6)
    out=np.zeros((H,W,4),'uint8');bay=np.tile(B,(H//4+1,W//4+1))[:H,:W]
    if c==1: # losas
        ty=(y+(n*5).astype(int))//13;tx=(x+(ty%2)*11+(e*5).astype(int))//22
        lum+=((tx*37+ty*91)%7)/7*.22-.1;edge=(np.roll(tx,1,1)!=tx)|(np.roll(ty,1,0)!=ty);lum-=edge*.3
    q=np.clip(np.floor(lum*6+bay*.9),0,5).astype(int);col=np.array([hx(s) for s in P[c]])[q]
    g=[np.array(hx(s)) for s in GL[c]]
    if c==2: # lagunas
        w=n+e*.5; L=np.quantile(w[m],.16);col[w<L+.018]=g[2];col[w<L]=g[1];col[w<L-.05]=g[0]
    else: # lava, grietas
        t=np.abs(fbm(np.random.default_rng(90+c),W,H,40)-.5);z={3:(.02,.012,.005),5:(.011,.006,.0025),4:(.007,.003,0),1:(.006,.003,.0012)}[c]
        for th,gg in zip(z,g): col[t<th]=gg
    out[m]=np.dstack([col,np.full((H,W),255)])[m]
    # borde claro arriba, acantilado abajo
    up=m&~np.roll(m,1,0);out[up,:3]=hx(P[c][5]);cn=noise(rng,W,H,5);co=noise(rng,W,3,4)[0]
    rk=[hx(s) for s in ROCK[c]]
    for X in range(W):
        for Y in range(1,H):
            if m[Y-1,X] and not m[Y,X]:
                L=int(12+co[X]*18)
                for d in range(L):
                    if Y+d<H and not m[Y+d,X]:
                        s=cn[Y+d,X]+(1-d/L)*.55+bay[Y+d,X]*.25;out[Y+d,X]=rk[2 if s>.95 else 1 if s>.6 else 0]+[255]
                    else: break
    im=Image.fromarray(out)
    for n_,fx,fy,h in sorted(D[c],key=lambda t:t[2]):
        s=sprite(c,n_,h);bx,by=int(fx*W),int(fy*(H-CL))
        izq=[(330,315),(170,235),(330,165),(450,215)];der=[(200,315),(370,235),(210,165),(95,215)]
        if any(abs(bx*2-a)<74 and abs(by*2-b)<62 for a,b in (izq if c%2 else der)): continue
        if not m[min(by,H-1),bx]: print('fuera',c,n_);continue
        sh=np.array(im);yy,xx=np.mgrid[0:H,0:W];o=(((xx-bx-3)/(s.width*.55))**2+((yy-by+1)/4)**2<1)&m;sh[o,:3]=(sh[o,:3]*.55).astype('uint8');im=Image.fromarray(sh)
        im.alpha_composite(s,(max(0,bx-s.width//2),max(0,by-h)))
    im.save(f'{OUT}isla{c}.png',optimize=True)
LM={1:['lapida','calaveras','pilar'],2:['cristal','pilar','brasero'],3:['brasero','roca_oscura','roca_llameante'],4:['cristales_glaciales','tronco_congelado','arco_ruinas'],5:['roca_cristal','obelisco_runico','arco_ruinas']}
J=['01_coloso_runico','02_guardian_hueco','03_matriarca_ceniza','04_glaciar','05_glaciar_arcano']
for c in LM:
    for i,n in enumerate(LM[c]): sprite(c,n,{'calaveras':40,'pilar':72,'obelisco_runico':68}.get(n,60)).save(f'{OUT}etapa_{c}_{i+1}.png')
    im=Image.open(f'{A}personajes/jefes/{J[c-1]}/idle.png').convert('RGBA');im=im.crop((20,0,im.width-20,im.height));im=im.crop(im.getbbox());im.thumbnail((190,190));im.save(f'{OUT}jefe{c}.png',optimize=True)
