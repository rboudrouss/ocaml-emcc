(* Unix.getaddrinfo: numeric addresses and a name *)
let show = function
  | Unix.ADDR_INET (a, p) -> Printf.sprintf "%s port %d" (Unix.string_of_inet_addr a) p
  | ADDR_UNIX s -> s

let resolve host = Unix.(getaddrinfo host "8080" [ AI_FAMILY PF_INET; AI_SOCKTYPE SOCK_STREAM ])

let () =
  List.iter
    (fun host -> List.iter (fun ai -> Printf.printf "%s: %s\n" host (show ai.Unix.ai_addr)) (resolve host))
    [ "127.0.0.1"; "192.168.10.20" ];
  match resolve "localhost" with
  | { ai_addr = ADDR_INET (_, port); ai_family = PF_INET; _ } :: _ -> Printf.printf "localhost: found, port %d\n" port
  | _ -> print_endline "localhost: not found"
