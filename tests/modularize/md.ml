let () =
  let l = List.init 10_000 Fun.id in
  print_endline (string_of_int (List.fold_left ( + ) 0 l))
