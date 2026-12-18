"""Project adapter for a loopback-only ComfyUI API. No external jobs or credentials."""
import argparse
import json
import os
import io
import socket
import tempfile
from contextlib import contextmanager, nullcontext
import subprocess
import sys
import time
import uuid
from datetime import datetime
from http.client import HTTPConnection
from pathlib import Path
from urllib.parse import urlencode

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT.parent / 'output' / 'imagegen'
PORT = 18271


def api(route, payload=None, *, content_type='application/json', timeout=30):
    http = HTTPConnection('127.0.0.1', PORT, timeout=timeout)
    try:
        body = json.dumps(payload).encode() if isinstance(payload, dict) else payload
        http.request('GET' if body is None else 'POST', route, body, {'Content-Type':content_type})
        reply = http.getresponse()
        data = reply.read()
        if reply.status != 200:
            raise RuntimeError(f'{route}: HTTP {reply.status}: {data[:1200].decode(errors="replace")}')
        return data if reply.getheader('Content-Type','').startswith('image/') else json.loads(data)
    finally:
        http.close()


def upload(png):
    boundary = uuid.uuid4().hex
    name = f'{png.stem}-{boundary[:8]}.png'
    header = f'--{boundary}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n'
    data = header.encode() + png.read_bytes() + f'\r\n--{boundary}--\r\n'.encode()
    return api('/upload/image', data, content_type=f'multipart/form-data; boundary={boundary}')['name']


def workflow(cfg, key, job, source=None):
    def node(kind, **inputs):
        return {'class_type':kind, 'inputs':inputs}
    model, clip, vae = ['1',0], ['1',1], ['1',2]
    graph = {
        '1':node('CheckpointLoaderSimple', ckpt_name=cfg['model']),
        '2':node('CLIPTextEncode', clip=clip, text=job['prompt'] + ', ' + cfg['style']),
        '3':node('CLIPTextEncode', clip=clip, text=cfg['negative'] + ', ' + job.get('avoid','')),
        '4':node('EmptyLatentImage', width=job.get('width',640), height=job.get('height',688), batch_size=1),
        '5':node('KSampler', model=model, positive=['2',0], negative=['3',0], latent_image=['4',0],
                 seed=job['seed'], steps=job.get('steps',cfg['steps']), cfg=job.get('cfg',cfg['cfg']),
                 sampler_name=cfg['sampler'], scheduler=cfg['scheduler'], denoise=job.get('denoise',1.0)),
        '6':node('VAEDecode',samples=['5',0],vae=vae),
        '7':node('SaveImage',images=['6',0],filename_prefix='Wizard_' + key),
    }
    if source:
        graph['8'] = node('LoadImage',image=source)
        graph['4'] = node('VAEEncode',pixels=['8',0],vae=vae)
    return graph


def submit(cfg, key, job):
    source = upload(ROOT/'构图'/job['layout']) if job.get('layout') else None
    graph = workflow(cfg, key, job, source)
    identifier = api('/prompt',{'prompt':graph})['prompt_id']
    print(f'{key} / {job["seed"]}: {identifier}', flush=True)
    return identifier


def receive(identifier):
    deadline = time.monotonic() + 900
    while time.monotonic() < deadline:
        entry = api('/history/' + identifier).get(identifier)
        if entry:
            if not entry['status']['completed'] or '7' not in entry['outputs']:
                raise RuntimeError(str(entry['status']['messages'][-1])[-3200:])
            info = entry['outputs']['7']['images'][0]
            image = api('/view?' + urlencode(info))
            if not image.startswith(b'\x89PNG\r\n\x1a\n'):
                raise RuntimeError('Unexpected output format')
            return image
        time.sleep(1)
    raise TimeoutError(f'No image returned: {identifier}')

