"""Render animal illustrations on the same loopback-only ComfyUI as render.py."""
import argparse
import json
import os
import tempfile
from contextlib import nullcontext
from datetime import datetime
from pathlib import Path
import render


def main():
    parser = argparse.ArgumentParser(description='神奇动物衍生池 · 本机插画')
    parser.add_argument('cards', nargs='*', help='如 C01 C02，默认全部')
    parser.add_argument('--connect', type=int)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--seed', type=int)
    parser.add_argument('--art-only', action='store_true')
    args = parser.parse_args()
    cfg = json.loads((render.ROOT / '神奇动物配方.json').read_text(encoding='utf-8-sig'))
    keys = list(dict.fromkeys(k.upper() for k in (args.cards or cfg['cards'])))
    if not set(keys).issubset(cfg['cards']):
        parser.error('可用编号：' + ', '.join(cfg['cards']))
    dest = args.output or render.OUTPUT / datetime.now().strftime('神奇动物-%Y%m%d-%H%M%S')
    if dest.exists() and (not dest.is_dir() or any(p.is_file() or p.is_symlink() for p in dest.rglob('*'))):
        parser.error('请选择空目录，以免覆盖已有图片。')
    images = dest / '无字插画'
    images.mkdir(parents=True, exist_ok=True)
    if args.connect:
        render.PORT = args.connect
    else:
        os.environ.setdefault('USERNAME', Path.home().name)
        os.environ.setdefault('TORCHINDUCTOR_CACHE_DIR', str(Path(tempfile.gettempdir())/'torchinductor_cards'))
    with (nullcontext() if args.connect else render.local_server()):
        for key in keys:
            job = cfg['cards'][key].copy()
            if args.seed is not None:
                job['seed'] = args.seed
            params = {**cfg, 'style': job.get('style', cfg['style']), 'negative': job.get('negative', cfg['negative'])}
            raw = render.receive(render.submit(params, key, job))
            (images / f"{key}-{job['name']}.png").write_bytes(raw)
            print('已生成', key, job['name'], flush=True)
    if not args.art_only:
        from creature_cards import compose_set
        compose_set(dest, keys)
    print('完成：', dest.resolve())


if __name__ == '__main__':
    main()
