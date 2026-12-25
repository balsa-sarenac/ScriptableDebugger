Extension { #name : 'Dictionary' }

{ #category : '*Sindarin-ValueHistory' }
Dictionary >> valueHistoryAt: key put: anObject [

	<valueHistoryFastPath: #at:put: kernelHash: 210932090 needs: #( size atNewIndex:put: fullCheck )>
	array isReadOnlyObject ifTrue: [
		| i association owner |
		i := self findElementOrNil: key.
		association := array at: i.
		association
			ifNil: [
				(array size - tally > (array size // 4 max: 1) and: [
					 (owner := ValueHistoryContentTracker current
						           record: {
								           #at:put:.
								           nil.
								           tally.
								           (tally + 1).
								           key.
								           anObject }
						           in: self
						           context: thisContext) notNil ]) ifTrue: [
					association := Association key: key value: anObject.
					ValueHistoryContentTracker current
						addPart: association
						of: owner.
					(array isReadOnlyObject and: [ (array at: i) isNil ]) ifTrue: [
						self setIsReadOnlyObject: false.
						array setIsReadOnlyObject: false.
						array at: i put: association.
						tally := tally + 1.
						array setIsReadOnlyObject: true.
						self setIsReadOnlyObject: true.
						^ anObject ] ] ]
			ifNotNil: [
				(association class == Association and: [
					 association isReadOnlyObject and: [
						 (ValueHistoryContentTracker current
							  record: {
									  #at:put:.
									  (association instVarAt: 2).
									  tally.
									  tally.
									  key.
									  anObject }
							  in: self
							  context: thisContext) notNil and: [
							 association isReadOnlyObject ] ] ]) ifTrue: [
					association setIsReadOnlyObject: false.
					association instVarAt: 2 put: anObject.
					association setIsReadOnlyObject: true.
					^ anObject ] ] ]
]

{ #category : '*Sindarin-ValueHistory' }
Dictionary >> valueHistoryRemoveKey: key ifAbsent: aBlock [

	<valueHistoryFastPath: #removeKey:ifAbsent: kernelHash: 94415251 needs: #( size fixCollisionsFrom: )>
	array isReadOnlyObject ifTrue: [
		| i removed window |
		i := self findElementOrNil: key.
		removed := array at: i.
		(removed notNil and: [
			 (window := ValueHistoryContentTracker current
				            windowFor: thisContext
				            in: self
				            replacing: removed
				            sizeAfter: tally - 1) notNil ]) ifTrue: [
			[
			window open.
			array at: i put: nil.
			tally := tally - 1.
			(array at: i \\ array size + 1) ifNotNil: [
				self fixCollisionsFrom: i ] ] ensure: [ window close ].
			^ removed value ] ]
]
