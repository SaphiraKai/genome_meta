import gleam/io

pub fn main() -> Nil {
  let code =
    "import gleam/io

pub fn main() -> Nil {
  io.println(\"Hello from meta!\")
}"

  io.println(code)
}
