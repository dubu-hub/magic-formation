"""Create the static Toy upload, without an editor project, videos or development files."""
from pathlib import Path
import gzip, hashlib, io, json, os, re, shutil, subprocess, sys, zipfile
from PIL import Image
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
OUT=ROOT.parent/'output'
WORK=Path(os.environ.get('TOY_WORK',OUT/'Toy_build'))
RAW=WORK/'raw'
DEST=WORK/'preview/toy/formation'
DEST.mkdir(exist_ok=True,parents=True)
ZIP=Path(os.environ.get('TOY_ZIP',OUT/'魔法布阵-B站Toy-特效版.zip'))
ZIP.parent.mkdir(parents=True,exist_ok=True)
pako=Path(os.environ.get('PAKO_ROOT',Path(shutil.which('node')).parents[1]/'node_modules/pako'))
files={}
wasm=(RAW/'index.wasm').read_bytes()
compressed=gzip.compress(wasm,compresslevel=6,mtime=0)
wasm_file='engine-'+hashlib.sha256(compressed).hexdigest()[:12]+'.data'
files[wasm_file]=compressed
pack=(RAW/'index.pck').read_bytes()
pack_file='cards-'+hashlib.sha256(pack).hexdigest()[:12]+'.pck'
files[pack_file]=pack
config=json.loads(re.search('const GODOT_CONFIG = (.*?);',(RAW/'index.html').read_text('utf8'))[1]);config['mainPack']=pack_file
config['fileSizes'][pack_file]=config['fileSizes'].pop('index.pck')
files['index.html']=(HERE/'shell.html').read_text('utf8').replace('__CONFIG__',json.dumps(config,separators=(',',':'))).encode()
files['view.js']=(HERE/'view.js').read_text('utf8').replace('__WASM__',wasm_file).encode()
loader=(RAW/'index.js').read_bytes(); target=b'return fetch(file).then(function (response) {'
assert loader.count(target)==1
files['index.js']=loader.replace(target,target.replace(b'fetch(file)',b'loadFormationAsset(file)'))
for f in RAW.glob('*.worklet.js'):files[f.name]=f.read_bytes()
files['inflate.js']=(pako/'dist/pako_inflate.min.js').read_bytes()
files['licenses.txt']=b'Godot Engine: https://godotengine.org/license/\n'+(pako/'LICENSE').read_bytes()+b'\n'+(ROOT/'assets/NotoSerifSC-OFL.txt').read_bytes()
for name,width in [('sky',670),('title',650)]:
    im=Image.open(ROOT/f'assets/ui/wide/{name}.webp'); im.thumbnail((width,500),Image.Resampling.LANCZOS)
    buf=io.BytesIO(); im.save(buf,'WEBP',quality=85);files[name+'.webp']=buf.getvalue()
buf=io.BytesIO();Image.open(ROOT/'assets/ui/book.webp').resize((64,64),Image.Resampling.LANCZOS).save(buf,'PNG');files['icon.png']=buf.getvalue()
for old in ['index.js','view.js','inflate.js','title.webp','sky.webp']:
    data=files.pop(old); new=Path(old).stem+'-'+hashlib.sha256(data).hexdigest()[:12]+Path(old).suffix
    files[new]=data
    files['index.html']=files['index.html'].replace(('./'+old).encode(), ('./'+new).encode())
assert sum(map(len,files.values())) < 50_000_000 and len(files['index.html']) < 1_000_000
with zipfile.ZipFile(ZIP,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    for filename,data in files.items():
        (DEST/filename).write_bytes(data); z.writestr(filename,data)
with zipfile.ZipFile(ZIP) as z: assert z.testzip() is None
print(ZIP,len(files),ZIP.stat().st_size,sum(map(len,files.values())))
doctor=ROOT.parent/'.agents/skills/toy/scripts/toy_doctor.py'
if doctor.exists():
    result=subprocess.run([sys.executable,str(doctor),str(ZIP),'--require-root-index','--json'],capture_output=True)
    (WORK/'doctor.json').write_bytes(result.stdout);print(result.stdout.decode('utf8',errors='replace')[:1000]);result.check_returncode()
