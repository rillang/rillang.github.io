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
