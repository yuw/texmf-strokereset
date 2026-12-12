#!/bin/sh
# mkctan.sh --- CTANに出すアーカイブを作る
#
# Copyright (c) 2026 Yuwsuke Kieda
# MIT License．全文はリポジトリのLICENSEにある．
# <https://github.com/yuw/texmf-strokereset>
#
#   build/ctan/strokereset.zip（展開するとstrokereset/．CTANに出すのはこれだけ）
#   build/ctan/strokereset.tds.zip（同じファイルをTDSの形に並べたもの．空のTEXMFに入れて組む確認用で，
#     CTANには出さない）
# READMEは，このリポジトリのREADME.md，README-ja.mdではなく，CTAN用のctan/README.md，ctan/README-ja.mdを入れる．
# 試験（doc/test/）と，試験と説明書を組むスクリプト（doc/run.sh）は入れない．
# 説明書は，マニュアル編だけを入れる．理論編（strokereset-theory-*）は入れない．
# マニュアル編のPDFは，並べたソースとstyだけで組み直して入れる．
# 使い方：sh tools/ctan/mkctan.sh
#   版番号や日付が食い違う，などの問題があれば止まる．
#   TEXBINにTeX Liveの実行ファイルのディレクトリを指定できる．
# 中身は，gitに登録したファイルだけから作る．配る範囲にgitに登録していないファイルがあれば止まる
# （置いたままのメモや下書きを配らないため．配るならgit addしてから作る）．
# 前に作ったものは消さずに，build/backup/に移す．
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"
TEXBIN=${TEXBIN:-/usr/local/texlive/2026/bin/universal-darwin}
[ -d "$TEXBIN" ] && PATH=$TEXBIN:$PATH
export PATH
name=strokereset
out="$root/build/ctan"
stage="$out/stage"

fail() { echo "mkctan: $*" >&2; exit 1; }

if [ -e "$out" ]; then
  old="$root/build/backup/$(date +%Y%m%d)"
  mkdir -p "$old"
  mv "$out" "$old/ctan.$(date +%Y%m%d_%H%M%S)"
fi
mkdir -p "$stage/$name" "$stage/tds" "$stage/docbuild"
pkg="$stage/$name"
tds="$stage/tds"
docs="$name-en $name-ja"

# 1. 版番号と日付（strokereset.styの\ProvidesPackageが基準）
provides=$(sed -n 's/^\\ProvidesPackage{strokereset}\[\([0-9/]*\) v\([0-9.]*\) .*/\1 \2/p' tex/latex/$name/$name.sty)
date=${provides% *}; ver=${provides#* }
[ -n "$date" ] && [ -n "$ver" ] || fail "cannot read \\ProvidesPackage"
isodate=$(echo "$date" | tr / -)
jdate=$(echo "$date" | awk -F/ '{printf "%d年%d月%d日", $1, $2, $3}')
grep -q "^Version $ver, $isodate\.$" ctan/README.md || fail "ctan/README.md: version/date is not 'Version $ver, $isodate.'"
grep -q "^版$ver，$jdate．$" ctan/README-ja.md || fail "ctan/README-ja.md: version/date is not '版$ver，$jdate．'"
for d in $docs $name-theory-en $name-theory-ja; do
  grep -q "^\\\\date{v$ver}$" doc/latex/$name/$d.tex || fail "$d.tex: \\date is not 'v$ver'"
done
echo "version $ver, $isodate"

# 2. 配る対象のファイル（gitに登録したもの）
#    このリポジトリのREADME，tools/，試験，スクリプト，理論編，申込書の下書きは除く
pick() {
  while read -r f; do [ -f "$f" ] && echo "$f"; done \
  | grep -v -e '^\.' -e '/\.' -e '^build/' -e '^tools/' -e '^doc/test/' -e '^doc/run\.sh$' -e '/strokereset-theory-' \
           -e '^README\.md$' -e '^README-ja\.md$' -e '^ctan/upload-form\.md$' || true
}
untracked=$(git ls-files --others --exclude-standard | pick)
[ -z "$untracked" ] || fail "files not added to git: $(echo $untracked)"
files=$(git ls-files --cached | sort -u | pick)
bad=$(echo "$files" | grep -v -E '^[A-Za-z0-9/._+-]+$' || true)
[ -z "$bad" ] || fail "bad file names: $bad"
# メールアドレスは配布物に書かない
mail=$(echo "$files" | xargs grep -I -n -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' 2>/dev/null || true)
[ -z "$mail" ] || fail "e-mail addresses in: $mail"

# 3. 並べる（CTANの展開した形と，TDSの形）
put() { # put 元 先
  mkdir -p "$(dirname "$2")"; cp "$1" "$2"
}
for f in $files; do
  case "$f" in
    tex/latex/$name/*)                 put "$f" "$pkg/tex/${f##*/}";  put "$f" "$tds/$f" ;;
    doc/latex/$name/*)                 put "$f" "$pkg/doc/${f##*/}";  put "$f" "$tds/$f" ;;
    ctan/README.md|ctan/README-ja.md)  put "$f" "$pkg/${f#ctan/}";    put "$f" "$tds/doc/latex/$name/${f#ctan/}" ;;
    LICENSE)                           put "$f" "$pkg/$f";            put "$f" "$tds/doc/latex/$name/$f" ;;
    *) fail "no place for $f" ;;
  esac
