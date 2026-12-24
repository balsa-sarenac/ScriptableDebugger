Extension { #name : 'Object' }

{ #category : '*Sindarin-ValueHistory' }
Object >> valueHistoryAt: index put: value [
	"Runs only when the primitive has failed"

	<valueHistoryFastPath: #at:put: kernelHash: 84736915 needs: #(  )>
	(self isReadOnlyObject and: [
		 self class == Array and: [
			 index class == SmallInteger and: [
				 index >= 1 and: [ index <= self basicSize ] ] ] ]) ifTrue: [
		((ValueHistoryContentTracker current
			  record: {
					  #at:put:.
					  (self basicAt: index).
					  self basicSize.
					  self basicSize.
					  index.
					  value }
			  in: self
			  context: thisContext) notNil and: [ self isReadOnlyObject ])
			ifTrue: [
				self setIsReadOnlyObject: false.
				self basicAt: index put: value.
				self setIsReadOnlyObject: true.
				^ value ] ]
]
