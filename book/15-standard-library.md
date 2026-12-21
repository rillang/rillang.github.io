# 15. The standard library

The standard library is embedded in the compiler: nothing to install, and its version is
the compiler's. Import a module by its path under `std/`:

<!-- include: examples/stdlib.rl -->
```swift
import "std/strings"
import "std/fmt"
import "std/slices"
import "std/path"
import "std/json"
import "std/math"
import "std/time"

fn main() -> Void! {
  print(strings.replace("a-b-c", "-", " + "))
  print(fmt.pad("left", width: 8, align: .left) + "|" + fmt.pad("right", width: 8, align: .right))
  print(fmt.float(math.pi, prec: 3))
  print(strings.join(slices.sort(["pear", "apple", "fig"]), ", "))
  print(path.join("src/lib", "../main.rl"))
  let doc = json.decode<json.Json>("{\"name\": \"rill\", \"tags\": [\"fast\"]}")?
  print(json.str(json.get(doc, "name")) ?? "?")
  print(json.Options(pretty: true).encode(doc)?)
  print(time.text(time.milliseconds(1500)))
}
```

<!-- include: examples/stdlib.out -->
```text
a + b + c
left    |   right
3.142
apple, fig, pear
src/main.rl
rill
{
  "name": "rill",
  "tags": [
    "fast"
  ]
}
1.5s
```

| Module | Contents |
|---|---|
| `std/strings` | `join`, `split`, `lines`, `trim`, `replace`, `index`, `lastIndex`, `contains`, `hasPrefix/Suffix`, `trimPrefix/Suffix`, `repeat`, `toUpper/Lower` (ASCII), `equalFold`, `padLeft`, `padRight` (to a display width) |
| `std/utf8` | `decode(s, i)` (character and width), `encode(c)`, `chars(s) -> [Char]`, `fromBytes(b) -> String!`, `isValid` (`s.charCount()` counts characters) |
| `std/fmt` | `pad(s, width:, align:)`, `int(n, base:)`, `hex`, `zero(n, width:)`, `float(x, prec:)` |
| `std/slices` | `sort`, `sortBy`, `binarySearch`, `reverse`, `index`, `contains`, `unique`, `min`, `max` (generic) |
| `std/math` | `sqrt`, `floor`, `ceil`, `round`, `abs`, `powi`, `min`, `max`, `pi`, `e`, `inf`, `isNaN` |
| `std/path` | `join`, `dir`, `base`, `ext`, `stem`, `clean`, `isAbs` (text only) |
| `std/fs` | `readFile`, `writeFile`, `exists`, `mkdirAll`, `readDir`, `stat` (`FileInfo`), `remove`, `removeAll`, `rename`, `chmod`, `walk`, `tempDir` |
| `std/os` | `args`, `env`, `exit`, `cwd`, `run`, `runCapture`, `runCombined` (`Output`: exit code, stdout and stderr), `command` with `env`, `cwd`, `stdin`, `timeout` and `run` (`ExecResult`: `code`, `stdout`, `stderr`, `timedOut`; see [Testing](08-testing.md#running-programs)), `isTerminal`, `readStdin`, `writeStdout`, `platform` |
| `std/unicode` | `category` (`Category`), `is`, `inClass`, `isLetter`, `isDigit`, `isSpace`, `isUpper`, `isLower`, `isPunct`, `fold`, `toUpper`, `toLower`, `graphemes(s) -> [String]`, `width(s) -> Int` (Unicode 16.0) |
| `std/regexp` | `compile` (`Regex!`), `quote`, `matches`, `find`, `findAll` (`Match`), `captures`, `capturesAll` (`Captures`: `text`, `named`, `span`), `replace`, `replaceAll`, `replaceFunc`, `replaceAllFunc`, `split`, `groupNames`, `numGroups` |
| `std/time` | `now` (Unix ns), `monotonic`, `since`, `sleep`, `Duration` (`milliseconds`, `seconds`, `text`), `rfc3339` |
| `std/encoding` | `Value`, a format-neutral tree; `decoder`, `encoder`, `transcode` |
| `std/json` | `Json` (`null`, `bool`, `num(Float)`, `str`, `arr`, `obj(Map)`), `parse` (`Json!`), `stringify`, `pretty`, `get`, `at`, `str`, `int`, `num`, `bool`, `items`, `object` |
| `std/hash/sha256` | `sum(String)` (hex), `sumBytes`, `sumRange`, `hex` |
| `std/pprof` | `startCpu`, `stopCpu`, `writeHeap`, `setMemProfileRate`, `writeTasks`: profiles for `rill pprof` and Go's pprof ([tooling](11-tooling.md#profiling-rill-pprof)) |
| `std/runtime` | `setGcPercent` (the collector's target, returns the previous value), `numCpu` |

## Encoding

`encoding.Value` holds null, bool, int, float, string, bytes, arrays and ordered
objects. `v.decoder()` reads a tree through the `Decoder` interface;
`encoding.encoder()` builds one through `Encoder`, and `e.value()` returns it.
`encoding.transcode(&d, &e)` copies one value between a decoder and an encoder.
Integer and float values remain distinct. Pattern-match a `Value` to inspect it;
it has no accessors or datetime case. `ValueDecoder.bytes()` reads bytes, not
base64 strings.

## Regular expressions

`std/regexp` uses RE2's syntax and matches in time linear in the input: there is no
backtracking, so no backreferences or lookaround. Offsets are byte offsets.

<!-- include: examples/regexp.rl -->
```swift
import "std/regexp"

fn main() -> Void! {
  let email = regexp.compile("(?P<user>[\\w.]+)@(?P<host>\\w+\\.\\w+)")?
  let text = "write to ada@example.org or bob@test.dev"
  print("${regexp.matches(email, text)}")
  for c in regexp.capturesAll(email, text) {
    print("${regexp.named(c, "user") ?? ""} at ${regexp.named(c, "host") ?? ""}")
  }
  print(regexp.replaceAll(email, text, with: "<\${user}>"))
  let words = regexp.compile("\\s*,\\s*")?
  print("${regexp.split(words, "a, b ,c").len()} parts")
}
```

<!-- include: examples/regexp.out -->
```text
true
ada at example.org
bob at test.dev
write to <ada> or <bob>
3 parts
```

Classes: `[a-z]`, `[^…]`, `[[:alpha:]]`, `\d \w \s` (ASCII), `\pL`, `\p{Lu}`, `\P{N}`
(Unicode general categories, not scripts). Flags: `(?i)` (Unicode case folding), `(?m)`,
`(?s)`, `(?U)`, also scoped as `(?i:…)`. Groups: `(…)`, `(?:…)`, `(?P<name>…)`. A
replacement template refers to groups as `$1`, `${1}` or `${name}`; `$$` is a `$`.

Every module has `///` documentation on its public declarations and its own tests
(`rill test std/strings` in the repository).

Next: back to the [contents](README.md).
