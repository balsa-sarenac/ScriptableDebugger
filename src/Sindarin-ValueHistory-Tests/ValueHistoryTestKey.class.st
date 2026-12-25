"
I am a key whose #hash evaluates a block, so a test can run code in the middle of a message to a hashed collection.
"
Class {
	#name : 'ValueHistoryTestKey',
	#superclass : 'Object',
	#instVars : [
		'hash',
		'block'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'instance creation' }
ValueHistoryTestKey class >> hash: anInteger [

	^ self new setHash: anInteger
]

{ #category : 'comparing' }
ValueHistoryTestKey >> = anObject [

	^ self == anObject
]

{ #category : 'comparing' }
ValueHistoryTestKey >> hash [

	block ifNotNil: [ block value ].
	^ hash
]

{ #category : 'initialization' }
ValueHistoryTestKey >> setHash: anInteger [

	hash := anInteger
]

{ #category : 'accessing' }
ValueHistoryTestKey >> whenHashed: aBlock [

	block := aBlock
]
