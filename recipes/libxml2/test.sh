#!/bin/sh
# libxml2/test.sh — runs on the Solaris 7 VM after pkgadd of SSTxml2.
# Exit 0 = pass; non-zero = fail.

set -e
SST_PREFIX="${SST_PREFIX:-/opt/sst}"
XMLLINT=${SST_PREFIX}/bin/xmllint
LIB=${SST_PREFIX}/lib/libxml2.so

[ -x "$XMLLINT" ] || { echo "FAIL: $XMLLINT not executable"; exit 1; }
[ -f "$LIB"     ] || { echo "FAIL: $LIB not found"; exit 1; }
file "$XMLLINT" | grep -qi sparc \
    || { echo "FAIL: $XMLLINT is not SPARC ELF"; exit 1; }
file "$LIB"     | grep -qi sparc \
    || { echo "FAIL: $LIB is not SPARC ELF"; exit 1; }

$XMLLINT --version 2>&1 | head -1

tmp=/tmp/sst-libxml2-test.$$
trap 'rm -f "$tmp.xml" "$tmp.bad.xml"' EXIT

# Valid XML — xmllint should parse without error.
cat > "$tmp.xml" <<'XML'
<?xml version="1.0"?>
<root>
  <item id="1">first</item>
  <item id="2">second</item>
  <item id="3">third</item>
</root>
XML

$XMLLINT --noout "$tmp.xml" \
    || { echo "FAIL: xmllint rejected valid XML"; exit 1; }

# XPath query: count item nodes.
count=$($XMLLINT --xpath 'count(//item)' "$tmp.xml" 2>/dev/null)
[ "$count" = "3" ] \
    || { echo "FAIL: xpath count returned '$count' (expected 3)"; exit 1; }

# Invalid XML — xmllint should reject with non-zero exit.
cat > "$tmp.bad.xml" <<'XML'
<?xml version="1.0"?>
<root>
  <item>unclosed
</root>
XML

if $XMLLINT --noout "$tmp.bad.xml" 2>/dev/null; then
    echo "FAIL: xmllint accepted invalid XML"
    exit 1
fi

echo "PASS: libxml2 smoke test"
