"
I keep the last writes in one preallocated array, so my memory is bounded. When I am full, a new write replaces the oldest one, and #droppedCount says how many were lost.

I hold the written objects and values strongly and by reference: they are not copied, and they stay alive until they are replaced or I am cleared.

#add:field:old:new:site: uses only inlined arithmetic and Array primitives. The VM does not switch processes inside it, so processes can write to me at the same time.
"
Class {
	#name : 'ValueHistoryLog',
	#superclass : 'Object',
	#instVars : [
		'buffer',
		'mask',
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

{ #category : 'private' }
ValueHistoryLog class >> entrySize [

	^ 5
]

{ #category : 'instance creation' }
ValueHistoryLog class >> new [

	^ self capacity: 65536
]

{ #category : 'recording' }
ValueHistoryLog >> add: anObject field: aSymbol old: oldValue new: newValue site: aSite [

	| i |
	i := (count bitAnd: mask) * 5.
	count := count + 1.
	buffer at: i + 1 put: anObject.
	buffer at: i + 2 put: aSymbol.
	buffer at: i + 3 put: oldValue.
	buffer at: i + 4 put: newValue.
	buffer at: i + 5 put: aSite
]

{ #category : 'recording' }
ValueHistoryLog >> addContentChange: anOperation of: aCollection site: aSite [
	"Such an entry has no field; the operation is in the place of the old value"

	self
		add: aCollection
		field: nil
		old: anOperation
		new: nil
		site: aSite
]

{ #category : 'accessing' }
ValueHistoryLog >> capacity [

	^ mask + 1
]

{ #category : 'recording' }
ValueHistoryLog >> clear [

	count := 0.
	buffer := Array new: buffer size
]

{ #category : 'queries' }
ValueHistoryLog >> contentChangesFor: anObject field: aSymbol holding: aValue [
	"The changes inside each collection while it was the value of the field. The field held aValue before the first kept write to it."

	| held changes |
	held := aValue.
	changes := OrderedCollection new.
	self entriesDo: [ :sequence :object :field :old :new :site |
		(object == anObject and: [ field == aSymbol ]) ifTrue: [ held := new ].
		(field isNil and: [ object == held ]) ifTrue: [
			changes add: (ValueHistoryContentChange
					 sequence: sequence
					 field: aSymbol
					 operation: old
					 site: site) ] ].
	^ changes asArray
]

{ #category : 'accessing' }
ValueHistoryLog >> count [
	"All writes recorded since I was created or cleared, dropped ones included"

	^ count
]

{ #category : 'accessing' }
ValueHistoryLog >> droppedCount [

	^ count - self capacity max: 0
]

{ #category : 'queries' }
ValueHistoryLog >> entriesDo: aBlock [
	"Evaluate aBlock with the sequence number and the five parts of each kept entry, oldest first. I read a copy, because recording may go on meanwhile."

	| snapshot last |
	last := count.
	snapshot := buffer shallowCopy.
	(last - self capacity max: 0) to: last - 1 do: [ :sequence |
		| i |
		i := (sequence bitAnd: mask) * self class entrySize.
		aBlock valueWithArguments: {
				(sequence + 1).
				(snapshot at: i + 1).
				(snapshot at: i + 2).
				(snapshot at: i + 3).
				(snapshot at: i + 4).
				(snapshot at: i + 5) } ]
]

{ #category : 'initialization' }
ValueHistoryLog >> initializeCapacity: anInteger [

	| capacity |
	anInteger > 0 ifFalse: [
		^ self error: 'The capacity must be positive' ].
	capacity := 1.
	[ capacity < anInteger ] whileTrue: [ capacity := capacity * 2 ].
	self initialize.
	mask := capacity - 1.
	count := 0.
	buffer := Array new: capacity * self class entrySize
]

{ #category : 'queries' }
ValueHistoryLog >> writesTo: anObject field: aSymbol [
	"The kept writes, oldest first"

	| writes |
	writes := OrderedCollection new.
	self entriesDo: [ :sequence :object :field :old :new :site |
		(object == anObject and: [ field == aSymbol ]) ifTrue: [
			writes add: (ValueHistoryWrite
					 sequence: sequence
					 object: object
					 field: field
					 old: old
					 new: new
					 site: site) ] ].
	^ writes asArray
]
