# The OCaml bytecode runtime (libcamlrun.a) and the C parts of the otherlibs
# (unix, str, runtime_events), compiled with emscripten from the sources of
# the switch's compiler.  Whatever the switch version, the host compiler keeps
# producing the bytecode; only the C runtime is rebuilt here.
#
# Version specifics:
#   all    patches/all (debug events from memory for caml_startup_code:
#          standalone .wasm; wasm32: a minor heap of 8M words by default,
#          32 MB; OCAMLRUNPARAM read without sscanf, whose floating-point
#          scanning is a fifth of a small program; no ocamldebug socket,
#          which links emscripten's socket layer); patches/headers, on
#          the installed headers
#          only (wasm64: caml_ba_alloc_dims dimensions converted to intnat)
#   4.x    patches/4.x (Tag_val signed index; wasm32: literals beyond 31
#          bits wrapped while DATA is read)
#   4.08   patches/4.08 (caml_debug_info defined twice)
#   >=4.14 runtime/sak is a build-time host tool, it must be built with the
#          host C compiler (emconfigure would turn it into a .wasm that make
#          then fails to execute)
#   5.x    patches/5.x (wasm32: literals beyond 31 bits wrapped while DATA
#          is read); no POSIX signals (no sigaltstack in emscripten)
#   5.0    patches/5.0 (commit memory with mprotect, no mmap(MAP_FIXED); no
#          pthread_getaffinity_np, configure only compiles its test); stub
#          archives without the "byt" suffix
#   >=5.1  patches/5.1+ (the same, with mprotect as on Cygwin); >=5.2
#          patches/5.2+, 5.1 patches/5.1 (the memory of the heaps from
#          malloc, not cleared as emscripten's mmap does; 5.1's
#          caml_plat_mem_map takes an alignment)
#   5.0-5.2, >=5.3  patches/5.0-5.2, patches/5.3+ (the minor heaps of
#          the domains are allocated at startup: a single domain before 5.3,
#          the number the program's link chooses since, 1 without threads)
#   >=5.1  with zstd when the host compiler has it: it compresses the
#          marshalled data of Marshal.Compression and the .cmi/.cmt files,
#          which the runtime must then read (ocamlc.byte, merlin...)

SOURCE=ocaml

# (the compiler of the switch compresses: -lzstd in compression_c_libraries,
# or before 5.3, which has no such variable, in bytecomp_c_libraries)
if ocaml_version_ge 5 1 && "$HOST_BIN/ocamlc" -config | grep -Eq '^(compression|bytecomp)_c_libraries:.*-lzstd'; then
  DEPENDS=zstd
fi

host_cc() { command -v cc || command -v gcc || command -v clang; }

