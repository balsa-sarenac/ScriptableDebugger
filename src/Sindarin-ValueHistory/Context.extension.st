Extension { #name : 'Context' }

{ #category : '*Sindarin-ValueHistory' }
Context >> valueHistoryRunsMachineCode [
	"Whether the VM runs me as machine code now, and not in its interpreter"

	| state |
	state := self valueHistoryState.
	^ state isInteger and: [ (state bitAnd: 4) ~= 0 ]
]

{ #category : '*Sindarin-ValueHistory' }
Context >> valueHistoryState [
	"The VM answers bits that describe my stack frame, among them: 2 I have a frame, 4 it runs machine code"

	<primitive: 213>
	^ nil
]
