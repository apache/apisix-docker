#!/usr/bin/env bash

set -e

install_brotli () {
    # UBI 8 keeps the shared libraries in `brotli`; UBI 9 splits them into
    # `libbrotli`, which `brotli` pulls in. Asking for `brotli` covers both.
    yum install -y brotli
    link_brotli_sonames
    verify_brotli
    yum clean all -y
}

# brotli-ffi calls ffi.load("brotlienc"), which resolves the unversioned
# soname. Distros ship that symlink in brotli-devel, so create it here
# instead of pulling build headers into the runtime image.
link_brotli_sonames () {
    local lib so dir
    for lib in brotlicommon brotlidec brotlienc; do
        so=$(ldconfig -p | awk -v n="lib${lib}.so.1" '$1 == n { print $NF; exit }')
        if [ -z "${so}" ]; then
            echo "lib${lib}.so.1 not found after install" >&2
            exit 1
        fi
        dir=$(dirname "${so}")
        ln -sf "lib${lib}.so.1" "${dir}/lib${lib}.so"
    done
    ldconfig
}

# The soname check above passes on a pre-existing brotli, so prove the
# package we just asked for is really here and working.
verify_brotli () {
    printf 'brotli round trip\n' > /tmp/brotli-check
    if [ "$(brotli --stdout /tmp/brotli-check | brotli --decompress --stdout)" \
         != "brotli round trip" ]; then
        echo "brotli round trip failed" >&2
        exit 1
    fi
    rm -f /tmp/brotli-check
}

install_brotli
