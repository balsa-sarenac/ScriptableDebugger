"
I am the answer to ""when did this value change?"": the recorded writes to one field of one object (or to all its recorded fields), oldest first.

	history changes.             ""the writes that changed the value""
	history lastChange.          ""the most recent one, or nil""
	history changesTo: 0.        ""when it became 0""
	history valueAfter: 120.     ""the value just after write number 120""
	history isComplete.          ""false if some writes may be missing""
"
Class {
	#name : 'ValueHistory',
	#superclass : 'Object',
	#instVars : [
		'object',
		'field',
		'writes',
		'isComplete'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistory class >> object: anObject field: aSymbol writes: anArray isComplete: aBoolean [

	^ self new
		  setObject: anObject
		  field: aSymbol
		  writes: anArray
		  isComplete: aBoolean
]

{ #category : 'queries' }
ValueHistory >> changes [

	^ writes select: [ :each | each isChange ]
]

{ #category : 'queries' }
ValueHistory >> changesTo: aValue [

	^ self changes select: [ :each | each newValue = aValue ]
]

{ #category : 'accessing' }
ValueHistory >> field [
	"nil when I cover all recorded fields of the object"

	^ field
]

{ #category : 'testing' }
ValueHistory >> isComplete [
	"True when I hold every write recorded since the recorder started. False when the bounded log dropped writes, or when the class was redefined during the recording."

	^ isComplete
]

{ #category : 'queries' }
ValueHistory >> lastChange [

	^ self changes ifEmpty: [ nil ] ifNotEmpty: [ :changes | changes last ]
]

{ #category : 'accessing' }
ValueHistory >> object [

	^ object
]

{ #category : 'printing' }
ValueHistory >> printOn: aStream [

	aStream
		nextPutAll: 'History of ';
		nextPutAll: (field ifNil: [ 'all fields' ]);
		nextPutAll: ' in ';
		nextPutAll: (object printStringLimitedTo: 60);
		nextPutAll: ' (';
		print: writes size;
		nextPutAll: ' writes'.
	isComplete ifFalse: [
		aStream nextPutAll: ', some may be missing' ].
	aStream nextPut: $).
	self changes do: [ :each |
		aStream
			cr;
			print: each ]
]

{ #category : 'initialization' }
ValueHistory >> setObject: anObject field: aSymbol writes: anArray isComplete: aBoolean [

	object := anObject.
	field := aSymbol.
	writes := anArray.
	isComplete := aBoolean
]

{ #category : 'queries' }
ValueHistory >> valueAfter: aSequenceNumber [
	"The value of the field just after the write with that number, which can be a write to any field or object. Before the first write I know, that is its old value. Fails if I know no write at all."

	field ifNil: [
		^ self error: 'Ask for the history of one field first' ].
	writes ifEmpty: [ ^ self error: 'No write was recorded' ].
	writes reverseDo: [ :each |
		each sequence <= aSequenceNumber ifTrue: [ ^ each newValue ] ].
	^ writes first oldValue
]

{ #category : 'accessing' }
ValueHistory >> writes [

	^ writes
]
