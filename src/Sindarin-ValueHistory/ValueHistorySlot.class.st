"
I am an instance variable that can record its own writes. Use me in a class definition:

	Object << #Account
		slots: { #balance => ValueHistorySlot };
		package: 'Bank'

I record only while a ValueHistoryRecorder that covers my class is recording. Otherwise I just store the value. Reads are as fast as for an ordinary instance variable.

Unlike the MetaLinks used for ordinary instance variables, I need the class definition to be changed, but I also catch reflective writes with #write:to: (not #instVarAt:put:).
"
Class {
	#name : 'ValueHistorySlot',
	#superclass : 'IndexedSlot',
	#instVars : [
		'probe'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'attaching' }
ValueHistorySlot >> attach: aProbe [

	(probe notNil and: [ probe ~~ aProbe ]) ifTrue: [
		^ self error: 'Another recorder is already recording ' , name ].
	probe := aProbe
]

{ #category : 'attaching' }
ValueHistorySlot >> detach: aProbe [

	probe == aProbe ifTrue: [ probe := nil ]
]

{ #category : 'code generation' }
ValueHistorySlot >> emitStore: aMethodBuilder [
	"Generate: self slot write: <stackTop> to: receiver site: <this assignment>"

	| tempName |
	tempName := '0slotTempForStackManipulation'.
	aMethodBuilder
		addTemp: tempName;
		storeTemp: tempName;
		popTop;
		pushLiteral: self;
		pushTemp: tempName;
		pushReceiver;
		pushLiteral: aMethodBuilder sourceNode asValueHistoryWriteSite;
		send: #write:to:site:
]

{ #category : 'code generation' }
ValueHistorySlot >> emitValue: aMethodBuilder [

	aMethodBuilder pushInstVar: index
]

{ #category : 'copying' }
ValueHistorySlot >> postCopy [

	super postCopy.
	probe := nil
]

{ #category : 'meta-object-protocol' }
ValueHistorySlot >> write: aValue to: anObject [

	<reflection: 'Object Modification - State modification'>
	^ self write: aValue to: anObject site: nil
]

{ #category : 'meta-object-protocol' }
ValueHistorySlot >> write: aValue to: anObject site: aSite [

	probe ifNotNil: [ :aProbe |
		aProbe write: aValue to: anObject site: aSite ].
	^ super write: aValue to: anObject
]
