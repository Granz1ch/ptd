#!/usr/bin/env python3
"""Обработка арта питомцев:
- реальные AI-портреты: центр-кроп в квадрат, ресайз 512, оптимизация;
- для недостающих питомцев: процедурная заглушка (градиент редкости + инициал).
Запуск: python3 tools/process_art.py"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PETS_DIR = os.path.join(ROOT, "assets", "pets")
FONT = os.path.join(ROOT, "assets", "fonts", "RussoOne-Regular.ttf")

RARITIES = {
    "common": ("#9aa5b1", 0), "rare": ("#4d9fff", 1), "epic": ("#b153ff", 2),
    "legendary": ("#ffaa2b", 3), "mythic": ("#ff3b5c", 4), "galactic": ("#35d6ff", 5),
    "plasma": ("#ff5ef0", 6), "transcendent": ("#f2f7ff", 7), "god": ("#ffd24a", 8),
}

PETS = {
    "hamster": ("Хомяк", "common"), "chick": ("Цыпа", "common"), "snail": ("Улитка", "common"),
    "goldfish": ("Рыбка", "common"), "cat": ("Котик", "rare"), "puppy": ("Пёсик", "rare"),
    "bunny": ("Зайка", "rare"), "fox": ("Лис", "epic"), "bear": ("Медведь", "epic"),
    "owl": ("Сова", "epic"), "lion": ("Лев", "legendary"), "panda": ("Панда", "legendary"),
    "unicorn": ("Единорог", "mythic"), "dragon": ("Дракончик", "mythic"),
    "alien": ("Галактик", "galactic"), "starwhale": ("Звёздный кит", "galactic"),
    "plasmadog": ("Плазмик", "plasma"), "cometfox": ("Комета", "plasma"),
    "trex": ("Ти-Рекс", "transcendent"), "kraken": ("Кракен", "transcendent"),
    "godpet": ("БОГ ПИТОМЦЕВ", "god"),
}


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def process_real(path):
    img = Image.open(path).convert("RGB")
    w, h = img.size
    side = min(w, h)
    img = img.crop(((w - side) // 2, (h - side) // 2, (w + side) // 2, (h + side) // 2))
    img = img.resize((512, 512), Image.LANCZOS)
    img.save(path, optimize=True)
    return "real", (w, h)


def lerp(a, b, k):
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


def make_placeholder(path, name, rarity):
    hexc, tier = RARITIES[rarity]
    base = hex2rgb(hexc)
    dark = tuple(int(c * 0.25) for c in base)
    size = 512
    img = Image.new("RGB", (size, size), hex2rgb("#1b2330"))
    d = ImageDraw.Draw(img)
    cx, cy, R = size // 2, size // 2, 205
    # Радиальный градиент.
    for r in range(R, 0, -2):
        k = r / R
        col = lerp(base, dark, 1.0 - k)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    # Блёстки для высоких тиров.
    import random
    rnd = random.Random(tier * 7 + 1)
    for _ in range(60 if tier >= 5 else 0):
        a = rnd.random() * math.tau
        rr = rnd.uniform(90, 200)
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
        s = rnd.randint(2, 5)
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 255))
    # Кольцо редкости.
    ring_w = 14
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=base, width=ring_w)
    if tier >= 3:
        d.ellipse([cx - R + 18, cy - R + 18, cx + R - 18, cy + R - 18], outline=lerp(base, (255, 255, 255), 0.5), width=4)
    # Лапка.
    paw = (255, 255, 255)
    pr = R * 0.42
    for dx, dy in [(-0.55, -0.55), (0, -0.78), (0.55, -0.55)]:
        r = pr * 0.30
        d.ellipse([cx + dx * pr - r, cy + dy * pr - r, cx + dx * pr + r, cy + dy * pr + r], fill=paw)
    d.ellipse([cx - pr * 0.62, cy - pr * 0.15, cx + pr * 0.62, cy + pr * 0.85], fill=paw)
    # Инициал.
    try:
        font = ImageFont.truetype(FONT, 72)
        letter = name[0]
        bb = d.textbbox((0, 0), letter, font=font)
        d.text((cx - (bb[2] - bb[0]) / 2 - bb[0], cy + pr * 0.9), letter, font=font, fill=paw)
    except Exception as e:
        print("font fail:", e)
    img.save(path, optimize=True)
    return "placeholder", (size, size)


def main():
    report = []
    for pid, (name, rarity) in PETS.items():
        path = os.path.join(PETS_DIR, pid + ".png")
        if os.path.exists(path):
            try:
                report.append((pid,) + process_real(path))
                continue
            except Exception as e:
                print("process fail", pid, e)
        report.append((pid,) + make_placeholder(path, name, rarity))
    for pid, kind, size in report:
        print(f"{pid:10s} {kind:12s} {size}")


if __name__ == "__main__":
    main()
