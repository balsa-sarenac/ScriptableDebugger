"What the parts of recording one write cost, each timed alone, in microseconds.

	pharo --headless some.image st --quit benchmarks/valuehistory-parts.st

The cost of the empty loop is subtracted. Medians of 9 rounds."

| out time show empty array object cls link trapNode exc ctx mutex weak keys log slot method site account context template assoc list strong |
out := Stdio stdout.
time := [ :n :body |
	| times |
	times := (1 to: 12) collect: [ :round |
		| start |
		Smalltalk garbageCollect.
		start := Time microsecondClockValue.
		body value: n.
		Time microsecondClockValue - start / n ].
	((times allButFirst: 3) sorted at: 5) asFloat ].
empty := time value: 1000000 value: [ :n | 1 to: n do: [ :i | object := i ] ].
show := [ :name :n :body |
	out << (name padRightTo: 56) << ((((time value: n value: body) - empty) printShowingDecimalPlaces: 3) padLeftTo: 9); lf; flush ].

array := Array new: 10.
account := ValueHistoryTestAccount new.
assoc := 1 -> 2.
cls := ValueHistoryTestAccount.
slot := cls slotNamed: #balance.
log := ValueHistoryLog new.

out << '-- writes that trap'; lf.
trapNode := (ProtoObject >> #modificationForbiddenFor:index:value:) ast.
link := MetaLink new metaObject: [ :v | v ]; selector: #value:; arguments: { OCVariableNode named: 'value' }; control: #instead; yourself.
link arguments: #( #object ).
trapNode link: link.
array setIsReadOnlyObject: true. assoc setIsReadOnlyObject: true.
array at: 1 put: 1.
show value: 'Array at:put: trap, empty handler' value: 100000 value: [ :n | 1 to: n do: [ :i | array at: 1 put: i ] ].
show value: 'Association value: trap, empty handler' value: 100000 value: [ :n | 1 to: n do: [ :i | assoc value: i ] ].
link uninstall.
array setIsReadOnlyObject: false. assoc setIsReadOnlyObject: false.
show value: 'unprotect, write, protect again' value: 1000000 value: [ :n | 1 to: n do: [ :i | array setIsReadOnlyObject: false. array at: 1 put: i. array setIsReadOnlyObject: true ] ].
show value: 'isReadOnlyObject' value: 1000000 value: [ :n | 1 to: n do: [ :i | array isReadOnlyObject ] ].
array setIsReadOnlyObject: false.
show value: 'create the ModificationForbidden' value: 1000000 value: [ :n | 1 to: n do: [ :i | ModificationForbidden for: array at: 1 with: i retrySelector: #at:put: ] ].

out << '-- finding the message and its sender'; lf.
show value: 'thisContext and 5 senders' value: 1000000 value: [ :n | 1 to: n do: [ :i | thisContext sender sender sender sender sender ] ].
show value: 'thisContext and 5 senders, 5 fresh frames' value: 200000 value: [ :n |
	| deep |
	deep := nil.
	deep := [ :k | k = 0 ifTrue: [ thisContext sender sender sender sender sender ] ifFalse: [ deep value: k - 1 ] ].
	1 to: n do: [ :i | deep value: 5 ] ].
method := OrderedCollection >> #addLast:.
show value: 'package name of a method' value: 100000 value: [ :n | 1 to: n do: [ :i | method package name beginsWith: 'Collections-' ] ].
context := [ thisContext ] value.
show value: 'arguments of a context' value: 1000000 value: [ :n | 1 to: n do: [ :i | context arguments ] ].
show value: 'ValueHistoryOperation' value: 1000000 value: [ :n | 1 to: n do: [ :i | ValueHistoryOperation context: context size: 1 ] ].

out << '-- finding the tracked collection'; lf.
mutex := Mutex new.
show value: 'Mutex critical:' value: 1000000 value: [ :n | 1 to: n do: [ :i | mutex critical: [ i ] ] ].
keys := (1 to: 1000) collect: [ :i | Object new ].
weak := WeakIdentityKeyDictionary new.
show value: 'WeakIdentityKeyDictionary at:put: new key' value: 1000 value: [ :n | weak := WeakIdentityKeyDictionary new. keys do: [ :each | weak at: each put: 1 ] ].
show value: 'WeakIdentityKeyDictionary at:ifAbsent:' value: 1000000 value: [ :n | n // 1000 timesRepeat: [ keys do: [ :each | weak at: each ifAbsent: [ nil ] ] ] ].
show value: 'canTrack: an integer' value: 1000000 value: [ :n | 1 to: n do: [ :i | ValueHistoryTrackedCollection canTrack: i ] ].

out << '-- recording'; lf.
show value: 'log add:' value: 1000000 value: [ :n | 1 to: n do: [ :i | log add: account field: #a old: 1 new: i site: nil ] ].
show value: 'log add: of new objects' value: 1000000 value: [ :n | 1 to: n do: [ :i | log add: account field: #a old: 1 new: Object new site: nil ] ].
show value: 'Object new' value: 1000000 value: [ :n | 1 to: n do: [ :i | Object new ] ].
show value: 'slot read:' value: 1000000 value: [ :n | 1 to: n do: [ :i | slot read: account ] ].
show value: 'assignment, no link' value: 1000000 value: [ :n | 1 to: n do: [ :i | account balance: i ] ].
link := MetaLink new metaObject: [ :v | v ]; selector: #value:; arguments: #( newValue ); control: #before; yourself.
cls link: link toVariableNamed: #balance option: #write.
show value: 'assignment, MetaLink to an empty block' value: 1000000 value: [ :n | 1 to: n do: [ :i | account balance: i ] ].
link uninstall.

out << '-- catching the end of a message'; lf.
show value: 'ensure:' value: 1000000 value: [ :n | 1 to: n do: [ :i | [ i ] ensure: [ i ] ] ].
show value: 'Context contextEnsure: + insertSender:' value: 100000 value: [ :n |
	1 to: n do: [ :i | [ thisContext insertSender: (Context contextEnsure: [ i ]). i ] value ] ].
template := Context contextEnsure: [ nil ].
show value: 'copied ensure context, linked in' value: 100000 value: [ :n |
	1 to: n do: [ :i | [ | c me | me := thisContext. c := template shallowCopy. c at: 1 put: [ i ]. c at: 2 put: [ i ]. c privSender: me sender. me privSender: c. i ] value ] ].
out flush.
