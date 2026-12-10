# strokereset.sty — 図版をPDFの既定の線の状態から描かせる

`\includegraphics`で置く図版を，PDFの既定のグラフィックス状態から描き始めさせる．

既定の状態とは，PDFの規格（ISO 32000）がグラフィックス状態の初期値として定める次の5つの値のこと．
括弧の中は，Adobe Illustratorの線パネルでの呼び方である．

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
このとき，図版を単体で開けば1bpの線が，文書に置くと0.4bpほどの細い線になる．
図版を縮小して置けば，その分さらに細くなる（たとえば50%で置くと，0.5bpのはずの線が0.2bpになる）．

図版を作るソフトウェアによっては，最初の線の前に線幅を書き出さないことがある．
line cap（`J`），line join（`j`），dash pattern（`d`）についても同じことが起きる．

## 仕組み

`graphics`の`\Ginclude@graphics`を包む．どの形式の図版も，この命令を通る．

1. 図版の箱をForm XObjectに入れる．
2. Formの中の先頭で，既定の状態（`1 w 0 J 0 j 10 M [] 0 d`）を置く．

Formの呼び出しは，前後でグラフィックス状態を保存して元に戻す．そのため，置いた状態が外へ漏れることはない．
色（`g`・`G`・`cs`・`CS`）は戻さない．`\color`で図版に色を付ける使い方を壊さないためである．

図版の位置・大きさ・箱の寸法は変わらない．変わるのは，線幅などを指定せずに引いた線の見え方だけである．

Formに入れずに，図版の前後を`q`／`Q`で囲む方法もある．
ただし，pdfTeXとLuaTeXは，原点を`cm`演算子の積み重ねで動かし，その位置を覚えている．
そのため，`q`と`Q`が別の位置にあると，覚えている原点とずれ，後ろの文字が動く．
`\pdfsave`／`\pdfrestore`（LuaTeXでは`\pdfextension save`／`restore`）を同じ位置に置き，
図版を幅0の箱に入れてその右に置けば，この方法も使える．
このパッケージは，位置の扱いに気を配らずに済み，どの形式の図版にも同じ形で効くので，Formに入れる方法を採った．
代わりに，図版を置くたびにFormが1つ増える．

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
| dvipdfmx・xdvipdfmx | `\special{pdf:bxobj}`・`{pdf:exobj}`・`{pdf:uxobj}`でFormに入れる |
| ほか（dvipsなど） | 何もしない．Infoを1つ出す |

dvipdfmxの経路は，`graphics`のドライバ（`\Gin@driver`）が`dvipdfmx.def`か`xetex.def`のときに使う．
(u)pLaTeX，DVI出力のLaTeX・LuaLaTeX，XeLaTeXがこれに当たる．(u)pLaTeXでは，オプションを付けないと
既定のドライバが`dvips.def`になるので，`\documentclass[dvipdfmx]{...}`のように指定する．

Formは名前で呼ぶので，図版ごとに`@strokereset1`，`@strokereset2`…と番号を振る．
EPSの図版は，dvipdfmxがGhostscriptで別のPDFに変換して置くので，もともと呼び出し側の線幅を引き継がない．

## 試験

`doc/test/run.sh`で組んで確かめる．`mutool`と`pdftops`を使う．
線幅と位置は，`mutool trace`が報告する値で見る．

### 図版と文書

- `fig.tex`：試験の図版`fig.pdf`を作る．100bp×20bpの中に水平線を1本引くだけで，線幅（`w`）を指定しない．
  そのため，この線は呼び出し側でそのとき効いている線幅で引かれる．
- `t.tex`：直前に線幅0.3を置いてから，次の3つを置く．
  1. 図版をそのまま置く．
  2. 図版を50%に縮小し，30°回して`\fbox`で囲む．
  3. 図版を`\strokeresetoff`のグループの中で置く．

  `\GSOFF`を定義して組むと，文書の始めから`\strokeresetoff`にする（比較用の「なし」）．

### 想定する結果

`t.tex`を，LuaLaTeX・pdfLaTeX・XeLaTeX・pLaTeX・upLaTeX・DVI出力のLuaLaTeX（後の4つはdvipdfmx）の
6つの経路で，strokeresetのありとなしの2通りに組む．

| 見るもの | あり | なし | 確かめること |
|---|---|---|---|
| 1と2の図版の中の線幅 | 1 | 0.3 | strokeresetが既定の状態を置き，呼び出し側の0.3を引き継がない |
| 3の図版の中の線幅 | 0.3 | 0.3 | `\strokeresetoff`で止まり，グループの中だけに効く |
| `\fbox`の枠の4本の線幅 | 0.4pt | 0.4pt | 図版の中で置いた状態がFormの外へ漏れない |
| 文字と図版の位置（0.001bp単位） | 同じ | 同じ | Formに入れても，図版と後ろの文字の位置が変わらない |

線幅は，図版の中の座標で見た値である．2の図版は50%に縮小しているので，紙の上の太さはその半分になる．

`u.tex`は，(u)pLaTeX＋dvipdfmxで，strokeresetを`graphicx`より前に読み，PDFとEPSの図版を置く．
PDFの図版の線幅が，ありで1，なしで0.3になることを見る．EPSの図版は，ありとなしで同じになることを見る．
ただし，`pdftops`で作るEPSは自分で線幅を指定しているので，EPSの図版は，呼び出し側の線幅を
引き継がないことの確かめにはならない．EPSの図版を置いても，エラーなく組めることの確かめである．

## ライセンス

MIT License．`LICENSE`を参照．
