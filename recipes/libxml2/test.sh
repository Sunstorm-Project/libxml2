#!/usr/xpg4/bin/sh
# Exercise the installed package without loader overrides.
set -eu
LD_LIBRARY_PATH=
LD_PRELOAD=
unset LD_LIBRARY_PATH LD_PRELOAD
prefix=${SST_PREFIX:-/opt/sst}
xml="$prefix/bin/xmllint"
catalog="$prefix/bin/xmlcatalog"
# Check links with test and inspect the actual files. Solaris file may
# describe the symbolic link instead of its ELF target.
for name in libxml2.so libxml2.so.2 libxml2.so.16; do
    test -f "$prefix/lib/$name"
done
for f in "$xml" "$catalog" "$prefix/lib/libxml2.so.2.9.14" "$prefix/lib/libxml2.so.16.1.4"; do
    test -f "$f"
    file "$f" | /usr/xpg4/bin/grep -i sparc >/dev/null
done
version=$("$xml" --version 2>&1)
case "$version" in *"version 21504"*) ;; *) exit 1 ;; esac
test "$("$prefix/bin/xml2-config" --version)" = 2.15.4
ldd "$xml" | /usr/xpg4/bin/grep 'libxml2\.so\.16[[:space:]]' >/dev/null
tmp=/tmp/sst-libxml2-test.$$
umask 077
mkdir "$tmp"
trap 'rm -f "$tmp/doc.xml" "$tmp/catalog.xml"; rmdir "$tmp"' 0
cat > "$tmp/doc.xml" <<'XML'
<?xml version="1.0"?>
<root><item>first</item><item>second</item><item>third</item></root>
XML
"$xml" --noout "$tmp/doc.xml"
"$xml" --format - < "$tmp/doc.xml" >/dev/null
test "$("$xml" --xpath 'count(//item)' "$tmp/doc.xml")" = 3
# Reject parser crashes and loader errors as well as false success.
echo '<bad>' | "$xml" --noout - 2>/dev/null && exit 1 || test $? = 4
value=$(printf '<?xml version="1.0" encoding="ISO-8859-1"?><text>caf\351</text>' | "$xml" --xpath 'string(/text)' -)
test "$value" = "$(printf 'caf\303\251')"
cat > "$tmp/catalog.xml" <<XML
<catalog xmlns="urn:oasis:names:tc:entity:xmlns:xml:catalog">
  <system systemId="urn:sst:xmltest" uri="file://$tmp/doc.xml"/>
</catalog>
XML
test "$("$catalog" "$tmp/catalog.xml" urn:sst:xmltest)" = "file://$tmp/doc.xml"
echo "PASS: libxml2 2.15.4, XML, XPath, encoding and catalog"
