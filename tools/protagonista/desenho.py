import numpy as np, sys
from PIL import Image
PAL = {
 'O':'#0b0a0d',
 '1':'#231e1f','2':'#342d2e','3':'#4a4142','4':'#62585a','5':'#7e7274',
 'v':'#1b171b','V':'#2b252b','B':'#6a635d',
 'p':'#121013','P':'#1f1b20','q':'#2f2a31',
 'w':'#e6e0d6','x':'#aaa29b',
 'k':'#45121b','r':'#6e1e2a','R':'#9a313e',
 's':'#e8b898','t':'#c08a6e','u':'#8a5a48',
 'h':'#0e0c0f','H':'#1f1a1e','J':'#332b31',
 'e':'#1a1012',
 'g':'#151215','G':'#2d282c',
 'n':'#0f0d10','N':'#29242a','M':'#4d464c',
 'y':'#8c857c', 'b':'#0f0d10',
}
ROWS = open(sys.argv[1]).read().split('\n')
ROWS = [r.rstrip() for r in ROWS if r.strip() and not r.startswith('#')]
W = max(len(r) for r in ROWS); H = len(ROWS)
img = np.zeros((H, W, 4), np.uint8)
for y, r in enumerate(ROWS):
    for x, c in enumerate(r):
        if c in PAL:
            h = PAL[c].lstrip('#'); img[y, x, :3] = [int(h[i:i+2], 16) for i in (0, 2, 4)]; img[y, x, 3] = 255
        elif c != '.':
            raise SystemExit(f'cor desconhecida {c!r} na linha {y}')
ys = np.nonzero(img[..., 3].any(1))[0]
print('altura', ys.max() - ys.min() + 1, 'largura', W, 'cores', len({c for r in ROWS for c in r if c in PAL}))
Image.fromarray(img).save(sys.argv[2])
bg = np.zeros_like(img); bg[..., :3] = (46, 49, 56); a = img[..., 3:4] / 255
o = (img[..., :3] * a + bg[..., :3] * (1 - a)).astype(np.uint8)
Image.fromarray(o).resize((W * 10, H * 10), 0).save(sys.argv[2].replace('.png', '_x10.png'))
