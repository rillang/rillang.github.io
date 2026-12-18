# Variadic parameters

A trailing parameter `_ xs: T...` takes any number of items of one type, including none. In the body it is an ordinary `[T]`.

<!-- include: examples/variadics.rl -->
```swift
// `T...` takes any number of items; inside the body it is an ordinary [T]
fn sum(_ xs: Int...) -> Int {
  var total = 0
  for x in xs {
    total += x
  }
  return total
}

// fixed parameters come first, the variadic one is last and has no label
fn line(_ head: String, _ parts: String...) -> String {
  var s = head + ":"
  for p in parts {
    s += " " + p
  }
  return s
}

fn main() {
  print("${sum()} ${sum(1)} ${sum(1, 2, 3)}")
  // an array the caller already holds is spread with ...
  let more = [4, 5]
  print("${sum(...more)} ${sum(1, ...more, 6)}")
  print(line("dirs", "a", "b"))
}
```

`rill run variadics.rl`

<!-- include: examples/variadics.out -->
```text
0 1 6
9 16
dirs: a b
```

- The call writes the items: `sum(1, 2, 3)`, `sum()`. An array you already have is spread: `sum(...more)`. Spreads and items mix in source order.
- Passing an array without `...` is an error that says to pass the elements or spread.
- Keep `[T]` for data the caller already holds (an argv, a list built in a loop) and for options: configuration is one struct with defaults, never a variadic.

[Index](README.md)