done

# 4. 説明書のPDFを，並べたソースとstyだけで組む（TEXINPUTSでこのstyを先に見せる）．
#    文に書いた値と測った値（strokereset-doc.dat）が食い違えば，ここで止まる．
command -v lualatex >/dev/null || fail "lualatex not found in PATH"
cp "$pkg"/doc/* "$stage/docbuild/"
(
  cd "$stage/docbuild"
  for d in $docs; do
    n=0
    while :; do
      n=$((n+1))
      TEXINPUTS="$pkg/tex//:" lualatex -recorder -interaction=nonstopmode -halt-on-error "$d" >/dev/null 2>&1 || fail "lualatex $d ($n)"
      grep -q -e 'may have changed' -e 'Rerun to get' "$d.log" || break
      [ "$n" -lt 4 ] || fail "$d: references do not settle"
    done
    grep -q "^Package: strokereset $date v$ver" "$d.log" || fail "$d: not typeset with strokereset v$ver"
    grep -q -x -F "INPUT $pkg/tex/$name.sty" "$d.fls" || fail "$d: strokereset.sty is not the staged one"
    w=$(grep -c -e 'srdoc: MISMATCH' -e 'undefined' -e '^Overfull' -e 'Missing character' "$d.log" || true)
    [ "$w" = 0 ] || fail "$d: $w problems (mismatch, undefined references, Overfull or missing characters)"
    put "$d.pdf" "$pkg/doc/$d.pdf"; put "$d.pdf" "$tds/doc/latex/$name/$d.pdf"
  done
)

# 5. 検査：ファイル名，改行コード，説明書のPDF，最上位のREADME
cd "$stage"
bad=$(find $name tds | grep -v -E '^[A-Za-z0-9/._+-]+$' || true)
[ -z "$bad" ] || fail "bad file names: $bad"
crlf=$(find $name -type f \( -name '*.tex' -o -name '*.sty' -o -name '*.md' -o -name '*.dat' \) -exec grep -l "$(printf '\r')" {} + || true)
[ -z "$crlf" ] || fail "CRLF line endings: $crlf"
for d in $docs; do
  [ -f "$name/doc/$d.pdf" ] || fail "missing doc/$d.pdf"
done
[ -f "$name/README.md" ] && [ -f "$name/LICENSE" ] || fail "missing README.md or LICENSE"
empty=$(find $name tds -type f -size 0)
[ -z "$empty" ] || fail "empty files: $empty"

# 6. パーミッション：ディレクトリは755，ファイルは644
find $name tds -type d -exec chmod 755 {} +
find $name tds -type f -exec chmod 644 {} +

# 7. まとめる
(cd tds && zip -q -r -X "$out/$name.tds.zip" tex doc)
zip -q -r -X "$out/$name.zip" $name
cd "$root"
echo "$out/$name.zip: $(unzip -l "$out/$name.zip" | tail -1 | awk '{print $2}') files (for CTAN)"
echo "$out/$name.tds.zip: $(unzip -l "$out/$name.tds.zip" | tail -1 | awk '{print $2}') files (for checking only)"
