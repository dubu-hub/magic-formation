from pathlib import Path
from PIL import Image,ImageDraw
import sys,json,re
W=Path(__file__).resolve().parent
sub=sys.argv[1] if len(sys.argv)>1 else 'proof'
F=sorted((W/sub).glob('*.jpeg'))+sorted((W/sub).glob('*.jpg'))+sorted((W/sub).glob('*.png'));print(len(F))
nums=json.loads(re.search(r'const samples=(\[.*?\]);',(W.parent/'cut/src/update1217/Update.tsx').read_text('utf8')).group(1))
for sheet in range(0,len(F),12):
 out=Image.new('RGB',(3*555,4*338),'#100919');d=ImageDraw.Draw(out)
 for i,p in enumerate(F[sheet:sheet+12]):
  im=Image.open(p).resize((552,310),Image.Resampling.LANCZOS);x=i%3*555;y=i//3*338;out.paste(im,(x,y));n=nums[sheet+i] if sheet+i<len(nums) else i
  d.text((x+8,y+311),f'{n}   /   {n/30:.2f} s',font_size=18)
 out.save(W/f'{sub}{sheet//12}.jpg',quality=94)
