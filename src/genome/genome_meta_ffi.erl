-module(genome_meta_ffi).
-export([is_terminal/0]).

is_terminal() ->
    case lists:keyfind(terminal, 1, io:getopts()) of
        {terminal, true} -> {ok, true};
        {terminal, false} -> {ok, false};
        _ -> {error, nil}
    end.
