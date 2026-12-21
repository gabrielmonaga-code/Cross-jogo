"""Gera a arte PROVISÓRIA (placeholder) do protótipo.

Tudo aqui é para ser substituído pela arte final. Rode com:
    python3 tools/gerar_arte_provisoria.py
Precisa do Pillow (pip install pillow).
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
random.seed(7)

# Paleta "Déco Litúrgico" (resumo do Cross Codex)
PERGAMINHO = (232, 220, 192, 255)
MUSGO = (74, 93, 58, 255)
MUSGO_ESC = (52, 68, 42, 255)
MUSGO_CLA = (96, 118, 76, 255)
BRONZE = (140, 106, 63, 255)
LATAO = (201, 165, 82, 255)
OURO = (207, 162, 74, 255)
COBALTO = (47, 79, 168, 255)
VINHO = (110, 30, 42, 255)
VINHO_ESC = (70, 18, 28, 255)
PEDRA = (88, 84, 78, 255)
PEDRA_ESC = (58, 55, 52, 255)
PEDRA_CLA = (116, 110, 100, 255)
TRANSP = (0, 0, 0, 0)

TW, TH = 64, 32  # tile isométrico


def out(rel):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    return p


def diamond(ox, oy, w=TW, h=TH):
    return [(ox + w // 2, oy), (ox + w - 1, oy + h // 2), (ox + w // 2, oy + h - 1), (ox, oy + h // 2)]


def inside_diamond(x, y, w=TW, h=TH):
    return abs(x - w / 2 + 0.5) / (w / 2) + abs(y - h / 2 + 0.5) / (h / 2) <= 1.0


def floor_tile(variant):
    im = Image.new("RGBA", (TW, TH), TRANSP)
    px = im.load()
    for y in range(TH):
        for x in range(TW):
            if inside_diamond(x, y):
                n = random.random()
                vein = math.sin((x * 0.35 + y * 0.9 + variant * 3.1)) > 0.93
                c = MUSGO_CLA if vein else (MUSGO if n > 0.18 else MUSGO_ESC)
                px[x, y] = c
    d = ImageDraw.Draw(im)
    d.polygon(diamond(0, 0), outline=MUSGO_ESC)
    if variant == 1:  # incrustação de latão art déco
        d.polygon(diamond(16, 8, 32, 16), outline=LATAO)
    if variant == 2:
        d.line([(TW // 2, 4), (TW // 2, TH - 5)], fill=BRONZE)
        d.line([(8, TH // 2), (TW - 9, TH // 2)], fill=BRONZE)
    return im


def wall_block():
    # bloco isométrico: topo (64x32) + laterais de 32px de altura
    im = Image.new("RGBA", (TW, TH + 32), TRANSP)
    d = ImageDraw.Draw(im)
    d.polygon([(0, 16), (32, 32), (32, 63), (0, 47)], fill=PEDRA)
    d.polygon([(63, 16), (32, 32), (32, 63), (63, 47)], fill=PEDRA_ESC)
    d.polygon(diamond(0, 0), fill=PEDRA_CLA, outline=PEDRA_ESC)
    # friso de latão
    d.line([(0, 40), (32, 56), (63, 40)], fill=BRONZE)
    for i in range(6):
        x = random.randint(4, 58)
        y = random.randint(24, 52)
        im.putpixel((x, y), PEDRA_CLA)
    return im


def low_rail():
    # mureta baixa de latão para as bordas da frente (não tapa o jogador)
    im = Image.new("RGBA", (TW, TH + 32), TRANSP)
    d = ImageDraw.Draw(im)
    top = 24
    d.polygon([(0, top + 16), (32, top + 32), (32, top + 39), (0, top + 23)], fill=BRONZE)
    d.polygon([(63, top + 16), (32, top + 32), (32, top + 39), (63, top + 23)], fill=(110, 82, 48, 255))
    d.polygon(diamond(0, top), outline=LATAO)
    return im


def pillar():
    w, h = 32, 96
    im = Image.new("RGBA", (w, h), TRANSP)
    d = ImageDraw.Draw(im)
    d.ellipse([2, h - 14, w - 3, h - 2], fill=PEDRA_ESC)
    d.rectangle([7, 14, w - 8, h - 8], fill=PERGAMINHO)
    d.rectangle([w - 13, 14, w - 8, h - 8], fill=(196, 182, 150, 255))
    for x in (11, 16, 21):
        d.line([(x, 18), (x, h - 12)], fill=(204, 190, 160, 255))
    # capitel escalonado de latão
    d.rectangle([3, 8, w - 4, 14], fill=LATAO)
    d.rectangle([6, 3, w - 7, 8], fill=OURO)
    d.rectangle([3, h - 12, w - 4, h - 7], fill=BRONZE)
    return im


def brazier():
    w, h = 24, 40
    im = Image.new("RGBA", (w, h), TRANSP)
    d = ImageDraw.Draw(im)
    d.rectangle([10, 14, 13, h - 4], fill=BRONZE)
    d.rectangle([5, h - 5, 18, h - 2], fill=BRONZE)
    d.polygon([(2, 8), (21, 8), (16, 15), (7, 15)], fill=LATAO)
    d.ellipse([7, 1, 16, 10], fill=(255, 214, 120, 255))
    d.ellipse([9, 3, 14, 8], fill=(255, 250, 220, 255))
    return im


def corrompido():
    # inimigo provisório: figura curvada vinho com olhos amarelos
    w, h = 48, 64
    im = Image.new("RGBA", (w, h), TRANSP)
    d = ImageDraw.Draw(im)
    d.ellipse([10, h - 8, w - 11, h - 2], fill=(0, 0, 0, 90))
    d.polygon([(14, h - 4), (18, 30), (30, 30), (34, h - 4)], fill=VINHO_ESC)
    d.ellipse([11, 18, 37, 46], fill=VINHO)
    d.ellipse([15, 8, 33, 26], fill=VINHO)
    d.line([(12, 30), (5, 48)], fill=VINHO, width=4)
    d.line([(36, 30), (43, 48)], fill=VINHO, width=4)
    d.rectangle([19, 15, 21, 17], fill=(240, 210, 60, 255))
    d.rectangle([27, 15, 29, 17], fill=(240, 210, 60, 255))
    d.line([(20, 21), (28, 21)], fill=(230, 220, 200, 255))
    return im


def npc_cello():
    # Cello provisório: terno escuro, cabelo grisalho
    w, h = 40, 72
    im = Image.new("RGBA", (w, h), TRANSP)
    d = ImageDraw.Draw(im)
    d.ellipse([8, h - 7, w - 9, h - 2], fill=(0, 0, 0, 90))
    d.rectangle([13, 44, 19, h - 4], fill=(30, 30, 36, 255))
    d.rectangle([21, 44, 27, h - 4], fill=(30, 30, 36, 255))
    d.rectangle([10, 22, 30, 48], fill=(38, 40, 48, 255))
    d.polygon([(17, 22), (20, 32), (23, 22)], fill=PERGAMINHO)
    d.line([(20, 24), (20, 31)], fill=VINHO)
    d.ellipse([13, 6, 27, 22], fill=(214, 176, 140, 255))
    d.rectangle([13, 5, 27, 10], fill=(200, 200, 205, 255))
    d.point((24, 40), fill=OURO)  # corrente do relógio de bolso
    d.line([(24, 40), (28, 42)], fill=OURO)
    return im


def portrait(name, base):
    w, h = 160, 200
    im = Image.new("RGBA", (w, h), (24, 22, 20, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=BRONZE, width=4)
    d.rectangle([6, 6, w - 7, h - 7], outline=LATAO, width=1)
    # arco escalonado déco no topo
    for i, c in enumerate((LATAO, BRONZE, OURO)):
        d.arc([20 + i * 8, 14 + i * 8, w - 21 - i * 8, 120 - i * 8], 180, 360, fill=c, width=2)
    d.ellipse([52, 50, 108, 112], fill=base)
    d.polygon([(30, h - 8), (50, 112), (110, 112), (130, h - 8)], fill=base)
    d.text((w // 2 - 28, h - 30), "RETRATO", fill=PERGAMINHO)
    d.text((w // 2 - 24, h - 18), name, fill=LATAO)
    return im


def stack_relicario(size=24, slices=14):
    """Relicário de latão em fatias (sprite stacking), do chão para cima."""
    sheet = Image.new("RGBA", (size * slices, size), TRANSP)
    for i in range(slices):
        im = Image.new("RGBA", (size, size), TRANSP)
        d = ImageDraw.Draw(im)
        if i < 2:  # base de bronze
            d.rectangle([2, 4, size - 3, size - 5], fill=BRONZE)
        elif i < 10:  # corpo de madeira com cantos de latão
            d.rectangle([3, 5, size - 4, size - 6], fill=(92, 60, 38, 255))
            for (x, y) in [(3, 5), (size - 4, 5), (3, size - 6), (size - 4, size - 6)]:
                d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=LATAO)
            if i in (5, 6):
                d.rectangle([3, 5, size - 4, size - 6], outline=LATAO)
        elif i < 13:  # tampa
            inset = i - 9
            d.rectangle([2 + inset, 4 + inset, size - 3 - inset, size - 5 - inset], fill=LATAO)
        else:  # cruz no topo
            d.rectangle([size // 2 - 1, 7, size // 2, size - 8], fill=OURO)
            d.rectangle([7, size // 2 - 1, size - 8, size // 2], fill=OURO)
        sheet.paste(im, (i * size, 0))
    return sheet


def stack_coluna(size=20, slices=40):
    """Coluna art déco em fatias, para comparar com o pilar desenhado à mão."""
    sheet = Image.new("RGBA", (size * slices, size), TRANSP)
    c = size // 2
    for i in range(slices):
        im = Image.new("RGBA", (size, size), TRANSP)
        d = ImageDraw.Draw(im)
        if i < 3 or i > slices - 4:
            d.rectangle([1, 1, size - 2, size - 2], fill=LATAO if i > slices - 4 else BRONZE)
        else:
            r = 6 if i % 6 else 7
            d.ellipse([c - r, c - r, c + r - 1, c + r - 1], fill=PERGAMINHO)
            d.ellipse([c - r, c - r, c + r - 1, c + r - 1], outline=(196, 182, 150, 255))
        sheet.paste(im, (i * size, 0))
    return sheet


def touch_circle(size, ring, fill_alpha):
    """Círculo dos controles de toque (latão sobre fundo escuro translúcido)."""
    im = Image.new("RGBA", (size, size), TRANSP)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, size - 2, size - 2], fill=(20, 18, 16, fill_alpha), outline=LATAO, width=ring)
    return im


def light_texture(size=256):
    im = Image.new("RGBA", (size, size), TRANSP)
    px = im.load()
    c = size / 2
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - c + 0.5, y - c + 0.5) / c
            a = max(0.0, 1.0 - r) ** 1.6
            px[x, y] = (255, 255, 255, int(a * 255))
    return im


def main():
    floors = Image.new("RGBA", (TW * 3, TH), TRANSP)
    for i in range(3):
        floors.paste(floor_tile(i), (i * TW, 0))
    floors.save(out("assets/tiles/piso_marmore.png"))
    walls = Image.new("RGBA", (TW * 2, TH + 32), TRANSP)
    walls.paste(wall_block(), (0, 0))
    walls.paste(low_rail(), (TW, 0))
    walls.save(out("assets/tiles/bloco_parede.png"))
    pillar().save(out("assets/props/pilar_deco.png"))
    brazier().save(out("assets/props/braseiro.png"))
    corrompido().save(out("assets/sprites/inimigos/corrompido.png"))
    npc_cello().save(out("assets/sprites/npcs/cello.png"))
    portrait("CELLO", (38, 40, 48, 255)).save(out("assets/retratos/cello.png"))
    portrait("PAULO", (60, 64, 80, 255)).save(out("assets/retratos/paulo.png"))
    light_texture().save(out("assets/luz/luz_suave.png"))
    touch_circle(48, 2, 140).save(out("assets/ui/toque_botao.png"))
    touch_circle(96, 2, 90).save(out("assets/ui/toque_base.png"))
    touch_circle(40, 3, 200).save(out("assets/ui/toque_manete.png"))
    stack_relicario().save(out("assets/stacks/relicario_stack14.png"))
    stack_coluna().save(out("assets/stacks/coluna_stack40.png"))
    # exemplo para a pasta de testes (o jogador pode apagar)
    stack_relicario().save(out("teste_visual/exemplo_relicario_stack14.png"))
    print("arte provisória gerada")


if __name__ == "__main__":
    main()
