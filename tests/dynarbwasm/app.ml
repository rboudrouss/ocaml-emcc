(* What the plugins register, and functions of the compiled program they
   call with their closures *)
let hooks : (string -> string) list ref = ref []
let register f = hooks := f :: !hooks
let add a b = a + b
let adders n = List.init n (fun i x -> x + i + 1)
let sum3 a b c = a + b + c
let apply2 f = f 1 2
let protect f = try f () with Failure m -> "caught " ^ m
let iter = List.iter
