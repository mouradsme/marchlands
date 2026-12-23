import sys
from PIL import Image
names=sys.argv[2:]; d='Z:/Godot/Projects/marchlands/shots/'
a=[Image.open(d+n+'.png').convert('RGB') for n in names]
im=Image.new('RGB',(1920,540*((len(a)+1)//2)))
for i,x in enumerate(a):
    x=x.resize((960,540) if x.width*9<=x.height*16.2 else (960,int(960*x.height/x.width))); im.paste(x,((i%2)*960,(i//2)*540))
im.save(d+sys.argv[1]+'.png')
