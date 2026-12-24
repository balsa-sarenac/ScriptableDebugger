"
I catch the writes to one instance variable and add them to the log.

For an ordinary instance variable I install a MetaLink before every assignment to it, in its class and all subclasses. For a ValueHistorySlot I attach to the slot, which calls me on every write.

I am called just before the store, so I can still read the old value. A write that then fails, because the object is read-only, is recorded too.
"
Class {
	#name : 'ValueHistoryProbe',
	#superclass : 'Object',
	#instVars : [
		'slot',
		'log',
		'link',
		'contents'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'testing' }
ValueHistoryProbe class >> canRecord: aSlot [
	"Other special slots may have no readable value before their first write"

	^ aSlot class == InstanceVariableSlot or: [
		  aSlot isKindOf: ValueHistorySlot ]
]

{ #category : 'instance creation' }
ValueHistoryProbe class >> on: aSlot log: aLog [

	^ self new setSlot: aSlot log: aLog
]

{ #category : 'accessing' }
ValueHistoryProbe >> contents: aContentTracker [

	contents := aContentTracker
]

{ #category : 'testing' }
ValueHistoryProbe >> covers: anObject field: aSymbol [

	^ slot name == aSymbol and: [
		  anObject class includesBehavior: slot owningClass ]
]

{ #category : 'installing' }
ValueHistoryProbe >> install [

	(slot isKindOf: ValueHistorySlot) ifTrue: [ ^ slot attach: self ].
	link := MetaLink new
		        metaObject: self;
		        selector: #write:to:site:;
		        arguments: #( newValue object node );
		        control: #before;
		        yourself.
	slot owningClass link: link toVariableNamed: slot name option: #write
]

{ #category : 'testing' }
ValueHistoryProbe >> isStale [
	"True once the class was redefined: its slots are replaced, and I no longer see the writes"

	^ slot owningClass slots noneSatisfy: [ :each | each == slot ]
]

{ #category : 'initialization' }
ValueHistoryProbe >> setSlot: aSlot log: aLog [

	slot := aSlot.
	log := aLog
]

{ #category : 'accessing' }
ValueHistoryProbe >> slot [

	^ slot
]

{ #category : 'installing' }
ValueHistoryProbe >> trackExistingContents [
	"Track what the field holds now in every instance"

	({ slot owningClass } , slot owningClass allSubclasses) do: [ :class |
		class allInstances do: [ :each |
			contents track: (slot read: each) ] ]
]

{ #category : 'installing' }
ValueHistoryProbe >> uninstall [

	(slot isKindOf: ValueHistorySlot) ifTrue: [ ^ slot detach: self ].
	link ifNotNil: [ link uninstall ].
	link := nil
]

{ #category : 'recording' }
ValueHistoryProbe >> write: aValue to: anObject site: aSite [

	contents ifNotNil: [ contents track: aValue ].
	log
		add: anObject
		field: slot name
		old: (slot read: anObject)
		new: aValue
		site: aSite
]
