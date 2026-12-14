PKG_CODE="SSTxml2"
VERSION="2.15.4"
URL="https://download.gnome.org/sources/libxml2/2.15/libxml2-${VERSION}.tar.xz"
SHA256="98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821"

build_libxml2() (
    banner "Building: libxml2 ${VERSION} and ABI 2 compatibility runtime"
    local stage="${STAGING}/libxml2" compat="${WORK}/libxml2-compat"
    local old=2.9.14
    local old_sha=60d74a257d1ccec0475e749cba2f21559e48139efba6ff28224357c7c798dfee
    local old_url="https://download.gnome.org/sources/libxml2/2.9/libxml2-${old}.tar.xz"
    local ver dest archive lib dynamic
    rm -rf "$stage" "$compat" || return 1
    ensure_deps libxml2 || return 1

    # Solaris 7 libc exports pthread stubs. Link the real library even
    # when configure can resolve pthread_create with no extra libraries.
    export ac_cv_search_pthread_create=-lpthread
    # The common link flags already search the sysroot. Do not embed
    # pkg-config's build-only -L path in the installed xml2-config.
    export Z_LIBS=-lz
    for ver in "$old" "$VERSION"; do
        archive="${SOURCES}/libxml2-${ver}.tar.xz"
        if [ "$ver" = "$old" ]; then
            dest=$compat
            download "$old_url" "$archive" || return 1
            verify_sha256 "$archive" "$old_sha" || return 1
        else
            dest=$stage
            download "$URL" "$archive" || return 1
            verify_sha256 "$archive" "$SHA256" || return 1
        fi
        cd "$WORK" || return 1
        rm -rf "libxml2-$ver" || return 1
        tar xf "$archive" || return 1
        if [ "$ver" = "$VERSION" ]; then
            # Keep the 2.9 pkg-config contract. pkgconf rewrites Solaris
            # -R paths to the host sysroot. common.sh sets the target RPATH.
            sed -i 's/^Libs: @XML_LIBDIR@ /Libs: -L${libdir} /' \
                "libxml2-$ver/libxml-2.0.pc.in" || return 1
        fi
        std_cross_build libxml2 "$WORK/libxml2-$ver" "$dest" \
            --disable-static --without-python --without-lzma \
            --with-zlib --with-iconv || return 1
    done

    # Keep the old versioned library and its SONAME link for existing
    # consumers. Only ABI 16 provides tools, headers and the linker name.
    lib="$stage$PREFIX/lib"
    cp -P "$compat$PREFIX/lib/libxml2.so.2" "$compat$PREFIX/lib/libxml2.so.$old" "$lib/" || return 1
    install -Dm644 "$WORK/libxml2-$VERSION/doc/xml2-config.1" \
        "$stage$PREFIX/share/man/man1/xml2-config.1" || return 1
    for ver in 2 16; do
        dynamic=$("${TARGET}-readelf" -d "$lib/libxml2.so.$ver") || return 1
        [[ $dynamic == *"(SONAME)"*"[libxml2.so.$ver]"* ]] || return 1
        [[ $dynamic == *"(NEEDED)"*"[libpthread.so.1]"* ]] || return 1
        # Stale libiconv.la files in a reused sysroot can make libtool
        # add the host path to DT_RPATH even when LDFLAGS is correct.
        if [[ $dynamic == *"$SYSROOT"* ]]; then
            log "Host path in libxml2.so.$ver. Use clean staged dependencies."
            return 1
        fi
    done
    local flags
    flags=$(sh "$stage$PREFIX/bin/xml2-config" --libs) || return 1
    [[ $flags != *"$SYSROOT"* ]] || return 1
    test "$lib/libxml2.so" -ef "$lib/libxml2.so.16" || return 1

    mkdir -p "$SYSROOT$PREFIX/lib/pkgconfig" "$SYSROOT$PREFIX/include" || return 1
    cp -P "$lib"/libxml2.so* "$SYSROOT$PREFIX/lib/" || return 1
    cp -r "$stage$PREFIX/include/libxml2" "$SYSROOT$PREFIX/include/" || return 1
    cp "$lib/pkgconfig/libxml-2.0.pc" "$SYSROOT$PREFIX/lib/pkgconfig/" || return 1
    pkg_staging "$PKG_CODE" "$VERSION" "$stage" "$PACKAGES_DIR/libxml2"
)
