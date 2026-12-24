"""Seed exploration helper for the extension cards (drafts under output/imagegen)."""
import argparse
import json
import os
import tempfile
import time
from contextlib import nullcontext
from pathlib import Path

import render


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--cards', nargs='*', default=['P13', 'I13', 'C13', 'C14'])
    parser.add_argument('--seeds', type=int, nargs='+', required=True)
    parser.add_argument('--steps', type=int)
    args = parser.parse_args()
    cfg = json.loads((render.ROOT / '新卡配方.json').read_text(encoding='utf-8-sig'))
    dest = args.output.resolve()
    (dest / '无字插画').mkdir(parents=True, exist_ok=True)
    os.environ.setdefault('USERNAME', Path.home().name)
    os.environ.setdefault('TORCHINDUCTOR_CACHE_DIR', str(Path(tempfile.gettempdir()) / 'torchinductor_cards'))
    started = time.monotonic()
    with render.local_server():
        for key in args.cards:
            job = cfg['cards'][key]
            for seed in args.seeds:
                j = job.copy()
                j['seed'] = seed
                if args.steps:
                    j['steps'] = args.steps
                params = {**cfg, 'style': job.get('style', cfg['style']), 'negative': job.get('negative', cfg['negative']),
                          'steps': j.get('steps', cfg['steps'])}
                t = time.monotonic()
                raw = render.receive(render.submit(params, key, j))
                path = dest / '无字插画' / f'{key}-{seed}.png'
                path.write_bytes(raw)
                print(f'{key} seed {seed} -> {path.name} ({time.monotonic()-t:.1f}s)', flush=True)
    print(f'完成：{dest}，总耗时 {time.monotonic()-started:.1f}s')


if __name__ == '__main__':
    main()
