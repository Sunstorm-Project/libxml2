PKG_CODE="SSTxml2"
# libxml2 is pinned at 2.9.14 (last of the 2.9.x line) to match the
# GTK+2-era pins on libcroco (0.6.13, deprecated) and librsvg
# (2.40.21, last pure-C release — see packages/librsvg/build.sh).
# Per cross-build-userland/packages/*/depend, libxml2 is ONLY
# consumed by libcroco and librsvg; both use the libxml2 2.9 API.
# libxml2 2.12+ dropped several deprecated functions that libcroco
# 0.6.13 still calls, so bumping libxml2 ahead of the graphics
# cluster meson migration would cascade-break those two packages.
#
# Bump to 2.14.x only after the graphics cluster meson migration
# lands AND the new librsvg / libcroco replacements are verified
# to compile against the libxml2 2.12+ API. Until then, the 2018-
# era stack moves as a unit.
VERSION="2.9.14"
URL="https://download.gnome.org/sources/libxml2/2.9/libxml2-${VERSION}.tar.xz"
SHA256="60d74a257d1ccec0475e749cba2f21559e48139efba6ff28224357c7c798dfee"

build_libxml2() {
    banner "Building: libxml2 ${VERSION}"
    local staging_destination="${STAGING}/libxml2"
    local source_directory="${WORK}/libxml2-${VERSION}"
    rm -rf "$staging_destination" "${source_directory}"

    ensure_deps libxml2

    download "${URL}" "${SOURCES}/libxml2-${VERSION}.tar.xz"
    verify_sha256 "${SOURCES}/libxml2-${VERSION}.tar.xz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/libxml2-${VERSION}.tar.xz"

    # The shared cross flags find the staged libraries without a build-host RPATH.
    std_cross_build libxml2 "${source_directory}" "$staging_destination" \
        --disable-static \
        --without-python \
        --without-lzma \
        --with-zlib \
        --with-iconv || return 1

    # Recent releases ship xml2-config.1 even with generated docs off.
    if [ -f "$source_directory/doc/xml2-config.1" ]; then
        install -Dm644 "$source_directory/doc/xml2-config.1" \
            "$staging_destination$PREFIX/share/man/man1/xml2-config.1" || return 1
    fi

    # Stage for downstream (librsvg, libcroco need libxml2)
    cp -rP "${staging_destination}${PREFIX}/lib"/libxml2.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -r  "${staging_destination}${PREFIX}/include"/* "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true
    mkdir -p "${SYSROOT}${PREFIX}/lib/pkgconfig"
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/libxml-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true

    pkg_staging "${PKG_CODE}" "${VERSION}" "${staging_destination}" "${PACKAGES_DIR}/libxml2"
}

# Run only in an isolated qualification sysroot. The new SONAME cannot
# replace libxml2.so.2 until the legacy consumers are rebuilt.
qualify_libxml2_2154() (
    # Solaris libc has pthread stubs. Force the real thread library.
    export ac_cv_search_pthread_create=-lpthread
    VERSION=2.15.4
    URL="https://download.gnome.org/sources/libxml2/2.15/libxml2-${VERSION}.tar.xz"
    SHA256=98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821
    build_libxml2
)
