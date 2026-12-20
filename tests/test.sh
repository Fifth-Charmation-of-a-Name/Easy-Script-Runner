#!/usr/bin/env bash
# Small test suite. Usage: bash tests/test.sh
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RUN="$here/run"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
cd "$T" || exit 1

export NO_COLOR=1 RUN_NO_ART=1 RUN_CONFIG="$T/none" RUN_COLS=80
pass=0; fail=0

ok()   { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf '  FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; }
have() { command -v "$1" >/dev/null 2>&1; }

# check <name> <expected-exit> <grep-pattern|-> <command...>
check() {
  local name=$1 want=$2 pat=$3 out rc
  shift 3
  out=$("$@" 2>&1); rc=$?
  if [ "$rc" -ne "$want" ]; then bad "$name (exit $rc, wanted $want)" "$out"
  elif [ "$pat" != "-" ] && ! grep -qE -- "$pat" <<<"$out"; then bad "$name (missing: $pat)" "$out"
  else ok "$name"; fi
}

echo "basics"
check "--help"            0 "Usage"             "$RUN" --help
check "--version"         0 "^run [0-9]"        "$RUN" --version
check "--list"            0 "gcc"               "$RUN" --list
check "no arguments"      1 "Usage"             "$RUN"
check "missing file"      1 "not found"         "$RUN" nope.c
check "unknown extension" 1 "don't know how"    "$RUN" /etc/hostname
check "unknown option"    1 "unknown option"    "$RUN" --bogus

echo "interpreted"
printf 'import sys\nprint(sum(map(int, sys.argv[1:])))\n' > add.py
check "python + args"     0 "^11$"              "$RUN" add.py 6 5
printf 'import sys\nsys.exit(3)\n' > fail.py
check "exit code kept"    3 "exited with code 3" "$RUN" fail.py
check "--clean on python" 0 "nothing to clean"  "$RUN" add.py --clean

if have gcc; then
  echo "C"
  printf '#include <stdio.h>\n#ifndef VAL\n#define VAL 1\n#endif\nint main(int c,char**v){printf("%%d %%d\\n",VAL,c-1);return 0;}\n' > p.c
  check "compile + run"        0 "^1 0$"            "$RUN" p.c
  check "binary next to source" 0 "-"               test -x p
  check "overwrite warns"      0 "already exists"   "$RUN" p.c
  check "--no-compile"         0 "compile skipped"  "$RUN" p.c --no-compile
  check "--skip-compile alias" 0 "compile skipped"  "$RUN" p.c --skip-compile
  check "program args"         0 "^1 2$"            "$RUN" p.c --no-compile x y
  check "--flags"              0 "^42 0$"           "$RUN" p.c --flags "-DVAL=42"
  check "-f short form"        0 "^7 0$"            "$RUN" p.c -f "-DVAL=7"
  check "--flags=…"            0 "^9 0$"            "$RUN" p.c --flags=-DVAL=9
  check "--clean"              0 "removed p"        "$RUN" p.c --clean
  check "binary is gone"       1 "-"                test -e p
  check "--no-compile w/o binary" 1 "doesn't exist" "$RUN" p.c --no-compile
  printf 'int main(){ return x; }\n' > bad.c
  check "compile error"        1 "Compilation failed" "$RUN" bad.c
  mkdir "dir with spaces"; cp p.c "dir with spaces/my prog.c"
  check "paths with spaces"    0 "^1 0$"            "$RUN" "dir with spaces/my prog.c"
else
  echo "  skip  C tests (gcc not installed)"
fi

if have g++; then
  echo "C++"
  printf '#include <iostream>\nint main(){ std::cout << "cpp-ok\\n"; }\n' > a.cpp
  check "c++"                 0 "^cpp-ok$"         "$RUN" a.cpp
fi

if have javac && have java; then
  echo "Java"
  printf 'public class Hi { public static void main(String[] a){ System.out.println("java " + a.length); } }\n' > Hi.java
  check "java compile + run"  0 "^java 2$"         "$RUN" Hi.java 1 2
  check "java --no-compile"   0 "^java 0$"         "$RUN" Hi.java --no-compile
  printf 'public class Other { public static void main(String[] a){} }\n' > Wrong.java
  check "class/file mismatch" 1 "public class is 'Other'" "$RUN" Wrong.java
  check "java class beside source" 0 "-"          test -f Hi.class

  echo "Java packages"
  mkdir -p proj/src/com/ex/util
  cat > proj/src/com/ex/util/Util.java <<'EOF'
package com.ex.util;
public class Util { public static int add(int a, int b) { return a + b; } }
EOF
  cat > proj/src/com/ex/App.java <<'EOF'
package com.ex;
import com.ex.util.Util;
public class App {
  static class Inner {}
  public static void main(String[] a) { System.out.println("sum " + Util.add(a.length, 40)); }
}
EOF
  check "package + dependency"    0 "^sum 42$"      "$RUN" proj/src/com/ex/App.java 1 2
  check "App.class beside App.java" 0 "-"           test -f proj/src/com/ex/App.class
  check "dependency beside its source" 0 "-"        test -f proj/src/com/ex/util/Util.class
  check "no stray output elsewhere" 1 "-"           test -e proj/src/App.class
  check "package --no-compile"    0 "^sum 41$"      "$RUN" proj/src/com/ex/App.java --no-compile 1
  check "package --clean"         0 "removed App"   "$RUN" proj/src/com/ex/App.java --clean
  # shellcheck disable=SC2016  # the $ in the file name is literal
  check "inner classes cleaned"   1 "-"             test -e 'proj/src/com/ex/App$Inner.class'
  check "package class is gone"   1 "-"             test -e proj/src/com/ex/App.class
  check "run from another cwd"    0 "^sum 40$"      "$RUN" "$T/proj/src/com/ex/App.java"

  mkdir flat
  printf 'package p.q;\npublic class Flat { public static void main(String[] a){ System.out.println("flat ok"); } }\n' > flat/Flat.java
  check "package/folder mismatch warns" 0 "doesn't match this folder" "$RUN" flat/Flat.java
  check "mismatch still runs"     0 "^flat ok$"     "$RUN" flat/Flat.java --no-compile
  check "mismatch output in p/q/" 0 "-"             test -f flat/p/q/Flat.class

  mkdir multi
  printf 'public class Helper { public static String hi() { return "helper ok"; } }\n' > multi/Helper.java
  printf 'public class Main { public static void main(String[] a){ System.out.println(Helper.hi()); } }\n' > multi/Main.java
  check "multi-file (no package)" 0 "^helper ok$"   "$RUN" multi/Main.java
  check "helper beside main"      0 "-"             test -f multi/Helper.class
else
  echo "  skip  Java tests (JDK not installed)"
fi

echo "config"
printf 'txt | Cat | | | cat {file}\nflags.py = -O\n' > conf
echo hello-from-txt > note.txt
check "custom language"     0 "hello-from-txt"   env RUN_CONFIG="$T/conf" "$RUN" note.txt
check "custom in --list"    0 "\.txt"            env RUN_CONFIG="$T/conf" "$RUN" --list
check "default flags shown" 0 "-O"               env RUN_CONFIG="$T/conf" "$RUN" add.py 1

echo "missing toolchain"
printf 'x | Fake | | | definitely-not-a-real-tool {file}\n' > conf2
echo x > f.x
check "tool not found"      127 "not found"      env RUN_CONFIG="$T/conf2" "$RUN" f.x

echo "output when not a terminal"
out=$("$RUN" add.py 1 2 2>&1)
if grep -q $'\e' <<<"$out"; then bad "no escape codes in pipes"; else ok "no escape codes in pipes"; fi

echo
printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
