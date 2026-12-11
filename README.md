# strokereset.sty — drawing included graphics from the default PDF line state

A Japanese README is in [README-ja.md](README-ja.md).

`strokereset` makes every graphic placed with `\includegraphics` start from the default graphics state of PDF.

The default state means the following five values, which the PDF standard (ISO 32000) defines as the initial
values of the graphics state. The names in parentheses are those used in the Stroke panel of Adobe Illustrator.

| Name in the standard | Operator | Default | Meaning (name in Illustrator) |
|---|---|---|---|
| line width | `w` | `1` | Lines are 1bp wide (stroke weight) |
| line cap | `J` | `0` (butt cap) | The line is squared off at its endpoint (Butt Cap) |
| line join | `j` | `0` (miter join) | The outer edges of the two segments are extended until they meet (Miter Join) |
| miter limit | `M` | `10` | When the miter would be longer than 10 times the line width, the corner is beveled instead (the miter limit of Miter Join) |
| dash pattern | `d` | `[] 0` | Solid line (no dashes) |

The other values are as follows.

- Line cap `1` is the round cap (Round Cap); `2` is the projecting square cap (Projecting Cap: the line extends
  beyond the endpoint by half the line width).
- Line join `1` is the round join (Round Join); `2` is the bevel join (Bevel Join: the corner is cut off).

The package does not depend on any class. It requires only `graphics` or `graphicx`.

```latex
\usepackage{graphicx}
\usepackage{strokereset}   % before or after graphicx
```

## The problem

The line width of the PDF graphics state is 1bp unless something else is set.
A PDF graphic, however, is placed as a form XObject, and a form inherits the graphics state that is current where it
is invoked.
A line that a graphic strokes before setting a line width (`w`) is therefore stroked with the line width in effect
at the caller, not with 1bp.

In a TeX document, a line width such as 0.4pt (0.3985bp), left from drawing rules and frames, is often in effect.
A line that is 1bp wide when the graphic is opened on its own then becomes a thin line of about 0.4bp in the document.
If the graphic is placed reduced, the line gets thinner still (placed at 50%, for example, a line that should be
0.5bp wide becomes 0.2bp wide).

Some software that produces graphics writes no line width before the first line.
The same happens for the line cap (`J`), the line join (`j`) and the dash pattern (`d`).

## How it works

The package wraps the commands that `graphics` calls for each type of graphic (`\Ginclude@pdf`, `\Ginclude@png`
and so on).
The wrapping is done when a graphic is placed: just before the command with which `graphics` places a graphic
(`\Gin@setfile`), the command for the type of that graphic is wrapped.
As a safeguard, the types that appear in the extension rules (`\Gin@extensions` and `\Gin@rule@<extension>`)
are also wrapped together at the start of the document.

A wrapped command saves the graphics state before the graphic, sets the default state
(`1 w 0 J 0 j 10 M [] 0 d`), draws the graphic, and restores the state afterwards.
The means of saving and restoring depends on the engine.

- LuaTeX and pdfTeX: the box that the command for the type produces is given the size requested by `graphics`
  and put into a form XObject. The default state is set at the start of the form. Invoking a form saves the state
  before and restores it after.
- dvipdfmx and xdvipdfmx: no form is made; the default state and the graphic are enclosed between a `\special` that
  saves the state and a `\special` that restores it.

In both cases, the state that was set does not leak out of the graphic.

`\Ginclude@graphics`, one level further out, is not wrapped as a whole, because of tagged PDF
(`\DocumentMetadata{tagging=on}`).
In tagged PDF, the marked-content operators of a graphic (`BDC`/`EMC`) are placed inside `\Ginclude@graphics`,
before and after the command for the type.
If `\Ginclude@graphics` as a whole were put into a form, these marks would go into the form too, and the Figure
element of the structure tree would have no content.
When only the command for the type is wrapped, the marks stay in the page content and only the graphic itself goes
into the form.

Since the wrapping is done when a graphic is placed, it also covers a type declared with `\DeclareGraphicsRule`
in the document body.
If `\Gin@setfile` does not have the expected form (a command with three arguments), the package writes an Info
message to the log and only wraps the types together at the start of the document.
If a command for a type is called directly while `graphics` is not placing a graphic, the package does nothing
and passes the call on to the original command.

Colour (`g`, `G`, `cs`, `CS`) is not reset, so as not to break the practice of colouring a graphic with `\color`.
Opacity, blend mode and the other values set through an ExtGState dictionary are not reset either.
They cannot be reset with `\strokeresetset`. The `gs` operator invokes a named dictionary from the resources;
with LuaTeX and pdfTeX the form that holds the graphic has its own resources, which lack the dictionary, so `gs` has
no effect. With dvipdfmx, the dictionary may not be found and the PDF may be broken. A warning is issued when the
argument contains `gs`.

