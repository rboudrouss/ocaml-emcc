(* Closures of the plugin applied by the compiled program, and the
   reverse: exact, partial and over-applications, exceptions both ways *)
let pr = print_endline

let () =
  pr (String.concat "," (List.map string_of_int (List.map (App.add 10) [ 1; 2; 3 ])));
  pr (string_of_int (List.fold_left (fun acc f -> f acc) 0 (App.adders 3)));
  pr (string_of_int (App.apply2 (fun a b -> (10 * a) + b)));
  pr (string_of_int (App.apply2 (fun a -> fun b -> a - b)));
  pr (string_of_int ((App.sum3 1) 2 3 + (App.sum3 1 2) 3));
  pr (App.protect (fun () -> failwith "inner"));
  (try App.iter (fun x -> if x = 2 then raise Exit) [ 1; 2; 3 ] with Exit -> pr "exit caught");
  (try ignore (List.assoc 5 []) with Not_found -> pr "not found caught");
  let a = [| 3; 1; 2 |] in
  Array.sort (fun x y -> compare y x) a;
  pr (String.concat "," (Array.to_list (Array.map string_of_int a)));
  pr (Printf.sprintf "%d-%s-%a" 3 "x" (fun () b -> string_of_bool b) true);
  let h = Hashtbl.create 3 in
  Hashtbl.replace h "k" (fun x -> x * 2);
  pr (string_of_int ((Hashtbl.find h "k") 21));
  let l = List.map (fun i -> (string_of_int i, [ i ])) (List.init 200_000 Fun.id) in
  Gc.compact ();
  pr (string_of_int (List.fold_left (fun acc (s, l) -> acc + String.length s + List.length l) 0 l));
  let rec deep n = if n = 0 then 0 else List.fold_left (fun acc x -> acc + deep x) 1 [ n - 1 ] in
  pr (string_of_int (deep 200));
  App.register (fun s -> "x:" ^ String.concat "" (List.map (String.make 2) (List.init (String.length s) (String.get s))))
