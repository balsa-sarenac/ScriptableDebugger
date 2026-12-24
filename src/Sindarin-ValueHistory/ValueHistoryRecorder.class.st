"
I record writes to instance variables, and answer ""when did this value change?"".

	recorder := ValueHistoryRecorder new.
	recorder recordClass: Account.
	recorder recordDuring: [ account deposit: 100; withdraw: 30 ].
	(recorder historyOf: account field: #balance) lastChange.

Scope: #recordClass: covers the instance variables that a class declares itself, wherever they are written, subclasses included. #recordHierarchyOf: adds the ones its subclasses declare, and #recordPackage: the ones declared by the classes of a package. Inherited variables are not included: record the superclass for those.

I keep the last 65536 writes, or the number given to #capacity:. My log holds the objects strongly, until #clear. Always #stop me, or use #recordDuring:, because the instrumentation stays installed otherwise.

What I do not see:
- changes inside a value, such as adding to a collection that a field holds: only assignments are recorded;
- writes with #instVarAt:put:, #become: or primitives;
- anything after the class is redefined while I record (then #isComplete is false);
- variables with special slots, which #skippedSlots lists.
"
Class {
	#name : 'ValueHistoryRecorder',
	#superclass : 'Object',
	#instVars : [
		'log',
		'slots',
		'skippedSlots',
		'probes',
		'isRecording'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'scope' }
ValueHistoryRecorder >> capacity: anInteger [
	"Keep the last anInteger writes, rounded up to a power of two. Forgets what was recorded."

	self checkNotRecording.
	log := ValueHistoryLog capacity: anInteger.
	probes := #(  )
]

{ #category : 'private' }
ValueHistoryRecorder >> checkNotRecording [

	isRecording ifTrue: [ self error: 'Stop the recorder first' ]
]

{ #category : 'recording' }
ValueHistoryRecorder >> clear [
	"Forget the recorded writes, and release the objects they hold"

	log clear
]

{ #category : 'accessing' }
ValueHistoryRecorder >> droppedCount [
	"How many of the oldest writes the bounded log has lost"

	^ log droppedCount
]

{ #category : 'queries' }
ValueHistoryRecorder >> historyOf: anObject [
	"The writes to all recorded fields of anObject"

	| covering |
	covering := probes select: [ :each |
		            each covers: anObject field: each slot name ].
	covering ifEmpty: [
		^ self error: 'No field of ' , anObject class name , ' was recorded' ].
	^ self historyOf: anObject field: nil probes: covering
]

{ #category : 'queries' }
ValueHistoryRecorder >> historyOf: anObject field: aName [
	"Fails for a field that was not recorded, so that an empty history always means that no write was seen"

	| covering |
	covering := probes select: [ :each |
		            each covers: anObject field: aName asSymbol ].
	covering ifEmpty: [
		^ self error:
			  aName , ' of ' , anObject class name
			  , ' was not recorded. Record the class that declares it.' ].
	^ self historyOf: anObject field: aName asSymbol probes: covering
]

{ #category : 'private' }
ValueHistoryRecorder >> historyOf: anObject field: aSymbol probes: covering [

	^ ValueHistory
		  object: anObject
		  field: aSymbol
		  writes: (log writesTo: anObject field: aSymbol)
		  isComplete: (log droppedCount = 0 and: [
				   covering noneSatisfy: [ :each | each isStale ] ])
]

{ #category : 'initialization' }
ValueHistoryRecorder >> initialize [

	super initialize.
	log := ValueHistoryLog new.
	slots := OrderedCollection new.
	skippedSlots := OrderedCollection new.
	probes := #(  ).
	isRecording := false
]

{ #category : 'testing' }
ValueHistoryRecorder >> isRecording [

	^ isRecording
]

{ #category : 'scope' }
ValueHistoryRecorder >> recordClass: aClass [

	self checkNotRecording.
	aClass package = self class package ifTrue: [
		^ self error: 'A recorder cannot record itself' ].
	aClass slots do: [ :slot |
		((slots identityIncludes: slot) or: [
			 skippedSlots identityIncludes: slot ])
			ifFalse: [
				(ValueHistoryProbe canRecord: slot)
					ifTrue: [ slots add: slot ]
					ifFalse: [ skippedSlots add: slot ] ] ]
]

{ #category : 'recording' }
ValueHistoryRecorder >> recordDuring: aBlock [
	"Answer the value of the block"

	self start.
	^ aBlock ensure: [ self stop ]
]

{ #category : 'scope' }
ValueHistoryRecorder >> recordHierarchyOf: aClass [

	aClass withAllSubclasses do: [ :each | self recordClass: each ]
]

{ #category : 'scope' }
ValueHistoryRecorder >> recordPackage: aName [

	(self class environment organization packageNamed: aName)
		definedClasses do: [ :each |
		each isTrait ifFalse: [ self recordClass: each ] ]
]

{ #category : 'accessing' }
ValueHistoryRecorder >> skippedSlots [
	"Special slots in the scope that I cannot record"

	^ skippedSlots asArray
]

{ #category : 'recording' }
ValueHistoryRecorder >> start [
	"Install the instrumentation. Earlier recorded writes are kept."

	self checkNotRecording.
	probes := slots asArray collect: [ :each |
		          ValueHistoryProbe on: each log: log ].
	isRecording := true.
	[ probes do: [ :each | each install ] ] ifCurtailed: [ self stop ]
]

{ #category : 'recording' }
ValueHistoryRecorder >> stop [
	"Remove the instrumentation. The recorded writes stay available."

	probes do: [ :each | each uninstall ].
	isRecording := false
]
