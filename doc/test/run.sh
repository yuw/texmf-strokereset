#!/bin/sh
# 6つの経路でt.texを組み，線幅と位置を測る．想定する結果はREADME.mdの「試験」にある
set -e
export PATH=/usr/local/texlive/2026/bin/universal-darwin:$PATH
export TEXMFHOME=$(cd "$(dirname "$0")/../.." && pwd)
cd "$(dirname "$0")"
[ fig.pdf -nt fig.tex ] || pdftex -interaction=batchmode fig >/dev/null
build() { # name engine driver dvi?
  for v in on off; do
    j=$1-$v; pre='\def\DRIVER{'$3'}'; [ $v = off ] && pre="$pre\\def\\GSOFF{}"
    $2 -interaction=nonstopmode -jobname=$j "$pre\\input t" >/dev/null 2>&1 || { echo "$j: TeXエラー"; grep '^!' $j.log | head -3; }
    [ "$4" = dvi ] && dvipdfmx -q $j.dvi 2>&1 | grep -v '^$' || true
  done
}
build lua   lualatex  luatex
build pdf   pdflatex  pdftex
build xe    xelatex   xetex
build plat  platex    dvipdfmx dvi
build uplat uplatex   dvipdfmx dvi
build dvilua dvilualatex dvipdfmx dvi
for n in lua pdf xe plat uplat dvilua; do
  w=$(mutool trace $n-on.pdf 2>/dev/null | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
  wo=$(mutool trace $n-off.pdf 2>/dev/null | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
  grep -o 'Package strokereset Info[^.]*' $n-on.log | head -1
  # 位置：文字の座標とストロークの変換行列をあり／なしで比べる
  # 座標は0.001bp単位に丸める（XeTeXは回した図版の位置に0.0001bp未満の丸めの差が出る）
  for v in on off; do
    mutool trace $n-$v.pdf | grep -o '\(<g [^>]*\)\|\(stroke_path [^>]*transform="[^"]*"\)' \
      | sed 's/linewidth="[^"]*"//' | perl -pe 's/(-?\d*\.\d+)/sprintf("%.3f",$1)/ge' > $n-$v.pos
  done
  if cmp -s $n-on.pos $n-off.pos; then p=同じ; else p=違う; fi
  echo "$n: あり[ $w] なし[ $wo] 位置:$p"
done
# strokeresetをgraphicxより前に読む場合と，EPSの図版（(u)pLaTeX＋dvipdfmx）
[ fig.eps -nt fig.pdf ] || pdftops -eps fig.pdf fig.eps
for e in platex uplatex; do for v in on off; do
  pre=''; [ $v = off ] && pre='\AtBeginDocument{\strokeresetoff}'
  $e -interaction=nonstopmode -jobname=u-$e-$v "$pre\\input u" >/dev/null 2>&1 || echo "u-$e-$v: TeXエラー"
  dvipdfmx -q u-$e-$v.dvi
  echo "u-$e-$v: $(mutool trace u-$e-$v.pdf | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')（PDF，EPSの順）"
done; done
