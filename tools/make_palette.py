"""Builds the 256-color palette of the color-cycling style and its 32x32x32 lookup picture.
Fixed: every color that cycles. The rest is fitted to screenshots of the game given as arguments."""
import sys,subprocess,os,numpy as np
from PIL import Image
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
o=subprocess.run([os.environ.get('GODOT','Z:/Godot/Godot_v4.7.2-stable_win64.exe'),'--headless','--path',root,'-s','tools/palette_dump.gd'],capture_output=True,text=True).stdout
fix=np.array([[int(h[i:i+2],16) for i in (0,2,4)] for h in [l for l in o.splitlines() if l.startswith('PAL ')][0][4:].strip().split(',')],float)/255
def lab(c):
    l=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    m=np.cbrt(l@np.array([[.4122,.2119,.0883],[.5363,.6807,.2817],[.0514,.1074,.6300]]))
    return m@np.array([[.2105,1.9780,.0259],[.7936,-2.4286,.7828],[-.0041,.4506,-.8087]])*[1,1.7,1.7] # hue counts more than brightness
# merge fixed colors that look the same
keep=[]
for c in fix:
    if all(np.linalg.norm(lab(c[None])-lab(k[None]))>.018 for k in keep): keep.append(c)
fix=np.array(keep)
rng=np.random.default_rng(1); px=[]
for f in sys.argv[1:]:
    a=np.asarray(Image.open(f).convert('RGB').resize((320,180),Image.BOX),float).reshape(-1,3)/255
    # rare colors matter as much as common ones: take each coarse color bucket at most 40 times
    b=(a*15.99).astype(int); k=b[:,0]*256+b[:,1]*16+b[:,2]; order=rng.permutation(len(a)); n={}
    for i in order:
        if n.get(k[i],0)<40: n[k[i]]=n.get(k[i],0)+1; px.append(a[i])
px=np.array(px); px=px[rng.permutation(len(px))[:14000]]; L=lab(px); F=lab(fix)
def near(A,B): return np.concatenate([((A[i:i+2000,None]-B[None])**2).sum(2).argmin(1) for i in range(0,len(A),2000)])
free=256-len(fix); cen=px[rng.choice(len(px),free,replace=False)]
for _ in range(14):
    n=near(L,lab(cen)) # fitted as if alone, so ground colors never have to borrow a water color
    for j in range(free):
        q=n==j
        cen[j]=px[q].mean(0) if q.any() else px[rng.integers(len(px))]
pal=np.round(np.concatenate([fix,cen])*255).astype(np.uint8)
g=(np.arange(32))/31; B,G,R=np.meshgrid(g,g,g,indexing='ij')
idx=near(lab(np.stack([R,G,B],-1).reshape(-1,3)),lab(pal/255.))
lut=pal[idx].reshape(32,32,32,3).transpose(1,0,2,3).reshape(32,1024,3) # x = red + 32*blue, y = green
Image.fromarray(lut).save(os.path.join(root,'assets/ui/palette_lut.png'))
Image.fromarray(np.kron(pal.reshape(16,16,3),np.ones((16,16,1),np.uint8))).save(os.path.join(root,'shots/palette.png'))
print('fixed',len(fix),'fitted',free,'used',len(np.unique(lut.reshape(-1,3),axis=0)))
