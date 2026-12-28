#!/bin/sh
# run.sh NAME [debug]: build the test tests/NAME, optimized unless told otherwise, and run it. NAME is core, oracle, resolver, scripted or timed.
# This happens in a copy of this folder below $TMPDIR, which is removed afterwards. Run `gritpack sync` first.
set -eu
top=$(cd "$(dirname "$0")/.." && pwd -P); name=${1:?which test? core, oracle, resolver, scripted or timed}; mode=--release
[ "${2:-}" != debug ] || mode=
[ -f "$top/tests/$name/src/Main.ob" ] || { echo "there is no tests/$name/src/Main.ob" >&2; exit 2; }
copy=$(mktemp -d); trap 'rm -rf "$copy"' EXIT
(cd "$top" && tar cf - --exclude ./.git --exclude ./build .) | (cd "$copy" && tar xf -)
cd "$copy"; gritpack sync >/dev/null
heap=; libc=
case $name in
core|oracle) heap="--heap none";;   # DNS.Message needs none
scripted|timed)
  # No socket and no random source of the system: what tests/NAME/stdlib and tests/NAME/crypto hold takes the place of the same files of the
  # standard library and of @oberon/crypto. An installed package must stay as it is, so copies of the two become members of this workspace.
  mkdir replaced
  for package in stdlib crypto; do
    [ -d "packages/@oberon/$package" ] || continue
    cp -R "packages/@oberon/$package" "replaced/$package"
    printf '\n[[members]]\npath = "replaced/%s"\nadapter = "native"\nrole = "publishable"\n' "$package" >> gritpack-workspace.toml
  done
  chmod -R u+w replaced; gritpack sync >/dev/null
  for file in $(cd "tests/$name" && find stdlib crypto -name '*.ob' 2>/dev/null); do
    found=$(find . \( -path './packages' -o -path './tests' \) -prune -o -path "*/src/${file#*/}" -print)
    [ -f "$found" ] || { echo "cannot find $file" >&2; exit 2; }
    cp "tests/$name/$file" "$found"
  done;;
esac
case $name in
timed)
  # The library takes its time from the clock of the test, and waits by moving it on. The test counts the events that it opens.
  sed -e 's/Time\.Now(clock, now)/TCP.Now(now)/' -e 's/N\.FromHost(E\.Wait(events\.handle, millis, key, flags))/TCP.Wait(millis)/' \
    -e 's/E\.Create(events\.handle)/TCP.OpenEvents()/' -e 's/E\.Close(events\.handle)/TCP.CloseEvents()/' src/DNS/Internal/Exchange.ob > new
  cp new src/DNS/Internal/Exchange.ob; [ "$(grep -c 'TCP\.Now(now)' new)" = 3 ]; grep -q 'TCP\.Wait(millis)' new
  if grep -rn 'Time\.Now(\|E\.Wait(\|E\.Create(\|E\.Close(' src; then echo "the library asks for the time or uses events in another place" >&2; exit 2; fi;;
scripted)
  # The library reads the files of the current folder and not those in /etc, and a file with the name broken fails at its end.
  for file in src/DNS/Hosts.ob src/DNS/System.ob; do sed 's,"/etc/,",' "$file" > new; cp new "$file"; done
  sed 's/block, 0, LEN(block), n);/& IF (path = "broken") \& (code = IO.End) THEN code := IO.Failed END;/' src/DNS/Hosts.ob > new; cp new src/DNS/Hosts.ob
  grep -q 'path = "broken"' src/DNS/Hosts.ob
  # Every step of every loop of DNS.Message is counted, for tests/scripted/src/Ladder.ob. The library itself has no such counter.
  sed -E -e 's/^\(\* ---- Names ---- \*\)$/VAR steps*: INTEGER;/' -e 's/((WHILE|FOR) [^;]* DO)/\1 INC(steps);/g' src/DNS/Message.ob > new; cp new src/DNS/Message.ob
  grep -q 'VAR steps' src/DNS/Message.ob; grep -q 'DO INC(steps);' src/DNS/Message.ob;;
esac
[ "$(uname -s)" != Linux ] || libc="--crt -l c"   # the random numbers come from there
oberon build --member "tests/$name" $mode $heap $libc -o program >/dev/null
mkdir run; cd run; ../program
