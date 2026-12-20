# Bytecode loaded by a compiled program (tests/dynarb): OCaml's Dynlink
# with --arbitrary-bytecode interpreted, the C stubs of a plugin as wasm
# dllX.so (as tests/dynbyte).
OCAML_EMCC ?= ocaml-emcc
OCAMLC = ocamlfind ocamlc
STR := $(shell ocamlfind query str)

out/main.js: app.ml main.ml a.ml b1.ml b2.ml u.ml r.ml x.ml cst.ml cst_stubs.c nodll.ml
	mkdir -p out/w
	$(OCAMLC) -package dynlink,unix -linkpkg -linkall app.ml main.ml -o main.bc
	$(OCAMLC) -c a.ml b1.ml b2.ml r.ml x.ml
	$(OCAMLC) -a b1.cmo b2.cmo -o b.cma
	$(OCAMLC) -package str -c u.ml
	$(OCAMLC) -c cst.ml nodll.ml cst_stubs.c
	ocamlmklib -o cst cst_stubs.o cst.cmo
	ocamlmklib -o nodll cst_stubs.o nodll.cmo
	cp cst.cma out/w/
	emcc $$($(OCAML_EMCC) env --cflags) -c cst_stubs.c -o out/w/cst_stubs.o
	emar rcs out/w/libcst.a out/w/cst_stubs.o
	$(OCAML_EMCC) link main.bc -o $@ --arbitrary-bytecode interpreted --node-fs $(LINK_FLAGS)
	$(OCAML_EMCC) plugin --interpreted out/w/cst.cma --main $@ -o out/stublibs
	cp $(STR)/str.cma out/
	$(OCAML_EMCC) plugin --interpreted out/str.cma --main $@ -o out/stublibs

clean:
	rm -rf out *.cm* *.bc *.a *.so *.o .*.ocaml-emcc
