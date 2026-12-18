# inout parameters

`inout` lets a function change the caller's variable. The call marks it with `&`; with UFCS (`c.next()`) the receiver needs no `&`.

Two `inout` arguments must not reach the same variable: `swap(&xs[0], &xs[1])` is error E0506 (overlapping accesses to `xs`), even though the indices differ. Swap two elements of one array with `xs.swapAt(i, j)`.

<!-- include: examples/inout.rl -->
```swift
struct Cursor { text: String, pos: Int }

fn next(_ c: inout Cursor) -> Int {
  let b = c.text.byteAt(c.pos)
  c.pos += 1
  return b
}

fn swap(_ a: inout Int, _ b: inout Int) {
  let t = a
  a = b
  b = t
}

fn main() {
  var c = Cursor(text: "ab", pos: 0)
  let first = c.next()
  let second = next(&c)
  print("$first $second ${c.pos}")
  var a = 1
  var b = 2
  swap(&a, &b)
  print("$a $b")
  var xs = [1, 2]
  xs.swapAt(0, 1)
  print("${xs[0]} ${xs[1]}")
}
```

`rill run inout.rl`

<!-- include: examples/inout.out -->
```text
97 98 2
2 1
2 1
```

[Index](README.md)
