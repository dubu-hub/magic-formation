"""Generate the new beast / tabby illustrations for the feature cards.

Run with the bundled Python from the workspace root:

    python -X utf8 本地生图/generate_feature_cards.py

The script uses the same loopback-only ComfyUI workflow as render.py. Outputs
land in output/imagegen/05-野兽与变形/ and never overwrite the older art sets.
"""
from pathlib import Path

import render


ROOT = Path(__file__).resolve().parent
TARGET = ROOT.parent / "output" / "imagegen" / "05-野兽与变形"

CONFIG = {
    "model": "DreamShaper_8_pruned.safetensors",
    "sampler": "dpmpp_2m",
    "scheduler": "karras",
    "steps": 26,
    "cfg": 7,
    "style": (
        "traditional painterly British fantasy storybook illustration, vintage "
        "book cover art, hand painted gouache, fine ink outlines, textured brush "
        "strokes, dramatic rim lighting, jewel toned chiaroscuro, atmospheric "
        "depth, exquisite details, rich shadows, magical dust, masterpiece"
    ),
    "negative": (
        "text, letters, watermark, signature, logo, typography, symbols, border, "
        "frame, triptych, black and white, plastic, modern, anime, 3d render, cgi, "
        "photo, blurry, poorly drawn, double subject, cropped subject, ugly, "
        "oversaturated, malformed hands"
    ),
    "cards": {
        "C13": {
            "name": "狼人",
            "prompt": (
                "one towering heroic werewolf with shaggy grey-brown fur, glowing "
                "amber eyes, long wolf snout and sharp teeth, powerful clawed hands, "
                "standing alone in a moonlit forest clearing, enormous silver full "
                "moon behind tall pine trees, torn dark waistcoat, cool sapphire "
                "moonlight with warm amber rim light, full body centered"
            ),
            "avoid": (
                "human, person, man, woman, child, multiple wolves, pack, castle, "
                "clothes model, modern city, daylight, cute pet dog, collar, cartoon, "
                "extra arms, extra legs, holding weapon"
            ),
            "width": 704,
            "height": 760,
            "seed": 13130313,
            "steps": 26,
        },
        "C14": {
            "name": "猫",
            "prompt": (
                "one solitary domestic shorthair brown tabby house cat sitting upright "
                "on a sunlit stone windowsill, facing the viewer, round green eyes, "
                "soft orange-brown fur with gentle dark brown tabby stripes and a clear "
                "M marking on its forehead, white chin and chest, paws tucked neatly, "
                "striped tail curled around its paws, old Hogwarts castle window and "
                "warm golden afternoon light behind it, cozy and calm, full body of "
                "the cat centered"
            ),
            "avoid": (
                "tiger, big cat, leopard, lynx, wild animal, jungle, human, person, "
                "girl, boy, multiple cats, two cats, group of cats, kitten, dog, "
                "collar, bell, action pose, dark, running, flying, text, toy, "
                "cropped ears, cropped tail"
            ),
            "width": 704,
            "height": 760,
            "seed": 14091415,
            "steps": 30,
        },
    },
}


def main() -> None:
    (TARGET / "无字插画").mkdir(parents=True, exist_ok=True)
    with render.local_server():
        for key, job in CONFIG["cards"].items():
            raw = render.receive(render.submit(CONFIG, key, job))
            path = TARGET / "无字插画" / f"{key}-{job['name']}.png"
            path.write_bytes(raw)
            print("已生成：", path, flush=True)


if __name__ == "__main__":
    main()
