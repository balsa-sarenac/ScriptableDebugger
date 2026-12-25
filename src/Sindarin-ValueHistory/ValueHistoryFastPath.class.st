"
I put a faster way to record in front of one method of the collection library, while a ValueHistoryContentTracker runs.

The common messages, such as #add:, write to a tracked collection twice, and each write would stop in the VM. That itself is cheap. What costs is to find the sender from there, because each stack frame on the way has to be turned into an object. A method that knows that it changes a tracked collection has to look only one frame up.

The fast version is an extension method with the pragma #valueHistoryFastPath:kernelHash:needs:, for example OrderedCollection>>#valueHistoryAdd:. It first asks whether the array of the collection is read-only, which costs a few nanoseconds for every other collection. If it is, it records the message, makes the collection writable, changes it, and protects it again. In every case it cannot handle, it does nothing, and the code of the kernel follows, whose writes the VM stops. So I can only make recording faster: a message without a fast version is recorded all the same.

I compile the statements of the fast version and those of the kernel into one method and swap it into the class, without announcing a change. #uninstall puts the original method back, unless somebody has changed the method meanwhile.

The fast version repeats what the kernel method does, so I use it only
- if the source of the kernel method still has the hash given in the pragma, and nobody has put a MetaLink on it;
- for collections whose class does not override the methods that the kernel method calls, which the pragma lists.
"
Class {
	#name : 'ValueHistoryFastPath',
	#superclass : 'Object',
	#instVars : [
		'fastMethod',
		'selector',
		'kernelHash',
		'neededSelectors',
		'kernelMethod',
		'method'
	],
	#classInstVars : [
		'all'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'accessing' }
ValueHistoryFastPath class >> all [
	"Collected again when one of the extension methods was changed. I keep the instances, because they remember what they have compiled."

	| methods |
	methods := { Object. OrderedCollection. Set. Dictionary } flatCollect: [ :class |
		           class methods select: [ :each |
			           each hasPragmaNamed:
				           #valueHistoryFastPath:kernelHash:needs: ] ].
	(all isNil or: [
		 (all collect: [ :each | each fastMethod ]) ~= methods ]) ifTrue: [
		all := methods collect: [ :each | self new setMethod: each ] ].
	^ all
]

{ #category : 'instance creation' }
ValueHistoryFastPath class >> hashOf: aMethod [

	^ aMethod sourceCode withUnixLineEndings asString hash
]

{ #category : 'testing' }
ValueHistoryFastPath class >> supports: aClass [
	"Whether the instances may take the fast paths that their class inherits"

	^ self all allSatisfy: [ :each | each supports: aClass ]
]

{ #category : 'accessing' }
ValueHistoryFastPath >> fastMethod [

	^ fastMethod
]

{ #category : 'installing' }
ValueHistoryFastPath >> install [

	method ifNil: [ ^ self ].
	self targetClass
		addSelectorSilently: selector
		withMethod: method
]

{ #category : 'testing' }
ValueHistoryFastPath >> isInstalled [

	^ method notNil and: [
		  (self targetClass compiledMethodAt: selector) == method ]
]

{ #category : 'accessing' }
ValueHistoryFastPath >> kernelMethod [

	^ kernelMethod
]

{ #category : 'installing' }
ValueHistoryFastPath >> prepare [
	"Compile, so that #install only has to swap methods. The compiler itself uses these collections."

	| current |
	self isInstalled ifTrue: [ ^ self ].
	current := self targetClass compiledMethodAt: selector.
	(method notNil and: [ current == kernelMethod ]) ifTrue: [ ^ self ].
	kernelMethod := current.
	method := nil.
	(current class == CompiledMethod and: [
		 current reflectiveMethod isNil and: [
			 (self class hashOf: current) = kernelHash ] ]) ifFalse: [ ^ self ].
	method := self spliced
]

{ #category : 'printing' }
ValueHistoryFastPath >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self targetClass;
		nextPutAll: '>>';
		print: selector;
		nextPut: $)
]

{ #category : 'accessing' }
ValueHistoryFastPath >> selector [

	^ selector
]

{ #category : 'initialization' }
ValueHistoryFastPath >> setMethod: aMethod [

	| arguments |
	fastMethod := aMethod.
	arguments := (aMethod pragmaAt:
		              #valueHistoryFastPath:kernelHash:needs:) arguments.
	selector := arguments first.
	kernelHash := arguments second.
	neededSelectors := arguments third
]

{ #category : 'private' }
ValueHistoryFastPath >> spliced [

	| kernel fast result |
	kernel := kernelMethod parseTree copy.
	fast := fastMethod parseTree copy.
	kernel argumentNames = fast argumentNames ifFalse: [
		^ self error: 'The arguments need the same names as in the kernel' ].
	kernel body statements: fast body statements , kernel body statements.
	result := self targetClass compiler
		          source: kernel formattedCode;
		          compile.
	result setSourcePointer: kernelMethod sourcePointer.
	^ result
]

{ #category : 'testing' }
ValueHistoryFastPath >> supports: aClass [

	(aClass includesBehavior: self targetClass) ifFalse: [ ^ true ].
	^ neededSelectors allSatisfy: [ :each |
		  (aClass lookupSelector: each) methodClass
		  == (self targetClass lookupSelector: each) methodClass ]
]

{ #category : 'accessing' }
ValueHistoryFastPath >> targetClass [

	^ fastMethod methodClass
]

{ #category : 'installing' }
ValueHistoryFastPath >> uninstall [

	self isInstalled ifTrue: [
		self targetClass
			addSelectorSilently: selector
			withMethod: kernelMethod ]
]
