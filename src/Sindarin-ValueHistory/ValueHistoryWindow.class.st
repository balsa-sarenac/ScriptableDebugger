"
I am the time during which one message can change a tracked collection at full speed. A message that writes many times, like sorting, would otherwise stop at every write.

I make the collection writable, and catch the end of the message with an #ensure: context that I put below it on the stack. So I also close when the message is left by an exception, by a return from a block, or because its process is terminated. When I close, I protect the collection again, and find out what the message did to it.

A fast path that knows beforehand what it changes uses me without that context: it sends #open and #close itself, in the blocks of an ensure:.

While I am open, all changes to the collection count as part of my message, also those that a block given to it makes with a message of its own. Changes by another process are missed.
"
Class {
	#name : 'ValueHistoryWindow',
	#superclass : 'Object',
	#instVars : [
		'tracker',
		'owner',
		'message',
		'operation',
		'storage',
		'expectedSize'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'opening' }
ValueHistoryWindow class >> open: anOwner in: aContext tracker: aTracker ensure: anEnsureContext [

	^ self basicNew
		  openOn: anOwner
		  in: aContext
		  tracker: aTracker
		  ensure: anEnsureContext
]

{ #category : 'instance creation' }
ValueHistoryWindow class >> for: anOwner tracker: aTracker expectedSize: anInteger [

	^ self basicNew setOwner: anOwner tracker: aTracker expectedSize: anInteger
]

{ #category : 'closing' }
ValueHistoryWindow >> abandon [
	"The recording ends before the message does"

	operation ifNotNil: [ operation sizeAfter: owner collection size ].
	owner window: nil.
	owner := nil
]

{ #category : 'closing' }
ValueHistoryWindow >> close [

	| theOwner |
	theOwner := owner ifNil: [ ^ self ].
	owner := nil.
	theOwner window: nil.
	operation ifNotNil: [
		operation sizeAfter: theOwner collection size ].
	"To protect a dictionary, one has to look at all its associations. That is not needed after a message that did just what was expected."
	(expectedSize notNil and: [
		 theOwner storage == storage and: [
			 theOwner collection size = expectedSize ] ]) ifTrue: [
		^ tracker protectUnchangedPartsOf: theOwner ].
	tracker protect: theOwner replacing: storage
]

{ #category : 'accessing' }
ValueHistoryWindow >> message [

	^ message
]

{ #category : 'opening' }
ValueHistoryWindow >> open [

	owner ifNil: [ ^ self ].
	owner window: self.
	owner collection setIsReadOnlyObject: false.
	storage setIsReadOnlyObject: false
]

{ #category : 'opening' }
ValueHistoryWindow >> openOn: anOwner in: aContext tracker: aTracker ensure: anEnsureContext [

	| ensureContext closing |
	tracker := aTracker.
	owner := anOwner.
	message := aContext.
	operation := anOwner operation.
	storage := anOwner storage.
	closing := [ self close ].
	ensureContext := anEnsureContext shallowCopy.
	"The argument of ensure:, and the temporary variable where the kernel looks for it"
	ensureContext basicAt: 1 put: closing.
	ensureContext basicAt: 2 put: closing.
	ensureContext privSender: aContext sender.
	aContext privSender: ensureContext.
	anOwner window: self.
	anOwner collection setIsReadOnlyObject: false.
	(storage notNil and: [ anOwner isDictionary not ]) ifTrue: [
		storage setIsReadOnlyObject: false ]
]

{ #category : 'accessing' }
ValueHistoryWindow >> operation [

	^ operation
]

{ #category : 'initialization' }
ValueHistoryWindow >> setOwner: anOwner tracker: aTracker expectedSize: anInteger [

	owner := anOwner.
	tracker := aTracker.
	expectedSize := anInteger.
	message := anOwner message.
	operation := anOwner operation.
	storage := anOwner storage
]
