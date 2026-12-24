# Value history recorder

`ValueHistoryRecorder` records writes to instance variables, so you can ask an object when a value changed, from what to what, and which line of code did it.

It lives in the package `Sindarin-ValueHistory`. It is independent of the rest of Sindarin and is not part of the default load group:

```Smalltalk
Metacello new
    baseline: 'Sindarin';
    repository: 'tonel:///path/to/ScriptableDebugger/src';
    load: 'valueHistory'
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
history isComplete.       "false if some writes may be missing"
```

Write numbers order all writes of one recorder, across objects and fields.

| Scope | Covers |
| --- | --- |
| `recordClass:` | the instance variables the class declares, wherever they are written, subclasses included |
| `recordHierarchyOf:` | the same, for the class and all its subclasses |
| `recordPackage:` | the same, for every class defined in the package |

## How it records

- **Ordinary instance variables** get a MetaLink before every assignment while the recorder runs. The class definition does not change.
- **`ValueHistorySlot`** is for a variable you want ready to record at any time: `#balance => ValueHistorySlot`. It also catches reflective writes through the slot.

Both write to one bounded log. It keeps the last 65,536 writes unless you set `capacity:`, and holds the objects strongly until `clear`.

## Limits

- Only assignments are recorded. Adding to a collection held by a field is not a write to that field.
- Values are kept by reference, so an object that was modified later shows its present state.
- `instVarAt:put:`, `become:` and writes by primitives are not seen.
- Redefining a class during the recording ends the recording of its variables, and `isComplete` answers false.
- Variables with other special slots are skipped and listed by `skippedSlots`.
- Do not record the compiler, Reflectivity or the kernel collections: the instrumentation relies on them.
