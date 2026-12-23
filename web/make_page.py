"""Puts the logo and the letters of the game inside page.html, the page of the
browser version, so that it looks right at once and is still one single file.

Run it again when the logo, the words on the page or the fonts change:
  python web/make_page.py        (needs fontTools)
"""
import base64
import io
import os
import re

from fontTools import subset
from fontTools.ttLib import TTFont

HERE = os.path.dirname(os.path.abspath(__file__))
PAGE = os.path.join(HERE, "page.html")


def letters(file, name, words):
    """Only the letters that `words` needs. Their licence (OFL) asks that a changed
    font gets another name; the makers and the licence stay written in it."""
    font = TTFont(os.path.join(HERE, "..", "fonts", file))
    options = subset.Options(name_IDs=["*"], layout_features=["kern", "liga", "mark"], hinting=False)
    only = subset.Subsetter(options)
    only.populate(text=words)
    only.subset(font)
    for record in font["name"].names:
        if record.nameID in (1, 3, 4, 6, 16, 18, 25):
            record.string = name
    font.flavor = "woff"
    out = io.BytesIO()
    font.save(out)
    return out.getvalue()


def inside(kind, data):
    return f"data:{kind};base64,{base64.b64encode(data).decode()}"


page = open(PAGE, encoding="utf-8").read()
plain = re.sub(r'"data:[^"]*"', '""', page)
words = "".join(sorted(set(plain[plain.index("<body>"):]) | set("0123456789%…"))).replace("\n", "").replace("\t", "")
with open(os.path.join(HERE, "logo.webp"), "rb") as file:
    logo = file.read()
for mark, data in {
    'id="logo" src=': inside("image/webp", logo),
    "/* names */ src: url(": inside("font/woff", letters("BubblegumSans-Regular.ttf", "RakettiNimet", words)),
    "/* read */ src: url(": inside("font/woff", letters("Andika-Regular.ttf", "RakettiTeksti", words)),
}.items():
    page, times = re.subn(re.escape(mark) + r'"[^"]*"', lambda _: f'{mark}"{data}"', page)
    assert times == 1, mark
with open(PAGE, "w", encoding="utf-8", newline="\n") as file:
    file.write(page)
print(f"page.html: {len(page) // 1024} KB")
