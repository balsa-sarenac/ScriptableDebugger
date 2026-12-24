"
I describe one message that changed a collection, such as add: 5, and the size before and after it. I refer to the arguments themselves, not to copies.
"
Class {
	#name : 'ValueHistoryOperation',
	#superclass : 'Object',
	#instVars : [
		'selector',
		'arguments',
		'replacedValue',
		'sizeBefore',
		'sizeAfter',
		'context'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryOperation class >> context: aContext size: anInteger [

	^ self new setContext: aContext size: anInteger
]

{ #category : 'accessing' }
ValueHistoryOperation >> arguments [

	^ arguments
]

{ #category : 'initialization' }
ValueHistoryOperation >> finish [
	"Let go of the stack"

	context := nil
]

{ #category : 'testing' }
ValueHistoryOperation >> isIn: aContext [
	"One message can write to the collection many times"

	^ context == aContext
]

{ #category : 'printing' }
ValueHistoryOperation >> printOn: aStream [

	arguments
		ifEmpty: [ aStream nextPutAll: selector ]
		ifNotEmpty: [
			selector isBinary
				ifTrue: [
					aStream
						nextPutAll: selector;
						space;
						nextPutAll: (arguments first printStringLimitedTo: 60) ]
				ifFalse: [
					selector keywords withIndexDo: [ :keyword :i |
						i > 1 ifTrue: [ aStream space ].
						aStream
							nextPutAll: keyword;
							space;
							nextPutAll:
								((arguments at: i) printStringLimitedTo: 60) ] ] ].
	sizeBefore = sizeAfter
		ifTrue: [
			replacedValue ifNotNil: [
				aStream
					nextPutAll: ' (was ';
					nextPutAll: (replacedValue printStringLimitedTo: 60);
					nextPut: $) ] ]
		ifFalse: [
			aStream
				nextPutAll: ' (size ';
				print: sizeBefore;
				nextPutAll: ' -> ';
				print: sizeAfter;
				nextPut: $) ]
]

{ #category : 'accessing' }
ValueHistoryOperation >> replacedValue [

	^ replacedValue
]

{ #category : 'accessing' }
ValueHistoryOperation >> replacedValue: anObject [
	"The first element that the message overwrote"

	replacedValue := anObject
]

{ #category : 'accessing' }
ValueHistoryOperation >> selector [

	^ selector
]

{ #category : 'initialization' }
ValueHistoryOperation >> setContext: aContext size: anInteger [

	context := aContext.
	selector := aContext compiledCode method selector.
	arguments := aContext arguments.
	sizeBefore := anInteger.
	sizeAfter := anInteger
]

{ #category : 'accessing' }
ValueHistoryOperation >> sizeAfter [

	^ sizeAfter
]

{ #category : 'accessing' }
ValueHistoryOperation >> sizeAfter: anInteger [

	sizeAfter := anInteger
]

{ #category : 'accessing' }
ValueHistoryOperation >> sizeBefore [

	^ sizeBefore
]
