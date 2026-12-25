"
I keep the last writes in a ring of preallocated entries, so my memory is bounded: 64 bytes for each. When I am full, a new write replaces the oldest one, and #droppedCount says how many were lost.

Filling an entry that exists already costs less than half of storing the same values in one large array: an assignment to an instance variable needs no send and no check of an index. An entry made anew for each write would be as fast at first, but the garbage collector has to copy it later.

I hold the written objects and values strongly and by reference: they are not copied, and they stay alive until they are replaced or I am cleared.

Processes can write to me at the same time. The VM switches processes only at a message send or at a jump back, so #add:field:old:new:site: takes its number and its entry in one step. The entry keeps the number, so I can tell when it is not filled yet.
"
Class {
	#name : 'ValueHistoryLog',
	#superclass : 'Object',
	#instVars : [
		'entry',
		'capacity',
		'count'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryLog class >> capacity: anInteger [
	"The capacity is rounded up to a power of two"

	^ self basicNew initializeCapacity: anInteger
]

{ #category : 'instance creation' }
ValueHistoryLog class >> new [

	^ self capacity: 65536
]

{ #category : 'recording' }
ValueHistoryLog >> add: anObject field: aSymbol old: oldValue new: newValue site: aSite [

	count := count + 1.
	entry := entry next.
	entry
		sequence: count
		object: anObject
		field: aSymbol
		old: oldValue
		new: newValue
		site: aSite
]

{ #category : 'accessing' }
ValueHistoryLog >> capacity [

	^ capacity
]

{ #category : 'recording' }
ValueHistoryLog >> clear [

	| ring |
	ring := ValueHistoryLogEntry ringOf: capacity.
	count := 0.
	entry := ring
]

{ #category : 'accessing' }
ValueHistoryLog >> count [
	"All writes recorded since I was created or cleared, dropped ones included"

	^ count
]

{ #category : 'accessing' }
ValueHistoryLog >> droppedCount [

	^ count - capacity max: 0
]

{ #category : 'queries' }
ValueHistoryLog >> entriesDo: aBlock [
	"Evaluate aBlock with the sequence number and the five parts of each kept entry, oldest first. I read copies, because recording may go on meanwhile."

	| last next copies |
	last := count.
	next := entry next.
	copies := Array new: capacity.
	1 to: capacity do: [ :i |
		copies at: i put: next shallowCopy.
		next := next next ].
	copies do: [ :each |
		(each sequence notNil and: [
			 each sequence <= last and: [ each sequence > (last - capacity) ] ])
			ifTrue: [ each evaluate: aBlock ] ]
]

{ #category : 'initialization' }
ValueHistoryLog >> initializeCapacity: anInteger [

	anInteger > 0 ifFalse: [
		^ self error: 'The capacity must be positive' ].
	capacity := 1.
	[ capacity < anInteger ] whileTrue: [ capacity := capacity * 2 ].
	self initialize.
	self clear
]

{ #category : 'queries' }
ValueHistoryLog >> writesTo: anObject field: aSymbol [
	"The kept writes, oldest first. A nil field means all fields."

	| writes |
	writes := OrderedCollection new.
	self entriesDo: [ :sequence :object :field :old :new :site |
		(object == anObject and: [
			 aSymbol isNil or: [ field == aSymbol ] ]) ifTrue: [
			writes add: (ValueHistoryWrite
					 sequence: sequence
					 object: object
					 field: field
					 old: old
					 new: new
					 site: site) ] ].
	^ writes asArray
]
