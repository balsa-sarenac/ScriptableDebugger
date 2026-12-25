"
I test the code that a ValueHistorySlot generates for assignments. I compile the same methods in a class with recording slots and in a class with ordinary variables, and compare what they do.
"
Class {
	#name : 'ValueHistorySlotWriteTest',
	#superclass : 'TestCase',
	#instVars : [
		'recorder',
		'slotClass',
		'plainClass'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistorySlotWriteTest >> assertSame: aBlock [
	"The block gets a new object, and must answer the same and leave the same state in it for both classes, while the recorder runs and while it does not. Answers the object that was recorded."

	| expected object |
	object := plainClass new.
	expected := { (aBlock value: object). (self stateOf: object) }.
	object := slotClass new.
	self
		assert: { (aBlock value: object). (self stateOf: object) }
		equals: expected.
	object := slotClass new.
	self
		assert: {
				(recorder recordDuring: [ aBlock value: object ]).
				(self stateOf: object) }
		equals: expected.
	^ object
]

{ #category : 'helpers' }
ValueHistorySlotWriteTest >> compile: aString [

	plainClass compile: aString.
	slotClass compile: aString
]

{ #category : 'helpers' }
ValueHistorySlotWriteTest >> newClass: aName superclass: aClass slots: anArray [

	^ self class classInstaller make: [ :builder |
		  builder
			  name: aName;
			  superclass: aClass;
			  slots: anArray;
			  package: 'Sindarin-ValueHistory-Temporary' ]
]

{ #category : 'helpers' }
ValueHistorySlotWriteTest >> randomExpression: aRandom depth: anInteger [

	| next kind |
	kind := anInteger = 0
		        ifTrue: [ aRandom nextInteger: 4 ]
		        ifFalse: [ aRandom nextInteger: 11 ].
	next := [ self randomExpression: aRandom depth: anInteger - 1 ].
	kind <= 3 ifTrue: [ ^ #( 'a' 'b' 'c' ) at: kind ].
	kind = 4 ifTrue: [ ^ (aRandom nextInteger: 9) printString ].
	kind <= 7 ifTrue: [
		^ '(' , (#( 'a' 'b' 'c' ) at: kind - 4) , ' := ' , next value , ')' ].
	kind = 8 ifTrue: [
		^ '(' , next value , ' + ' , next value , ' \\ 1000)' ].
	kind = 9 ifTrue: [ ^ '[ ' , next value , ' ] value' ].
	kind = 10 ifTrue: [
		^ '(' , next value , ' > ' , next value , ' ifTrue: [ ' , next value
		  , ' ] ifFalse: [ ' , next value , ' ])' ].
	^ '(#( 1 2 ) inject: ' , next value , ' into: [ :x' , anInteger asString
	  , ' :y' , anInteger asString , ' | ' , next value , ' + y'
	  , anInteger asString , ' \\ 1000 ])'
]

{ #category : 'running' }
ValueHistorySlotWriteTest >> setUp [

	super setUp.
	recorder := ValueHistoryRecorder new.
	plainClass := self
		              newClass: #ValueHistoryTemporaryPlain
		              superclass: Object
		              slots: #( a b c ).
	slotClass := self
		             newClass: #ValueHistoryTemporarySlots
		             superclass: Object
		             slots: {
				             (#a => ValueHistorySlot).
				             (#b => ValueHistorySlot).
				             #c }.
	self compile: 'initialize a := 1. b := 2. c := 3'.
	self compile: 'a ^ a'.
	self compile: 'a: x a := x'.
	recorder recordClass: slotClass
]

{ #category : 'helpers' }
ValueHistorySlotWriteTest >> stateOf: anObject [

	^ #( a b c ) collect: [ :each | anObject instVarNamed: each ]
]

{ #category : 'running' }
ValueHistorySlotWriteTest >> tearDown [

	recorder isRecording ifTrue: [ recorder stop ].
	{ slotClass. plainClass } do: [ :each |
		each withAllSubclasses reversed do: [ :class |
			class removeFromSystem ] ].
	self packageOrganizer removePackage: 'Sindarin-ValueHistory-Temporary'.
	super tearDown
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testAssignmentsInBlocksAndLoops [

	| object |
	self compile: 'run: n
	| add |
	add := [ :x | [ a := a + x ] value ].
	1 to: n do: [ :i | b := i. add value: b ].
	#( 5 6 ) do: [ :each | c := a := each ].
	[ a > 0 ] whileTrue: [ a := a - 1 ].
	^ [ b := a ] value'.
	object := self assertSame: [ :each | each perform: #run: with: 3 ].
	self
		assert:
			(((recorder historyOf: object field: #a) writes collect: [
				  :each | each newValue ]) first: 5)
		equals: #( 2 4 7 5 6 ).
	self
		assert: ((recorder historyOf: object field: #b) writes collect: [
				 :each | each site line ])
		equals: #( 4 4 4 7 )
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testAssignmentsInExpressions [

	| object writes |
	self compile: 'run
	| s |
	s := OrderedCollection new.
	s add: (a := 5) + (b := a + 1) + (a := a * 2); add: (b := nil); add: (c := a := 7); yourself.
	^ s asArray , { (a := true) ifTrue: [ b := 1 ] ifFalse: [ b := 2 ]. a }'.
	object := self assertSame: [ :each | each perform: #run ].
	writes := (recorder historyOf: object) writes.
	self
		assert: (writes collect: [ :each |
				 {
					 each field.
					 each oldValue.
					 each newValue } ])
		equals: {
				{ #a. 1. 5 }.
				{ #b. 2. 6 }.
				{ #a. 5. 10 }.
				{ #b. 6. nil }.
				{ #a. 10. 7 }.
				{ #c. 3. 7 }.
				{ #a. 7. true }.
				{ #b. nil. 1 } }
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testContentsOfACollection [
	"Changes inside a collection that the slot held before the start, and inside ones it got from an assignment and from a reflective write"

	| first second third object |
	slotClass compile: 'add: x a add: x'.
	first := OrderedCollection with: 0.
	second := OrderedCollection new.
	third := OrderedCollection new.
	object := slotClass new.
	object perform: #a: with: first.
	recorder recordContents.
	recorder recordDuring: [
		object perform: #add: with: 1.
		object perform: #a: with: second.
		object perform: #add: with: 2.
		(slotClass slotNamed: #a) write: third to: object.
		object perform: #add: with: 3.
		first add: 4 ].
	object perform: #add: with: 5.
	self
		assert:
			((recorder historyOf: object field: #a) contentChanges collect: [
				 :each | each operation printString ])
		equals:
			#( 'add: 1 (size 1 -> 2)' 'add: 2 (size 0 -> 1)'
			   'add: 3 (size 0 -> 1)' ).
	self
		assert: (recorder historyOf: object field: #a) writes size
		equals: 2.
	self assert: (recorder historyOf: object field: #a) isComplete.
	self assert: { first. second. third } equals: {
			(OrderedCollection with: 0 with: 1 with: 4).
			(OrderedCollection with: 2).
			(OrderedCollection with: 3 with: 5) }.
	self deny: ({ first. second. third } anySatisfy: [ :each |
			 each isReadOnlyObject ])
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testCopiedSlotDoesNotRecord [

	| copy object |
	object := slotClass new.
	recorder start.
	copy := (slotClass slotNamed: #a) copy.
	copy write: 8 to: object.
	recorder stop.
	self assert: (object instVarNamed: #a) equals: 8.
	self assertEmpty: (recorder historyOf: object field: #a) writes.
	self
		deny: copy targetVariable
		identicalTo: (slotClass slotNamed: #a) targetVariable
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testFirstAndManyWritesOfAMethod [
	"The first runs are interpreted, the later ones use machine code"

	| object |
	object := slotClass new.
	Smalltalk vm voidCogVMState.
	recorder recordDuring: [
		1 to: 5000 do: [ :i | object perform: #a: with: i ] ].
	self
		assert: ((recorder historyOf: object field: #a) writes collect: [
				 :each | each newValue ])
		equals: (1 to: 5000) asArray.
	Smalltalk vm voidCogVMState.
	1 to: 5000 do: [ :i | object perform: #a: with: i ].
	self assert: (object perform: #a) equals: 5000.
	self
		assert: (recorder historyOf: object field: #a) writes size
		equals: 5000
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testManyWritesInOneMethod [
	"More literals and longer jumps than the short bytecodes can encode"

	| object |
	self compile: (String streamContents: [ :stream |
			 stream nextPutAll: 'run: x'.
			 1 to: 300 do: [ :i |
				 stream
					 cr;
					 nextPutAll: 'x > ';
					 print: i;
					 nextPutAll: ' ifTrue: [ a := b := ';
					 print: i + 1000;
					 nextPutAll: ' ].' ].
			 stream nextPutAll: ' ^ a' ]).
	object := self assertSame: [ :each | each perform: #run: with: 200 ].
	self
		assert: ((recorder historyOf: object field: #a) writes collect: [
				 :each | each site line ])
		equals: (2 to: 200) asArray
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testRandomMethods [

	| random writes |
	random := Random seed: 42.
	1 to: 60 do: [ :i |
		| source object |
		source := String streamContents: [ :stream |
			          stream nextPutAll: 'run'.
			          6 timesRepeat: [
				          stream
					          cr;
					          nextPutAll:
						          (#( 'a' 'b' 'c' ) atRandom: random);
					          nextPutAll: ' := ';
					          nextPutAll:
						          (self randomExpression: random depth: 3);
					          nextPut: $. ].
			          stream nextPutAll: ' ^ { a. b. c }' ].
		self compile: source.
		object := self assertSame: [ :each | each perform: #run ].
		#( a b ) with: #( 1 2 ) do: [ :field :initial |
			writes := (recorder historyOf: object field: field) writes.
			"Each write starts from what the one before it left"
			writes inject: initial into: [ :value :each |
				self assert: each oldValue identicalTo: value.
				each newValue ].
			self
				assert: (writes
						 ifEmpty: [ initial ]
						 ifNotEmpty: [ writes last newValue ])
				identicalTo: (object instVarNamed: field) ].
		recorder clear ]
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testReadOnlyObject [
	"The same error as for an ordinary variable. A handler can allow the write and retry it."

	self compile: 'run a := 9. ^ a'.
	{ plainClass. slotClass } do: [ :class |
		recorder recordDuring: [
			| object |
			object := class new.
			object beReadOnlyObject.
			self should: [ object perform: #run ] raise: ModificationForbidden.
			self assert: (object perform: #a) equals: 1.
			self
				assert: ([ object perform: #run ]
						 on: ModificationForbidden
						 do: [ :error |
							 object beWritableObject.
							 error retryModification ])
				equals: 9.
			self assert: (object perform: #a) equals: 9.
			class = slotClass ifTrue: [
				self
					assert: ((recorder historyOf: object field: #a) writes
							 last: 2) size
					equals: 2 ] ] ]
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testRedefinedClassWhileRecording [
	"Whether the class keeps its slot or gets a new one, the history must not claim to be complete when it is not"

	| object history writes |
	object := slotClass new.
	recorder start.
	object perform: #a: with: 5.
	slotClass addInstVarNamed: 'd'.
	object perform: #a: with: 6.
	recorder stop.
	object perform: #a: with: 7.
	history := recorder historyOf: object field: #a.
	"Pharo moves the instances to the new class with reflective writes"
	writes := history writes select: [ :each | each site notNil ].
	self assert: (object perform: #a) equals: 7.
	self assert: writes first newValue equals: 5.
	self
		assert: history isComplete
		equals: writes last newValue = 6.
	self
		assert: writes size
		equals: (history isComplete
				 ifTrue: [ 2 ]
				 ifFalse: [ 1 ])
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testReflectiveWrite [

	| object |
	object := slotClass new.
	self
		assert: (recorder recordDuring: [
				 (slotClass slotNamed: #a) write: 8 to: object ])
		equals: 8.
	(slotClass slotNamed: #a) write: 9 to: object.
	self assert: (object perform: #a) equals: 9.
	self
		assert: (recorder historyOf: object field: #a) writes size
		equals: 1
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testSimulatedExecution [
	"As the debugger runs it"

	| object |
	self compile: 'run: n 1 to: n do: [ :i | a := b := a + i ]. ^ [ a := a * 2 ] value'.
	object := self assertSame: [ :each |
		          Context runSimulated: [ each perform: #run: with: 4 ] ].
	self
		assert: (recorder historyOf: object) writes size
		equals: 9
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testSourceAndDefinitionDoNotShowTheRecording [

	| method |
	recorder start.
	self
		assert: (slotClass definitionString includesSubstring:
				 '#a => ValueHistorySlot').
	method := slotClass >> #a:.
	self assert: method sourceCode equals: 'a: x a := x'.
	self assert: method ast formattedCode equals:
		(plainClass >> #a:) ast formattedCode.
	"Every bytecode belongs to a part of the source"
	method symbolicBytecodes do: [ :each |
		self assert: (method sourceNodeForPC: each offset) notNil ].
	self assertCollection: (slotClass slotNamed: #a) usingMethods
		includesAll: { method }.
	self assert: method referencedClasses isEmpty
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testStartAndStopFromAnotherProcess [
	"Every write is either recorded completely or not at all"

	| object switcher isDone writes |
	self compile: 'run: n 1 to: n do: [ :i | a := i. b := a ]'.
	object := slotClass new.
	recorder capacity: 1048576.
	isDone := false.
	switcher := [
	            [ isDone ] whileFalse: [
		            recorder start.
		            1 milliSecond wait.
		            recorder stop.
		            1 milliSecond wait ] ] forkAt:
		            Processor activePriority + 1.
	[ object perform: #run: with: 1000000 ] ensure: [ isDone := true ].
	[ switcher isTerminated ] whileFalse: [ 1 milliSecond wait ].
	self assert: (self stateOf: object) equals: #( 1000000 1000000 3 ).
	writes := (recorder historyOf: object) writes.
	self assert: writes isNotEmpty.
	self assert: writes size < 2000000.
	writes do: [ :each |
		each newValue > 1 ifTrue: [
			self assert: each oldValue equals: each newValue - 1 ] ]
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testStartAndStopInsideARunningMethod [

	| object |
	self compile:
		'first: x second: y a := 10. x value. a := 11. y value. a := 12'.
	object := slotClass new.
	object
		perform: #first:second:
		with: [ recorder start ]
		with: [ recorder stop ].
	self
		assert: ((recorder historyOf: object field: #a) writes collect: [
				 :each | each newValue ])
		equals: #( 11 ).
	self assert: (object perform: #a) equals: 12
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testStartDoesNotRecompile [

	| method |
	method := slotClass >> #a:.
	recorder start.
	self assert: slotClass >> #a: identicalTo: method
]

{ #category : 'tests' }
ValueHistorySlotWriteTest >> testSubclassWithItsOwnSlot [

	| subclass object |
	subclass := self
		            newClass: #ValueHistoryTemporarySlotsChild
		            superclass: slotClass
		            slots: { (#d => ValueHistorySlot) }.
	subclass compile: 'run a := d := b := 4'.
	object := subclass new.
	recorder recordDuring: [ object perform: #run ].
	self
		assert: ((recorder historyOf: object) writes collect: [ :each |
				 {
					 each field.
					 each oldValue.
					 each site methodClass } ])
		equals: {
				{ #b. 2. subclass }.
				{ #a. 1. subclass } }.
	recorder clear.
	recorder recordClass: subclass.
	recorder recordDuring: [ object perform: #run ].
	self
		assert: ((recorder historyOf: object) writes collect: [ :each |
				 each field ])
		equals: #( b d a )
]
