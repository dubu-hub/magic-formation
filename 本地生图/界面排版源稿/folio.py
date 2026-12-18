from board import *
import board,ui
from pathlib import Path
from collections import Counter
carddir=PROJ/'output/imagegen/02-全套卡牌'
subdir=DIR/'图鉴内页';subdir.mkdir(exist_ok=True)
def in_book():
    groups={'P':[1]+list(range(2,13)),'S':[12]+list(range(1,12)),'M':[1]+list(range(2,13)),'I':[3,1,2]+list(range(4,13))}
    ids=[[f'{k}{groups[k][page]:02}' for k in 'PSMI'] for page in range(12)]
    assert len(set(sum(ids,[])))==48
    fn=subdir/'图鉴-01.png'
    if not fn.exists():fn.write_bytes((DIR/'03-卡牌图鉴.png').read_bytes())

    # Other spreads use the exact same bound folio base. Replace only card faces, their shadows and the page counter.
    og_image,og_label,og_savepage=board.image,board.label,board.savepage
    def no_card(im,x,y,w=None,h=None,*args,**kwargs):
        if y==345 and w==340 and h==510:return
        return og_image(im,x,y,w,h,*args,**kwargs)
    def no_number(x,y,t,*args,**kwargs):
        if t=='01  /  12': return 0
        return og_label(x,y,t,*args,**kwargs)
    board.image=no_card;board.label=no_number;board.savepage=lambda arg:None
    try:board.album();bg=p.surf.makeImageSnapshot()
    finally:board.image=og_image;board.label=og_label;board.savepage=og_savepage
    for n,keys in enumerate(ids[1:],2):
        f=subdir/f'图鉴-{n:02}.png'
        if f.is_file():continue
        init(790+n);p.cv.drawImageRect(bg,s.Rect.MakeWH(W,H))
        for k,x in zip(keys,[348,724,1196,1572]):
            with Image.open(next(carddir.glob(k+'-*.png'))) as im:image(im,x-170,345,340,510,shadow=9,offset=(3,8))
        label(960,916,f'{n:02}  /  12',30,'fbe3a7','en',2,1)
        save(844,916);icon(0,0,'back',31,'f9d895');pop()
        if n==12:
            save(1076,916,0,-1,1);icon(0,0,'back',31,'a88155');pop()
        final=snap().convert('RGB').resize((W,H),Image.Resampling.LANCZOS);v=np.array(final).astype('f');v+=(p.rand.normal(0,2.1,(H,W))+noise(W,H,2.45)*1.6)[:,:,None];final=Image.fromarray(np.uint8(np.clip(v,0,255)));final.save(f,compress_level=4);print(n,keys,flush=True)
    z=Image.new('RGB',(3*547+14,4*315+14),'#22151a')
    for i,fn in enumerate(sorted(subdir.glob('*.png'))):
        z.paste(Image.open(fn).resize((533,300),Image.Resampling.LANCZOS),(14+i%3*547,14+i//3*315))
    z.save(subdir/'内页总览.jpg',quality=94,subsampling=0)
if __name__=='__main__':in_book()

