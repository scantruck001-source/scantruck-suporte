"""Troca a imagem da janela de privacidade do WindowInjection pela da Scantruck."""
import sys

png, out = sys.argv[1:]
data = open(png, "rb").read()
assert data[:4] == b"\x89PNG"
with open(out, "w", newline="\n") as f:
    f.write('#include "pch.h"\n#include "./img.h"\n\nconst unsigned char g_img[] = {\n')
    for i in range(0, len(data), 20):
        f.write(", ".join(f"0x{b:02x}" for b in data[i : i + 20]) + ",\n")
    f.write("};\n\nconst long long g_imgLen = sizeof(g_img);\n")
