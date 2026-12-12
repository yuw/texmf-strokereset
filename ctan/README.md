# strokereset

A LaTeX package that makes every graphic placed with `\includegraphics` start
from the default line state of PDF (line width 1bp and so on), whatever the
surrounding material has set.

Version 20261211.1, 2026-12-11.
Author: Yuwsuke Kieda

A Japanese README is in `README-ja.md`.

## Description

A PDF graphic is placed as a form XObject, and a form inherits the graphics
state that is current where it is invoked. A line that a graphic strokes
without setting a line width is therefore stroked with the line width in effect
at the caller, not with the default 1bp. In a TeX document a width such as
0.4pt is often in effect (inside a TikZ node or a tcolorbox, for example), so a
line that is 1bp wide when the graphic is opened on its own becomes a thin line
in the document. Adobe Illustrator, for one, writes no line width for a line of
1bp. The same happens for the line cap, the line join, the miter limit and the
dash pattern.

With this package loaded, each graphic is drawn from the default values of
these five parameters (`1 w 0 J 0 j 10 M [] 0 d`), and the state that was set
does not leak out of the graphic. The position, the size and the box dimensions
of a graphic do not change. Colour is not reset, so that colouring a graphic
with `\color` keeps working. Nothing has to be added to `\includegraphics`.

The package also works in tagged PDF (`\DocumentMetadata{tagging=on}`): the
marked-content operators of a graphic stay in the page content.

## Usage

```latex
\usepackage{graphicx}
\usepackage{strokereset}   % before or after graphicx
```

| Command | Meaning |
|---|---|
| `\strokeresetoff` / `\strokereseton` | Turn the package off / on for the graphics that follow (local to the group) |
| `\strokeresetset{<PDF operators>}` | Change the state that is set. The default is `1 w 0 J 0 j 10 M [] 0 d` |

## Requirements

- The `graphics` or `graphicx` package. No other package is required.
- LuaLaTeX or pdfLaTeX (PDF output), or the driver dvipdfmx or xetex: XeLaTeX,
  and pLaTeX, upLaTeX or LaTeX with dvipdfmx. With (u)pLaTeX, give the option
  `dvipdfmx` to the class or to graphicx. With other drivers (dvips and so on)
  the package does nothing and issues one warning.
- Tested with TeX Live 2025 and 2026.

## Documentation

The user manual is in English (`-en`) and in Japanese (`-ja`), with the same
contents.

- `doc/strokereset-en.pdf`, `doc/strokereset-ja.pdf`: the user manual.
- `doc/strokereset-*.tex`: their sources, typeset with LuaLaTeX (they need
  jlreq, LuaTeX-ja and TikZ). `strokereset-doc.sty` holds the common parts,
  `strokereset-doc-sample.tex` and `.pdf` are the sample graphic, and
  `strokereset-doc.dat` holds the line widths measured from the output, with
  which the text is checked when the documents are typeset
  (`strokereset-doc-measure.tex` is the document that was measured).

The tests and the theory part (a formalization of the method, with proofs) are
in the repository: <https://github.com/yuw/texmf-strokereset>

## Installation

| Files | Location |
|---|---|
| `tex/strokereset.sty` | `tex/latex/strokereset/` |
| `doc/*`, `README.md`, `README-ja.md`, `LICENSE` | `doc/latex/strokereset/` |

## License

MIT License (`LICENSE`).
