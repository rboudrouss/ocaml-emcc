(* Plugins (Emcc_dynlink), loaded from files and asynchronously; main on
   the large stack of a program with plugins *)
let load f =
  match Emcc_dynlink.loadfile f with
  | () -> Printf.printf "loaded %s\n%!" f
  | exception App.Plugin_error s -> Printf.printf "%s: Plugin_error %S\n%!" f s
  | exception Failure s -> Printf.printf "%s: Failure %s\n%!" f (List.hd (String.split_on_char '\n' s))
  | exception e -> Printf.printf "%s: %s\n%!" f (Printexc.to_string e)

let rec depth n = if n = 0 then 0 else 1 + depth (n - 1)

let () =
  print_endline "main";
  Printf.printf "depth %d\n%!" (depth 163840);
  load "out/b.wasm";
  load "out/a.wasm";
  load "out/b.wasm";
  load "out/a.wasm";
  load "out/raises.wasm";
  load "out/stale.wasm";
  load "out/nothing.wasm";
  load "out/cstub.wasm";
  App.run_all ();
  Emcc_dynlink.load_url "out/late.wasm" (function
    | Ok () -> print_endline "late.wasm loaded"; App.run_all ()
    | Error e -> print_endline (Printexc.to_string e));
  print_endline "main done"
