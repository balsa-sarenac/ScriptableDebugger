"
I am the answer to ""when did this value change?"": the recorded writes to one field of one object (or to all its recorded fields), oldest first.

	history changes.             ""the writes that changed the value""
	history lastChange.          ""the most recent one, or nil""
	history changesTo: 0.        ""when it became 0""
	history valueAfter: 120.     ""the value just after write number 120""
	history firstSet.            ""when it first got a value, if that was recorded""
	history contentChanges.      ""changes inside a collection it held""
	history isComplete.          ""false if some writes may be missing""

If the recorder was told to #recordContents, my #changes include the changes inside a collection while the field held it, whoever made them.
"
Class {
	#name : 'ValueHistory',
	#superclass : 'Object',
	#instVars : [
		'object',
		'field',
		'writes',
		'contentChanges',
		'isComplete'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistory class >> object: anObject field: aSymbol writes: anArray contentChanges: anotherArray isComplete: aBoolean [

	^ self new
		  setObject: anObject
		  field: aSymbol
		  writes: anArray
		  contentChanges: anotherArray
		  isComplete: aBoolean
]

{ #category : 'queries' }
ValueHistory >> changes [
	"The writes that changed the value, and the changes inside the collections it held, in order"

	^ (writes select: [ :each | each isChange ]) , contentChanges
		  sorted: [ :a :b | a sequence < b sequence ]
]

{ #category : 'queries' }
ValueHistory >> changesTo: aValue [

	^ writes select: [ :each |
		  each isChange and: [ each newValue = aValue ] ]
]

{ #category : 'private' }
ValueHistory >> checkOneField [

	field ifNil: [ self error: 'Ask for the history of one field first' ]
]

{ #category : 'accessing' }
ValueHistory >> contentChanges [
	"The changes inside a collection while the field held it. Empty unless the recorder records contents."

	^ contentChanges
]

{ #category : 'accessing' }
ValueHistory >> field [
	"nil when I cover all recorded fields of the object"

	^ field
]

{ #category : 'queries' }
ValueHistory >> firstSet [
	"The recorded write that first gave the field a value other than nil. Nil if there is none, which is also the answer when the field already had a value before the recording. For one field only."

	self checkOneField.
	(writes isNotEmpty and: [ writes first oldValue notNil ]) ifTrue: [
		^ nil ].
	^ writes detect: [ :each | each newValue notNil ] ifNone: [ nil ]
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
	contentChanges ifNotEmpty: [
		aStream
			nextPutAll: ', ';
			print: contentChanges size;
			nextPutAll: ' content changes' ].
	isComplete ifFalse: [
		aStream nextPutAll: ', some may be missing' ].
	aStream nextPut: $).
	self changes do: [ :each |
		aStream
			cr;
			print: each ]
]

{ #category : 'initialization' }
ValueHistory >> setObject: anObject field: aSymbol writes: anArray contentChanges: anotherArray isComplete: aBoolean [

	object := anObject.
	field := aSymbol.
	writes := anArray.
	contentChanges := anotherArray.
	isComplete := aBoolean
]

{ #category : 'queries' }
ValueHistory >> valueAfter: aSequenceNumber [
	"The value of the field just after the write with that number, which can be a write to any field or object. Before the first write I know, that is its old value. Fails if I know no write at all."

	self checkOneField.
	writes ifEmpty: [ ^ self error: 'No write was recorded' ].
	writes reverseDo: [ :each |
		each sequence <= aSequenceNumber ifTrue: [ ^ each newValue ] ].
	^ writes first oldValue
]

{ #category : 'accessing' }
ValueHistory >> writes [

	^ writes
]
