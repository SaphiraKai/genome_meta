import contour
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string

import argv
import colours
import glint
import input
import shellout
import simplifile
import snag.{type Snag}

const hello_world = "import gleam/io

pub fn main() -> Nil {
  let code =
    \"import gleam/io

pub fn main() -> Nil {
  io.println(\\\"Hello from meta!\\\")
}\"

  io.println(code)
}
"

@external(erlang, "genome_meta_ffi", "is_terminal")
@external(javascript, "./genome_meta_ffi.mjs", "is_terminal")
fn is_terminal() -> Result(Bool, Nil)

pub fn main() {
  let args = case argv.load().arguments {
    [] -> ["--help"]
    args -> args
  }

  glint.new()
  |> glint.with_name("genome/meta")
  |> glint.add(at: ["new"], do: new())
  |> glint.add(at: ["run"], do: run())
  |> glint.path_help([], "Create or manage this project's genome metapackage")
  |> glint.pretty_help(glint.default_pretty_help())
  |> glint.run(args)
}

fn run() -> glint.Command(_) {
  use <- glint.command_help("Run this project's metapackage")
  use _, args, _ <- glint.command()

  case project_root() {
    Error(_) ->
      io.println_error(
        "unable to create metapackage: couldn't find project directory",
      )

    Ok(project_root) -> run_metapackage(project_root, args)
  }
}

fn run_metapackage(project_root: String, args: List(String)) -> Nil {
  case simplifile.is_file(project_root <> "/meta/gleam.toml") {
    Error(e) -> simplifile.describe_error(e) |> io.println_error
    Ok(False) ->
      io.println_error(
        "directory "
        <> project_root
        <> "/meta does not exist or is missing a gleam.toml\n\n"
        <> "hint: run `gleam run -m genome/meta new` to create a new metapackage for your project",
      )
    Ok(True) -> run_metapackage_unchecked(project_root, args)
  }
}

fn run_metapackage_unchecked(project_root: String, args: List(String)) -> Nil {
  io.println_error(
    colours.fgnavy("--------- " <> project_root <> "/meta")
    |> colours.italic,
  )

  let result =
    shellout.command(
      run: "gleam",
      with: ["run", "--", ..args],
      in: project_root <> "/meta",
      opt: [shellout.LetBeStderr],
    )
    |> snag.map_error(shellout_error_to_string)

  case result {
    Ok(output) -> {
      case is_terminal() {
        Ok(True) -> Nil
        _ -> io.print(output)
      }

      let code = contour.to_ansi(output)
      let header = colours.fgnavy("generated output:\n```\n")
      let footer = colours.fgnavy("```\n")

      io.print_error(header <> code <> footer)
    }
    Error(e) -> snag.pretty_print(e) |> io.print_error
  }
}

fn new() -> glint.Command(_) {
  use <- glint.command_help("Create a new metapackage in this project")
  use _, _args, _ <- glint.command()

  case project_root() {
    Error(_) ->
      io.println_error(
        "unable to create metapackage: couldn't find project directory",
      )
    Ok(project_root) ->
      case create_metapackage(project_root) {
        Error(e) -> snag.pretty_print(e) |> io.println_error
        Ok(_) -> io.println("created new metapackage in ./meta")
      }
  }

  Nil
}

fn create_metapackage(project_root: String) -> Result(Nil, Snag) {
  use _ <- result.try(
    shellout.command(
      run: "gleam",
      with: ["new", "meta"],
      in: project_root,
      opt: [],
    )
    |> snag.map_error(shellout_error_to_string),
  )
  use _ <- result.try(
    simplifile.write(
      to: project_root <> "/meta/src/meta.gleam",
      contents: hello_world,
    )
    |> snag.map_error(simplifile.describe_error),
  )

  use reply <- result.try(
    input.input("run `gleam add genome` in the metapackage? ")
    |> snag.map_error(fn(_) { "unable to read input" }),
  )
  case string.lowercase(reply) {
    "y" | "ye" | "yes" -> {
      use _ <- result.try(
        shellout.command(
          run: "gleam",
          with: ["add", "genome"],
          in: project_root <> "/meta",
          opt: [],
        )
        |> snag.map_error(shellout_error_to_string),
      )

      Ok(Nil)
    }
    _ -> Ok(Nil)
  }
}

fn shellout_error_to_string(error: #(Int, String)) -> String {
  "shellout command returned "
  <> int.to_string(error.0)
  <> "; "
  <> string.trim(error.1)
}

fn project_root() -> Result(String, Nil) {
  let assert Ok(dir) = simplifile.current_directory()

  do_project_root(list.reverse(string.split(dir, "/")))
}

fn do_project_root(dir: List(String)) -> Result(String, Nil) {
  let gleam_toml = dir |> list.reverse |> string.join("/") <> "/gleam.toml"

  case simplifile.is_file(gleam_toml) {
    Ok(True) -> Ok(dir |> list.reverse |> string.join("/"))
    _ ->
      case dir {
        [] -> Error(Nil)
        [_, ..ancestors] -> do_project_root(ancestors)
      }
  }
}