build() {
  # The build dir kept by opam has been built for the host: start clean.
  if [ -f Makefile.config ] || [ -f Makefile.build_config ]; then
    make distclean >/dev/null 2>&1 || true
  fi

  apply_patches "$BASE_RECIPE_DIR/patches/all"
  apply_patches "$BASE_RECIPE_DIR/patches/$OCAML_MAJOR.x"
  if ocaml_version_ge 5 1; then apply_patches "$BASE_RECIPE_DIR/patches/5.1+"; fi
  if ocaml_version_ge 5 2; then apply_patches "$BASE_RECIPE_DIR/patches/5.2+"; fi
  if ocaml_version_ge 5 3; then apply_patches "$BASE_RECIPE_DIR/patches/5.3+"
  elif [ "$OCAML_MAJOR" -ge 5 ]; then apply_patches "$BASE_RECIPE_DIR/patches/5.0-5.2"; fi
  apply_patches "$BASE_RECIPE_DIR/patches/$OCAML_MAJOR.$OCAML_MINOR"

  # OCaml 5 sets up an alternate signal stack per domain when POSIX signals
  # are available; emscripten has no sigaltstack ("Failed to allocate signal
  # stack for domain 0").  Signals are never delivered asynchronously there
  # anyway: take the non-POSIX (Windows-like) code path.
  local cache_vars=()
  [ "$OCAML_MAJOR" -ge 5 ] && cache_vars+=(ac_cv_func_sigaction=no)
  # zstd, found through the sysroot's libzstd.pc (emconfigure replaces
  # PKG_CONFIG_LIBDIR); without it, configure would only warn
  local zstd=()
  [ "$DEPENDS" = zstd ] && zstd=(--with-zstd)

  # Target flags (-m64, longjmp flavour...) go in CC as well: some versions
  # (4.08 to 4.11) compile the otherlibs without the configure-time CFLAGS.
  log "configure (emconfigure)"
  EM_PKG_CONFIG_PATH="$SYSROOT/lib/pkgconfig" emconfigure ./configure \
    --disable-native-compiler --disable-ocamltest --disable-ocamldoc \
    --disable-debugger --disable-systhreads "${zstd[@]}" \
    CC="$EMCC $TARGET_FLAGS" CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS" "${cache_vars[@]}" > configure.log 2>&1 || { tail -30 configure.log; die "configure failed"; }

  # wasm loads doubles and 64-bit ints at any alignment, like i686, the only
  # 32-bit target configure exempts.  With ARCH_ALIGN_DOUBLE every float field
  # access is a copy, and stubs with views on float arrays refuse to build
  # (gsl: "double-word alignment for doubles is not supported").
  if [ "$TARGET" = wasm32 ]; then
    sed -i -e 's|^#define ARCH_ALIGN_DOUBLE 1|/* #undef ARCH_ALIGN_DOUBLE */|' \
           -e 's|^#define ARCH_ALIGN_INT64 1|/* #undef ARCH_ALIGN_INT64 */|' runtime/caml/m.h
  fi

  local cc; cc=$(host_cc)
  # sak (OCaml >= 4.14): build it for the host.  SAK_CC/SAK_LINK exist in
  # every version that has sak; pre-building it as well keeps make from
  # retrying with emcc through the dependency chain.
  local sak_vars=()
  if [ -f runtime/sak.c ]; then
    log "sak: host build with $cc"
    "$cc" -c -Iruntime -o runtime/sak.o runtime/sak.c
    "$cc" -o runtime/sak runtime/sak.o
    touch runtime/sak.o runtime/sak
    sak_vars=(SAK_CC="$cc" SAK_CFLAGS="-Iruntime" "SAK_LINK=$cc -o \$(1) \$(2)")
  fi

  # via sh: opam installs share/ without the executable bit
  local mk="sh $OCAML_EMCC_SHARE/tools/ocamlmklib"
  export OCAML_EMCC_HOST_BIN=$HOST_BIN

  # The runtime: runtime/Makefile in 4.x, the root Makefile in 5.x.
  log "make libcamlrun.a"
  if [ "$OCAML_MAJOR" -lt 5 ]; then
    make -C runtime -j"$NPROC" "${sak_vars[@]}" libcamlrun.a > make.log 2>&1
  else
    make -j"$NPROC" "${sak_vars[@]}" runtime/libcamlrun.a > make.log 2>&1
  fi || { tail -30 make.log; die "runtime build failed"; }
  install_lib runtime/libcamlrun.a
  provides ocaml camlrun
  if [ "$DEPENDS" = zstd ]; then link_flags camlrun -lzstd; else rm -f "$SYSROOT/meta/camlrun.link"; fi

  # C stubs of the otherlibs.  Their archive is built by ocamlmklib, which
  # needs a working ocamlrun: substitute our emar-based replacement
  # (MKLIB_CMD in 4.x, MKLIB in 5.x).  Bytecode stub archives got a "byt"
  # suffix in 5.1.
  local sfx=; ocaml_version_ge 5 1 && sfx=byt
  local dir clib
  # systhreads (configured out: make world would build its bytecode, the
  # host's is used) builds as well.  Compiled with -pthread like everything
  # else: Thread.create starts a thread in a program linked with --threads,
  # and fails in the others, where emscripten's pthread functions are
  # single-threaded stubs (Mutex, Condition and Thread.self work).
  for dir in unix str runtime_events systhreads; do
    [ -d "otherlibs/$dir" ] || continue
    case $dir in
      unix) clib=unix$sfx ;; str) clib=camlstr$sfx ;;
      runtime_events) clib=camlruntime_events$sfx ;; systhreads) clib=threads ;;
    esac
    log "make otherlibs/$dir (lib$clib.a)"
    make -C "otherlibs/$dir" -j"$NPROC" MKLIB="$mk" MKLIB_CMD="$mk" "lib$clib.a" >> make.log 2>&1 \
      || { tail -30 make.log; die "otherlibs/$dir failed"; }
    install_lib "otherlibs/$dir/lib$clib.a"
    provides ocaml "$clib"
  done

  # wasm headers: these, not the host's, must be seen by stub code.  For
  # stubs only (the runtime is built): patches/headers.
  apply_patches "$BASE_RECIPE_DIR/patches/headers"
  rm -rf "$OCAML_INC/caml"; mkdir -p "$OCAML_INC/caml"
  cp runtime/caml/*.h "$OCAML_INC/caml/"
  cp runtime/caml/*.tbl "$OCAML_INC/caml/" 2>/dev/null || true
  # Headers installed by otherlibs (unixsupport.h, socketaddr.h...).
  for h in otherlibs/unix/unixsupport.h otherlibs/unix/socketaddr.h; do
    [ -f "$h" ] && cp "$h" "$OCAML_INC/caml/"
  done
  # and the other headers the host installs (threads.h, which ctypes stubs
  # include...): not generated, so the host's are the same
  for h in "$("$HOST_BIN/ocamlc" -where)"/caml/*.h; do
    [ -f "$OCAML_INC/caml/${h##*/}" ] || cp "$h" "$OCAML_INC/caml/"
  done

  write_toolchain
}
