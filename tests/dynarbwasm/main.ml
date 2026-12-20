(* A compiled program loading bytecode with Emcc_dynlink, compiled to wasm
   when loaded (--arbitrary-bytecode compiled): .cmo and .cma files, from
   files and asynchronously *)
let load f =
  match Emcc_dynlink.loadfile f with
  | () -> Printf.printf "loaded %s\n%!" f
  | exception Failure s -> Printf.printf "%s: Failure %s\n%!" f (List.hd (String.split_on_char '\n' s))
  | exception e -> Printf.printf "%s: %s\n%!" f (Printexc.to_string e)

let () =
  List.iter load [ "a.cmo"; "b.cma"; "a.cmo"; "r.cmo"; "x.cmo"; "u.cmo" ];
  List.iter (fun f -> print_endline (f "x")) (List.rev !App.hooks);
  Emcc_dynlink.load_url "late.cmo" (function
    | Ok () -> List.iter (fun f -> print_endline (f "y")) (List.rev !App.hooks)
    | Error e -> print_endline (Printexc.to_string e));
  print_endline "main done"
