"""Run small masked inpainting trials on a local ComfyUI instance."""
import argparse
import json
import os
import tempfile
import time
from pathlib import Path

import render


def inpaint_graph(cfg, key, job, source):
    def node(kind, **inputs):
        return {'class_type': kind, 'inputs': inputs}
    model, clip, vae = ['1', 0], ['1', 1], ['1', 2]
    return {
        '1': node('CheckpointLoaderSimple', ckpt_name=cfg['model']),
        '2': node('CLIPTextEncode', clip=clip, text=job['prompt'] + ', ' + cfg['style']),
        '3': node('CLIPTextEncode', clip=clip, text=cfg['negative'] + ', ' + job.get('avoid', '')),
        '4': node('LoadImage', image=source),
        '5': node('VAEEncodeForInpaint', pixels=['4', 0], vae=vae, mask=['4', 1],
                  grow_mask_by=job.get('grow_mask_by', 8)),
        '6': node('KSampler', model=model, positive=['2', 0], negative=['3', 0], latent_image=['5', 0],
                  seed=job['seed'], steps=job.get('steps', 28), cfg=job.get('cfg', 7),
                  sampler_name=cfg['sampler'], scheduler=cfg['scheduler'], denoise=job.get('denoise', 0.9)),
        '9': node('VAEDecode', samples=['6', 0], vae=vae),
        '7': node('SaveImage', images=['9', 0], filename_prefix='Wizard_inpaint_' + key),
    }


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
        for i, item in enumerate(spec):
            source_path = Path(item['input'])
            if not source_path.is_absolute():
                source_path = render.ROOT / source_path
            source = render.upload(source_path)
            params = {**cfg, 'style': item.get('style', cfg['style']),
                      'negative': item.get('negative', cfg['negative'])}
            graph = inpaint_graph(params, item['key'], item, source)
            identifier = render.api('/prompt', {'prompt': graph})['prompt_id']
            t = time.monotonic()
            raw = render.receive(identifier)
            out = dest / (item.get('name') or f"{item['key']}-{item['seed']}-inpaint-{i:02d}.png")
            out.write_bytes(raw)
            print(out.name, f'({time.monotonic()-t:.1f}s)', flush=True)
    print(f'完成：{dest}，总耗时 {time.monotonic()-started:.1f}s')


if __name__ == '__main__':
    main()