The position, the size and the box dimensions of a graphic do not change. Only the appearance of the lines stroked
without setting the line width and the like changes.

Instead of putting a graphic into a form, it can also be enclosed between `q` and `Q`.
pdfTeX and LuaTeX, however, move the origin by accumulating `cm` operators and remember where it is.
When `q` and `Q` are at different positions, the origin no longer agrees with the remembered one, and the text
that follows moves.
This method can still be used by putting `\pdfsave` and `\pdfrestore` (`\pdfextension save` and `restore` in LuaTeX)
at the same position and placing the graphic to the right of them in a box of width 0.
With LuaTeX and pdfTeX, this package uses a form instead, since no care about positions is then needed.
The price is that each placement of a graphic adds one form.

With dvipdfmx and xdvipdfmx, on the contrary, the package uses the enclosing method.
dvipdfmx manages positions itself, and enclosing between `pdf:btrans` and `pdf:etrans` (which emit `q` and `Q`)
does not move the text that follows.
With a named form (`pdf:bxobj`), a box containing a graphic that is used repeatedly (put into an `\sbox` and placed
several times with `\usebox`, for example) emits the definition under the same name repeatedly, and dvipdfmx warns.
The enclosing method does not have this problem.
With either method, the graphic is drawn from the default state and the state that was set does not leak out.

## Commands

| Input | Meaning |
|---|---|
| `\strokeresetset{<PDF operators>}` | Changes the state that is set. The default is `1 w 0 J 0 j 10 M [] 0 d` |
| `\strokeresetoff` / `\strokereseton` | Turn the package off / on for the graphics that follow. Used in a group, they act only in that group |

## Supported engines

| Engine and driver | What is done |
|---|---|
| LuaTeX (PDF output) | The graphic is put into a form with `\saveboxresource` |
| pdfTeX (PDF output) | The graphic is put into a form with `\pdfxform` |
| dvipdfmx, xdvipdfmx | The graphic is enclosed between `\special{pdf:btrans}` and `{pdf:etrans}` (no form is made) |
| others (dvips and so on) | Nothing. One warning is issued |

The dvipdfmx route is used when the driver of `graphics` (`\Gin@driver`) is `dvipdfmx.def` or `xetex.def`.
This is the case for (u)pLaTeX, LaTeX and LuaLaTeX with DVI output, and XeLaTeX. With (u)pLaTeX, the default driver
is `dvips.def` unless an option is given, so give it as in `\documentclass[dvipdfmx]{...}`.

With dvipdfmx, an EPS graphic is converted to a separate PDF by Ghostscript before it is placed, so it does not
inherit the line width of the caller in the first place.

## A package with the same purpose

