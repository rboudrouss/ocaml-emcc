# The debug information of the bytecode loaded by a compiled program
# (--arbitrary-bytecode interpreted): backtraces, call stacks.
OCAML_EMCC ?= ocaml-emcc
OCAMLC = ocamlfind ocamlc

out/main.js: app.ml main.ml plugin.ml
	mkdir -p out
	cp app.ml main.ml plugin.ml out/
	cd out && $(OCAMLC) -g -package dynlink -linkpkg -linkall app.ml main.ml -o main.bc
	cd out && $(OCAMLC) -g -c plugin.ml
	$(OCAML_EMCC) link out/main.bc -o $@ --arbitrary-bytecode interpreted --node-fs $(LINK_FLAGS)

# everything is in out/, which tests/run.sh empties
clean:
