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

The recorder makes these collections read-only, so that the VM reports each write, and then does the write itself. This costs much more per change than recording an assignment. While recording, `isReadOnlyObject` answers true for them, `become:` fails, and a write to them through `MirrorPrimitives` raises an exception.

## How it records

- **Ordinary instance variables** get a MetaLink before every assignment while the recorder runs. The class definition does not change.
- **`ValueHistorySlot`** is for a variable you want ready to record at any time: `#balance => ValueHistorySlot`. It also catches reflective writes through the slot.

A slot costs something on every write even when no recorder runs, so prefer MetaLinks for variables you only record now and then.

Both write to one bounded log. It keeps the last 65,536 writes unless you set `capacity:`, and holds the objects strongly until `clear`.

## Limits

- Without `recordContents`, adding to a collection held by a field is not a change.
- Changes inside other objects that a field holds are not followed: record their class instead.
- Values are kept by reference, so an object that was modified later shows its present state.
- `instVarAt:put:`, `become:` and writes by primitives are not seen.
- Redefining a class during the recording ends the recording of its variables, and `isComplete` answers false.
- Variables with other special slots are skipped and listed by `skippedSlots`.
- Do not record the compiler, Reflectivity or the kernel collections: the instrumentation relies on them.
