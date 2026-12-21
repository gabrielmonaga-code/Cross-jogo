#!/usr/bin/env python3
"""Sr. Cruz: senhor de terno e gravata, cabelo grisalho. Um quadro parado,
64 px de altura, câmera isométrica do jogo (30° de elevação).

O boneco é montado em formas 3D e renderizado 4x maior; depois cada bloco
4x4 vira um pixel (material mais frequente + luz média), com rampas de cor
fixas e contorno seletivo (cor escura do próprio material).

Uso: python3 tools/personagens/sr_cruz.py saida.png [graus_de_giro]
"""
import math
import sys

import numpy as np
from PIL import Image

SS = 4                      # supersampling
PITCH = math.radians(-22)    # cabeça levemente erguida para o rosto aparecer na câmera de cima
ALTURA_PX = 64
ELEV = math.radians(30.0)
FW, FH = 48, 72             # quadro final
ORIG = (24, 68)             # pés
CAM_R = np.array([1.0, 0, 0])
CAM_D = np.array([0, math.cos(ELEV), -math.sin(ELEV)])
CAM_U = np.array([0, math.sin(ELEV), math.cos(ELEV)])
LUZ = np.array([-0.6, -0.5, 0.65]); LUZ /= np.linalg.norm(LUZ)
CONTRA = np.array([0.7, 0.6, 0.35]); CONTRA /= np.linalg.norm(CONTRA)


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


RAMPAS = {
    # terno grafite azulado
    "terno":   ["#14161d", "#1e222c", "#2a303c", "#39414f", "#4c5566", "#5f6a7c"],
    "lapela":  ["#181b23", "#252a35", "#333a48", "#454e5f", "#5a6477", "#6f7b8f"],
    "calca":   ["#111319", "#1b1e26", "#262a34", "#333845", "#434a59"],
    "camisa":  ["#7d7f86", "#a3a4a8", "#c7c6c4", "#e3e0da", "#f4f1ea"],
    "gravata": ["#15241c", "#1f3428", "#2c4736", "#3d5d46", "#527656"],  # verde-musgo
    "prende":  ["#5a4524", "#8c6a3f", "#c9a552", "#e8cf86"],              # latão
    "lenco":   ["#9c9480", "#c8bea4", "#e8dcc0"],
    "pele":    ["#5e3a2e", "#86543f", "#ad7558", "#cf9a7a", "#e6b898", "#f2cfb2"],
    "cabelo":  ["#4a4a4f", "#6c6c71", "#8e8e92", "#b3b2b3", "#d3d1ce", "#ebe8e2"],
    "sobrancelha": ["#5c5b5e", "#828084", "#a8a6a7"],
    "olho":    ["#14100f", "#2a201d"],
    "sapato":  ["#0d0b0c", "#1a1517", "#2b2326", "#45393b", "#6a5a5a"],
    "botao":   ["#2a2220", "#4a3b33", "#6e5a4c"],
}
MATS = list(RAMPAS)
MID = {m: i for i, m in enumerate(MATS)}
RGB = [[hx(c) for c in RAMPAS[m]] for m in MATS]


# ---------------------------------------------------------------- SDF
def ln(v):
    return np.sqrt(np.einsum("ij,ij->i", v, v))


def cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a = np.asarray(a, float); b = np.asarray(b, float)
    pa = p - a; ba = b - a
    h = np.clip(pa @ ba / (ba @ ba), 0, 1)
    return ln(pa - np.outer(h, ba)) - (ra + (rb - ra) * h)


