#!/usr/xpg4/bin/sh
# Run against the isolated installation in the Solaris guest.
set -eu
LD_PRELOAD=; export LD_PRELOAD
prefix=${1:?supply staged prefix}
LD_LIBRARY_PATH="$prefix/lib:/opt/sst/lib"
export LD_LIBRARY_PATH
xml="$prefix/bin/xmllint"
version=$("$xml" --version 2>&1)
case "$version" in *"version 21504"*) ;; *) exit 1 ;; esac
echo '<ok/>' | "$xml" --format - >/dev/null
# Check the parser exit code so a crash cannot pass the negative test.
echo '<bad>' | "$xml" --noout - && exit 1 || test $? = 4
