# Rill by Example

Short, runnable programs, one topic each. Every program is in [`examples/`](examples) with
its expected output and is checked by `sh book/check.sh`. For explanations, read
[the book](../README.md).

Run any of them with `rill run book/by-example/examples/<name>.rl`.

## Basics

- [Hello world](hello-world.md)
- [Values](values.md)
- [Variables](variables.md)
- [If and else](if-else.md)
- [Loops](loops.md)
- [Switch](switch.md)

## Functions

- [Functions](functions.md)
- [Argument labels](labels.md)
- [Variadic parameters](variadics.md)
- [Closures](closures.md)
- [UFCS](ufcs.md)
- [inout parameters](inout.md)

## Collections

- [Arrays](arrays.md)
- [Maps](maps.md)
- [Strings](strings.md)
- [Strings and characters](characters.md)
- [Bytes](bytes.md)
- [StringBuilder](string-builder.md)

## Types

- [Structs](structs.md)
- [Enums](enums.md)
- [Generics](generics.md)
- [Interfaces](interfaces.md)

## Errors

- [Optionals](optionals.md)
- [Results and errors](errors.md)
- [Panics](panic.md)

## Pattern matching

- [Matching one case](one-case.md)
- [Switch as a function body](switch-functions.md)

## Programs

- [Modules](modules.md)
- [Tests](tests.md)
- [Subtests](subtests.md)
- [Snapshots and golden files](snapshots.md)
- [Test fixtures](fixtures.md)
- [Testing timeouts](testing-timeouts.md)
- [Command-line arguments](args.md)
- [Files](files.md)
- [Processes and environment](processes.md)
- [Running a command](command.md)

## Concurrency

- [group and spawn](group-spawn.md)
- [Channels](channels.md)
- [parMap](parmap.md)
- [Mutex](mutex.md)
- [Atomic](atomic.md)
