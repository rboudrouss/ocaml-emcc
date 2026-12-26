# Effects in the bytecode loaded by a compiled program
# (--arbitrary-bytecode interpreted). The bytecode has its own Effect, the
# standard library's: that of the program is compiled.
OCAML_EMCC ?= ocaml-emcc
OCAMLC = ocamlfind ocamlc

out/main.js: app.ml main.ml handlers.ml
	mkdir -p out
	cp app.ml main.ml out/
	sed -E '/^let _ = Callback/,/^ +[(A-Z]/d' "$$(ocamlc -where)/effect.ml" > out/effects.ml
	cat handlers.ml >> out/effects.ml
	cd out && $(OCAMLC) -package dynlink -linkpkg -linkall app.ml main.ml -o main.bc
	cd out && $(OCAMLC) -w -a -c effects.ml
	$(OCAML_EMCC) link out/main.bc -o $@ --arbitrary-bytecode interpreted --node-fs $(LINK_FLAGS)

# everything is in out/, which tests/run.sh empties
clean:
