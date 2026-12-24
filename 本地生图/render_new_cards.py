"""Render the four extension-card illustrations through the project's local ComfyUI."""
import argparse
import json
import os
import tempfile
from contextlib import nullcontext
from pathlib import Path

import render


def main():
    parser = argparse.ArgumentParser(description='魔法布阵 · 新卡四张本机插画')
    parser.add_argument('cards', nargs='*', help='如 P13 I13 C13 C14，默认全部')
    parser.add_argument('--connect', type=int)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--seed', type=int)
    args = parser.parse_args()

    cfg = json.loads((render.ROOT / '新卡配方.json').read_text(encoding='utf-8-sig'))
    keys = list(dict.fromkeys(k.upper() for k in (args.cards or cfg['cards'])))
    if not set(keys).issubset(cfg['cards']):
        parser.error('可用编号：' + ', '.join(cfg['cards']))

    dest = args.output.resolve()
    if dest.exists() and (not dest.is_dir() or any(p.is_file() or p.is_symlink() for p in dest.rglob('*'))):
        parser.error(f'请选择空目录，以免覆盖已有图片：{dest}')
    (dest / '无字插画').mkdir(parents=True, exist_ok=True)
    try:
        dest.relative_to(render.ROOT.parent)
    except ValueError:
        parser.error('输出目录需位于工程内，便于留档。')

    if args.connect:
        render.PORT = args.connect
    else:
        os.environ.setdefault('USERNAME', Path.home().name)
        os.environ.setdefault('TORCHINDUCTOR_CACHE_DIR', str(Path(tempfile.gettempdir()) / 'torchinductor_cards'))
    with (nullcontext() if args.connect else render.local_server()):
        for key in keys:
            job = cfg['cards'][key].copy()
            if args.seed is not None:
                job['seed'] = args.seed
            params = {**cfg, 'style': job.get('style', cfg['style']), 'negative': job.get('negative', cfg['negative']),
                      'steps': job.get('steps', cfg['steps'])}
            raw = render.receive(render.submit(params, key, job))
            path = dest / '无字插画' / f"{key}-{job['name']}.png"
            path.write_bytes(raw)
            print('已生成', path, flush=True)
    print('完成：', dest)


if __name__ == '__main__':
    main()
