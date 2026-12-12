# strokereset.sty — 図版をPDFの既定の線の状態から描かせる

英語のREADMEは[README.md](README.md)にある．

`\includegraphics`で置く図版を，PDFの既定のグラフィックス状態から描き始めさせる．

既定の状態とは，PDFの規格（ISO 32000）がグラフィックス状態の初期値として定める次の5つの値のことである．
括弧の中はAdobe Illustratorの線パネルでの呼び方である．

| 規格の名称 | 演算子 | 既定値 | 意味（Illustratorの呼び方） |
|---|---|---|---|
| line width | `w` | `1` | 線の太さ1bp（線幅） |
| line cap | `J` | `0`（butt cap） | 線の端を端点で直角に切り落とす（バット線端） |
| line join | `j` | `0`（miter join） | 折れ線の角を，外側の縁を延ばして尖らせる（マイター結合） |
| miter limit | `M` | `10` | 角の尖りの長さが線幅の10倍を超えたら，尖らせずに角を落とす（マイター結合の「制限」） |
| dash pattern | `d` | `[] 0` | 実線（破線なし） |

ほかの値は次のとおり．

- line capの`1`はround cap（丸型線端），`2`はprojecting square cap（突出線端：線幅の半分だけ端点から延ばす）．
- line joinの`1`はround join（ラウンド結合），`2`はbevel join（ベベル結合：角を斜めに落とす）．

クラスには依存しない．前提は`graphics`／`graphicx`だけである．

```latex
\usepackage{graphicx}
\usepackage{strokereset}   % graphicxの前でも後でもよい
```

## 問題

PDFのグラフィックス状態の線幅は，何も指定しなければ1bpである．
ところが，PDFの図版はForm XObjectとして置かれ，Formは呼び出した時点のグラフィックス状態を引き継ぐ．
そのため，図版の中で線幅（`w`）を指定する前に引いた線は，1bpでなく呼び出し側でそのとき効いている線幅で引かれる．

TeXの文書では，罫や枠を引いたあとの0.4pt（0.3985bp）などが効いていることが多い．
このとき，図版を単体で開けば1bpの線ではあるが，文書に置くと0.4bpほどの細い線になる．
図版を縮小して置けば，その分さらに細くなる（たとえば50%で置くと，0.5bpのはずの線が0.2bpになる）．

図版を作るソフトウェアによっては，最初の線の前に線幅を書き出さないことがある．
line cap（`J`），line join（`j`），dash pattern（`d`）についても同じことが起きる．

## 仕組み

`graphics`が図版の種類ごとに呼ぶ命令（`\Ginclude@pdf`，`\Ginclude@png`など）を包む．
包むのは図版を置くときである．`graphics`が図版を置く命令（`\Gin@setfile`）の手前で，その図版の種類の命令を包む．
備えとして，拡張子の規則（`\Gin@extensions`と`\Gin@rule@<拡張子>`）に出てくる種類も，文書の始めにまとめて包む．

包んだ命令は図版の手前でグラフィックス状態を保存し，既定の状態（`1 w 0 J 0 j 10 M [] 0 d`）を置いて図版を描き，その後で状態を元に戻す．
保存して戻す手段はエンジンによって異なる．

- LuaTeXとpdfTeX：種類ごとの命令が出す箱を，`graphics`が求める大きさにしてから，Form XObjectに入れる．
  Formの中の先頭で既定の状態を置く．Formの呼び出しは，前後で状態を保存して元に戻す．
- dvipdfmx・xdvipdfmx：Formを作らず，状態を保存する`\special`と元に戻す`\special`で，既定の状態と図版を囲む．

どちらでも，置いた状態が図版の外へ漏れることはない．

その外側の`\Ginclude@graphics`ごと包まないのは，タグ付きPDF（`\DocumentMetadata{tagging=on}`）のためである．
タグ付きPDFでは，図版の内容の印（`BDC`／`EMC`）が`\Ginclude@graphics`の中で種類ごとの命令の前後に置かれる．
`\Ginclude@graphics`ごとFormに入れると，この印までFormの中に入り，構造木のFigureが内容を持たなくなる．
種類ごとの命令だけを包めば，印はページの内容に残り，Formに入るのは図版そのものだけになる．

図版を置くときに包むので，本文の中で`\DeclareGraphicsRule`で足した種類にも効く．
`\Gin@setfile`が想定の形（3つの引数を取る命令）でないときは，ログにInfoを書き，文書の始めにまとめて包むだけにする．
`graphics`が図版を置く途中でないところで種類ごとの命令が直接呼ばれたときは，何もせず元の命令に渡す．

色（`g`・`G`・`cs`・`CS`）は戻さない．`\color`で図版に色を付ける使い方を壊さないためである．
不透明度やブレンドモードなど，ExtGStateの辞書で設定する値も戻さない．
これらは，`\strokeresetset`でも戻せない．`gs`演算子は，名前の付いた辞書をリソースから呼び出すが，
LuaTeXとpdfTeXでは図版を入れるFormが自分のリソースを持ち，そこに辞書が無いので効かない．
dvipdfmxでは，辞書が見つからずに壊れたPDFができることがある．引数に`gs`があると警告する．

