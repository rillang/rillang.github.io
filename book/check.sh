#!/bin/sh
# Checks every example of the book, Rill by Example and the website:
#   - runs it and compares the output with the expected file next to it
#   - rill fmt --check and rill lsp --check on every source
#   - the code blocks copied into pages are up to date (sync.sh --check)
#   - every flag in `rill help test` and `rill help bench` appears in the book
#
# File conventions (as in tests/, AGENTS.md):
#   name.rl       + name.out        run, exit 0, stdout
#   name.test.rl  + name.test.out   rill test, stdout (failing tests are allowed: they are examples)
#   name.test.rl  + name.test.args  extra words for its rill test call (e.g. -v)
#   name.panic.rl + name.err        run, exit 101, stderr
#   name.fail.rl  + name.err        run, exit 1, stderr
#   name.err.rl   + name.err        build, exit 1, stderr (a compile error)
#   lib/*.rl                        modules imported by examples; their test blocks must pass
#   name.err.rl   + name.json       also build --json, stderr (site/examples only)
#
# The website's examples run from a copy under their plain name (shapes.rl, not
# site/examples/shapes.err.rl), so the output on the landing page reads as a session.
#
# Every comparison runs as its own background job with its own scratch directory, in
# batches of $JOBS (default: the core count), so jobs never share a binary or an output
# file. Each job prints one line (ok/FAIL + name) when its batch finishes, with the diff
# of a failure under it; the failed names are listed again at the end.
#
# Usage: sh book/check.sh [FILTER]   (RILL=... for another compiler, default ../rill/out/rill)
#        UPDATE=1 sh book/check.sh   rewrite the expected files (review the diff!)
#        JOBS=4 sh book/check.sh     run at most 4 jobs at once
#
# FILTER is a substring of the example's path: only matching examples run, UPDATE=1
# rewrites only their expected files, and fmt/lsp check only their sources; the sync
# and flag checks are skipped. A filter that matches no example fails, so a typo
# cannot pass silently.
#
# UPDATE=1 records only successful runs, so a broken example cannot rewrite its expected
# file with garbage and go green on the next run: a run example must build and exit as
# expected, a compile-error example must fail to build as expected, and a test example
# must compile (failing tests are allowed — their output is the example). Anything else
# fails loudly and records nothing.
cd "$(dirname "$0")/.." || exit 1
export RILL_AGENT=0 # expected files hold the human output, also when an agent runs this
filter=${1:-}
RILL=${RILL:-../rill/out/rill} # the compiler: a checkout of rillang/rill next to this one
case "$RILL" in */*) RILL="$(cd "$(dirname "$RILL")" && pwd)/$(basename "$RILL")" ;; esac
tmp=$(mktemp -d)
pass=0
fail=0
failed="$tmp/failed"
: > "$failed"
dirs="book/examples book/by-example/examples site/examples"
jobs=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
[ "$jobs" -ge 1 ] 2>/dev/null || jobs=1
launched=0   # jobs started
collected=0  # jobs reported
running=0    # jobs in the open batch

ok() {
  pass=$((pass + 1))
}

# bad NAME — a check that ran in this shell failed; its details come on stdin.
bad() {
  fail=$((fail + 1))
  echo "$1" >> "$failed"
  echo "FAIL $1"
  sed 's/^/  /'
}

# faildetails — the indented failure details (stderr if any, else stdout) in $jd/details.
# Called from job, which sets jd.
faildetails() {
  if [ -s "$jd/err" ]; then
    sed 's/^/  | /' "$jd/err" | head -10 > "$jd/details"
  else
    sed 's/^/  | /' "$jd/out" | head -10 > "$jd/details"
  fi
}

# job DIR FILE KIND WANT STREAM EXPECTED — one comparison in its own scratch directory.
# KIND: run | test | build | build-json | libtest. Writes DIR/verdict ("ok FILE" or
# "fail FILE (reason)") and DIR/details (the indented diff or stderr of a failure).
# EXPECTED empty means the exit code alone is the check (lib test blocks).
job() {
  jd=$1; f=$2; kind=$3; want=$4; stream=$5; expected=$6
  built=1
  src=$f
  where=.
  case "$f" in
    site/examples/*)
      # run under the plain name, as the landing page shows the session
      name=$(basename "$f" .rl)
      mkdir -p "$jd/site"
      cp "$f" "$jd/site/${name%.*}.rl"
      src="${name%.*}.rl"
      where="$jd/site"
      ;;
  esac
  case "$kind" in
    run)
      (cd "$where" && "$RILL" build "$src" -o "$jd/bin") >"$jd/out" 2>"$jd/err"
      code=$?
      if [ "$code" -eq 0 ]; then
        "$jd/bin" >"$jd/out" 2>"$jd/err"
        code=$?
      else
        built=0
      fi
      ;;
    test)
      # Under UPDATE=1 a test example must compile before its output may be recorded:
      # rill test exits 1 for a build failure exactly as for failing tests, and a build
      # failure report must never become the expected output.
      if [ -n "$UPDATE" ] && ! (cd "$where" && "$RILL" check "$src") >"$jd/check" 2>&1; then
        echo "fail $f (does not compile; UPDATE=1 did not record)" > "$jd/verdict"
        sed 's/^/  | /' "$jd/check" | head -10 > "$jd/details"
        return
      fi
      extra=
      args=${f%.rl}.args
      [ -f "$args" ] && extra=$(cat "$args")
      (cd "$where" && RILL_TEST_NOTIME=1 "$RILL" test --count 1 $extra "$src") >"$jd/out" 2>"$jd/err"
      code=$?
      ;;
    build) (cd "$where" && "$RILL" build -o "$jd/bin" "$src") >"$jd/out" 2>"$jd/err"
      code=$?
      ;;
    build-json) (cd "$where" && "$RILL" build --json -o "$jd/bin" "$src") >"$jd/out" 2>"$jd/err"
      code=$?
      ;;
    libtest) "$RILL" test "$src" >"$jd/out" 2>"$jd/err"
      code=$?
      ;;
  esac
  # Under UPDATE=1 only a successful run rewrites its expected file (see the header);
  # every refusal below fails loudly and records nothing.
  if [ -n "$UPDATE" ] && [ -n "$expected" ]; then
    record=0
    case "$kind" in
      run) [ "$built" = 1 ] && [ "$code" = "$want" ] && record=1 ;;
      build|build-json) [ "$code" = "$want" ] && record=1 ;;
      test) [ "$code" -le 1 ] && ! grep -q 'build failed' "$jd/out" && record=1 ;;
    esac
    if [ "$record" = 1 ]; then
      cp "$jd/$stream" "$expected"
    fi
  fi
  if [ "$kind" = run ] && [ "$built" = 0 ]; then
    msg="fail $f (build failed)"
    [ -n "$UPDATE" ] && [ -n "$expected" ] && msg="$msg; UPDATE=1 did not record"
    echo "$msg" > "$jd/verdict"
    faildetails
  elif [ "$want" != any ] && [ "$code" != "$want" ]; then
    msg="fail $f (exit $code, want $want)"
    [ -n "$UPDATE" ] && [ -n "$expected" ] && msg="$msg; UPDATE=1 did not record"
    echo "$msg" > "$jd/verdict"
    faildetails
  elif [ "$kind" = test ] && [ "$code" -gt 1 ]; then
    msg="fail $f (rill test exit $code)"
    [ -n "$UPDATE" ] && [ -n "$expected" ] && msg="$msg; UPDATE=1 did not record"
    echo "$msg" > "$jd/verdict"
    faildetails
  elif [ -z "$expected" ]; then
    echo "ok $f" > "$jd/verdict"
    : > "$jd/details"
  elif [ ! -f "$expected" ]; then
    echo "fail $f (missing $expected)" > "$jd/verdict"
    : > "$jd/details"
  elif diff -u "$expected" "$jd/$stream" > "$jd/diff"; then
    echo "ok $f" > "$jd/verdict"
    : > "$jd/details"
  else
    echo "fail $f" > "$jd/verdict"
    sed 's/^/  /' "$jd/diff" | head -20 > "$jd/details"
  fi
}

# launch FILE KIND WANT STREAM EXPECTED — start one job; report the batch when full.
launch() {
  launched=$((launched + 1))
  jd="$tmp/j$launched"
  mkdir -p "$jd"
  ( job "$jd" "$@" >"$jd/console" 2>&1 ) &
  running=$((running + 1))
  if [ "$running" -ge "$jobs" ]; then
    wait
    collect
    running=0
  fi
}

# collect — report every finished job since the last collect, in launch order.
collect() {
  while [ "$collected" -lt "$launched" ]; do
    collected=$((collected + 1))
    jd="$tmp/j$collected"
    if [ ! -f "$jd/verdict" ]; then
      echo "fail job $collected (crashed, see $jd/console)" > "$jd/verdict"
      : > "$jd/details"
    fi
    v=$(cat "$jd/verdict")
    case "$v" in
      ok\ *)
        ok
        echo "ok ${v#ok }"
        ;;
      fail\ *)
        fail=$((fail + 1))
        echo "${v#fail }" >> "$failed"
        echo "FAIL ${v#fail }"
        cat "$jd/details"
        [ -s "$jd/console" ] && sed 's/^/  ! /' "$jd/console"
        ;;
    esac
  done
}

for d in $dirs; do
  for f in "$d"/*.rl; do
    [ -e "$f" ] || continue
    case "$f" in *"$filter"*) ;; *) continue ;; esac
    base="${f%.rl}"
    case "$f" in
      *.test.rl) launch "$f" test any out "$base.out" ;;
      *.panic.rl) launch "$f" run 101 err "$base.err" ;;
      *.fail.rl) launch "$f" run 1 err "$base.err" ;;
      *.err.rl)
        launch "$f" build 1 err "${f%.err.rl}.err"
        if [ -f "${f%.err.rl}.json" ]; then
          launch "$f" build-json 1 err "${f%.err.rl}.json"
        fi
        ;;
      *) launch "$f" run 0 out "$base.out" ;;
    esac
  done
  for f in "$d"/lib/*.rl; do
    [ -e "$f" ] || continue
    case "$f" in *"$filter"*) ;; *) continue ;; esac
    grep -q '^test "' "$f" || continue
    launch "$f" libtest 0 out ""
  done
done
if [ -n "$filter" ] && [ "$launched" -eq 0 ]; then
  echo "check.sh: no example matches '$filter'"
  rm -rf "$tmp"
  exit 1
fi
wait
collect

srcs=$(ls book/examples/*.rl book/examples/lib/*.rl book/by-example/examples/*.rl \
  book/by-example/examples/lib/*.rl site/examples/*.rl 2>/dev/null)
if [ -n "$filter" ]; then
  srcs=$(echo "$srcs" | grep -F -- "$filter")
fi
if [ -n "$srcs" ]; then
  if "$RILL" fmt --check $srcs >"$tmp/out" 2>&1; then ok; else
    bad "formatting (run rill fmt on these):" < "$tmp/out"
  fi
  if "$RILL" lsp --check $(echo "$srcs" | grep -v '\.err\.rl$') >"$tmp/out" 2>&1; then ok; else
    bad "language server diagnostics:" < "$tmp/out"
  fi
fi
if [ -n "$filter" ]; then :; elif sh book/sync.sh --check >"$tmp/out" 2>&1; then ok; else
  bad "pages out of date (run sh book/sync.sh):" < "$tmp/out"
fi

# Drift: a flag of `rill help <cmd>` the book does not mention. The help is the source.
# The flag must match as a whole word: --update-max does not document --update.
if [ -z "$filter" ]; then
  for cmd in test bench; do
    flags=$("$RILL" help $cmd 2>/dev/null | grep -oE -- '--[a-z][a-z0-9-]*' | sort -u)
    [ -n "$flags" ] || bad "book: rill help $cmd failed or lists no flags" < /dev/null
    for flag in $flags; do
      if grep -qE -- "$flag([^a-z0-9-]|\$)" book/*.md; then ok; else bad "book: rill $cmd $flag not documented" < /dev/null; fi
    done
  done
fi

if [ "$fail" -gt 0 ]; then
  echo
  echo "FAILED ($fail):"
  sed 's/^/  /' "$failed"
fi
echo "$pass passed, $fail failed"
rm -rf "$tmp"
[ "$fail" -eq 0 ]
