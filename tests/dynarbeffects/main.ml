let () =
  Dynlink.allow_unsafe_modules true;
  try Dynlink.loadfile "out/effects.cmo" with Dynlink.Error e -> print_endline (Dynlink.error_message e)
