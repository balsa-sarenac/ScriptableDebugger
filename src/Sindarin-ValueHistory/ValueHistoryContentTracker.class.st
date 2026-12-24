"
I record changes inside collections held by the recorded fields. It does not matter which code makes the change, so I also find code that got hold of the collection and changed it without its owner knowing.

I make each tracked collection read-only. The VM then stops every write to it, and Pharo sends #modificationForbiddenFor:index:value:. A MetaLink in that method calls me: I do the write, and record the message that caused it, with the code that sent it. The code under study sees no difference, except that #isReadOnlyObject answers true and that #become: fails for these objects.

I track Array, OrderedCollection, Set, Dictionary, and their subclasses that store their elements in the same way. Not strings, streams, bags or linked lists. A literal array is read-only already, so it cannot change.

Each write costs microseconds. A message that moves many elements, like removing the first of a long list or sorting, costs that for each moved element.

Only one tracker can run at a time.
"
Class {
	#name : 'ValueHistoryContentTracker',
	#superclass : 'Object',
	#instVars : [
		'log',
		'owners',
		'mutex',
		'link'
	],
	#classVars : [
		'Active'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'tracking' }
ValueHistoryContentTracker >> addPart: anObject of: anOwner [

	anObject isReadOnlyObject ifTrue: [ ^ self ].
	owners at: anObject put: anOwner.
	anObject setIsReadOnlyObject: true
]

{ #category : 'testing' }
ValueHistoryContentTracker >> canMiss: anObject [
	"True for a collection whose changes I do not see. Strings are not counted: they are mostly used as values."

	anObject isCollection ifFalse: [ ^ false ].
	anObject isString ifTrue: [ ^ false ].
	^ (ValueHistoryTrackedCollection canTrack: anObject) not
]

{ #category : 'recording' }
ValueHistoryContentTracker >> handle: aModificationForbidden [
	"Called instead of signalling the exception. Answers the stored value, as the write would."

	| part owner operation oldStorage |
	aModificationForbidden fieldIndex ifNil: [
		^ aModificationForbidden signal ].
	part := aModificationForbidden object.
	owner := mutex critical: [ owners at: part ifAbsent: [ nil ] ].
	owner ifNil: [ ^ aModificationForbidden signal ].
	(owner stillHas: part) ifFalse: [
		^ self perform: aModificationForbidden on: part ].
	operation := self
		             operationOn: owner
		             part: part
		             replacing: [
			             part instVarAt: aModificationForbidden fieldIndex ].
	oldStorage := owner storage.
	self perform: aModificationForbidden on: part.
	mutex critical: [
		owner storage == oldStorage ifFalse: [
			self releasePart: oldStorage.
			owner parts do: [ :each | self addPart: each of: owner ] ].
		(part == oldStorage and: [
			 owner collection isDictionary and: [
				 aModificationForbidden newValue notNil ] ]) ifTrue: [
			self addPart: aModificationForbidden newValue of: owner ] ].
	operation sizeAfter: owner size.
	^ aModificationForbidden newValue
]

{ #category : 'initialization' }
ValueHistoryContentTracker >> initialize [

	super initialize.
	mutex := Mutex new.
	owners := WeakIdentityKeyDictionary new
]

{ #category : 'private' }
ValueHistoryContentTracker >> isLibraryCode: aContext [

	| method package |
	method := aContext compiledCode method.
	method isDoIt ifTrue: [ ^ false ].
	package := method package ifNil: [ ^ false ].
	^ (package name beginsWith: 'Collections-') or: [
		  package name = 'Kernel' ]
]

{ #category : 'recording' }
ValueHistoryContentTracker >> operationOn: anOwner part: aPart replacing: aBlock [
	"Find the message that the code outside the collection library sent, and record it at its first write"

	| context message last operation |
	context := thisContext.
	[ context selector == #modificationForbiddenFor:index:value: ]
		whileFalse: [ context := context sender ].
	context := context sender.
	[ context notNil and: [ self isLibraryCode: context ] ] whileTrue: [
		last := context.
		(context receiver == anOwner collection and: [
			 context isBlockContext not ]) ifTrue: [ message := context ].
		context := context sender ].
	message := message ifNil: [ last ].
	(anOwner lastOperation notNil and: [
		 anOwner lastOperation isIn: message ]) ifTrue: [
		^ anOwner lastOperation ].
	operation := ValueHistoryOperation
		             context: message
		             size: anOwner size.
	(aPart ~~ anOwner collection or: [ aPart class == Array ]) ifTrue: [
		operation replacedValue: aBlock value ].
	anOwner lastOperation: operation.
	log
		addContentChange: operation
		of: anOwner collection
		site: (context ifNotNil: [ ValueHistoryCallSite context: context ]).
	^ operation
]

{ #category : 'private' }
ValueHistoryContentTracker >> perform: aModificationForbidden on: anObject [
	"Only primitives run while the object is writable, so no other process can write to it unseen"

	| selector index value |
	selector := aModificationForbidden retrySelector.
	index := aModificationForbidden fieldIndex.
	value := aModificationForbidden newValue.
	anObject setIsReadOnlyObject: false.
	anObject perform: selector with: index with: value.
	anObject setIsReadOnlyObject: true.
	^ value
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> releasePart: anObject [

	(owners includesKey: anObject) ifFalse: [ ^ self ].
	anObject setIsReadOnlyObject: false.
	owners removeKey: anObject
]

{ #category : 'running' }
ValueHistoryContentTracker >> startWithLog: aLog [

	Active ifNotNil: [
		^ self error: 'Another recorder is already recording contents' ].
	Active := self.
	log := aLog.
	link := MetaLink new
		        metaObject: self;
		        selector: #handle:;
		        arguments: #( receiver );
		        control: #instead;
		        option: #( + optionCompileOnLinkInstallation );
		        yourself.
	((ProtoObject >> #modificationForbiddenFor:index:value:) ast sendNodes
		 detect: [ :each | each selector == #signal ]) link: link
]

{ #category : 'running' }
ValueHistoryContentTracker >> stop [
	"Make everything writable again before the link goes"

	Active == self ifFalse: [ ^ self ].
	mutex critical: [
		owners keys do: [ :each |
			each ifNotNil: [ each setIsReadOnlyObject: false ] ].
		owners valuesDo: [ :each | each lastOperation: nil ].
		owners := WeakIdentityKeyDictionary new ].
	link ifNotNil: [ link uninstall ].
	link := nil.
	Active := nil
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> track: anObject [

	(ValueHistoryTrackedCollection canTrack: anObject) ifFalse: [ ^ self ].
	mutex critical: [
		| owner |
		(anObject isReadOnlyObject or: [ owners includesKey: anObject ])
			ifFalse: [
				owner := ValueHistoryTrackedCollection on: anObject.
				owner parts do: [ :each | self addPart: each of: owner ] ] ]
]
