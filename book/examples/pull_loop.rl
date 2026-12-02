struct Lines {
  text: String
  pos: Int
}

/// The next line, nil at the end, an error on a NUL byte.
fn next(_ r: inout Lines) -> String?! {
  if r.pos >= r.text.len() {
    return nil
  }
  var end = r.pos
  while end < r.text.len() && r.text.byteAt(end) != '\n' {
    if r.text.byteAt(end) == 0 {
      return fail("NUL byte at $end")
    }
    end += 1
  }
  let line = r.text.slice(r.pos, end)
  r.pos = end + 1
  return line
}

fn count(_ text: String) -> Int! {
  var r = Lines(text: text, pos: 0)
  var n = 0
  while let line = r.next()? {
    if line.len() > 0 {
      n += 1
    }
  }
  return n
}

fn main() {
  print("${count("a\n\nb\nc") ?? 0}")
}