def eli(p, c, r):
    r = np.asarray(r, float)
    q = (p - np.asarray(c, float)) / r
    k0 = ln(q); k1 = ln(q / r)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def caixa(p, c, b, raio=0.0):
    q = np.abs(p - np.asarray(c, float)) - np.asarray(b, float) + raio
    return ln(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - raio


def suave(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def ik(a, t, l1, l2, polo):
    a = np.asarray(a, float); t = np.asarray(t, float)
    v = t - a; d = min(max(np.linalg.norm(v), 1e-3), l1 + l2 - 1e-3)
    u = v / np.linalg.norm(v)
    x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    pp = np.asarray(polo, float); pp = pp - u * (pp @ u); pp /= np.linalg.norm(pp)
    return a + u * x + pp * h, a + u * d


# ---------------------------------------------------------------- modelo
def modelo():
    F = []  # (material, grupo, fn)

    def add(m, g, fn):
        F.append((MID[m], g, fn))

    # Pernas (levemente afastadas, peso na direita)
    for lado, g in ((-1, "perna_e"), (1, "perna_d")):
        quad = np.array([lado * 2.3, 0.0, 27.0])
        pe = np.array([lado * 2.5, 0.3 if lado < 0 else -0.3, 2.3])
        joelho, torn = ik(quad, pe, 12.3, 12.2, (0, 1, 0))
        add("calca", g, lambda q, a=quad, b=joelho: cap(q, a, b, 2.35, 2.05))
        add("calca", g, lambda q, a=joelho, b=torn: cap(q, a, b, 2.05, 1.85))
        # vinco da calça: aresta frontal levemente saliente
        add("calca", g, lambda q, a=quad + [0, 1.7, -1], b=torn + [0, 1.4, 1]: cap(q, a, b, 0.55))
        add("sapato", g, lambda q, c=torn + [0, 1.7, -1.4]: suave(
            eli(q, c, (1.75, 3.4, 1.25)), eli(q, torn + [0, -0.3, -0.9], (1.6, 1.8, 1.3)), 0.6))
        add("sapato", g, lambda q, c=torn + [0, 0.2, -2.15]: caixa(q, c, (1.85, 3.6, 0.25), 0.2))  # sola

    # Tronco: camisa por baixo
    pel = np.array([0, 0, 27.0])
    add("camisa", "frente", lambda q: cap(q, pel + [0, 0, 2], pel + [0, 0.2, 13.5], 3.8, 4.2))
    # gravata + prendedor
    add("gravata", "frente", lambda q: cap(q, [0, 4.35, 40.2], [0, 4.6, 31.0], 0.75, 1.15))
    add("gravata", "tronco", lambda q: eli(q, [0, 4.25, 40.6], (1.0, 0.7, 0.8)))
    add("prende", "tronco", lambda q: caixa(q, [0, 5.05, 36.0], (1.2, 0.25, 0.22), 0.1))
    # gola da camisa
    for s in (-1, 1):
        add("camisa", "tronco", lambda q, s=s: cap(q, [s * 0.6, 3.7, 42.0], [s * 1.9, 3.5, 40.4], 0.6))

    # Paletó: casca aberta em V até o botão, fechada abaixo, aberta de novo na barra
    topo = np.array([0, -0.2, 41.0]); barra = np.array([0, 0.2, 21.0])

    def paleto(q):
        c = cap(q, topo, barra, 5.4, 5.6)
        c = suave(c, cap(q, [-5.6, -0.3, 40.2], [5.6, -0.3, 40.2], 2.4), 1.2)   # ombros
        c = suave(c, eli(q, [0, 0.3, 35], (5.0, 3.7, 4.6)), 0.6)               # peito
        casca = np.abs(c) - 0.6
        z = q[:, 2]
        g = np.where(z > 31.0, 0.5 + (z - 31.0) * 0.19, np.where(z < 24.5, (24.5 - z) * 0.55, -1))
        abertura = np.maximum(np.abs(q[:, 0]) - g, -(q[:, 1] - 0.5))
        casca = np.maximum(casca, -abertura)
        return np.maximum(casca, (barra[2] + 0.4) - z)

    add("terno", "tronco", paleto)

    # lapelas: placas finas ao lado do V, com entalhe
    def lapela(q, s):
        a = np.array([s * 2.7, 4.9, 41.6]); b = np.array([s * 0.75, 5.5, 31.2])
        d = cap(q, a, b, 0.55)
        larg = cap(q, a + [s * 1.3, -0.6, -1.2], b + [s * 0.6, -0.1, 0.8], 0.5)
        d = suave(d, larg, 0.8)
        entalhe = eli(q, [s * 3.5, 4.0, 39.0], (0.9, 1.5, 0.6))
        return np.maximum(d, -entalhe)

    for s in (-1, 1):
        add("lapela", "lapela_%d" % s, lambda q, s=s: lapela(q, s))
    # gola do paletó atrás do pescoço
    add("lapela", "tronco", lambda q: np.maximum(np.abs(cap(q, [0, -0.6, 41.0], [0, -1.0, 43.6], 3.3, 2.9)) - 0.5,
                                                np.maximum(-(np.abs(q[:, 0]) - 1.8), 0) * 0 + (q[:, 1] - 2.2)))
    # botões, bolsos, lenço
    add("botao", "tronco", lambda q: eli(q, [0, 5.35, 29.6], (0.6, 0.4, 0.6)))
    add("botao", "tronco", lambda q: eli(q, [0, 5.3, 26.4], (0.6, 0.4, 0.6)))
    for s in (-1, 1):
        add("lapela", "tronco", lambda q, s=s: caixa(q, [s * 3.4, 4.9, 25.0], (1.7, 0.3, 0.35), 0.15))
    add("lapela", "tronco", lambda q: caixa(q, [3.0, 5.15, 36.1], (1.2, 0.25, 0.22), 0.1))
    add("lenco", "tronco", lambda q: np.maximum(eli(q, [3.0, 5.0, 36.8], (1.1, 0.45, 0.8)), 36.2 - q[:, 2]))

    # Braços relaxados ao lado do corpo, mãos levemente à frente
    for s, g in ((-1, "braco_e"), (1, "braco_d")):
        ombro = np.array([s * 5.9, -0.3, 39.4])
        mao = np.array([s * 6.6, 1.6 if s < 0 else 1.0, 23.8])
        cot, pul = ik(ombro, mao, 8.7, 8.4, (s * 0.4, -1, -0.1))
        add("terno", g, lambda q, a=ombro, b=cot: cap(q, a, b, 2.15, 1.95))
        add("terno", g, lambda q, a=cot, b=pul: cap(q, a, b, 1.95, 1.75))
        dirm = (pul - cot) / np.linalg.norm(pul - cot)
        add("camisa", g, lambda q, a=pul, b=pul + dirm * 0.7: cap(q, a, b, 1.45))
        add("pele", g, lambda q, c=pul + dirm * 1.9: eli(q, c, (1.15, 1.35, 1.7)))
        add("pele", g, lambda q, a=pul + dirm * 1.6 + [0, 0.9, 0], b=pul + dirm * 2.6 + [0, 1.0, 0]:
            cap(q, a, b, 0.5))  # polegar

    # Pescoço e cabeça (levemente virada para a direita da câmera)
    add("pele", "cabeca", lambda q: cap(q, [0, 0.3, 40.5], [0, 0.4, 44.5], 1.7))
    cab = np.array([0, 0.6, 48.9])
    yaw_c = math.radians(12)
    Rc = np.array([[math.cos(yaw_c), -math.sin(yaw_c), 0], [math.sin(yaw_c), math.cos(yaw_c), 0], [0, 0, 1]])

    def local(q):
        l = (q - cab) @ Rc
        c, s_ = math.cos(PITCH), math.sin(PITCH)
        l = np.stack([l[:, 0], c * l[:, 1] - s_ * l[:, 2], s_ * l[:, 1] + c * l[:, 2]], 1)
        return l / 1.13

    def cranio(q):
        l = local(q)
        d = eli(l, (0, 0, 0), (3.25, 3.5, 4.1))
        d = suave(d, eli(l, (0, 1.3, -2.4), (2.4, 2.2, 1.6)), 0.8)   # mandíbula
        return d

    add("pele", "cabeca", cranio)
    add("pele", "cabeca", lambda q: suave(cap(local(q), (0, 3.2, 0.6), (0, 3.95, -0.9), 0.55, 0.75),
                                          eli(local(q), (0, 3.7, -1.0), (0.8, 0.6, 0.45)), 0.3))  # nariz
    for s in (-1, 1):
        add("pele", "cabeca", lambda q, s=s: eli(local(q), (s * 3.05, -0.2, -0.1), (0.55, 0.95, 1.2)))  # orelha
        add("olho", "cabeca", lambda q, s=s: eli(local(q), (s * 1.25, 2.95, 0.15), (0.5, 0.4, 0.42)))
        add("sobrancelha", "cabeca", lambda q, s=s: cap(local(q), (s * 0.55, 3.15, 1.05), (s * 2.1, 2.75, 1.0), 0.42))

    def cabelo(q):
        l = local(q)
        d = eli(l, (0, -0.5, 1.25), (3.45, 3.85, 3.25))
        # libera testa e rosto (linha do cabelo alta, entradas)
        frente = np.maximum(l[:, 1] - 0.5 + 0.15 * np.abs(l[:, 0]), l[:, 2] - 2.9)
        d = np.maximum(d, -frente)
        # penteado para trás, volume no topo e laterais curtas
        d = suave(d, eli(l, (0.3, -0.8, 2.7), (2.7, 2.8, 1.25)), 0.7)
        lat = np.maximum(eli(l, (0, -0.8, 0.2), (3.35, 3.4, 3.0)), -(l[:, 2] + 1.6))
        d = suave(d, np.maximum(lat, l[:, 1] - 0.6), 0.5)
        return d

    add("cabelo", "cabeca", cabelo)
    return F


# ---------------------------------------------------------------- render
def avaliar(F, q):
    ds = np.stack([fn(q) for _, _, fn in F])
    i = ds.argmin(0)
    return ds[i, np.arange(len(q))], i


def renderizar(F, yaw_graus):
    escala = SS * ALTURA_PX / 52.0
    W, H = FW * SS, FH * SS
    jj, ii = np.mgrid[0:H, 0:W]
    sx = (ii.ravel() - ORIG[0] * SS + 0.5) / escala
    sy = (ORIG[1] * SS - jj.ravel() - 0.5) / escala
    o = np.outer(sx, CAM_R) + np.outer(sy, CAM_U) - 120 * CAM_D
    y = math.pi + math.radians(yaw_graus)
    Rw = np.array([[math.cos(-y), -math.sin(-y), 0], [math.sin(-y), math.cos(-y), 0], [0, 0, 1]])
    o = o @ Rw.T
    d = np.tile(CAM_D @ Rw.T, (len(o), 1))
    n = len(o); t = np.zeros(n); vivo = np.ones(n, bool); hit = np.zeros(n, bool)
    for _ in range(160):
        idx = np.nonzero(vivo)[0]
        if not idx.size:
            break
        dist, _ = avaliar(F, o[idx] + d[idx] * t[idx, None])
        h = dist < 0.01
        hit[idx[h]] = True; vivo[idx[h]] = False
        t[idx[~h]] += np.maximum(dist[~h] * 0.8, 0.01)
        vivo &= t < 240
    mats = np.array([m for m, _, _ in F]); grs = {g: i for i, g in enumerate(sorted({g for _, g, _ in F}))}
    grp = np.array([grs[g] for _, g, _ in F])
    mat = np.full(n, -1); part = np.full(n, -1); lum = np.zeros(n); nor = np.zeros((n, 3))
    hi = np.nonzero(hit)[0]
    q = o[hi] + d[hi] * t[hi, None]
    _, k = avaliar(F, q)
    mat[hi] = mats[k]; part[hi] = grp[k]
    g = np.zeros((len(hi), 3)); e = 0.03
    for ax in range(3):
        dv = np.zeros(3); dv[ax] = e
        g[:, ax] = avaliar(F, q + dv)[0] - avaliar(F, q - dv)[0]
    g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    dentro = np.einsum("ij,ij->i", g, d[hi]) > 0.05
    g[dentro] *= -1
    gw = g @ Rw  # para o mundo
    key = np.clip(gw @ LUZ, 0, 1)
    rim = np.clip(gw @ CONTRA, 0, 1) ** 2 * 0.35
    lum[hi] = 0.06 + 0.9 * key ** 0.85 + rim - 0.3 * dentro
    # oclusão simples: distância até o resto do corpo um pouco fora da superfície
    ao_d, _ = avaliar(F, q + g * 0.9)
    lum[hi] -= np.clip(0.9 - ao_d, 0, 0.9) * 0.18
    # mechas do cabelo penteado para trás: listras suaves de luz
    cab_sel = mats[k] == MID["cabelo"]
    lum[hi[cab_sel]] += 0.16 * np.sin(q[cab_sel, 0] * 2.3 + q[cab_sel, 2] * 0.9)
    nor[hi] = gw
    return (mat.reshape(H, W), part.reshape(H, W), lum.reshape(H, W), np.where(hit, t, np.inf).reshape(H, W))


def reduzir(mat, part, lum, prof):
    H, W = FH, FW
    out = np.zeros((H, W, 4), np.uint8)
    M = np.full((H, W), -1); P = np.full((H, W), -1); Z = np.full((H, W), np.inf); NV = np.zeros((H, W), int)
    for y in range(H):
        for x in range(W):
            bm = mat[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            ok = bm >= 0
            if ok.sum() < SS * SS * 0.45:
                continue
            bl = lum[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            bp = part[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            bz = prof[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            vals, cnt = np.unique(bm[ok], return_counts=True)
            # material: o mais frequente, mas detalhes pequenos (olho, botão) ganham peso
            peso = cnt * np.array([3.0 if MATS[v] in ("olho", "botao", "prende", "sobrancelha") else 1.0 for v in vals])
            m = vals[peso.argmax()]
            sel = bm == m
            L = bl[sel].mean()
            ramp = RGB[m]
            nv = int(np.clip(round(L * (len(ramp) - 0.6)), 0, len(ramp) - 1))
            M[y, x] = m; P[y, x] = np.bincount(bp[sel]).argmax(); Z[y, x] = bz[sel].min(); NV[y, x] = nv
    cheio = M >= 0
    # contorno interno entre partes (o pixel de trás escurece um nível)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        Mv = np.roll(np.roll(M, dy, 0), dx, 1); Pv = np.roll(np.roll(P, dy, 0), dx, 1)
        Zv = np.roll(np.roll(Z, dy, 0), dx, 1)
        borda = cheio & (Mv >= 0) & (Pv != P) & (Z - Zv > 0.8 * 1)
        NV[borda] = np.maximum(NV[borda] - 1, 0)
    for y in range(H):
        for x in range(W):
            if M[y, x] >= 0:
                out[y, x, :3] = RGB[M[y, x]][NV[y, x]]; out[y, x, 3] = 255
    # contorno seletivo: escuro do material vizinho; mais escuro embaixo/à direita
    borda = np.zeros_like(cheio)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        borda |= np.roll(np.roll(cheio, dy, 0), dx, 1)
    borda &= ~cheio
    for y, x in zip(*np.nonzero(borda)):
        viz = [(y + a, x + b) for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))
               if 0 <= y + a < H and 0 <= x + b < W and M[y + a, x + b] >= 0]
        m = M[viz[0]]
        luz = any(b == 1 for (yy, xx), b in zip(viz, [xx - x for yy, xx in viz])) and y < ORIG[1] - 3
        cor = np.array(RGB[m][0]) * (0.75 if luz else 0.45)
        out[y, x, :3] = cor.astype(np.uint8); out[y, x, 3] = 255
    return out


def gerar(saida, yaw=38):
    F = modelo()
    img = reduzir(*renderizar(F, yaw))
    Image.fromarray(img).save(saida)
    ys = np.nonzero(img[..., 3].any(1))[0]
    print("altura", ys.max() - ys.min() + 1, "cores", len(np.unique(img[img[..., 3] > 0][:, :3], axis=0)))
    return img


if __name__ == "__main__":
    gerar(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 38)
