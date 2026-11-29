# Literate Haskell page

Rebuild `index.html` from `haskell/PRCoords.lhs`:

```sh
make -C docs/literate
```

If `pandoc` is not on PATH, point the Makefile at the pypandoc binary:

```sh
PANDOC="$(py -3.15 -c 'import os, pypandoc; p = pypandoc.get_pandoc_path(); print(p if os.path.exists(p) else p + ".exe")')" \
  make -C docs/literate
```

The page uses MathML and `style.css` for the TOC. Override `MATH=--katex=...` to go back to KaTeX.
