"""Run image-to-image composition trials (local ComfyUI only)."""
import argparse
import json
import os
import tempfile
import time
from pathlib import Path

import render


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('spec', type=Path)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    spec = json.loads(args.spec.read_text(encoding='utf-8-sig'))
    cfg = json.loads((render.ROOT / '新卡配方.json').read_text(encoding='utf-8-sig'))
    dest = args.output.resolve()
    dest.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault('USERNAME', Path.home().name)
    os.environ.setdefault('TORCHINDUCTOR_CACHE_DIR', str(Path(tempfile.gettempdir()) / 'torchinductor_cards'))
    started = time.monotonic()
    with render.local_server():
        for item in spec:
            layout = Path(item['layout'])
            if not layout.is_absolute():
                layout = render.ROOT / layout
            source = render.upload(layout)
            job = {
                'seed': item['seed'], 'prompt': item['prompt'], 'avoid': item.get('avoid', ''),
                'width': item.get('width', 704), 'height': item.get('height', 760),
                'steps': item.get('steps', 28), 'cfg': item.get('cfg', 7), 'denoise': item.get('denoise', 0.65),
                'layout': layout.name,
            }
            params = {**cfg, 'style': item.get('style', cfg['style']),
                      'negative': item.get('negative', cfg['negative'])}
            graph = render.workflow(params, item['key'], job, source)
            identifier = render.api('/prompt', {'prompt': graph})['prompt_id']
            t = time.monotonic()
            raw = render.receive(identifier)
            out = dest / f"{item['key']}-{item['seed']}-d{job['denoise']}.png"
            out.write_bytes(raw)
            print(f"{out.name} ({time.monotonic()-t:.1f}s)", flush=True)
    print(f'完成：{dest}，总耗时 {time.monotonic()-started:.1f}s')


if __name__ == '__main__':
    main()
