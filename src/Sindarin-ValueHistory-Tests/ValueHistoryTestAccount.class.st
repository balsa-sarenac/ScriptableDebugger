"
I am a subject with ordinary instance variables.
"
Class {
	#name : 'ValueHistoryTestAccount',
	#superclass : 'Object',
	#instVars : [
		'balance',
		'owner'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'accessing' }
ValueHistoryTestAccount >> balance [

	^ balance
]

{ #category : 'accessing' }
ValueHistoryTestAccount >> balance: anInteger [

	balance := anInteger
]

{ #category : 'operations' }
ValueHistoryTestAccount >> deposit: anInteger [

	balance := balance + anInteger
]

{ #category : 'initialization' }
ValueHistoryTestAccount >> initialize [

	super initialize.
	balance := 0
]

{ #category : 'accessing' }
ValueHistoryTestAccount >> owner [

	^ owner
]

{ #category : 'operations' }
ValueHistoryTestAccount >> resetIn: aCollection [
	"A write from inside a block, and an assignment used as a value"

	aCollection do: [ :each | balance := owner := each ].
	^ balance := 0
]
