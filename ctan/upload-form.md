# CTANの申込書の下書き

CTANのアップロードの申込書（https://ctan.org/upload）に書く内容の下書き．
申込書の欄はすべて英語で書く（「Announcement」と「Administrative notes」も英語）．
このファイルはCTANの配布物には入れない（`tools/ctan/mkctan.sh`が除く）．

版番号・日付・作者名はリリースまで固定する（v20261211.1，2026/12/11，Yuwsuke Kieda）．
新しいパッケージとして出す（申込書で「new package」にあたる．CTANにはまだ無い）．
連絡先（メールアドレス）は公開しないので，このファイルにも配布物にも書かず，申込書の「Your email」の欄にだけ入力する．

## Package information

| 欄 | 内容 |
|---|---|
| Name of your contribution | `strokereset`（CTANで未使用であることを2026-12-11に確かめた） |
| Version | 20261211.1（`strokereset.sty`の`\ProvidesPackage`の`v20261211.1`，CTAN用のREADMEと説明書の版と同じ．`tools/ctan/mkctan.sh`が一致を確かめる） |
| Maintainer | Yuwsuke Kieda |
| Your email | （申込書にだけ入力する．CTANは公開しない） |
| Summary | Draw included graphics from the default PDF line state |
| Suggested CTAN directory | `/macros/latex/contrib/strokereset`（日本語組版のパッケージではないので，`/macros/jptex/`の下ではない） |
| License type | MIT License |
| Topics（申込書にはないが，Descriptionの参考） | `graphics-incl`，`pdf-feat`，`japanese-doc`（英語の説明書もある） |

### Description

```text
A PDF graphic is placed as a form XObject, which inherits the graphics state
that is current where it is invoked. A line that a graphic strokes without
setting a line width is therefore stroked with the line width in effect at the
caller (0.4pt inside a TikZ node or a tcolorbox, for example), not with the
default 1bp. Adobe Illustrator, for one, writes no line width for a line of
1bp.

With this package loaded, every graphic placed with \includegraphics is drawn
from the default values of the line width, line cap, line join, miter limit and
dash pattern, and the state that was set does not leak out of the graphic.
Colour is not reset, so that colouring a graphic with \color keeps working. The
position and the size of a graphic do not change, and the package also works in
tagged PDF.

Works with LuaLaTeX, pdfLaTeX, XeLaTeX, and pLaTeX, upLaTeX or LaTeX with
dvipdfmx. The documentation is in English and Japanese.
```

### Announcement

```text
strokereset makes every graphic placed with \includegraphics start from the
default line state of PDF (line width 1bp, butt cap, miter join, miter limit
10, solid line), so that lines drawn without an explicit line width do not take
the line width of the surrounding material, such as a TikZ node or a tcolorbox.
It works with LuaLaTeX, pdfLaTeX, XeLaTeX and (u)pLaTeX with dvipdfmx, and in
tagged PDF. The documentation is in English and Japanese.
```

### Administrative notes

空欄にする．この欄は，CTANの担当者に頼みたいことがあるときにだけ書く（配布物の構成やライセンスの説明を書く欄ではない）．

## Communication channel URLs

いずれも任意．

| 欄 | 内容 |
|---|---|
| Home page | （空欄） |
| Bug tracker | https://github.com/yuw/texmf-strokereset/issues |
| Repository | https://github.com/yuw/texmf-strokereset |

## 出す前に確かめること

1. 版番号・日付・作者名が，sty，CTAN用のREADME，説明書でそろっていることを確かめる（`tools/ctan/mkctan.sh`が確かめる）．
2. `sh tools/ctan/mkctan.sh`で，アーカイブ`build/ctan/strokereset.zip`を作る（マニュアル編のPDFは，並べたソースから組み直して入れる．理論編は入れない）．
3. アーカイブを展開して中身を見る．`build/ctan/strokereset.tds.zip`（配布物には入れない，確認用のTDSの形のもの）を空のTEXMFツリーに展開し，LuaLaTeX，pdfLaTeX，XeLaTeX，upLaTeX（dvipdfmx）で組めるか確かめる．
4. 出すのは`build/ctan/strokereset.zip`だけである．
