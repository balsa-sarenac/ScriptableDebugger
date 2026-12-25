"
I describe one message that changed a collection, such as add: 5, and the size before and after it. I refer to the arguments themselves, not to copies.
"
Class {
	#name : 'ValueHistoryOperation',
	#superclass : 'Object',
	#instVars : [
		'code',
		'arguments',
		'replacedValue',
		'sizeBefore',
		'sizeAfter'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryOperation class >> context: aContext size: anInteger [

	^ self basicNew setContext: aContext size: anInteger
]

{ #category : 'instance creation' }
ValueHistoryOperation class >> from: anOperationOrArray [
	"The fast paths log only an array: selector, replaced value, size before, size after, and the arguments"

	^ anOperationOrArray class == Array
		  ifTrue: [ self basicNew setArray: anOperationOrArray ]
		  ifFalse: [ anOperationOrArray ]
]

{ #category : 'accessing' }
ValueHistoryOperation >> arguments [

	^ arguments
]

{ #category : 'printing' }
ValueHistoryOperation >> printOn: aStream [

	| selector |
	selector := self selector.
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

	^ code isSymbol
		  ifTrue: [ code ]
		  ifFalse: [ code method selector ]
]

{ #category : 'initialization' }
ValueHistoryOperation >> setArray: anArray [

	code := anArray at: 1.
	replacedValue := anArray at: 2.
	sizeBefore := anArray at: 3.
	sizeAfter := anArray at: 4.
	arguments := anArray allButFirst: 4
]

{ #category : 'initialization' }
ValueHistoryOperation >> setContext: aContext size: anInteger [

	| count |
	code := aContext compiledCode.
	count := aContext numArgs.
	count = 0
		ifTrue: [ arguments := #(  ) ]
		ifFalse: [
			arguments := Array new: count.
			1 to: count do: [ :i |
				arguments at: i put: (aContext basicAt: i) ] ].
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
