open Ocaml_emcc

(* Two opam packages installing the same stub DLL, as terminal and matrix
   do (dllterminal_stubs.so): the one defining the program's primitives. *)

let changes files =
  "opam-version: \"2.0\"\nadded: [\n" ^ String.concat "" (List.map (Printf.sprintf "  %S {\"F:0\"}\n") files) ^ "]\n"

(* a host archive defining [sym], made by the host's cc and ar *)
let host_archive dir sym =
  let d = Filename.concat (Switch.prefix ()) dir in
  Check.mkdir_p d;
  Check.file d "s.c" (Printf.sprintf "int %s(void) { return 0; }\n" sym);
  ignore (Env.run ~cwd:d ~out:Unix.stderr "cc" [ "-c"; "s.c"; "-o"; "s.o" ]);
  ignore (Env.run ~cwd:d ~out:Unix.stderr "ar" [ "rcs"; "libterminal_stubs.a"; "s.o" ])

let run () =
  let sw = Switch.prefix () in
  let dll = "lib/stublibs/dllterminal_stubs.so" in
  Check.file sw ".opam-switch/install/terminal.changes" (changes [ "lib/terminal/libterminal_stubs.a"; dll ]);
  Check.file sw ".opam-switch/install/matrix.changes" (changes [ "lib/matrix/terminal/libterminal_stubs.a"; dll ]);
  Check.file sw ".opam-switch/install/progress.changes" (changes [ "lib/progress/progress.cma" ]);
  Check.strings "Switch.owners" [ "matrix"; "terminal" ] (Switch.owners dll);
  Check.string_opt "Switch.owner: the first" (Some "matrix") (Switch.owner dll);
  Check.string_opt "owner_of_dll: no primitives" (Some "matrix") (Deps.owner_of_dll "terminal_stubs");
  Check.string_opt "owner_of_dll: none" None (Deps.owner_of_dll ~prims:[ "f" ] "nope");
  (* llvm-nm comes with emcc *)
  if Env.which "emcc" <> None && Env.which "cc" <> None && not Sys.win32 then begin
    host_archive "lib/terminal" "ocaml_terminal_get_terminal_dimensions";
    host_archive "lib/matrix/terminal" "matrix_terminal_size";
    let prims = [ "caml_ml_open_descriptor_in"; "ocaml_terminal_get_terminal_dimensions" ] in
    Check.string_opt "owner_of_dll: by primitives" (Some "terminal") (Deps.owner_of_dll ~prims "terminal_stubs");
    Check.string_opt "owner_of_dll: by primitives, the other" (Some "matrix")
      (Deps.owner_of_dll ~prims:[ "matrix_terminal_size" ] "terminal_stubs");
    Check.string_opt "owner_of_dll: no match, the first" (Some "matrix")
      (Deps.owner_of_dll ~prims:[ "caml_ml_open_descriptor_in" ] "terminal_stubs")
  end
