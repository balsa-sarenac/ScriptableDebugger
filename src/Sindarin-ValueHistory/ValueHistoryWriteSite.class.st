"
I say where in the code a write is: the method, the line, and the text of the assignment or message.
"
Class {
	#name : 'ValueHistoryWriteSite',
	#superclass : 'Object',
	#instVars : [
		'methodClass',
		'selector',
		'line',
		'sourceCode'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryWriteSite class >> fromNode: aNode [

	^ self new initializeFromNode: aNode
]

{ #category : 'converting' }
ValueHistoryWriteSite >> asValueHistoryWriteSite [

	^ self
]

{ #category : 'initialization' }
ValueHistoryWriteSite >> initializeFromNode: aNode [

	| methodNode source |
	methodNode := aNode methodNode.
	methodClass := methodNode methodClass.
	selector := methodNode selector.
	source := methodNode source.
	line := source ifNotNil: [
		        (source first: aNode start) lineCount ].
	sourceCode := aNode sourceCode
]

{ #category : 'accessing' }
ValueHistoryWriteSite >> line [
	"The line in the method source; 1 is the line of the selector"

	^ line
]

{ #category : 'accessing' }
ValueHistoryWriteSite >> methodClass [

	^ methodClass
]

{ #category : 'printing' }
ValueHistoryWriteSite >> printOn: aStream [

	aStream
		print: methodClass;
		nextPutAll: '>>';
		print: selector;
		nextPutAll: ' line ';
		print: line;
		nextPutAll: ': ';
		nextPutAll: sourceCode
]

{ #category : 'accessing' }
ValueHistoryWriteSite >> selector [

	^ selector
]

{ #category : 'accessing' }
ValueHistoryWriteSite >> sourceCode [

	^ sourceCode
]
