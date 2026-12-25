"
I record changes inside collections held by the recorded fields. It does not matter which code makes the change, so I also find code that got hold of the collection and changed it without its owner knowing.

I make each tracked collection read-only. The VM then stops every write to it. For a write to an array Pharo sends #modificationForbiddenFor:index:value:, and for a write to an instance variable #attemptToAssign:withIndex:. MetaLinks in these two methods call me: I do the write, and record the message that caused it, with the code that sent it. The code under study sees no difference, except that #isReadOnlyObject answers true and that #become: fails for these objects.

I track Array, OrderedCollection, Set, Dictionary, and their subclasses that store their elements in the same way. Not strings, streams, bags or linked lists. A literal array is read-only already, so it cannot change.

A ValueHistoryFastPath records the most common messages, like #add:, without any stopped write. The rest of the work is mine.

Each stopped write costs about a microsecond, most of it for finding the sender on the stack. When one message writes for the third time, I open a ValueHistoryWindow: the rest of the message runs at full speed.

Only one tracker can run at a time.
"
Class {
	#name : 'ValueHistoryContentTracker',
	#superclass : 'Object',
	#instVars : [
		'log',
		'parts',
		'links',
		'isActive',
		'ensureContext',
		'codes',
		'codeIsLibrary',
		'classes',
		'classStorageIndexes',
		'classIsFast',
		'lastUntrackedClass',
		'lastProgramCode',
		'fastPaths'
	],
	#classVars : [
		'Active',
		'Current'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'accessing' }
ValueHistoryContentTracker class >> current [
	"For the fast paths. The running tracker, or one that records nothing."

	^ Current
]

