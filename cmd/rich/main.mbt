// `rich`: port of Textualize's rich-cli. The rendering lives in
// `bobzhang/rich/cli`; this executable does the IO (arguments, files,
// standard input/output) with `moonbitlang/core/async`, on native and wasm.

///|
async fn main_async() -> Unit {
  let code = run(@env.args()[1:].to_owned()) catch {
    e => {
      @stdio.stderr.text.write("rich: \{e}\n")
      1
    }
  }
  @env.exit(code)
}

///|
/// Python's `str(OSError)` for `open(path)`, e.g. `[Errno 2] No such file or
/// directory: 'x.py'`.
fn os_error_message(e : Error, path : String) -> String {
  match e {
    @io.ReaderError::TransportError(inner, ..)
    | @io.WriterError::TransportError(inner, ..) =>
      os_error_message(inner, path)
    @os_error.OsError(kind, raw_code=errno, ..) as err => {
      let code = match kind {
        NotFound => 2
        AccessDenied => 13
        _ => errno
      }
      "[Errno \{code}] \{strerror(err)}: \{@richlib.py_repr(path)}"
    }
    _ => e.to_string()
  }
}

///|
/// The system message of an `OsError` ("No such file or directory"): its
/// `to_string` renders `context: message`.
fn strerror(e : @os_error.OsError) -> String {
  let s = e.to_string()
  match s.rev_find(": ") {
    Some(i) => s[i + 2:].to_owned()
    None => s
  }
}

///|
/// Read a file as UTF-8, replacing invalid bytes (like `open(path,
/// encoding="utf8", errors="replace")`).
async fn read_text(path : String) -> Result[String, String] {
  let data = @fs.read_binary(path) catch {
    e => return Err(os_error_message(e, path))
  }
  Ok(@utf8.decode_lossy(data))
}

///|
async fn run(args : Array[String]) -> Int32 {
  let stdout_isatty = @term.isatty(1)
  let stderr_isatty = @term.isatty(2)
  let command = @cli.parse_args(args)
  let input = match command {
    Run(options) =>
      match options.input() {
        NoInput => None
        Stdin => Some(Ok(@utf8.decode_lossy(@stdio.stdin.read_all())))
        File(path) => Some(read_text(path))
      }
    _ => None
  }
  let output = @cli.execute(command, input?, stdout_isatty~, stderr_isatty~)
  if output.stdout != "" {
    @stdio.stdout.text.write(output.stdout)
  }
  if output.stderr != "" {
    @stdio.stderr.text.write(output.stderr)
  }
  if output.pager is Some(text) {
    @richlib.Pager::show(@richlib.SystemPager(), text)
  }
  for exported in output.exports {
    @fs.write_text(
      exported.path,
      exported.contents,
      create_mode=CreateOrTruncate,
    ) catch {
      e => {
        @stdio.stderr.text.write(
          @cli.error_text(
            "failed to save \{exported.format}",
            error=os_error_message(e, exported.path),
            isatty=stderr_isatty,
          ),
        )
        return 255
      }
    }
  }
  output.exit_code
}

///|
fn main {
  @async.run_async_main(main_async)
}
