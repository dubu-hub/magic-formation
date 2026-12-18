"""Build a staging copy for Web so that the desktop textures and fonts stay intact."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
import os, re, shutil, subprocess, sys

ROOT = Path(__file__).resolve().parents[2]
WORK = Path(os.environ.get('TOY_WORK',ROOT.parent / 'output/Toy_build'))
STAGE = WORK / 'project'
RAW = WORK / 'raw'
GODOT = os.environ.get('GODOT', str(Path.home()/'Downloads/Godot_v4.7.2-stable_win64_console.exe'))


def write(dst, data):
    if dst.is_file() and dst.read_bytes() == data: return
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)


def stage():
    RAW.mkdir(exist_ok=True, parents=True)
    for folder in ['assets','data','scenes','scripts']:
        for source in (ROOT/folder).rglob('*'):
            path = source.relative_to(ROOT)
            if not source.is_file() or 'backgrounds' in path.parts or source.name=='fonts.otf': continue
            if source.parent == ROOT/'assets/ui' and source.name.split('.')[0] in ['home','battle','shop','tasks','album','guide','ranking','result','deck']: continue
            data = source.read_bytes()
            if source.name.endswith('.webp.import'):
                data = data.replace(b'compress/mode=0', b'compress/mode=1').replace(b'compress/lossy_quality=0.7\n', b'compress/lossy_quality=0.91\n')
            write(STAGE/path, data)
    for filename in ('project.godot','export_presets.cfg'):
        write(STAGE/filename, (ROOT/filename).read_bytes())
    # Keep every character reachable via card data and game scripts, plus ASCII digits and dates.
    charset=''.join(map(chr,range(32,127))) + '×·—…「」＋－，。！？：、‹›'
    for p in [*ROOT.glob('scripts/*.gd'), ROOT/'data/cards.json']:
        charset+=p.read_text('utf8')
    face=TTFont(ROOT/'assets/fonts.otf',recalcTimestamp=False)
    sub=subset.Subsetter(); sub.populate(text=charset); sub.subset(face)
    for n in (1,4,6):face['name'].setName('FormationSans',n,3,1,1033)
    face.save(STAGE/'assets/fonts.otf')


def run(*args):
    result=subprocess.run([GODOT,'--headless','--path',str(STAGE),*args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    log=result.stdout.decode('utf8',errors='replace')
    (WORK/('import.log' if '--import' in args else 'export.log')).write_text(log,'utf8')
    print(log[-400:]); print('\n'.join(line for line in log.splitlines() if 'ERROR' in line or 'WARNING' in line)[:1100])
    if result.returncode or 'SCRIPT ERROR' in log: raise RuntimeError('Godot export failed')

if __name__=='__main__':
    stage();run('--import');run('--export-release','Toy',str(RAW/'index.html'))
    print([(f.name,f.stat().st_size) for f in RAW.iterdir()])
    if '--raw' not in sys.argv:
        subprocess.run([sys.executable,str(Path(__file__).with_name('pack.py'))],check=True)
