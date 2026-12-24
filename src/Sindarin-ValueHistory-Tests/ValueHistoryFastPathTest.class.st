"
I test the methods that the recorder puts into the collection classes while it records contents: what they record, what they leave alone, and that they go away.
"
Class {
	#name : 'ValueHistoryFastPathTest',
	#superclass : 'TestCase',
	#instVars : [
		'recorder',
		'cart'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistoryFastPathTest >> assertKernelIsRestored [

	ValueHistoryFastPath all do: [ :each |
		self deny: each isInstalled.
		self
			assert: (each targetClass compiledMethodAt: each selector)
			identicalTo: each kernelMethod ]
]

{ #category : 'helpers' }
ValueHistoryFastPathTest >> changes [

	^ (recorder historyOf: cart field: #items) contentChanges
]

{ #category : 'helpers' }
ValueHistoryFastPathTest >> factsOf: aBlock on: aCollection fast: aBoolean [
	"Everything that is recorded about the changes, with the fast paths or without"

	recorder clear.
	cart items: aCollection.
	recorder recordDuring: [
		aBoolean ifFalse: [
			ValueHistoryFastPath all do: [ :each | each uninstall ] ].
		aBlock value: aCollection ].
	^ self changes collect: [ :each |
		  {
			  each operation printString.
			  each operation arguments.
			  each operation replacedValue printString.
			  each operation sizeBefore.
			  each operation sizeAfter.
			  each site printString } ]
]

{ #category : 'helpers' }
ValueHistoryFastPathTest >> operations [

	^ self changes collect: [ :each | each operation printString ]
]

{ #category : 'running' }
ValueHistoryFastPathTest >> setUp [

	super setUp.
	recorder := ValueHistoryRecorder new.
	recorder recordClass: ValueHistoryTestCart.
	recorder recordContents.
	cart := ValueHistoryTestCart new
]

{ #category : 'running' }
ValueHistoryFastPathTest >> tearDown [

	recorder isRecording ifTrue: [ recorder stop ].
	super tearDown
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testAllAreInUse [
	"If this fails, the kernel has changed one of the methods. Recording still works, only slower. Compare the new kernel method with the fast path, and then update the hash in its pragma."

	recorder recordDuring: [
		self assertEmpty: (ValueHistoryFastPath all reject: [ :each |
				 each isInstalled ]) ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testChangedKernelMethodIsLeftAlone [
	"The hash does not fit, so the fast path is not used, and the change is found all the same"

	| path hash |
	path := ValueHistoryFastPath all detect: [ :each |
		        each selector = #add: and: [
			        each targetClass = OrderedCollection ] ].
	hash := path instVarNamed: 'kernelHash'.
	[
	path instVarNamed: 'kernelHash' put: hash + 1.
	path instVarNamed: 'method' put: nil.
	cart items: OrderedCollection new.
	recorder recordDuring: [
		self deny: path isInstalled.
		cart addItem: 1 ] ] ensure: [
		path instVarNamed: 'kernelHash' put: hash ].
	self assert: self operations equals: #( 'add: 1 (size 0 -> 1)' ).
	self assertKernelIsRestored
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testCollectionThatTheProgramProtected [
	"Read-only, but not tracked: the program must see its error"

	| list |
	list := OrderedCollection withAll: #( 1 2 ).
	list beReadOnlyObject.
	(list instVarNamed: 'array') beReadOnlyObject.
	recorder recordDuring: [
		self should: [ list add: 3 ] raise: ModificationForbidden.
		self should: [ list at: 1 put: 3 ] raise: ModificationForbidden.
		self should: [ list removeFirst ] raise: ModificationForbidden ].
	self assert: list asArray equals: #( 1 2 )
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testCopiesAreNotTracked [

	{
		(OrderedCollection withAll: #( 1 2 )).
		(Set withAll: #( 1 2 )) } do: [ :original |
		| copies |
		cart items: original.
		recorder clear.
		recorder recordDuring: [
			copies := {
				          original copy.
				          original shallowCopy copy.
				          original deepCopy.
				          (original select: [ :each | true ]).
				          (original collect: [ :each | each ]) }.
			copies do: [ :each | each add: 3 ] ].
		self assertEmpty: self changes.
		self assert: original size equals: 2.
		copies do: [ :each |
			self assert: each size equals: 3.
			self assert: each class equals: original class.
			self deny: each isReadOnlyObject ] ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testErrorDuringStartRestoresTheKernel [

	| broken |
	broken := ValueHistoryRecorder new.
	broken recordClass: ValueHistoryTestCart.
	broken recordContents.
	(broken instVarNamed: 'slots') add: nil.
	self should: [ broken start ] raise: Error.
	self deny: broken isRecording.
	self assertKernelIsRestored.
	cart items: OrderedCollection new.
	recorder recordDuring: [ cart addItem: 1 ].
	self assert: self changes size equals: 1
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testErrorsAreThoseOfTheKernel [

	{
		([ :c | c removeFirst ] -> OrderedCollection new).
		([ :c | c removeLast ] -> OrderedCollection new).
		([ :c | c at: 3 put: 1 ] -> (OrderedCollection withAll: #( 1 2 ))).
		([ :c | c at: 0 put: 1 ] -> (OrderedCollection withAll: #( 1 2 ))).
		([ :c | c at: #a put: 1 ] -> (OrderedCollection withAll: #( 1 2 ))).
		([ :c | c at: 3 put: 1 ] -> { 1. 2 }).
		([ :c | c at: nil put: 1 ] -> { 1. 2 }).
		([ :c | c remove: 3 ] -> (Set withAll: #( 1 2 ))).
		([ :c | c removeKey: 3 ] -> (Dictionary with: 1 -> 2)) } do: [
		:each |
		| expected actual |
		expected := [ each key value: each value copy ]
			            on: Error
			            do: [ :error | error class -> error messageText ].
		cart items: each value.
		recorder clear.
		recorder recordDuring: [
			actual := [ each key value: each value ]
				          on: Error
				          do: [ :error | error class -> error messageText ] ].
		self assert: actual equals: expected.
		self assertEmpty: self changes ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testErrorWhileRemoving [
	"The hash of the next element fails when the first one is gone already"

	| set first second |
	first := ValueHistoryTestKey hash: 1.
	second := ValueHistoryTestKey hash: 1.
	set := Set new
		       add: first;
		       add: second;
		       yourself.
	cart items: set.
	recorder recordDuring: [
		second whenHashed: [ ZeroDivide signal ].
		self should: [ set remove: first ] raise: ZeroDivide.
		second whenHashed: nil.
		self assert: set isReadOnlyObject.
		self assert: (set instVarNamed: 'array') isReadOnlyObject.
		set add: 5 ].
	self assert: self changes size equals: 2.
	self assert: self changes first operation sizeAfter equals: 1.
	self deny: set isReadOnlyObject
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testFactsAreTheSameWithoutFastPaths [

	| sequence hashed keyed |
	sequence := [ :c |
	            1 to: 30 do: [ :i | c add: i ].
	            1 to: 30 do: [ :i | c addFirst: i ].
	            c addLast: 7.
	            c removeFirst.
	            c removeLast.
	            c at: 3 put: #x.
	            c addAll: #( 1 2 3 4 5 ).
	            c remove: 9.
	            c swap: 1 with: 2.
	            #( 1 2 ) do: [ :i | c add: i ].
	            c removeFirst: 3.
	            c sort: [ :a :b | a printString < b printString ].
	            c add: 1 ].
	hashed := [ :c |
	          1 to: 40 do: [ :i | c add: i ].
	          c add: nil.
	          c add: 3.
	          1 to: 40 by: 3 do: [ :i | c remove: i ].
	          c remove: 1000 ifAbsent: [ nil ].
	          c addAll: #( 1 4 7 1000 ).
	          c removeAll: #( 1 4 ).
	          c removeAllSuchThat: [ :each | each = 1000 ] ].
	keyed := [ :c |
	         1 to: 40 do: [ :i | c at: i put: i * i ].
	         c at: 3 put: 0.
	         c at: 100 ifAbsentPut: [ 5 ].
	         c at: 100 ifAbsentPut: [ 6 ].
	         1 to: 40 by: 3 do: [ :i | c removeKey: i ].
	         c removeKey: 1000 ifAbsent: [ nil ].
	         c add: 5 -> 6.
	         c at: 5 update: [ :old | old + 1 ].
	         (c associationAt: 5) value: 8 ].
	{
		(sequence -> [ OrderedCollection new ]).
		(sequence -> [ ValueHistoryTestQueue new ]).
		(hashed -> [ Set new ]).
		(hashed -> [ IdentitySet new ]).
		(keyed -> [ Dictionary new ]).
		(keyed -> [ IdentityDictionary new ]).
		([ :c |
		 c at: 2 put: 7.
		 c swap: 1 with: 2.
		 c at: 1 put: nil ] -> [ { 1. 2. 3 } ]) } do: [ :each |
		| fast slow |
		fast := self factsOf: each key on: each value value fast: true.
		slow := self factsOf: each key on: each value value fast: false.
		self assert: fast isNotEmpty.
		self assert: fast equals: slow ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testMessageInsideAMessage [
	"While the set looks for the place of the new element, that element changes another tracked collection, and the same one"

	| set key other |
	set := Set new.
	key := ValueHistoryTestKey hash: 1.
	other := ValueHistoryTestCart new items: OrderedCollection new; yourself.
	cart items: set.
	recorder recordDuring: [
		key whenHashed: [
			key whenHashed: nil.
			other addItem: 1.
			set add: 5 ].
		set add: key ].
	self assert: set size equals: 2.
	self
		assert: (self changes collect: [ :each |
				 each operation arguments first ])
		equals: {
				5.
				key }.
	self
		assert:
		(recorder historyOf: other field: #items) contentChanges size
		equals: 1.
	self
		assert:
			(recorder historyOf: other field: #items) lastChange sequence
			< self changes first sequence
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testMethodChangedDuringTheRecordingIsKept [
	"Stopping must not undo what the programmer did meanwhile"

	| path changed |
	path := ValueHistoryFastPath all detect: [ :each |
		        each selector = #removeLast ].
	recorder start.
	changed := path kernelMethod copy.
	OrderedCollection addSelectorSilently: #removeLast withMethod: changed.
	[
	recorder stop.
	self
		assert: (OrderedCollection compiledMethodAt: #removeLast)
		identicalTo: changed ] ensure: [
		OrderedCollection
			addSelectorSilently: #removeLast
			withMethod: path kernelMethod ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testMethodsAreRestored [

	| before |
	before := ValueHistoryFastPath all collect: [ :each |
		          each targetClass compiledMethodAt: each selector ].
	3 timesRepeat: [
		recorder start.
		recorder stop ].
	self
		assert: (ValueHistoryFastPath all collect: [ :each |
				 each targetClass compiledMethodAt: each selector ])
		equals: before.
	self assertKernelIsRestored
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testSubclassThatOverridesAndCallsSuper [

	| queue plain |
	queue := ValueHistoryTestQueue new.
	plain := ValueHistoryTestQueue new.
	cart items: queue.
	recorder recordDuring: [
		{
			plain.
			queue } do: [ :each |
			1 to: 20 do: [ :i | each add: i ].
			self assert: each notes equals: 20.
			self assert: each removeFirst equals: 1 -> 19 ] ].
	self assert: queue asArray equals: plain asArray.
	self assert: self operations last equals: 'removeFirst (size 20 -> 19)'
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testTerminatedWhileRemoving [

	| set first second process inside |
	inside := Semaphore new.
	first := ValueHistoryTestKey hash: 1.
	second := ValueHistoryTestKey hash: 1.
	set := Set new
		       add: first;
		       add: second;
		       yourself.
	cart items: set.
	recorder recordDuring: [
		second whenHashed: [
			inside signal.
			Semaphore new wait ].
		process := [ set remove: first ] fork.
		inside wait.
		self deny: set isReadOnlyObject.
		process terminate.
		second whenHashed: nil.
		self assert: set isReadOnlyObject.
		self assert: (set instVarNamed: 'array') isReadOnlyObject ].
	self assert: self changes size equals: 1
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testTwoProcesses [
	"They interrupt each other often. Each has a list of its own, and both use the same log."

	| carts done clock |
	carts := (1 to: 2) collect: [ :i |
		         ValueHistoryTestCart new
			         items: OrderedCollection new;
			         yourself ].
	done := Semaphore new.
	recorder start.
	clock := [
	         [
	         (Delay forMilliseconds: 1) wait.
	         Processor yield ] repeat ] forkAt:
		         Processor userInterruptPriority.
	carts do: [ :each |
		[
		1 to: 10000 do: [ :i |
			each addItem: i.
			i \\ 100 = 0 ifTrue: [ Processor yield ].
			i \\ 3 = 0 ifTrue: [ each items removeFirst ] ].
		done signal ] fork ].
	2 timesRepeat: [ done wait ].
	clock terminate.
	recorder stop.
	carts do: [ :each |
		| changes sizes |
		self assert: each items size equals: 10000 - 3333.
		changes := (recorder historyOf: each field: #items) contentChanges.
		self assert: changes size equals: 13333.
		sizes := changes collect: [ :change | change operation sizeAfter ].
		self assert: sizes last equals: each items size.
		2 to: changes size do: [ :i |
			(changes at: i) operation sizeBefore = (sizes at: i - 1)
				ifFalse: [ self fail: 'A change is missing or out of order' ] ] ]
]

{ #category : 'tests' }
ValueHistoryFastPathTest >> testUntrackedCollectionsBehaveAsBefore [

	| work expected actual |
	work := [
	        | list set dictionary array |
	        list := OrderedCollection new.
	        1 to: 50 do: [ :i | list add: i ].
	        list
		        addFirst: 0;
		        addLast: 99;
		        at: 2 put: #two;
		        removeFirst;
		        removeLast.
	        set := Set withAll: list.
	        set
		        add: nil;
		        remove: 7.
	        dictionary := Dictionary new.
	        list do: [ :each | dictionary at: each put: each printString ].
	        dictionary removeKey: 9.
	        array := Array new: 3.
	        array at: 2 put: set size.
	        {
		        list.
		        set.
		        dictionary.
		        array.
		        (list instVarNamed: 'array') class } ].
	expected := work value.
	recorder recordDuring: [ actual := work value ].
	self assert: actual equals: expected.
	self assert: recorder droppedCount equals: 0.
	self assert: (recorder instVarNamed: 'log') count equals: 0
]
