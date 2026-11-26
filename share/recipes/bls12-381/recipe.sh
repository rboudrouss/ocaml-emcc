# bls12-381: the C stubs, built with dune -x once they know a 32-bit size_t
# (patches/: wasm32).  They are in src/bindings/ up to 6.x (5.0.0 to 6.1.0,
# blst built by src/build_blst.sh), in src/lib_bls12_381/ in the releases
# from the Octez repository (18.0 on).  opam may pick 6.1.0 for
# bls12-381-signature (20.1 needs js_of_ocaml and zarith < 1.14), and
# bls12-381-hash needs < 6.1.0.

SOURCE=opam:bls12-381

build() {
  if [ -f src/lib_bls12_381/blst_bindings_stubs.c ]; then
    apply_patches "$BASE_RECIPE_DIR/patches/octez"
  else
    apply_patches "$BASE_RECIPE_DIR/patches/5.x-6.x"
  fi
  dune_stubs bls12-381
}
