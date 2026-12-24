"
I override methods that change the collection, and call those of the superclass. OrderedCollection>>#add: sends #addLast: to me, so a fast path for #add: must not leave my method out.
"
Class {
	#name : 'ValueHistoryTestQueue',
	#superclass : 'OrderedCollection',
	#instVars : [
		'notes'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'adding' }
ValueHistoryTestQueue >> addLast: anObject [

	notes := (notes ifNil: [ 0 ]) + 1.
	^ super addLast: anObject
]

{ #category : 'accessing' }
ValueHistoryTestQueue >> notes [

	^ notes
]

{ #category : 'removing' }
ValueHistoryTestQueue >> removeFirst [

	^ super removeFirst -> self size
]
