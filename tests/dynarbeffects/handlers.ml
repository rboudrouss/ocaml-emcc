
type _ t += Ask : int -> int t

let test name f =
  Printf.printf "%s: %s\n%!" name (match f () with s -> s | exception e -> "raised " ^ Printexc.to_string e)

let answer retc exnc f =
  Deep.match_with f ()
    { retc; exnc;
      effc = (fun (type a) (e : a t) -> match e with
        | Ask n -> Some (fun (k : (a, _) Deep.continuation) -> Deep.continue k (n * 2))
        | _ -> None) }

let rec sum n = if n = 0 then 0 else perform (Ask n) + sum (n - 1)

let () =
  test "value" (fun () -> answer App.id App.message (fun () -> string_of_int (perform (Ask 21))));
  test "many effects" (fun () -> answer App.id App.message (fun () -> string_of_int (sum 10_000)));
  test "exception" (fun () -> answer App.id App.message (fun () -> ignore (perform (Ask 1)); failwith "boom"));
  test "exception raised again" (fun () -> answer App.id App.reraise (fun () -> raise Exit));
  test "nested" (fun () ->
    answer App.id App.message (fun () ->
      string_of_int (answer App.double App.reraise (fun () -> perform (Ask 1)) + perform (Ask 2))));
  test "effect" (fun () ->
    runstack (Deep.alloc_stack App.id App.message App.abort) (fun () -> string_of_int (perform (Ask 1))) ());
  test "effect, more arguments" (fun () ->
    (runstack (Deep.alloc_stack App.id App.reraise App.over_applied) (fun () -> ignore (perform (Ask 1)); App.id) ())
      "applied");
  test "effect of an outer fiber" (fun () ->
    runstack (Deep.alloc_stack App.id App.message App.abort)
      (fun () ->
        Deep.match_with (fun () -> string_of_int (perform (Ask 1))) ()
          { retc = App.id; exnc = App.reraise; effc = (fun _ -> None) })
      ());
  test "function run by the resumed fiber" (fun () ->
    Deep.match_with (fun () -> perform (Ask 21)) ()
      { retc = string_of_int; exnc = App.message;
        effc = (fun (type a) (e : a t) -> match e with
          | Ask n -> Some (fun (k : (a, _) Deep.continuation) ->
              resume (Deep.take_cont_noexc k) App.double n (Deep.cont_last_fiber k))
          | _ -> None) });
  test "function run by a new fiber" (fun () ->
    runstack (Deep.alloc_stack string_of_int App.message App.abort) App.double 4)

external runtime_events_are_active : unit -> bool = "caml_ml_runtime_events_are_active"

let () = test "primitive without C parameters" (fun () -> string_of_bool (runtime_events_are_active ()))
