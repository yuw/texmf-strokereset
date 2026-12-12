# strokereset（日本語のREADME）

英語版は`README.md`を参照のこと．

版20261211.1，2026年12月11日．
作者：木枝祐介

`\includegraphics`で置く図版を，まわりで何が設定されていても，PDFの既定の線の状態（線幅1bpなど）から描かせるLaTeXパッケージである．

## 概要

PDFの図版はForm XObjectとして置かれ，Formは呼び出した所のグラフィックス状態を引き継ぐ．
そのため，図版の中で線幅を指定せずに引いた線は，既定の1bpではなく呼び出し側の線幅で引かれる．
TeXの文書では0.4ptなどの線幅が有効になっていることが多い（TikZのnodeやtcolorboxの中など）．
図版を単独で開いたときには1bpの線ではあるが，文書の中では細い線になる．
たとえばAdobe Illustratorは1bpの線には線幅を書き出さない．
線端，線の結合，マイターの限界，破線のパターンでも同じことが起きる．

このパッケージを読み込むと，どの図版もこれら5つの値の既定値（`1 w 0 J 0 j 10 M [] 0 d`）から描かれ，置いた状態は図版の外へ漏れない．
図版の位置，大きさ，箱の寸法は変わらない．
色は戻さないので，`\color`で図版に色を付ける使い方はそのまま使える．
`\includegraphics`には何も書き足さない．

タグ付きPDF（`\DocumentMetadata{tagging=on}`）でも使える．
図版の印（マーク付きコンテンツの演算子）はページの内容に残る．

## 使い方

```latex
\usepackage{graphicx}
\usepackage{strokereset}   % graphicxの前でも後でもよい
```

| 命令 | 意味 |
|---|---|
| `\strokeresetoff`／`\strokereseton` | 以降の図版で止める／再開する（グループの中だけに効く） |
| `\strokeresetset{<PDFの演算子列>}` | 置く状態を変える．既定は`1 w 0 J 0 j 10 M [] 0 d` |

## 動作要件

- `graphics`か`graphicx`．ほかのパッケージは要らない．
- LuaLaTeXかpdfLaTeX（PDF出力），またはドライバがdvipdfmxかxetex：XeLaTeX，およびpLaTeX，upLaTeX，LaTeXとdvipdfmx．(u)pLaTeXではクラスかgraphicxにオプション`dvipdfmx`を付ける．ほかのドライバ（dvipsなど）では何もせず警告を1つ出す．
- TeX Live 2025と2026で確かめた．

## 説明書

マニュアルには英語版（`-en`）と日本語版（`-ja`）がある．内容は同じである．

- `doc/strokereset-en.pdf`，`doc/strokereset-ja.pdf`：マニュアル．
- `doc/strokereset-*.tex`：そのソース．LuaLaTeXで組む（jlreq，LuaTeX-ja，TikZが要る）．`strokereset-doc.sty`は共通の部品，`strokereset-doc-sample.tex`と`.pdf`は見本の図版である．`strokereset-doc.dat`は出力から測った線の太さで，文書を組むときに文と照合する（測った文書が`strokereset-doc-measure.tex`）．

試験と理論編（方法の定式化と証明）はリポジトリにある：<https://github.com/yuw/texmf-strokereset>

## インストール

| ファイル | 置く場所 |
|---|---|
| `tex/strokereset.sty` | `tex/latex/strokereset/` |
| `doc/*`，`README.md`，`README-ja.md`，`LICENSE` | `doc/latex/strokereset/` |

## ライセンス

MIT License（`LICENSE`）．