図版の位置・大きさ・箱の寸法は変わらない．変わるのは，線幅などを指定せずに引いた線の見え方だけである．

Formに入れずに，図版の前後を`q`／`Q`で囲む方法もある．
ただし，pdfTeXとLuaTeXは原点を`cm`演算子の積み重ねで動かし，その位置を覚えている．
そのため，`q`と`Q`が別の位置にあると，覚えている原点とずれ後ろの文字が動く．
`\pdfsave`／`\pdfrestore`（LuaTeXでは`\pdfextension save`／`restore`）を同じ位置に置き，
図版を幅0の箱に入れてその右に置けばこの方法も使える．
LuaTeXとpdfTeXでは，位置の扱いに気を配らずに済むのでFormに入れる方法を採った．
代わりに，図版を置くたびにFormが1つ増える．

逆に，dvipdfmx・xdvipdfmxでは囲む方法を採った．
dvipdfmxは位置を自分で管理しており，`pdf:btrans`と`pdf:etrans`（`q`と`Q`を出す）で囲んでも後ろの文字は動かない．
名前の付いたForm（`pdf:bxobj`）を使うと，図版を入れた箱が使い回されたとき（`\sbox`に入れて`\usebox`で何度も置くなど），
同じ名前の定義が何度も出て，dvipdfmxが警告する．
囲む方法にはこの問題がない．
どちらの方法でも，図版は既定の状態から描かれ，置いた状態は外へ漏れない．

## 命令

| 入力 | 意味 |
|---|---|
| `\strokeresetset{<PDFの演算子列>}` | 置く状態を変える．既定は`1 w 0 J 0 j 10 M [] 0 d` |
| `\strokeresetoff`／`\strokereseton` | 以降の図版で止める／戻す．グループの中で使えば，そのグループの中だけに効く |

## 対応するエンジン

| エンジン・ドライバ | 動作 |
|---|---|
| LuaTeX（PDF出力） | `\saveboxresource`でFormに入れる |
| pdfTeX（PDF出力） | `\pdfxform`でFormに入れる |
| dvipdfmx・xdvipdfmx | `\special{pdf:btrans}`と`{pdf:etrans}`で囲む（Formは作らない） |
| ほか（dvipsなど） | 何もしない．警告を1つ出す |

dvipdfmxの経路は，`graphics`のドライバ（`\Gin@driver`）が`dvipdfmx.def`か`xetex.def`のときに使う．
(u)pLaTeX，DVI出力のLaTeX・LuaLaTeX，XeLaTeXがこれに当たる．(u)pLaTeXでは，オプションを付けないと既定のドライバが`dvips.def`になるので，`\documentclass[dvipdfmx]{...}`のように指定する．

EPSの図版は，dvipdfmxがGhostscriptで別のPDFに変換して置くので，もともと呼び出し側の線幅を引き継がない．

## 同じ目的のパッケージ

