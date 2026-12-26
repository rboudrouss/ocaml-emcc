(* Compiled functions the bytecode takes as handlers of its fibers *)
let id x = x
let reraise e = raise e
let message e = "caught " ^ Printexc.to_string e
let abort _ _ _ = "aborted"
let over_applied _ _ _ s = "aborted, then " ^ s
let double n = 2 * n
