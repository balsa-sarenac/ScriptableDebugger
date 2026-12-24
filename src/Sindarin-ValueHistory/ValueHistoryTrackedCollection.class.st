"
I know which objects store the contents of one tracked collection: the collection itself, the array inside it, and the associations of a dictionary. A write to any of them changes the collection.
"
Class {
	#name : 'ValueHistoryTrackedCollection',
	#superclass : 'Object',
	#instVars : [
		'collection',
		'lastOperation'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'testing' }
ValueHistoryTrackedCollection class >> canTrack: anObject [

	anObject class == Array ifTrue: [ ^ true ].
	(anObject isKindOf: OrderedCollection) ifTrue: [ ^ true ].
	^ (anObject isKindOf: HashedCollection) and: [
		  (anObject instVarNamed: 'array') class == Array and: [
			  (anObject isKindOf: MethodDictionary) not and: [
				  (anObject isKindOf: SystemEnvironment) not ] ] ]
]

{ #category : 'instance creation' }
ValueHistoryTrackedCollection class >> on: aCollection [

	^ self new setCollection: aCollection
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> collection [

	^ collection
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> lastOperation [

	^ lastOperation
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> lastOperation: anOperation [

	lastOperation ifNotNil: [ lastOperation finish ].
	lastOperation := anOperation
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> parts [

	| parts |
	parts := OrderedCollection with: collection.
	self storage ifNotNil: [ :storage |
		parts add: storage.
		collection isDictionary ifTrue: [
			storage do: [ :each | each ifNotNil: [ parts add: each ] ] ] ].
	^ parts
]

{ #category : 'initialization' }
ValueHistoryTrackedCollection >> setCollection: aCollection [

	collection := aCollection
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> size [

	^ collection size
]

{ #category : 'testing' }
ValueHistoryTrackedCollection >> stillHas: aPart [
	"False for an association that was removed from the dictionary"

	(aPart == collection or: [ aPart == self storage ]) ifTrue: [ ^ true ].
	^ (collection associationAt: aPart key ifAbsent: [ nil ]) == aPart
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> storage [
	"The array inside the collection, or nil if the collection is an array itself"

	^ collection class == Array ifFalse: [
		  collection instVarNamed: 'array' ]
]
