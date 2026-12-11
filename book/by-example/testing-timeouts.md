# Testing timeouts

Code that sleeps or retries is tested inside `testing.fakeClock { }`. In the block,
`time.sleep`, `time.instant` and `time.now` read a fake clock that starts at
2000-01-01T00:00:00Z and jumps to the next deadline when every task of the block is
blocked. The test takes no real time, and the durations are exact. `testing.settle()`
waits until the other tasks of the block are blocked again.

<!-- include: examples/testing_timeouts.test.rl -->
```swift
import "std/testing"
import "std/time"

/// Retries `f` with exponential backoff, starting at 100 ms, at most `tries` times.
fn retry(_ tries: Int, _ f: () -> Bool) -> Int {
  var wait = time.milliseconds(100)
  for i in 0..<tries {
    if f() {
      return i + 1
    }
    time.sleep(wait)
    wait = wait.times(2)
  }
  return tries
}

fn main() {
  print("${retry(1) { true }}")
}

test "backoff doubles" {
  testing.fakeClock {
    let start = time.instant()
    let n = retry(4) { false }
    expect(n == 4)
    expect(start.elapsed() == time.milliseconds(1500)) // 100 + 200 + 400 + 800, exactly
  }
}

test "a worker ticks every second" {
  testing.fakeClock {
    let ticks = Channel<Int>(capacity: 10)
    group {
      spawn {
        for i in 1..<4 {
          time.sleep(time.seconds(1))
          ticks.send(i)
        }
        ticks.close()
      }
      time.sleep(time.milliseconds(2500))
      testing.settle()                 // the worker is blocked again
      expect((ticks.recv() ?? 0) == 1) // sent at 1 s
      expect((ticks.recv() ?? 0) == 2) // sent at 2 s
      expect((ticks.recv() ?? 0) == 3) // blocks: the clock jumps to 3 s
    }
    expect(time.now().unixNanos() == (946684800 + 3) * 1000000000)
  }
}
```

`rill test testing_timeouts.test.rl`

<!-- include: examples/testing_timeouts.test.out -->
```text
ok    book/by-example/examples/testing_timeouts.test.rl    2 tests   0.00s

result: ok. 2 passed; 1 module in 0.00s
```

Never bound wall time in a test (`elapsed < 4 ms`): under load it fails at random.

[Index](README.md)
