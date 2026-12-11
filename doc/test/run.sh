#!/bin/sh
# 6つの経路でt.texを組み，線幅と位置を測る．想定する結果はREADME.mdの「試験」にある．
# 結果を1行ずつ印字し，想定と比べる．食い違いが1つでもあれば「FAIL」と書き，失敗で終わる．
set -e
fail=0
judge() { # 見出し 実際 想定
  if [ "$2" != "$3" ]; then echo "FAIL：$1（想定「$3」，実際「$2」）"; fail=1; fi
}
# \fboxの枠の線幅（0.4pt）は，エンジンによって.398とも.3985とも報告されるので，Fに置き換えて比べる．
frame() { echo "$1" | sed 's/\.398[0-9]*/F/g'; }
# TEXBINにTeX Liveの実行ファイルのディレクトリを指定できる（doc/run.shの説明を参照）．
TEXBIN=${TEXBIN:-/usr/local/texlive/2026/bin/universal-darwin}
[ -d "$TEXBIN" ] && PATH=$TEXBIN:$PATH
export PATH
export TEXMFHOME=$(cd "$(dirname "$0")/../.." && pwd)
cd "$(dirname "$0")"
[ fig.pdf -nt fig.tex ] || pdftex -interaction=batchmode fig >/dev/null
build() { # name engine driver dvi?
  for v in on off; do
    j=$1-$v; pre='\def\DRIVER{'$3'}'; [ $v = off ] && pre="$pre\\def\\WITHOUTSTROKERESET{}"
    $2 -interaction=nonstopmode -jobname=$j "$pre\\input t" >/dev/null 2>&1 || { echo "$j: TeXエラー"; grep '^!' $j.log | head -3; fail=1; }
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
  judge "$n：strokeresetの警告の数" "$(grep -c 'Package strokereset Warning' $n-on.log || true)" 0
  # 位置：文字の座標とストロークの変換行列をあり／なしで比べる
  # 座標は0.001bp単位に丸める（XeTeXは回した図版の位置に0.0001bp未満の丸めの差が出る）
  for v in on off; do
    mutool trace $n-$v.pdf | grep -o '\(<g [^>]*\)\|\(stroke_path [^>]*transform="[^"]*"\)' \
      | sed 's/linewidth="[^"]*"//' | perl -pe 's/(-?\d*\.\d+)/sprintf("%.3f",$1)/ge' > $n-$v.pos
  done
  if cmp -s $n-on.pos $n-off.pos; then p=同じ; else p=違う; fi
  echo "$n: あり[ $w] なし[ $wo] 位置:$p"
  judge "$n：ありの線幅" "$(frame "$w")" "1 F F 1 F F .3 "
  judge "$n：なしの線幅" "$(frame "$wo")" ".3 F F .3 F F .3 "
  judge "$n：位置" "$p" 同じ
done
# strokeresetをgraphicxより前に読む場合と，EPSの図版（(u)pLaTeX＋dvipdfmx）
[ fig.eps -nt fig.pdf ] || pdftops -eps fig.pdf fig.eps
for e in platex uplatex; do for v in on off; do
  pre=''; [ $v = off ] && pre='\AtBeginDocument{\strokeresetoff}'
  $e -interaction=nonstopmode -jobname=u-$e-$v "$pre\\input u" >/dev/null 2>&1 || { echo "u-$e-$v: TeXエラー"; fail=1; }
  dvipdfmx -q u-$e-$v.dvi
  w=$(mutool trace u-$e-$v.pdf | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
  echo "u-$e-$v: $w（PDF，EPSの順）"
  if [ $v = on ]; then judge "u-$e-$v：線幅" "$w" "1 10 "; else judge "u-$e-$v：線幅" "$w" ".3 10 "; fi
done; done
# タグ付きPDF（LuaLaTeX・pdfLaTeX）：印の並びと構造木がありとなしで同じか，verapdfでPDF/UA-2に合格するか
for e in lualatex pdflatex; do
  for v in on off; do
    j=tag-$e-$v; pre=''; [ $v = off ] && pre='\def\WITHOUTSTROKERESET{}'
    for i in 1 2; do $e -interaction=nonstopmode -jobname=$j "$pre\\input tag" >/dev/null 2>&1 || true; done
    # tagging=onのキーが無いLaTeX（TeX Live 2025など）では，この試験は組めないので飛ばす．
    if grep -q "document/metadata/tagging' is unknown" $j.log; then
      echo "tag-$e: SKIP（このLaTeXには\\DocumentMetadataのtaggingキーが無い）"; continue 2
    fi
    if grep -q '^!' $j.log; then echo "$j: TeXエラー"; fail=1; fi
    # ページの内容のストリームだけを取り出す（Formの中身は含めない）
    for o in $(qpdf --json --json-key=pages $j.pdf | python3 -c 'import json,sys
for p in json.load(sys.stdin)["pages"]:
    for c in p["contents"]: print(c.split()[0])'); do
      qpdf --show-object=$o --filtered-stream-data $j.pdf
    done | grep -a -E 'BDC|BMC|EMC|Do$' \
      | sed 's/MCID \([0-9]*\) *>>/MCID \1>>/; s/ <</<</; s/\/[FI][mM][0-9]* Do/Do/' > $j.mc
    pdfinfo -struct-text $j.pdf > $j.struct
  done
  if cmp -s tag-$e-on.mc tag-$e-off.mc; then m=同じ; else m=違う; fi
  if cmp -s tag-$e-on.struct tag-$e-off.struct; then s=同じ; else s=違う; fi
  if command -v verapdf >/dev/null; then
    u=$(verapdf --flavour ua2 --format text tag-$e-on.pdf 2>/dev/null | awk '{print $1}' | head -1)
  else u=verapdfが無い; fi
  w=$(mutool trace tag-$e-on.pdf 2>/dev/null | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
  wo=$(mutool trace tag-$e-off.pdf 2>/dev/null | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
  echo "tag-$e: あり[ $w] なし[ $wo] 印の並び:$m 構造木:$s PDF/UA-2:$u"
  judge "tag-$e：ありの線幅" "$w" "1 1 "
  judge "tag-$e：なしの線幅" "$wo" ".3 .3 "
  judge "tag-$e：印の並び" "$m" 同じ
  judge "tag-$e：構造木" "$s" 同じ
  [ "$u" = verapdfが無い ] || judge "tag-$e：PDF/UA-2" "$u" PASS
done

# 図版の置き方をいろいろに変える（opt.tex）．想定する結果はREADME.mdの「試験」にある．
# 線幅を置いて組み，図版の中の線幅を見る．線幅を置かずに組み，描画をありとなしで画素ごとに比べる．
cp -p fig.pdf fig.xyz; cp -p fig.pdf cap.PDF
for r in "lualatex luatex" "pdflatex pdftex" "xelatex xetex" "uplatex dvipdfmx dvi"; do
  set -- $r
  for c in 1 2 3 4 5 6; do
    res=""
    for m in lw nolw; do
      for v in on off; do
        j=opt$c-$1-$m-$v; pre="\\def\\CASE{$c}\\def\\DRIVER{$2}"
        [ $v = off ] && pre="$pre\\def\\WITHOUTSTROKERESET{}"
        [ $m = nolw ] && pre="$pre\\def\\NOLW{}"
        $1 -interaction=nonstopmode -jobname=$j "$pre\\input opt" >/dev/null 2>&1 </dev/null || true
        grep -q '^!' $j.log && res="$res $v:TeXエラー"
        if [ "$3" = dvi ]; then
          w=$(dvipdfmx $j.dvi 2>&1 | grep -c 'warning' || true)
          [ "$w" = 0 ] || res="$res $v:dvipdfmxの警告${w}件"
        fi
      done
    done
    on=$(mutool trace opt$c-$1-lw-on.pdf | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
    off=$(mutool trace opt$c-$1-lw-off.pdf | grep -o 'stroke_path linewidth="[^"]*"' | sed 's/.*="//;s/"//' | tr '\n' ' ')
    mutool draw -q -r 300 -o opt$c-$1-on-%d.png opt$c-$1-nolw-on.pdf
    mutool draw -q -r 300 -o opt$c-$1-off-%d.png opt$c-$1-nolw-off.pdf
    a=$(cat opt$c-$1-on-*.png | cksum); b=$(cat opt$c-$1-off-*.png | cksum)
    [ "$a" = "$b" ] && px=同じ || px=違う
    echo "opt$c-$1: あり[ $on] なし[ $off] 描画:$px$res"
    # 図版の数は，場合1が3つ，場合6が2つ，ほかは1つ．
    case $c in 1) eon="1 1 1 "; eoff=".3 .3 .3 ";; 6) eon="1 1 "; eoff=".3 .3 ";; *) eon="1 "; eoff=".3 ";; esac
    judge "opt$c-$1：ありの線幅" "$on" "$eon"
    judge "opt$c-$1：なしの線幅" "$off" "$eoff"
    judge "opt$c-$1：描画" "$px" 同じ
    judge "opt$c-$1：TeXのエラーとdvipdfmxの警告" "$res" ""
  done
done

# \strokeresetsetの検査と，図版を置く途中でないときの逃げ道（guard.tex）．
lualatex -interaction=nonstopmode guard >/dev/null 2>&1 </dev/null || true
ge=$(grep -c '^!' guard.log || true); gw=$(grep -c 'Package strokereset Warning' guard.log || true)
g1=$(grep -h 'GUARDWIDTH' guard.log | sed 's/.*: //'); g2=$(grep -h 'PLAINWIDTH' guard.log | sed 's/.*: //')
echo "guard: エラー${ge}件 警告${gw}件（想定は2件） 幅 $g1 と $g2"
judge "guard：エラーの数" "$ge" 0
judge "guard：警告の数" "$gw" 2
judge "guard：逃げ道の幅" "$g1" "$g2"

# 対応していないドライバ（dvips）では，警告を1つ出して何もしない（t.texをupLaTeXで組む）．
uplatex -interaction=nonstopmode -jobname=drv '\def\DRIVER{dvips}\input t' >/dev/null 2>&1 </dev/null || true
de=$(grep -c '^!' drv.log || true); dw=$(grep -c 'Package strokereset Warning' drv.log || true)
echo "drv: エラー${de}件 警告${dw}件（想定は1件）"
judge "drv：エラーの数" "$de" 0
judge "drv：警告の数" "$dw" 1

if [ $fail = 0 ]; then echo "試験はすべて想定どおり"; else echo "試験に食い違いがある"; exit 1; fi