[graphicxpdf](https://github.com/munepi/graphicxpdf) deals with the same problem: a PDF graphic placed in a document
inherits the graphics state of the caller.
strokereset answers the same purpose with a different approach.

## Documentation

There are two documents in `doc/latex/strokereset/`, each in English (`-en`) and in Japanese (`-ja`).

| Document | Contents |
|---|---|
| `strokereset-en.pdf`, `strokereset-ja.pdf` | User manual: usage, commands, what is reset and what is not, where the problem occurs, differences between the engines, use with other packages, limitations |
| `strokereset-theory-en.pdf`, `strokereset-theory-ja.pdf` | Theory part: requirements, definitions, propositions and proofs, comparison of the model with the implementation |

The samples in the documentation are really typeset with strokereset, and the line widths quoted are measured from
the output PDF.
Build the documentation with `doc/run.sh doc` (`doc/run.sh test` runs the tests below, and `doc/run.sh all` does both).
The build fails when a measured value differs from the text.

## Tests

`doc/test/run.sh` typesets the test documents and checks them. It uses `mutool`, `pdftops`, `qpdf`, `pdfinfo` and
`verapdf` (if `verapdf` is missing, only that validation is skipped).
Line widths and positions are taken from what `mutool trace` reports.
The script prints one line per result and compares it with the expected one. If any of them differs, it prints
`FAIL` and exits with failure.

### The graphic and the document

- `fig.tex` makes the test graphic `fig.pdf`. It only strokes one horizontal line in an area of 100bp × 20bp,
  and sets no line width (`w`).
  The line is therefore stroked with the line width in effect at the caller.
- `t.tex` sets the line width to 0.3 and then places the following three.
  1. The graphic as it is.
  2. The graphic reduced to 50%, rotated by 30° and enclosed in an `\fbox`.
  3. The graphic in a group with `\strokeresetoff`.

  When `\WITHOUTSTROKERESET` is defined beforehand, `\strokeresetoff` is in effect from the start of the document
  (the "without" side of the comparison).

### Expected results

`t.tex` is typeset through six routes, LuaLaTeX, pdfLaTeX, XeLaTeX, pLaTeX, upLaTeX and LuaLaTeX with DVI output
(the last four with dvipdfmx), each with and without strokereset.

| What is looked at | With | Without | What is checked |
|---|---|---|---|
| Line width inside graphics 1 and 2 | 1 | 0.3 | strokereset sets the default state; the 0.3 of the caller is not inherited |
| Line width inside graphic 3 | 0.3 | 0.3 | `\strokeresetoff` turns the package off, within the group only |
| Line widths of the four sides of the `\fbox` | 0.4pt | 0.4pt | The state set for a graphic does not leak out of the graphic |
| Positions of the text and the graphics (unit 0.001bp) | same | same | Wrapping a graphic does not move the graphic or the text that follows |

The line widths are values in the coordinates inside the graphic. Graphic 2 is reduced to 50%, so its width on paper
is half of that.

`u.tex` loads strokereset before `graphicx` and places a PDF graphic and an EPS graphic, with (u)pLaTeX + dvipdfmx.
The line width of the PDF graphic should be 1 with the package and 0.3 without. The EPS graphic should be the same
with and without.
An EPS made with `pdftops` sets its line width itself, however, so the EPS graphic does not show that the line
width of the caller is not inherited. It shows that a document with an EPS graphic typesets without errors.

### Ways of placing a graphic

`opt.tex` is typeset with LuaLaTeX, pdfLaTeX, XeLaTeX and upLaTeX (dvipdfmx). There are six cases.

| Case | How the graphic is placed |
|---|---|
| 1 | A box containing the graphic (`\sbox`) is placed three times with `\usebox` |
| 2 | Clipped with `trim` |
| 3 | Clipped with `viewport`, with a width given |
| 4 | A graphic of a type declared with `\DeclareGraphicsRule` in the document body |
| 5 | An upper-case extension (`.PDF`) |
| 6 | Width and height given together, and rotation |

| What is looked at | With | Without | What is checked |
|---|---|---|---|
| Line width inside the graphic (0.3 set just before) | 1 | 0.3 | strokereset acts however the graphic is placed |
| Rendering (typeset with no line width set; pixels compared at 300dpi) | same | same | Clipping and rotation give the same result when the graphic is wrapped |

With upLaTeX, it is also checked that dvipdfmx issues no warning.
In case 1, an implementation that uses a named form makes dvipdfmx warn `Object ... already defined.`

### Argument check and fallback

`guard.tex` is typeset with LuaLaTeX.

- A warning is issued when `q` and `Q` do not balance in the argument of `\strokeresetset` (two warnings for the two
  unbalanced arguments).
- A warning is issued when the argument of `\strokeresetset` contains `gs` (one warning). No warning is issued for
  the three arguments that are balanced and contain no `gs`.
- When the wrapping command is called directly while `graphics` is not placing a graphic, its content comes out
  as it is (the widths are the same).

### Unsupported driver

`t.tex` is typeset with upLaTeX with the driver set to dvips. There is no error, and strokereset issues one warning.
With a supported driver, this warning is not issued.

### Tagged PDF

`tag.tex` is a document typeset with `\DocumentMetadata{tagging=on,pdfstandard=ua-2}`.
After setting the line width to 0.3, it places a graphic with alternative text (a Figure in the structure tree)
and a graphic treated as an artifact.
It is typeset with LuaLaTeX and pdfLaTeX, each with and without strokereset. `qpdf`, `pdfinfo` and `verapdf` are
used as well.

| What is looked at | Expected result | What is checked |
|---|---|---|
| Line width inside the graphics | 1 with, 0.3 without | strokereset acts in tagged PDF too |
| Sequence of marks (`BDC`, `BMC`, `EMC`) and invocations of graphics (`Do`) in the page content | same with and without | The marks do not go into the form; they stay in the page content |
| Structure tree (`pdfinfo -struct-text`) | same with and without | The Figure keeps its content and its BBox |
| PDF/UA-2 validation by `verapdf` | pass | The file is not broken as tagged PDF |

When the sequences of marks are compared, the names of the invoked graphics (`/Im1` without, `/Fm1` with) are
made the same.
The content of the forms is not compared.

An implementation that puts `\Ginclude@graphics` as a whole into a form gives "different" for the sequence of marks
and for the structure tree.
The `verapdf` validation passes with that implementation too, so it does not detect this mistake.

## License

MIT License. See `LICENSE`.
