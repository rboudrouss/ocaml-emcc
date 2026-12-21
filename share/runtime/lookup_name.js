// Linked (--js-library) by `ocaml-emcc link` on wasm64: the address emscripten's
// DNS emulation gives a name, for the getaddrinfo of compat.c.
addToLibrary({
  ocaml_emcc_lookup_name__sig: 'ip',
  ocaml_emcc_lookup_name__deps: ['$DNS', '$inetPton4', '$UTF8ToString'],
  ocaml_emcc_lookup_name: (name) => inetPton4(DNS.lookup_name(UTF8ToString(name))),
});
