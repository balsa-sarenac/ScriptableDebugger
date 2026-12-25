"Benchmark of the value-history recorder.

	pharo --headless some.image st --quit benchmarks/valuehistory.st

The image needs the baseline SindarinValueHistory. Every case runs 3 warm-up rounds and 9 measured rounds, each on fresh data and after a full GC. Printed is the median time per operation, unrecorded and recorded with #recordContents. Compare only numbers from the same machine."

| out median measure case recorder cart account rounds warmUp row us |
out := Stdio stdout.
rounds := 9.
warmUp := 3.
median := [ :numbers | numbers sorted at: numbers size + 1 // 2 ].
us := [ :number | (number printShowingDecimalPlaces: 3) padLeftTo: 11 ].

"setUp gives the data for one round, body gets it and does n operations"
measure := [ :n :setUp :body |
	| times |
	times := OrderedCollection new.
	1 to: warmUp + rounds do: [ :round |
		| data start time |
		data := setUp value.
		Smalltalk garbageCollect.
		start := Time microsecondClockValue.
		body value: data.
		time := Time microsecondClockValue - start.
		round > warmUp ifTrue: [ times add: time / n ] ].
	(median value: times) asFloat ].

row := [ :name :plain :recorded |
	out << (name padRightTo: 44) << (us value: plain) << (us value: recorded); lf; flush ].

"The data of a round is put in the recorded field, unless the name of the case begins with 'untracked'"
case := [ :name :n :setUp :body |
	| plain recorded isTracked |
	isTracked := (name beginsWith: 'untracked') not.
	recorder := ValueHistoryRecorder new.
	recorder recordClass: ValueHistoryTestCart.
	recorder recordClass: ValueHistoryTestAccount.
	recorder recordContents.
	cart := ValueHistoryTestCart new.
	account := ValueHistoryTestAccount new.
	plain := measure value: n value: [ | data | data := setUp value. isTracked ifTrue: [ cart items: data ]. data ] value: body.
	recorder start.
	[ recorded := measure value: n value: [ | data | recorder clear. data := setUp value. isTracked ifTrue: [ cart items: data ]. data ] value: body ]
		ensure: [ recorder stop. cart items: nil ].
	row value: name value: plain value: recorded ].

out << ('microseconds per operation' padRightTo: 44) << ('unrecorded' padLeftTo: 11) << ('recorded' padLeftTo: 11); lf.

"Assignments"
case value: 'assignment' value: 200000 value: [ nil ] value: [ :x | 1 to: 200000 do: [ :i | account balance: i ] ].
case value: 'assignment of a new object' value: 200000 value: [ nil ] value: [ :x | 1 to: 200000 do: [ :i | account balance: Object new ] ].

"Tracked collections"
case value: 'OrderedCollection add:' value: 20000 value: [ OrderedCollection new ] value: [ :list | 1 to: 20000 do: [ :i | list add: i ] ].
case value: 'new list in the field, then 5 add:' value: 4000 value: [ nil ] value: [ :x | 1 to: 4000 do: [ :i | | list | list := OrderedCollection new. cart items: list. 1 to: 5 do: [ :j | list add: j ] ] ].
case value: 'OrderedCollection removeFirst' value: 20000 value: [ OrderedCollection withAll: (1 to: 20000) ] value: [ :list | 1 to: 20000 do: [ :i | list removeFirst ] ].
case value: 'OrderedCollection at:put:' value: 20000 value: [ OrderedCollection withAll: (1 to: 1000) ] value: [ :list | 1 to: 20000 do: [ :i | list at: i \\ 1000 + 1 put: i ] ].
case value: 'remove: in the middle of 1000' value: 100 value: [ OrderedCollection withAll: (1 to: 1000) ] value: [ :list | 451 to: 550 do: [ :i | list remove: i ] ].
case value: 'remove: in the middle of 10000' value: 20 value: [ OrderedCollection withAll: (1 to: 10000) ] value: [ :list | 4991 to: 5010 do: [ :i | list remove: i ] ].
case value: 'sort of 1000' value: 5 value: [ OrderedCollection withAll: ((1 to: 1000) collect: [ :i | i * 7919 \\ 1009 ]) ] value: [ :list | list sort: [ :a :b | a < b ]; sort: [ :a :b | a > b ]; sort: [ :a :b | a < b ]; sort: [ :a :b | a > b ]; sort: [ :a :b | a < b ] ].
case value: 'addAll: of 1000' value: 20 value: [ OrderedCollection new ] value: [ :list | 20 timesRepeat: [ list addAll: (1 to: 1000) ] ].
case value: 'Array at:put:' value: 20000 value: [ Array new: 1000 ] value: [ :array | 1 to: 20000 do: [ :i | array at: i \\ 1000 + 1 put: i ] ].
case value: 'Dictionary at:put: new key' value: 20000 value: [ Dictionary new ] value: [ :dict | 1 to: 20000 do: [ :i | dict at: i put: i ] ].
case value: 'Dictionary at:put: existing key' value: 20000 value: [ | d | d := Dictionary new. 1 to: 1000 do: [ :i | d at: i put: 0 ]. d ] value: [ :dict | 1 to: 20000 do: [ :i | dict at: i \\ 1000 + 1 put: i ] ].
case value: 'Dictionary removeKey:' value: 1000 value: [ | d | d := Dictionary new. 1 to: 1000 do: [ :i | d at: i put: 0 ]. d ] value: [ :dict | 1 to: 1000 do: [ :i | dict removeKey: i ] ].
case value: 'Set add: new element' value: 20000 value: [ Set new ] value: [ :set | 1 to: 20000 do: [ :i | set add: i ] ].
case value: 'Cart addItem: (add: + 1 assignment)' value: 20000 value: [ OrderedCollection new ] value: [ :list | 1 to: 20000 do: [ :i | cart addItem: i ] ].

"Collections that are not tracked, while contents are recorded"
case value: 'untracked OrderedCollection add:' value: 200000 value: [ OrderedCollection new ] value: [ :list | 1 to: 200000 do: [ :i | list add: i ] ].
case value: 'untracked Dictionary at:put: existing' value: 200000 value: [ | d | d := Dictionary new. 1 to: 1000 do: [ :i | d at: i put: 0 ]. d ] value: [ :dict | 1 to: 200000 do: [ :i | dict at: i \\ 1000 + 1 put: i ] ].

"Start and stop, with 1000 carts that hold a list of 100"
[ | carts startTimes stopTimes |
carts := (1 to: 1000) collect: [ :i | ValueHistoryTestCart new items: (OrderedCollection withAll: (1 to: 100)); yourself ].
#( false true ) do: [ :withContents |
	startTimes := OrderedCollection new.
	stopTimes := OrderedCollection new.
	1 to: warmUp + rounds do: [ :round |
		| r start middle |
		r := ValueHistoryRecorder new.
		r recordClass: ValueHistoryTestCart.
		withContents ifTrue: [ r recordContents ].
		Smalltalk garbageCollect.
		start := Time microsecondClockValue.
		r start.
		middle := Time microsecondClockValue.
		r stop.
		round > warmUp ifTrue: [
			startTimes add: middle - start.
			stopTimes add: Time microsecondClockValue - middle ] ].
	out << 'start / stop in ms, 1000 carts' << (withContents ifTrue: [ ', contents: ' ] ifFalse: [ ': ' ])
		<< ((median value: startTimes) / 1000.0 printShowingDecimalPlaces: 1) << ' / '
		<< ((median value: stopTimes) / 1000.0 printShowingDecimalPlaces: 1); lf ].
carts size ] value.
out flush.
