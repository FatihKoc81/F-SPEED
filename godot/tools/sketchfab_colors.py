"""glTF malzemelerinin ortalama rengini (baseColorFactor × doku ortalaması) ve metalikliğini JSON'a yazar.
Kullanım: python3 tools/sketchfab_colors.py scene.gltf out.json  (import_sketchfab.py config'inde "colors" olarak)."""
import json, sys, os
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
g = json.load(open(src))
base = os.path.dirname(src)
res = {}
for m in g.get("materials", []):
    pbr = m.get("pbrMetallicRoughness", {})
    f = pbr.get("baseColorFactor", [1, 1, 1, 1])
    c = [f[0], f[1], f[2]]
    t = pbr.get("baseColorTexture")
    if t is not None:
        img = g["images"][g["textures"][t["index"]]["source"]]
        uri = img.get("uri")
        if uri:
            try:
                im = Image.open(os.path.join(base, uri)).convert("RGB").resize((16, 16))
                px = list(im.getdata())
                avg = [sum(p[i] for p in px) / len(px) / 255.0 for i in range(3)]
                avg = [a ** 2.2 for a in avg]  # sRGB → doğrusal yaklaşık
                c = [c[i] * avg[i] for i in range(3)]
            except Exception as e:
                print("tex fail", m.get("name"), e)
    res[m.get("name")] = [c[0], c[1], c[2], pbr.get("metallicFactor", 1.0)]
json.dump(res, open(out, "w"), indent=1)
print(len(res), "materials")
