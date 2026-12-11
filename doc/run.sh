#!/bin/sh
# run.sh --- strokeresetの試験と説明書を組む
#
# Copyright (c) 2026 Yuwsuke Kieda
# MIT License．全文はリポジトリのLICENSEにある．
# <https://github.com/yuw/texmf-strokereset>
#
#   ./run.sh test   試験（test/run.sh）を回す
#   ./run.sh doc    見本の図版を作り，線の太さを測り，説明書（マニュアル編，理論編の日本語版と英語版）を組む
#   ./run.sh all    testとdoc
#
# TEXBINにTeX Liveの実行ファイルのディレクトリを指定できる．
# 例：TEXBIN=/usr/local/texlive/2025/bin/universal-darwin ./run.sh test
set -e
HERE=$(cd "$(dirname "$0")" && pwd)   # <root>/doc
ROOT=$(dirname "$HERE")               # <root>．texmfツリーの根
TEXBIN=${TEXBIN:-/usr/local/texlive/2026/bin/universal-darwin}
[ -d "$TEXBIN" ] && PATH=$TEXBIN:$PATH
export PATH TEXBIN
export TEXMFHOME=$ROOT
DOCDIR=$HERE/latex/strokereset
WORK=$HERE/test                       # 生成物の置き場（gitの管理外）

die() { echo "$*" >&2; exit 1; }

# 見本の図版を置いた文書を，エンジンごとに，ありとなしで組んで線の太さを測る．
# 値は紙の上の太さ（図版の中の線幅×置いた倍率）で，strokereset-doc.datに書き出す．
measure() {
  cd "$WORK"
  cp -p "$DOCDIR/strokereset-doc-sample.pdf" "$DOCDIR/strokereset-doc-measure.tex" .
  out=$DOCDIR/strokereset-doc.dat
  {
    echo "% strokereset-doc.dat：doc/run.sh docが書き出した実測の値（紙の上の線の太さ，bp）．"
    echo "% 手で書き換えない．キーは「エンジン/onかoff/線の番号」．"
  } > "$out.tmp"
  for r in "lualatex luatex" "pdflatex pdftex" "xelatex xetex" \
           "platex dvipdfmx dvi" "uplatex dvipdfmx dvi" "dvilualatex dvipdfmx dvi"; do
    set -- $r
    for v in on off; do
      j=measure-$1-$v
      pre="\\def\\DRIVER{$2}"; [ $v = off ] && pre="$pre\\def\\WITHOUTSTROKERESET{}"
      $1 -interaction=nonstopmode -jobname=$j "$pre\\input strokereset-doc-measure" \
        >/dev/null 2>&1 </dev/null || die "コンパイル失敗：$j"
      [ "$3" = dvi ] && dvipdfmx -q $j.dvi 2>/dev/null
      mutool trace $j.pdf | python3 -c '
import re, sys, math
k = 0
for m in re.finditer(r"<stroke_path linewidth=\"([^\"]*)\"[^>]*transform=\"([^\"]*)\"", sys.stdin.read()):
    k += 1
    a, b, c, d = [float(x) for x in m.group(2).split()[:4]]
    w = float(m.group(1)) * math.sqrt(abs(a * d - b * c))
    s = ("%.3f" % w).rstrip("0").rstrip(".")
    print("\\srdatadef{%s/%s/%d}{%s}" % (sys.argv[1], sys.argv[2], k, s))
if k != 3:
    sys.exit("線が3本でない：%s %s（%d本）" % (sys.argv[1], sys.argv[2], k))
' $1 $v >> "$out.tmp" || die "測れない：$j"
    done
  done
  mv "$out.tmp" "$out"
  echo "書き出した：$out"
}

build_doc() {
  cd "$DOCDIR"
  pdftex -interaction=batchmode strokereset-doc-sample >/dev/null || die "コンパイル失敗：見本の図版"
  measure
  cd "$DOCDIR"
  log=strokereset.build.log
  for d in strokereset-ja strokereset-theory-ja strokereset-en strokereset-theory-en; do
    # 目次と相互参照のために2回まわす．参照が落ち着かなければ，4回まで続ける．
    for i in 1 2 3 4; do
      lualatex -interaction=nonstopmode -file-line-error $d.tex > "$log" 2>&1 </dev/null || {
        echo "--- コンパイル失敗：$d.tex ---"
        grep -E '^\./|^!|Error' "$log" | head -40; exit 1; }
      [ $i -ge 2 ] && ! grep -q 'Rerun to get' $d.log && break
    done
    # 文に書いた値と測った値の食い違い，参照の抜け，行のはみ出し，字の抜け．
    if grep -E 'srdoc: MISMATCH|(Reference|Citation).*undefined|^Overfull|Missing character' \
         $d.log > /dev/null; then
      echo "FAIL：$d.logに食い違いか体裁の問題があります"
      grep -E 'srdoc: MISMATCH|(Reference|Citation).*undefined|^Overfull|Missing character' $d.log | head -20
      exit 1
    fi
    echo "OK：$d.pdf（$(pdfinfo $d.pdf | awk '/^Pages/{print $2}')ページ）"
  done
}

case "$1" in
  test) sh "$HERE/test/run.sh" ;;
  doc)  build_doc ;;
  all)  sh "$HERE/test/run.sh"; build_doc ;;
  *)    sed -n '2,14p' "$0"; exit 1 ;;
esac
