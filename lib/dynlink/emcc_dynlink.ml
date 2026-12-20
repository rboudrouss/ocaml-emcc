external loadfile_plugin : string -> unit = "caml_emcc_dynlink_loadfile"

external open_async : string -> ((nativeint, string) result -> unit) -> unit = "caml_emcc_dynlink_open_async"

external run : nativeint -> unit = "caml_emcc_dynlink_run"

external compiler_file : unit -> string = "caml_emcc_dynlink_compiler_file"

external open_file : string -> nativeint = "caml_emcc_dynlink_open"

external save_state : unit -> nativeint = "caml_emcc_dynlink_save_state"

external restore_state : nativeint -> unit = "caml_emcc_dynlink_restore_state"

external compile : string -> string -> unit = "caml_emcc_dynlink_compile"

external fetch_async : string -> string -> ((unit, string) result -> unit) -> unit = "caml_emcc_dynlink_fetch_async"

let is_bytecode file =
  match open_in_bin file with
  | exception Sys_error _ -> false
  | ic ->
      let magic = try really_input_string ic 9 with End_of_file -> "" in
      close_in ic;
      magic = "Caml1999O" || magic = "Caml1999A"

let compiler_started = ref false

let start_compiler h =
  let s = save_state () in
  match run h with
  | () ->
      restore_state s;
      compiler_started := true
  | exception e ->
      restore_state s;
      raise e

let compile_and_load file =
  let out = Filename.temp_file (Filename.remove_extension (Filename.basename file)) ".wasm" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())
    (fun () ->
      compile file out;
      loadfile_plugin out)

let loadfile file =
  if not (is_bytecode file) then loadfile_plugin file
  else (
    if not !compiler_started then start_compiler (open_file (compiler_file ()));
    compile_and_load file)

let load_url url k =
  let fail msg = k (Error (Failure ("Emcc_dynlink.load_url " ^ url ^ ": " ^ msg))) in
  let attempt f = k (match f () with () -> Ok () | exception e -> Error e) in
  if Filename.check_suffix url ".cma" || Filename.check_suffix url ".cmo" then
    match compiler_file () with
    | exception e -> k (Error e)
    | compiler ->
        let file = Filename.temp_file "plugin" (Filename.extension url) in
        let load () =
          attempt (fun () ->
              Fun.protect ~finally:(fun () -> try Sys.remove file with Sys_error _ -> ()) (fun () -> compile_and_load file))
        in
        fetch_async url file (function
          | Error msg -> fail msg
          | Ok () when !compiler_started -> load ()
          | Ok () ->
              open_async compiler (function
                | Error msg -> fail msg
                | Ok h -> ( match start_compiler h with () -> load () | exception e -> k (Error e))))
  else
    open_async url (function
      | Error msg -> fail msg
      | Ok h -> attempt (fun () -> run h))
