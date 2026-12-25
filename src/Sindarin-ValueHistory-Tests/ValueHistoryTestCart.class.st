"
I am a subject that holds a collection, and gives it away.
"
Class {
	#name : 'ValueHistoryTestCart',
	#superclass : 'Object',
	#instVars : [
		'items',
		'note'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'operations' }
ValueHistoryTestCart >> addItem: anObject [

	note := 'one line above'.
	items add: anObject
]

{ #category : 'operations' }
ValueHistoryTestCart >> fillFrom: aCollection [
	"The writer is a block of mine, called by the collection library"

	aCollection do: [ :each | items add: each ]
]

{ #category : 'operations' }
ValueHistoryTestCart >> fillAndNoteFrom: aCollection [
	"The block also writes a recorded field, so recording it changes its bytecode"

	aCollection do: [ :each |
		note := each.
		items add: each ]
]

{ #category : 'accessing' }
ValueHistoryTestCart >> items [

	^ items
]

{ #category : 'accessing' }
ValueHistoryTestCart >> items: aCollection [

	items := aCollection
]
