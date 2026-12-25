# Value history recorder

`ValueHistoryRecorder` records writes to instance variables, so you can ask an object when a value changed, from what to what, and which line of code did it.

It lives in the package `Sindarin-ValueHistory`. It does not depend on the rest of Sindarin and has its own baseline:

```Smalltalk
Metacello new
    baseline: 'SindarinValueHistory';
    repository: 'tonel:///path/to/ScriptableDebugger/src';
    load
```

## Use

```Smalltalk
recorder := ValueHistoryRecorder new.
recorder recordClass: Account.
recorder recordDuring: [ account deposit: 100; withdraw: 30 ].

history := recorder historyOf: account field: #balance.
history lastChange.       "#2 balance: 100 -> 70 in Account>>#withdraw: line 3: balance := balance - anInteger"
history changesTo: 0.     "the writes that made it 0"
history valueAfter: 1.    "its value just after write number 1"
history firstSet.         "the write that first gave it a value, or nil if that was not recorded"
history isComplete.       "false if some writes may be missing"
```

Write numbers order all writes of one recorder, across objects and fields.

| Scope | Covers |
| --- | --- |
| `recordClass:` | the instance variables the class declares, wherever they are written, subclasses included |
| `recordHierarchyOf:` | the same, for the class and all its subclasses |
| `recordPackage:` | the same, for every class defined in the package |

## Changes inside collections

By default only assignments to the field count. Tell the recorder to follow the contents too, before you start it:

```Smalltalk
recorder recordContents.
recorder recordDuring: [ cart addItem: 5 ].
(recorder historyOf: cart field: #items) lastChange
"#1 items add: 5 (size 0 -> 1) in Cart>>#addItem: line 3: items add: anObject"
```

The history then also has every change made to a collection while the field held it, whoever made it. If other code got the list from `cart items` and changed it, you see that code.

It covers `Array`, `OrderedCollection`, `Set`, `Dictionary` and their subclasses that store elements in the same way. If the field held another kind of collection, such as a `Bag`, `isComplete` answers false. Strings are not followed.

The recorder makes these collections read-only, so that the VM reports each write, and then does the write itself. While recording, `isReadOnlyObject` answers true for them, `become:` fails, and a write to them through `MirrorPrimitives` raises an exception.

The most common messages, such as `add:`, `removeFirst` and `at:put:`, do not have to be stopped. While the recorder runs, it puts a fast version in front of 11 kernel methods (see `ValueHistoryFastPath`), which records the message and makes the change itself. `stop` puts the kernel methods back. The fast version is not used if the kernel method is not the one it was written for, or if a subclass overrides a method that it relies on. The change is then recorded the slower way, with the same result. If you save the image while recording, the methods are saved with it, as the MetaLinks are.

A message that writes many times, such as `sort:` or `remove:`, is stopped only at its first writes. At the third one the recorder makes the collection writable until the message ends, and then protects it again. It does so with an `ensure:` context that it inserts below the message on the stack, so it also works when the message ends with an exception, a return from a block or the termination of the process. During that time:

- changes that a block given to the message makes to the same collection count as part of the message;
- changes that another process makes to the same collection are missed.

### What it costs

Microseconds per operation, on an Intel i7-4702MQ with Pharo 15 and VM 12.0.8. `benchmarks/valuehistory.st` measures them.

| Operation | Unrecorded | Recorded |
| --- | --- | --- |
| assignment, contents not recorded | 0.003 | 0.025 |
| assignment | 0.003 | 0.035 |
| `OrderedCollection add:` | 0.02 | 0.38 |
| `Array at:put:` | 0.02 | 0.42 |
| `Dictionary at:put:`, new key | 0.27 | 1.1 |
| `remove:` in the middle of 1,000 | 4 | 16 |
| `sort:` of 1,000 | 160 | 165 |

More than half of the time for `add:` goes into finding out who sent it: Pharo has to turn two stack frames into objects, and to translate the position in the machine code into one in the bytecode.

While contents are recorded, the 11 methods first check whether the collection is a recorded one, also for all other collections. An `add:` to a list that is not recorded takes 0.037 microseconds instead of 0.021. Compiling 3,000 methods took 2% longer.

An entry in the log takes 64 bytes, and 48 more for a change made by `add:`.

## How it records

- **Ordinary instance variables** get a MetaLink before every assignment while the recorder runs. The class definition does not change.
- **`ValueHistorySlot`** is for a variable you want ready to record at any time: `#balance => ValueHistorySlot`. It also catches reflective writes through the slot.

Which one to use, in numbers from an Intel i7-4702MQ with Pharo 15:

| | Ordinary variable | `ValueHistorySlot` |
| --- | --- | --- |
| calling a setter, nothing records | 1.3 ns | 4.5 ns |
| the same, after a recording | 3.9 ns | 4.5 ns |
| calling a setter while recording | 24 ns | 25 ns |
| starting and stopping a recorder, 1 method that writes the variable | 0.4 ms | 0.0003 ms |
| the same, 100 methods | 31 ms | 0.0003 ms |
| compiling a setter | 0.06 ms | 0.17 ms |

- Use ordinary variables for what you record now and then: they cost nothing until the first recording, and the class does not change.
- Use a slot if you start and stop often, if no method may be recompiled at that moment, or if you need reflective writes.

Both write to one bounded log. It keeps the last 65,536 writes unless you set `capacity:`, and holds the objects strongly until `clear`.

## Limits

- Without `recordContents`, adding to a collection held by a field is not a change.
- Changes inside other objects that a field holds are not followed: record their class instead.
- Values are kept by reference, so an object that was modified later shows its present state.
- `instVarAt:put:`, `become:` and writes by primitives are not seen.
- Redefining a class during the recording ends the recording of its variables, and `isComplete` answers false.
- Variables with other special slots are skipped and listed by `skippedSlots`.
- Do not record the compiler, Reflectivity or the kernel collections: the instrumentation relies on them.