@contextmanager
def local_server():
    """Run an isolated, on-demand instance without changing the installed app."""
    global PORT
    base = Path(os.environ.get('COMFY_ZXT', r'E:\ComfyUI\ZXT')).resolve()
    app = base / 'ComfyUI'
    python = base / 'standalone-env' / 'python.exe'
    if not python.is_file() or not (app/'main.py').is_file():
        raise FileNotFoundError(f'请核对 COMFY_ZXT，未找到 ComfyUI：{base}')
    with socket.socket() as sock:
        sock.bind(('127.0.0.1', 0))
        PORT = sock.getsockname()[1]
    temp_root = Path(tempfile.gettempdir()).resolve()
    with tempfile.TemporaryDirectory(dir=temp_root, prefix='wizard_comfy_') as tmp:
        work = Path(tmp).resolve()
        if work.parent != temp_root or not work.name.startswith('wizard_comfy_'):
            raise RuntimeError('临时目录校验失败')
        args = [str(python), '-B', '-u', str(app/'main.py'), '--listen', '127.0.0.1',
                '--port', str(PORT), '--disable-all-custom-nodes', '--disable-api-nodes',
                '--disable-auto-launch', '--database-url', 'sqlite:///:memory:',
                '--disable-metadata', '--preview-method', 'none']
        for name in ('input', 'output', 'user', 'temp'):
            path = work / name
            path.mkdir()
            args += [f'--{name}-directory', str(path)]
        env = dict(os.environ, PYTHONPATH=str(app/'.venv'/'Lib'/'site-packages'),
                   PYTHONNOUSERSITE='1', PYTHONUTF8='1', HF_HUB_OFFLINE='1')
        print(f'正在启动本机 ComfyUI：127.0.0.1:{PORT} …',flush=True)
        server = subprocess.Popen(args, cwd=app, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
        try:
            deadline = time.monotonic() + 180
            while time.monotonic() < deadline:
                if server.poll() is not None:
                    raise RuntimeError(f'ComfyUI 启动失败，退出码 {server.returncode}')
                try:
                    api('/system_stats',timeout=2)
                    break
                except OSError:
                    time.sleep(1)
            else:
                raise TimeoutError('ComfyUI 启动超时')
            yield
        finally:
            if server.poll() is None:
                server.terminate()
                server.wait(timeout=20)


def compose(raw, key):
    frame = Image.open(ROOT/'卡框'/f'{key}.png').convert('RGBA')
    illustration = Image.open(io.BytesIO(raw)).convert('RGBA').resize((1125,1220),Image.Resampling.LANCZOS)
    result = Image.new('RGBA',frame.size)
    result.paste(illustration,(32,35))
    result.alpha_composite(frame)
    if key in ('P05', 'P08', 'S12'):
        from creature_cards import revise_main
        revise_main(result, key)
    return result


def proofsheet(images, path):
    # Use small thumbnails and per-card shadows even when proofing a full set.
    columns = 8 if len(images)>24 else (4 if len(images)>4 else min(2,len(images)))
    rows = (len(images)+columns-1)//columns
    w = 360 if columns==8 else (460 if columns==4 else 640)
    h, pad = w*3//2, max(24,round(w*.07))
    size = (pad+(w+pad)*columns,pad+(h+pad)*rows)
    paper = Image.effect_noise(size,10).convert('L')
    bg = Image.merge('RGB',tuple(paper.point(lambda v: base+(v-128)*.28) for base in (60,46,40)))
    for i,im in enumerate(images):
        x = pad + (i%columns)*(w+pad)
        y = pad + (i//columns)*(h+pad)
        thumb = im.resize((w,h),Image.Resampling.LANCZOS)
        shade = Image.new('L',(w+pad*2,h+pad*2))
        shade.paste(thumb.getchannel('A'),(pad+3,pad+round(w*.018)))
        bg.paste((18,10,8),(x-pad,y-pad,x+w+pad,y+h+pad),shade.filter(ImageFilter.GaussianBlur(w*.021)))
        bg.paste(thumb,(x,y),thumb)
    bg.save(path,quality=95,subsampling=0,optimize=True)


def main():
    parser = argparse.ArgumentParser(description='魔法布阵 · 本地卡牌样图')
    parser.add_argument('cards',nargs='*',help='要生成的卡牌编号，默认为四张')
    parser.add_argument('--all',action='store_true',help='一次重新生成全部 48 张')
    parser.add_argument('--connect',type=int,metavar='PORT',help='复用已运行的本机 ComfyUI 端口')
    parser.add_argument('--seed',type=int,help='改用指定种子，适合单张试稿')
    parser.add_argument('--output',type=Path,help='新的输出文件夹（不覆盖已有文件）')
    args = parser.parse_args()
    if args.all and args.cards:
        parser.error('请使用 --all 或指定编号，不要同时使用。')
    config_file = '全套配方.json' if args.all or args.cards else '配方.json'
    cfg = json.loads((ROOT/config_file).read_text(encoding='utf-8-sig'))
    if args.cards or args.all:
        samples = json.loads((ROOT/'配方.json').read_text(encoding='utf-8-sig'))
        cfg['cards'].update(samples['cards'])
    keys = list(dict.fromkeys(k.upper() for k in (args.cards or cfg['cards'])))
    for key in keys:
        if key not in cfg['cards']:
            parser.error('可用编号：' + ', '.join(cfg['cards']))
    target = args.output or OUTPUT/datetime.now().strftime('%Y%m%d-%H%M%S')
    if target.exists() and (not target.is_dir() or any(p.is_file() or p.is_symlink() for p in target.rglob('*'))):
        parser.error(f'为避免覆盖旧图，请换一个文件夹：{target}')
    global PORT
    if args.connect:
        PORT = args.connect
    with (nullcontext() if args.connect else local_server()):
        models = api('/object_info/CheckpointLoaderSimple')['CheckpointLoaderSimple']['input']['required']['ckpt_name'][0]
        if cfg['model'] not in models:
            raise FileNotFoundError('本机缺少模型：' + cfg['model'])
        images = []
        for key in keys:
            job = cfg['cards'][key].copy()
            if args.seed is not None:
                job['seed'] = args.seed
            data = receive(submit(cfg, key, job))
            (target/'无字插画').mkdir(parents=True, exist_ok=True)
            name = f'{key}-{job["name"]}.png'
            (target/'无字插画'/name).write_bytes(data)
            composed = compose(data,key)
            composed.save(target/name,compress_level=5)
            if len(keys)>1:
                composed.thumbnail((640,960),Image.Resampling.LANCZOS)
                images.append(composed)
            print('已生成：',target/name,flush=True)
        if len(images)>1:
            proofsheet(images,target/'四类卡牌预览.jpg' if len(images)==4 else target/'卡牌预览.jpg')
    print('已完成：',target.resolve())


if __name__ == '__main__':
    main()



