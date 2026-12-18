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
