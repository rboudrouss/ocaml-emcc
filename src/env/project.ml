(* Per-project configuration: `ocaml-emcc.conf`, looked up from the current
   directory upwards.

     # comments
     target: wasm32                  default target of the project
     recipes: emcc-recipes vendor/r  recipe directories (relative to the file)
     requires: cjson                 recipes built before build/link
     link-flags: -lcjson -sMODULARIZE=1
     js-files: js/prims.js           primitives implemented in JavaScript
     cflags: -DFOO                   extra C flags (stubs and recipes)
     threads: yes                    link with --threads
     jspi: yes                       link with --jspi
     cps-stack: yes                  link with --cps-stack
     tail-calls: no                  link with --no-tail-calls
     wasix: yes                      --wasi links with --wasix (sockets)
     owi: yes                        --wasi links with --owi (symbolic execution)
     interpreted: yes                link with --interpreted
     arbitrary-bytecode: interpreted link with --arbitrary-bytecode

   Without a configuration file, `emcc-recipes/` next to the nearest
   dune-project is still picked up as a recipe directory. *)

type t = {
  dir : string option;  (** directory holding the conf / dune-project *)
  target : string option;
  recipes : string list;  (** absolute paths *)
  requires : string list;
  link_flags : string list;
  js_files : string list;  (** absolute paths *)
  cflags : string list;
  threads : bool;
  jspi : bool;
  cps_stack : bool;
  no_tail_calls : bool;
  wasix : bool;
  owi : bool;
  interpreted : bool;
  arbitrary_bytecode : string option;
}

let empty = { dir = None; target = None; recipes = []; requires = []; link_flags = []; js_files = []; cflags = []; threads = false; jspi = false; cps_stack = false; no_tail_calls = false; wasix = false; owi = false; interpreted = false; arbitrary_bytecode = None }

let rec find_up dir names =
  match List.find_opt (fun n -> Sys.file_exists (Filename.concat dir n)) names with
  | Some n -> Some (dir, n)
  | None ->
      let parent = Filename.dirname dir in
      if parent = dir then None else find_up parent names

let parse_file file =
  Compat.read_file file
  |> String.split_on_char '\n'
  |> List.filter_map (fun line ->
         let line = match String.index_opt line '#' with Some i -> String.sub line 0 i | None -> line in
         let sep = match (String.index_opt line ':', String.index_opt line '=') with
           | Some i, Some j -> Some (min i j) | Some i, None | None, Some i -> Some i | None, None -> None
         in
         match sep with
         | None -> None
         | Some i ->
             let key = String.trim (String.sub line 0 i) in
             let v = String.trim (String.sub line (i + 1) (String.length line - i - 1)) in
             if key = "" then None else Some (key, v))

let load () =
  let cwd = Sys.getcwd () in
  let absolute dir p = if Filename.is_relative p then Filename.concat dir p else p in
  let default_recipes dir =
    let d = Filename.concat dir "emcc-recipes" in
    if Sys.file_exists d && Sys.is_directory d then [ d ] else []
  in
  match find_up cwd [ "ocaml-emcc.conf" ] with
  | Some (dir, name) ->
      let kv = parse_file (Filename.concat dir name) in
      let get k = List.filter_map (fun (k', v) -> if k = k' then Some v else None) kv in
      let words k = Compat.concat_map Str_util.words (get k) in
      let last k = match get k with [] -> "" | l -> List.nth l (List.length l - 1) in
      let yes k = List.mem (last k) [ "yes"; "true" ] in
      let recipes = List.map (absolute dir) (words "recipes") in
      {
        dir = Some dir;
        target = (match get "target" with [] -> None | l -> Some (List.nth l (List.length l - 1)));
        recipes = (if recipes = [] then default_recipes dir else recipes);
        requires = words "requires";
        link_flags = words "link-flags";
        js_files = List.map (absolute dir) (words "js-files");
        cflags = words "cflags";
        threads = yes "threads";
        jspi = yes "jspi";
        cps_stack = yes "cps-stack";
        no_tail_calls = List.mem (last "tail-calls") [ "no"; "false" ];
        wasix = yes "wasix";
        owi = yes "owi";
        interpreted = yes "interpreted";
        arbitrary_bytecode = (match last "arbitrary-bytecode" with "" -> None | m -> Some m);
      }
  | None -> (
      match find_up cwd [ "dune-project" ] with
      | Some (dir, _) -> { empty with dir = Some dir; recipes = default_recipes dir }
      | None -> empty)

let current = ref None

let get () = match !current with Some p -> p | None -> let p = load () in current := Some p; p

(* Commands run by driver.sh: its environment already has the project's
   configuration (OCAML_EMCC_RECIPES_PATH...), and its current directory
   is a build directory. *)
let ignore () = current := Some empty
