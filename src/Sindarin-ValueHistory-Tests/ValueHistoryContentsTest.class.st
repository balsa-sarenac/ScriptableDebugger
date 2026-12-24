"
I test the recording of changes inside collections.
"
Class {
	#name : 'ValueHistoryContentsTest',
	#superclass : 'TestCase',
	#instVars : [
		'recorder',
		'cart'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistoryContentsTest >> assert: aBlock behavesAsUnrecordedOn: aCollection [
	"The block gets a collection and answers a result. Recording must change neither."

	| plain tracked expected |
	plain := aCollection copy.
	tracked := aCollection copy.
	expected := aBlock value: plain.
	cart items: tracked.
	recorder recordDuring: [
		self assert: (aBlock value: tracked) equals: expected ].
	self assert: tracked equals: plain.
	self assert: tracked class equals: plain class.
	self deny: tracked isReadOnlyObject.
	self assert: self history contentChanges isNotEmpty
]

{ #category : 'helpers' }
ValueHistoryContentsTest >> history [

	^ recorder historyOf: cart field: #items
]

{ #category : 'helpers' }
ValueHistoryContentsTest >> operations [

	^ self history contentChanges collect: [ :each |
		  each operation printString ]
]

{ #category : 'running' }
ValueHistoryContentsTest >> setUp [

	super setUp.
	recorder := ValueHistoryRecorder new.
	recorder recordClass: ValueHistoryTestCart.
	recorder recordContents.
	cart := ValueHistoryTestCart new
]

{ #category : 'running' }
ValueHistoryContentsTest >> tearDown [

	recorder isRecording ifTrue: [ recorder stop ].
	super tearDown
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testAddIsRecordedWithItsCaller [

	| change |
	cart items: OrderedCollection new.
	recorder recordDuring: [
		cart addItem: 5.
		cart addItem: 6 ].
	self
		assert: self operations
		equals: #( 'add: 5 (size 0 -> 1)' 'add: 6 (size 1 -> 2)' ).
	change := self history lastChange.
	self assert: change site methodClass equals: ValueHistoryTestCart.
	self assert: change site selector equals: #addItem:.
	self assert: change site line equals: 4.
	self assert: change site sourceCode equals: 'items add: anObject'.
	self assert: self history isComplete
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testArrayBehavesAsUnrecorded [

	self
		assert: [ :array |
			array at: 1 put: 7.
			array swap: 2 with: 3.
			array replaceFrom: 1 to: 2 with: #( 8 9 ) startingAt: 1.
			array sort ]
		behavesAsUnrecordedOn: { 5. 3. 4. 1 }
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testArrayElement [

	cart items: { 1. 2. 3 }.
	recorder recordDuring: [ cart items at: 2 put: 9 ].
	self assert: self operations equals: #( 'at: 2 put: 9 (was 2)' ).
	self assert: cart items equals: #( 1 9 3 )
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testChangeByOtherCodeIsFound [

	cart items: OrderedCollection new.
	recorder recordDuring: [ cart items add: 1 ].
	self
		assert: self history lastChange site methodClass
		equals: self class.
	self
		assert: self history lastChange site selector
		equals: #testChangeByOtherCodeIsFound
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testChangesAndWritesAreInOrder [

	recorder recordDuring: [
		cart items: OrderedCollection new.
		cart addItem: 1.
		cart items: nil ].
	self
		assert: (self history changes collect: [ :each | each class ])
		equals: {
				ValueHistoryWrite.
				ValueHistoryContentChange.
				ValueHistoryWrite }
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testCollectionIsFollowedOnlyWhileHeld [

	| first |
	first := OrderedCollection new.
	cart items: first.
	recorder recordDuring: [
		first add: 1.
		cart items: OrderedCollection new.
		first add: 2.
		cart addItem: 3 ].
	self
		assert: self operations
		equals: #( 'add: 1 (size 0 -> 1)' 'add: 3 (size 0 -> 1)' )
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testContentsAreNotRecordedByDefault [

	recorder := ValueHistoryRecorder new.
	recorder recordClass: ValueHistoryTestCart.
	cart items: OrderedCollection new.
	recorder recordDuring: [ cart addItem: 1 ].
	self assertEmpty: self history contentChanges.
	self assertEmpty: self history changes
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testCopyIsIndependent [

	| copy |
	cart items: (OrderedCollection withAll: #( 1 2 )).
	recorder recordDuring: [
		copy := cart items copy.
		copy add: 3.
		copy at: 1 put: 0 ].
	self assert: copy asArray equals: #( 0 2 3 ).
	self assert: cart items asArray equals: #( 1 2 ).
	self assertEmpty: self history contentChanges
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testDictionaryBehavesAsUnrecorded [

	self
		assert: [ :dictionary |
			1 to: 40 do: [ :i | dictionary at: i put: i * i ].
			1 to: 40 by: 3 do: [ :i | dictionary removeKey: i ].
			dictionary at: 2 put: 0.
			dictionary at: 100 ifAbsentPut: [ 1 ].
			dictionary removeKey: #a ]
		behavesAsUnrecordedOn: (Dictionary newFrom: { (#a -> 1) })
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testDictionaryValue [

	| association |
	cart items: (Dictionary newFrom: { (#a -> 1) }).
	association := cart items associationAt: #a.
	recorder recordDuring: [
		cart items at: #a put: 2.
		cart items at: #b put: 3.
		cart items removeKey: #a.
		association value: 4.
		(cart items associationAt: #b) value: 5 ].
	self assert: self operations equals: #( 'at: #a put: 2 (was 1)'
		   'at: #b put: 3 (size 1 -> 2)' 'removeKey: #a (size 2 -> 1)'
		   'value: 5 (was 3)' ).
	self assert: association value equals: 4
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testErrorHandlersOfTheProgramAreNotTriggered [

	cart items: OrderedCollection new.
	recorder recordDuring: [
		[ cart addItem: 1 ]
			on: Error
			do: [ :error | self fail: 'The program saw ' , error messageText ] ].
	self assert: cart items asArray equals: #( 1 )
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testLiteralArrayStaysProtected [

	| literal |
	literal := #( 1 2 ) copy beReadOnlyObject.
	cart items: literal.
	recorder recordDuring: [
		self
			should: [ literal at: 1 put: 3 ]
			raise: ModificationForbidden ].
	self assert: literal isReadOnlyObject.
	self assert: literal first equals: 1
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testOneMessageIsOneChange [

	cart items: OrderedCollection new.
	recorder recordDuring: [ cart items addAll: (1 to: 50) ].
	self assert: self history contentChanges size equals: 1.
	self
		assert: self history lastChange operation sizeAfter
		equals: 50
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testOrderedCollectionBehavesAsUnrecorded [

	self
		assert: [ :list |
			1 to: 40 do: [ :i | list add: i ].
			1 to: 40 do: [ :i | list addFirst: i ].
			list removeFirst.
			list removeLast.
			list remove: 7.
			list add: 99 beforeIndex: 5.
			list removeAll: #( 9 10 ).
			list at: 3 put: 1000.
			list sort: [ :a :b | a > b ].
			list first ]
		behavesAsUnrecordedOn: (OrderedCollection withAll: #( 5 3 ))
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testSetBehavesAsUnrecorded [

	self
		assert: [ :set |
			1 to: 40 do: [ :i | set add: i ].
			1 to: 40 by: 3 do: [ :i | set remove: i ].
			set size ]
		behavesAsUnrecordedOn: (Set withAll: #( 5 3 ))
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testSetIgnoresAddingAnExistingElement [

	cart items: (Set with: 1).
	recorder recordDuring: [ cart addItem: 1 ].
	self assertEmpty: self history contentChanges
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testStopReleasesCollectionsAndRemovesTheLink [

	cart items: (Dictionary newFrom: { (#a -> 1) }).
	recorder recordDuring: [ cart items at: #b put: 1 ].
	self deny: cart items isReadOnlyObject.
	self deny: (cart items associationAt: #a) isReadOnlyObject.
	self deny: (cart items associationAt: #b) isReadOnlyObject.
	cart items at: #a put: 3.
	self assert: self history contentChanges size equals: 1.
	self assert:
		(ProtoObject >> #modificationForbiddenFor:index:value:) class
			== CompiledMethod
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testTwoContentRecordersAreRefused [

	| second |
	recorder start.
	second := ValueHistoryRecorder new.
	second recordContents.
	self should: [ second start ] raise: Error.
	cart items: OrderedCollection new.
	cart addItem: 1.
	self assert: self history contentChanges size equals: 1
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testUntrackedCollectionMakesTheHistoryIncomplete [

	cart items: Bag new.
	recorder recordDuring: [ cart addItem: 1 ].
	self assertEmpty: self history contentChanges.
	self deny: self history isComplete
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testWriterInAnInstrumentedBlock [

	| siteText |
	cart items: OrderedCollection new.
	recorder start.
	cart fillAndNoteFrom: #( 1 ).
	siteText := self history contentChanges first site sourceCode.
	recorder stop.
	self assert: siteText equals: 'items add: each'.
	self
		assert: self history contentChanges first site sourceCode
		equals: siteText
]

{ #category : 'tests' }
ValueHistoryContentsTest >> testWriterInsideALibraryLoop [

	cart items: OrderedCollection new.
	recorder recordDuring: [ cart fillFrom: #( 1 2 ) ].
	self
		assert: self operations
		equals: #( 'add: 1 (size 0 -> 1)' 'add: 2 (size 1 -> 2)' ).
	self
		assert: self history lastChange site sourceCode
		equals: 'items add: each'
]
