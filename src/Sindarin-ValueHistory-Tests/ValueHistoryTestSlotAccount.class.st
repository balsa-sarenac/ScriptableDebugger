"
I am a subject whose balance is a ValueHistorySlot.
"
Class {
	#name : 'ValueHistoryTestSlotAccount',
	#superclass : 'Object',
	#instVars : [
		'#balance => ValueHistorySlot',
		'#owner'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'accessing' }
ValueHistoryTestSlotAccount >> balance [

	^ balance
]

{ #category : 'accessing' }
ValueHistoryTestSlotAccount >> balance: anInteger [

	balance := anInteger
]

{ #category : 'operations' }
ValueHistoryTestSlotAccount >> deposit: anInteger [

	balance := balance + anInteger
]

{ #category : 'initialization' }
ValueHistoryTestSlotAccount >> initialize [

	super initialize.
	balance := 0
]

{ #category : 'accessing' }
ValueHistoryTestSlotAccount >> owner [

	^ owner
]

{ #category : 'operations' }
ValueHistoryTestSlotAccount >> resetIn: aCollection [
	"A write from inside a block, and an assignment used as a value"

	aCollection do: [ :each | balance := owner := each ].
	^ balance := 0
]