[graphicxpdf](https://github.com/munepi/graphicxpdf)は，同じ問題（文書に置いたPDFの図版が，呼び出し側のグラフィックス状態を引き継ぐこと）を扱う．
strokeresetは，同じ目的に別の方法で応えるものである．

## 説明書

`doc/latex/strokereset/`に，2つの文書がある．それぞれに日本語版（`-ja`）と英語版（`-en`）がある．

| 文書 | 内容 |
|---|---|
| `strokereset-ja.pdf`，`strokereset-en.pdf` | マニュアル．使い方，命令，戻るものと戻らないもの，起きる場所，エンジンによる違い，他のパッケージとの併用，制限 |
| `strokereset-theory-ja.pdf`，`strokereset-theory-en.pdf` | 理論編．要請，定義，命題と証明，モデルと実装の照らし合わせ |

説明書の見本は実際にstrokeresetで図版を置いて組み，線の太さの数値は組上りのPDFから測って出している．
`doc/run.sh doc`で組む（`doc/run.sh test`は下の試験を，`doc/run.sh all`は両方を行う）．
測った値が文と合わないと失敗する．

## 試験

`doc/test/run.sh`で組んで確かめる．`mutool`，`pdftops`，`qpdf`，`pdfinfo`，`verapdf`を使う（`verapdf`が無ければ，その検証だけ飛ばす）．
線幅と位置は，`mutool trace`が報告する値でみる．
結果を1行ずつ印字し，想定と比べる．食い違いが1つでもあれば`FAIL`と書き失敗で終わる．

### 図版と文書

- `fig.tex`：試験の図版`fig.pdf`を作る．100bp×20bpの中に水平線を1本引くだけで，線幅（`w`）を指定しない．
  そのため，この線は呼び出し側でそのとき効いている線幅で引かれる．
- `t.tex`：直前に線幅0.3を置いてから，次の3つを置く．
  1. 図版をそのまま置く．
  2. 図版を50%に縮小し，30°回して`\fbox`で囲む．
  3. 図版を`\strokeresetoff`のグループの中で置く．

  `\WITHOUTSTROKERESET`を定義して組むと，文書の始めから`\strokeresetoff`にする（比較用の「なし」）．

### 想定する結果

`t.tex`を，LuaLaTeX・pdfLaTeX・XeLaTeX・pLaTeX・upLaTeX・DVI出力のLuaLaTeX（後の4つはdvipdfmx）の6つの経路で，strokeresetのありとなしの2通りに組む．

| みるもの | あり | なし | 確かめること |
|---|---|---|---|
| 1と2の図版の中の線幅 | 1 | 0.3 | strokeresetが既定の状態を置き，呼び出し側の0.3を引き継がない |
| 3の図版の中の線幅 | 0.3 | 0.3 | `\strokeresetoff`で止まり，グループの中だけに効く |
| `\fbox`の枠の4本の線幅 | 0.4pt | 0.4pt | 図版のために置いた状態が，図版の外へ漏れない |
| 文字と図版の位置（0.001bp単位） | 同じ | 同じ | 図版を包んでも，図版と後ろの文字の位置が変わらない |

線幅は，図版の中の座標で見た値である．2の図版は50%に縮小しているので，紙の上の太さはその半分になる．

`u.tex`は(u)pLaTeX＋dvipdfmxでstrokeresetを`graphicx`より前に読み，PDFとEPSの図版を置く．
PDFの図版の線幅が，ありで1，なしで0.3になることをみる．
EPSの図版は，ありとなしで同じになることをみる．
ただし，`pdftops`で作るEPSは自分で線幅を指定しているので，EPSの図版は呼び出し側の線幅を引き継がないことの確かめにはならない．
EPSの図版を置いても，エラーなく組めることの確かめである．

### 図版の置き方

`opt.tex`を，LuaLaTeX・pdfLaTeX・XeLaTeX・upLaTeX（dvipdfmx）で組む．
6つの場合がある．

| 場合 | 図版の置き方 |
|---|---|
| 1 | 図版を入れた箱（`\sbox`）を，`\usebox`で3回置く |
| 2 | `trim`で切り抜く |
| 3 | `viewport`で切り抜き，幅を指定する |
| 4 | 本文の中で`\DeclareGraphicsRule`で足した種類の図版 |
| 5 | 大文字の拡張子（`.PDF`） |
| 6 | 幅と高さの同時指定と，回転 |

| みるもの | あり | なし | 確かめること |
|---|---|---|---|
| 図版の中の線幅（直前に0.3を置く） | 1 | 0.3 | どの置き方でもstrokeresetが効く |
| 描画（線幅を置かずに組み，300dpiの画素で比べる） | 同じ | 同じ | 切り抜きや回転の結果が，図版を包んでも変わらない |

upLaTeXでは，dvipdfmxが警告を出さないこともみる．
場合1は，名前の付いたFormを使う実装では，dvipdfmxが`Object ... already defined.`と警告する．

### 引数の検査と逃げ道

`guard.tex`をLuaLaTeXで組む．

- `\strokeresetset`の引数で`q`と`Q`が釣り合っていないとき，警告が出る（釣り合っていない2つで警告2件）．
- `\strokeresetset`の引数に`gs`があるとき，警告が出る（1件）．釣り合っていて`gs`の無い3つのとき，警告は出ない．
- `graphics`が図版を置く途中でないところで包む命令を直接呼ぶと，中身がそのまま出る（幅が同じ）．

### 対応していないドライバ

`t.tex`を，ドライバをdvipsにしてupLaTeXで組む．エラーにならずstrokeresetの警告が1つ出る．
対応しているドライバではこの警告は出ない．

### タグ付きPDF

`tag.tex`は，`\DocumentMetadata{tagging=on,pdfstandard=ua-2}`で組む文書である．
直前に線幅0.3を置いてから，代替テキスト付きの図版（構造木ではFigure）と，アーティファクトとして扱う図版（`artifact`キー）を置く．
アーティファクト（artifact）はタグ付きPDFの用語で，飾りの罫や柱のように文書の内容ではないものを指す．
アーティファクトは構造木に入らず，読み上げでは飛ばされる．
LuaLaTeXとpdfLaTeXで，strokeresetのありとなしの2通りに組む．`qpdf`，`pdfinfo`，`verapdf`も使う．

| みるもの | 想定する結果 | 確かめること |
|---|---|---|
| 図版の中の線幅 | ありで1，なしで0.3 | タグ付きPDFでもstrokeresetが効く |
| ページの内容の印（`BDC`・`BMC`・`EMC`）と図版の呼び出し（`Do`）の並び | ありとなしで同じ | 印がFormの中に入らず，ページの内容に残る |
| 構造木（`pdfinfo -struct-text`） | ありとなしで同じ | Figureが内容とBBoxを持ったままである |
| `verapdf`のPDF/UA-2の検証 | 合格 | タグ付きPDFとして壊れていない |

印の並びを比べるときは，図版の呼び出しの名前（なしでは`/Im1`，ありでは`/Fm1`）をそろえる．
Formの中身は比べない．

`\Ginclude@graphics`ごとFormに入れる実装では，印の並びと構造木が「違う」と出る．
`verapdf`の検証は，その実装でも合格になるので，この誤りは見つけられない．

## ライセンス

MIT License．`LICENSE`を参照．
