"""Prepara o build Web para virar uma página jogável no Claude (Artifact).

O Artifact não serve arquivos .pck, então o pacote do jogo vai em base64
dentro de jogo.json e a página o entrega ao Godot com engine.preloadFile.

Uso (depois de exportar o preset "Web" para build/web/):
    python3 tools/web/preparar_artifact.py build/web build/artifact
"""
import base64
import json
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main(src: str, dst: str) -> None:
    src_p, dst_p = Path(src), Path(dst)
    if dst_p.exists():
        shutil.rmtree(dst_p)
    dst_p.mkdir(parents=True)
    for name in ["index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
        shutil.copy2(src_p / name, dst_p / name)
    pck = (src_p / "index.pck").read_bytes()
    (dst_p / "jogo.json").write_text(json.dumps({"pck_base64": base64.b64encode(pck).decode("ascii")}))
    wasm_size = (src_p / "index.wasm").stat().st_size
    html = (HERE / "artifact.html").read_text(encoding="utf-8").replace("WASM_SIZE", str(wasm_size))
    (dst_p / "index.html").write_text(html, encoding="utf-8")
    print("artifact pronto em", dst_p)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
