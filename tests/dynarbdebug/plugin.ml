(* Where the bytecode is, in the frames of its backtraces and call stacks *)
let lines slots =
  match slots with
  | None -> "no debug information"
  | Some slots ->
      Array.to_list slots
      |> List.filter_map Printexc.Slot.location
      |> List.filter (fun l -> Filename.basename l.Printexc.filename = "plugin.ml")
      |> List.map (fun l -> string_of_int l.Printexc.line_number)
      |> String.concat " "

let test name f =
  match f () with
  | s -> Printf.printf "%s: %s\n%!" name s
  | exception e ->
      let b = Printexc.get_raw_backtrace () in
      Printf.printf "%s: %s, lines %s\n%!" name (Printexc.to_string e) (lines (Printexc.backtrace_slots b))

let raises n = if n > 0 then failwith "bytecode" else n
let calls n = raises n + 1
let callstack () = Printexc.get_callstack 10

let () =
  Printexc.record_backtrace true;
  test "raise" (fun () -> string_of_int (calls 1));
  test "raise under compiled code" (fun () -> string_of_int (App.apply calls 1 + 1));
  test "raise of compiled code" (fun () -> App.fail () ^ "!");
  test "raise of a primitive" (fun () -> String.make (-1) 'x' ^ "!");
  test "handler of compiled code" (fun () -> App.protect (fun () -> string_of_int (calls 1)));
  test "call stack" (fun () -> lines (Printexc.backtrace_slots (callstack ())))
