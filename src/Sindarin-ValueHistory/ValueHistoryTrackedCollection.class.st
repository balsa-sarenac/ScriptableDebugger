"
I know which objects store the contents of one tracked collection: the collection itself, the array inside it, and the associations of a dictionary. A write to any of them changes the collection.

I also know the message that is changing the collection now, so that all its writes make one operation. I refer to the collection, to the context of that message and to its operation weakly.
"
Class {
	#name : 'ValueHistoryTrackedCollection',
	#superclass : 'Object',
	#type : 'weak',
	#instVars : [
		'storageIndex',
		'isDictionary',
		'isHashed',
		'writeCount',
		'isFast',
		'window'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'testing' }
ValueHistoryTrackedCollection class >> canTrack: anObject [

	^ self
		  canTrack: anObject
		  storedAt: (self storageIndexIn: anObject class)
]

{ #category : 'testing' }
ValueHistoryTrackedCollection class >> canTrack: anObject storedAt: aStorageIndex [
	"Some hashed collections choose for each instance how to store the elements"

	aStorageIndex = 0 ifTrue: [ ^ false ].
	^ aStorageIndex < 0 or: [
		  (anObject instVarAt: aStorageIndex) class == Array or: [
			  anObject isKindOf: OrderedCollection ] ]
]

{ #category : 'instance creation' }
ValueHistoryTrackedCollection class >> on: aCollection storedAt: aStorageIndex [

	^ (self basicNew: 3) setCollection: aCollection storedAt: aStorageIndex
]

{ #category : 'testing' }
ValueHistoryTrackedCollection class >> storageIndexIn: aClass [
	"Which instance variable has the array with the elements. -1 if the instances are arrays themselves, 0 if I cannot track them."

	aClass == Array ifTrue: [ ^ -1 ].
	((aClass includesBehavior: OrderedCollection) or: [
		 (aClass includesBehavior: HashedCollection) and: [
			 (aClass includesBehavior: MethodDictionary) not and: [
				 (aClass includesBehavior: SystemEnvironment) not ] ] ])
		ifFalse: [ ^ 0 ].
	^ aClass allInstVarNames indexOf: 'array'
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> beginOperation: anOperation in: aContext [

	self basicAt: 2 put: aContext.
	self basicAt: 3 put: anOperation.
	writeCount := 0
]

{ #category : 'testing' }
ValueHistoryTrackedCollection >> canUseFastPath: anObject [
	"Not while a message has made the collection writable. The object can also be the array inside my collection, or an association."

	^ isFast and: [ window isNil and: [ (self basicAt: 1) == anObject ] ]
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> collection [

	^ self basicAt: 1
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> countWrite [
	"How often the present message has written, this time included"

	^ writeCount := writeCount + 1
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> forgetMessage [
	"Another message has changed the collection. If the last one goes on, it makes a new operation."

	self basicAt: 2 put: nil
]

{ #category : 'testing' }
ValueHistoryTrackedCollection >> isDictionary [

	^ isDictionary
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> isFast: aBoolean [

	isFast := aBoolean
]

{ #category : 'testing' }
ValueHistoryTrackedCollection >> isHashed [

	^ isHashed
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> message [
	"The context of the last message that changed the collection. It may have returned."

	^ self basicAt: 2
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> operation [
	"Nil if the log has already dropped it"

	^ self basicAt: 3
]

{ #category : 'initialization' }
ValueHistoryTrackedCollection >> setCollection: aCollection storedAt: aStorageIndex [

	self basicAt: 1 put: aCollection.
	storageIndex := aStorageIndex.
	isDictionary := aCollection isDictionary.
	isHashed := aCollection isKindOf: HashedCollection.
	writeCount := 0.
	isFast := false
]

{ #category : 'testing' }
ValueHistoryTrackedCollection >> stillHas: aPart [
	"False for an association that was removed from the dictionary, and for an array that was replaced"

	| collection |
	collection := self collection.
	(aPart == collection or: [ aPart == self storage ]) ifTrue: [ ^ true ].
	^ isDictionary and: [ aPart class ~~ Array and: [
		(collection associationAt: aPart key ifAbsent: [ nil ]) == aPart ] ]
]

{ #category : 'accessing' }
ValueHistoryTrackedCollection >> storage [
	"The array inside the collection, or nil if the collection is an array itself"

	^ storageIndex > 0 ifTrue: [
		  (self basicAt: 1) instVarAt: storageIndex ]
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> window [

	^ window
]

{ #category : 'operation' }
ValueHistoryTrackedCollection >> window: aWindow [

	window := aWindow
]
