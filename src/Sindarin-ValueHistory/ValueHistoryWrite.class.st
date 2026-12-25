"
I am one recorded write to a field of an object.

My sequence number orders me among all writes of the same recorder. The values are the objects themselves, not copies: if one was modified later, I show its present state.

My site is nil when the write did not come from an assignment in a method, for example when a ValueHistorySlot was written reflectively.
"
Class {
	#name : 'ValueHistoryWrite',
	#superclass : 'Object',
	#instVars : [
		'sequence',
		'object',
		'field',
		'oldValue',
		'newValue',
		'site'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryWrite class >> sequence: anInteger object: anObject field: aSymbol old: oldValue new: newValue site: aSite [

	^ self new
		  setSequence: anInteger
		  object: anObject
		  field: aSymbol
		  old: oldValue
		  new: newValue
		  site: aSite
]

{ #category : 'accessing' }
ValueHistoryWrite >> field [

	^ field
]

{ #category : 'testing' }
ValueHistoryWrite >> isChange [
	"False when the field already held the same object. An equal but different object is a change."

	^ oldValue ~~ newValue
]

{ #category : 'accessing' }
ValueHistoryWrite >> newValue [

	^ newValue
]

{ #category : 'accessing' }
ValueHistoryWrite >> object [

	^ object
]

{ #category : 'accessing' }
ValueHistoryWrite >> oldValue [

	^ oldValue
]

{ #category : 'printing' }
ValueHistoryWrite >> printOn: aStream [

	aStream
		nextPut: $#;
		print: sequence;
		space;
		nextPutAll: field;
		nextPutAll: ': ';
		nextPutAll: (oldValue printStringLimitedTo: 60);
		nextPutAll: ' -> ';
		nextPutAll: (newValue printStringLimitedTo: 60);
		nextPutAll: ' in '.
	self site
		ifNil: [ aStream nextPutAll: 'unknown code (reflective write)' ]
		ifNotNil: [ :aSite | aStream print: aSite ]
]

{ #category : 'accessing' }
ValueHistoryWrite >> sequence [

	^ sequence
]

{ #category : 'initialization' }
ValueHistoryWrite >> setSequence: anInteger object: anObject field: aSymbol old: anOldValue new: aNewValue site: aSite [

	sequence := anInteger.
	object := anObject.
	field := aSymbol.
	oldValue := anOldValue.
	newValue := aNewValue.
	site := aSite
]

{ #category : 'accessing' }
ValueHistoryWrite >> site [
	"MetaLinks record the assignment node, which is only turned into a site when asked"

	^ site ifNotNil: [ site := site asValueHistoryWriteSite ]
]
