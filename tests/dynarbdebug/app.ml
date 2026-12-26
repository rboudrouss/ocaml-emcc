let apply f x = f x
let fail () = failwith "compiled"
let protect f = try f () with Failure m -> "caught " ^ m
