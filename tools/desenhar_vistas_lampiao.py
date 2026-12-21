"""Desenha as 4 vistas (cima, lado, frente, trás) de um lampião de latão,
no formato que a skill sprite-stacking usa para "esculpir" as fatias.

Fluxo completo (o mesmo vale para vistas geradas por IA ou desenhadas à mão):
    python3 tools/desenhar_vistas_lampiao.py
    python3 <skill>/scripts/views_to_slices.py assets/stacks/fontes/lampiao_vistas.png \
        assets/stacks/lampiao_stack32.png --slices 32 --top-nose down --shade 0.2 \
        --preview assets/stacks/fontes/lampiao_check.png
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/stacks/fontes/lampiao_vistas.png"

CONTORNO = (28, 22, 18, 255)
BRONZE = (140, 106, 63, 255)
BRONZE_ESC = (96, 70, 40, 255)
LATAO = (201, 165, 82, 255)
OURO = (238, 196, 98, 255)
VIDRO = (255, 226, 150, 255)
FUNDO = (255, 255, 255, 255)

W, H = 14, 32  # largura e altura nativas com contorno


def side_view():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # de cima (y=0) para baixo (y=H-1)
    d.rectangle([4, 1, 9, 2], fill=LATAO)          # chapéu
    d.rectangle([2, 3, 11, 4], fill=BRONZE)         # aba do chapéu
    d.rectangle([3, 5, 10, 12], fill=VIDRO)         # vidro da lanterna
    d.rectangle([3, 5, 3, 12], fill=LATAO)
    d.rectangle([10, 5, 10, 12], fill=BRONZE_ESC)
    d.rectangle([6, 5, 7, 12], fill=OURO)           # chama
    d.rectangle([2, 13, 11, 14], fill=BRONZE)       # base da lanterna
    d.rectangle([6, 15, 7, 26], fill=BRONZE_ESC)    # poste (2 px, não pisca)
    d.rectangle([4, 20, 9, 21], fill=LATAO)         # anel déco
    d.rectangle([2, 27, 11, 28], fill=LATAO)        # pedestal
    d.rectangle([1, 29, 12, 30], fill=BRONZE)
    return outline(im)


def top_view():
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 12, 12], fill=BRONZE)       # pedestal (o maior)
    d.rectangle([2, 2, 11, 11], fill=LATAO)
    d.rectangle([4, 4, 9, 9], fill=OURO)           # chapéu visto de cima
    return outline(im)


def outline(im):
    """Contorno escuro de 1 px em volta da silhueta."""
    out = im.copy()
    px, po = im.load(), out.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < im.width and 0 <= ny < im.height and px[nx, ny][3] > 0:
                        po[x, y] = CONTORNO
                        break
    return out


def main():
    views = [top_view(), side_view(), side_view(), side_view()]
    scale, gap = 8, 48
    big = [v.resize((v.width * scale, v.height * scale), Image.NEAREST) for v in views]
    sheet = Image.new("RGBA", (sum(b.width for b in big) + gap * 5, max(b.height for b in big) + gap * 2), FUNDO)
    x = gap
    for b in big:
        sheet.alpha_composite(b, (x, gap))
        x += b.width + gap
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print("vistas salvas em", OUT)


if __name__ == "__main__":
    main()
