# Bytecode compiled to wasm by the program that loads it (tests/dynarbwasm):
# Emcc_dynlink with --arbitrary-bytecode compiled, experimental (OCaml 5,
# wasm32).  ocaml-emcc.dynlink comes from the build of this repository.
OCAML_EMCC ?= ocaml-emcc
OE_LIB ?= $(abspath ../../_build/install/default/lib)
export OCAMLPATH := $(OE_LIB):$(OCAMLPATH)
export CAML_LD_LIBRARY_PATH := $(OE_LIB)/stublibs:$(CAML_LD_LIBRARY_PATH)
OCAMLC = ocamlfind ocamlc -package str,ocaml-emcc.dynlink

out/main.js: app.ml main.ml a.ml b1.ml b2.ml r.ml x.ml u.ml late.ml
	mkdir -p out
	$(OCAMLC) -linkpkg -linkall app.ml main.ml -o main.bc
	$(OCAMLC) -c a.ml b1.ml b2.ml r.ml x.ml u.ml late.ml
	$(OCAMLC) -a b1.cmo b2.cmo -o b.cma
	$(OCAML_EMCC) link main.bc -o $@ --arbitrary-bytecode compiled --node-fs $(LINK_FLAGS)

clean:
	rm -rf out *.cm* *.bc .*.ocaml-emcc
