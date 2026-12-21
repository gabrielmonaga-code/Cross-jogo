#!/usr/bin/env python3
"""Gera as folhas de sprite do protagonista (detetive de sobretudo).

O boneco é montado com formas simples em 3D (cápsulas e elipsoides) e
"fotografado" com a câmera 3/4 do jogo, direto na grade de pixels e na
paleta. Assim as 8 direções e todas as animações saem coerentes entre si.
Também sai um mapa de normal por folha, para a luz 2D do Godot.

Uso:  python3 tools/protagonista/gerar_protagonista.py  [pasta_de_saida]
Precisa de: numpy, pillow.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

# --------------------------------------------------------------------------
# Câmera e quadro
# --------------------------------------------------------------------------
ELEVACAO = math.radians(30.0)   # câmera 3/4 (top-down 3/4, não isometria 2:1)
FRAME_W, FRAME_H = 80, 80
ORIGEM = (40, 62)               # pixel onde ficam os pés (ponto do chão)
ESCALA = 1.0                    # pixels por unidade do modelo (1.0 = 51 px de altura)
DETALHES = False                # botões, bolsos, cinto, luvas, sobrancelhas...
CAM_R = np.array([1.0, 0.0, 0.0])
CAM_D = np.array([0.0, math.cos(ELEVACAO), -math.sin(ELEVACAO)])
CAM_U = np.array([0.0, math.sin(ELEVACAO), math.cos(ELEVACAO)])
LUZ = np.array([-0.55, -0.55, 0.75])
LUZ /= np.linalg.norm(LUZ)

# Ordem das linhas na folha (a mesma usada no Godot).
DIRECOES = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
DIR_VETOR = {  # direção no chão (x direita, y para longe da câmera)
    "s": (0, -1), "se": (1, -1), "e": (1, 0), "ne": (1, 1),
    "n": (0, 1), "nw": (-1, 1), "w": (-1, 0), "sw": (-1, -1),
}

# --------------------------------------------------------------------------
# Paleta (rampas do escuro para o claro)
# --------------------------------------------------------------------------
def _hex(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


CONTORNO = _hex("#0b0a0d")
CONTORNO_INTERNO = _hex("#17141a")
RAMPAS = {
    "sobretudo": ["#262324", "#3a3536", "#514b4c", "#6c6566"],
    "lapela":    ["#3a3536", "#5a5354", "#7a7273"],
    "forro":     ["#1b191b", "#262325", "#322e30"],
    "colete":    ["#141217", "#1f1c22", "#2c2830", "#39343d"],
    "calca":     ["#121014", "#1c191e", "#27232a"],
    "camisa":    ["#8f8a88", "#bdb7b1", "#e2dcd3"],
    "gravata":   ["#3d111b", "#661a28", "#8e2735"],
    "pele":      ["#6e4436", "#a6735a", "#d4a283", "#e6bb9b"],
    "cabelo":    ["#0d0b0e", "#19161a", "#28232a"],
    "sapato":    ["#0c0b0d", "#1b181c", "#332e34"],
    "olho":      ["#100c0e"],
    "fivela":    ["#6f6a63", "#9c968c"],
}
MATERIAIS = list(RAMPAS)
MAT = {m: i for i, m in enumerate(MATERIAIS)}
RAMPAS_RGB = [[_hex(c) for c in RAMPAS[m]] for m in MATERIAIS]


def paleta_completa():
    cores = [CONTORNO, CONTORNO_INTERNO]
    for r in RAMPAS_RGB:
        cores += r
    return cores


# --------------------------------------------------------------------------
# Distâncias (SDF)
# --------------------------------------------------------------------------
def _len(v):
    return np.sqrt(np.einsum("ij,ij->i", v, v))


def sd_capsula(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    pa = p - a
    ba = b - a
    h = np.clip(pa @ ba / max(ba @ ba, 1e-9), 0.0, 1.0)
    return _len(pa - np.outer(h, ba)) - (ra + (rb - ra) * h)


def sd_elipsoide(p, c, r):
    q = (p - np.asarray(c, float)) / np.asarray(r, float)
    k0 = _len(q)
    k1 = _len(q / np.asarray(r, float))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def ik(raiz, alvo, l1, l2, polo):
    raiz = np.asarray(raiz, float)
    alvo = np.asarray(alvo, float)
    v = alvo - raiz
    d = np.linalg.norm(v)
    d = min(max(d, 1e-3), l1 + l2 - 1e-3)
    u = v / max(np.linalg.norm(v), 1e-6)
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    polo = np.asarray(polo, float)
    perp = polo - u * (polo @ u)
    perp /= max(np.linalg.norm(perp), 1e-6)
    return raiz + u * a + perp * h, raiz + u * d


# --------------------------------------------------------------------------
# Pose -> lista de formas
# --------------------------------------------------------------------------
BASE = dict(
    pelvis=(0.0, 0.0, 27.0), inclina=0.0, torcao=0.0, cabeca_inclina=0.0,
    pe_e=(-2.0, 0.0, 2.4), pe_d=(2.0, 0.0, 2.4),
    mao_e=(-5.3, 0.6, 26.0), mao_d=(5.3, 0.6, 26.0),
    bainha=(0.0, -0.8, 11.0), bainha_raio=6.5, respiro=0.0,
    queda=0.0, deslocar=0.0, mao_visivel=False,
)


def montar(pose):
    p = dict(BASE)
    p.update(pose)
    pel = np.array(p["pelvis"], float)
    R = rot_z(p["torcao"]) @ rot_x(-p["inclina"])
    Rh = R @ rot_x(-p["cabeca_inclina"])

    def corpo(v):
        return pel + R @ np.array(v, float)

    peito = corpo((0, 0, 12.5 + p["respiro"]))
    ombro_e = corpo((-5.6, -0.3, 13.6 + p["respiro"]))
    ombro_d = corpo((5.6, -0.3, 13.6 + p["respiro"]))
    pescoco = corpo((0, 0.2, 16.5 + p["respiro"]))
    cabeca = pescoco + Rh @ np.array([0, 0.35, 5.3])
    quadril_e = pel + rot_z(p["torcao"] * 0.4) @ np.array([-2.1, 0, 0])
    quadril_d = pel + rot_z(p["torcao"] * 0.4) @ np.array([2.1, 0, 0])

    formas = []  # (material, grupo, função sdf)
    grupo = ["tronco"]

    def add(mat, fn):
        formas.append((MAT[mat], grupo[0], fn))

    # Pernas e sapatos
    for quad, pe, gname in ((quadril_e, p["pe_e"], "perna_e"), (quadril_d, p["pe_d"], "perna_d")):
        grupo[0] = gname
        joelho, tornozelo = ik(quad, pe, 12.2, 12.0, (0, 1, 0))
        add("calca", lambda q, a=quad, b=joelho: sd_capsula(q, a, b, 2.1, 1.9))
        add("calca", lambda q, a=joelho, b=tornozelo: sd_capsula(q, a, b, 1.9, 1.6))
        frente = np.array([0, 1.6, -1.3])
        add("sapato", lambda q, c=tornozelo + frente: sd_elipsoide(q, c, (1.7, 3.0, 1.4)))

    # Tronco: colete, camisa, gravata, cinto
    grupo[0] = "tronco"
    tronco_base = corpo((0, 0, 1.5))
    add("colete", lambda q, a=tronco_base, b=peito: sd_capsula(q, a, b, 3.7, 4.3))
    add("colete", lambda q: sd_elipsoide(q, pel + np.array([0, 0, 0.6]), (3.9, 2.8, 2.8)))
    add("camisa", lambda q, c=corpo((0, 2.2, 13.0)): sd_elipsoide(q, c, (2.3, 2.4, 3.0)))
    add("gravata", lambda q, a=corpo((0, 4.15, 13.6)), b=corpo((0, 4.3, 6.5)):
        sd_capsula(q, a, b, 0.75, 0.95))
    add("fivela", lambda q, c=corpo((0, 3.75, 1.9)): sd_elipsoide(q, c, (0.9, 0.5, 0.6)))

    # Sobretudo: casca aberta na frente, com gola alta
    topo = corpo((0, -0.3, 14.6 + p["respiro"]))
    bainha = np.array(p["bainha"], float) + np.array([pel[0], pel[1], 0])
    raio_bainha = p["bainha_raio"]

    def sobretudo(q, topo=topo, bainha=bainha, rb=raio_bainha):
        ql = (q - pel) @ R  # para o referencial do corpo
        cone = sd_capsula(q, topo, bainha, 4.9, rb)
        cone = np.minimum(cone, sd_capsula(q, ombro_e + R @ np.array([0.9, 0, -0.6]),
                                           ombro_d + R @ np.array([-0.9, 0, -0.6]), 2.3))
        casca = np.abs(cone) - 0.65
        g = 2.4 + np.clip(ql[:, 2] - 3.0, 0, None) * 0.17
        abertura = np.maximum(np.abs(ql[:, 0]) - g, -(ql[:, 1] - 0.4))
        casca = np.maximum(casca, -abertura)
        corte_baixo = (bainha[2] + 0.3) - q[:, 2]
        return np.maximum(casca, corte_baixo)

    add("sobretudo", sobretudo)

    def gola(q):
        ql = (q - pel) @ R
        c = sd_capsula(q, corpo((0, -0.6, 14.0)), corpo((0, -1.2, 16.6)), 3.7, 3.3)
        casca = np.abs(c) - 0.55
        abertura = np.maximum(np.abs(ql[:, 0]) - 1.9, -(ql[:, 1] - 0.2))
        return np.maximum(np.maximum(casca, -abertura), corpo((0, 0, 13.0))[2] - q[:, 2])

    add("sobretudo", gola)
    for lado in (-1, 1):  # lapelas: bordas claras da abertura
        add("lapela", lambda q, a=corpo((lado * 2.3, 3.7, 15.0)), b=corpo((lado * 3.0, 4.1, 5.5)):
            sd_capsula(q, a, b, 0.75, 0.55))

    # Braços (mangas do sobretudo) e mãos
    for ombro, mao, lado in ((ombro_e, p["mao_e"], -1), (ombro_d, p["mao_d"], 1)):
        grupo[0] = "braco_e" if lado < 0 else "braco_d"
        mao = np.array(mao, float)
        if not p.get("mao_absoluta", False):
            mao = mao + np.array([pel[0], pel[1], 0])
        cotovelo, punho = ik(ombro, mao, 8.6, 8.2, (lado * 0.6, -1.0, -0.2))
        add("sobretudo", lambda q, a=ombro, b=cotovelo: sd_capsula(q, a, b, 2.05, 1.85))
        add("sobretudo", lambda q, a=cotovelo, b=punho: sd_capsula(q, a, b, 1.85, 1.65))
        if p["mao_visivel"]:
            add("pele", lambda q, c=punho + (punho - cotovelo) * 0.12: sd_elipsoide(q, c, (1.3, 1.3, 1.3)))

    # Pescoço, cabeça, olhos e cabelo
    grupo[0] = "cabeca"
    add("pele", lambda q, a=pescoco - R @ np.array([0, 0, 1.5]), b=pescoco + R @ np.array([0, 0, 1.6]):
        sd_capsula(q, a, b, 1.55))
    add("pele", lambda q: sd_elipsoide(q, cabeca, (3.25, 3.4, 4.1)))
    for lado in (-1, 1):
        olho = cabeca + Rh @ np.array([lado * 1.25, 2.75, 0.2])
        add("olho", lambda q, c=olho: sd_elipsoide(q, c, (0.55, 0.5, 0.7)))

    def cabelo(q):
        ql = (q - cabeca) @ Rh
        d = sd_elipsoide(ql, (0, -0.55, 1.15), (3.55, 3.65, 3.35))
        rosto = np.maximum(ql[:, 1] - 0.2, ql[:, 2] - 2.3)  # libera a testa/rosto
        d = np.maximum(d, -rosto)
        for c, r in (((-1.7, 1.6, 3.2), 1.35), ((0.9, 1.5, 3.7), 1.35), ((2.1, 0.3, 2.9), 1.5),
                     ((-0.5, -0.6, 4.1), 1.9), ((-3.0, -0.4, 1.2), 1.3),
                     ((3.0, -0.6, 1.0), 1.3), ((0.0, -2.5, 1.2), 2.3), ((0.0, -2.2, -1.0), 2.4),
                     ((-2.2, -1.6, -0.6), 1.5), ((2.2, -1.6, -0.6), 1.5),
                     ((-2.7, -0.7, -0.4), 1.3), ((2.7, -0.7, -0.4), 1.3)):
            d = np.minimum(d, sd_elipsoide(ql, c, (r, r, r * 0.85)))
        return d

    add("cabelo", cabelo)
    if DETALHES:
        _detalhes(add, grupo, corpo, cabeca, Rh, R, pel, p)
    return formas, p


def _detalhes(add, grupo, corpo, cabeca, Rh, R, pel, p):
    """Peças pequenas que só aparecem bem a partir de ~64 px."""
    grupo[0] = "tronco"
    # cinto com fivela
    add("sapato", lambda q, a=corpo((-3.9, 0, 1.9)), b=corpo((3.9, 0, 1.9)):
        np.maximum(sd_capsula(q, a, b, 0.55), sd_elipsoide(q, corpo((0, 0, 1.9)), (4.1, 3.75, 1.0))))
    # botões do colete
    for z in (3.4, 5.2):
        add("fivela", lambda q, c=corpo((0, 3.95, z)): sd_elipsoide(q, c, (0.42, 0.35, 0.42)))
    # bordas do colete (decote em V)
    for lado in (-1, 1):
        add("colete", lambda q, a=corpo((lado * 1.9, 3.6, 13.2)), b=corpo((lado * 0.5, 4.0, 7.0)):
            sd_capsula(q, a, b, 0.45))
    # pontas da gola da camisa
    for lado in (-1, 1):
        add("camisa", lambda q, a=corpo((lado * 0.6, 3.6, 14.9)), b=corpo((lado * 1.6, 3.3, 13.6)):
            sd_capsula(q, a, b, 0.45))
    # nó da gravata
    add("gravata", lambda q, c=corpo((0, 4.25, 13.7)): sd_elipsoide(q, c, (0.95, 0.6, 0.75)))
    # bolsos e botões do sobretudo
    for lado in (-1, 1):
        add("lapela", lambda q, a=corpo((lado * 3.9, 4.4, -2.0)), b=corpo((lado * 6.3, 2.4, -2.4)):
            sd_capsula(q, a, b, 0.45))
    for z in (-6.0, -11.0):
        add("sapato", lambda q, c=corpo((-3.4, 4.75 + z * 0.05, z)): sd_elipsoide(q, c, (0.45, 0.4, 0.45)))
    # cinto do sobretudo pendurado nas costas
    add("sobretudo", lambda q, a=corpo((-5.2, -2.6, 1.5)), b=corpo((5.2, -2.6, 1.5)): sd_capsula(q, a, b, 0.55))
    grupo[0] = "cabeca"
    # orelhas, sobrancelhas e nariz
    for lado in (-1, 1):
        add("pele", lambda q, c=cabeca + Rh @ np.array([lado * 3.05, -0.2, 0.0]): sd_elipsoide(q, c, (0.6, 0.9, 1.1)))
        add("cabelo", lambda q, a=cabeca + Rh @ np.array([lado * 0.6, 3.05, 1.15]),
            b=cabeca + Rh @ np.array([lado * 2.0, 2.6, 1.35]): sd_capsula(q, a, b, 0.33))
    add("pele", lambda q, c=cabeca + Rh @ np.array([0, 3.25, -0.5]): sd_elipsoide(q, c, (0.5, 0.6, 0.9)))
    # barba por fazer: sombra no queixo
    add("cabelo", lambda q, c=cabeca + Rh @ np.array([0, 1.9, -2.9]):
        np.maximum(sd_elipsoide(q, c, (2.3, 1.6, 1.1)), -sd_elipsoide(q, cabeca, (3.2, 3.35, 4.05))))


# --------------------------------------------------------------------------
# Renderização (raymarching ortográfico)
# --------------------------------------------------------------------------
def avaliar(formas, q):
    ds = np.stack([fn(q) for _, _, fn in formas])
    idx = np.argmin(ds, axis=0)
    return ds[idx, np.arange(q.shape[0])], idx


def renderizar(pose, direcao):
    formas, p = montar(pose)
    mats = np.array([m for m, _, _ in formas])
    nomes_grupos = sorted({gr for _, gr, _ in formas})
    grupos = np.array([nomes_grupos.index(gr) for _, gr, _ in formas])
    if isinstance(direcao, str):
        fx, fy = DIR_VETOR[direcao]
        yaw = math.atan2(-fx, fy)
    else:  # ângulo em graus a partir do sul, positivo para leste
        yaw = math.pi + math.radians(direcao)
    Rw = rot_z(-yaw)  # mundo -> corpo
    queda = p["queda"]
    pivo = np.array([0.0, 0.0, 1.5])
    Rq = rot_x(queda)  # cair para trás (queda > 0)

    jj, ii = np.mgrid[0:FRAME_H, 0:FRAME_W]
    sx = (ii.ravel() - ORIGEM[0] + 0.5) / ESCALA
    sy = (ORIGEM[1] - jj.ravel() - 0.5) / ESCALA
    o = np.outer(sx, CAM_R) + np.outer(sy, CAM_U) - 120.0 * CAM_D
    d = np.tile(CAM_D, (o.shape[0], 1))

    desloc = np.array([0.0, p["deslocar"], 0.0])

    def para_corpo(v, eh_dir=False):
        v = v @ Rw.T
        if eh_dir:
            return v @ Rq
        return (v - desloc - pivo) @ Rq + pivo

    o = para_corpo(o)
    d = para_corpo(d, True)

    n = o.shape[0]
    t = np.zeros(n)
    vivo = np.ones(n, bool)
    acertou = np.zeros(n, bool)
    for _ in range(140):
        idx = np.nonzero(vivo)[0]
        if idx.size == 0:
            break
        q = o[idx] + d[idx] * t[idx, None]
        dist, _ = avaliar(formas, q)
        hit = dist < 0.02
        acertou[idx[hit]] = True
        vivo[idx[hit]] = False
        t[idx[~hit]] += np.maximum(dist[~hit] * 0.8, 0.02)
        longe = t > 240
        vivo &= ~longe

    W, H = FRAME_W, FRAME_H
    mat = np.full(n, -1)
    parte = np.full(n, -1)
    nivel = np.zeros(n, int)
    normal_tela = np.zeros((n, 3))
    hi = np.nonzero(acertou)[0]
    if hi.size:
        q = o[hi] + d[hi] * t[hi, None]
        _, k = avaliar(formas, q)
        mat[hi] = mats[k]
        parte[hi] = grupos[k]
        e = 0.05
        g = np.zeros((hi.size, 3))
        for ax in range(3):
            dv = np.zeros(3)
            dv[ax] = e
            g[:, ax] = avaliar(formas, q + dv)[0] - avaliar(formas, q - dv)[0]
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        # normal de volta para o mundo
        g_mundo = (g @ Rq.T) @ Rw
        # forro: face de dentro do sobretudo (normal apontando para dentro)
        is_coat = mat[hi] == MAT["sobretudo"]
        dentro = is_coat & (np.einsum("ij,ij->i", g, d[hi]) > 0.05)
        g_mundo[dentro] *= -1
        mat[hi[dentro]] = MAT["forro"]
        lum = g_mundo @ LUZ
        lum = 0.5 * lum + 0.5 * (g_mundo @ -CAM_D) * 0.35 + 0.15
        rampa_len = np.array([len(RAMPAS_RGB[m]) for m in range(len(MATERIAIS))])[mat[hi]]
        niv = np.floor(np.clip(lum, 0, 0.999) * rampa_len * 1.08 - 0.2).astype(int)
        nivel[hi] = np.clip(niv, 0, rampa_len - 1)
        normal_tela[hi, 0] = g_mundo @ CAM_R
        normal_tela[hi, 1] = g_mundo @ CAM_U
        normal_tela[hi, 2] = g_mundo @ -CAM_D

    mat = mat.reshape(H, W)
    nivel = nivel.reshape(H, W)
    prof = np.where(acertou, t, np.inf).reshape(H, W)
    normal_tela = normal_tela.reshape(H, W, 3)
    return mat, nivel, prof, normal_tela, parte.reshape(H, W)


def pintar(mat, nivel, prof, normal_tela, parte):
    H, W = mat.shape
    rgba = np.zeros((H, W, 4), np.uint8)
    nrm = np.zeros((H, W, 4), np.uint8)
    cheio = mat >= 0
    for m in range(len(MATERIAIS)):
        sel = mat == m
        if not sel.any():
            continue
        ramp = np.array(RAMPAS_RGB[m], np.uint8)
        rgba[sel, :3] = ramp[nivel[sel]]
        rgba[sel, 3] = 255

    # contorno interno: pixel mais distante numa quina de profundidade
    p = np.where(cheio, prof, np.inf)
    interno = np.zeros_like(cheio)
    sombra = np.zeros_like(cheio)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        viz = np.roll(np.roll(p, dy, 0), dx, 1)
        vp = np.roll(np.roll(parte, dy, 0), dx, 1)
        interno |= cheio & np.isfinite(viz) & (p - viz > 3.2)
        sombra |= cheio & (vp >= 0) & (vp != parte) & (p - viz > 0.7)
    sombra &= ~interno
    for m in range(len(MATERIAIS)):
        sel = sombra & (mat == m)
        rgba[sel, :3] = RAMPAS_RGB[m][0]
    rgba[interno, :3] = CONTORNO_INTERNO

    # contorno externo de 1 pixel
    borda = np.zeros_like(cheio)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        borda |= np.roll(np.roll(cheio, dy, 0), dx, 1)
    borda &= ~cheio
    rgba[borda, :3] = CONTORNO
    rgba[borda, 3] = 255

    n = normal_tela.copy()
    n[~cheio] = (0, 0, 1)
    n[borda] = (0, 0, 1)
    nrm[..., 0] = np.clip((n[..., 0] * 0.5 + 0.5) * 255, 0, 255)
    nrm[..., 1] = np.clip((n[..., 1] * 0.5 + 0.5) * 255, 0, 255)
    nrm[..., 2] = np.clip((n[..., 2] * 0.5 + 0.5) * 255, 0, 255)
    nrm[..., 3] = rgba[..., 3]
    return rgba, nrm


# --------------------------------------------------------------------------
# Animações
# --------------------------------------------------------------------------
def lerp(a, b, t):
    if isinstance(a, tuple):
        return tuple(x + (y - x) * t for x, y in zip(a, b))
    if isinstance(a, bool):
        return a if t < 0.5 else b
    return a + (b - a) * t


def misturar(a, b, t):
    out = dict(BASE)
    out.update(a)
    bb = dict(BASE)
    bb.update(b)
    return {k: lerp(out[k], bb[k], t) for k in out}


def anim_parado():
    quadros = []
    for b in (0.0, 0.35, 0.8, 1.0, 0.8, 0.35):
        quadros.append(dict(respiro=0.9 * b, pelvis=(0, 0, 27.0),
                            bainha=(0, -0.8 - 0.3 * b, 9.5)))
    return quadros


def anim_andar():
    quadros = []
    for i in range(8):
        f = 2 * math.pi * i / 8
        passo = 4.8
        pe_e = (-2.0, passo * math.sin(f), 2.4 + 2.0 * max(0.0, math.cos(f)))
        pe_d = (2.0, -passo * math.sin(f), 2.4 + 2.0 * max(0.0, -math.cos(f)))
        bob = -0.9 * abs(math.sin(f))
        braco = 3.6 * math.sin(f)
        quadros.append(dict(
            pelvis=(0, 0.3, 27.0 + bob), inclina=math.radians(5), torcao=math.radians(-5 * math.sin(f)),
            pe_e=pe_e, pe_d=pe_d,
            mao_e=(-6.0, -braco + 0.5, 25.6), mao_d=(6.0, braco + 0.5, 25.6), mao_visivel=True,
            bainha=(0.6 * math.sin(f), -1.6 + 0.4 * math.cos(2 * f), 9.8), bainha_raio=7.4,
        ))
    return quadros


GUARDA = dict(
    pelvis=(0, 0.3, 26.2), inclina=math.radians(6),
    pe_e=(-2.6, 3.0, 2.4), pe_d=(2.6, -2.6, 2.4),
    mao_e=(-3.0, 5.2, 36.5), mao_d=(3.2, 4.2, 35.0), mao_visivel=True,
    bainha=(0, -1.6, 9.8), bainha_raio=7.6,
)


def anim_ataque(lado):
    # lado = 1: direto com a mão direita; lado = -1: gancho com a esquerda
    s = lado
    carga = dict(GUARDA, torcao=math.radians(18 * s),
                 mao_d=(4.4, -0.8, 31.5) if s > 0 else GUARDA["mao_d"],
                 mao_e=(-4.8, -0.6, 31.5) if s < 0 else GUARDA["mao_e"])
    impacto = dict(GUARDA, torcao=math.radians(-28 * s), inclina=math.radians(12),
                   pelvis=(0, 1.8, 25.8), pe_e=(-2.6, 5.0, 2.4),
                   bainha=(-1.2 * s, -3.0, 10.4), bainha_raio=7.9)
    if s > 0:
        impacto["mao_d"] = (1.0, 15.5, 37.5)
    else:
        impacto["mao_e"] = (1.5, 14.0, 38.0)
    return [
        carga,
        misturar(carga, impacto, 0.55),
        impacto,
        misturar(impacto, GUARDA, 0.25),
        misturar(impacto, GUARDA, 0.6),
        GUARDA,
    ]


def anim_esquiva():
    agachar = dict(pelvis=(0, 0.8, 23.5), inclina=math.radians(18),
                   pe_e=(-2.2, 4.0, 2.4), pe_d=(2.2, -3.5, 3.0),
                   mao_e=(-6.2, -4.0, 25.0), mao_d=(6.2, -4.0, 25.0), mao_visivel=True,
                   bainha=(0, -4.0, 10.5), bainha_raio=7.8)
    dash = dict(pelvis=(0, 2.5, 22.0), inclina=math.radians(32), cabeca_inclina=math.radians(-14),
                pe_e=(-2.2, 7.5, 2.4), pe_d=(2.2, -9.0, 5.5),
                mao_e=(-6.5, -7.5, 24.0), mao_d=(6.5, -7.5, 24.0), mao_visivel=True,
                bainha=(0, -6.0, 12.5), bainha_raio=7.4)
    return [agachar, dash, misturar(dash, agachar, 0.35), misturar(agachar, BASE, 0.5)]


def anim_dano():
    golpe = dict(pelvis=(0, -1.2, 26.4), inclina=math.radians(-9), cabeca_inclina=math.radians(-4),
                 pe_e=(-2.4, 1.5, 2.4), pe_d=(2.4, -2.5, 2.4),
                 mao_e=(-7.5, 1.5, 29.0), mao_d=(7.5, 1.5, 29.0), mao_visivel=True,
                 bainha=(0, 1.2, 9.8), bainha_raio=7.4)
    return [golpe, misturar(golpe, BASE, 0.4), misturar(golpe, BASE, 0.8)]


def anim_morte():
    dano = anim_dano()[0]
    joelhos = dict(dano, pelvis=(0, -1.0, 21.0), inclina=math.radians(8),
                   pe_e=(-2.6, 3.0, 2.4), pe_d=(2.6, 0.0, 2.4), cabeca_inclina=math.radians(14),
                   mao_e=(-6.0, 2.0, 20.0), mao_d=(6.0, 2.0, 20.0))
    ajoelhado = dict(joelhos, pelvis=(0, -0.8, 18.0))
    caido = dict(BASE, queda=math.radians(87), deslocar=24.0, mao_e=(-7.0, 0.5, 30.0),
                 mao_d=(7.0, 0.5, 30.0), mao_visivel=True, cabeca_inclina=math.radians(10),
                 bainha=(0, -0.5, 11.0))
    return [dano, joelhos, ajoelhado,
            dict(ajoelhado, queda=math.radians(35), deslocar=6.0),
            dict(misturar(ajoelhado, caido, 0.6), queda=math.radians(72), deslocar=17.0),
            caido]


ANIMACOES = {
    "idle": (anim_parado, 6, 7.0, True),
    "walk": (anim_andar, 8, 11.0, True),
    "attack_1": (lambda: anim_ataque(1), 6, 20.0, False),
    "attack_2": (lambda: anim_ataque(-1), 6, 20.0, False),
    "dodge": (anim_esquiva, 4, 22.0, False),
    "hurt": (anim_dano, 3, 14.0, False),
    "dead": (anim_morte, 6, 9.0, False),
}


def gerar(saida, so=None):
    os.makedirs(saida, exist_ok=True)
    for nome, (fn, n_quadros, fps, loop) in ANIMACOES.items():
        if so and nome not in so:
            continue
        poses = fn()
        assert len(poses) == n_quadros, nome
        folha = np.zeros((FRAME_H * 8, FRAME_W * n_quadros, 4), np.uint8)
        normal = np.zeros_like(folha)
        for li, direcao in enumerate(DIRECOES):
            for ci, pose in enumerate(poses):
                rgba, nrm = pintar(*renderizar(pose, direcao))
                folha[li * FRAME_H:(li + 1) * FRAME_H, ci * FRAME_W:(ci + 1) * FRAME_W] = rgba
                normal[li * FRAME_H:(li + 1) * FRAME_H, ci * FRAME_W:(ci + 1) * FRAME_W] = nrm
        Image.fromarray(folha).save(os.path.join(saida, f"{nome}.png"))
        Image.fromarray(normal).save(os.path.join(saida, f"{nome}_n.png"))
        print(f"{nome}: {n_quadros} quadros x 8 direções, {fps} fps")


if __name__ == "__main__":
    pasta = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        os.path.dirname(__file__), "..", "..", "assets", "sprites", "protagonista")
    so = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    gerar(pasta, so)