{ #category : 'recording' }
ValueHistoryContentTracker >> add: anObject field: aSymbol old: oldValue new: newValue site: aSite [
	"A recorded field gets a new value"

	newValue class == lastUntrackedClass ifFalse: [ self track: newValue ].
	log
		add: anObject
		field: aSymbol
		old: oldValue
		new: newValue
		site: aSite
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> addPart: anObject of: anOwner [

	anObject isReadOnlyObject ifTrue: [ ^ self ].
	parts at: anObject put: anOwner.
	isActive ifTrue: [ anObject setIsReadOnlyObject: true ]
]

{ #category : 'recording' }
ValueHistoryContentTracker >> assign: aValue at: anIndex in: anObject [
	"Called instead of #attemptToAssign:withIndex: when the VM has stopped the assignment of an instance variable.

	The method with the assignment must continue without a value on its stack. In machine code it does so if I just return, because the code after an assignment does not look for a value. The interpreter always pushes the value of a return, so there I have to leave like the kernel does, which is slow."

	| assigning |
	assigning := thisContext sender sender.
	(parts at: anObject)
		ifNil: [
			anObject
				modificationForbiddenFor: #instVarAt:put:
				index: anIndex
				value: aValue ]
		ifNotNil: [ :owner |
			self
				write: aValue
				at: anIndex
				in: anObject
				of: owner
				with: #instVarAt:put:
				from: thisContext sender ].
	assigning valueHistoryRunsMachineCode ifTrue: [ ^ aValue ].
	assigning jump
]

{ #category : 'testing' }
ValueHistoryContentTracker >> canMiss: anObject [
	"True for a collection whose changes I do not see. Strings are not counted: they are mostly used as values."

	anObject isCollection ifFalse: [ ^ false ].
	anObject isString ifTrue: [ ^ false ].
	^ (ValueHistoryTrackedCollection canTrack: anObject) not
]

{ #category : 'private' }
ValueHistoryContentTracker >> findIsLibraryCode: aCompiledCode [

	| method package |
	method := aCompiledCode method.
	method isDoIt ifTrue: [ ^ false ].
	package := method package ifNil: [ ^ false ].
	^ (package name beginsWith: 'Collections-') or: [
		  package name = 'Kernel' ]
]

{ #category : 'initialization' }
ValueHistoryContentTracker >> initialize [

	super initialize.
	isActive := false.
	self reset
]

{ #category : 'private' }
ValueHistoryContentTracker >> isFastClass: aClass [
	"Usually remembered by #storageIndexIn:"

	| i |
	i := (aClass valueHistoryHash bitAnd: 255) + 1.
	(classes at: i) == aClass ifTrue: [ ^ classIsFast at: i ].
	^ ValueHistoryFastPath supports: aClass
]

{ #category : 'private' }
ValueHistoryContentTracker >> isLibraryCode: aCompiledCode [
	"Remember the answers in a small table, where a new one replaces another with the same hash"

	| i isLibrary |
	i := (aCompiledCode valueHistoryHash bitAnd: 511) + 1.
	(codes at: i) == aCompiledCode ifTrue: [ ^ codeIsLibrary at: i ].
	isLibrary := self findIsLibraryCode: aCompiledCode.
	codes at: i put: aCompiledCode.
	^ codeIsLibrary at: i put: isLibrary
]

{ #category : 'private' }
ValueHistoryContentTracker >> link: aSelector arguments: anArray into: aMethod [

	| link |
	link := MetaLink new
		        metaObject: self;
		        selector: aSelector;
		        arguments: anArray;
		        control: #instead;
		        option: #( + optionCompileOnLinkInstallation );
		        yourself.
	links add: link.
	aMethod ast link: link
]

{ #category : 'recording' }
ValueHistoryContentTracker >> modify: anObject at: anIndex put: aValue with: aSelector [
	"Called instead of #modificationForbiddenFor:index:value:. Answers the stored value, as the write would."

	| owner |
	anIndex ifNotNil: [ owner := parts at: anObject ].
	owner ifNil: [
		^ (ModificationForbidden
			   for: anObject
			   at: anIndex
			   with: aValue
			   retrySelector: aSelector) signal ].
	self
		write: aValue
		at: anIndex
		in: anObject
		of: owner
		with: aSelector
		from: thisContext sender sender.
	^ aValue
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> protect: anOwner replacing: oldStorage [
	"Protect a collection after a message that could write to it freely. If the message did not replace the array, I still have it."

	| storage |
	isActive ifFalse: [ ^ self ].
	storage := anOwner storage.
	(storage == oldStorage or: [ oldStorage isNil ]) ifFalse: [
		oldStorage setIsReadOnlyObject: false ].
	(storage isNil or: [ storage isReadOnlyObject ]) ifFalse: [
		anOwner isDictionary ifTrue: [
			storage do: [ :each |
				each ifNotNil: [ self addPart: each of: anOwner ] ] ].
		storage == oldStorage
			ifTrue: [ storage setIsReadOnlyObject: true ]
			ifFalse: [ self addPart: storage of: anOwner ] ].
	anOwner collection setIsReadOnlyObject: true
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> protectUnchangedPartsOf: anOwner [
	"After a message that has neither replaced the array nor added associations"

	isActive ifFalse: [ ^ self ].
	anOwner storage setIsReadOnlyObject: true.
	anOwner collection setIsReadOnlyObject: true
]

{ #category : 'recording' }
ValueHistoryContentTracker >> record: anArray in: aCollection context: aContext [
	"Called by a fast path that is about to change the collection. The array describes the operation, see ValueHistoryOperation class>>#from:, and the context is that of the method. Answers the ValueHistoryTrackedCollection, or nil if I have recorded nothing and the kernel must do the change."

	| owner sender code |
	owner := parts at: aCollection.
	owner ifNil: [ ^ nil ].
	(isActive and: [ owner canUseFastPath: aCollection ]) ifFalse: [ ^ nil ].
	sender := aContext sender ifNil: [ ^ nil ].
	code := sender compiledCode.
	(code ~~ lastProgramCode and: [ self isLibraryCode: code ]) ifTrue: [
		^ (self
			   recordMessageOf: aContext
			   in: owner
			   replacing: (anArray at: 2)
			   sizeBefore: (anArray at: 3)
			   sizeAfter: (anArray at: 4)) ifNotNil: [ owner ] ].
	lastProgramCode := code.
	owner forgetMessage.
	log
		add: aCollection
		field: nil
		old: anArray
		new: sender pc
		site: code.
	^ owner
]

{ #category : 'recording' }
ValueHistoryContentTracker >> recordMessageOf: aContext in: anOwner replacing: oldValue sizeBefore: anInteger sizeAfter: anotherInteger [
	"The fast path in aContext may have been called by other library methods, so look for the message that the program has sent. Answers nil if that message has changed the collection before, because then its writes are counted."

	| context message operation collection |
	collection := anOwner collection.
	context := aContext.
	[
	context notNil and: [ self isLibraryCode: context compiledCode ] ]
		whileTrue: [
			context == anOwner message ifTrue: [ ^ nil ].
			(context receiver == collection and: [
				 context isBlockContext not ]) ifTrue: [ message := context ].
			context := context sender ].
	operation := ValueHistoryOperation
		             context: message
		             size: anInteger.
	operation
		replacedValue: oldValue;
		sizeAfter: anotherInteger.
	anOwner
		beginOperation: operation in: message;
		countWrite.
	context
		ifNil: [
			log
				addContentChange: operation
				of: collection
				calledFrom: nil
				pc: nil ]
		ifNotNil: [
			log
				addContentChange: operation
				of: collection
				calledFrom: context compiledCode
				pc: context pc ].
	^ operation
]

{ #category : 'initialization' }
ValueHistoryContentTracker >> reset [

	links := OrderedCollection new.
	parts := ValueHistoryPartTable new.
	codes := Array new: 512.
	codeIsLibrary := Array new: 512.
	classes := Array new: 256.
	classStorageIndexes := Array new: 256.
	classIsFast := Array new: 256.
	lastUntrackedClass := nil.
	lastProgramCode := nil.
	fastPaths := #(  )
]

{ #category : 'running' }
ValueHistoryContentTracker >> startWithLog: aLog [

	Active ifNotNil: [
		^ self error: 'Another recorder is already recording contents' ].
	Active := self.
	log := aLog.
	self reset.
	fastPaths := ValueHistoryFastPath all.
	fastPaths do: [ :each | each prepare ].
	Current := self.
	ensureContext := Context contextEnsure: [ nil ].
	isActive := true.
	self
		link: #modify:at:put:with:
		arguments: {
				#object.
				(OCVariableNode named: 'index').
				(OCVariableNode named: 'value').
				(OCVariableNode named: 'selector') }
		into: ProtoObject >> #modificationForbiddenFor:index:value:.
	self
		link: #assign:at:in:
		arguments: {
				(OCVariableNode named: 'value').
				(OCVariableNode named: 'index').
				#object }
		into: Object >> #attemptToAssign:withIndex:.
	fastPaths do: [ :each | each install ]
]

{ #category : 'running' }
ValueHistoryContentTracker >> stop [
	"Make everything writable again before the links go"

	Active == self ifFalse: [ ^ self ].
	isActive := false.
	parts keysAndValuesDo: [ :part :owner |
		part setIsReadOnlyObject: false.
		owner window ifNotNil: [ :window | window abandon ] ].
	fastPaths do: [ :each | each uninstall ].
	links do: [ :each | each uninstall ].
	self reset.
	Current := self class new.
	Active := nil
]

{ #category : 'private' }
ValueHistoryContentTracker >> storageIndexIn: aClass [
	"Remember the answers, like #isLibraryCode:"

	| i index isFast |
	i := (aClass valueHistoryHash bitAnd: 255) + 1.
	(classes at: i) == aClass ifTrue: [ ^ classStorageIndexes at: i ].
	index := ValueHistoryTrackedCollection storageIndexIn: aClass.
	isFast := index ~= 0 and: [ ValueHistoryFastPath supports: aClass ].
	classes at: i put: aClass.
	classIsFast at: i put: isFast.
	^ classStorageIndexes at: i put: index
]

{ #category : 'private' }
ValueHistoryContentTracker >> store: aValue at: anIndex in: anObject with: aSelector protect: aBoolean [
	"The only sends are primitives, so while the object is writable no other process can write to it unseen"

	anObject setIsReadOnlyObject: false.
	aSelector == #instVarAt:put:
		ifTrue: [ anObject instVarAt: anIndex put: aValue ]
		ifFalse: [ anObject basicAt: anIndex put: aValue ].
	(aBoolean and: [ isActive ]) ifTrue: [
		anObject setIsReadOnlyObject: true ]
]

{ #category : 'tracking' }
ValueHistoryContentTracker >> track: anObject [

	| index owner |
	index := self storageIndexIn: anObject class.
	index = 0 ifTrue: [
		lastUntrackedClass := anObject class.
		^ self ].
	(ValueHistoryTrackedCollection canTrack: anObject storedAt: index)
		ifFalse: [ ^ self ].
	anObject isReadOnlyObject ifTrue: [ ^ self ].
	owner := parts at: anObject.
	(owner notNil and: [ owner collection == anObject ]) ifTrue: [ ^ self ].
	owner := ValueHistoryTrackedCollection on: anObject storedAt: index.
	owner isFast: (self isFastClass: anObject class).
	self addPart: anObject of: owner.
	self protect: owner replacing: nil
]

{ #category : 'recording' }
ValueHistoryContentTracker >> windowFor: aContext in: aCollection replacing: oldValue sizeAfter: anInteger [
	"Called by a fast path that has to send messages between its writes. Answers nil if the kernel must do the change."

	| owner |
	owner := parts at: aCollection.
	owner ifNil: [ ^ nil ].
	(isActive and: [ owner canUseFastPath: aCollection ]) ifFalse: [ ^ nil ].
	(self
		 recordMessageOf: aContext
		 in: owner
		 replacing: oldValue
		 sizeBefore: aCollection size
		 sizeAfter: anInteger) ifNil: [ ^ nil ].
	^ ValueHistoryWindow
		  for: owner
		  tracker: self
		  expectedSize: anInteger
]

{ #category : 'recording' }
ValueHistoryContentTracker >> write: aValue at: anIndex in: aPart of: anOwner with: aSelector from: aContext [
	"Do the write that the VM has stopped, and record it as part of the message that the code outside the collection library sent. aContext is the innermost library method."

	| context message last operation collection window |
	(anOwner stillHas: aPart) ifFalse: [
		^ self
			  store: aValue
			  at: anIndex
			  in: aPart
			  with: aSelector
			  protect: true ].
	collection := anOwner collection.
	window := anOwner window.
	context := aContext.
	[
	context notNil and: [ self isLibraryCode: context compiledCode ] ]
		whileTrue: [
			(context == anOwner message or: [
				 window notNil and: [ context == window message ] ]) ifTrue: [
				^ self
					  writeAgain: aValue
					  at: anIndex
					  in: aPart
					  of: anOwner
					  with: aSelector
					  message: context ].
			last := context.
			(context receiver == collection and: [
				 context isBlockContext not ]) ifTrue: [ message := context ].
			context := context sender ].
	message ifNil: [ message := last ].
	operation := ValueHistoryOperation
		             context: message
		             size: collection size.
	(aPart ~~ collection or: [ aPart class == Array ]) ifTrue: [
		operation replacedValue: (aPart instVarAt: anIndex) ].
	anOwner beginOperation: operation in: message.
	context
		ifNil: [
			log
				addContentChange: operation
				of: collection
				calledFrom: nil
				pc: nil ]
		ifNotNil: [
			log
				addContentChange: operation
				of: collection
				calledFrom: context compiledCode
				pc: context pc ].
	self
		writeAgain: aValue
		at: anIndex
		in: aPart
		of: anOwner
		with: aSelector
		message: message
]

{ #category : 'recording' }
ValueHistoryContentTracker >> writeAgain: aValue at: anIndex in: aPart of: anOwner with: aSelector message: aContext [
	"The operation of the message is recorded already. Do the write, and note what it changes."

	| collection window oldStorage count free operation |
	collection := anOwner collection.
	window := anOwner window.
	count := anOwner countWrite.
	oldStorage := anOwner storage.
	(aPart == collection or: [ aPart == oldStorage ]) ifTrue: [
		free := window
			        ifNil: [
				        count >= 3 or: [
					        "It will be filled again, element by element"
					        anOwner isHashed and: [
						        aPart == collection and: [
							        aValue class == Array ] ] ] ]
			        ifNotNil: [ window message == aContext ].
		"To find the new associations afterwards, I have to look at the whole array"
		(free and: [ anOwner isDictionary and: [ aPart == oldStorage ] ])
			ifTrue: [ free := count * 8 > aPart size ] ].
	(free == true and: [ window isNil ]) ifTrue: [
		window := aContext sender ifNotNil: [
			          ValueHistoryWindow
				          open: anOwner
				          in: aContext
				          tracker: self
				          ensure: ensureContext ].
		window ifNil: [ free := false ] ].
	self
		store: aValue
		at: anIndex
		in: aPart
		with: aSelector
		protect: free ~~ true.
	free == true ifTrue: [ ^ self ].
	aPart == collection
		ifTrue: [
			anOwner storage == oldStorage ifFalse: [
				self protect: anOwner replacing: oldStorage ] ]
		ifFalse: [
			(aPart == oldStorage and: [
				 aValue notNil and: [ anOwner isDictionary ] ]) ifTrue: [
				self addPart: aValue of: anOwner ] ].
	(window notNil and: [ window message == aContext ])
		ifTrue: [ operation := window operation ]
		ifFalse: [ operation := anOwner operation ].
	operation ifNotNil: [ operation sizeAfter: collection size ]
]
