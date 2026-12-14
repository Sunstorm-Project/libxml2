# libxml2 2.9.14 testing

The SVR4 package installed with pkgadd on Solaris 7 SPARC in QEMU and passed pkgchk. Parsed an XML file and verified the value returned by an XPath query.

## Qualifying 2.15.4 with the ABI 2 runtime

SSTxml2 owns both shared library versions. Only 2.15.4 supplies the linker name, development files and command-line programs. The ABI 2 library is built from the separately verified 2.9.14 archive for existing programs. Those programs retain the limitations of the older parser.

Use a clean cross sysroot populated from staged dependencies. A leftover libiconv.la can embed build paths into both shared libraries. Verify that xmllint, xmlcatalog and the two libraries search /opt/sst/lib and that xml2-config --libs has no build path. Compare the versioned dynamic exports of libxml2.so.2 with the previous release. Build libcroco and librsvg as a pair for the new ABI. The C librsvg 2.40.21 source needs an explicit libxml/parser.h include for xmlParserCtxtPtr with current headers.

Start with a Solaris 7 SPARC installation of the prior SSTxml2, SSTcroco and SSTrsvg. Render an SVG using a CSS class and record the pixel values. Upgrade just SSTxml2, run pkgchk and recipes/libxml2/test.sh, then repeat the render using the unchanged application. Check that ldd resolves libxml2.so.2 for the original application and libxml2.so.16 for xmllint. Run a newly built client against the rebuilt graphics pair, checking that only ABI 16 loads. Avoid mixing XML ABIs in one process.

Roll the graphics clients back before restoring SSTxml2 2.9.14. Repeat the original rendering test and check the linker name and development headers after each transition.
