Extension { #name : 'OCAssignmentNode' }

{ #category : '*Sindarin-ValueHistory' }
OCAssignmentNode >> asValueHistoryWriteSite [

	^ ValueHistoryWriteSite fromNode: self
]
