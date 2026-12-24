"
I test messages that write many times to a tracked collection. After a few writes the collection is made writable until the message ends, however it ends.
"
Class {
	#name : 'ValueHistoryWindowTest',
	#superclass : 'TestCase',
	#instVars : [
		'recorder',
		'cart'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistoryWindowTest >> assertProtected: aCollection [
	"All parts are, and the next change is recorded"

	| count |
	self assert: (self partsOf: aCollection) allSatisfy: [ :each |
		each isReadOnlyObject ].
	count := self changes size.
	aCollection isDictionary
		ifTrue: [ aCollection at: #afterwards put: 1 ]
		ifFalse: [ aCollection add: 0 ].
	self assert: self changes size equals: count + 1
]

{ #category : 'helpers' }
ValueHistoryWindowTest >> assert: aCollection allSatisfy: aBlock [

	self assert: (aCollection allSatisfy: aBlock)
]

{ #category : 'helpers' }
ValueHistoryWindowTest >> changes [

	^ (recorder historyOf: cart field: #items) contentChanges
]

{ #category : 'helpers' }
ValueHistoryWindowTest >> listOf: anInteger [
	"In descending order"

	^ OrderedCollection withAll: (anInteger to: 1 by: -1)
]

{ #category : 'helpers' }
ValueHistoryWindowTest >> partsOf: aCollection [

	| storage |
	storage := aCollection instVarNamed: 'array'.
	^ {
		  aCollection.
		  storage } , (aCollection isDictionary
		   ifTrue: [ storage reject: [ :each | each isNil ] ]
		   ifFalse: [ #(  ) ])
]

{ #category : 'helpers' }
ValueHistoryWindowTest >> returnFromSorting: aCollection [

	| count |
	count := 0.
	aCollection sort: [ :a :b |
		(count := count + 1) = 60 ifTrue: [ ^ #left ].
		a <= b ].
	^ #sorted
]

{ #category : 'running' }
ValueHistoryWindowTest >> setUp [

	super setUp.
	recorder := ValueHistoryRecorder new.
	recorder recordClass: ValueHistoryTestCart.
	recorder recordContents.
	cart := ValueHistoryTestCart new
]

{ #category : 'running' }
ValueHistoryWindowTest >> tearDown [

	recorder isRecording ifTrue: [ recorder stop ].
	super tearDown
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testAssignmentsInsideExpressions [
	"The first calls run in the interpreter, the later ones as machine code. The VM continues differently in each."

	| list plain |
	plain := ValueHistoryTestList new.
	list := ValueHistoryTestList new.
	cart items: list.
	recorder start.
	100 timesRepeat: [
		self
			assert: (list markInAnArgument: true)
			equals: (plain markInAnArgument: true).
		self
			assert: (list markInArray: 5)
			equals: (plain markInArray: 5).
		self
			assert: (list markInALoop: 10)
			equals: (plain markInALoop: 10).
		self
			assert: (list markInBlock: 7)
			equals: (plain markInBlock: 7).
		self assert: (list markOnly: 3) identicalTo: list.
		self assert: (list instVarNamed: 'mark') equals: 3 ]
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testBlockThatChangesAnotherTrackedCollection [
	"The other collection stays protected while the first one can be written"

	| other seen |
	other := OrderedCollection new.
	cart items: (self listOf: 100).
	seen := ValueHistoryTestCart new items: other; yourself.
	recorder recordDuring: [
		cart items sort: [ :a :b |
			other size < 80 ifTrue: [ other add: a ].
			a <= b ].
		self assertProtected: cart items ].
	self assert: self changes size equals: 2.
	self assert: self changes first operation selector equals: #sort:.
	self
		assert: (recorder historyOf: seen field: #items) contentChanges size
		equals: 80
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testBlockThatChangesTheSameCollection [
	"Its changes count as part of the message it was given to, once the collection is writable"

	| last |
	cart items: (self listOf: 100).
	recorder recordDuring: [
		| count |
		count := 0.
		cart items sort: [ :a :b |
			(count := count + 1) = 200 ifTrue: [ cart items add: 1000 ].
			a <= b ].
		self assertProtected: cart items ].
	self assert: self changes size equals: 2.
	last := self changes first operation.
	self assert: last selector equals: #sort:.
	self assert: last sizeAfter equals: 101
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testDictionaryFilledByOneMessage [
	"The new associations and the new array are protected afterwards"

	| dictionary |
	dictionary := Dictionary newFrom: { (#a -> 1) }.
	cart items: dictionary.
	recorder recordDuring: [
		dictionary addAll:
			(((1 to: 100) collect: [ :i | i -> i ]) as: Dictionary).
		self assert: self changes size equals: 1.
		self assert: self changes first operation sizeAfter equals: 101.
		(dictionary associationAt: 50) value: 0.
		self assert: self changes size equals: 2.
		self assertProtected: dictionary ].
	self assert: (self partsOf: dictionary) allSatisfy: [ :each |
		each isReadOnlyObject not ]
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testErrorInsideAMessage [

	| count |
	count := 0.
	cart items: (self listOf: 100).
	recorder recordDuring: [
		self
			should: [
				cart items sort: [ :a :b |
					(count := count + 1) = 60 ifTrue: [ ZeroDivide signal ].
					a <= b ] ]
			raise: ZeroDivide.
		self assert: self changes size equals: 1.
		self assertProtected: cart items ].
	self deny: cart items isReadOnlyObject
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testGarbageCollectionInsideAMessage [
	"The tracked collection knows its message only weakly"

	| count |
	count := 0.
	cart items: (self listOf: 20).
	recorder recordDuring: [
		cart items sort: [ :a :b |
			(count := count + 1) <= 12 ifTrue: [ Smalltalk garbageCollect ].
			a <= b ].
		self assertProtected: cart items ].
	self
		assert: (self changes collect: [ :each | each operation selector ])
		equals: #( sort: add: )
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testModificationForbiddenIsUnchangedForOtherObjects [
	"An object that the program protected itself, not in a tracked collection"

	| account |
	account := ValueHistoryTestAccount new.
	account beReadOnlyObject.
	recorder recordDuring: [
		self should: [ account balance: 1 ] raise: ModificationForbidden.
		self assert: account balance equals: 0.
		[ account balance: 2 ]
			on: ModificationForbidden
			do: [ :error |
				account beWritableObject.
				error retryModification.
				error resume ].
		self assert: account balance equals: 2 ]
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testProcessTerminatedInsideAMessage [

	| process inside |
	inside := Semaphore new.
	cart items: (self listOf: 100).
	recorder recordDuring: [
		| count |
		count := 0.
		process := [
		           cart items sort: [ :a :b |
			           (count := count + 1) = 60 ifTrue: [
				           inside signal.
				           Semaphore new wait ].
			           a <= b ] ] fork.
		inside wait.
		self deny: cart items isReadOnlyObject.
		process terminate.
		self assert: self changes size equals: 1.
		self assertProtected: cart items ].
	self deny: cart items isReadOnlyObject
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testRandomOperationsBehaveAsUnrecorded [

	| random sequence hashed keyed |
	random := Random seed: 15.
	sequence := {
		            [ :c :i | c add: i ].
		            [ :c :i | c addFirst: i ].
		            [ :c :i | c addAll: (1 to: i) ].
		            [ :c :i | c removeFirst ].
		            [ :c :i | c removeLast ].
		            [ :c :i | c remove: i ].
		            [ :c :i | c at: i put: 0 ].
		            [ :c :i | c add: i beforeIndex: 2 ].
		            [ :c :i | c removeAllSuchThat: [ :each | each = i ] ].
		            [ :c :i | c sort: [ :a :b | a > b ] ].
		            [ :c :i | c sort: [ :a :b | a / (b - i) > 0 ] ].
		            [ :c :i | c removeAll ] }.
	hashed := {
		          [ :c :i | c add: i ].
		          [ :c :i | c remove: i ].
		          [ :c :i | c addAll: (1 to: i * 2) ].
		          [ :c :i | c removeAllSuchThat: [ :each | each > i ] ].
		          [ :c :i | c rehash ].
		          [ :c :i | c removeAll ] }.
	keyed := {
		         [ :c :i | c at: i put: i * i ].
		         [ :c :i | c at: i ifAbsentPut: [ 3 ] ].
		         [ :c :i | c removeKey: i ].
		         [ :c :i | (c associationAt: i) value: 0 ].
		         [ :c :i |
		         c addAll:
			         (((1 to: i) collect: [ :k | k -> 1 ]) as: Dictionary) ].
		         [ :c :i | c keysAndValuesRemove: [ :key :value | key < i ] ].
		         [ :c :i | c rehash ].
		         [ :c :i | c removeAll ] }.
	{
		(OrderedCollection -> sequence).
		(Set -> hashed).
		(Dictionary -> keyed).
		(IdentityDictionary -> keyed) } do: [ :each |
		| plain tracked |
		plain := each key new.
		tracked := each key new.
		cart items: tracked.
		recorder recordDuring: [
			500 timesRepeat: [
				| operation number results |
				operation := each value at:
					             (random nextInteger: each value size).
				number := random nextInteger: 30.
				results := {
					           plain.
					           tracked } collect: [ :collection |
					           [ operation value: collection value: number ]
						           on: Error
						           do: [ :error | error class ] ].
				self
					assert: results last printString
					equals: results first printString.
				self assert: tracked printString equals: plain printString.
				self
					assert: (self partsOf: tracked)
					allSatisfy: [ :part | part isReadOnlyObject ] ] ].
		self
			assert: self changes last operation sizeAfter
			equals: tracked size ]
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testRemoveInTheMiddleIsOneChange [

	| operation |
	cart items: (self listOf: 1000).
	recorder recordDuring: [
		cart items remove: 500.
		self assertProtected: cart items ].
	self assert: self changes size equals: 2.
	operation := self changes first operation.
	self assert: operation printString equals: 'remove: 500 (size 1000 -> 999)'
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testRestartInsideAMessage [
	"The end of the message must not disturb the new recording"

	| count |
	count := 0.
	cart items: (self listOf: 100).
	recorder start.
	cart items sort: [ :a :b |
		(count := count + 1) = 60 ifTrue: [
			recorder
				stop;
				start ].
		a <= b ].
	self assert: cart items first equals: 1.
	self assertProtected: cart items.
	recorder stop.
	self assert: (self partsOf: cart items) allSatisfy: [ :each |
		each isReadOnlyObject not ]
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testReturnFromABlockInsideAMessage [

	cart items: (self listOf: 100).
	recorder recordDuring: [
		self
			assert: (self returnFromSorting: cart items)
			equals: #left.
		self assert: self changes size equals: 1.
		self assertProtected: cart items ].
	self deny: cart items isReadOnlyObject
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testStopInsideAMessage [

	| count |
	count := 0.
	cart items: (self listOf: 100).
	recorder start.
	cart items sort: [ :a :b |
		(count := count + 1) = 60 ifTrue: [ recorder stop ].
		a <= b ].
	self assert: cart items first equals: 1.
	self assert: (self partsOf: cart items) allSatisfy: [ :each |
		each isReadOnlyObject not ].
	self assert: self changes size equals: 1.
	self
		assert: (Object >> #attemptToAssign:withIndex:) class
		identicalTo: CompiledMethod
]

{ #category : 'tests' }
ValueHistoryWindowTest >> testTrackedCollectionsCanBeCollected [

	| probes |
	probes := WeakArray new: 20.
	recorder capacity: 1.
	recorder start.
	1 to: 20 do: [ :i |
		probes at: i put: (OrderedCollection withAll: #( 3 2 1 5 4 )).
		cart items: (probes at: i).
		cart addItem: i.
		cart items sort ].
	cart items: nil.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	self assert: (probes occurrencesOf: nil) >= 19
]
