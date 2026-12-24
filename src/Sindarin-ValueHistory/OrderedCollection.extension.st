Extension { #name : 'OrderedCollection' }

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryAdd: newObject [

	<valueHistoryFastPath: #add: kernelHash: 47545732 needs: #( addLast: size )>
	array isReadOnlyObject ifTrue: [
		(lastIndex < array size and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #add:.
						  nil.
						  (lastIndex - firstIndex + 1).
						  (lastIndex - firstIndex + 2).
						  newObject }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ lastIndex < array size ] ] ])
			ifTrue: [
				self setIsReadOnlyObject: false.
				array setIsReadOnlyObject: false.
				lastIndex := lastIndex + 1.
				array at: lastIndex put: newObject.
				array setIsReadOnlyObject: true.
				self setIsReadOnlyObject: true.
				^ newObject ] ]
]

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryAddFirst: newObject [

	<valueHistoryFastPath: #addFirst: kernelHash: 223725807 needs: #( size )>
	array isReadOnlyObject ifTrue: [
		(firstIndex > 1 and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #addFirst:.
						  nil.
						  (lastIndex - firstIndex + 1).
						  (lastIndex - firstIndex + 2).
						  newObject }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ firstIndex > 1 ] ] ]) ifTrue: [
			self setIsReadOnlyObject: false.
			array setIsReadOnlyObject: false.
			firstIndex := firstIndex - 1.
			array at: firstIndex put: newObject.
			array setIsReadOnlyObject: true.
			self setIsReadOnlyObject: true.
			^ newObject ] ]
]

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryAddLast: newObject [

	<valueHistoryFastPath: #addLast: kernelHash: 243955052 needs: #( size )>
	array isReadOnlyObject ifTrue: [
		(lastIndex < array size and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #addLast:.
						  nil.
						  (lastIndex - firstIndex + 1).
						  (lastIndex - firstIndex + 2).
						  newObject }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ lastIndex < array size ] ] ])
			ifTrue: [
				self setIsReadOnlyObject: false.
				array setIsReadOnlyObject: false.
				lastIndex := lastIndex + 1.
				array at: lastIndex put: newObject.
				array setIsReadOnlyObject: true.
				self setIsReadOnlyObject: true.
				^ newObject ] ]
]

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryAt: anInteger put: anObject [

	<valueHistoryFastPath: #at:put: kernelHash: 233053004 needs: #( size )>
	(array isReadOnlyObject and: [ anInteger class == SmallInteger ])
		ifTrue: [
			| i |
			i := anInteger + firstIndex - 1.
			(anInteger >= 1 and: [
				 i <= lastIndex and: [
					 (ValueHistoryContentTracker current
						  record: {
								  #at:put:.
								  (array at: i).
								  (lastIndex - firstIndex + 1).
								  (lastIndex - firstIndex + 1).
								  anInteger.
								  anObject }
						  in: self
						  context: thisContext) notNil and: [
						 i := anInteger + firstIndex - 1.
						 array isReadOnlyObject and: [ i <= lastIndex ] ] ] ])
				ifTrue: [
					array setIsReadOnlyObject: false.
					array at: i put: anObject.
					array setIsReadOnlyObject: true.
					^ anObject ] ]
]

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryRemoveFirst [

	<valueHistoryFastPath: #removeFirst kernelHash: 196851300 needs: #( size isEmpty emptyCheck )>
	array isReadOnlyObject ifTrue: [
		(firstIndex <= lastIndex and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #removeFirst.
						  (array at: firstIndex).
						  (lastIndex - firstIndex + 1).
						  (lastIndex - firstIndex) }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ firstIndex <= lastIndex ] ] ])
			ifTrue: [
				| removed |
				self setIsReadOnlyObject: false.
				array setIsReadOnlyObject: false.
				removed := array at: firstIndex.
				array at: firstIndex put: nil.
				firstIndex := firstIndex + 1.
				array setIsReadOnlyObject: true.
				self setIsReadOnlyObject: true.
				^ removed ] ]
]

{ #category : '*Sindarin-ValueHistory' }
OrderedCollection >> valueHistoryRemoveLast [

	<valueHistoryFastPath: #removeLast kernelHash: 82733122 needs: #( size isEmpty emptyCheck )>
	array isReadOnlyObject ifTrue: [
		(firstIndex <= lastIndex and: [
			 (ValueHistoryContentTracker current
				  record: {
						  #removeLast.
						  (array at: lastIndex).
						  (lastIndex - firstIndex + 1).
						  (lastIndex - firstIndex) }
				  in: self
				  context: thisContext) notNil and: [
				 array isReadOnlyObject and: [ firstIndex <= lastIndex ] ] ])
			ifTrue: [
				| removed |
				self setIsReadOnlyObject: false.
				array setIsReadOnlyObject: false.
				removed := array at: lastIndex.
				array at: lastIndex put: nil.
				lastIndex := lastIndex - 1.
				array setIsReadOnlyObject: true.
				self setIsReadOnlyObject: true.
				^ removed ] ]
]
