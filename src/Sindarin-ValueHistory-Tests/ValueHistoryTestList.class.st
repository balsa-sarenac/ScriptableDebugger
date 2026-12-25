"
I am a collection that assigns a variable of its own in the middle of expressions. While I am recorded, the VM stops these assignments, and the expressions must still get the right values.
"
Class {
	#name : 'ValueHistoryTestList',
	#superclass : 'OrderedCollection',
	#instVars : [
		'mark'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistoryTestList >> first: a second: b third: c [

	^ { a. b. c }
]

{ #category : 'operations' }
ValueHistoryTestList >> markInALoop: anInteger [

	| sum |
	sum := 0.
	1 to: anInteger do: [ :i |
		mark := i.
		sum := sum + (mark := 2) ].
	^ sum
]

{ #category : 'operations' }
ValueHistoryTestList >> markInAnArgument: aBoolean [

	^ self
		  first: 1
		  second: (aBoolean
				   ifTrue: [
					   mark := 3.
					   4 ]
				   ifFalse: [ 5 ])
		  third: 6
]

{ #category : 'operations' }
ValueHistoryTestList >> markInArray: anObject [

	^ {
		  1.
		  (mark := anObject).
		  (anObject isNil
			   ifTrue: [ 0 ]
			   ifFalse: [
				   mark := 9.
				   mark := 10.
				   8 ]).
		  mark }
]

{ #category : 'operations' }
ValueHistoryTestList >> markInBlock: anInteger [

	^ #( 1 2 3 ) collect: [ :each |
		  mark := each.
		  (mark := each + 1) + anInteger ]
]

{ #category : 'operations' }
ValueHistoryTestList >> markOnly: anObject [

	mark := anObject
]
