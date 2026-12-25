"
I am one entry of a ValueHistoryLog, and know the next one. The log fills me again when it comes back to me after its other entries.
"
Class {
	#name : 'ValueHistoryLogEntry',
	#superclass : 'Object',
	#instVars : [
		'next',
		'sequence',
		'object',
		'field',
		'old',
		'new',
		'site'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryLogEntry class >> ringOf: anInteger [
	"Answer the last of anInteger entries in a circle, so that its #next is the first"

	| first last |
	first := last := self basicNew.
	anInteger - 1 timesRepeat: [
		| entry |
		entry := self basicNew.
		last next: entry.
		last := entry ].
	last next: first.
	^ last
]

{ #category : 'enumerating' }
ValueHistoryLogEntry >> evaluate: aBlock [

	^ aBlock valueWithArguments: {
			  sequence.
			  object.
			  field.
			  old.
			  new.
			  site }
]

{ #category : 'accessing' }
ValueHistoryLogEntry >> next [

	^ next
]

{ #category : 'accessing' }
ValueHistoryLogEntry >> next: anEntry [

	next := anEntry
]

{ #category : 'accessing' }
ValueHistoryLogEntry >> sequence [
	"Nil if I was never filled"

	^ sequence
]

{ #category : 'recording' }
ValueHistoryLogEntry >> sequence: anInteger object: anObject field: aSymbol old: oldValue new: newValue site: aSite [

	sequence := anInteger.
	object := anObject.
	field := aSymbol.
	old := oldValue.
	new := newValue.
	site := aSite
]
