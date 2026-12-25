"
I say where in the code a write is: the method, the line, and the text of the assignment.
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
ValueHistoryWriteSite class >> fromNode: anAssignmentNode [

	^ self new initializeFromNode: anAssignmentNode
]

{ #category : 'converting' }
ValueHistoryWriteSite >> asValueHistoryWriteSite [

	^ self
]

{ #category : 'initialization' }
ValueHistoryWriteSite >> initializeFromNode: anAssignmentNode [

	| methodNode source |
	methodNode := anAssignmentNode methodNode.
	methodClass := methodNode methodClass.
	selector := methodNode selector.
	source := methodNode source.
	line := source ifNotNil: [
		        (source first: anAssignmentNode start) lineCount ].
	sourceCode := anAssignmentNode sourceCode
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
