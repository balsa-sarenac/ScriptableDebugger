Extension { #name : 'Set' }

{ #category : '*Sindarin-ValueHistory' }
Set >> valueHistoryAdd: newObject [

	<valueHistoryFastPath: #add: kernelHash: 20182209 needs: #( size atNewIndex:put: fullCheck )>
	array isReadOnlyObject ifTrue: [
		| i element |
		i := self scanFor: newObject.
		(array at: i) ifNotNil: [ ^ newObject ].
		element := newObject asCollectionElement.
		(array size - tally > (array size // 4 max: 1) and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #add:.
						  nil.
						  tally.
						  (tally + 1).
						  newObject }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ (array at: i) isNil ] ] ])
			ifTrue: [
				self setIsReadOnlyObject: false.
				array setIsReadOnlyObject: false.
				array at: i put: element.
				tally := tally + 1.
				array setIsReadOnlyObject: true.
				self setIsReadOnlyObject: true.
				^ newObject ] ]
]

{ #category : '*Sindarin-ValueHistory' }
Set >> valueHistoryRemove: oldObject ifAbsent: aBlock [

	<valueHistoryFastPath: #remove:ifAbsent: kernelHash: 155066742 needs: #( size fixCollisionsFrom: )>
	array isReadOnlyObject ifTrue: [
		| i removed window |
		i := self findElementOrNil: oldObject.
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
			^ oldObject ] ]
]
