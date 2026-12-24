"
I am one recorded change inside a collection that a field held: the message that changed it, and the code that sent the message. My sequence number is in the same order as those of the writes.
"
Class {
	#name : 'ValueHistoryContentChange',
	#superclass : 'Object',
	#instVars : [
		'sequence',
		'field',
		'operation',
		'site'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryContentChange class >> sequence: anInteger field: aSymbol operation: anOperation site: aSite [

	^ self new
		  setSequence: anInteger
		  field: aSymbol
		  operation: anOperation
		  site: aSite
]

{ #category : 'accessing' }
ValueHistoryContentChange >> field [

	^ field
]

{ #category : 'accessing' }
ValueHistoryContentChange >> operation [

	^ operation
]

{ #category : 'printing' }
ValueHistoryContentChange >> printOn: aStream [

	aStream
		nextPut: $#;
		print: sequence;
		space;
		nextPutAll: field;
		space;
		print: operation;
		nextPutAll: ' in '.
	self site
		ifNil: [ aStream nextPutAll: 'unknown code' ]
		ifNotNil: [ :aSite | aStream print: aSite ]
]

{ #category : 'accessing' }
ValueHistoryContentChange >> sequence [

	^ sequence
]

{ #category : 'initialization' }
ValueHistoryContentChange >> setSequence: anInteger field: aSymbol operation: anOperation site: aSite [

	sequence := anInteger.
	field := aSymbol.
	operation := anOperation.
	site := aSite
]

{ #category : 'accessing' }
ValueHistoryContentChange >> site [

	^ site ifNotNil: [ site := site asValueHistoryWriteSite ]
]
